-- Lua 5.1: capture-time observer coordinates and read-only historical map data.
local base=arg and arg[1] or "."
local checks=0
local function check(ok,why) assert(ok,why);checks=checks+1 end
local clock=os.time({year=2026,month=11,day=28,hour=12,min=0,sec=0})
local mono=100
local secret=setmetatable({},{__index=function() error("secret index") end,__tostring=function() error("secret string") end})
issecretvalue=function(value) return rawequal(value,secret) end
GetTime=function() return mono end;GetServerTime=function() return clock end;date=os.date;time=os.time
GetRealZoneText=function() return "Азшара" end;GetSubZoneText=function() return "Храбростан" end
InCombatLockdown=function() return false end
IsInInstance=function() return false,"none" end
UnitGUID=function(unit) return unit=="player" and "Player-1-Owner" or nil end
UnitName=function(unit) if unit=="player" then return "Мой","Персонаж" end end
local S={};assert(loadfile(base.."/Compat.lua"))("Gankmark",S)
assert(loadfile(base.."/Features.lua"))("Gankmark",S)
assert(loadfile(base.."/Map.lua"))("Gankmark",S)
assert(loadfile(base.."/Memory.lua"))("Gankmark",S)
assert(loadfile(base.."/Relations.lua"))("Gankmark",S)
assert(loadfile(base.."/SocialCapture.lua"))("Gankmark",S)
local H,M,R,C=S.MapHistory,S.Memory,S.Relations,S.SocialCapture
local mapID,x,y=1447,.25,.75
local calls=0
local function api()
    C_Map={GetBestMapForUnit=function(unit) check(unit=="player","coordinates request only own player");return mapID end,
        GetPlayerMapPosition=function(id,unit)
            calls=calls+1;check(id==mapID and unit=="player","position belongs to exact observed map and player")
            return {GetXY=function() return x,y end}
        end,
        GetMapInfo=function(id) return {name="Карта "..id} end}
end
api()
local p=H.Capture();check(p.mapID==1447 and p.mapX==.25 and p.mapY==.75,"capture uses public actual coordinates")
C_Map=nil;check(H.Capture()==nil,"missing map API fails without fabricating a location")
check(H.Status().capture=="unavailable","diagnostics distinguish unavailable capture without inventing coordinates")
api();C_Map.GetBestMapForUnit=function() error("not available") end
check(H.Capture()==nil,"failing map API is contained")
api();mapID=secret;check(H.Capture()==nil,"secret map ID rejected before arithmetic")
mapID=1447;x=secret;check(H.Capture()==nil,"secret coordinate rejected")
x=0;y=1;check(H.Capture().mapY==1,"valid map edge coordinates preserved")
for _,bad in ipairs({-1,1.1,math.huge,0/0}) do
    check(H.Position({mapID=1447,mapX=bad,mapY=.5})==nil,"invalid coordinate omitted")
end
check(H.Position(secret)==nil and H.Position({mapID=1.5,mapX=.5,mapY=.5})==nil,"hidden and fractional map IDs rejected")
x=.25;y=.75
S.db=S.Settings({archivePeople=0,archiveEvents=0});M.Initialize();R.Initialize();C.Initialize()
local function player(name) return {name=name or "Первый Игрок",active=true,class="ROGUE",level=60} end
local a,b=player(),player("Второй Игрок")
calls=0;M.Update({a,b})
check(calls==1,"one shared position read per encounter batch")
local first=M.Timeline(a.name)[1]
check(first.mapID==1447 and first.mapX==.25 and first.mapY==.75,"new encounter stores own capture position")
local count=#M.Timeline();mapID=1440;x=.8;y=.2;mono=mono+30;clock=clock+30;M.Update({a,b})
check(#M.Timeline()==count and first.mapID==1447,"movement creates no encounter and does not backfill old coordinates")
check(M.Timeline(a.name)[1].mapID==1447,"retained encounter keeps original map")
local sanitized=M.Sanitize(M.db)
check(sanitized.events[1].mapID==1447,"valid coordinates survive archive sanitation")
sanitized.events[1].mapX=secret
sanitized=M.Sanitize(sanitized)
check(sanitized.events[1].mapID==nil and sanitized.events[1].mapX==nil,"partial or hidden coordinates removed as a unit")
local legacy={people={[a.name]={}},events={{name=a.name,kind="encounter",seq=1,at=clock,zone="Старая зона"}}}
local old=M.Sanitize(legacy)
check(old.events[1].mapID==nil,"loading legacy encounter never samples current map")

local before=M.Get(a.name).encounters
check(M.RecordStealth(a,"vanish",1856),"public stealth snapshot records independent event")
check(M.Get(a.name).encounters==before and M.Timeline(a.name)[1].kind=="stealth","stealth does not inflate encounter count")
check(not M.RecordStealth(a,"vanish",1856),"duplicate immediate stealth event rejected")
check(not M.RecordStealth(a,"vanish",1784) and not M.RecordStealth(a,"stealth",9999),"stealth ID and type must agree with known spell")
check(M.Timeline(a.name)[1].mapID==1440,"stealth stores cast-time own map")
local fresh=player("Новый Разбойник")
check(M.RecordStealth(fresh,"stealth",1784) and M.Get(fresh.name).encounters==0,"stealth may precede a first sighting without inventing a meeting")
local reload=M.Sanitize(M.db)
check(reload.events[1].kind=="stealth" and reload.events[1].spellID==1784,"factual stealth survives reload sanitation")
check(M.Episodes(fresh.name)[1].origin=="stealth","stealth has a separate factual episode")

local killer="Верный Убийца"
local function death(id,where)
    return {id=id,name=killer,at=clock,source="death_recap",sourceGUID="Player-1-Killer",
        victimGUID="Player-1-Owner",victimName="Мой Персонаж",zone="Азшара",subZone="Храбростан",
        mapID=where and where.mapID,mapX=where and where.mapX,mapY=where and where.mapY}
end
check(R.RecordDeath(death("map-death",{mapID=1447,mapX=.1,mapY=.9})),"verified death with coordinates stored")
check(R.Deaths(killer)[1].mapX==.1,"death detail returns preserved position")
check(R.RecordDeath(death("old-death")),"old death without coordinates remains valid")
local hasLegacy=false;for _,d in ipairs(R.Deaths(killer)) do if d.id=="old-death" then hasLegacy=d.mapID==nil end end
check(hasLegacy,"old confirmed death is not backfilled")
local relations=R.Sanitize(S.db.relations)
local mapped=false;for _,d in ipairs(relations.people[killer].deaths) do if d.id=="map-death" then mapped=d.mapY==.9 end end
check(mapped,"coordinates persist through relationship sanitation")

mapID=1447;x=.33;y=.66
C.Observe({{name=killer,guid="Player-1-Killer",active=true}})
C.OnEvent("PLAYER_DEAD")
local pending=C.pending
check(pending and pending.mapX==.33,"own position frozen at PLAYER_DEAD")
mapID=1440;x=.9;y=.1
local evidence=C.FromRecap({{timestamp=clock,destGUID="Player-1-Owner",sourceGUID="Player-1-Killer",
    sourceFlags=0x440,event="SPELL_DAMAGE",overkill=5,spellName="Удар"}},pending)
check(evidence and evidence.mapID==1447 and evidence.mapX==.33,"delayed recap uses death location, not current position")
check(R.RecordDeath(evidence),"frozen death evidence accepted")

local snapshot=H.Build({period="all"})
check(snapshot.total==5 and snapshot.located==4 and snapshot.unlocated==1,"map counts encounters plus confirmed deaths only; unknown stays visible")
check(#snapshot.maps==1 and snapshot.maps[1].id==1447,"map grouping uses stored map IDs, not current location")
check(H.Build({period="all",kind="encounter"}).total==2 and H.Build({period="all",kind="death"}).total==3,"kind filters separate meetings from own confirmed deaths")
M.Clear()
check(H.Build({period="all"}).total==3,"clearing automatic observations retains independent death history")

local now=os.time({year=2026,month=11,day=28,hour=12,min=0,sec=0})
local midnight=os.time({year=2026,month=11,day=28,hour=0,min=0,sec=0})
local names={"Сегодня Игрок","Вчера Игрок","Старый Игрок","Будущий Игрок","Без Даты"}
local times={midnight,midnight-1,os.time({year=2026,month=11,day=21,hour=12,min=0,sec=0}),now+1}
S.db.relations={people={}}
M.db={people={},events={},serial=0}
for i,name in ipairs(names) do M.db.events[i]={kind="encounter",name=name,seq=i,at=times[i],mapID=1447,mapX=i/10,mapY=.5} end
check(H.Build({period="today",now=now}).total==1,"today is a local calendar day")
check(H.Build({period="7d",now=now}).total==2,"seven-day filter excludes seventh preceding day")
local all=H.Build({period="all",now=now})
check(all.total==4 and all.excludedFuture==1,"all archive retains undated records and excludes future dates")
check(H.Build({period="30d",now=now}).total==3,"undated records excluded from dated period")
local countBefore=#M.db.events;local serialBefore=M.db.serial
H.Build({period="all",now=now});H.Build({period="today",now=now})
check(#M.db.events==countBefore and M.db.serial==serialBefore,"map reading never mutates source history")
M.db.events[10]={kind="encounter",name="После Пробела",seq=10,at=now}
check(H.Build({period="today",now=now}).total==2,"sparse archived arrays do not lose later entries")

local many={}
for i=1,2500 do many[i]={id="event:"..i,name="Игрок "..i,kind=i%2==0 and "death" or "encounter",at=now-i,
    mapID=1447,mapX=((i-1)%50)/49,mapY=math.floor((i-1)/50)/49} end
local clusters=H.Cluster(many,1447)
local represented=0
for _,pin in ipairs(clusters.pins) do
    represented=represented+pin.count
    check(pin.x==pin.records[1].mapX and pin.y==pin.records[1].mapY,"cluster uses a real representative point")
end
check(clusters.shown<=64 and represented==2500 and clusters.total==2500,"bounded pin pool accounts for every eligible event")
check(H.Cluster(many,1447,3).shown<=3,"non-square requested pin limit is respected")
check(H.Cluster(many,1).total==0 and H.Cluster(many,secret).shown==0,"other or hidden map cannot leak into current canvas")
check(many[1].id=="event:1" and #many==2500,"clustering does not reorder or mutate input records")
check(clusters.players==2500 and clusters.encounters==1250 and clusters.deaths==1250,"cluster summary preserves unique names and event-type totals")

-- Native screenshot regression: useful history must not disappear because only
-- two out of 127 retained events have coordinates from the new version.
local historical={
    {seq=1,kind="encounter",name="Один Игрок",at=now,zone="Азшара",subZone="Храбростан",mapID=1,mapX=.1,mapY=.2},
    {seq=2,kind="encounter",name="Один Игрок",at=now-1,zone="Дуротар",mapID=2,mapX=.3,mapY=.4},
}
for i=3,127 do
    historical[i]={seq=i,kind="encounter",name="Знакомый "..((i-3)%10+1),at=now-i,
        zone=i<=107 and "Азшара" or "Дуротар",subZone=(i<=72 or i>107) and "Храбростан" or nil}
end
M.db={events=historical,people={}};S.db.relations={people={}}
local useful=H.Build({period="all",now=now})
check(useful.total==127 and useful.located==2 and useful.unlocated==125 and useful.totalPlayers==11,"global coverage separates records, distinct names and coordinate coverage")
check(#useful.maps==2 and useful.maps[1].count==1 and useful.maps[1].players==1,"each actual map has its own event and distinct-player count")
check(useful.maps[1].unlocated==0 and useful.maps[1].located==1,"unknown historical locations never get assigned to a map by matching zone name")
check(#useful.unlocatedGroups==3,"legacy history groups by full recorded zone/subzone pair")
local groupA,groupD,withoutSub
for _,group in ipairs(useful.unlocatedGroups) do
    if group.zone=="Азшара" and group.subZone=="Храбростан" then groupA=group
    elseif group.zone=="Дуротар" then groupD=group
    else withoutSub=group end
end
check(groupA.count==70 and groupA.players==10 and groupA.unlocated==70,"legacy location group retains event and distinct-player context")
check(groupD.count==20 and groupD.key~=groupA.key,"same-named subzones in different zones are not merged")
check(withoutSub.count==35 and withoutSub.subZone==nil,"old missing subzones remain explicit without fabricated subdivision")
check(H.Select(useful,{mapID=false}).count==125,"unlocated selection excludes mapped events")
check(H.Select(useful,{mapID=1}).count==1 and H.Select(useful,{mapID=1}).players==1,"map selection has local context, not misleading period-wide counts")
local groupSelection=H.Select(useful,{mapID=false,groupKey=groupA.key})
check(groupSelection.count==70 and groupSelection.players==10 and groupSelection.located==0,"selecting a legacy group keeps its full useful list without any pin")
check(H.Select(useful,{mapID=false,search="ХРАБРОСТАН"}).count==90,"Unicode case-insensitive search finds recorded subzones")
check(H.Select(useful,{mapID=false,groupKey=groupA.key,search="ЗНАКОМЫЙ 1"}).count==14,"search intersects group scope literally and retains matching names")
check(H.Select(useful,{search="Азшара"}).count==106,"search matches saved places across mapped and legacy records")
local literal={records={{id="literal",kind="encounter",name="Rate% Hunter",zone="Some [place]",at=now}}}
check(H.Select(literal,{search="%"}).count==1 and H.Select(literal,{search="[place]"}).count==1,"search treats Lua-pattern characters as literal text")
check(H.Select(literal,{search=".*"}).count==0,"pattern syntax does not broaden a literal search")
for i=3,127 do check(historical[i].mapID==nil and historical[i].mapX==nil and historical[i].mapY==nil,"legacy source coordinates remain absent after all read views") end
check(#historical==127 and historical[1].mapX==.1,"selection and summaries never mutate retained history")
M.db.events={historical[3]}
local pruned=H.Build({period="all",now=now})
check(pruned.total==1 and #pruned.maps==0 and #pruned.unlocatedGroups==1,"map follows actual retained events rather than reconstructing pruned history")
M.db.events={
    {kind="encounter",name="Same",seq=9,at=now-2},
    {kind="encounter",name="Same",seq=9,at=now-1,mapID=1,mapX=.5,mapY=.5},
    {kind="encounter",name="Same",seq=9,at=now+1},
    {kind="encounter",name="Demo",seq=10,demo=true,at=now},
    {kind="encounter",name="Legacy",seq=0,at=now-1},
    {kind="encounter",name="Legacy",seq=0,at=now-1},
}
local repaired=H.Build({period="all",now=now})
check(repaired.total==3 and repaired.located==1 and repaired.excludedFuture==1,"map accepts latest eligible copy per person and sequence, excludes demos")
check(H.Select(repaired,{mapID=false,search="Legacy"}).count==2,"two legacy observations without sequence do not collapse into one")
check(H.Select(repaired,{search="Demo"}).count==0,"demo records cannot leak into personal history")
local pair={
    {kind="encounter",name="One",id="a",at=now,mapID=1,mapX=.4999,mapY=.4999},
    {kind="death",name="Two",id="b",at=now-1,mapID=1,mapX=.5001,mapY=.5001},
}
local close=H.Cluster(pair,1,64,510,340)
check(close.shown==1 and close.total==2 and close.pins[1].kind=="mixed","two overlapping badges across a cell edge stay reachable together")
check(close.pins[1].x==.4999 and close.pins[1].players==2,"merged markers retain the newest real position and distinct players")
pair[2].mapX=.8
check(H.Cluster(pair,1,64,510,340).shown==2,"separate badges remain separate")
print("map: "..checks.." checks passed")
