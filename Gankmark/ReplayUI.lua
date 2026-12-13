-- A player-controlled, frozen view. The only clock here advances the cursor.
-- Playback never calls detection, sounds, targeting or the alert pipeline.
local addon,S=...
local L=S.L
local U={}
S.ReplayUI=U
S.RegisterLocale({
    ["ПОВТОР"]="REPLAY", ["Последние 30 секунд"]="Last 30 seconds",
    ["Перед смертью"]="Before death", ["Сейчас"]="Now",
    ["Закладка"]="Bookmark", ["Пока нет закладки"]="No bookmark yet",
    ["Включи наблюдение для закладок"]="Enable observation to use bookmarks",
    ["Новая закладка заменит эту."]="The next bookmark will replace this one.",
    ["Нажми колёсико мыши на значке у миникарты или введи /gankmark clip. Последние 30 секунд сохранятся до конца сеанса. Новая закладка заменит старую."]="Middle-click the minimap icon or type /gankmark clip to keep the last 30 seconds for this session. A new bookmark replaces the previous one.",
    ["ПРИМЕР  /  Вымышленные данные"]="DEMO  /  Fictional data",
    ["Стоп-кадр"]="Snapshot", ["ПОСЛЕДНИЙ УДАР"]="KILLING BLOW",
    ["ПЕРВОЕ НАБЛЮДЕНИЕ"]="FIRST SIGHTING", ["ВПЕРВЫЕ В ЦЕЛИ"]="FIRST TARGET LOCK",
    ["ПЕРВАЯ ТРЕВОГА"]="FIRST ALERT", ["ДО СМЕРТИ"]="TO DEATH",
    ["ДО СНИМКА"]="TO SNAPSHOT", ["КОНЕЦ ЗАПИСИ"]="END OF REPLAY",
    ["Нет сводки"]="No recap", ["Имя не подтверждено"]="Name unconfirmed",
    ["СНИМОК НАБЛЮДЕНИЙ"]="OBSERVATION SNAPSHOT",
    ["За 30 секунд"]="Across 30 seconds", ["ИМЁН"]="NAMES",
    ["ВЗЯЛИ В ЦЕЛЬ"]="TARGETED YOU", ["С ТРЕВОГАМИ"]="WITH ALERTS",
    ["Был виден"]="In sight", ["Ты в цели"]="Targeting you", ["Тревога"]="Alert",
    ["Нет наблюдения"]="No sighting", ["Нет замера"]="No reading",
    ["%s с"]="%s s", ["В поле зрения  %d"]="In sight  %d",
    ["Выбрали тебя целью  %d"]="Targeting you  %d", ["Сигналов в кадре нет"]="No alerts in this frame",
    ["Тревоги по именам  %d"]="Names with alerts  %d",
    ["Воспроизвести"]="Play", ["Повторить"]="Replay",
    ["< Событие"]="< Previous", ["Событие >"]="Next >",
    ["Щёлкни по шкале или листай колёсиком. Время примерное, шаг 0,5 с."]="Click the timeline or scroll to step through it. Times are approximate, in 0.5 s steps.",
    ["Часть данных не попала в запись. Шаг 0,5 с, время примерное."]="Partial recording. Times are approximate, in 0.5 s steps.",
    ["Нажми «Сейчас», чтобы обновить снимок."]="Click Now to refresh the snapshot.",
    ["Нажми на имя, чтобы увидеть его события."]="Click a name to review its events.",
    ["В этом отрывке нет имён"]="No names in this clip",
    ["Нет записи перед смертью"]="No pre-death clip",
    ["Для повтора нужны наблюдения с открытыми именами. Посмотри пример или обнови снимок позже."]="Replay needs observations with visible names. Try the demo or refresh the snapshot later.",
    ["Здесь будет последняя запись перед смертью за сеанс. Можно открыть текущий снимок или пример."]="Your last pre-death clip this session will appear here. You can try Now or Demo instead.",
    ["Наблюдение выключено. Чтобы посмотреть, как работает повтор, нажми «Пример»."]="Observation is off. Choose Demo to see how replay works.",
    ["Память о смертях выключена. Доступны текущий снимок и пример."]="Death memory is off. You can still open the current snapshot or the demo.",
    ["Перейти к моменту на шкале"]="Jump to this moment",
    ["Выбери имя для просмотра его событий."]="Select a name to review its events.",
    ["К этому моменту противник уже убивал тебя."]="This player had killed you before this moment.",
    ["На этот момент в чёрном списке."]="On your watch list at this moment.",
    ["ВЫБРАННЫЙ ИГРОК"]="SELECTED PLAYER", ["Снова к убийце"]="Show killer",
    ["Все имена"]="All names", ["Стр. %d / %d"]="Page %d / %d",
})

local W,H,N,STEP=884,546,61,0.5
local X,Y,PITCH,STRIDE=246,230,10,57
local field={0.089,0.075,0.064}
local panel={0.14,0.116,0.095}
local warm={0.18,0.136,0.099}
local brass={0.40,0.293,0.17}
local hair={0.265,0.224,0.175}
local cream={1.0,0.94,0.82}
local muted={0.78,0.714,0.625}
local amber={1,0.77,0.36}
local mint={0.47,0.85,0.78}
local coral={1,0.54,0.43}
local seen={0.20,0.60,0.55}
local lock={0.90,0.32,0.23}
local hover={0.29,0.224,0.14}

local function place(o,parent,x,y,w,h)
    o:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y);o:SetSize(w,h)
    return o
end
local function rect(f,x,y,w,h,color,layer)
    local t=place(f:CreateTexture(nil,layer or "ARTWORK"),f,x,y,w,h)
    t:SetColorTexture(unpack(color))
    return t
end
local function text(f,x,y,w,size,color,value,align,h)
    local l=place(f:CreateFontString(nil,"OVERLAY"),f,x,y,w,h or size+5)
    S.Font(l,size);l:SetTextColor(unpack(color));l:SetJustifyH(align or "LEFT")
    l:SetJustifyV("MIDDLE");l:SetWordWrap(h~=nil);l:SetText(value or "")
    return l
end
local function show(widget,condition)
    if condition then widget:Show() else widget:Hide() end
end
local function fit(widget,value,size)
    local limit=widget:GetWidth()-2
    local measure=U.measure
    S.Font(measure,size)
    local function fits(s)
        measure:SetText(s)
        local width=S.Number(S.Read(measure.GetStringWidth,measure))
        return (width and width>0 and width or S.NoteLength(s)*size*0.68)<=limit
    end
    if fits(value) then widget:SetText(value);return end
    local parts={}
    for c in value:gmatch("[^\128-\191][\128-\191]*") do parts[#parts+1]=c end
    local a,b=0,#parts
    while a<b do
        local m=math.ceil((a+b)/2)
        if fits(table.concat(parts,"",1,m).."...") then a=m else b=m-1 end
    end
    widget:SetText(table.concat(parts,"",1,a).."...")
end
local function leave(b)
    if GameTooltip and S.Read(GameTooltip.GetOwner,GameTooltip)==b then GameTooltip:Hide() end
    b:Paint(false)
end
local function button(f,x,y,w,h,title,action)
    local b=place(CreateFrame("Button",nil,f),f,x,y,w,h)
    b.fill=rect(b,0,0,w,h,panel,"BACKGROUND")
    b.trim=rect(b,0,h-2,w,2,hair,"BORDER")
    b.caption=text(b,3,math.floor((h-17)/2),w-6,12,cream,title,"CENTER")
    function b:Paint(over)
        self.fill:SetColorTexture(unpack(over and hover or self.selected and warm or panel))
        self.trim:SetColorTexture(unpack(self.selected and amber or over and brass or hair))
        self.caption:SetTextColor(unpack(self.selected and amber or cream))
    end
    b:SetScript("OnEnter",function(self) self:Paint(true) end)
    b:SetScript("OnLeave",leave);b:SetScript("OnHide",leave)
    b:SetScript("OnClick",action)
    return b
end
local function tooltip(b,title,note)
    if not GameTooltip then return end
    GameTooltip:SetOwner(b,"ANCHOR_RIGHT");GameTooltip:SetText(title,1,0.86,0.54)
    if note then GameTooltip:AddLine(note,1,0.94,0.83,true) end
    GameTooltip:Show()
end
local function timeLabel(index,positive)
    if not index then return "-" end
    local amount=(N-index)*STEP
    local value=tostring(amount)
    if S.LocaleCode()=="ruRU" then value=value:gsub("%.",",") end
    return string.format(L("%s с"),(amount>0 and not positive and "-" or "")..value)
end
local function distance(slot)
    local r=slot and slot.visible and S.Text(slot.range)
    return r or L("Нет замера")
end
local function moments(track)
    local first,target,alert
    for i=1,N do
        local s=track.slots[i]
        if s then
            if s.visible then
                first=first or i
                if s.targetsMe then target=target or i end
            end
            if s.alert then alert=alert or i end
        end
    end
    return first,target,alert
end

-- A page has a fixed pool of three tracks. Only the data and textures change
-- on paging. Moving the cursor doesn't repaint the 183 timeline samples.
local function trackRow(f,i)
    local y=Y+(i-1)*STRIDE
    local row=button(f,26,y,210,51,"",function(b)
        if b.track==U.focus then U:Focus(nil) else U:Focus(b.track) end
    end)
    row.name=text(row,12,6,188,14,cream)
    row.status=text(row,12,27,105,11,muted)
    row.range=text(row,119,27,81,11,muted,"","RIGHT")
    row:SetScript("OnEnter",function(b)
        b:Paint(true)
        local t=b.track
        if not t then return end
        local slot=t.slots[U.index]
        local lines={S.ClassName(t.class)}
        if t.confirmed then lines[#lines+1]=L("ПОСЛЕДНИЙ УДАР") end
        if slot and slot.visible then
            if slot.killer then lines[#lines+1]=L("К этому моменту противник уже убивал тебя.") end
            if slot.watched then lines[#lines+1]=L("На этот момент в чёрном списке.") end
        end
        lines[#lines+1]=L("Выбери имя для просмотра его событий.")
        tooltip(b,t.name,table.concat(lines,"\n"))
    end)
    local lane=place(CreateFrame("Frame",nil,f),f,X,y,PITCH*N,51)
    row.lane=lane
    rect(lane,0,0,PITCH*N,51,panel,"BACKGROUND")
    rect(lane,0,28,PITCH*N,1,hair,"BORDER")
    row.samples={}
    for n=1,N do
        local x=(n-1)*PITCH
        if (n-1)%10==0 then rect(lane,x+5,0,1,51,hair,"BORDER") end
        local bar=lane:CreateTexture(nil,"ARTWORK")
        bar:SetPoint("BOTTOMLEFT",lane,"BOTTOMLEFT",x+1,9)
        row.samples[n]={bar=bar,mark=rect(lane,x+1,3,8,7,amber,"OVERLAY")}
    end
    return row
end

function U:Focus(track)
    local v=self.view
    if not v then return end
    if track and track.confirmed then track=nil end
    self.focus=track
    local personal=track or v.killer
    local title,name
    local values={}
    if personal then
        name=track and track.name or v.killer
        title=track and "ВЫБРАННЫЙ ИГРОК" or "ПОСЛЕДНИЙ УДАР"
        if track then values[1],values[2],values[3]=moments(track)
        else values[1],values[2],values[3]=v.firstSeen,v.firstTarget,v.firstAlert end
    else
        title=v.dead and "ПОСЛЕДНИЙ УДАР" or "СНИМОК НАБЛЮДЕНИЙ"
        name=L(v.dead and "Имя не подтверждено" or v.mode=="death" and "Нет сводки" or "За 30 секунд")
        values={#v.tracks,0,0}
        for _,t in ipairs(v.tracks) do
            local _,target,alert=moments(t)
            if target then values[2]=values[2]+1 end
            if alert then values[3]=values[3]+1 end
        end
    end
    self.whoTitle:SetText(L(title));self.who.full=name
    fit(self.who.name,name,18)
    self.who.name:SetTextColor(unpack((not track and v.killer) and coral or cream))
    local labels=personal and {"ПЕРВОЕ НАБЛЮДЕНИЕ","ВПЕРВЫЕ В ЦЕЛИ","ПЕРВАЯ ТРЕВОГА"}
        or {"ИМЁН","ВЗЯЛИ В ЦЕЛЬ","С ТРЕВОГАМИ"}
    for i,b in ipairs(self.metrics) do
        b.title:SetText(L(labels[i]))
        b.value:SetText(personal and timeLabel(values[i]) or tostring(values[i]))
        b.index=personal and values[i] or nil
        b:EnableMouse(b.index~=nil)
        b.trim:SetColorTexture(unpack(b.index and brass or hair))
    end
    for _,row in ipairs(self.rows) do
        row.selected=row.track and (row.track==track or (not track and row.track.confirmed))
        row:Paint(false)
    end
end
function U:Page(page)
    local v=self.view
    local pages=math.max(1,math.ceil(#v.tracks/3))
    self.page=math.max(1,math.min(page,pages))
    self.pageLabel:SetText(string.format(L("Стр. %d / %d"),self.page,pages))
    show(self.pageControls,pages>1)
    for i,row in ipairs(self.rows) do
        local t=v.tracks[(self.page-1)*3+i]
        leave(row)
        row.track=t
        show(row,t);show(row.lane,t)
        if t then
            fit(row.name,t.name,14)
            for n,m in ipairs(row.samples) do
                local s=t.slots[n]
                show(m.bar,s and s.visible)
                if s and s.visible then
                    m.bar:SetSize(PITCH-1,s.targetsMe and 30 or 14)
                    m.bar:SetColorTexture(unpack(s.targetsMe and lock or seen))
                end
                show(m.mark,s and s.alert)
            end
        end
    end
    local count=math.min(3,#v.tracks-(self.page-1)*3)
    self.cursor:SetHeight(math.max(1,count*STRIDE))
    self.seek:SetHeight(26+count*STRIDE)
    self:Focus(nil)
    self:Seek(self.index)
end

function U:Seek(index)
    if not self.view then return end
    self.index=math.min(N,math.max(1,math.floor(index+0.5)))
    local n=self.index
    if not self.playing then self.play.caption:SetText(L(n==N and "Повторить" or "Воспроизвести")) end
    self.position:SetText(timeLabel(n,true))
    self.untilLabel:SetText(L(n==N and "КОНЕЦ ЗАПИСИ" or self.view.dead and "ДО СМЕРТИ" or "ДО СНИМКА"))
    self.cursor:ClearAllPoints()
    self.cursor:SetPoint("TOPLEFT",self.seek,"TOPLEFT",(n-1)*PITCH+4,-20)
    local visible,aimed,alerts,reason,name=0,0,0
    for _,t in ipairs(self.view.tracks) do
        local s=t.slots[n]
        if s then
            if s.visible then visible=visible+1;if s.targetsMe then aimed=aimed+1 end end
            if s.alert then alerts=alerts+1;reason=s.reason;name=t.name end
        end
    end
    for _,row in ipairs(self.rows) do
        local t=row.track
        if t then
            local s=t.slots[n]
            if GameTooltip and GameTooltip:IsShown() and S.Read(GameTooltip.GetOwner,GameTooltip)==row then
                row:GetScript("OnEnter")(row)
            end
            local present=s and s.visible
            local inSight=present and s.targetsMe
            local col=inSight and coral or present and mint or muted
            row.status:SetText(L(inSight and "Ты в цели" or present and "Был виден" or "Нет наблюдения"))
            row.status:SetTextColor(unpack(col))
            row.range:SetText(present and distance(s) or "")
            row.range:SetTextColor(unpack(col))
        end
    end
    self.seen:SetText(string.format(L("В поле зрения  %d"),visible))
    self.locked:SetText(string.format(L("Выбрали тебя целью  %d"),aimed))
    self.alert:SetTextColor(unpack(alerts>0 and amber or muted))
    local status=alerts==0 and L("Сигналов в кадре нет")
        or alerts==1 and reason and (L("Тревога").."  /  "..reason.."  /  "..name)
        or string.format(L("Тревоги по именам  %d"),alerts)
    fit(self.alert,status,12)
end
function U:Jump(direction)
    if not self.view then return end
    self:Play(false)
    local nextIndex=direction>0 and N or 1
    for _,n in ipairs(self.view.events) do
        if direction>0 and n>self.index then nextIndex=n;break end
        if direction<0 and n<self.index then nextIndex=n end
    end
    self:Seek(nextIndex)
end
local function scrub()
    local x=S.Number(S.Read(GetCursorPosition))
    local scale=S.Number(S.Read(U.seek.GetEffectiveScale,U.seek))
    local left=S.Number(S.Read(U.seek.GetLeft,U.seek))
    if x and scale and scale>0 and left then
        local n=math.floor((x/scale-left)/PITCH)+1
        n=math.min(N,math.max(1,n))
        if U.index~=n then U:Seek(n) end
    end
end
local function tick(_,elapsed)
    if U.scrubbing then
        if S.Read(IsMouseButtonDown,"LeftButton")==false then U.scrubbing=nil;U:Play(false)
        else scrub() end
        return
    end
    if not U.playing then return end
    U.time=U.time+elapsed*U.speed
    local steps=math.floor(U.time/STEP)
    if steps<1 then return end
    U.time=U.time-steps*STEP
    U:Seek(U.index+steps)
    if U.index==N then U:Play(false) end
end
function U:Play(playing)
    if not self.view or #self.view.tracks==0 then playing=false end
    if playing and self.index==N then self:Seek(math.min(N-1,self.view.start or 1)) end
    self.playing=playing;self.time=0
    self.frame:SetScript("OnUpdate",playing and tick or nil)
    self.play.caption:SetText(L(playing and "Пауза" or self.index==N and "Повторить" or "Воспроизвести"))
end

local function summary(f)
    local who=button(f,26,89,255,68,"",function() U:Focus(nil) end)
    U.who=who
    U.whoTitle=text(who,14,9,227,11,muted)
    who.name=text(who,14,29,227,18,cream)
    who:SetScript("OnEnter",function(b)
        b:Paint(true)
        tooltip(b,b.full,U.focus and L(U.view.killer and "Снова к убийце" or "Все имена"))
    end)
    U.metrics={}
    for i,c in ipairs({mint,coral,amber}) do
        local x=286+192*(i-1)
        local b=button(f,x,89,187,68,"",function(btn)
            if btn.index then U:Play(false);U:Seek(btn.index) end
        end)
        U.metrics[i]=b
        b.title=text(b,11,9,165,11,muted)
        b.value=text(b,11,27,165,22,c)
        b:SetScript("OnEnter",function(btn)
            btn:Paint(true)
            if btn.index then tooltip(btn,L("Перейти к моменту на шкале")) end
        end)
    end
end
local function timeline(f)
    local a=place(CreateFrame("Frame",nil,f),f,0,0,W,H)
    U.chart=a
    U.position=text(a,26,178,101,24,cream)
    U.untilLabel=text(a,128,187,110,11,muted)
    for i,entry in ipairs({{"Был виден",seen,14,7},{"Ты в цели",lock,14,14},{"Тревога",amber,8,8},{"Нет наблюдения",hair,14,2}}) do
        local x=X+(i-1)*154
        rect(a,x,181-math.floor(entry[4]/2),entry[3],entry[4],entry[2])
        text(a,x+21,173,130,11,cream,L(entry[1]))
    end
    for i=0,6 do
        local x=X+i*100+5
        text(a,x-18,202,36,11,muted,tostring(i*5-30),"CENTER")
    end
    U.rows={}
    for i=1,3 do U.rows[i]=trackRow(a,i) end
    local seek=place(CreateFrame("Frame",nil,a),a,X,Y-26,PITCH*N,196)
    U.seek=seek
    seek:EnableMouse(true);seek:EnableMouseWheel(true)
    seek:SetFrameLevel(a:GetFrameLevel()+3)
    local cursor=place(CreateFrame("Frame",nil,seek),seek,0,20,2,171)
    U.cursor=cursor
    rect(cursor,-3,0,8,4,cream)
    local line=cursor:CreateTexture(nil,"OVERLAY")
    line:SetAllPoints(cursor);line:SetColorTexture(unpack(cream))
    seek:SetScript("OnMouseDown",function(_,key)
        if key~="LeftButton" then return end
        U:Play(false);U.scrubbing=true;scrub()
        U.frame:SetScript("OnUpdate",tick)
    end)
    seek:SetScript("OnMouseUp",function(_,key)
        if key=="LeftButton" and U.scrubbing then
            scrub();U.scrubbing=nil;U:Play(false)
        end
    end)
    seek:SetScript("OnMouseWheel",function(_,delta)
        if U.scrubbing then return end
        U:Play(false);U:Seek(U.index+(delta>0 and -1 or 1))
    end)
    rect(a,26,406,832,35,warm,"BACKGROUND")
    U.seen=text(a,38,415,185,12,mint)
    U.locked=text(a,223,415,188,12,coral)
    U.alert=text(a,420,415,425,12,amber,"","RIGHT")
    U.play=button(a,26,454,156,34,"",function() U:Play(not U.playing) end)
    U.play.selected=true;U.play:Paint(false)
    U.back=button(a,188,454,115,34,L("< Событие"),function() U:Jump(-1) end)
    U.next=button(a,309,454,115,34,L("Событие >"),function() U:Jump(1) end)
    U.rate=button(a,430,454,62,34,"1x",function(b)
        U.speed=U.speed==1 and 2 or U.speed==2 and 0.5 or 1
        b.caption:SetText(U.speed.."x")
    end)
    local pc=place(CreateFrame("Frame",nil,a),a,645,454,213,34)
    U.pageControls=pc
    U.prevPage=button(pc,0,0,38,34,"<",function() U:Page(U.page-1) end)
    U.pageLabel=text(pc,43,9,127,12,cream,"","CENTER")
    U.nextPage=button(pc,175,0,38,34,">",function() U:Page(U.page+1) end)
    U.instructions=text(a,26,502,567,11,muted,"",nil,30)
    U.hint=text(a,597,502,261,11,muted,"","RIGHT",30)
    local empty=place(CreateFrame("Frame",nil,f),f,26,185,832,305)
    U.empty=empty
    rect(empty,0,0,832,305,panel,"BACKGROUND")
    U.emptyTitle=text(empty,34,74,764,20,cream,"","CENTER")
    U.emptyHint=text(empty,145,111,542,13,muted,"","CENTER",54)
    U.tryDemo=button(empty,326,191,180,36,L("Пример"),function() U:Show("demo") end)
    U.tryDemo.selected=true;U.tryDemo:Paint(false)
end
function U:Build()
    if self.frame then return end
    local id=addon.."Replay"
    local f=CreateFrame("Frame",id,UIParent,"BackdropTemplate")
    self.frame=f;f:Hide()
    local white="Interface\\Buttons\\WHITE8X8"
    f:SetBackdrop({bgFile=white,edgeFile=white,edgeSize=2})
    f:SetBackdropColor(unpack(field));f:SetBackdropBorderColor(unpack(brass))
    f.panelWidth,f.panelHeight=W,H
    f:SetSize(W,H);f:SetPoint("CENTER",UIParent,"CENTER",0,0)
    f:SetFrameStrata("DIALOG");f:SetClampedToScreen(true);f:EnableMouse(true)
    f:SetMovable(true);f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function() f:StartMoving() end)
    f:SetScript("OnDragStop",function() f:StopMovingOrSizing() end)
    f.primaryPanel=true
    local p=S.Panels
    p.windows=p.windows or {};table.insert(p.windows,f)
    p:RegisterPrimaryWindow(f)
    if type(UISpecialFrames)=="table" then table.insert(UISpecialFrames,id) end
    self.measure=f:CreateFontString(nil,"OVERLAY");self.measure:Hide()
    for i,h in ipairs({6,12,17,9,13}) do rect(f,26+(i-1)*5,29-math.floor(h/2),3,h,amber) end
    text(f,58,21,255,11,amber,"GANKMARK    /    "..L("ПОВТОР"))
    self.heading=text(f,26,42,369,24,cream,L("Последние 30 секунд"))
    self.close=button(f,824,16,34,32,"x",function() U:Hide() end)
    self.modes={}
    for _,tab in ipairs({{"live","Сейчас",406,85},{"death","Перед смертью",496,130},
        {"clip","Закладка",631,96},{"demo","Пример",732,79}}) do
        local mode=tab[1]
        self.modes[mode]=button(f,tab[3],16,tab[4],32,L(tab[2]),function() U:Show(mode) end)
    end
    self.stamp=text(f,410,57,448,11,muted,"","RIGHT")
    summary(f);timeline(f)
    f:SetScript("OnShow",function() p:ActivatePrimaryWindow(f) end)
    f:SetScript("OnHide",function()
        f:StopMovingOrSizing();U.scrubbing=nil;U:Play(false)
        U.view=nil;U.focus=nil;U.who.full=nil;leave(U.who)
        U.who.name:SetText("");U.stamp:SetText("");U.measure:SetText("");U.alert:SetText("")
        for _,r in ipairs(U.rows) do leave(r);r.track=nil;r.name:SetText("");r.range:SetText("") end
    end)
end
function U:Hide()
    if self.frame then self.frame:Hide() end
end
-- A delayed recap may identify the killer while its frozen clip is open.
-- Only the same death may update this player. Keep playback and cursor intact.
function U:Confirm(id)
    local v=self.view
    if not id or not v or v.mode~="death" or not v.dead or id~=v.id or v.killer
        or not self.frame:IsShown() then return end
    local current=S.ReplayView:Build("death")
    if self.view~=v or current.id~=id or not current.killer then return end
    self.view=current
    self:Page(self.page)
end
function U:Show(mode)
    local v=S.ReplayView:Build(mode)
    self:Build()
    self.view=v;self.scrubbing=nil;self.speed=1
    self.index=v.firstTarget or v.firstAlert or v.start or 1
    self.rate.caption:SetText("1x");self:Play(false)
    for key,b in pairs(self.modes) do b.selected=key==v.mode;b:Paint(false) end
    local stamp=v.mode=="demo" and L("ПРИМЕР  /  Вымышленные данные")
        or v.at and S.Text(S.Read(date,"%H:%M:%S",v.at)) or L("Стоп-кадр")
    self.stamp:SetTextColor(unpack(v.mode=="demo" and amber or muted))
    fit(self.stamp,stamp..(v.zone and "    /    "..v.zone or ""),11)
    self:Page(1)
    local empty=#v.tracks==0
    show(self.empty,empty);show(self.chart,not empty)
    if empty then
        local absent=v.mode=="death" and not v.dead
        self.emptyTitle:SetText(L(v.mode=="clip" and (S.db.enabled and "Пока нет закладки" or "Включи наблюдение для закладок")
            or absent and "Нет записи перед смертью" or "В этом отрывке нет имён"))
        self.emptyHint:SetText(L(v.mode=="clip" and "Нажми колёсико мыши на значке у миникарты или введи /gankmark clip. Последние 30 секунд сохранятся до конца сеанса. Новая закладка заменит старую."
            or not S.db.enabled and "Наблюдение выключено. Чтобы посмотреть, как работает повтор, нажми «Пример»."
            or absent and not S.db.rememberDeaths and "Память о смертях выключена. Доступны текущий снимок и пример."
            or absent and "Здесь будет последняя запись перед смертью за сеанс. Можно открыть текущий снимок или пример."
            or "Для повтора нужны наблюдения с открытыми именами. Посмотри пример или обнови снимок позже."))
    end
    self.instructions:SetText(L(v.truncated and "Часть данных не попала в запись. Шаг 0,5 с, время примерное."
        or "Щёлкни по шкале или листай колёсиком. Время примерное, шаг 0,5 с."))
    self.hint:SetText(L(v.mode=="live" and "Нажми «Сейчас», чтобы обновить снимок."
        or v.mode=="clip" and "Новая закладка заменит эту."
        or "Нажми на имя, чтобы увидеть его события."))
    S.Panels:ScaleWindows()
    self.frame:Show()
end
