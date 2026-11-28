-- Locale integration across the actual read models, saved settings and filters.
local base=arg and arg[1] or "."
local checks=0
local function check(value,label) assert(value,label);checks=checks+1 end
local function contains(text,part) return text:find(part,1,true)~=nil end
local function english(text) return not text:find("[\208\209][\128-\191]") end
local clock,mono=1800000000,100
GetLocale=function() return "ruRU" end
GetTime=function() return mono end
GetServerTime=function() return clock end
date=os.date
GetRealZoneText=function() return "Сумеречный лес" end
IsInInstance=function() return false,"none" end
UnitGUID=function(unit) return unit=="player" and "Player-1-00000001" or "Player-1-00000002" end
InCombatLockdown=function() return false end
UnitCanAttack=function() return true end
UnitDistanceSquared=function() return 100,true end
local S={}
for _,file in ipairs({"Compat","Locale","LocaleCore","LocaleBook","LocalePanels","LocaleRoster","LocaleStats","LocaleRuntime","LocaleAlerts","LocaleStealth","LocalePeople","LocaleMap","Range","Detection","Model","Features","Context","Memory","Statistics","Relations","SocialCapture","Blacklist"}) do
    assert(loadfile(base.."/"..file..".lua"))("Gankmark",S)
end
check(S.LocaleCode()=="ruRU","client locale used before saved preference")
-- Preferences arrive only after all addon modules have loaded.
S.Locale:Initialize({language="enUS"})
S.db=S.Settings({language="enUS",notes={["Игрок Тест"]="Твоя собственная запись"}})
S.Relations.Initialize();S.Memory.Initialize();S.Features.Initialize();S.Context:Update();S.Blacklist.Initialize()
check(S.LocaleCode()=="enUS","saved language overrides client locale after module load")
local record={name="Игрок Тест",class="MAGE",className="Маг",level=42,active=true,id="name:Игрок Тест",targetsMe=true}
S.Memory.Update({record});S.Relations.Set(record.name,"friend",true)
S.Features.Log("new",record)
local function copy(value)
    if type(value)~="table" then return value end
    local out={};for key,item in pairs(value) do out[key]=copy(item) end;return out
end
local function equal(a,b)
    if type(a)~=type(b) then return false end
    if type(a)~="table" then return a==b end
    for key,value in pairs(a) do if not equal(value,b[key]) then return false end end
    for key in pairs(b) do if a[key]==nil then return false end end
    return true
end
local before=copy(S.db)
local tags=S.Relations.Tags(record.name)
check(tags[1].key=="friend" and tags[1].label=="Friend","module-top relationship labels use selected language")
check(english(tags[1].detail),"relationship explanation is English")
local stats=S.Statistics.Get("today")
check(stats.period=="today" and stats.periodLabel=="Today","period key stable while label translates")
local mage
for _,row in ipairs(stats.classes) do if row.key=="MAGE" then mage=row end end
check(mage and mage.label=="Mage" and mage.count==1,"statistics class key remains stable with English label")
check(stats.zones[1].key=="zone:Сумеречный лес" and stats.zones[1].label=="Сумеречный лес","zone identity and recorded display name unchanged")
check(english(S.Context:Status()),"context status is English")
check(S.Range.Text({rangeLo=10,rangeHi=10,rangeExact=true})=="10 yd","range text is English")
local lo,hi,exact,evidence=S.Range.Get("target")
check(lo==10 and hi==10 and exact and evidence.status=="exact","range computation and evidence keys unchanged")
check(english(S.Range.Explain(evidence)),"range explanation is English")
check(S.Detection.Source("nameplate12")=="plate","localized source presentation does not change source IDs")
check(english(S.L(S.Detection.sourceLabels.plate)),"source display map resolves English")
local status,detail=S.SocialCapture.Status()
check(english(status) and english(detail),"social capture static status descriptions resolve English")
local report=S.Features.JournalText()
check(contains(report,"Mage") and contains(report,"Игрок Тест") and contains(report,"Сумеречный лес"),"technical archive translates class while preserving identities and zone")
check(not contains(report,"Обнаружен"),"technical archive translates retained Russian event labels by kind")
S.db.filter="Mage";check(#S.Features.Filter({record})==1,"roster class search accepts English display class")
S.db.filter="Маг";check(#S.Features.Filter({record})==1,"roster search preserves old client class matching")
S.db.filter="friend";check(#S.Features.Filter({record})==1,"roster search matches localized relationship label")
S.db.filter=before.filter
check(equal(before,S.db),"all translated read models and filters leave saved records unchanged")
-- Locale cache identity prevents English/Russian read models being reused across selection.
S.Locale:Initialize({language="ruRU"})
local ruTags=S.Relations.Tags(record.name)
check(ruTags~=tags and ruTags[1].label=="Приятель","relationship cache is locale aware")
local ruStats=S.Statistics.Get("today")
check(ruStats~=stats and ruStats.periodLabel=="Сегодня","statistics cache is locale aware")
check(S.Context:Status()=="Наблюдение включено","context keeps Russian labels")
check(S.Range.Text({rangeLo=10,rangeHi=10,rangeExact=true})=="10 ярд","range keeps Russian units")
check(equal(before,S.db),"changing the active display language does not rewrite saved history")
-- A simulated settings reload keeps stable new class tokens and original raw text.
local loaded=S.Settings(S.db)
check(loaded.journal[1].classToken=="MAGE","journal class token survives saved-settings reload")
check(loaded.journal[1].class=="Маг","raw client class name is preserved")
check(loaded.notes[record.name]=="Твоя собственная запись","authored note survives localization reload")
check(loaded.memory.events[1].name==record.name and loaded.memory.events[1].zone=="Сумеречный лес","event identity and zone survive reload")
check(loaded.relations.people[record.name].tags.friend==true,"relationship key survives reload")
S.Locale:Initialize({language="enUS"});S.db=loaded;S.Features.Initialize()
check(contains(S.Features.JournalText(),"Mage"),"reloaded technical archive class remains translatable")
print("Locale integration: "..checks.." checks passed")
