local _, S = ...
local L = S.L or function(text) return text end
local Model = { RETENTION = 60 }
S.Model = Model

function Model.ReadUnit(unit)
    if not S.Text(unit) or S.Read(UnitExists, unit) ~= true then return nil end
    -- Tokens can be reassigned while their fields are being sampled. Anchor
    -- identity before eligibility/metadata reads and verify it again below.
    local guid, name = S.Text(S.Read(UnitGUID, unit)), S.FullName(unit)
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
    -- A vanished/dead/reused plate must not manufacture another player's
    -- health, targeting relation or history under the old full name. Public
    -- names remain usable when the GUID is consistently unavailable.
    if S.Read(UnitExists, unit) ~= true or S.Read(UnitIsVisible, unit) ~= true
        or S.Read(UnitIsDeadOrGhost, unit) == true
        or S.Text(S.Read(UnitGUID, unit)) ~= guid or S.FullName(unit) ~= name then return nil end
    return r
end

function Model.New() return { byId = {}, list = {}, history = {}, serial = 0, activeCount = 0, staleCount = 0 } end

function Model.Clear(state)
    state.byId, state.list, state.history = {}, {}, {}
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
    if a.rangeConflict or b.rangeLo==nil then return end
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

-- Compare observed intervals, never pretend an interval is an exact position.
function Model.Movement(r, previous, now)
    if not previous or not previous.active or r.rangeLo == nil then return end
    local anchor = previous.motionAnchor or {lo=previous.rangeLo, hi=previous.rangeHi, exact=previous.rangeExact, at=now}
    if anchor.lo == nil then return end
    r.motionAnchor = anchor
    if previous.motionUntil and previous.motionUntil > now then r.motion, r.motionUntil = previous.motion, previous.motionUntil end
    if now - anchor.at < 0.8 then return end
    local movement
    if r.rangeExact and anchor.exact then
        if r.rangeLo < anchor.lo - 2 then movement = "in"
        elseif r.rangeLo > anchor.lo + 2 then movement = "out" end
    elseif r.rangeHi <= anchor.lo and r.rangeHi < anchor.hi then movement = "in"
    elseif r.rangeLo >= anchor.hi and r.rangeLo > anchor.lo then movement = "out" end
    if movement then r.motion, r.motionUntil = movement, now + 3 end
    r.motionAnchor = {lo=r.rangeLo, hi=r.rangeHi, exact=r.rangeExact, at=now}
end

function Model.Refresh(state, units, now)
    state.refreshedAt=now
    local found, ordered, liveGuids, byGuid = {}, {}, {}, {}
    for _, token in ipairs(units) do
        local r = Model.ReadUnit(token)
        if r then
            if r.guid then liveGuids[r.guid] = true end
            local current = found[r.id] or (r.guid and byGuid[r.guid])
            if not current then
                found[r.id] = r; ordered[#ordered + 1] = r
                if r.guid then byGuid[r.guid] = r end
            else
                -- Name visibility can differ between tokens for one player.
                -- A shared public GUID is identity evidence; keep one row and
                -- prefer the actual public name over an anonymous GUID row.
                if not current.name and r.name then
                    found[current.id] = nil
                    current.id, current.name = r.id, r.name
                    found[current.id] = current
                end
                if not current.guid and r.guid then current.guid = r.guid end
                if current.guid then byGuid[current.guid] = current end
                current.sources[r.source]=true
                current.tokens[#current.tokens+1]=token
                if S.Detection.sourcePriority[r.source] < S.Detection.sourcePriority[current.source] then current.source=r.source end
                current.selected = current.selected or r.selected
                current.targetsMe = current.targetsMe or r.targetsMe
                Model.MergeRange(current,r)
                if not current.hasHP and r.hasHP then
                    for _, key in ipairs({"displayHP","hasHP","displayMax","hasMax","displayPercent","hasPercent","hp","maxHP"}) do current[key] = r[key] end
                end
            end
        end
    end
    local list, alerts, events = {}, {}, {}
    state.activeCount, state.staleCount = #ordered, 0
    for _, r in ipairs(ordered) do
        local previous = state.byId[r.id]
        r.firstSeen=previous and previous.firstSeen or now
        if previous then r.order = previous.order
        else state.serial = state.serial + 1; r.order = state.serial end
        if (not previous or not previous.active) and (not state.history[r.id] or now - state.history[r.id] >= 20) then
            alerts[#alerts + 1] = r; state.history[r.id] = now
        end
        if not previous then events[#events + 1] = {kind="new", record=r}
        elseif not previous.active then events[#events + 1] = {kind="return", record=r, absent=now-(previous.lostAt or now)} end
        if r.targetsMe and (not previous or not previous.targetsMe) then events[#events + 1] = {kind="target", record=r} end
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
    state.byId, state.list = found, list
    return list, alerts, events
end
