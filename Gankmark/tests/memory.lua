-- Standalone Lua 5.1 regression suite for the observation diary.
-- Run: lua tests/memory.lua /path/to/Gankmark
local base=arg and arg[1] or "."
local checks=0
local function check(value,label) assert(value,label);checks=checks+1 end
local clock,mono=1800000000,100
local secret=setmetatable({},{__tostring=function() error("secret string") end,__lt=function() error("secret compare") end,__index=function() error("secret index") end})
issecretvalue=function(v) return rawequal(v,secret) end
GetTime=function() return mono end
GetServerTime=function() return clock end
time=nil;date=os.date
local zone,sub="Сумеречный лес",nil
GetRealZoneText=function() return zone end
GetSubZoneText=function() return sub end
local S={};assert(loadfile(base.."/Compat.lua"))("Gankmark",S)
S.db=S.Settings({archivePeople=300,archiveEvents=600,archiveDays=30,archiveZones=12,archiveRecollections=200});assert(loadfile(base.."/Memory.lua"))("Gankmark",S)
local M=S.Memory
local beforeInit=M.StorageStats()
check(beforeInit.people==0 and beforeInit.events==0 and M.db==nil,"storage inspection before initialization does not create a database")
M.Initialize()
local function reset()
    clock=1800000000;mono=100;zone="Сумеречный лес";sub=nil
    GetServerTime=function() return clock end;time=nil
    S.db=S.Settings({archivePeople=300,archiveEvents=600,archiveDays=30,archiveZones=12,archiveRecollections=200});M.Initialize()
end
local function advance(seconds) mono=mono+seconds;if clock then clock=clock+seconds end end
local function player(name)
    return {name=name or "Знакомый Разбойник",active=true,class="ROGUE",className="Разбойник",level=34,guild="Странники",guid="PRIVATE-GUID",unit="nameplate5",displayHP=secret,hp=555}
end
local function size(t) local n=0;for _ in pairs(t) do n=n+1 end;return n end
local function plainSaved(value)
    if type(value)~="table" then return end
    for k,v in pairs(value) do
        check(k~="guid" and k~="unit" and k~="hp" and k~="displayHP" and k~="lastMono","saved data contains no live unit/health/session handles")
        check(not rawequal(v,secret),"no secret saved")
        if type(v)=="table" then plainSaved(v) end
    end
end

local r=player();M.Update({r})
local p=M.Get(r.name)
check(p and p.encounters==1 and p.firstSeen==clock and p.firstZone==zone,"first actual observation starts dated encounter")
check(#M.Timeline(r.name)==1 and M.Timeline()[1].kind=="encounter","one meaningful initial entry")
check(not r.familiar and r.encounters==1,"first observed player is not presented as familiar")
local revision=M.revision
for i=1,50 do advance(30);M.Update({player()}) end
check(p.encounters==1 and #M.Timeline()==1,"continuous presence never becomes multiple encounters")
advance(600);M.Update({player()})
check(p.encounters==1,"long scan pause without observed absence is not a new encounter")
check(M.revision==revision,"repeated unchanged observations do not invalidate whole book")
check(p.lastSeen==clock,"last observation timestamp continues updating")
advance(119);M.Update({})
local returned=player();M.Update({returned})
check(p.encounters==1,"119-second absence stays one encounter")
advance(120);M.Update({})
returned=player();M.Update({returned})
check(p.encounters==2 and returned.familiar,"120-second absence starts next encounter")
check(returned.previousEncounterZone==zone and returned.previousEncounterAt==clock-120,"return context captures prior location and sighting")
local events=#M.Timeline()
zone="Красногорье";advance(1);M.Update({player()})
check(p.encounters==2 and #M.Timeline()==events and p.lastZone==zone,"zone change updates context without inventing another meeting")
check(#p.zones==2 and p.zones[1]==zone,"known zones are unique and newest-first")
local zoneRevision=M.revision
zone="Сумеречный лес";advance(1);M.Update({player()})
check(p.zones[1]==zone and M.revision>zoneRevision,"revisiting a known zone refreshes displayed context and order")
for i=1,20 do zone="Зона "..i;advance(1);M.Update({player()}) end
check(#p.zones==12,"location list is bounded")

local threatening=player();threatening.targetsMe=true;M.Update({threatening,threatening})
check(p.targets==1 and M.Timeline()[1].kind=="target","one target event per encounter even for duplicate aliases")
for i=1,5 do M.Update({player()});M.Update({threatening}) end
check(p.targets==1,"repeated retargeting within encounter does not inflate targeting episodes")
local savedBefore=M.Sanitize(S.db.memory);S.db.memory=savedBefore;M.Initialize();p=M.Get(r.name)
advance(10);M.Update({threatening})
check(p.encounters==2 and p.targets==1,"reload inside encounter does not duplicate observation or targeting")
advance(120);M.Update({});M.Update({threatening})
check(p.encounters==3 and p.targets==2,"new encounter can record targeting once again")

local before=p.encounters
clock=clock-3600;mono=mono-50;M.Update({player()})
check(p.encounters==before,"clock rollback does not fabricate a reunion")
check(M.Age(p.lastSeen)~="только что","future timestamp after rollback is not falsely called current")
advance(1);M.Update({player()})
check(p.encounters==before,"normal updates after rollback remain same encounter")
local oldclock=clock;clock=nil;GetServerTime=function() return secret end
M.Update({player()})
check(p.lastSeen~=mono,"missing wall clock never stores monotonic time as date")
advance(360);M.Update({});M.Update({player()})
check(p.encounters==before+1,"long absence can be recognized with session clock while wall clock unavailable")
check(M.Timeline()[1].at==nil and M.Timeline()[1].stamp=="Время не записано","undated event remains explicitly undated")
S.db.memory=M.Sanitize(M.db);M.Initialize();p=M.Get(r.name);before=p.encounters
M.Update({player()})
check(p.encounters==before,"reload without wall time does not invent interval length")
check(M.Age(nil)=="время не записано","unknown date has explicit readable label")
clock=oldclock;GetServerTime=function() return nil end;time=function() return clock end
advance(120);M.Update({});M.Update({player()})
check(M.Timeline()[1].at==clock,"public time fallback supplies actual epoch")

reset()
r=player();r.active=false;M.Update({r})
r=player();r.demo=true;M.Update({r})
r=player();r.name=secret;M.Update({r})
r=player();r.name="Bad; Name";M.Update({r})
check(#M.People()==0 and #M.Timeline()==0,"stale demo secret and invalid identities never create diary entries")
r=player();r.class=secret;r.level=secret;r.guild=secret;M.Update({r})
p=M.Get(r.name)
check(not p.class and not p.level and not p.guild,"hidden metadata omitted without arithmetic or formatting")
plainSaved(M.db)
check(M.SummaryText(r.name):find("Первая встреча",1,true) and M.SummaryText(r.name):find(zone,1,true),"human summary describes observed location")
check(M.DescribeEvent(M.Timeline()[1]):find(zone,1,true),"encounter card has a location description")

local repaired=M.Sanitize({people={["Восстановленный Игрок"]={encounters=1,lastSeen=clock,zones={[1]="Первая зона",[5]="Последняя зона"}}},events={
    [1]={seq=1,name="Восстановленный Игрок",kind="encounter",at=clock-10},
    [7]={seq=2,name="Восстановленный Игрок",kind="target",at=clock}}})
check(#repaired.events==2 and repaired.events[1].kind=="target" and repaired.events[2].kind=="encounter","sparse saved event arrays retain later actual observations in chronological sequence")
check(#repaired.people["Восстановленный Игрок"].zones==2 and repaired.people["Восстановленный Игрок"].zones[2]=="Последняя зона","a missing saved zone index does not hide later recorded locations")

S.db.watchlist["Старый Враг"]=true;S.db.notes["Старый Друг"]="Помог у моста"
check(M.Get("Старый Враг").encounters==0 and M.Get("Старый Друг").encounters==0,"saved marks and notes provide virtual unobserved dossiers")
check(#M.People("",true)==1 and M.People("",true)[1].name=="Старый Враг","watched view includes old marks before observation")
check(#M.People()==3 and #M.Timeline()==1,"virtual profiles do not manufacture encounter events")
check(M.SummaryText("Старый Враг"):find("Подтверждённых наблюдений пока нет",1,true),"unobserved dossier does not invent history")
M.Mark("watch","Старый Враг");M.Mark("note","Старый Друг")
check(M.Get("Старый Враг").encounters==0,"mark is not a meeting")
check(M.Timeline()[1].action=="updated" and M.Timeline()[1].text==nil,"note event records edit without a private text snapshot")
S.db.notes["Старый Друг"]=nil;M.Mark("note","Старый Друг")
check(M.DescribeEvent(M.Timeline()[1])=="Ты удалил заметку","cleared note is described accurately")
check(not M.Mark("kill","Unknown Person") and not M.Mark("note","[target]"),"unknown events and invalid names rejected")
S.db.notes["Старый Друг"]="Мост"
M.SetPersistence(false);advance(121);M.Update({player()})
check(S.db.rememberJournal==false and next(S.db.memory)==nil and #M.Timeline()>0,"persistence off keeps live session but saves nothing")
M.SetPersistence(true)
check(S.db.memory==M.db and #S.db.memory.events>0,"persistence on retains live session archive")
M.Clear()
check(#M.Timeline()==0 and size(M.db.people)==0,"clear removes observational archive")
check(S.db.notes["Старый Друг"]=="Мост" and S.db.watchlist["Старый Враг"] and #M.People()==2,"clear preserves user-written notes and marks")
M.SetPersistence(false);S.db.memory={people={["Stale Import"]={encounters=7}}};M.Initialize()
check(size(M.db.people)==0 and next(S.db.memory)==nil,"disabled persistence ignores stale saved archive on load")

reset()
S.db.watchlist["Kept Enemy"]=true;S.db.notes["Noted Enemy"]="Keep"
M.Update({player("Kept Enemy"),player("Noted Enemy"),player("Ordinary Enemy")})
advance(31*86400);M.Update({})
check(M.Get("Kept Enemy").encounters==1 and M.Get("Noted Enemy").encounters==1,"notes and marks protect observed profiles from time expiry")
check(not M.Get("Ordinary Enemy"),"ordinary profile expires after thirty days")
for _,e in ipairs(M.Timeline()) do check(e.name~="Ordinary Enemy","expired profile events pruned") end
for i=1,350 do advance(1);M.Update({player("Crowd "..i)}) end
check(size(M.db.people)==300 and size(M.runtime)<=300,"persistent and transient archive identity counts bounded")
check(M.Get("Kept Enemy").encounters==1 and M.Get("Noted Enemy").encounters==1,"size eviction prioritizes notes and marks")
for i=1,800 do M.Mark("watch","Kept Enemy") end
check(#M.Timeline()==600,"event history hard capped at six hundred")
check(M.Timeline()[1].seq>M.Timeline()[600].seq,"newest-first event order survives cap")

reset()
local crowd={};for i=1,350 do crowd[i]=player("Concurrent "..i) end
M.Update(crowd);local firstSerial=M.db.serial
for i=1,10 do advance(1);M.Update(crowd) end
check(size(M.db.people)==300 and M.db.serial==firstSerial,"over-cap simultaneous crowd does not churn records and false new encounters")
local untracked=0;for _,r in ipairs(crowd) do if r.memoryFull then untracked=untracked+1 end end
check(untracked==50,"over-cap observations remain identifiable as uncached")
local admitted=crowd[350];M.Update({admitted})
check(not admitted.memoryFull and admitted.encounters==1,"previously uncached record clears overflow flag once admitted")

reset()
local corrupt={people={
 ["Valid Person"]={name="WRONG",encounters=3,targets=999,firstSeen=clock+100,lastSeen=clock,zones={"A","A","B"},guid="should vanish",class=secret,level=0/0},
 ["Bad; Name"]={encounters=1},["Secret Person"]=secret},events={
 {name="Valid Person",kind="encounter",at=clock,seq=2,unit="secret",displayHP=secret},
 {name="Valid Person",kind="target",at=secret,seq=3},
 {name="Valid Person",kind="kill",at=clock,seq=4},
 {name="Missing Person",kind="encounter",seq=9},secret},serial=secret}
local safe=M.Sanitize(corrupt)
check(size(safe.people)==1 and safe.people["Valid Person"].name=="Valid Person","sanitizer uses validated map identity and rejects invalid profiles")
check(safe.people["Valid Person"].firstSeen==nil and safe.people["Valid Person"].targets==3,"corrupt dates and counters normalized without fictional history")
check(#safe.people["Valid Person"].zones==2 and safe.people["Valid Person"].level==nil,"zone duplicates and invalid levels removed")
check(#safe.events==2 and safe.events[1].seq==3 and safe.serial==3,"events sorted and serial recovered from accepted entries")
check(safe.events[1].at==nil and safe.events[1].stamp=="Время не записано","secret event dates are not exposed")
plainSaved(safe)
check(size(M.Sanitize(secret).people)==0,"secret root safely treated as missing")
local old={people={["Marked Before Login"]={encounters=5,lastSeen=clock-31*86400}},events={}}
local incoming={watchlist={["Marked Before Login"]=true},notes={}}
check(M.Sanitize(old,incoming).people["Marked Before Login"].encounters==5,"login sanitation protects marks from incoming preferences before S.db assignment")
check(not M.Sanitize(old).people["Marked Before Login"],"unprotected expired imported profile is removed")

reset();M.Update({player("Zebra Person"),player("Alpha Person")})
check(M.People()[1].name=="Alpha Person","equal observation timestamps sorted deterministically by name")
advance(1);M.Update({player("Zebra Person")})
check(M.People()[1].name=="Zebra Person","more recent player sorts first")
check(#M.People("strange")==0 and #M.People("zebra")==1,"plain substring name search works without pattern interpretation")
check(M.Age(clock-120)=="2 мин назад" and M.Age(clock-7200)=="2 ч назад","relative ages use available wall time")

-- Presence is transient and does not turn the archive into a live roster.
reset()
check(M.Presence("Unknown Person").state=="archive" and M.Presence(secret).state=="archive","unknown and secret names have no current observation")
check(M.WallNow()==clock,"public wall clock API exposes the same absolute time used by encounters")
local livePlayer=player("Present Person");livePlayer.source="plate";livePlayer.targetsMe=true
M.Update({livePlayer})
local presence=M.Presence(livePlayer.name)
check(presence.state=="live" and presence.source=="plate" and presence.targetsMe,"public live snapshot identifies fresh observation and threat")
check(presence.age==nil and presence.remaining==nil,"fresh observation does not display invented stale timers")
check(M.live~=M.db and M.db.live==nil and M.db.people[livePlayer.name].source==nil,"presence is never attached to saved profiles")
check(M.live[livePlayer.name]~=livePlayer and M.live[livePlayer.name].guid==nil and M.live[livePlayer.name].unit==nil and M.live[livePlayer.name].hp==nil,"transient presence copies only public display metadata")
presence.state="archive"
check(M.Presence(livePlayer.name).state=="live","returned status is a snapshot that cannot mutate internal presence")
local liveRevision=M.liveRevision
advance(0.2);M.Update({livePlayer})
check(M.liveRevision==liveRevision,"unchanged scans do not invalidate book presence")
livePlayer.targetsMe=false;M.Update({livePlayer})
check(M.liveRevision==liveRevision+1 and not M.Presence(livePlayer.name).targetsMe,"threat change increments presence revision")
local stale=player(livePlayer.name);stale.active=false;stale.source="plate";stale.targetsMe=true;stale.lostAt=mono;stale.remaining=40
M.Update({stale});liveRevision=M.liveRevision
check(M.Presence(stale.name).state=="stale" and M.Presence(stale.name).age==0 and not M.Presence(stale.name).targetsMe,"cached observation is explicit and never reports old targeting as current")
advance(12);stale.remaining=28;M.Update({stale});presence=M.Presence(stale.name)
check(presence.age==12 and presence.remaining==28 and M.liveRevision==liveRevision,"countdown advances without semantic revision churn")
advance(28)
check(M.Presence(stale.name).state=="archive","elapsed stale snapshot cannot remain current when scanner is paused")
M.Update({});check(M.liveRevision==liveRevision+1 and next(M.live)==nil,"removed source leaves no transient live membership")
M.Update({livePlayer});M.Initialize()
check(M.Presence(livePlayer.name).state=="archive" and M.Get(livePlayer.name).encounters==1,"reload retains archive but does not resurrect a live player")
M.Update({livePlayer});M.Clear()
check(M.Presence(livePlayer.name).state=="archive" and next(M.live)==nil,"clear removes transient references as well as history")
local secretRecord=player("Private Person");secretRecord.source=secret;secretRecord.targetsMe=secret
M.Update({secretRecord});presence=M.Presence(secretRecord.name)
check(presence.state=="live" and presence.source==nil and not presence.targetsMe,"secret source and target state are never formatted or copied")
secretRecord.active=false;secretRecord.lostAt=secret;secretRecord.remaining=secret;M.Update({secretRecord})
presence=M.Presence(secretRecord.name)
check(presence.state=="stale" and presence.age==nil and presence.remaining==nil,"unknown cached timing stays unknown")
local demo=player("Fiction Person");demo.demo=true;M.Update({demo})
check(M.Presence(demo.name).state=="archive" and not M.Get(demo.name),"demo cannot populate current presence or archive")
local duplicateA=player("Shared Identity");duplicateA.active=false;duplicateA.remaining=20
local duplicateB=player("Shared Identity");duplicateB.source="target"
local duplicateC=player("Shared Identity");duplicateC.targetsMe=true
M.Update({duplicateA,duplicateB,duplicateC})
check(M.Presence(duplicateA.name).state=="live" and M.Presence(duplicateA.name).targetsMe,"fresh duplicate token wins over stale snapshot and combines public targeting")

-- Copying a dossier is a read-only snapshot of retained facts and the current note.
reset();local exported=player("Copy Person");M.Update({exported})
S.db.watchlist[exported.name]=true;S.db.notes[exported.name]="Старая тайная пометка";M.Mark("note",exported.name)
S.db.notes[exported.name]="Новая пометка\nВторая строка";M.Mark("note",exported.name)
local serialBefore=M.db.serial;local revisionBefore=M.revision;local copy=M.Export(exported.name)
check(copy:find("Copy Person",1,true) and copy:find("Разбойник",1,true) and copy:find("Странники",1,true),"copy includes identity metadata")
check(copy:find(os.date("%d.%m.%Y %H:%M:%S",clock),1,true) and copy:find(zone,1,true),"copy includes exact dates and observed locations")
check(copy:find("Чёрный список: да",1,true) and copy:find("Новая пометка",1,true),"copy includes current personal annotation and mark")
check(not copy:find("Старая тайная",1,true) and not copy:find("PRIVATE-GUID",1,true) and not copy:find("nameplate5",1,true),"copy contains neither superseded notes nor private runtime handles")
check(copy:find("есть свежие данные",1,true) and copy:find("Всего встреч в досье: 1",1,true),"copy separates fresh presence from retained encounter count")
check(M.db.serial==serialBefore and M.revision==revisionBefore and #M.Timeline()==3,"copy does not mutate or create history")
S.db.notes[exported.name]=nil;M.Mark("note",exported.name);copy=M.Export(exported.name)
check(copy:find("Заметки нет.",1,true) and not copy:find("Новая пометка",1,true),"deleting a note removes its contents from future exports")
check(M.Timeline()[1].action=="removed" and M.DescribeEvent(M.Timeline()[1])=="Ты удалил заметку","note removal retains only a neutral action")
local legacy={people={[exported.name]={encounters=1}},events={
    {name=exported.name,kind="note",seq=1,at=clock,text="Legacy sensitive text"},
    {name=exported.name,kind="note",seq=2,at=clock},
    {name=exported.name,kind="note",seq=3,at=clock,action="updated",text="Must vanish"}}}
local migrated=M.Sanitize(legacy)
check(migrated.events[1].action=="updated" and migrated.events[2].action=="removed" and migrated.events[3].action=="updated","legacy note events migrate into neutral actions")
check(migrated.events[1].text==nil and migrated.events[3].text==nil,"legacy private note bodies are discarded on sanitation")
M.Update({});copy=M.Export(exported.name)
check(copy:find("Сейчас: архив; свежего наблюдения нет",1,true),"archive export does not imply online or nearby status")
S.db.notes["Saved Only"]="Без встреч";copy=M.Export("Saved Only")
check(copy:find("Подтверждённых наблюдений пока нет",1,true) and copy:find("Без встреч",1,true),"manually saved dossier exports notes without invented sightings")
check(M.Export("Missing Person")==nil and M.Export(secret)==nil,"unknown and secret dossier cannot be exported")
local longNote=string.rep("я",320).."\nНовая строка"
S.db.notes["Saved Only"]=longNote
check(M.Export("Saved Only"):find(longNote,1,true),"copy retains multiline Cyrillic note beyond the old byte limit")
GetServerTime=function() return nil end;time=nil
check(M.WallNow()==nil,"missing wall clock is not replaced by session time")

-- The default snapshot and the archive status share the requested one minute.
reset();S.db.retention=nil
local minute=player("Minute Snapshot");minute.active=false;minute.lostAt=mono
M.Update({minute})
check(M.Presence(minute.name).remaining==60,"missing retention falls back to the sixty-second default")
advance(45)
check(M.Presence(minute.name).state=="stale" and M.Presence(minute.name).age==45 and M.Presence(minute.name).remaining==15,"minute snapshot remains explicit through the last fifteen seconds")
advance(15)
check(M.Presence(minute.name).state=="archive","default snapshot becomes archival after sixty seconds")
minute.lostAt=nil;minute.remaining=20;M.Update({minute})
check(M.Presence(minute.name).age==40,"remaining-only snapshot uses the same one-minute default for age")

-- Capacity status concerns persisted dossiers, never an invented roster cap.
reset();S.db.notes["Virtual Note"]="Пометка";S.db.watchlist["Virtual Mark"]=true
local stats=M.StorageStats()
check(stats.people==0 and stats.events==0 and stats.unsavedActive==0 and not stats.full,"virtual annotations do not count as stored or unsaved active dossiers")
local protectedCrowd={}
for i=1,300 do
    local name="Protected "..i;S.db.watchlist[name]=true;protectedCrowd[#protectedCrowd+1]=player(name)
end
M.Update(protectedCrowd)
local extraA=player("Overflow Alpha");local extraB=player("Overflow Beta")
protectedCrowd[#protectedCrowd+1]=extraA;protectedCrowd[#protectedCrowd+1]=extraB
local secretName=player();secretName.name=secret;protectedCrowd[#protectedCrowd+1]=secretName
local fiction=player("Overflow Fiction");fiction.demo=true;protectedCrowd[#protectedCrowd+1]=fiction
local noFresh=player("Overflow Cached");noFresh.active=false;noFresh.remaining=60;protectedCrowd[#protectedCrowd+1]=noFresh
local stableSerial=M.db.serial;local stableRevision=M.revision
M.Update(protectedCrowd);stats=M.StorageStats()
check(stats.people==300 and stats.events==300 and stats.maxPeople==300 and stats.maxEvents==600 and stats.full,"storage reports actual bounded profile and event counts")
check(stats.unsavedActive==2 and M.Presence(extraA.name).state=="live" and M.Presence(extraB.name).state=="live","full protected archive reports uncached live identities without limiting live presence")
advance(1);M.Update(protectedCrowd)
check(M.db.serial==stableSerial and M.revision==stableRevision and M.StorageStats().unsavedActive==2,"repeated capacity failures do not invent additional encounters")
stats.people=0;stats.unsavedActive=999
check(M.StorageStats().people==300 and M.StorageStats().unsavedActive==2 and M.db.serial==stableSerial,"reading or modifying returned storage stats cannot alter archive contents")
extraA.active=false;extraA.remaining=60;extraB.active=false;extraB.remaining=60;M.Update(protectedCrowd)
check(M.StorageStats().unsavedActive==0,"uncached stale snapshots no longer count as active omissions")
reset();M.Update({player("Long Chronicle")})
for i=1,600 do M.Mark("watch","Long Chronicle") end
stats=M.StorageStats()
check(stats.people==1 and stats.events==600 and stats.full and stats.unsavedActive==0,"event capacity alone is reported without claiming missing active players")

-- Confirmed hostile-action episodes are separate from live-unit encounters.
reset();S.db.blacklist={};local attacker="Confirmed Attacker"
S.db.blacklist[attacker]={firstAt=clock,lastAt=clock,count=1,event="SPELL_DAMAGE",spell="Ледяная стрела"}
S.db.watchlist[attacker]=true
local evidence={at=clock,zone="Предгорья Хилсбрада",event="SPELL_DAMAGE",spell="Ледяная стрела",amount=secret,guid="PRIVATE-ATTACK-GUID",unit="nameplate9"}
check(M.Attack(attacker,evidence),"confirmed offensive action can create a history episode")
local attackProfile=M.Get(attacker);local attack=M.Timeline(attacker)[1]
check(attackProfile.encounters==0 and attackProfile.targets==0 and attackProfile.firstSeen==nil and attackProfile.lastSeen==nil,"attack-only profile does not invent live observation dates or encounter counts")
check(attack.kind=="attack" and attack.at==clock and attack.zone==evidence.zone and attack.event=="SPELL_DAMAGE" and attack.spell==evidence.spell,"attack history retains only known public evidence")
check(attack.amount==nil and attack.guid==nil and attack.unit==nil and M.Presence(attacker).state=="archive","combat evidence neither retains private handles nor fabricates live presence")
check(M.DescribeEvent(attack)=="Атака по тебе в открытом мире: Ледяная стрела","attack wording states observed action without initiator or kill claims")
check(M.SummaryText(attacker):find("Встреч в живом списке пока не записано",1,true),"attack-only dossier distinguishes confirmed action from live roster history")
advance(1);M.Update({player(attacker)})
check(M.Get(attacker).encounters==1 and #M.Timeline(attacker)==2,"first later live observation starts exactly one encounter alongside attack history")
local observationAt=M.Get(attacker).lastSeen
advance(121);evidence.at=clock;check(M.Attack(attacker,evidence),"another independently grouped episode is accepted")
check(M.Get(attacker).encounters==1 and M.Get(attacker).lastSeen==observationAt,"another attack does not advance observation counters or dates")
local allEvents=#M.Timeline();local oldAttackSerial=M.db.serial
check(not M.Attack("[target]",evidence) and not M.Attack(secret,evidence) and not M.Attack(attacker,secret),"invalid identities and secret evidence are rejected")
check(not M.Attack(attacker,{event="SPELL_HEAL"}) and not M.Attack(attacker,{event=secret}) and M.db.serial==oldAttackSerial and #M.Timeline()==allEvents,"non-offensive or secret event kinds cannot manufacture attack history")
local hiddenEvidence={at=secret,zone=secret,event="SWING_MISSED",spell=secret,amount=secret}
check(M.Attack(attacker,hiddenEvidence),"known offensive action remains recordable when optional metadata is unavailable")
attack=M.Timeline()[1]
check(attack.at==nil and attack.zone==nil and attack.spell==nil and attack.stamp=="Время не записано","missing evidence dates and places are not replaced with fabricated current values")
local imported={people={[attacker]={encounters=0}},events={
    {name=attacker,kind="attack",seq=3,at=clock,event="SPELL_AURA_APPLIED",spell=string.rep("я",80),amount=secret,guid="LEAK"},
    {name=attacker,kind="attack",seq=2,at=clock,event="UNIT_DIED"},
    {name=attacker,kind="attack",seq=1,event=secret}}}
local importedSafe=M.Sanitize(imported)
check(#importedSafe.events==1 and importedSafe.events[1].event=="SPELL_AURA_APPLIED" and #importedSafe.events[1].spell==100,"attack import enforces offensive event allowlist and UTF-8-safe spell bounds")
check(importedSafe.events[1].amount==nil and importedSafe.events[1].guid==nil and importedSafe.people[attacker].encounters==0,"attack sanitation cannot restore sensitive metadata or create encounters")
local oldBlacklist=S.Blacklist;S.Blacklist={Summary=function(name) return name==attacker and "Автоматически: атака в Предгорьях Хилсбрада; эпизодов 1" or nil end}
copy=M.Export(attacker)
check(copy:find("Чёрный список: да",1,true) and copy:find("Автоматически: атака",1,true) and copy:find("Атака по тебе в открытом мире",1,true),"dossier export visibly includes the automatic blacklist reason and attack history")
S.Blacklist=oldBlacklist
local blacklistRef=S.db.blacklist[attacker]
M.SetPersistence(false);check(M.Attack(attacker,evidence),"disabled archive persistence still permits session attack history")
check(next(S.db.memory)==nil and S.db.blacklist[attacker]==blacklistRef and S.db.watchlist[attacker],"archive persistence preference does not erase independently retained blacklist metadata")
M.Clear()
check(#M.Timeline()==0 and S.db.blacklist[attacker]==blacklistRef and S.db.watchlist[attacker],"clearing observations does not erase the blacklist")

-- An attack cannot displace important or currently observed dossiers at capacity.
reset();local protectedAttacks={}
for i=1,300 do local name="Keep Attack "..i;S.db.watchlist[name]=true;protectedAttacks[i]=player(name) end
M.Update(protectedAttacks);local beforeAttackSerial=M.db.serial
S.db.watchlist["Overflow Attacker"]=true;S.db.blacklist={["Overflow Attacker"]={firstAt=clock,lastAt=clock,count=1}}
check(not M.Attack("Overflow Attacker",{at=clock,zone=zone,event="SWING_DAMAGE"}),"full protected archive can decline history while blacklist survives independently")
check(M.StorageStats().people==300 and M.db.serial==beforeAttackSerial and M.db.people["Keep Attack 1"].encounters==1 and M.db.people["Overflow Attacker"]==nil,"capacity decline preserves all protected histories without false encounters")
advance(1);M.Update(protectedAttacks)
check(M.db.serial==beforeAttackSerial,"declined attack does not cause encounter churn on subsequent refresh")
reset();local activeAttacks={}
for i=1,300 do activeAttacks[i]=player("Active Attack "..i) end
M.Update(activeAttacks);S.db.watchlist["Waiting Attacker"]=true
check(not M.Attack("Waiting Attacker",{event="SPELL_INTERRUPT"}),"attack history does not evict an unmarked but currently observed dossier")
table.remove(activeAttacks,1);M.Update(activeAttacks)
check(M.Attack("Waiting Attacker",{event="SPELL_INTERRUPT"}) and M.StorageStats().people==300 and M.db.people["Active Attack 1"]==nil,"inactive unprotected history may yield capacity without touching active dossiers")
check(M.Get("Waiting Attacker").encounters==0 and M.db.people["Active Attack 2"].encounters==1,"capacity admission records attack only and leaves surviving observation counts intact")
-- Configurable storage: migrations, unlimited modes and explicit destructive apply.
reset()
local defaults=S.Settings({})
check(defaults.archivePeople==3000 and defaults.archiveEvents==12000 and defaults.archiveDays==0
    and defaults.archiveZones==0 and defaults.archiveRecollections==0 and defaults.archiveContacts==0 and defaults.archiveDeaths==0,
    "fresh and legacy preferences receive generous storage with no age or personal caps")
for short,key in pairs(S.STORAGE_KEYS) do
    for _,bad in ipairs({-1,1.5,1000001,math.huge,0/0,"5",false,secret}) do
        local input={[key]=bad};check(S.Settings(input)[key]==S.defaults[key],"malformed storage limit falls back before archive sanitation: "..key)
    end
    check(S.Settings({[key]=0})[key]==0 and S.Settings({[key]=1000000})[key]==1000000,"storage endpoints round-trip: "..short)
end
local legacy={people={},events={}}
for i=1,350 do
    local name="Legacy Storage "..i
    legacy.people[name]={name=name,lastSeen=clock-90*86400,encounters=1,zones={}}
    for j=1,20 do legacy.people[name].zones[j]="Legacy Zone "..j end
    legacy.events[#legacy.events+1]={name=name,kind="encounter",seq=i,at=clock-90*86400}
    legacy.events[#legacy.events+1]={name=name,kind="target",seq=i+350,at=clock-90*86400}
end
local migratedStorage=S.Settings({memory=legacy})
check(size(migratedStorage.memory.people)==350 and #migratedStorage.memory.events==700
    and #migratedStorage.memory.people["Legacy Storage 1"].zones==20,
    "new incoming defaults retain archive beyond former 300/600/30-day/12-zone caps before S.db assignment")
local incomingStorage=S.Settings({archivePeople=0,archiveEvents=0,archiveDays=0,archiveZones=0,memory=legacy})
check(size(incomingStorage.memory.people)==350 and #incomingStorage.memory.events==700,"explicit incoming unlimited ignores old current S.db policy")
S.db=incomingStorage;M.Initialize()
local unlimitedStats=M.StorageStats()
check(not unlimitedStats.full and unlimitedStats.peopleOverflow==0 and unlimitedStats.maxPeople==0 and unlimitedStats.maxEvents==0,"zero means unlimited, never at-capacity")
advance(400*86400);M.Update({})
check(size(M.db.people)==350 and #M.db.events==700,"unlimited age retains observations across long absences")

reset();M.ApplyStorageLimits({people=0,events=0,days=0,zones=0})
for i=1,5 do
    local name="Storage Person "..i
    if i<=3 then S.db.notes[name]="Personal note "..i end
    M.Update({player(name)})
    local observed=M.db.people[name];observed.zones={"A","B","C"}
    advance(1)
end
local beforePeople,beforeEvents,beforeZones=M.StorageStats().people,M.StorageStats().events,M.StorageStats().zones
local preview=M.PreviewStorageLimits({archivePeople=1,archiveEvents=2,archiveZones=1})
check(preview.peopleRemoved==2 and preview.eventsRemoved==3 and preview.zonesRemoved>0 and preview.requiresConfirmation,
    "preview reports profile, event and zone deletion while retaining protected profile overflow")
check(M.StorageStats().people==beforePeople and M.StorageStats().events==beforeEvents and M.StorageStats().zones==beforeZones
    and S.db.archivePeople==0,"preview is read-only for both settings and nested archive tables")
local ok,reason=M.ApplyStorageLimits({archivePeople=1,archiveEvents=2,archiveZones=1})
check(not ok and reason and S.db.archivePeople==0 and M.StorageStats().events==beforeEvents,"unconfirmed destructive lowering makes no mutation")
local unchangedRevision=M.revision
check(not M.ApplyStorageLimits({archivePeople=-1},true) and not M.ApplyStorageLimits({archiveEvents=1.1},true)
    and M.revision==unchangedRevision and S.db.archivePeople==0,"explicit apply rejects invalid input without silent replacement")
check(M.PreviewStorageLimits({archivePeople="0"}).invalid,"UI must supply validated integers, not silently coerced strings")
check(M.ApplyStorageLimits({archivePeople=1,archiveEvents=2,archiveZones=1},true),"confirmed lowering applies")
local lowered=M.StorageStats()
check(lowered.people==3 and lowered.peopleOverflow==2 and lowered.events==2 and lowered.zones==3,"protected profile overflow survives finite cap and is exposed")
for i=1,3 do check(M.db.people["Storage Person "..i] and S.db.notes["Storage Person "..i],"lowering keeps authored notes and associated profiles") end
local blocked=player("Storage Newcomer");M.Update({blocked})
check(blocked.memoryFull and not M.db.people[blocked.name],"ordinary observation cannot displace protected overflow")
check(M.ApplyStorageLimits({people=0,events=0,zones=0}),"raising to unlimited requires no confirmation")
M.Update({blocked})
check(not blocked.memoryFull and M.db.people[blocked.name] and not M.StorageStats().full,"raised limit admits previously uncached player immediately")
check(S.Settings(S.db).archivePeople==0 and #S.Settings(S.db).memory.events==3,"applied limits and retained data survive reload sanitation")

reset();M.ApplyStorageLimits({people=0,events=0,days=0,zones=0,recollections=0})
local first=M.SaveRecollection("Authored Storage","First saved text")
local second=M.SaveRecollection("Authored Storage","Second saved text")
check(first and second and M.ApplyStorageLimits({archiveRecollections=1}),"personal lowering is admission-only and needs no deletion confirmation")
check(M.RecollectionStats().count==2 and M.RecollectionStats().overLimit==1 and M.RecollectionStats().full,"personal overflow is retained and reported")
check(M.SaveRecollection("Authored Storage","Edited text",first.id) and not M.SaveRecollection("Authored Storage","New blocked text"),"over-cap personal entries remain editable while new entries wait")
check(M.ApplyStorageLimits({recollections=0}) and M.SaveRecollection("Authored Storage","New unlimited text"),"unlimited personal cap immediately permits new writing")
check(M.RecollectionStats().count==3 and not M.RecollectionStats().full and M.RecollectionStats().overLimit==0,"unlimited personal status does not show false overflow")

reset();M.ApplyStorageLimits({people=0,events=0,days=0,zones=0})
S.db.notes["Age Protected"]="Keep this person"
M.Update({player("Age Protected"),player("Age Ordinary")});advance(40*86400)
local agePreview=M.PreviewStorageLimits({days=30})
check(agePreview.peopleRemoved==1 and agePreview.eventsRemoved==1,"new age limit previews ordinary observations only")
check(M.ApplyStorageLimits({days=30},true) and M.db.people["Age Protected"] and not M.db.people["Age Ordinary"],"age cleanup respects personal-associated history")
check(#M.Timeline("Age Protected")==1,"protected events retain age exemption when global event count is unlimited")

-- Per-name chronology lookup must stay fresh as events append or are pruned.
reset();M.Update({player("Indexed Alpha"),player("Indexed Beta")})
local indexed=M.Timeline("Indexed Alpha")
check(#indexed==1 and indexed[1].name=="Indexed Alpha","timeline lookup selects exactly one identity")
indexed[1].kind="attack";indexed[1].name="Changed Copy";indexed[2]={kind="fake"}
check(#M.Timeline("Indexed Alpha")==1 and M.Timeline("Indexed Alpha")[1].kind=="encounter"
    and M.db.events[1].name~="Changed Copy","timeline returns independent event and array copies")
M.Mark("watch","Indexed Alpha")
check(#M.Timeline("Indexed Alpha")==2 and M.Timeline("Indexed Alpha")[1].kind=="watch","timeline index refreshes after event insertion")
M.ApplyStorageLimits({events=1},true)
check(#M.Timeline("Indexed Alpha")==1 and #M.Timeline("Indexed Beta")==0,"timeline index discards pruned history")
M.Clear();check(#M.Timeline()==0 and #M.Timeline("Indexed Alpha")==0,"clearing archive invalidates per-name history")

-- Location snapshots preserve the observer's zone/subzone as a pair.
reset();zone="Азшара";sub="Храбростан"
local located=player("Местный Игрок");M.Update({located})
local locatedProfile=M.Get(located.name)
local originalEvent=M.Timeline(located.name)[1]
check(originalEvent.zone==zone and originalEvent.subZone==sub and originalEvent.at==clock,
    "new encounter stores zone and subzone in its dated snapshot")
check(locatedProfile.firstSubZone==sub and locatedProfile.lastSubZone==sub and #locatedProfile.zones==1,
    "profile retains first and last subzones without inflating zone history")
local locationRevision=M.revision
sub="Медвежий угол";advance(1);M.Update({player(located.name)})
check(locatedProfile.lastSubZone==sub and locatedProfile.firstSubZone=="Храбростан" and M.revision>locationRevision,
    "continuous observation updates last subzone and invalidates dossier summary")
check(locatedProfile.encounters==1 and #M.Timeline()==1 and M.Timeline()[1].subZone=="Храбростан",
    "moving inside zone neither adds encounters nor rewrites original event location")
local targeted=player(located.name);targeted.targetsMe=true;M.Update({targeted})
check(M.Timeline()[1].kind=="target" and M.Timeline()[1].subZone=="Медвежий угол",
    "target evidence stores its own current subzone")
M.Update({});advance(120);zone="Красногорье";sub="Приозерье"
local returnedLocated=player(located.name);M.Update({returnedLocated})
check(returnedLocated.previousEncounterZone=="Азшара" and returnedLocated.previousEncounterSubZone=="Медвежий угол",
    "reunion context retains the previous paired location")
check(locatedProfile.lastZone==zone and locatedProfile.lastSubZone==sub and locatedProfile.encounters==2,
    "new encounter records its actual location without replacing first encounter")
check(#M.People("Медвежий угол")==1 and #M.People("Храбростан")==1 and #M.People("Приозерье")==1,
    "search finds earlier retained event and first/last subzones")
M.Mark("watch",located.name)
check(M.Timeline()[1].subZone==sub,"manual actions capture the current subzone")
local pairSummary=M.SummaryText(located.name)
check(pairSummary:find("Азшара / Храбростан",1,true) and pairSummary:find("Красногорье / Приозерье",1,true),
    "dossier summary displays first and last paired locations")
check(M.Export(located.name):find("Азшара / Медвежий угол",1,true),"export retains historical event subzones")
sub="";advance(1);M.Update({player(located.name)})
check(locatedProfile.lastSubZone==nil and locatedProfile.lastZone=="Красногорье",
    "valid zone with no named subzone clears last subzone instead of keeping stale text")
zone="Степи";sub="Степи";advance(1);M.Update({player(located.name)})
check(locatedProfile.lastSubZone==nil and locatedProfile.lastZone==zone,
    "subzone duplicate of zone is not stored twice or carried from another zone")
zone=secret;sub="Ложная подзона";advance(1);M.Update({player(located.name)})
check(locatedProfile.lastZone=="Степи" and locatedProfile.lastSubZone==nil,
    "unavailable current zone cannot attach an unpaired subzone to previous zone")
S.db.memory=M.Sanitize(M.db);M.Initialize();locatedProfile=M.Get(located.name)
check(locatedProfile.firstSubZone=="Храбростан" and M.Timeline(located.name)[3].subZone=="Медвежий угол",
    "zone/subzone pairs survive SavedVariables sanitation and initialization")
local legacyLocation={people={["Old Location"]={encounters=1,firstZone="Азшара",lastZone="Азшара",lastSeen=clock}},
    events={{seq=1,name="Old Location",kind="encounter",at=clock,zone="Азшара"}}}
zone="Азшара";sub="Сегодняшняя подзона"
local sanitizedLocation=M.Sanitize(legacyLocation)
check(sanitizedLocation.people["Old Location"].firstSubZone==nil and sanitizedLocation.people["Old Location"].lastSubZone==nil
    and sanitizedLocation.events[1].subZone==nil,"legacy unknown subzones are never backfilled from the current client")
legacyLocation.people["Old Location"].firstSubZone=secret;legacyLocation.people["Old Location"].lastSubZone="Азшара"
legacyLocation.events[1].subZone=secret
sanitizedLocation=M.Sanitize(legacyLocation)
check(sanitizedLocation.people["Old Location"].firstSubZone==nil and sanitizedLocation.people["Old Location"].lastSubZone==nil
    and sanitizedLocation.events[1].subZone==nil,"secret and duplicate saved subzones are discarded safely")
M.Attack(located.name,{event="SPELL_DAMAGE",at=clock-20,zone="Дуротар",subZone="Колючий Холм"})
check(M.Timeline(located.name)[1].subZone=="Колючий Холм" and M.Timeline(located.name)[1].zone=="Дуротар",
    "attack history uses evidence context instead of borrowing the current zone")

-- Location search reuses retained evidence across keystrokes and invalidates
-- for real data changes. Count source reads instead of timing flaky deadlines.
reset();zone="Cache Zone";sub="First Place"
local relationReads=0
local relationPlace="Old Death Place"
S.Relations={revision=0,Profile=function() return nil end,Names=function() return {} end,
    HasAny=function() return false end,Text=function() return "" end,
    LocationSearch=function() relationReads=relationReads+1;return relationPlace end}
M.Update({player("Cache Person")})
check(#M.People("First Place")==1 and relationReads==1,"first nonempty search builds location index including retained death context")
check(#M.People("Place")==1 and #M.People("Old Death Place")==1 and relationReads==1,
    "successive keystrokes reuse location evidence rather than rereading all death rows")
check(#M.People("")==1 and relationReads==1,"empty query skips search haystack and location-index work")
sub="Second Place";advance(1);M.Update({player("Cache Person")})
check(#M.People("Second Place")==1 and relationReads==2,"new last-observed subzone invalidates cached location text")
check(#M.People("First Place")==1,"moving leaves earlier first-event location searchable")
zone="Manual Zone";sub="Discarded Place";M.Mark("watch","Cache Person")
check(#M.People("Discarded Place")==1,"manual event insertion invalidates retained location search")
zone="New Manual Zone";sub="Retained Place";M.Mark("unwatch","Cache Person")
check(M.ApplyStorageLimits({events=1},true) and #M.People("Discarded Place")==0 and #M.People("Retained Place")==1,
    "pruning history removes obsolete event-only location results without losing retained records")
local beforeSerialRevision=M.revision
M.db.serial=M.db.serial+1
table.insert(M.db.events,1,{seq=M.db.serial,name="Cache Person",kind="target",at=clock,zone="Serial Zone",subZone="Serial Place"})
check(M.revision==beforeSerialRevision and #M.People("Serial Place")==1,
    "serial change refreshes search even before a capture batch publishes its revision")
M.db.events={M.db.events[2]}
check(#M.People("Serial Place")==0,"replacement event array invalidates search before revision changes")
relationPlace="New Death Place";S.Relations.revision=S.Relations.revision+1
check(#M.People("New Death Place")==1 and #M.People("Old Death Place")==0,
    "death evidence revision replaces cached death-location text")
S.db.relations={}
relationPlace="Replaced Death Place"
check(#M.People("Replaced Death Place")==1 and #M.People("New Death Place")==0,
    "replacement relation store cannot reuse the previous death-location index")
local readsBeforeReload=relationReads
S.db.memory=M.Sanitize(M.db);M.Initialize()
check(#M.People("Retained Place")==1 and relationReads>readsBeforeReload,
    "reload uses newly sanitized archive and rebuilds location search")
S.Locale={active="enUS"};relationPlace="English Evidence Place"
check(#M.People("English Evidence Place")==1,"locale participates in location-search cache identity")
S.Locale.active="ruRU";relationPlace="Russian Evidence Place"
check(#M.People("Russian Evidence Place")==1 and #M.People("English Evidence Place")==0,
    "changing locale cannot reuse translated relation search text")
local readsBeforeFold=relationReads
S.Features={Fold=function(value) return string.upper(value) end}
check(#M.People("first place")==1 and relationReads>readsBeforeFold,
    "changed folding function rebuilds index using the same normalization as queries")
S.db.notes["Cache Person"]="Live Note Text"
check(#M.People("Live Note Text")==1,"non-location search still reads current note content")
S.db.notes["Cache Person"]="Replacement Note Text"
check(#M.People("Live Note Text")==0 and #M.People("Replacement Note Text")==1,
    "location caching does not freeze separately authored current notes")
S.db.notes["Cache Person"]=nil;M.Clear()
check(#M.People("Retained Place")==0 and #M.People("First Place")==0,"clearing observation history clears associated cached location matches")
S.Relations=nil;S.Features=nil;S.Locale=nil

print("PASS memory: "..checks.." assertions; ".._VERSION..".")
