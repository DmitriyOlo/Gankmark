local _,S=...
local L = S.L or function(text) return text end
-- Evidence comes only from a readable combat-log event. Unit target, health
-- changes and combat text cannot identify an attacker and are never substitutes.
local A={GAP=120,MAX_RUNTIME=512,episodes={},forgiven={},owners={},status="missing",revision=0}
S.Blacklist=A
local harmful={SWING_DAMAGE=true,RANGE_DAMAGE=true,SPELL_DAMAGE=true,SPELL_PERIODIC_DAMAGE=true,
    DAMAGE_SHIELD=true,DAMAGE_SPLIT=true,SWING_MISSED=true,RANGE_MISSED=true,SPELL_MISSED=true,
    DAMAGE_SHIELD_MISSED=true,SPELL_AURA_APPLIED=true,SPELL_AURA_REFRESH=true,SPELL_INTERRUPT=true}
local function object(v) v=S.Public(v);return type(v)=="table" and v or nil end
local function field(t,k) return t and S.Public(t[k]) end
local function clean(v,n) v=S.Text(v);return v and S.CleanText(v,n) or nil end
local function epoch(v) v=S.Number(v);return v and v>=946684800 and v<=4102444800 and math.floor(v) or nil end
local function wall() return S.Memory and S.Memory.WallNow() or epoch(S.Read(GetServerTime)) or epoch(S.Read(time)) end
local function flag(value,mask)
    value=S.Number(value)
    return value and value>=0 and value%1==0 and math.floor(value/mask)%2==1 or false
end
local function outsider(flags) return not flag(flags,0x1) and not flag(flags,0x2) and not flag(flags,0x4) end
local function player(flags) return flag(flags,0x400) and flag(flags,0x100) and flag(flags,0x40) and outsider(flags) end
local function pet(flags) return (flag(flags,0x1000) or flag(flags,0x2000)) and flag(flags,0x100) and flag(flags,0x40) and outsider(flags) end
function A.Sanitize(input,watchlist)
    local result={};input=object(input) or {};watchlist=object(watchlist) or {}
    for name,value in pairs(input) do
        name=S.Text(name);value=object(value)
        local event=value and S.Text(field(value,"event"))
        if name and S.ValidName(name) and value and field(watchlist,name)==true and event and harmful[event] then
            local first,last=epoch(field(value,"firstAt")),epoch(field(value,"lastAt"))
            if first and last and first>last then first=nil end
            result[name]={firstAt=first,lastAt=last,firstZone=clean(field(value,"firstZone"),100),lastZone=clean(field(value,"lastZone"),100),
                count=math.max(1,math.min(100000000,math.floor(S.Number(field(value,"count")) or 1))),
                event=event,spell=clean(field(value,"spell"),100),viaPet=field(value,"viaPet")==true}
        end
    end
    return result
end
local function changed()
    A.revision=A.revision+1
    if S.Memory then S.Memory.revision=S.Memory.revision+1 end
    if S.RequestRefresh then S.RequestRefresh() end
    if S.Panels and S.Panels.UpdateBlacklistStatus then S.Panels:UpdateBlacklistStatus() end
end
local function prune(map,now,ttl)
    local total=0;local oldest,key
    for name,item in pairs(map) do
        local at=type(item)=="table" and item.at or item
        if now<at or now-at>ttl then map[name]=nil
        else total=total+1;if not oldest or at<oldest then oldest,key=at,name end end
    end
    if total>=A.MAX_RUNTIME and key then map[key]=nil end
end
function A.Forget(name)
    if not S.ValidName(name) or not S.db then return false end
    S.db.blacklist=S.db.blacklist or {}
    local had=S.db.blacklist[name]~=nil
    S.db.blacklist[name]=nil
    -- Forget is intentionally independent of manual watch membership. Its
    -- caller removes that membership; a second call is harmless.
    prune(A.forgiven,S.Now(),A.GAP)
    A.forgiven[name]=S.Now()
    changed();return had
end
function A.Summary(name)
    local e=S.db and S.db.blacklist and S.db.blacklist[name]
    if not e or not S.db.watchlist[name] then return nil end
    local at=e.lastAt and clean(S.Read(date,"%d.%m.%Y %H:%M",e.lastAt),32)
    local detail=(at or L("дата недоступна"))..(e.lastZone and (" / "..e.lastZone) or "")
    local first=e.firstAt and clean(S.Read(date,"%d.%m.%Y %H:%M",e.firstAt),32)
    local origin=(first or L("дата недоступна"))..(e.firstZone and (" / "..e.firstZone) or "")
    return L("Автоматически: атака по тебе")..(e.viaPet and L(" через питомца") or "")..L(". Последняя: ")..detail
        ..L("\nЭпизодов: ")..e.count..L(". Первая: ")..origin..(e.spell and (L("\nПоследнее действие: ")..e.spell) or "")
end
function A.Status()
    if S.db and S.db.autoBlacklist==false then return L("Автодобавление выключено"),L("Сохранённый чёрный список и ручные отметки продолжают работать.") end
    if A.status=="suspended" then return L("АвтоЧС приостановлен"),L("Подключение к боевому журналу отключено после блокировки Blizzard. Сохранённый и ручной чёрный список работают.") end
    if S.db and not S.db.enabled then return L("Наблюдение выключено"),L("Автодобавление возобновится вместе с наблюдением.") end
    if A.status=="missing" then return L("Автоопределение недоступно"),L("Клиент не предоставляет читаемый журнал атак. Работает ручное добавление; выбор тебя целью не считается нападением.") end
    if A.status=="restricted" or A.status=="failed" then return L("Клиент ограничил сведения об атаках"),L("Автодобавление недоступно. Сохранённый список работает; неподтверждённые имена не добавляются.") end
    if A.status=="secret" then return L("Сведения об атакующем скрыты клиентом"),L("Скрытое событие пропущено. Автодобавление возможно только при доступных имени, типе источника и получателе атаки.") end
    if A.duel or A.joinedInCombat or (A.duelGraceUntil and S.Now()<A.duelGraceUntil) then return L("Автодобавление временно приостановлено"),L("Дуэли исключены. После загрузки в бою автоматическое определение начнётся после его окончания.") end
    local inside,kind=S.Read(IsInInstance)
    if inside~=false or kind~="none" then return L("Ожидание открытого мира"),L("БГ, арены, подземелья и неизвестный тип зоны не пополняют чёрный список.") end
    if A.status=="ready" then return L("Подтверждённые атаки распознаются"),L("Автоматически сохраняются атакующие игроки в открытом мире. Повторные удары объединяются в один эпизод.") end
    return L("Ожидание читаемого события атаки"),L("Подключение выполнено, но данные ещё не подтверждены. Доступность проверяется на каждом событии; простого выбора цели недостаточно.")
end
function A.Disable(reason)
    A.status=reason or "failed"
    if A.frame and A.frame.UnregisterEvent then pcall(A.frame.UnregisterEvent,A.frame,"COMBAT_LOG_EVENT_UNFILTERED") end
    A.registered=false
    changed()
end
local function permitted()
    if C_CombatLog and type(C_CombatLog.IsCombatLogRestricted)=="function" then
        return S.Read(C_CombatLog.IsCombatLogRestricted)==false
    end
    -- Older public tuple readers have no restriction query. Their event still
    -- has to register successfully and every consumed field has to be public.
    return true
end
local function world()
    local inside,kind=S.Read(IsInInstance)
    return S.db and S.db.enabled and S.db.autoBlacklist~=false and inside==false and kind=="none" and not A.duel and not A.joinedInCombat
        and (not A.duelGraceUntil or S.Now()>=A.duelGraceUntil)
end
local function canonicalName(guid,name)
    local token=S.Text(S.Read(UnitTokenFromGUID,guid))
    if token and S.Text(S.Read(UnitGUID,token))==guid and S.Read(UnitIsPlayer,token)==true then
        local full=S.FullName(token)
        -- A nameplate token may be reused while its public fields are read.
        -- Keep the original event name if the token no longer identifies the source.
        if S.ValidName(full) and S.Text(S.Read(UnitGUID,token))==guid then return full end
    end
    return S.ValidName(name) and name or nil
end
function A.Consume(tuple)
    if not world() then return false end
    if not permitted() then A.status="restricted";return false end
    tuple=object(tuple);if not tuple then return false end
    local kind=S.Text(field(tuple,2))
    if not kind then A.status="secret";return false end
    if not harmful[kind] and kind~="SPELL_SUMMON" and kind~="SPELL_CREATE" then return false end
    local sourceGUID=S.Text(field(tuple,4));local name=S.Text(field(tuple,5));local flags=S.Number(field(tuple,6))
    local destGUID=S.Text(field(tuple,8));local me=S.Text(S.Read(UnitGUID,"player"))
    if not sourceGUID or not name or not flags or not destGUID or not me then A.status="secret";return false end
    if sourceGUID==me then return false end
    local now=S.Now()
    prune(A.owners,now,600)
    if kind=="SPELL_SUMMON" or kind=="SPELL_CREATE" then
        if player(flags) and pet(S.Number(field(tuple,10))) then
            name=canonicalName(sourceGUID,name)
            if name then A.owners[destGUID]={guid=sourceGUID,name=name,at=now} end
        end
        return false
    end
    if destGUID~=me then return false end
    if kind=="SPELL_AURA_APPLIED" or kind=="SPELL_AURA_REFRESH" then
        if S.Text(field(tuple,15))~="DEBUFF" then return false end
    end
    local viaPet=false
    if player(flags) then name=canonicalName(sourceGUID,name)
    elseif pet(flags) and A.owners[sourceGUID] then
        local owner=A.owners[sourceGUID];sourceGUID=owner.guid;name=owner.name;viaPet=true
    else return false end
    if not name or not S.ValidName(name) then return false end
    A.status="ready"
    prune(A.episodes,now,A.GAP);prune(A.forgiven,now,A.GAP)
    local forgiven=A.forgiven[name]
    if forgiven and now-forgiven<A.GAP then A.forgiven[name]=now;return false end
    A.forgiven[name]=nil
    local previous=A.episodes[name]
    local newEpisode=not previous or now-previous>=A.GAP
    A.episodes[name]=now
    local at,zone=wall(),clean(S.Read(GetRealZoneText),100)
    local spell=kind:sub(1,5)~="SWING" and clean(field(tuple,13),100) or nil
    local db=S.db;db.blacklist=db.blacklist or {};local entry=db.blacklist[name]
    if not previous and entry and at and entry.lastAt then
        -- Continue the same known episode after reload; do not turn every
        -- restart into a new attack when its persisted last hit is recent.
        newEpisode=at>=entry.lastAt and at-entry.lastAt>=A.GAP
    end
    local newlyListed=db.watchlist[name]~=true
    if not entry then entry={firstAt=at,firstZone=zone,count=0};db.blacklist[name]=entry;newEpisode=true end
    entry.lastAt=at;entry.lastZone=zone;entry.event=kind;entry.spell=spell;entry.viaPet=viaPet
    db.watchlist[name]=true
    if newEpisode then
        entry.count=math.min(100000000,entry.count+1)
        if S.Memory then S.Memory.Attack(name,{at=at,zone=zone,event=kind,spell=spell}) end
        if S.Features then S.Features.Log("attack",{name=name}) end
    end
    if newlyListed then
        S.Print(name..L(" — в чёрном списке: подтверждена атака по тебе в открытом мире."))
        if S.Alert then S.Alert(false,L("ДОБАВЛЕН В ЧЁРНЫЙ СПИСОК"),name,5,L("Подтверждена атака по тебе")) end
    end
    if newEpisode or newlyListed then changed() end
    return newEpisode or newlyListed
end
-- 0.9.1: live attribution is suspended for this Forever release. RegisterEvent
-- can display Blizzard's forbidden-action dialog even inside pcall. Neither
-- existence of a reader nor IsCombatLogRestricted(false) grants addon access.
-- Keep saved evidence and classification policy, but do not probe a live source.
function A.ReadEvent() return false end
function A.Connect()
    A.getter=nil;A.registered=false;A.status="suspended"
end
function A.SetEnabled(enabled)
    S.db.autoBlacklist=enabled==true
    A.Connect();changed()
end
function A.Initialize()
    A.episodes={};A.forgiven={};A.owners={};A.duel=false;A.duelGraceUntil=nil;A.joinedInCombat=false
    A.registrationDenied=nil;A.probing=nil;A.frame=nil
    A.Connect()
end
