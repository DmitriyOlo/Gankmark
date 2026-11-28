-- Central locale contracts. UI suites separately exercise translated widgets.
local base=arg and arg[1] or "."
local assertions=0
local function check(value,message) assert(value,message);assertions=assertions+1 end
local S,client,combat,reloads={},"ruRU",false,0
GetLocale=function() return client end
InCombatLockdown=function() return combat end
ReloadUI=function() reloads=reloads+1 end
local messages={};DEFAULT_CHAT_FRAME={AddMessage=function(_,text) messages[#messages+1]=text end}
local function load(name) assert(loadfile(base.."/"..name..".lua"))("Gankmark",S) end
load("Compat");load("Locale")
for _,name in ipairs({"LocaleCore","LocaleBook","LocalePanels","LocaleRoster","LocaleStats","LocaleRuntime","LocaleAlerts","LocaleStealth","LocalePeople","LocaleMap"}) do load(name) end
check(#S.Locale.conflicts==0,"shared phrase translations must agree")
local function formats(text)
    local result={}
    for value in text:gmatch("%%[-+ #0%d%.]*[cdeEfgGiouXxqs%%]") do
        if value~="%%" then result[#result+1]=value end
    end
    return table.concat(result,"|")
end
local count=0
for source,english in pairs(S.Locale.english) do
    count=count+1
    check(type(english)=="string" and english~="","English fallback must be present: "..source)
    check(formats(source)==formats(english),"format placeholders differ: "..source.." / "..english)
end
check(count>800,"all runtime phrase catalogs are loaded")
S.Locale:Initialize({language="auto"})
check(S.Locale.active=="ruRU" and S.L("Наблюдение включено")=="Наблюдение включено","Russian client auto selection")
client="enUS";S.Locale:Initialize({language="auto"})
check(S.Locale.active=="enUS" and S.L("Наблюдение включено")=="Observation enabled","English client auto selection")
for _,locale in ipairs({"deDE","frFR","zhCN","unknown"}) do
    client=locale;S.Locale:Initialize({language="auto"})
    check(S.Locale.active=="enUS","unsupported client locale uses English")
end
client="ruRU";S.Locale:Initialize({language="enUS"})
check(S.Locale.active=="enUS","manual English overrides Russian client")
client="enUS";S.Locale:Initialize({language="ruRU"})
check(S.Locale.active=="ruRU","manual Russian overrides English client")
check(S.ClassName("MAGE","Mage")=="Маг","class tokens render Russian independently of client")
S.Locale:Initialize({language="enUS"})
check(S.ClassName("MAGE","Маг")=="Mage","class tokens render English independently of client")
check(S.ClassName(nil,"Класс клиента")=="Класс клиента","unknown class retains client text")
check(S.ClassName(nil,"Маг")=="Mage" and S.ClassName(nil,"Жрица")=="Priest","legacy class labels localize without rewriting history")
check(S.ClassName(nil,nil)=="Unknown class","missing class remains explicit")
local input={language="enUS",newsReadVersion="0.15.0",notes={["Мой Знакомый"]="Личная заметка"},retention=60,
    journal={{name="Мой Знакомый",kind="encounter",stamp="дата недоступна",zone="Долина",class="Маг",classToken="MAGE"}}}
S.db=S.Settings(input)
check(S.db.language=="enUS" and S.db.newsReadVersion=="0.15.0","language and read marker survive sanitation")
check(S.db.journal[1].classToken=="MAGE" and S.db.journal[1].zone=="Долина","stable class token and raw location preserved")
check(S.Locale:SetPreference("ruRU") and S.Locale:Pending(),"new preference is saved and pending")
check(S.Locale.active=="enUS" and S.L("Наблюдение включено")=="Observation enabled","changing preference does not half-switch visible UI")
check(S.db.notes["Мой Знакомый"]=="Личная заметка" and input.language=="enUS","locale changes leave notes and source data untouched")
check(not S.Locale:SetPreference("invalid") and S.Locale:Preference()=="ruRU","invalid preference cannot replace saved choice")
combat=true;check(not S.Locale:Reload() and reloads==0,"combat blocks explicit reload")
combat=false;check(reloads==0,"combat end never triggers an automatic reload")
check(S.Locale:Reload() and reloads==1,"explicit out-of-combat reload")
S.Locale:Initialize(S.db)
check(S.Locale.active=="ruRU" and not S.Locale:Pending(),"saved language applies on initialization")
S.Locale:SetPreference("auto")
check(S.Locale:Pending(),"auto resolves to current English client")
client="ruRU"
check(not S.Locale:Pending(),"same effective language needs no reload")
check(S.Settings({language="unknown",newsReadVersion=44}).language=="auto","unsupported saved language sanitizes to auto")
check(S.Settings({language="unknown",newsReadVersion=44}).newsReadVersion=="","invalid read marker does not suppress news")
-- Cyrillic font fallback is based on the actual SetFont result, not client locale.
local attempts={};local widget={SetFont=function(_,path,size) attempts[#attempts+1]=path;return #attempts>1 end}
STANDARD_TEXT_FONT="ClientFont"
S.Font(widget,12)
check(#attempts==2 and attempts[1]=="Fonts\\FRIZQT___CYR.TTF" and attempts[2]=="ClientFont","missing Cyrillic font falls back to client font")
print("PASS locale: "..assertions.." assertions; Lua 5.1 (native font coverage unverified).")
