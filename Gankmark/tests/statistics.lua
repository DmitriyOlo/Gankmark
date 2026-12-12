-- Read-only retained-encounter statistics; native chart rendering is separate.
local base=arg and arg[1] or "."
local checks=0
local function check(value,label) assert(value,label);checks=checks+1 end
local function equal(a,b,label) check(a==b,label..": expected "..tostring(b)..", got "..tostring(a)) end
local function near(a,b,label) check(type(a)=="number" and math.abs(a-b)<0.000001,label) end
local secret=setmetatable({},{__tostring=function() error("secret string") end,__lt=function() error("secret compare") end,__index=function() error("secret index") end})
issecretvalue=function(value) return rawequal(value,secret) end
date=os.date;time=os.time
local function at(year,month,day,hour,min,sec)
    return os.time({year=year,month=month,day=day,hour=hour or 12,min=min or 0,sec=sec or 0})
end
local now=at(2026,11,28,14)
local S={};assert(loadfile(base.."/Compat.lua"))("Gankmark",S)
S.db={rememberJournal=true}
S.Memory={MAX_EVENTS=600,MAX_PEOPLE=300,TTL=30*86400,revision=1,WallNow=function() return now end}
assert(loadfile(base.."/Statistics.lua"))("Gankmark",S)
local A=S.Statistics
local function encounter(name,when,class,level,zone,seq,subZone)
    return {kind="encounter",name=name,at=when,class=class,level=level,zone=zone,seq=seq,subZone=subZone}
end
local function find(rows,key) for _,row in ipairs(rows) do if row.key==key or row.name==key then return row end end end
local function sum(rows,key) local n=0;for _,row in ipairs(rows) do n=n+(row[key or "count"] or 0) end;return n end
local function copy(t)
    if type(t)~="table" or rawequal(t,secret) then return t end
    local out={};for k,v in pairs(t) do out[k]=copy(v) end;return out
end
local function unchanged(a,b)
    if type(a)~=type(b) then return false end
    if type(a)~="table" or rawequal(a,secret) or rawequal(b,secret) then return a==b end
    for k,v in pairs(a) do if not unchanged(v,b[k]) then return false end end
    for k in pairs(b) do if a[k]==nil then return false end end
    return true
end

local empty=A.Build("all",{},now)
equal(empty.summary.encounters,0,"empty archive has no invented encounters")
equal(empty.summary.players,0,"empty archive has no invented players")
equal(empty.summary.averageLevel,nil,"empty level mean is unavailable, not zero")
equal(empty.summary.repeatPercent,0,"empty denominator remains finite")
equal(#empty.classes,10,"nine supported classes plus unknown remain available")
equal(#empty.levels,9,"fixed level bands include explicit unknown")
equal(#empty.days,14,"activity includes fourteen calendar days")
equal(#empty.hours,24,"activity includes all twenty-four local hours")
equal(empty.days[14].key,"2026-11-28","activity ends today")
equal(empty.days[1].key,"2026-11-15","activity begins thirteen calendar days earlier")
check(empty.coverage.limitedArchive,"all-time label never means complete lifetime data")
equal(S.Memory.db,nil,"reading before initialization does not create a database")

local data={people={Alpha={name="Alpha",class="MAGE",level=255,encounters=999},Manual={name="Manual",class="ROGUE",level=60}},events={
    encounter("Alpha",at(2026,11,28,11),"MAGE",40,"Альтерак",4),
    encounter("Alpha",at(2026,11,27,13),"MAGE",39,"Хилсбрад",3),
    encounter("Alpha",at(2026,11,26,13),"MAGE",38,"Хилсбрад",2),
    encounter("Beta",at(2026,11,28,9),"WARRIOR",60,"Альтерак",5),
    encounter("Gamma",at(2026,11,28,10),nil,nil,nil,6),
    {kind="target",name="Beta",at=now,level=1,class="DRUID",zone="Ложная зона",seq=7},
    {kind="note",name="Manual",at=now,seq=8},
    {kind="attack",name="Beta",at=now,seq=9},
    {kind="watch",name="Manual",at=now,seq=10},
}}
local original=copy(data)
local all=A.Analyze(data,"all",now)
equal(all.summary.encounters,5,"only retained encounter events enter totals")
equal(all.summary.players,3,"exact names are unique despite repeated observations")
equal(all.summary.repeatPlayers,1,"only players with repeated selected events count")
equal(all.summary.repeatEncounters,2,"repeat encounter count excludes each first occurrence")
near(all.summary.repeatPercent,100/3,"repeat percentage uses players rather than events")
equal(all.summary.zones,2,"unknown location is not a known zone")
equal(all.summary.activeDays,3,"active days count distinct calendar dates")
equal(all.summary.knownLevels,2,"mean excludes unknown levels")
equal(all.summary.averageLevel,50,"mean uses one latest-known snapshot per selected name")
equal(all.summary.medianLevel,50,"even sample median uses the central pair")
equal(all.summary.minLevel,40,"historical prior levels do not duplicate a player")
equal(all.summary.maxLevel,60,"newer profile level never leaks into historical stats")
equal(all.coverage.archivePeople,2,"stored contacts count is separate from selected people")
equal(all.coverage.archiveEvents,9,"archive capacity includes mixed-kind events")
equal(all.coverage.ignored,4,"targeting and authored marks are not encounters")
equal(all.coverage.unknownClass,1,"unknown class remains explicit")
equal(all.coverage.unknownLevel,1,"unknown level remains explicit")
equal(all.coverage.unknownZone,1,"unknown location counts encounter records")
equal(find(all.classes,"MAGE").count,1,"frequent player is one class sample")
equal(find(all.levels,"40-49").count,1,"latest known selected level chooses one bin")
equal(find(all.levels,"60").count,1,"level sixty remains distinct")
equal(sum(all.classes),3,"class counts partition unique players")
equal(sum(all.levels),3,"level counts partition unique players")
near(sum(all.classes,"percent"),100,"class percentages include unknown in their denominator")
near(sum(all.levels,"percent"),100,"level percentages include unknown in their denominator")
equal(find(all.zones,"zone:Хилсбрад").count,2,"zone measures retained visits")
equal(find(all.zones,"zone:Хилсбрад").players,1,"zone visit count is not a unique-player count")
equal(find(all.zones,"zone:Альтерак").players,2,"zone deduplicates players independently")
near(sum(all.zones,"percent"),100,"zone percentages partition encounters")
equal(find(all.zones,"zone:Хилсбрад").names[1],"Alpha","zone drilldown has exact names")
equal(find(all.zones,"zone:Хилсбрад").encountersByName.Alpha,2,"zone drilldown frequency is scoped to that zone")
equal(find(all.zones,"zone:Альтерак").encountersByName.Alpha,1,"another zone does not reuse the person's global count")
equal(find(all.classes,"MAGE").encountersByName.Alpha,3,"class drilldown retains the selected person's encounter total")
equal(find(all.classes,"MAGE").names[1],"Alpha","class drilldown has exact names")
equal(find(all.levels,"60").names[1],"Beta","level drilldown has exact names")
equal(all.people[1].name,"Alpha","repeat ranking puts the most encountered name first")
equal(all.people[1].count,3,"repeat ranking uses selected retained events")
equal(sum(all.days),5,"daily bins count encounter events, not player samples")
equal(all.days[14].players,3,"daily activity has unique names alongside encounter count")
equal(all.hours[14].count,2,"hour buckets use local event time")
check(unchanged(data,original),"aggregation never mutates source records or profiles")

local today=A.Build("today",data,now)
equal(today.summary.encounters,3,"today excludes yesterday's events")
equal(today.summary.repeatPlayers,0,"repeat status is scoped to selected period")
equal(find(today.people,"Alpha").count,1,"today ignores profile lifetime count")
equal(today.summary.averageLevel,50,"today uses known snapshots in today only")
equal(sum(today.days),3,"activity respects the chosen period")
check(not today.days[13].inPeriod and today.days[14].inPeriod,"excluded chart days are distinct from observed zero days")
local sevenDays=A.Build("7d",data,now).days
check(not sevenDays[7].inPeriod and sevenDays[8].inPeriod,"seven-day selection marks its exact chart boundary")
equal(A.Build("typo",data,now).period,"all","invalid period recovers to archive")

local edge={people={},events={
    encounter("StartSeven",at(2026,11,22,0,0,0),"ROGUE",9,"Zone",1),
    encounter("BeforeSeven",at(2026,11,21,23,59,59),"ROGUE",10,"Zone",2),
    encounter("StartThirty",at(2026,10,30,0,0,0),"DRUID",61,"Zone",3),
    encounter("BeforeThirty",at(2026,10,29,23,59,59),"DRUID",255,"Zone",4),
    encounter("Undated",nil,"MAGE",50,nil,5),
    encounter("Future",now+1,"PALADIN",1,"FutureZone",6),
    encounter("ExactNow",now,"PRIEST",60,"Zone",7),
}}
equal(A.Build("7d",edge,now).summary.encounters,2,"seven days includes first local midnight and exact now")
equal(A.Build("30d",edge,now).summary.encounters,4,"thirty days has a calendar boundary across months")
equal(A.Build("all",edge,now).summary.encounters,6,"all includes retained old and undated events, excludes future")
equal(A.Build("all",edge,now).summary.undated,1,"archive reports selected undated events")
equal(A.Build("today",edge,now).summary.undated,0,"restricted period does not guess undated timing")
equal(A.Build("today",edge,now).coverage.undated,1,"excluded unknown dates remain visible in coverage")
equal(A.Build("all",edge,now).coverage.future,1,"future timestamps excluded even from archive")
equal(A.Build("all",edge,now).coverage.nextFutureAt,now+1,"next future boundary is retained for cache expiry")
equal(find(A.Build("all",edge,now).levels,"61+").count,2,"supported recorded levels above sixty remain visible")

local historical={people={Alpha={name="Alpha",level=60,class="WARRIOR"}},events={
    encounter("Alpha",at(2026,11,28,12),nil,nil,"Zone",4),
    encounter("Alpha",at(2026,11,28,11),"MAGE",42,"Zone",3),
    encounter("Alpha",at(2026,11,27,11),"ROGUE",41,"Zone",2),
    encounter("OnlyOldMetadata",at(2026,11,28,12),nil,nil,"Zone",6),
    encounter("OnlyOldMetadata",at(2026,11,27,11),"DRUID",60,"Zone",5),
}}
local h=A.Build("today",historical,now)
equal(find(h.people,"Alpha").level,42,"missing latest level uses known selected-period encounter snapshot")
equal(find(h.people,"Alpha").class,"MAGE","class never falls back to unrelated current profile")
equal(find(h.people,"OnlyOldMetadata").level,nil,"metadata outside selected period does not fill unknowns")
equal(h.coverage.unknownLevel,1,"unknown remains honest after scoped metadata lookup")

local duplicates={people={},events={
    [1]=encounter("Alpha",now,"MAGE",40,"Zone",12),
    [3]=encounter("Alpha",now,"MAGE",40,"Zone",12),
    [7]=encounter("Alpha",now,"MAGE",40,"Zone",13),
    [9]=encounter("Beta",now,"WARRIOR",60,"Zone",12),
    [11]=encounter("Legacy",now,nil,nil,nil,0),
    [13]=encounter("Legacy",now,nil,nil,nil,0),
    metadata=encounter("NotArray",now,"MAGE",1,"Zone",88),
}}
local eligible=A.Build("all",{events={
    encounter("Alpha",now,"MAGE",40,"Zone",12),encounter("Alpha",now+1,"MAGE",60,"Zone",12),
}},now)
equal(eligible.summary.encounters,1,"future duplicate cannot suppress a valid visit")
equal(eligible.summary.maxLevel,40,"future duplicate cannot leak a later level")
equal(eligible.coverage.nextFutureAt,now+1,"future duplicate expires the cache at its boundary")
equal(all.hours[14].players,1,"hourly drilldown keeps unique identities across multiple days")
equal(all.hours[14].names[1],"Alpha","hourly drilldown lists actual people")
equal(all.hours[14].encountersByName.Alpha,2,"hourly drilldown counts only this hour")
equal(all.days[14].encountersByName.Alpha,1,"daily drilldown counts only this day")
local d=A.Build("all",duplicates,now)
equal(d.summary.encounters,5,"same positive sequence dedupes; distinct sequences and zero legacy remain")
equal(d.coverage.duplicates,1,"duplicate evidence is reported separately")
equal(d.coverage.archiveEvents,6,"sparse numeric entries are not silently dropped")
equal(d.summary.players,3,"same sequence on different exact names does not merge identities")
equal(d.people[1].name,"Alpha","equal counts sort deterministically by exact name")
equal(d.zones[1].names[1],"Alpha","group drilldown orders by grouping frequency")
equal(d.zones[1].names[2],"Beta","group drilldown contains each identity once")

local colliding=A.Build("all",{events={encounter("NamedZone",now,"MAGE",40,"UNKNOWN",1),encounter("MissingZone",now,"MAGE",40,nil,2)}},now)
equal(#colliding.zones,2,"a real zone named UNKNOWN does not merge with unknown location")
check(find(colliding.zones,"zone:UNKNOWN") and not find(colliding.zones,"zone:UNKNOWN").unknown,"real zone uses a typed public key")
check(find(colliding.zones,"unknown") and find(colliding.zones,"unknown").unknown,"unknown location has a distinct typed key and flag")
equal(find(colliding.zones,"zone:UNKNOWN").encountersByName.NamedZone,1,"typed key resolves the real zone's exact name group")
equal(find(colliding.zones,"unknown").encountersByName.NamedZone,nil,"unknown group cannot leak the named location's players")

local places={people={Legacy={lastZone="Azshara",lastSubZone="Invented"}},events={
    encounter("Alpha",now,"MAGE",40,"Azshara",1,"Camp"),
    encounter("Alpha",now-10,"MAGE",40,"Azshara",2,"Camp"),
    encounter("Beta",now,"WARRIOR",60,"Barrens",3,"Camp"),
    encounter("Legacy",now,nil,nil,"Azshara",4),
    encounter("Empty",now,nil,nil,"Barrens",5,"  "),
    encounter("Same",now,nil,nil,"Azshara",6,"Azshara"),
    encounter("Secret",now,nil,nil,"Azshara",7,secret),
    encounter("Orphan",now,nil,nil,nil,8,"Camp"),
    encounter("Old",at(2026,11,27,11),nil,nil,"Azshara",9,"OldCamp"),
    encounter("Undated",nil,nil,nil,"Azshara",10,"Timeless"),
}}
local placesBefore=copy(places)
local sub=A.Build("today",places,now)
local function place(rows,zone,subZone)
    for _,row in ipairs(rows) do if row.zone==zone and row.subZone==subZone then return row end end
end
equal(sub.summary.encounters,8,"subzones partition existing encounters without adding counts")
equal(sum(sub.subzones),sub.summary.encounters,"unknown subzones remain in the encounter denominator")
equal(sub.summary.zones,2,"subzones do not inflate zone summary")
equal(sub.summary.subzones,2,"known subzone count uses zone and subzone pairs")
equal(#sub.subzones,5,"missing subzone is grouped separately within each parent zone")
equal(sub.coverage.unknownSubZone,5,"missing, blank, duplicated, hidden and orphan subzones remain unknown")
local azCamp=place(sub.subzones,"Azshara","Camp");local barrensCamp=place(sub.subzones,"Barrens","Camp")
check(azCamp and barrensCamp and azCamp.key~=barrensCamp.key,"same-named subzones in different zones have distinct identities")
equal(azCamp.count,2,"subzone count includes retained repeated encounters")
equal(azCamp.players,1,"subzone unique names exclude repeated observations")
equal(azCamp.names[1],"Alpha","subzone drilldown preserves exact observed identity")
equal(azCamp.encountersByName.Alpha,2,"subzone drilldown reports local encounters")
equal(azCamp.encountersByName.Beta,nil,"subzone drilldown excludes same-named subzone in another zone")
near(azCamp.percent,25,"subzone percentages include unrecorded subzones in denominator")
equal(azCamp.label,"Azshara / Camp","subzone label includes its parent zone")
equal(place(sub.subzones,"Azshara",nil).count,3,"older records do not borrow subzone from current profiles")
check(place(sub.subzones,nil,nil).unknown,"orphan subzone is not presented as a known location")
equal(A.Build("all",places,now).summary.subzones,4,"all archive includes old and undated known subzones")
check(not place(sub.subzones,"Azshara","OldCamp"),"subzones respect the selected calendar period")
check(unchanged(places,placesBefore),"statistics never fills or edits stored subzones")
local ambiguous=A.Build("all",{events={
    encounter("First",now,nil,nil,"A / B",1,"C"),
    encounter("Second",now,nil,nil,"A",2,"B / C"),
}},now)
equal(#ambiguous.subzones,2,"display separators cannot merge distinct zone-subzone pairs")
check(ambiguous.subzones[1].key~=ambiguous.subzones[2].key,"pair keys remain unambiguous even for identical display labels")

local corrupt={people={Good={},[1]={},Secret=secret},events={
    secret,{},encounter("bad/name",now,"MAGE",50,"Zone",1),
    encounter("SecretFields",secret,secret,secret,secret,secret),
    encounter("InvalidValues",0/0,"DEATHKNIGHT",math.huge,"   ",0),
    encounter("Fraction",now,"MAGE",40.5,"Zone",0),
    encounter("Demo",now,"MAGE",60,"Zone",2),
}}
corrupt.events[7].demo=true
local c=A.Build("all",corrupt,now)
equal(c.summary.encounters,3,"invalid names, secret rows and demonstrations cannot create samples")
equal(c.summary.players,3,"valid exact-name records with unavailable metadata remain known names")
equal(c.coverage.archivePeople,1,"only valid stored named profiles count for capacity")
equal(c.coverage.unknownLevel,3,"secret, infinite and fractional levels are unknown")
equal(c.coverage.unknownClass,2,"unsupported and secret classes are unknown")
equal(c.summary.undated,2,"invalid or hidden epochs are explicitly undated")
equal(c.coverage.unknownZone,2,"blank and hidden zones remain unknown")
equal(A.Build("today",corrupt,now).summary.encounters,1,"undated metadata never gains an arbitrary day")

local noClock=A.Build("all",data,false)
check(not noClock.clockAvailable,"unavailable current date is explicit")
equal(noClock.summary.encounters,5,"all archive remains usable without a clock")
equal(#noClock.days,0,"relative daily chart is absent without a clock")
equal(A.Build("today",data,false).summary.encounters,0,"today never guesses a date without clock")
local savedDate=date;date=nil
local noCalendar=A.Build("7d",data,now)
check(not noCalendar.clockAvailable and noCalendar.summary.encounters==0,"missing date API fails closed for calendar filters")
equal(A.Build("all",data,now).summary.encounters,5,"archive remains usable if date API is missing")
date=savedDate

-- These local dates straddle both DST transitions when run with
-- TZ=America/New_York; every boundary remains civil-midnight based.
for _,fixture in ipairs({{2026,3,9},{2026,11,2},{2024,3,1},{2027,1,1}}) do
    local boundaryNow=at(fixture[1],fixture[2],fixture[3],0,30)
    local current=os.date("*t",boundaryNow);local before=copy(current);before.day=before.day-6;before.hour=0;before.min=0;before.sec=0;before.isdst=nil
    local start=os.time(before)
    local sample={events={encounter("Start",start,"MAGE",1,"Zone",1),encounter("Before",start-1,"MAGE",1,"Zone",2),encounter("Now",boundaryNow,"MAGE",1,"Zone",3)}}
    local result=A.Build("7d",sample,boundaryNow)
    equal(result.summary.encounters,2,"local seven-day boundary survives DST, leap day or year edge")
    local keys={};for _,row in ipairs(result.days) do check(not keys[row.key],"fourteen chart dates stay unique across transitions");keys[row.key]=true end
    equal(#result.days,14,"fourteen calendar bins survive transitions")
end

S.Memory.db=data;A.ClearCache()
local cached=A.Get("all")
check(A.Get("all")==cached,"unchanged visible refresh reuses the result")
now=now+10;check(A.Get("all")==cached,"ordinary within-day time does not force reaggregation")
S.Memory.revision=S.Memory.revision+1
check(A.Get("all")~=cached,"archive revision invalidates the cache")
cached=A.Get("all");S.db.rememberJournal=false
check(A.Get("all")~=cached and not A.Get("all").coverage.rememberJournal,"session-only persistence status invalidates cache")
cached=A.Get("all");S.Memory.db=copy(data)
check(A.Get("all")~=cached,"database replacement invalidates the cache")
cached=A.Get("all");check(A.Get("today")~=cached,"period changes invalidate cache")
cached=A.Get("today");now=at(2026,11,29,0,1)
check(A.Get("today")~=cached and A.Get("today").summary.encounters==0,"local midnight expires day-sensitive cache")
now=at(2026,11,28,14);S.Memory.db={events={encounter("Soon",now+10,"MAGE",50,"Zone",1)}};A.ClearCache()
local future=A.Get("all");equal(future.summary.encounters,0,"future event excluded on first cached read")
now=now+9;check(A.Get("all")==future,"future boundary need not invalidate early")
now=now+1;equal(A.Get("all").summary.encounters,1,"same-day future boundary expires cache without revision")
now=now-20;equal(A.Get("all").summary.encounters,0,"wall-clock rollback reevaluates future filtering")
S.db.archiveEvents=600;S.Memory.db={events={}};for i=1,600 do S.Memory.db.events[i]={kind="note",name="Note",seq=i} end
check(A.Build("all",S.Memory.db,now).coverage.atCapacity,"archive capacity includes non-encounter records")
equal(A.Build("all",S.Memory.db,now).summary.encounters,0,"full archive need not contain any encounters")
local beforeUnlimited=copy(S.Memory.db)
S.db.archivePeople=0;S.db.archiveEvents=0;S.db.archiveDays=0
local unlimited=A.Get("all")
check(not unlimited.coverage.atCapacity and not unlimited.coverage.limitedArchive,"zero limits are unlimited, not a permanently full archive")
equal(unlimited.coverage.maxPeople,0,"statistics reports configured unlimited names")
equal(unlimited.coverage.ttlDays,0,"statistics reports no time expiry")
S.db.archiveEvents=500;S.db.archiveDays=45
local configured=A.Get("all")
check(configured~=unlimited and configured.coverage.atCapacity,"changing limits invalidates cache without changing history revision")
equal(configured.coverage.ttlDays,45,"configured retention age reaches statistics")
check(unchanged(S.Memory.db,beforeUnlimited),"statistics never prunes history when storage preferences change")
print("PASS statistics: "..checks.." assertions (simulated Lua 5.1)")
