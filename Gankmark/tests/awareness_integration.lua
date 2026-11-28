-- Real notification policy, delivery, personal preferences, capture and saved
-- data providers together. Rendering and client API availability are simulated.
local base=arg and arg[1] or "."
local checks=0
local function check(value,message) assert(value,message);checks=checks+1 end
local mono,wall=100,1800000000
local instance,instanceType=false,"none"
local units={player={name="Own Player",guid="Player-1-SELF",faction="Alliance"},
    target={name="Muted Opponent",guid="Player-1-MUTED",faction="Horde"}}
GetTime=function() return mono end
GetServerTime=function() return wall end
time=GetServerTime;date=os.date
GetLocale=function() return "ruRU" end
InCombatLockdown=function() return false end
IsInInstance=function() return instance,instanceType end
GetRealZoneText=function() return "Долина" end
GetSubZoneText=function() return "Переправа" end
UnitName=function(unit) return units[unit] and units[unit].name end
UnitGUID=function(unit) return units[unit] and units[unit].guid end
UnitExists=function(unit) return units[unit]~=nil end
UnitIsPlayer=UnitExists
UnitIsUnit=function(a,b) return units[a] and units[b] and units[a].guid==units[b].guid or false end
UnitFactionGroup=function(unit) return units[unit] and units[unit].faction end
UnitCanAttack=function(_,unit) return units[unit] and units[unit].faction=="Horde" or false end
UnitIsEnemy=UnitCanAttack
UnitIsFriend=function(_,unit) return units[unit] and units[unit].faction=="Alliance" or false end
UnitIsVisible=UnitExists
UnitClass=function() return "Разбойник","ROGUE" end
UnitLevel=function() return 60 end
local x,y=0.25,0.75
C_Map={GetBestMapForUnit=function() return 123 end,
    GetPlayerMapPosition=function() return {GetXY=function() return x,y end} end,
    GetMapInfo=function() return {name="Долина"} end}
local sounds,banners={},{}
PlaySound=function(id,channel) sounds[#sounds+1]={id=id,channel=channel};return true end
local S={}
for _,file in ipairs({"Compat","Locale","LocaleCore","LocaleBook","LocalePanels","LocaleRoster","LocaleStats",
    "LocaleRuntime","LocaleAlerts","LocalePeople","LocaleStealth","LocaleMap","Runtime","Features","Context",
    "Map","Memory","Relations","Blacklist","Alerts","People","Stealth"}) do
    assert(loadfile(base.."/"..file..".lua"))("Gankmark",S)
end
S.Detection={plates={},Source=function() return "target" end}
S.Panels={Banner=function(_,heading,name,priority,detail,context)
    banners[#banners+1]={heading=heading,name=name,priority=priority,detail=detail,context=context};return true
end}
S.Alert=function(...) return S.Alerts:Deliver(...) end
S.Locale:Initialize({language="enUS"})
S.db=S.Settings({language="enUS",notes={["Muted Opponent"]="Личная запись"}})
S.Features.Initialize();S.Relations.Initialize();S.Memory.Initialize();S.Context:Update();S.People.Initialize();S.Stealth.Initialize()
local muted={name="Muted Opponent",id="name:Muted Opponent",guid="Player-1-MUTED",active=true,
    class="ROGUE",className="Разбойник",level=60,tokens={"target"}}
local ordinary={name="Other Opponent",id="name:Other Opponent",guid="Player-1-OTHER",active=true,class="MAGE",level=55}
check(S.People.SetMute(muted.name,"permanent"),"ordinary per-name mute can be set")
S.Memory.Update({muted,ordinary})
S.Features.Consume({}, {muted,ordinary})
check(#banners==1 and banners[1].context.name==ordinary.name,"muted strongest candidate cannot consume another player's ordinary notification")
check(#sounds==1 and S.Memory.db.people[muted.name].encounters==1,"ordinary muting preserves recording and lets other audio through")
mono=100.5;muted.targetsMe=true
S.Features.Consume({{kind="target",record=muted}}, {})
check(#banners==2 and banners[2].priority==5 and banners[2].context.name==muted.name,"targeting bypasses only the explicitly ordinary player mute")
check(#sounds==2,"real policy-to-delivery escalation survives the ordinary global sound interval")
check(banners[2].context.note=="Личная запись" and banners[2].heading=="TARGETING YOU","generated English alerts preserve authored Russian notes")

-- Public stealth enters factual history even while all BG alerts are quiet.
local count=S.Memory.db.people[muted.name].encounters
instance,instanceType=true,"pvp";S.Context:Update();mono=110
local ok,reason=S.Stealth.Cast("target","Cast-one",1784)
check(ok and reason=="recorded" and #sounds==2 and #banners==2,"quiet BG suppresses delivery but preserves a confirmed public cast")
check(S.Memory.db.events[1].kind=="stealth" and S.Memory.db.events[1].spellID==1784,"stealth has a distinct saved factual event")
check(S.Memory.db.people[muted.name].encounters==count and not S.db.watchlist[muted.name],"stealth capture cannot inflate encounters or create a danger mark")
instance,instanceType=false,"none";S.Context:Update()
local encounter
for _,event in ipairs(S.Memory.db.events) do if event.kind=="encounter" and event.name==muted.name then encounter=event;break end end
check(encounter.mapID==123 and encounter.mapX==0.25 and encounter.mapY==0.75,"encounters receive actual observer coordinates at capture time")
x,y=0.8,0.2;mono=111
S.Memory.Update({muted,ordinary})
check(encounter.mapX==0.25 and encounter.mapY==0.75,"moving during a continuous observation does not rewrite the old event position")

check(S.Relations.RecordDeath({id="fixture-death",name=muted.name,sourceGUID=muted.guid,
    victimGUID=units.player.guid,victimName=units.player.name,at=wall-10,source="death_recap",
    zone="Долина",subZone="Переправа",mapID=123,mapX=0.1,mapY=0.2}),"confirmed personal evidence is admitted through the real relationship provider")
muted.targetsMe=false
check(S.People.AllowsAlert(muted,"new") and S.Features.IsKnownKiller(muted),"ordinary muting does not suppress verified known-killer policy")
local map=S.MapHistory.Build({period="all",kind="all",now=wall})
check(map.total==3 and map.located==3,"map combines two encounters and one confirmed death without counting stealth as a meeting")
local death
for _,entry in ipairs(map.records) do if entry.kind=="death" then death=entry;break end end
check(death and death.mapX==0.1 and death.mapY==0.2 and death.victimGUID==units.player.guid,"map retains exact death identity and its independent coordinates")

-- A normal settings reload must retain the new preferences and optional fields
-- without translating personal text or fabricating history for old records.
S.People.SetReminder("Friendly Person",true)
S.People.SetMute("Session Person","session")
S.db.soundTarget="warning";S.db.alertX=123;S.db.alertY=-77;S.db.alertScale=1.2
local saved=S.Settings(S.db)
check(saved.peoplePrefs[muted.name].mutePermanent and saved.peoplePrefs["Friendly Person"].remind,"personal notification preferences survive sanitization")
check(saved.peoplePrefs["Session Person"]==nil,"session-only mute is never persisted")
check(saved.soundTarget=="warning" and saved.alertX==123 and saved.alertY==-77 and saved.alertScale==1.2,"audio and placement preferences survive together")
check(saved.notes[muted.name]=="Личная запись" and saved.language=="enUS","display localization leaves saved writing and language choice intact")
S.db=saved;S.Memory.Initialize();S.Relations.Initialize();S.Features.Initialize();S.People.Initialize()
check(S.People.Muted(muted.name) and not S.People.Muted("Session Person"),"reload restores persistent mute and resets session mute")
local reloadedMap=S.MapHistory.Build({period="all",kind="all",now=wall})
check(reloadedMap.total==map.total and reloadedMap.located==map.located,"reload preserves optional map fields and exact totals")
local stealth
for _,event in ipairs(S.Memory.db.events) do if event.kind=="stealth" then stealth=event;break end end
check(stealth and stealth.stealthKind=="stealth" and stealth.spellID==1784,"factual stealth details survive reload")
local silent=S.Settings({rememberJournal=false,peoplePrefs=saved.peoplePrefs,relations=saved.relations,notes=saved.notes})
check(next(silent.memory)==nil and silent.peoplePrefs[muted.name].mutePermanent and silent.notes[muted.name]=="Личная запись","observation persistence preference is independent from notification preferences and authored notes")
check(silent.relations.people[muted.name].victims[units.player.guid].count==1,"turning observation persistence off cannot discard personal death evidence")
print("PASS awareness integration: "..checks.." assertions; native client behavior remains untested.")
