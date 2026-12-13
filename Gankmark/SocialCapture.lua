local _,S=...
local L = S.L or function(text) return text end
-- Public, post-death evidence only. This module creates no frame and registers
-- no event. The caller supplies existing roster snapshots and lifecycle events.
local C={MAX_WAIT=60,MAX_TRIES=5,RETRY=1,NAME_TTL=300,MAX_NAMES=300}
S.SocialCapture=C
local damage={SWING_DAMAGE=true,RANGE_DAMAGE=true,SPELL_DAMAGE=true,SPELL_PERIODIC_DAMAGE=true,DAMAGE_SHIELD=true,DAMAGE_SPLIT=true}
local function object(value) value=S.Public(value);return type(value)=="table" and value or nil end
local function field(t,key)
    if not t then return nil,false end
    local ok,value=pcall(rawget,t,key)
    if not ok then return nil,false end
    if type(issecretvalue)=="function" then
        local tested,hidden=pcall(issecretvalue,value)
        if not tested or hidden then return nil,false end
    end
    return value,true
end
local function text(t,key) return S.Text(field(t,key)) end
local function number(t,key) return S.Number(field(t,key)) end
local function playerGUID(value)
    value=S.Text(value)
    return value and #value<=128 and value:match("^Player%-%w[%w%-]*$") and value or nil
end
local function epoch(value)
    value=S.Number(value)
    return value and value>=946684800 and value<=4102444800 and value or nil
end
local function wall()
    return epoch(S.Read(GetServerTime)) or epoch(S.Read(time))
end
local function world()
    local inside,kind=S.Read(IsInInstance)
    return inside==false and kind=="none"
end
local function enabled() return S.db and S.db.enabled and S.db.rememberDeaths~=false end
local function bitSet(flags,bit) return math.floor(flags/bit)%2==1 end
-- Replay is an optional observer. It cannot change a death verdict or
-- prevent the existing recap and personal history from being recorded.
local function replay(method,...)
    if not S.Replay then return end
    if S.Runtime then S.Runtime.Call("replay-"..method,S.Replay[method],S.Replay,...)
    else S.Replay[method](S.Replay,...) end
end
local function outcome(code)
    C.lastOutcome=code;C.status=code
    replay("OnOutcome",code,C.pending)
    if S.Session and S.Session.OnOutcome then S.Session:OnOutcome(code,C.pending) end
end
function C.Initialize()
    C.names={};C.pending=nil;C.dead=false;C.lastDeathAt=nil;C.sameSecond=0
    C.disabled=false;C.status="waiting";C.lastOutcome=nil;C.reads=0;C.recorded=0
end
function C.Disable(reason)
    C.disabled=true;C.pending=nil;outcome(reason=="restricted" and "restricted" or "unavailable")
end
function C.SetEnabled(on)
    if S.db then S.db.rememberDeaths=on==true end
    if not on then
        C.pending=nil;C.names={};outcome("off")
        if S.ReplayUI then S.ReplayUI:Hide() end
    elseif not C.disabled then outcome("waiting") end
    if S.RequestRefresh then S.RequestRefresh() end
end
function C.Observe(records)
    if not enabled() or C.disabled then return end
    C.names=C.names or {}
    local now=S.Now()
    for guid,entry in pairs(C.names) do if now-entry.at>C.NAME_TTL or now<entry.at then C.names[guid]=nil end end
    for _,raw in ipairs(object(records) or {}) do
        local r=object(raw)
        if r and field(r,"active")==true and field(r,"demo")~=true then
            local guid,name=playerGUID(field(r,"guid")),text(r,"name")
            if guid and S.ValidName(name) then C.names[guid]={name=name,at=now} end
        end
    end
    local count=0;for _ in pairs(C.names) do count=count+1 end
    while count>C.MAX_NAMES do
        local oldest
        for guid,entry in pairs(C.names) do if not oldest or entry.at<C.names[oldest].at then oldest=guid end end
        C.names[oldest]=nil;count=count-1
    end
end
local function fullName(guid)
    local token=S.Text(S.Read(UnitTokenFromGUID,guid))
    if token and playerGUID(S.Read(UnitGUID,token))==guid and S.Read(UnitIsPlayer,token)==true then
        local name=S.FullName(token)
        if S.ValidName(name) and playerGUID(S.Read(UnitGUID,token))==guid then return name end
    end
    local entry=C.names and C.names[guid]
    if entry and S.Now()>=entry.at and S.Now()-entry.at<=C.NAME_TTL then return entry.name end
end
-- Fail closed on an unknown schema. Blizzard's recap UI marks entry 1 as the
-- killing blow; excess damage is an additional independent requirement here.
-- Never search older entries for a player when a pet/NPC/the world finished it.
function C.FromRecap(events,death)
    events=object(events);death=object(death)
    if not events or not death then return nil,"unreadable" end
    local first=object(field(events,1))
    if not first then return nil,"unreadable" end
    local at=epoch(number(first,"timestamp"))
    if not at or at<death.at-2 or at>death.at+1 or (death.after and at<=death.after) then return nil,"stale" end
    if playerGUID(field(first,"destGUID"))~=death.victimGUID then return nil,"wrong_victim" end
    local hidden,public=field(first,"hideCaster")
    if not public or (hidden~=nil and hidden~=false) then return nil,"hidden" end
    local environment,plain=field(first,"environmentalType")
    if not plain or (environment~=nil and environment~="") then return nil,"environment" end
    local event=text(first,"event")
    local excess=number(first,"overkill")
    if not event or not damage[event] or not excess or excess<=0 then return nil,"no_lethal" end
    local source=playerGUID(field(first,"sourceGUID"))
    local flags=number(first,"sourceFlags")
    if not source or source==death.victimGUID or not flags or flags<0 or flags>4294967295 or flags~=math.floor(flags)
        or not bitSet(flags,0x400) or not bitSet(flags,0x40) or bitSet(flags,0x1000) or bitSet(flags,0x2000)
        or bitSet(flags,1) or bitSet(flags,2) or bitSet(flags,4) then return nil,"non_player" end
    local name=fullName(source)
    if not name then return nil,"unknown_name" end
    return {id=death.id,name=name,at=death.at,zone=death.zone,subZone=death.subZone,source="death_recap",sourceGUID=source,
        victimGUID=death.victimGUID,victimName=death.victimName,spell=S.CleanText(text(first,"spellName") or "",100),
        mapID=death.mapID,mapX=death.mapX,mapY=death.mapY}
end
function C.Tick()
    local death=C.pending
    if not death then return end
    if not enabled() then C.pending=nil;outcome("off");return end
    if C.disabled then C.pending=nil;return end
    local now=S.Now()
    if now<death.started or now>=death.deadline then C.pending=nil;outcome("expired");return end
    -- Unknown/secret combat state is not permission to invoke the reader.
    if S.Read(InCombatLockdown)~=false then outcome("combat");return end
    if not world() then C.pending=nil;outcome("scope");return end
    if now<death.nextTry then return end
    local getter=C_DeathRecap and C_DeathRecap.GetRecapEvents
    if type(getter)~="function" then C.pending=nil;outcome("unavailable");return end
    death.tries=death.tries+1;death.nextTry=now+C.RETRY;C.reads=C.reads+1
    local ok,events=pcall(getter,nil)
    -- A synchronous forbidden-action handler may disable us during this call.
    if C.disabled or C.pending~=death then return end
    if not ok then C.pending=nil;outcome("unavailable");return end
    local evidence,reason=C.FromRecap(events,death)
    if evidence then
        local record=S.Relations and S.Relations.RecordDeath
        if type(record)~="function" then C.pending=nil;outcome("storage_unavailable");return end
        local stored,accepted,why=pcall(record,evidence)
        C.pending=nil
        if stored and accepted then
            C.recorded=C.recorded+1
            replay("OnConfirmed",evidence)
            if S.ReplayUI and S.ReplayUI.view and S.Runtime then
                S.Runtime.Call("replay-confirm",S.ReplayUI.Confirm,S.ReplayUI,evidence.id)
            end
            if S.Session and S.Session.OnConfirmed then S.Session:OnConfirmed(evidence) end
            outcome("recorded")
        elseif stored and why=="duplicate" then outcome("duplicate")
        else outcome("storage_unavailable") end
        return
    end
    outcome(reason or "unreadable")
    if death.tries>=C.MAX_TRIES or reason=="non_player" or reason=="environment" then C.pending=nil end
end
function C.OnEvent(event)
    if event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_LEAVING_WORLD"
        or event=="PLAYER_ALIVE" or event=="PLAYER_UNGHOST" then
        replay("Boundary")
        if S.Session and S.Session.Boundary then S.Session:Boundary() end
    end
    if event=="PLAYER_LEAVING_WORLD" or event=="PLAYER_ENTERING_WORLD" then
        local interrupted=C.pending~=nil
        C.pending=nil;C.dead=false;C.names={}
        if interrupted and not C.disabled then outcome(enabled() and "interrupted" or "off") end
        return
    elseif event=="PLAYER_ALIVE" or event=="PLAYER_UNGHOST" then C.dead=false;return
    elseif event=="PLAYER_REGEN_ENABLED" then C.Tick();return
    elseif event~="PLAYER_DEAD" or C.dead then return end
    C.dead=true;C.pending=nil
    -- Even a death outside the enabled scope makes an older recap ineligible
    -- for the next death. This boundary is transient, never a saved event.
    local at=wall()
    at=at and math.floor(at)
    local prior=C.lastDeathAt
    if at then
        C.sameSecond=prior==at and C.sameSecond+1 or 1
        C.lastDeathAt=at
    end
    if not enabled() then outcome("off");return end
    if C.disabled then
        -- A restricted recap API is never retried. Freeze the observations
        -- we already have, without an attribution or a pending API read.
        local victim=playerGUID(S.Read(UnitGUID,"player"))
        if S.Replay and victim and at and world() and S.Read(UnitIsFeignDeath,"player")~=true then
            local zone,subZone=S.LocationSnapshot()
            replay("OnOutcome","pending",{id="clip:"..victim..":"..at..":"..C.sameSecond,at=at,
                started=S.Now(),victimGUID=victim,zone=zone,subZone=subZone})
            replay("OnOutcome","restricted")
        end
        return
    end
    if not world() then outcome("scope");return end
    if S.Read(UnitIsFeignDeath,"player")==true then outcome("feign");return end
    local victim=playerGUID(S.Read(UnitGUID,"player"))
    if not victim or not at then outcome("identity");return end
    local now=S.Now()
    local name=S.FullName("player")
    local zone,subZone=S.LocationSnapshot()
    local position=S.MapHistory and S.MapHistory.Capture()
    C.pending={id="death:"..victim..":"..at..":"..C.sameSecond,at=at,after=prior and prior+1,
        victimGUID=victim,victimName=S.ValidName(name) and name or nil,
        zone=zone,subZone=subZone,
        started=now,deadline=now+C.MAX_WAIT,nextTry=now+0.3,tries=0}
    if position then C.pending.mapID=position.mapID;C.pending.mapX=position.mapX;C.pending.mapY=position.mapY end
    outcome("pending")
end
local descriptions={
    waiting="Ожидание собственной смерти в открытом мире. Имя сохраняется только по читаемому смертельному событию.",
    pending="Ожидание доступной сводки этой смерти. Последняя цель не используется.",
    combat="Сводка ожидает окончания боя; в бою источник не читается.",
    recorded="Подтверждённый игрок сохранён как факт личной истории; чёрный список не менялся.",
    duplicate="Эта смерть уже записана; повтор не добавлен.",
    scope="Учитывается только открытый мир. БГ, арены и подземелья не создают эту отметку.",
    expired="Сводка не стала доступна в течение минуты. Убийца остался неизвестным.",
    interrupted="Отложенная проверка отменена при смене мира. Новая смерть начнёт отдельную проверку.",
    unavailable="Публичная сводка смерти недоступна. Убийца не определяется по догадке.",
    restricted="Клиент запретил чтение сводки; до перезагрузки попытки прекращены.",
    off="Запоминание подтверждённых смертей выключено.",
    stale="Время сводки не подтверждает эту смерть; старая сводка не используется.",
    wrong_victim="Сводка не подтверждает смерть твоего персонажа.",
    hidden="Источник скрыт клиентом и не используется.",
    environment="Причина связана с окружением; игрок не назначается убийцей.",
    no_lethal="В сводке нет достаточного подтверждения смертельного удара игрока.",
    non_player="Смертельный источник не подтверждён как чужой игрок; владельцы питомцев не угадываются.",
    unknown_name="GUID источника известен, но точное полное имя не было доступно.",
    unreadable="Сводка скрыта, пуста или имеет неподдерживаемую структуру.",
    identity="Личность персонажа или время смерти недоступны.",
    feign="Притворная смерть не создаёт отметку.",
    storage_unavailable="Подтверждение не удалось сохранить; история не подменяется предположением.",
}
function C.Status()
    if not enabled() then return L("Память о смертях выключена"),L(descriptions.off) end
    if C.disabled then return L("Источник смерти недоступен"),L(descriptions[C.status] or descriptions.restricted) end
    if not C_DeathRecap or type(C_DeathRecap.GetRecapEvents)~="function" then return L("Сводка смерти недоступна"),L(descriptions.unavailable) end
    return L("Подтверждённые смерти: открытый мир"),L(descriptions[C.status] or descriptions.waiting)
end
