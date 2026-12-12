local _, S = ...
local L = S.L or function(text) return text end
local Model = { RETENTION = 60 }
S.Model = Model

function Model.ReadUnit(unit,expectedGUID)
    if not S.Text(unit) or S.Read(UnitExists, unit) ~= true then return nil end
    -- Tokens can be reassigned while their fields are being sampled. Anchor
    -- identity before eligibility/metadata reads and verify it again below.
    local guid, name = S.Text(S.Read(UnitGUID, unit)), S.FullName(unit)
    if expectedGUID and expectedGUID~=guid then return nil end
    if not name and not guid then return nil end
    if S.Read(UnitIsPlayer, unit) ~= true or S.Read(UnitIsUnit, unit, "player") == true then return nil end
    if S.Read(UnitIsVisible, unit) ~= true then return nil end
    if S.Read(UnitIsDeadOrGhost, unit) == true then return nil end
    local faction = S.Text(S.Read(UnitFactionGroup, unit))
    local mine = S.Text(S.Read(UnitFactionGroup, "player"))
    local opposing = faction and mine and faction ~= mine and (faction == "Alliance" or faction == "Horde")
    if not opposing and S.Read(UnitCanAttack, "player", unit) ~= true and S.Read(UnitIsEnemy, "player", unit) ~= true then return nil end
    local localizedClass, class = S.Read(UnitClass, unit)
    local r = {
        id = name and ("name:" .. name) or guid, guid = guid, name = name, unit = unit, active = true,
        class = S.Text(class), className = S.Text(localizedClass), level = S.Number(S.Read(UnitLevel, unit)), faction = faction,
        selected = S.Read(UnitIsUnit, unit, "target") == true,
        targetsMe = S.Read(UnitIsUnit, unit .. "target", "player") == true,
        guild = S.Text(S.Read(GetGuildInfo,unit)),
    }
    r.source = S.Detection.Source(unit)
    r.sources = {[r.source]=true}
    r.tokens = {unit}
    S.Health.Sample(r, unit)
    r.rangeLo, r.rangeHi, r.rangeExact, r.rangeEvidence = S.Range.Get(unit)
    if r.rangeEvidence and r.rangeEvidence.status=="conflict" then r.rangeConflict=true end
    -- A vanished/dead/reused plate must not manufacture another player's
    -- health, targeting relation or history under the old full name. Public
    -- names remain usable when the GUID is consistently unavailable.
    if S.Read(UnitExists, unit) ~= true or S.Read(UnitIsVisible, unit) ~= true
        or S.Read(UnitIsDeadOrGhost, unit) == true
        or S.Text(S.Read(UnitGUID, unit)) ~= guid or S.FullName(unit) ~= name then return nil end
    return r
end

function Model.New() return { byId = {}, namedByGuid = {}, guidByName = {}, list = {}, history = {}, serial = 0, activeCount = 0, staleCount = 0 } end

function Model.Clear(state)
    state.byId, state.list, state.history = {}, {}, {}
    state.namedByGuid, state.guidByName = {}, {}
    state.activeCount, state.staleCount = 0, 0
end

function Model.Less(a, b)
    if a.active ~= b.active then return a.active end
    if a.active then
        if (a.rangeLo ~= nil) ~= (b.rangeLo ~= nil) then return a.rangeLo ~= nil end
        if a.rangeLo and b.rangeLo then
            if a.rangeHi ~= b.rangeHi then return a.rangeHi < b.rangeHi end
            if a.rangeLo ~= b.rangeLo then return a.rangeLo < b.rangeLo end
        end
    elseif a.lostAt ~= b.lostAt then return a.lostAt > b.lostAt end
    return a.order < b.order
end

-- A player may be readable through several tokens. Intersect compatible
-- estimates; contradictory estimates must not depend on token iteration order.
function Model.MergeRange(a,b)
    -- A single token can itself have conflicting item/spell responses.
    -- The next alias must not silently erase that uncertainty.
    if a.rangeConflict then return end
    if b.rangeConflict then
        a.rangeLo,a.rangeHi,a.rangeExact=nil,nil,nil
        a.rangeConflict,a.rangeEvidence=true,b.rangeEvidence
        return
    end
    if b.rangeLo==nil then return end
    local function adopt()
        a.rangeLo,a.rangeHi,a.rangeExact,a.rangeEvidence=b.rangeLo,b.rangeHi,b.rangeExact,b.rangeEvidence
    end
    if a.rangeLo==nil then adopt(); return end
    local lo,hi=math.max(a.rangeLo,b.rangeLo),math.min(a.rangeHi,b.rangeHi)
    local valid=lo<hi
    if a.rangeExact or b.rangeExact then
        local exact=a.rangeExact and a.rangeLo or b.rangeLo
        local band=a.rangeExact and b or a
        valid=band.rangeExact and exact==band.rangeLo or (not band.rangeExact and (exact>band.rangeLo or (band.rangeLo==0 and exact==0)) and exact<=band.rangeHi)
        if valid then
            if b.rangeExact then adopt() end
            return
        end
    end
    if not valid then
        a.rangeLo,a.rangeHi,a.rangeExact=nil,nil,nil
        a.rangeConflict=true
        a.rangeEvidence={status="conflict",detail=L("Несогласованные ответы токенов ")..(a.unit or "?").." / "..(b.unit or "?")}
        return
    end
    local evidence={status="bounds"}
    local low=a.rangeLo>=b.rangeLo and a.rangeEvidence or b.rangeEvidence
    local high=a.rangeHi<=b.rangeHi and a.rangeEvidence or b.rangeEvidence
    evidence.lower=low and low.lower; evidence.upper=high and high.upper
    a.rangeLo,a.rangeHi,a.rangeExact,a.rangeEvidence=lo,hi,false,evidence
end

-- Item/spell bounds are (low, high] except that the first band includes
-- zero. An exact stay at the previous inclusive edge is not movement.
local function direction(r,lo,hi,exact)
    if r.rangeExact and exact then
        if r.rangeLo < lo-2 then return "in" end
        if r.rangeLo > lo+2 then return "out" end
    elseif r.rangeHi<lo or (r.rangeHi==lo and not exact and lo>0) then
        return "in"
    elseif r.rangeLo>hi or (r.rangeLo==hi and not r.rangeExact and hi>0) then
        return "out"
    end
end

function Model.Movement(r, previous, now)
    if not previous or not previous.active or r.rangeLo==nil then return end
    if previous.guid and r.guid and previous.guid~=r.guid then return end
    local anchor=previous.motionAnchor or {lo=previous.rangeLo,hi=previous.rangeHi,
        exact=previous.rangeExact,at=previous.lastSeen or now}
    if anchor.lo==nil or now<anchor.at or now-anchor.at>2 then return end
    r.motionAnchor=anchor
    if previous.motionUntil and previous.motionUntil>now then
        -- Do not leave a stale approach cue visible through a reversal.
        local change=previous.rangeLo and direction(r,previous.rangeLo,previous.rangeHi,previous.rangeExact)
        if change and change~=previous.motion then
            r.motionAnchor={lo=r.rangeLo,hi=r.rangeHi,exact=r.rangeExact,at=now}
            return
        end
        r.motion,r.motionUntil=previous.motion,previous.motionUntil
    end
    if now-anchor.at<0.8 then return end
    local movement=direction(r,anchor.lo,anchor.hi,anchor.exact)
    if movement then r.motion,r.motionUntil=movement,now+3 end
    r.motionAnchor={lo=r.rangeLo,hi=r.rangeHi,exact=r.rangeExact,at=now}
end

local function bind(index,key,value)
    if index[key]==nil then index[key]=value
    elseif index[key]~=value then index[key]=false end
end

-- A public same-unit answer can be the bridge when a name and a GUID
-- are exposed on separate tokens. Limit comparisons to partial candidates
-- to avoid a quadratic sweep through a large group. Recheck both identities
-- after a positive result because the tokens can be reassigned mid-scan.
local function stillCurrent(r)
    if S.Read(UnitExists,r.unit)==true and S.Read(UnitIsVisible,r.unit)==true
        and S.Text(S.Read(UnitGUID,r.unit))==r.guid and S.FullName(r.unit)==r.name then
        return true
    end
    r.invalidSample=true
end
local function bridgePartial(names,guids,byName,byGuid)
    if #names*#guids>64 then return end
    local nameLinks,guidLinks={},{}
    for _,a in ipairs(names) do
        if byName[a.id]==nil then
            for _,b in ipairs(guids) do
                if not b.invalidSample and byGuid[b.guid]==nil
                    and S.Read(UnitIsUnit,b.unit,a.unit)==true then
                    local okA,okB=stillCurrent(a),stillCurrent(b)
                    if okA and okB then
                        bind(nameLinks,a.id,b.guid)
                        bind(guidLinks,b.guid,a.id)
                    end
                    if not okA then break end
                end
            end
        end
    end
    for id,guid in pairs(nameLinks) do byName[id]=guid end
    for guid,id in pairs(guidLinks) do byGuid[guid]=id end
end
-- Resolve only pairs actually observed together during this scan. A target
-- can expose just a name, a plate just a GUID, and a group token both. Fold
-- all three once regardless of order. Conflicting bindings are unavailable
-- until the client reports an unambiguous identity again.
local function collect(units)
    local samples,byName,byGuid={},{},{}
    local names,guids
    for _,token in ipairs(units) do
        local r=Model.ReadUnit(token,units.recoveryGUID and units.recoveryGUID[token])
        if r then
            samples[#samples+1]=r
            if r.name and r.guid then
                bind(byName,r.id,r.guid)
                bind(byGuid,r.guid,r.id)
            elseif r.name then
                names=names or {};names[#names+1]=r
            else
                guids=guids or {};guids[#guids+1]=r
            end
        end
    end
    if names and guids then bridgePartial(names,guids,byName,byGuid) end
    return samples,byName,byGuid
end

local healthFields={"displayHP","hasHP","displayMax","hasMax","displayPercent","hasPercent","hp","maxHP"}
-- Keep the health tuple from a single observation. A complete reading
-- takes priority over raw HP alone. Secret values remain display-only.
local function healthQuality(r)
    local pair=r.hasHP and r.hasMax and (not r.maxHP or r.maxHP>0)
    return (pair and 4 or 0)+(r.hasPercent and 2 or 0)+(r.hasHP and 1 or 0)
end
local function merge(current,r)
    current.guid=current.guid or r.guid
    current.name=current.name or r.name
    current.sources[r.source]=true
    current.tokens[#current.tokens+1]=r.unit
    if S.Detection.sourcePriority[r.source]<S.Detection.sourcePriority[current.source] then
        current.source,current.unit=r.source,r.unit
    end
    current.selected=current.selected or r.selected
    current.targetsMe=current.targetsMe or r.targetsMe
    current.class=current.class or r.class
    current.className=current.className or r.className
    current.guild=current.guild or r.guild
    if not current.level or current.level<1 then current.level=r.level or current.level end
    Model.MergeRange(current,r)
    if healthQuality(r)>healthQuality(current) then
        for _,key in ipairs(healthFields) do current[key]=r[key] end
    end
end

function Model.Refresh(state, units, now)
    state.refreshedAt=now
    local found,ordered,liveGuids={},{},{}
    local samples,byName,byGuid=collect(units)
    for _,r in ipairs(samples) do
        local guid=r.guid or byName[r.id]
        local id=r.name and r.id or byGuid[guid] or r.id
        if not r.invalidSample and byName[id]~=false and byGuid[guid]~=false then
            if guid then liveGuids[guid]=true end
            if found[id] then merge(found[id],r)
            else
                r.id=id
                found[id]=r
                ordered[#ordered+1]=r
            end
        end
    end
    local list, alerts, events, namedByGuid, guidByName = {}, {}, {}, {}, {}
    state.activeCount, state.staleCount = #ordered, 0
    for _, r in ipairs(ordered) do
        local previous = state.byId[r.id]
        -- Missing GUIDs prove nothing. Retain the last public binding for
        -- comparison only, never attach it to a partially readable row.
        local oldGUID=r.name and ((previous and previous.guid) or (state.guidByName and state.guidByName[r.id]))
        local replacement=oldGUID and r.guid and oldGUID~=r.guid
        if replacement then previous=nil end
        if r.name then guidByName[r.id]=r.guid or oldGUID end
        if r.guid then
            -- Continuity only while this exact GUID remains active. A hidden
            -- name is never copied into a public record. The first reveal of
            -- a name still triggers recognition of a possible past killer.
            local lastID=state.namedByGuid and state.namedByGuid[r.guid]
            if lastID and (not r.name or lastID==r.id) then
                local prior=state.byId[r.guid] or state.byId[lastID]
                if prior and prior.active and prior.guid==r.guid then previous=prior end
            end
            namedByGuid[r.guid]=r.name and r.id or lastID
        end
        r.firstSeen=previous and previous.firstSeen or now
        if previous then r.order = previous.order
        else state.serial = state.serial + 1; r.order = state.serial end
        if (not previous or not previous.active) and (replacement or not state.history[r.id] or now - state.history[r.id] >= 20) then
            alerts[#alerts + 1] = r; state.history[r.id] = now
        end
        if not previous then events[#events + 1] = {kind="new", record=r}
        elseif not previous.active then events[#events + 1] = {kind="return", record=r, absent=now-(previous.lostAt or now)} end
        -- A nameless observation cannot deliver a named warning. Confirm
        -- the target once on reveal, only if it is still current. Hiding
        -- and revealing an already confirmed target adds no new event.
        if r.targetsMe then
            local started=not previous or not previous.targetsMe
            if started or (r.name and previous.anonymousTarget) then
                events[#events + 1] = {kind="target", record=r}
            end
            if not r.name and (started or previous.anonymousTarget) then r.anonymousTarget=true end
        end
        Model.Movement(r, previous, now)
        r.lastSeen = now
        list[#list + 1] = r
    end
    for id, previous in pairs(state.byId) do
        if not found[id] and not (previous.guid and liveGuids[previous.guid]) then
            if previous.active then events[#events + 1] = {kind="lost", record=previous} end
            previous.lostAt = previous.lostAt or now
            local retention = S.db and S.db.retention or Model.RETENTION
            if now - previous.lostAt < retention then
                previous.active, previous.selected, previous.targetsMe, previous.unit = false, false, false, nil
                previous.remaining = retention - (now - previous.lostAt)
                previous.motion, previous.motionUntil, previous.motionAnchor = nil, nil, nil
                -- Stale HP/range are a last-seen snapshot, never read from a reused token.
                found[id] = previous; list[#list + 1] = previous
                state.staleCount = state.staleCount + 1
            end
        end
    end
    table.sort(list, Model.Less)
    for id, at in pairs(state.history) do if now - at > 120 and not found[id] then state.history[id] = nil end end
    state.byId, state.list, state.namedByGuid, state.guidByName = found, list, namedByGuid, guidByName
    return list, alerts, events
end
