-- Rendering contracts for localization; this is not a native client/font test.
local base=arg and arg[1] or "."
local checks=0
local function check(value,description) assert(value,description);checks=checks+1 end
local S,english,selected={},{},"ruRU"
S.RegisterLocale=function(values) for source,value in pairs(values) do english[source]=value end end
S.L=function(source) return selected=="ruRU" and source or english[source] or source end
assert(loadfile(base.."/Compat.lua"))("Gankmark",S)
assert(loadfile(base.."/LocaleRoster.lua"))("Gankmark",S)
assert(loadfile(base.."/UI.lua"))("Gankmark",S)
assert(loadfile(base.."/Minimap.lua"))("Gankmark",S)
-- Selection happens after the modules load, just as SavedVariables does.
selected="enUS"
local lines={}
GameTooltip={SetOwner=function() end,Show=function() end,
    SetText=function(_,value) lines={value} end,
    AddLine=function(_,value) lines[#lines+1]=value end}
GetTime=function() return 100 end
S.ClassName=function(class,fallback) return class=="MAGE" and "Mage" or fallback end
S.Detection={sourceLabels={plate="Пластина"}}
english["Пластина"]="Nameplate"
S.Range={Text=function(record) return record.distance or "-" end}
S.Features={IsWatched=function() return false end,RelationContext=function() return {tags={}} end}
S.db=S.Settings({})
S.Memory={Get=function() return {encounters=2} end,Recollections=function() return {} end}
S.Book={}
S.Context={Muted=function() return false end}
S.UI.PositionTooltip=function() end
S.db.notes["Мой Знакомый"]="Встретились у моста"
local row={ready=true,record={name="Мой Знакомый",class="MAGE",className="Маг",level=48,
    guild="Моя Гильдия",active=true,source="plate",sources={plate=true},distance="40-100"}}
IsShiftKeyDown=function() return true end
S.UI:DrawTooltip(row)
local function includes(fragment)
    for _,line in ipairs(lines) do if line:find(fragment,1,true) then return true end end
    return false
end
check(lines[1]=="Мой Знакомый","player identity is not translated")
check(includes("Mage / 48 lvl"),"class token selects display language")
check(includes("Моя Гильдия"),"guild remains client text")
check(includes("Source: Nameplate"),"raw source label is localized at display")
check(includes("Range: 40-100 yd"),"bounds get one localized range unit")
check(includes("Note: Встретились у моста"),"authored note remains unchanged")
check(includes("Left-click: target"),"targeting help is localized")
check(includes("Saved encounters: 2"),"encounter count is localized")
check(includes("Alt+right-click: dossier, entries and tag details"),"dossier help is localized")
row.record.distance=">100 yd";S.UI:DrawTooltip(row)
check(includes("Range: >100 yd") and not includes("yd yd"),"existing localized units are not duplicated")
row.record.distance="-";S.UI:DrawTooltip(row)
check(includes("Range: unknown") and not includes("unknown yd"),"unknown range is not assigned a unit")
row.record.active=false;row.record.lostAt=90;row.record.remaining=50;S.UI:DrawTooltip(row)
check(includes("Last source: Nameplate"),"stale source label")
check(includes("No data for 10 s / removed from roster in 50 s"),"snapshot countdown is localized")
check(includes("HP and range are from an earlier snapshot"),"snapshot limitations remain visible")
check(S.db.notes["Мой Знакомый"]=="Встретились у моста","rendering does not change authored data")
local function iconRow()
    return {icon={SetAlpha=function() end,SetDesaturated=function() end},
        classFallback={SetText=function(self,value) self.text=value end,SetAlpha=function() end}}
end
local icon=iconRow();S.UI:ClassIcon(icon,"ROGUE",true)
check(icon.classFallback.text=="RG","class badge localizes after module loading")
local demo=S.UI:DemoRecords()
check(demo[1].name=="Example Rogue" and demo[1].firstZone=="Arathi Highlands","fictional demo copy is localized")
S.Minimap.button={};S.Minimap:Tooltip()
check(includes("Regular player roster"),"minimap ordinary status is localized")
check(includes("Right-click: settings / Shift+left-click: journal"),"minimap controls are localized")
S.db.background=true;S.Minimap:Tooltip()
check(includes("Background: current risks only"),"background status is localized")
check(includes("Observation and the journal remain active."),"background continuity is clear")
S.db.enabled=false;S.Minimap:Tooltip()
check(includes("Observation disabled"),"disabled status is localized")
check(includes("Enable observation in settings."),"enable guidance is localized")
selected="ruRU";S.UI:DrawTooltip(row)
check(includes("Нет данных 10 с / удаление через 50 с"),"Russian source rendering remains available")
local russian=iconRow();S.UI:ClassIcon(russian,"ROGUE",true)
check(russian.classFallback.text=="РЗ","Russian class badge remains available")
selected="enUS";IsShiftKeyDown=function() return false end
row.record.active=true;row.record.targetsMe=true;S.UI:DrawTooltip(row)
check(includes("Targeted you") and includes("Hold Shift for details"),"compact hover retains live reason and explains expansion")
check(not includes("Source:") and not includes("Saved encounters:") and not includes("Моя Гильдия"),"compact hover removes secondary metadata")
check(includes("Note: Встретились у моста") and #lines<=9,"compact hover keeps personal note within a short summary")
S.Features.IsKnownKiller=function() return true end;S.UI:DrawTooltip(row)
check(includes("Killed you before") and includes("Past history, not a new attack."),"compact hover explains verified history without implying a current attack")
IsShiftKeyDown=function() return true end;S.UI:DrawTooltip(row)
check(includes("Source: Nameplate") and includes("Saved encounters: 2") and includes("Моя Гильдия"),"holding Shift reveals the original detail without altering records")
S.db.enabled=true;S.db.profile="silent";S.Minimap:Tooltip()
check(includes("Alerts off / journal active"),"minimap explains silent profile independently of roster visibility")
S.db.profile="danger";S.db.sound=false;S.db.banners=false;S.Minimap:Tooltip()
check(includes("important sightings only") and includes("Sound off / banners off"),"minimap exposes actual warning channels and profile")
S.db.enabled=true;S.db.profile="all";S.db.background=true;S.Minimap:Tooltip()
check(includes("Alerts: important sightings only") and not includes("Alerts: all encounters"),"background reports effective important-only alerts even with the All profile")
print("PASS locale_roster: "..checks.." assertions; Lua ".._VERSION..".")
