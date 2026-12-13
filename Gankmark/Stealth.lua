local _, S = ...
local L = S.L or function(text) return text end
-- A public successful cast is a short-lived factual observation. Disappearing
-- units, lost plates and old snapshots alone never establish stealth.
local T = { tokens={}, casts={}, recent={}, warned={}, rebound={}, stats={} }
S.Stealth = T
local spells = {
    [1784]="stealth", [1785]="stealth", [1786]="stealth", [1787]="stealth",
    [5215]="prowl", [6783]="prowl", [9913]="prowl", [1856]="vanish", [1857]="vanish",
}
local spellLabels = {stealth="Незаметность", prowl="Крадущийся зверь", vanish="Исчезновение"}
local REMOVED_TTL, TOKEN_TTL, CAST_TTL, MAX_CACHE = 1.5, 2, 30, 256
local function bump(key) T.stats[key]=(T.stats[key] or 0)+1 end
local function stage(name,fn,...)
    if type(fn)~="function" then return true end
    if S.Runtime and S.Runtime.Call then return S.Runtime.Call(name,fn,...) end
    return pcall(fn,...)
end
local function guid(value)
    value=S.Text(value)
    return value and #value<=128 and value:match("^Player%-%w[%w%-]*$") and value or nil
end
local function token(value)
    value=S.Text(value)
    if value=="target" or value=="focus" or value=="mouseover" or value=="softenemy"
        or value=="targettarget" or value=="pettarget"
        or (value and (value:match("^nameplate%d+$") or value:match("^party%d+target$") or value:match("^raid%d+target$"))) then return value end
end
local function enabled() return S.db and S.db.enabled~=false and S.db.observeStealth~=false end
local function snapshot(r)
    return {id="name:"..r.name,name=r.name,guid=r.guid,active=true,unit=r.unit,
        class=r.class,className=r.className,level=r.level,targetsMe=r.targetsMe==true,source=r.source}
end
-- Identity and quarantine slots are reserved for their full lifetime.
-- Count free slots once per scan/event. A full table must not evict an
-- existing binding just because we refreshed the same token again.
local freeTokens,freeRebounds
local function pruneMap(map,now,lifetime,records,reserve)
    local count,oldest,oldestAt=0,nil,nil
    for key,value in pairs(map) do
        local at=records and value.at or value
        if now-at>lifetime then map[key]=nil
        else
            count=count+1
            if reserve and (not oldestAt or at<oldestAt) then oldest,oldestAt=key,at end
        end
    end
    -- A single cast can add at most one entry to each deduplication map.
    if reserve and count>=MAX_CACHE and oldest then map[oldest]=nil end
    return MAX_CACHE-count
end
local function prune(now)
    freeTokens=pruneMap(T.tokens,now,TOKEN_TTL,true)
    freeRebounds=pruneMap(T.rebound,now,REMOVED_TTL)
    pruneMap(T.casts,now,CAST_TTL,false,true)
    pruneMap(T.recent,now,CAST_TTL,false,true)
    pruneMap(T.warned,now,CAST_TTL,false,true)
end
function T.Reset()
    T.tokens,T.casts,T.recent,T.warned,T.rebound={},{},{},{},{}
    T.untrackedAt=nil
end
function T.Initialize() T.Reset();T.stats={} end
local function quarantine(unit,now)
    if not T.rebound[unit] then
        if freeRebounds<=0 then T.untrackedAt=now;return false end
        freeRebounds=freeRebounds-1
    end
    T.rebound[unit]=now
    return true
end
local function invalidate(unit,now)
    if not T.tokens[unit] then return end
    quarantine(unit,now)
    T.tokens[unit]=nil
    freeTokens=freeTokens+1
end
local function cache(unit,r,now)
    local previous=T.tokens[unit]
    if previous then
        if previous.record.guid~=r.guid and not quarantine(unit,now) then
            T.tokens[unit]=nil
            freeTokens=freeTokens+1
            return
        end
    else
        -- Never replace a verified binding with a new one when saturated.
        -- During overflow only unknown tokens need the removal grace.
        if freeTokens<=0 then T.untrackedAt=now;return end
        if T.untrackedAt and now-T.untrackedAt<=REMOVED_TTL and not quarantine(unit,now) then return end
        freeTokens=freeTokens-1
    end
    T.tokens[unit]={record=r,at=now}
end

local function enemy(unit)
    local faction,mine=S.Text(S.Read(UnitFactionGroup,unit)),S.Text(S.Read(UnitFactionGroup,"player"))
    return (faction and mine and faction~=mine and (faction=="Alliance" or faction=="Horde"))
        or S.Read(UnitIsEnemy,"player",unit)==true or S.Read(UnitCanAttack,"player",unit)==true
end
local function identity(unit)
    local id,name=guid(S.Read(UnitGUID,unit)),S.FullName(unit)
    if not id or not S.ValidName(name) or id==guid(S.Read(UnitGUID,"player"))
        or S.Read(UnitExists,unit)~=true or S.Read(UnitIsPlayer,unit)~=true
        or S.Read(UnitIsUnit,unit,"player")==true or not enemy(unit) then return nil end
    local className,class=S.Read(UnitClass,unit)
    local r={name=name,guid=id,unit=unit,class=S.Text(class),className=S.Text(className),
        level=S.Number(S.Read(UnitLevel,unit)),targetsMe=S.Read(UnitIsUnit,unit.."target","player")==true,
        source=S.Detection and S.Detection.Source(unit) or "client"}
    if guid(S.Read(UnitGUID,unit))~=id or S.FullName(unit)~=name
        or S.Read(UnitExists,unit)~=true or S.Read(UnitIsPlayer,unit)~=true then return nil end
    return snapshot(r)
end

function T.Observe(records)
    if not enabled() then T.Reset();return end
    local now=S.Now();prune(now)
    records=S.Public(records)
    if type(records)~="table" then return end
    for _,r in ipairs(records) do
        r=S.Public(r)
        if type(r)=="table" and S.Public(r.active)==true and S.Public(r.demo)~=true then
            local id,name=guid(S.Public(r.guid)),S.Text(S.Public(r.name))
            local units=S.Public(r.tokens)
            if id and S.ValidName(name) and type(units)=="table" then
                for _,value in ipairs(units) do
                    local unit=token(value)
                    -- The model already validates its samples. Recheck binding
                    -- before caching, because another event may reuse a token.
                    if unit and guid(S.Read(UnitGUID,unit))==id and S.FullName(unit)==name then
                        local safe={id="name:"..name,name=name,guid=id,unit=unit,active=true,
                            class=S.Text(r.class),className=S.Text(r.className),level=S.Number(r.level),
                            targetsMe=S.Public(r.targetsMe)==true,source=S.Text(r.source)}
                        cache(unit,safe,now)
                    elseif unit then invalidate(unit,now) end
                end
            end
        end
    end
end

local function removedIdentity(unit,now)
    local cached=T.tokens[unit]
    if not unit:match("^nameplate%d+$") or not cached or not cached.removed
        or now-cached.removed>REMOVED_TTL or now-cached.at>TOKEN_TTL then return nil end
    local r=cached.record
    -- Some clients still expose the exact GUID after the removal event. That
    -- public binding is required: the last name assigned to a plate is not proof.
    if guid(S.Read(UnitGUID,unit))~=r.guid or r.guid==guid(S.Read(UnitGUID,"player")) then return nil end
    local name=S.FullName(unit)
    if name and name~=r.name then return nil end
    if S.Read(UnitIsPlayer,unit)==false or S.Read(UnitIsFriend,"player",unit)==true then return nil end
    local faction,mine=S.Text(S.Read(UnitFactionGroup,unit)),S.Text(S.Read(UnitFactionGroup,"player"))
    if faction and mine and faction==mine then return nil end
    if guid(S.Read(UnitGUID,unit))~=r.guid then return nil end
    local lastName=S.FullName(unit)
    if lastName and lastName~=r.name then return nil end
    -- Do not retain a targeting state or a unit click handle after removal.
    local result=snapshot(r);result.unit=nil;result.targetsMe=false;result.removed=true
    return result
end

function T.Cast(unit,castGUID,spellID)
    if not enabled() then T.Reset();return false,"disabled" end
    bump("received")
    spellID=S.Number(spellID)
    local kind=spellID and spells[spellID]
    if not kind then return false,"spell" end
    bump("recognized")
    unit=token(unit)
    if not unit then bump("unresolved");return false,"unit" end
    local now=S.Now();prune(now)
    local r=identity(unit) or removedIdentity(unit,now)
    if not r then bump("unresolved");return false,"identity" end
    local previous=T.tokens[unit]
    if previous and previous.record.guid~=r.guid then cache(unit,r,now) end
    -- The cast event has no independent caster GUID. A token reassigned very
    -- recently cannot safely attribute a possibly delayed event to its new user.
    if T.rebound[unit] or (not T.tokens[unit] and T.untrackedAt and now-T.untrackedAt<=REMOVED_TTL) then
        bump("unresolved");return false,"reused"
    end
    if not r.removed then cache(unit,r,now) end
    castGUID=S.Text(castGUID)
    if castGUID and (#castGUID>128 or castGUID:find("[%c|]")) then castGUID=nil end
    local castKey=castGUID and (r.guid..":"..castGUID)
    local recentKey=r.guid..":"..spellID
    if (castKey and T.casts[castKey]) or (T.recent[recentKey] and now-T.recent[recentKey]<1) then
        bump("duplicates");return false,"duplicate"
    end
    if castKey then T.casts[castKey]=now end
    T.recent[recentKey]=now
    -- A failing archive must not consume the current fact's only warning.
    -- Independent boundaries keep the first write error visible and bounded.
    local logged=stage("stealth-log",S.Features and S.Features.Log,"stealth",r)
    local stored=stage("stealth-memory",S.Memory and S.Memory.RecordStealth,r,kind,spellID)
    bump("observed")
    if S.Context and S.Context.Update then S.Context:Update() end
    local quiet=S.db.warnStealth==false or S.db.profile=="silent"
        or (S.Context and S.Context.Muted and S.Context:Muted())
        or (T.warned[r.guid] and now-T.warned[r.guid]<8)
    if quiet then bump("suppressed");return true,"recorded" end
    local context
    if S.Features and S.Features.AlertContext then
        local ok,_,value=stage("stealth-context",S.Features.AlertContext,r,"stealth",logged and stored)
        if ok then context=value end
    end
    context=context or {name=r.name,id=r.id,kind="stealth",leadGUID=S.Text(r.guid),observedAt=now}
    context.stealthKind=kind;context.spellID=spellID
    context.provenance=L("Событие скрытности клиента")
    context.observationText=L("Публичное применение способности. Оно не подтверждает нападение или продолжающееся присутствие.")
    local detail=string.format(L("Применено: %s. Нападение не подтверждено."),L(spellLabels[kind]))
    context.detail=detail
    -- A freshly confirmed stealth cast can warn in background mode without
    -- keeping a vanished roster row active or changing its manual tags.
    if not S.Alert then bump("suppressed");return true,"recorded" end
    bump("alertRequests")
    local delivered=S.Alert(false,L("ЗАМЕЧЕНА СКРЫТНОСТЬ"),r.name,4,detail,context,"stealth")
    -- Keep deduplication for the confirmed cast above, but allow a different
    -- cast to warn immediately if the previous banner could not be shown.
    if delivered==false then bump("suppressed");return true,"recorded" end
    T.warned[r.guid]=now
    return true,"alerted"
end

function T.OnEvent(event,unit,castGUID,spellID)
    if event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_LEAVING_WORLD" then T.Reset();return end
    if not enabled() then T.Reset();return end
    if event=="UNIT_SPELLCAST_SUCCEEDED" then return T.Cast(unit,castGUID,spellID) end
    unit=token(unit)
    if not unit or not unit:match("^nameplate%d+$") then return end
    if event=="NAME_PLATE_UNIT_ADDED" then
        local r=identity(unit)
        local now=S.Now();prune(now)
        if r then cache(unit,r,now) else invalidate(unit,now) end
    elseif event=="NAME_PLATE_UNIT_REMOVED" then
        local cached=T.tokens[unit]
        if cached then cached.removed=S.Now() end
    end
end
