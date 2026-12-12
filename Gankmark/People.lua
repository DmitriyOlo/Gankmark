local addonName,S=...
local L=S.L or function(text) return text end
-- Personal notification preferences are separate from observations, notes and
-- manual danger tags. Nothing here targets a unit or sends a chat message.
local P={sessionMuted={},seen={},groups={},cooldown={},GAP=300,ABSENCE=30}
S.People=P
local function object(value) value=S.Public(value);return type(value)=="table" and value or nil end
local function field(t,key) return t and S.Public(t[key]) or nil end
local function wall()
    local at=S.Number(S.Read(GetServerTime)) or S.Number(S.Read(time))
    return at and at>=946684800 and at<=4102444800 and math.floor(at) or nil
end
function P.Sanitize(input)
    local result={}
    for key,value in pairs(object(input) or {}) do
        local name=S.Text(key);value=object(value)
        if S.ValidName(name) and value then
            local item={}
            if field(value,"mutePermanent")==true then item.mutePermanent=true end
            local untilAt=S.Number(field(value,"muteUntil"))
            if untilAt and untilAt>=946684800 and untilAt<=4102444800 then item.muteUntil=math.floor(untilAt) end
            if field(value,"remind")==true then item.remind=true end
            if next(item) then result[name]=item end
        end
    end
    return result
end
function P.NormalizeSettings(result,input)
    result.peoplePrefs=P.Sanitize(field(object(input),"peoplePrefs"))
end
local function preference(name,create)
    if not S.db or not S.ValidName(name) then return end
    if not object(S.db.peoplePrefs) then if not create then return end;S.db.peoplePrefs={} end
    local pref=object(S.db.peoplePrefs[name])
    if not pref and create then pref={};S.db.peoplePrefs[name]=pref end
    return pref
end
local function prune(name)
    local pref=preference(name)
    if pref and not next(pref) then S.db.peoplePrefs[name]=nil end
end
function P.Muted(name)
    if not S.ValidName(name) then return false end
    if P.sessionMuted[name] then return true,"session" end
    local pref=preference(name)
    if not pref then return false end
    if pref.mutePermanent==true then return true,"permanent" end
    local untilAt=S.Number(pref.muteUntil)
    local at=wall()
    if untilAt and at and untilAt>at then return true,"15m",untilAt-at end
    return false
end
function P.SetMute(name,mode)
    if not S.ValidName(name) or not S.db then return false end
    if mode~="15m" and mode~="session" and mode~="permanent" and mode~="off" then return false end
    local at=mode=="15m" and wall()
    if mode=="15m" and not at then return false,L("Время клиента недоступно. Выбери «До перезагрузки UI».") end
    local pref=preference(name,true)
    pref.mutePermanent=nil;pref.muteUntil=nil;P.sessionMuted[name]=nil
    if mode=="permanent" then pref.mutePermanent=true
    elseif mode=="session" then P.sessionMuted[name]=true
    elseif mode=="15m" then pref.muteUntil=at+900 end
    prune(name);P.RefreshPanel();return true
end
function P.AllowsAlert(record,kind)
    local r=object(record)
    if not r or not S.ValidName(field(r,"name")) then return false end
    -- Muting ordinary sightings never suppresses explicit danger evidence.
    if kind=="target" or kind=="attack" or field(r,"targetsMe")==true then return true end
    if S.Features and ((S.Features.IsWatched and S.Features.IsWatched(r))
        or (S.Features.IsKnownKiller and S.Features.IsKnownKiller(r))) then return true end
    return not P.Muted(r.name)
end
function P.SetReminder(name,on)
    if not S.ValidName(name) or not S.db then return false end
    local pref=preference(name,true);pref.remind=on==true or nil
    if not on then P.seen[name]=nil;P.groups[name]=nil;P.cooldown[name]=nil end
    prune(name);P.RefreshPanel();return true
end
local function exactUnit(unit,friendly)
    if not S.Text(unit) or S.Read(UnitExists,unit)~=true or S.Read(UnitIsPlayer,unit)~=true
        or S.Read(UnitIsUnit,unit,"player")==true then return end
    local guid=S.Text(S.Read(UnitGUID,unit))
    if not guid or not guid:match("^Player%-%w[%w%-]*$") then return end
    if friendly and (S.Read(UnitIsFriend,"player",unit)~=true or S.Read(UnitCanAttack,"player",unit)~=false) then return end
    if S.Read(UnitIsConnected,unit)==false then return end
    local name=S.FullName(unit)
    if not S.ValidName(name) or S.Text(S.Read(UnitGUID,unit))~=guid or S.FullName(unit)~=name then return end
    return name,guid
end
P.UnitName=exactUnit
local function notificationsOn()
    return S.db and S.db.enabled and not S.db.background and S.db.profile=="all"
        and not (S.Context and S.Context.Muted and S.Context:Muted())
end
function P.Observe(tokens,groupTokens,now)
    if not S.db or not S.db.enabled then return end
    now=S.Number(now) or S.Now()
    local current,group={},{}
    local function add(unit,inGroup)
        local name=exactUnit(unit,true)
        local pref=name and preference(name)
        if not pref or not pref.remind then return end
        if inGroup then group[name]=true end
        if inGroup or S.Read(UnitIsVisible,unit)==true then current[name]=true end
    end
    for _,unit in ipairs(tokens or {}) do add(unit,false) end
    for _,unit in ipairs(groupTokens or {}) do add(unit,true) end
    local candidates={}
    for name in pairs(current) do
        local previous=P.seen[name]
        local joined=group[name] and not P.groups[name]
        local appeared=not previous or now<previous or now-previous>=P.ABSENCE
        local last=P.cooldown[name]
        if (joined or appeared) and (not last or now<last or now-last>=P.GAP)
            and not P.Muted(name) and notificationsOn()
            and not (S.Alerts and S.Alerts.IsDuplicate and S.Alerts:IsDuplicate("friendly",name,2,now)) then
            candidates[#candidates+1]={name=name,joined=joined==true}
        end
        P.seen[name]=now
    end
    P.groups=group
    -- Keep only opted-in runtime identities; these are never history records.
    for name in pairs(P.seen) do if not preference(name) or not preference(name).remind then P.seen[name]=nil end end
    table.sort(candidates,function(a,b) if a.joined~=b.joined then return a.joined end;return a.name<b.name end)
    if #candidates>0 and type(S.Alert)=="function" then
        local first=candidates[1]
        local note=S.CleanNote(S.db.notes and S.db.notes[first.name])
        local reason=first.joined and L("В твоей группе") or L("Дружелюбный игрок замечен")
        local detail=reason..(note~="" and (" / "..S.CleanText(note,180)) or "")
        local context={name=first.name,kind="friendly",eventKind="friendly",note=note,detail=reason,friendly=true,
            cohortCount=#candidates,otherCount=#candidates-1,others={}}
        -- The banner and recent-alert history can expose five secondary names.
        local visible=math.min(6,#candidates)
        for i=2,visible do
            local name=candidates[i].name
            context.others[#context.others+1]={name=name,kind="friendly",context={name=name,kind="friendly",friendly=true}}
        end
        local delivered=S.Alert(false,first.joined and L("ЗНАКОМЫЙ ИГРОК В ГРУППЕ") or L("ЛИЧНОЕ НАПОМИНАНИЕ"),first.name,2,detail,context)
        -- A higher-priority warning may decline this reminder. It must not
        -- consume a five-minute personal cooldown. Seen/group state still
        -- advances, so suppression cannot cause a retry every scan.
        if delivered~=false then for i=1,visible do P.cooldown[candidates[i].name]=now end end
    end
    return #candidates
end
function P.Tick()
    if not P.menusReady then P.menusReady=P.RegisterMenus() end
    if not S.db then return end
    local now=S.Now()
    if P.nextTick and now<P.nextTick and now>=P.nextTick-1 then return end
    P.nextTick=now+1
    if P.frame and S.Read(P.frame.IsShown,P.frame)==true then P.RefreshPanel() end
    if not S.db.enabled then P.groups={};return end
    local any=false
    for _,pref in pairs(object(S.db.peoplePrefs) or {}) do if type(pref)=="table" and pref.remind then any=true;break end end
    if not any then return end
    local units={"target","mouseover","focus","softfriend"}
    for token in pairs(S.Detection and S.Detection.plates or {}) do units[#units+1]=token end
    local groups={}
    local raid=S.Read(IsInRaid)==true
    local count=S.Number(S.Read(raid and GetNumGroupMembers or GetNumSubgroupMembers)) or 0
    for i=1,math.min(raid and 40 or 4,math.max(0,math.floor(count))) do groups[#groups+1]=(raid and "raid" or "party")..i end
    P.Observe(units,groups,now)
end

local function act(name,kind,origin)
    if not S.ValidName(name) then return false end
    if (kind=="dossier" or kind=="marks") and S.Book then
        if origin and origin.selected==name and S.Book.ResumeOrigin then S.Book:ResumeOrigin(origin)
        else S.Book:Open(name) end
        if kind=="marks" then S.Book:OpenTags(name) end
    elseif kind=="note" and S.Panels then S.Panels:ShowNote(name)
    elseif kind=="actions" then P.Open(name)
    else return false end
    return true
end
P.Action=act
function P.MenuName(context)
    context=object(context);if not context then return end
    local unit=S.Text(field(context,"unit"))
    if unit then return exactUnit(unit) end
    -- Names without a public unit are accepted only when that exact identity
    -- already exists locally. Never reconstruct a surname from a realm field.
    local name=S.Text(field(context,"name"))
    if not S.ValidName(name) then return end
    local fullName=S.Text(field(context,"fullName"))
    local surname=S.Text(field(context,"surname"))
    if fullName and fullName~=name then return end
    if surname and name:sub(-#surname-1)~=" "..surname then return end
    -- This client uses surnames, not realm-qualified identities. Without a
    -- public unit, a server-qualified context cannot be safely projected onto
    -- a local name that merely happens to match.
    if S.Text(field(context,"server")) or S.Text(field(context,"realm")) then return end
    local memory=S.db and object(S.db.memory)
    local relations=S.db and object(S.db.relations)
    local people=relations and object(relations.people)
    if preference(name) or (S.db and S.db.notes and S.db.notes[name])
        or (S.db and S.db.watchlist and S.db.watchlist[name]) or (people and people[name])
        or (memory and memory.people and memory.people[name]) then return name end
end
function P.RegisterMenus()
    if not Menu or type(Menu.ModifyMenu)~="function" then return false end
    P.registeredMenus=P.registeredMenus or {}
    local keys={"MENU_UNIT_PLAYER","MENU_UNIT_TARGET","MENU_UNIT_FOCUS","MENU_UNIT_PARTY","MENU_UNIT_RAID_PLAYER",
        "MENU_UNIT_FRIEND","MENU_UNIT_ENEMY_PLAYER","MENU_UNIT_COMMUNITIES_GUILD_MEMBER"}
    for _,key in ipairs(keys) do
        if not P.registeredMenus[key] then
            local ok=pcall(Menu.ModifyMenu,key,function(_,description,context)
                if not S.db or not description or type(description.CreateButton)~="function" then return end
                local name=P.MenuName(context);if not name then return end
                if type(description.CreateDivider)=="function" then pcall(description.CreateDivider,description) end
                if type(description.CreateTitle)=="function" then pcall(description.CreateTitle,description,"Gankmark") end
                for _,entry in ipairs({{"dossier","Открыть досье"},{"note","Личная пометка"},{"marks","Метки игрока"},{"actions","Уведомления об игроке"}}) do
                    local action=entry[1];local captured=name
                    pcall(description.CreateButton,description,L(entry[2]),function() act(captured,action) end)
                end
            end)
            if ok then P.registeredMenus[key]=true end
        end
    end
    return true
end
function P.Initialize()
    P.sessionMuted={};P.seen={};P.groups={};P.cooldown={};P.nextTick=nil
    P.menusReady=P.RegisterMenus()
end

local function label(parent,text,x,y,width,size)
    local f=parent:CreateFontString(nil,"OVERLAY");S.Font(f,size or 12)
    f:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y);f:SetWidth(width);f:SetJustifyH("LEFT")
    f:SetTextColor(0.22,0.17,0.11);f:SetText(text);return f
end
local function paintButton(b,hover)
    local c=b.selected and {0.30,0.23,0.13,1} or {0.54,0.42,0.23,hover and 0.55 or 0.32}
    b.surface:SetColorTexture(unpack(c))
    b.text:SetTextColor(unpack(b.selected and {0.97,0.91,0.77} or {0.22,0.17,0.11}))
end
local function button(parent,title,x,y,width,action)
    local b=CreateFrame("Button",nil,parent);b:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y);b:SetSize(width,32)
    local bg=b:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints(b);bg:SetColorTexture(0.54,0.42,0.23,0.32)
    b.surface=bg;b.text=label(b,title,10,8,width-20,12)
    b:SetScript("OnClick",action);b:SetScript("OnEnter",function() paintButton(b,true) end)
    b:SetScript("OnLeave",function() paintButton(b,false) end)
    return b
end
local function displayName(name)
    local characters={}
    for character in name:gmatch("[^\128-\191][\128-\191]*") do
        if #characters==28 then return table.concat(characters).."..." end
        characters[#characters+1]=character
    end
    return name
end
function P.RefreshPanel()
    if not P.frame or not P.name then return end
    local muted,mode,remaining=P.Muted(P.name)
    P.nameLabel:SetText(displayName(P.name))
    local status=L("Обычные уведомления включены")
    if muted then status=mode=="permanent" and L("Обычные уведомления: отключены для этого имени")
        or mode=="session" and L("Обычные уведомления: до перезагрузки UI")
        or L("Обычные уведомления: пауза, минут осталось ")..math.ceil((remaining or 0)/60) end
    P.status:SetText(status)
    for key,b in pairs(P.muteButtons or {}) do b.selected=muted and mode==key;paintButton(b,false) end
    if P.resume then P.resume.selected=not muted;paintButton(P.resume,false) end
    local pref=preference(P.name)
    P.reminder.text:SetText(pref and pref.remind and L("Напоминать о дружелюбном игроке: да") or L("Напоминать о дружелюбном игроке: нет"))
    P.reminder.selected=pref and pref.remind==true;paintButton(P.reminder,false)
    if P.reminderStatus then
        local state=not (pref and pref.remind) and L("Включи, если хочешь узнавать этого игрока при новой встрече.")
            or muted and L("Напоминание приостановлено паузой уведомлений этого игрока.")
            or (S.Context and S.Context.Muted and S.Context:Muted() and S.Context.Status) and (L("Напоминание приостановлено: ")..S.Context:Status())
            or notificationsOn() and L("Напоминание включено. Оно сработает при новой встрече с дружелюбным игроком.")
            or L("Сейчас напоминание приостановлено общим режимом. Нужны «Все предупреждения», обычный список и включённое наблюдение.")
        P.reminderStatus:SetText(state)
    end
end
function P.Open(name,origin)
    if not S.db then return false end
    if name~=nil and name~="" and not S.ValidName(name) then return false end
    if not S.ValidName(name) then name=exactUnit("target") end
    if not S.ValidName(name) and S.Book and not S.Book.demo and S.Book.mode=="dossier"
        and S.Book.root and S.Book.root:IsShown() then name=S.Book.selected end
    if not S.ValidName(name) then if S.Print then S.Print(L("Выбери игрока или открой его досье. Затем /gankmark player.")) end;return false end
    if not P.frame then
        local w=CreateFrame("Frame",addonName.."PeopleWindow",UIParent,BackdropTemplateMixin and "BackdropTemplate" or nil)
        P.frame=w;w:Hide();w:SetSize(560,496);w:SetPoint("CENTER",UIParent,"CENTER");w:SetFrameStrata("DIALOG");w:SetClampedToScreen(true);w:EnableMouse(true);w:SetMovable(true)
        local grip=CreateFrame("Frame",nil,w);grip:SetPoint("TOPLEFT",w,"TOPLEFT",0,0);grip:SetSize(500,42);grip:EnableMouse(true);grip:RegisterForDrag("LeftButton")
        grip:SetScript("OnDragStart",function() w:StartMoving() end);grip:SetScript("OnDragStop",function() w:StopMovingOrSizing() end)
        if w.SetBackdrop then w:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=2});w:SetBackdropColor(0.91,0.85,0.68,1);w:SetBackdropBorderColor(0.58,0.43,0.22,1) end
        label(w,L("GANKMARK / ИГРОК"),22,18,460,16)
        P.nameLabel=label(w,"",22,50,510,16)
        P.nameLabel:SetWordWrap(false);P.nameLabel:SetHeight(24)
        P.nameHit=CreateFrame("Button",nil,w);P.nameHit:SetPoint("TOPLEFT",w,"TOPLEFT",22,-46);P.nameHit:SetSize(516,28)
        P.nameHit:SetScript("OnEnter",function()
            if not GameTooltip or not P.name then return end
            GameTooltip:SetOwner(P.nameHit,"ANCHOR_TOP");GameTooltip:SetText(L("Полное имя игрока"))
            GameTooltip:AddLine(P.name,0.94,0.87,0.72,true);GameTooltip:Show()
        end)
        P.nameHit:SetScript("OnLeave",function()
            if GameTooltip and S.Read(GameTooltip.GetOwner,GameTooltip)==P.nameHit then GameTooltip:Hide() end
        end)
        button(w,"x",510,12,34,function() w:Hide() end)
        P.dossierButton=button(w,L("Открыть досье"),22,86,164,function() act(P.name,"dossier",P.origin) end)
        button(w,L("Личная пометка"),198,86,164,function() act(P.name,"note") end)
        P.marksButton=button(w,L("Метки игрока"),374,86,164,function() act(P.name,"marks",P.origin) end)
        label(w,L("Пауза обычных уведомлений"),22,140,510,15)
        P.status=label(w,"",22,170,510,12)
        P.muteButtons={}
        for i,item in ipairs({{"15m","15 минут"},{"session","До перезагрузки UI"},{"permanent","Постоянно"}}) do
            local mode=item[1]
            P.muteButtons[mode]=button(w,L(item[2]),22+(i-1)*176,204,164,function()
                local ok,err=P.SetMute(P.name,mode);if not ok and err and S.Print then S.Print(err) end
            end)
        end
        P.resume=button(w,L("Снова уведомлять"),22,248,516,function() P.SetMute(P.name,"off") end)
        label(w,L("Запись встреч продолжается. Выбор тебя целью, ручные опасные метки и подтверждённые убийцы не заглушаются."),22,290,516,12)
        P.reminder=button(w,"",22,348,516,function() local pref=preference(P.name);P.SetReminder(P.name,not (pref and pref.remind)) end)
        P.reminderStatus=label(w,"",22,392,516,12);P.reminderStatus:SetHeight(44)
        label(w,L("Пауза между напоминаниями — 5 минут. История и личные пометки сохраняются."),22,446,516,11)
        w:SetScript("OnShow",function() if S.Panels and S.Panels.ActivatePrimaryWindow then S.Panels:ActivatePrimaryWindow(w) end end)
        w:SetScript("OnHide",function()
            P.origin=nil;w:StopMovingOrSizing()
            if GameTooltip and S.Read(GameTooltip.GetOwner,GameTooltip)==P.nameHit then GameTooltip:Hide() end
        end)
        if S.Panels and S.Panels.RegisterPrimaryWindow then S.Panels:RegisterPrimaryWindow(w) end
        if type(UISpecialFrames)=="table" then UISpecialFrames[#UISpecialFrames+1]=addonName.."PeopleWindow" end
    end
    P.origin=origin and origin.mode=="dossier" and origin.selected==name and origin or nil
    P.name=name;P.RefreshPanel()
    P.Scale()
    P.frame:Show();return true
end
function P.Scale()
    if not P.frame then return end
    local height=S.Number(S.Read(UIParent.GetHeight,UIParent)) or 768
    local width=S.Number(S.Read(UIParent.GetWidth,UIParent)) or 1024
    P.frame:SetScale(math.max(0.1,math.min(1,(height-36)/496,(width-36)/560)))
end
