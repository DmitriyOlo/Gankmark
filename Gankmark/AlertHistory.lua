local _,S=...
local L=S.L
local H={entries={},serial=0,page=1}
S.AlertHistory=H
local LIMIT,PAGE=30,5

S.RegisterLocale({
    ["Тревог за сеанс пока нет"]="No alerts this session",
    ["Пропустил предупреждение? Здесь останутся имена из последних тревог, включая групповые."]="Missed an alert? This list keeps the names from recent alerts, including grouped sightings.",
    ["Важных тревог пока нет"]="No important alerts yet",
    ["Здесь видны метки опасности, прежние убийцы, выбор тебя целью и замеченная скрытность."]="This filter includes your watch list, past killers, targeting and observed stealth.",
    ["Последние 30 записей за сеанс"]="Last 30 entries this session",
    ["Время местное. Показаны сведения на момент тревоги."]="Local time. Details reflect the moment of the alert.",
    ["Был в твоём чёрном списке"]="Was on your watch list",
    ["Нет досье"]="No dossier",
    ["В архиве нет досье на это имя."]="No dossier is available for this name.",
    ["Ещё один игрок из того же предупреждения."]="Another player in the same alert.",
    ["При тревоге"]="At the time of the alert",
    ["Смертей от этого игрока к тому моменту: "]="Deaths to this player by then: ",
    ["Обновить +%d"]="Refresh +%d",
})

local function object(value)
    value=S.Public(value)
    if type(value)=="table" then return value end
end

-- Delivery is the only writer. A snapshot never retains the source record,
-- a unit handle, a GUID, personal writing or a reference to saved data.
local function snapshot(data,kind,clock,secondary)
    local name=S.Text(data.name)
    if not S.ValidName(name) or S.Public(data.demo)==true then return end
    local victim=object(data.knownKiller)
    local deaths=victim and S.Number(victim.count)
    if deaths and (deaths<1 or deaths~=math.floor(deaths)) then deaths=nil end
    local targeted=S.Public(data.targetsMe)==true or kind=="target" or kind=="closing"
    local watched=S.Public(data.watched)==true
    local level=S.Number(data.level)
    local class=S.Text(data.classFile)
    if class and (#class>16 or not class:match("^[A-Z]+$")) then class=nil end
    local reason=kind=="stealth" and "Замечена скрытность" or kind=="friendly" and "Знакомый союзник"
        or kind=="closing" and "Ты в цели, дистанция сократилась"
        or targeted and "Выбрал тебя целью" or kind=="near" and "Сократилась дистанция" or deaths and "Раньше убивал тебя"
        or watched and "Был в твоём чёрном списке" or kind=="return" and "Повторная встреча" or "Встреча"
    return {name=name,clock=clock,reason=reason,class=class,secondary=secondary,
        level=level and level>0 and level<=999 and level==math.floor(level) and level or nil,
        range=S.Text(S.CleanText(data.rangeText,64)),deaths=deaths,watched=watched,targeted=targeted,
        important=targeted or watched or deaths~=nil or kind=="stealth" or kind=="near"}
end

function H:Record(context,category)
    context=object(context)
    if not context or S.Public(context.demo)==true then return 0 end
    local clock=S.Text(S.Read(date,"%H:%M:%S"))
    if not clock or not clock:match("^%d%d:%d%d:%d%d$") then clock="--:--" end
    local batch,seen={},{}
    local function add(data,kind,secondary)
        local item=snapshot(data,kind,clock,secondary)
        if item and not seen[item.name] then
            seen[item.name]=true
            batch[#batch+1]=item
        end
    end
    add(context,S.Text(context.kind) or S.Text(category),false)
    local others=object(context.others)
    if others then
        for i=1,5 do
            local other=object(others[i])
            local data=other and object(other.context)
            if data and S.ValidName(other.name) and S.Text(other.name)==S.Text(data.name) then
                add(data,S.Text(other.kind) or S.Text(data.kind),true)
            end
        end
    end
    for i=#batch,1,-1 do
        table.insert(self.entries,1,batch[i])
        if #self.entries>LIMIT then table.remove(self.entries) end
    end
    self.serial=self.serial+#batch
    if #batch>0 and S.Session and S.Session.OnAlert then S.Session:OnAlert(batch) end
    return #batch
end

local function hasDossier(item)
    local profile=S.Book and S.Book.Open and S.Memory and object(S.Read(S.Memory.Get,item.name))
    return profile and S.Text(profile.name)==item.name
end

local function description(item,compact)
    local class=item.class and S.ClassName(item.class) or ""
    if item.level then class=class~="" and (class.." "..item.level) or (item.level..L(" ур.")) end
    local info=L(item.reason)
    if item.deaths and item.reason=="Раньше убивал тебя" then info=info.." ("..item.deaths..")" end
    -- In a single line, preserve both facts and the measured distance.
    -- The class icon remains visible and the tooltip has full metadata.
    if class~="" and not (compact and item.reason=="Ты в цели, дистанция сократилась") then
        info=info.."  /  "..class
    end
    if item.range then
        info=info.."  /  "..item.range..(item.range:match("^%d+%-%d+$") and L(" ярд") or "")
    end
    return info
end

local function leave(row)
    if GameTooltip and GameTooltip:GetOwner()==row then GameTooltip:Hide() end
    row.pinned=nil
    row.paper:SetColorTexture(0.96,0.91,0.79,0.88)
end

local function enter(row)
    local item=row.item
    if not item then return end
    row.pinned=item
    row.paper:SetColorTexture(1,0.96,0.84,1)
    if not GameTooltip then return end
    GameTooltip:SetOwner(row,"ANCHOR_RIGHT")
    GameTooltip:SetText(item.name,1,0.86,0.55)
    GameTooltip:AddLine(L("При тревоге").."  /  "..item.clock,0.84,0.79,0.67,true)
    GameTooltip:AddLine(description(item),1,0.94,0.82,true)
    if item.deaths and item.reason~="Раньше убивал тебя" then
        GameTooltip:AddLine(L("Смертей от этого игрока к тому моменту: ")..item.deaths,1,0.67,0.48,true)
    end
    if item.watched and item.reason~="Был в твоём чёрном списке" then GameTooltip:AddLine(L("Был в твоём чёрном списке"),1,0.76,0.5,true) end
    if item.secondary then GameTooltip:AddLine(L("Ещё один игрок из того же предупреждения."),0.84,0.79,0.67,true) end
    GameTooltip:AddLine(hasDossier(item) and L("Открыть досье") or L("В архиве нет досье на это имя."),0.94,0.81,0.52,true)
    GameTooltip:Show()
end

local function open(row)
    local item=row.item
    if not item or (row.pinned and row.pinned~=item) then return end
    if not hasDossier(item) then row.action:SetText(L("Нет досье"));return end
    leave(row)
    S.Book:Open(item.name,nil,{key="recent",importantOnly=H.importantOnly,page=H.page,anchor=item})
end

function H:ReturnToList(path)
    S.Panels:ShowRecentAlerts()
    self.importantOnly=path.importantOnly==true
    self.page=path.page
    -- Match the immutable notification, even when the same player recurs.
    for index,item in ipairs(self.importantOnly and self.important or self.all) do
        if item==path.anchor then self.page=math.ceil(index/PAGE);break end
    end
    self:Render()
end

local function bind(row,item)
    if not item then row.item=nil;row:Hide();return end
    row.item=item
    row.clock:SetText(item.clock:sub(1,5))
    row.title:SetText(item.name)
    row.info:SetText(description(item,true))
    row.action:SetText(hasDossier(item) and L("Досье >") or L("Нет досье"))
    if item.important then row.stripe:SetColorTexture(0.59,0.20,0.10,1)
    else row.stripe:SetColorTexture(0.17,0.38,0.37,1) end
    if S.UI and S.UI.ClassIcon then S.UI:ClassIcon(row,item.class,true) end
    row:Show()
end

-- A page is a reading surface. New arrivals only light up Refresh, including
-- while a dossier link is under the pointer. Pagination stays on its snapshot.
function H:Render()
    local list=self.importantOnly and self.important or self.all
    local pages=math.max(1,math.ceil(#list/PAGE))
    self.page=math.max(1,math.min(pages,self.page))
    self.allButton:SetCaption(L("Все").."  "..#self.all)
    self.importantButton:SetCaption(L("Важные").."  "..#self.important)
    self.allButton:SetActive(not self.importantOnly)
    self.importantButton:SetActive(self.importantOnly==true)
    self.position:SetText(self.page.." / "..pages)
    if self.page>1 then self.prev:Show() else self.prev:Hide() end
    if self.page<pages then self.next:Show() else self.next:Hide() end
    if #list==0 then
        self.emptyTitle:SetText(self.importantOnly and L("Важных тревог пока нет") or L("Тревог за сеанс пока нет"))
        self.emptyInfo:SetText(self.importantOnly and L("Здесь видны метки опасности, прежние убийцы, выбор тебя целью и замеченная скрытность.")
            or L("Пропустил предупреждение? Здесь останутся имена из последних тревог, включая групповые."))
        self.emptyTitle:Show();self.emptyInfo:Show();self.position:Hide()
    else self.emptyTitle:Hide();self.emptyInfo:Hide();self.position:Show() end
    for i,row in ipairs(self.rows) do bind(row,list[(self.page-1)*PAGE+i]) end
end

function H:Refresh(reset)
    if not self.section then return end
    if not reset and S.Read(self.section.IsVisible or self.section.IsShown,self.section)~=true then return end
    if reset or not self.all then
        self.page,self.all,self.important=1,{},{}
        for _,item in ipairs(self.entries) do
            self.all[#self.all+1]=item
            if item.important then self.important[#self.important+1]=item end
        end
        self.loaded=self.serial
        self:Render()
    end
    if not reset and self.notified==self.serial then return end
    self.notified=self.serial
    local count=self.serial-self.loaded
    self.refresh:SetCaption(count>0 and string.format(L("Обновить +%d"),math.min(count,LIMIT)) or L("Обновить"))
    self.refresh:SetActive(count>0)
end

function H:Build(section,label,button)
    if self.section then return end
    self.section=section
    self.allButton=button(section,"",0,0,110,function() H.importantOnly=false;H.page=1;H:Render() end)
    self.importantButton=button(section,"",117,0,140,function() H.importantOnly=true;H.page=1;H:Render() end)
    self.refresh=button(section,L("Обновить"),264,0,140,function() H:Refresh(true) end)
    self.emptyTitle=label(section,"",20,-117,14,364);self.emptyTitle:SetJustifyH("CENTER")
    self.emptyInfo=label(section,"",24,-148,12,356);self.emptyInfo:SetJustifyH("CENTER")
    self.rows={}
    for i=1,PAGE do
        local row=CreateFrame("Button",nil,section);self.rows[i]=row
        row:SetSize(404,43);row:SetPoint("TOPLEFT",section,"TOPLEFT",0,-38-(i-1)*47)
        row.paper=row:CreateTexture(nil,"BACKGROUND");row.paper:SetAllPoints(row)
        row.stripe=row:CreateTexture(nil,"ARTWORK");row.stripe:SetSize(3,43);row.stripe:SetPoint("LEFT",row,"LEFT",0,0)
        local tile=row:CreateTexture(nil,"BORDER");tile:SetSize(30,30);tile:SetPoint("TOPLEFT",row,"TOPLEFT",55,-6)
        tile:SetColorTexture(0.23,0.17,0.11,1)
        row.icon=row:CreateTexture(nil,"ARTWORK");row.icon:SetSize(28,28);row.icon:SetPoint("CENTER",tile,"CENTER",0,0)
        local function line(x,y,size,width,align)
            local f=label(row,"",x,y,size,width);f:SetWordWrap(false);f:SetHeight(size+3)
            if align then f:SetJustifyH(align) end
            return f
        end
        row.classFallback=line(55,-14,11,30,"CENTER");row.classFallback:SetTextColor(1,0.90,0.65);row.classFallback:SetText("?")
        row.clock=line(6,-14,11,46,"CENTER")
        row.title=line(94,-5,13,227);row.title:SetTextColor(0.16,0.12,0.08)
        row.action=line(323,-6,11,72,"RIGHT");row.action:SetTextColor(0.43,0.19,0.09)
        row.info=line(94,-24,11,301)
        row:SetScript("OnEnter",enter);row:SetScript("OnLeave",leave);row:SetScript("OnHide",leave)
        row:SetScript("OnClick",open);leave(row);row:Hide()
    end
    label(section,L("Последние 30 записей за сеанс"),0,-287,11,240)
    self.prev=button(section,"<",248,-279,38,function() H.page=H.page-1;H:Render() end)
    self.position=label(section,"",286,-286,12,80);self.position:SetJustifyH("CENTER")
    self.next=button(section,">",366,-279,38,function() H.page=H.page+1;H:Render() end)
    label(section,L("Время местное. Показаны сведения на момент тревоги."),0,-320,11,404)
    section:SetScript("OnShow",function() H:Refresh(true) end)
    section:SetScript("OnHide",function()
        H.all,H.important,H.importantOnly=nil,nil,false
        for _,row in ipairs(H.rows) do row.item=nil;leave(row) end
    end)
end
