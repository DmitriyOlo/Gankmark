local _,S=...
S.Migration={}

-- A renamed addon does not load the old addon's SavedVariables file. The
-- small optional-dependency bridge loads that file under its original name.
-- Never mutate its tables: it remains a rollback copy after the first import.
local function copy(value,seen)
    if type(value)~="table" then return value end
    if seen[value] then return seen[value] end
    local result={};seen[value]=result
    for key,item in pairs(value) do result[copy(key,seen)]=copy(item,seen) end
    return result
end

function S.Migration.Resolve(current,legacy,bridge)
    if type(legacy)=="table" and bridge~=1 then
        return nil,"legacy_runtime"
    end
    if current~=nil then
        if type(current)~="table" then return nil,"invalid_current" end
        return current,"existing"
    end
    -- Do not create an empty new database when a disabled/missing bridge may
    -- be hiding old notes: it would prevent a later first-time import.
    if bridge~=1 then return nil,"bridge_missing" end
    if type(legacy)=="table" then return copy(legacy,{}),"imported" end
    return {},"new"
end
