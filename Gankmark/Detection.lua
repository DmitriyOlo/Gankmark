local _, S = ...
local Detection = { plates = {}, pending = false, status = {}, MAX_REQUEST = 1000000, recovered = {}, recoverAt = 0 }
S.Detection = Detection
local cvarNames = { "nameplateShowEnemies", "nameplateShowAll", "nameplateCheckDistanceForTarget", "nameplateMaxDistance", "nameplatePlayerMaxDistance" }

function Detection.CVar(name)
    return S.Read(C_CVar and C_CVar.GetCVar or GetCVar, name)
end

function Detection.Configure(restore,login)
    if Detection.disabled then Detection.pending = false; return false, "restricted" end
    if S.Combat() then Detection.pending = restore and "restore" or login and "login" or "apply"; return false, "combat" end
    Detection.pending = false
    local setter = C_CVar and C_CVar.SetCVar or SetCVar
    if type(setter) ~= "function" then return false, "unavailable" end
    local partial = false
    for _, name in ipairs(cvarNames) do
        local current = Detection.CVar(name)
        if current==nil and restore and S.db.plateBackup[name] then
            -- A temporary read failure is not proof of an external change.
            partial=true
        elseif current ~= nil then
            local saved = S.db.plateBackup[name]
            -- On login preserve later user/addon edits, even after a deferred
            -- login in combat. Only an explicit range request can take over
            -- a setting again. Keep the backup for a safe future restore.
            if login and not restore and type(saved)=="table" and saved.applied~=nil then
                Detection.status[name]={stored=current,changed=false,external=current~=saved.applied}
            elseif restore then
                -- Do not overwrite later changes made by the user/another addon.
                if type(saved) == "table" and current == saved.applied then
                    pcall(setter, name, saved.original)
                    if Detection.disabled then return false, "restricted" end
                    -- Keep a refused restore retryable instead of losing the
                    -- only saved value while our own setting is still active.
                    if Detection.CVar(name) == saved.original then S.db.plateBackup[name] = nil else partial = true end
                else
                    S.db.plateBackup[name] = nil
                end
            else
                local distance = name == "nameplateMaxDistance" or name == "nameplatePlayerMaxDistance"
                local wanted = name == "nameplateCheckDistanceForTarget" and "0" or "1"
                if distance then
                    wanted = tostring(S.db.rangeMode == "max" and math.max(Detection.MAX_REQUEST, tonumber(current) or 0) or S.db.range)
                end
                if type(saved) ~= "table" then saved = { original = current }; S.db.plateBackup[name] = saved
                elseif current ~= saved.applied then
                    -- Another owner changed this CVar since our last apply.
                    -- Preserve that newer preference if we apply again.
                    saved.original = current
                end
                local ok, accepted = pcall(setter, name, wanted)
                if Detection.disabled then return false, "restricted" end
                local after = Detection.CVar(name)
                -- A saved CVar is not proof of an actual detection radius. Some
                -- clients clamp, others reject large values or store them unused.
                if distance and S.db.rangeMode == "max" and (not ok or accepted == false or after == current) then
                    for _, candidate in ipairs({100000,10000,1000,500,250,100,60}) do
                        if candidate > (tonumber(after) or 0) then
                            local success, result = pcall(setter, name, tostring(candidate))
                            if Detection.disabled then return false, "restricted" end
                            local readback = Detection.CVar(name)
                            if success and result ~= false and readback ~= after then
                                wanted, after, ok = tostring(candidate), readback, true
                                break
                            end
                        end
                    end
                end
                if ok then saved.applied = after end
                Detection.status[name] = { requested = wanted, stored = after, changed = after ~= current }

            end
        end
    end
    return true, partial and "partial" or nil
end

-- Some replacement frames deny field access even when the plate list
-- itself is public. One inaccessible entry must not interrupt discovery.
local function plateUnit(plate)
    local token=S.Text(plate.namePlateUnitToken)
    if token then return token end
    local frame=S.Public(plate.UnitFrame)
    if type(frame)=="table" then return S.Text(frame.unit) end
end
function Detection.Discover()
    local list = C_NamePlate and S.Read(C_NamePlate.GetNamePlates)
    if type(list) == "table" then
        for _, plate in ipairs(list) do
            plate = S.Public(plate)
            if type(plate) == "table" then
                local token = S.Read(plateUnit,plate)
                if token and token:match("^nameplate%d+$") then Detection.plates[token] = true end
            end
        end
    end
    -- Recover already-existing plates after /reload and tokens exposed by
    -- replacement nameplate UIs. Event tokens above 100 are tracked as well.
    for i = 1, 100 do
        local unit = "nameplate" .. i
        if S.Read(UnitExists, unit) == true then Detection.plates[unit] = true
        else Detection.plates[unit] = nil end
    end
end

function Detection.Recover(records)
    Detection.recovered = {}
    if type(UnitTokenFromGUID) ~= "function" then return end
    for _, r in pairs(records or {}) do
        if r.guid then
            local token = S.Text(S.Read(UnitTokenFromGUID, r.guid))
            -- Re-resolve known public identities only. Do not guess tokens or
            -- mistake a reused target/nameplate token for its former occupant.
            if token and S.Text(S.Read(UnitGUID, token)) == r.guid then Detection.recovered[token] = r.guid end
        end
    end
end
function Detection.Source(token)
    if token:match("^nameplate%d+$") then return "plate" end
    if token=="target" then return "target" end
    if token=="focus" then return "focus" end
    if token=="mouseover" or token=="softenemy" then return "hover" end
    if token:match("^party%d+target$") or token:match("^raid%d+target$") then return "group" end
    return "client"
end
Detection.sourceLabels = {plate="Пластина",target="Твоя цель",focus="Фокус",hover="Наведение",group="Цель группы",client="Клиент"}
Detection.sourcePriority = {plate=1,hover=2,target=3,focus=4,group=5,client=6}
function Detection.Units(records)
    local now=S.Now()
    if now>=Detection.recoverAt then Detection.Recover(records);Detection.recoverAt=now+0.5 end
    local result = { "target", "focus", "mouseover", "softenemy", "targettarget", "pettarget" }
    local plateUnits = {}
    for unit in pairs(Detection.plates) do plateUnits[#plateUnits + 1] = unit end
    table.sort(plateUnits)
    for _, unit in ipairs(plateUnits) do result[#result + 1] = unit end
    local raid = S.Read(IsInRaid) == true
    local count = raid and (S.Number(S.Read(GetNumGroupMembers)) or 0) or (S.Number(S.Read(GetNumSubgroupMembers)) or 0)
    for i = 1, math.min(count, 40) do
        result[#result + 1] = (raid and "raid" or "party") .. i .. "target"
    end
    if next(Detection.recovered) then
        local included={}
        for _,token in ipairs(result) do included[token]=true end
        for token,guid in pairs(Detection.recovered) do
            if not included[token] and S.Text(S.Read(UnitGUID,token))==guid then
                -- Only a recovered-only token depends on this binding.
                -- Ordinary group/plate tokens can change players freely.
                result.recoveryGUID=result.recoveryGUID or {}
                result.recoveryGUID[token]=guid
                result[#result+1]=token
            end
        end
    end
    return result
end
