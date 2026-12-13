-- Session totals are fed only by events already accepted by Gankmark.
-- No polling of the journal, new event subscriptions or SavedVariables.
local addon,S=...
local L=S.L
local T={encounters=0,repeats=0,targets=0,alerts=0,deaths=0,revision=0}
S.Session=T

S.RegisterLocale({
    ["Итоги вылазки"]="Session recap",
    ["До выхода или перезагрузки интерфейса"]="Until logout or UI reload",
    ["Встречи в журнале"]="Journal encounters",
    ["Выбрали тебя целью"]="Targeted you",
    ["Сигналы тревоги"]="Alerts",
    ["Смерти в PvP"]="PvP deaths",
    ["При новых записях появится доля повторных встреч."]="Repeat encounters will appear as you make new journal entries.",
    ["Знакомые имена в новых встречах"]="Familiar names in new encounters",
    ["Группа считается одной тревогой. Учтены только подтверждённые смерти от игроков в открытом мире."]="A group counts as one alert. Only confirmed open-world deaths to players count.",
    ["Пока без записей о смерти"]="No deaths recorded yet",
    ["Когда появится сводка, здесь будут время, место и имя, если игра его подтвердит."]="When a recap arrives, see the time, location and killer if the game confirms one.",
    ["Наблюдение сейчас выключено."]="Observation is currently off.",
    ["Проверяем сводку"]="Checking the death recap",
    ["Убийца не подтверждён"]="Killer unconfirmed",
    ["СВОДКА О СМЕРТИ"]="DEATH RECAP",
    ["Мало здоровья"]="Low health",
    ["Их было несколько"]="Multiple opponents",
    ["Добавить в «Мои записи» одним нажатием"]="Click to add a private memory",
    ["Моя запись о смерти %s. %s"]="My note about the death on %s. %s",
    ["У меня оставалось мало здоровья."]="I was low on health.",
    ["Противников было несколько."]="There were several opponents.",
    ["Сохранено в «Моих записях»"]="Saved to My memories",
    ["Запись уже добавлена."]="Already saved.",
    ["ТРЕВОГИ ОБ ЭТОМ ИГРОКЕ"]="ALERTS FOR THIS PLAYER",
    ["Последняя минута перед смертью. До трёх тревог из последних 30 записей."]="Last minute before death. Up to three alerts from the last 30 entries.",
    ["В недавних тревогах за эту минуту имя не найдено."]="No recent alert for this name in that minute.",
    ["Покажем тревоги только при подтверждённом имени."]="Only a confirmed name can be linked to earlier alerts.",
    ["С другими"]="With others",
    ["<1 с"]="<1s",
    ["За %d с"]="%ds before",
    ["Сводка ожидает окончания боя."]="Waiting for combat to end.",
    ["Игра ещё не предоставила подходящую запись."]="Waiting for a matching record from the game.",
    ["Последний удар не удалось связать с вражеским игроком."]="The final blow could not be linked to a hostile player.",
    ["Игра указала урон от окружения."]="The game reported environmental damage.",
    ["Точное имя игрока недоступно."]="The player's exact name is unavailable.",
    ["Источник урона скрыт."]="The damage source is hidden.",
    ["Проверка прервана при смене мира."]="Changing worlds interrupted the check.",
    ["Подходящая сводка не поступила вовремя."]="No matching recap arrived in time.",
    ["Сводка не совпадает с этой смертью."]="The recap does not match this death.",
    ["Нет подтверждения смертельного удара."]="There is no confirmed killing blow.",
    ["Игра не предоставила читаемую сводку."]="No readable recap was available.",
    ["Эту запись не удалось сохранить."]="This record could not be saved.",
    ["Уже есть запись об этой смерти."]="This death was already recorded.",
    ["Копировать итог"]="Copy summary",
    ["Только числа. Имена, места и заметки останутся у тебя."]="Totals only. Names, places and notes stay private.",
    ["Нажми Ctrl+C, чтобы скопировать итог. Esc — вернуться."]="Press Ctrl+C to copy this summary. Esc to return.",
    ["Встреч %d / повторных %d / в цели %d / тревог %d / PvP-смертей %d"]="Encounters %d / repeats %d / targeted %d / alerts %d / PvP deaths %d",
})

local function player()
    local guid=S.Text(S.Read(UnitGUID,"player"))
    return guid and guid:match("^Player%-%w[%w%-]*$") or nil
end

function T:OnJournal(kind,known)
    if kind=="encounter" then
        self.encounters=self.encounters+1
        if known==true then self.repeats=self.repeats+1 end
    elseif kind=="target" then self.targets=self.targets+1
    else return end
    self.revision=self.revision+1
end

-- Weak keys do not extend the lifetime of a history record. A loading screen
-- or resurrection starts a new timeline, while session totals survive.
function T:Boundary()
    self.times=setmetatable({},{__mode="k"})
    self.owner=nil
end
T:Boundary()
function T:OnAlert(batch)
    if #batch==0 then return end
    self.alerts=self.alerts+1
    self.revision=self.revision+1
    local guid=player()
    if not guid or not S.db.rememberDeaths or S.SocialCapture.dead or S.SocialCapture.disabled then return end
    if self.owner~=guid then self:Boundary();self.owner=guid end
    local now=S.Number(S.Read(GetTime))
    if not now then return end
    local stamp={at=now,group=#batch>1}
    for _,item in ipairs(batch) do
        if item.reason~="Знакомый союзник" then self.times[item]=stamp end
    end
end

local reasons={
    pending="Игра ещё не предоставила подходящую запись.",combat="Сводка ожидает окончания боя.",
    interrupted="Проверка прервана при смене мира.",expired="Подходящая сводка не поступила вовремя.",
    scope="Проверка прервана при смене мира.",wrong_victim="Сводка не совпадает с этой смертью.",
    stale="Сводка не совпадает с этой смертью.",non_player="Последний удар не удалось связать с вражеским игроком.",
    environment="Игра указала урон от окружения.",no_lethal="Нет подтверждения смертельного удара.",
    unknown_name="Точное имя игрока недоступно.",hidden="Источник урона скрыт.",
    storage_unavailable="Эту запись не удалось сохранить.",duplicate="Уже есть запись об этой смерти.",
    off="Запоминание подтверждённых смертей выключено.",
}
-- Freeze the pre-death window immediately. Events during deferred recap
-- retrieval cannot enter it or evict evidence that was present at death.
function T:OnOutcome(code,death)
    if code=="off" or code=="restricted" then self:Boundary() end
    if code=="pending" and death then
        local d={id=death.id,victim=death.victimGUID,at=death.at,zone=death.zone,subZone=death.subZone,
            code=code,candidates={},lines={}}
        self.last=d
        if self.owner==d.victim and S.AlertHistory then
            for _,item in ipairs(S.AlertHistory.entries) do
                local stamp=self.times[item]
                local delta=stamp and death.started-stamp.at
                if delta and delta>0 and delta<=60 then
                    d.candidates[#d.candidates+1]={name=item.name,reason=item.reason,group=stamp.group,delta=delta}
                end
            end
        end
        self:Boundary()
    elseif self.last and self.last.candidates and code~="waiting" then
        local d=self.last
        if d.code==code and death and death.tries<S.SocialCapture.MAX_TRIES then return end
        d.code=code
        -- A failed attempt can still succeed on a later read.
        if not death or death.tries>=S.SocialCapture.MAX_TRIES or code=="environment" or code=="non_player" then
            d.candidates=nil
        end
    elseif code~="waiting" and code~="off" and not S.SocialCapture.disabled then return end
    self.revision=self.revision+1
end

function T:OnConfirmed(evidence)
    local d=self.last
    if not d or not d.candidates or d.id~=evidence.id or d.at~=evidence.at
        or d.victim~=evidence.victimGUID or player()~=d.victim or evidence.source~="death_recap"
        or not S.ValidName(evidence.name) then return end
    self.deaths=self.deaths+1
    self.revision=self.revision+1
    d.name=evidence.name
    for _,candidate in ipairs(d.candidates) do
        if candidate.name==d.name then
            table.insert(d.lines,1,candidate)
            if #d.lines==3 then break end
        end
    end
    d.code="recorded";d.candidates=nil
end

-- This single allowlist is the entire shareable snapshot. No chat API,
-- clipboard write, names, notes, locations, times, or links.
function T:Summary()
    return string.format(L("Встреч %d / повторных %d / в цели %d / тревог %d / PvP-смертей %d"),
        self.encounters,self.repeats,self.targets,self.alerts,self.deaths)
end

local ink={0.19,0.14,0.09}
local muted={0.33,0.25,0.17}
local rust={0.47,0.17,0.10}
local gold={0.69,0.51,0.27}
local leather={0.16,0.12,0.08}
local bronze={0.27,0.19,0.12}
local paper={0.94,0.89,0.77}
local shade={0.85,0.76,0.59}
local ivory={1,0.95,0.83}
local teal={0.12,0.35,0.34}
local function position(widget,parent,x,y,w,h)
    widget:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y);widget:SetSize(w,h)
    return widget
end
local function rect(f,x,y,w,h,c,layer)
    local t=position(f:CreateTexture(nil,layer or "ARTWORK"),f,x,y,w,h)
    t:SetColorTexture(unpack(c));return t
end
local function label(f,x,y,w,size,c,text,h,align)
    local l=position(f:CreateFontString(nil,"OVERLAY"),f,x,y,w,h or size+6)
    S.Font(l,size);l:SetTextColor(unpack(c));l:SetJustifyH(align or "LEFT")
    l:SetJustifyV("TOP");l:SetWordWrap(h~=nil);l:SetText(text or "")
    return l
end
local function button(f,x,y,w,text,action)
    local b=position(CreateFrame("Button",nil,f),f,x,y,w,28)
    local fill=rect(b,0,0,w,28,bronze,"BACKGROUND")
    rect(b,0,27,w,1,gold)
    label(b,3,7,w-6,12,ivory,text,nil,"CENTER")
    local function rest() fill:SetColorTexture(unpack(b.saved and teal or bronze)) end
    b.rest=rest
    b:SetScript("OnEnter",function() fill:SetColorTexture(unpack(teal)) end)
    b:SetScript("OnLeave",rest);b:SetScript("OnHide",rest);b:SetScript("OnClick",action)
    return b
end
local circumstances={
    {"Мало здоровья","У меня оставалось мало здоровья."},
    {"Их было несколько","Противников было несколько."},
}
local function remember(b,key)
    local d=T.last
    local pressed=b.pressed
    b.pressed=nil
    if not d or d~=T.shownDeath or (pressed and pressed~=d) or d.victim~=player() or d.code~="recorded"
        or not S.ValidName(d.name) or not T.frame:IsVisible() then return end
    if d.saved[key] then T.noteStatus:SetText(L("Запись уже добавлена."));return end
    local stamp=S.Text(S.Read(date,"%d.%m.%Y %H:%M:%S",d.at))
    if not stamp then T.noteStatus:SetText(L("дата недоступна"));return end
    local text=string.format(L("Моя запись о смерти %s. %s"),stamp,L(circumstances[key][2]))
    local saved,err=S.Memory.SaveRecollection(d.name,text)
    if not saved then T.noteStatus:SetText(err);return end
    d.saved[key]=true
    b.saved=true;b.rest()
    T.noteStatus:SetText(L("Сохранено в «Моих записях»"))
end
local function selectText()
    T.snapshot=T:Summary()
    T.field:SetText(T.snapshot)
    T.recent:Hide();T.rivals:Hide();T.settings:Hide();T.replay:Hide()
    T.field:Show()
    if T.field.SetFocus then T.field:SetFocus() end
    if T.field.HighlightText then T.field:HighlightText() end
    T.privacy:SetText(L("Нажми Ctrl+C, чтобы скопировать итог. Esc — вернуться."))
end
local function clearText()
    T.snapshot=nil;T.field:ClearFocus();T.field:Hide()
    T.recent:Show();T.rivals:Show();T.settings:Show();T.replay:Show()
    T.privacy:SetText(L("Только числа. Имена, места и заметки останутся у тебя."))
end
function T:Build()
    if self.frame then return end
    local id=addon.."Session"
    local f=CreateFrame("Frame",id,UIParent,"BackdropTemplate")
    self.frame=f;f:Hide()
    local white="Interface\\Buttons\\WHITE8X8"
    f:SetBackdrop({bgFile=white,edgeFile=white,edgeSize=2})
    f:SetBackdropColor(unpack(leather));f:SetBackdropBorderColor(unpack(gold))
    f.panelWidth,f.panelHeight=756,452
    f:SetSize(f.panelWidth,f.panelHeight);f:SetPoint("CENTER",UIParent,"CENTER",0,0)
    f:SetFrameStrata("DIALOG");f:SetClampedToScreen(true);f:EnableMouse(true)
    f:SetMovable(true);f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function() f:StartMoving() end)
    f:SetScript("OnDragStop",function() f:StopMovingOrSizing() end)
    f.primaryPanel=true
    local p=S.Panels
    p.windows=p.windows or {};table.insert(p.windows,f)
    p:RegisterPrimaryWindow(f)
    if type(UISpecialFrames)=="table" then table.insert(UISpecialFrames,id) end

    rect(f,8,7,740,1,gold)
    label(f,24,20,140,17,ivory,"GANKMARK")
    self.heading=label(f,162,20,230,16,{0.94,0.69,0.35},L("Итоги вылазки"))
    label(f,392,23,288,11,paper,L("До выхода или перезагрузки интерфейса"),nil,"RIGHT")
    self.close=button(f,703,15,32,"x",function() f:Hide() end)
    self.paper=rect(f,12,54,732,386,paper,"BACKGROUND")
    self.numbers={}
    local titles={"Встречи в журнале","Выбрали тебя целью","Сигналы тревоги","Смерти в PvP"}
    for i,colour in ipairs({teal,rust,gold,rust}) do
        local x=28+(i-1)*178
        rect(f,x,70,166,68,ivory,"BORDER")
        rect(f,x,70,3,68,colour)
        label(f,x+12,79,150,12,muted,L(titles[i]))
        self.numbers[i]=label(f,x+12,99,150,25,ink)
    end
    self.repeatLabel=label(f,28,152,556,13,ink)
    self.fraction=label(f,590,152,138,13,teal,"",nil,"RIGHT")
    rect(f,28,174,700,7,shade,"BORDER")
    self.bar=rect(f,28,174,700,7,teal)
    label(f,28,189,700,11,muted,L("Группа считается одной тревогой. Учтены только подтверждённые смерти от игроков в открытом мире."),30)
    rect(f,28,221,700,135,ivory,"BORDER")
    rect(f,358,234,1,107,shade)
    label(f,42,234,303,12,rust,L("СВОДКА О СМЕРТИ"))
    self.name=label(f,42,259,303,15,ink)
    self.detail=label(f,42,284,303,12,muted,"",60)
    label(f,375,234,339,12,teal,L("ТРЕВОГИ ОБ ЭТОМ ИГРОКЕ"))
    self.hint=label(f,375,259,339,11,muted,"",50)
    self.rows={}
    for i=1,3 do
        local y=255+(i-1)*19
        self.rows[i]={delta=label(f,375,y,76,11,rust),reason=label(f,452,y,185,11,ink),group=label(f,637,y,77,11,muted,"",nil,"RIGHT")}
    end
    self.notes=position(CreateFrame("Frame",nil,f),f,28,360,700,50)
    self.noteStatus=label(self.notes,0,2,306,11,ink,"",44)
    self.noteStatus:SetJustifyV("MIDDLE")
    self.actions={}
    for i,choice in ipairs(circumstances) do
        local b=button(self.notes,318+(i-1)*194,10,188,L(choice[1]),function(btn) remember(btn,i) end)
        b:SetScript("OnMouseDown",function() b.pressed=T.shownDeath end)
        self.actions[i]=b
    end
    local foot=CreateFrame("Frame",nil,f)
    foot:SetSize(756,64);foot:SetPoint("BOTTOM",f,"BOTTOM",0,20)
    self.copy=button(foot,28,0,190,L("Копировать итог"),selectText)
    self.privacy=label(foot,229,8,499,12,muted)
    self.replay=button(foot,28,34,166,L("Повтор за 30 с"),function() S.Command("replay") end)
    self.settings=button(foot,204,34,158,L("Настройки"),function() S.Command("settings") end)
    self.recent=button(foot,372,34,180,L("Недавние тревоги"),function() S.Command("recent") end)
    self.rivals=button(foot,562,34,166,L("Личные счёты"),function() S.Command("rivals") end)
    local box=position(CreateFrame("EditBox",nil,foot),foot,28,34,700,28)
    self.field=box
    box:SetAutoFocus(false);box:SetMultiLine(false);box:SetTextInsets(10,10,0,0)
    rect(box,0,0,700,28,ivory,"BACKGROUND")
    S.Font(box,12);box:SetTextColor(unpack(ink))
    box:SetScript("OnTextChanged",function(e,user)
        if user and e:GetText()~=T.snapshot then e:SetText(T.snapshot or "") end
    end)
    box:SetScript("OnEscapePressed",clearText)
    box:SetScript("OnEnterPressed",clearText)
    box:SetScript("OnEditFocusLost",function() if T.snapshot then clearText() end end)
    clearText()
    f:SetScript("OnShow",function() p:ActivatePrimaryWindow(f) end)
    f:SetScript("OnHide",function() f:StopMovingOrSizing();clearText() end)
    f:SetScript("OnUpdate",function(_,elapsed)
        T.elapsed=(T.elapsed or 0)+(elapsed or 0)
        if T.elapsed<0.25 then return end
        T.elapsed=0
        if T.shownRevision~=T.revision or T.shownGuid~=player() then T:Refresh() end
    end)
end

function T:Refresh()
    local guid=player()
    self.shownGuid=guid;self.shownRevision=self.revision
    for i,v in ipairs({self.encounters,self.targets,self.alerts,self.deaths}) do self.numbers[i]:SetText(tostring(v)) end
    self.repeatLabel:SetText(self.encounters>0 and L("Знакомые имена в новых встречах") or L("При новых записях появится доля повторных встреч."))
    self.fraction:SetText(self.encounters>0 and (self.repeats.." / "..self.encounters) or "")
    if self.repeats>0 then
        self.bar:SetWidth(math.max(1,700*self.repeats/self.encounters));self.bar:Show()
    else self.bar:Hide() end

    local d=guid and self.last and self.last.victim==guid and self.last or nil
    local editable=d and d.code=="recorded" and S.ValidName(d.name)
    local height=editable and 500 or 452
    if self.frame.panelHeight~=height then
        self.frame.panelHeight=height;self.frame:SetHeight(height);self.paper:SetHeight(height-66)
        S.Panels:ScaleWindows()
    end
    if editable then
        d.saved=d.saved or {}
        if self.shownDeath~=d then
            self.noteStatus:SetText(L(next(d.saved) and "Сохранено в «Моих записях»" or "Добавить в «Мои записи» одним нажатием"))
            for i,b in ipairs(self.actions) do b.saved=d.saved[i];b.rest() end
        end
        self.notes:Show()
    else self.notes:Hide() end
    self.shownDeath=editable and d or nil
    local title,detail
    if not d then
        title=not guid and L("Персонаж пока не определён") or L("Пока без записей о смерти")
        if not S.db.enabled then detail=L("Наблюдение сейчас выключено.")
        elseif not S.db.rememberDeaths then detail=L("Запоминание подтверждённых смертей выключено.")
        elseif S.SocialCapture.disabled or not C_DeathRecap or type(C_DeathRecap.GetRecapEvents)~="function" then
            title,detail=S.SocialCapture.Status()
        else detail=L("Когда появится сводка, здесь будут время, место и имя, если игра его подтвердит.") end
    elseif d.name then
        title=d.name
        local at=S.Text(S.Read(date,"%d.%m.%Y  %H:%M:%S",d.at)) or L("дата недоступна")
        detail=at.."\n"..(S.LocationText(d.zone,d.subZone) or L("место не записано"))
    else
        title=d.candidates and L("Проверяем сводку") or L("Убийца не подтверждён")
        detail=L(reasons[d.code] or "Игра не предоставила читаемую сводку.")
    end
    self.name:SetText(title);self.detail:SetText(detail)
    local count=d and #d.lines or 0
    self.hint:ClearAllPoints()
    self.hint:SetPoint("TOPLEFT",self.frame,"TOPLEFT",375,-259-count*19)
    self.hint:SetText(count>0 and L("Последняя минута перед смертью. До трёх тревог из последних 30 записей.")
        or d and d.name and L("В недавних тревогах за эту минуту имя не найдено.") or L("Покажем тревоги только при подтверждённом имени."))
    for i,row in ipairs(self.rows) do
        local item=d and d.lines[i]
        row.delta:SetText(item and (item.delta<1 and L("<1 с") or string.format(L("За %d с"),math.floor(item.delta))) or "")
        row.reason:SetText(item and L(item.reason) or "")
        row.group:SetText(item and item.group and L("С другими") or "")
    end
end

function T:Show()
    self:Build()
    S.Panels:ScaleWindows()
    clearText()
    self:Refresh()
    self.frame:Show()
end
