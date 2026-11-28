-- Actual Features + Relations integration: remembered risk is not an attack.
local base=arg and arg[1] or "."
local checks,now,wall=0,100,1800000000
local me,inside,instance="Player-1-SELF",false,"none"
local function check(condition,label) assert(condition,label);checks=checks+1 end
GetTime=function() return now end
GetServerTime=function() return wall end
UnitGUID=function(unit) if unit=="player" then return me end end
IsInInstance=function() return inside,instance end
GetRealZoneText=function() return "Текущая дорога" end
date=os.date
local S={}
for _,file in ipairs({"Compat","Relations","Features"}) do assert(loadfile(base.."/"..file..".lua"))("Gankmark",S) end
local F,R=S.Features,S.Relations
local output={}
S.Alert=function(force,heading,name,priority,detail,context)
    output[#output+1]={force=force,heading=heading,name=name,priority=priority,detail=detail,context=context}
end
local function reset(profile)
    now=100;wall=1800000000;me="Player-1-SELF";inside=false;instance="none"
    output={};S.Memory=nil;S.Context=nil;S.Blacklist=nil
    S.db=S.Settings({profile=profile or "danger",background=true,warnKnownKillers=true})
    -- Also let this suite be runnable during parallel editing of the default.
    S.db.warnKnownKillers=true;R.Initialize();F.Initialize()
end
local function player(name,id)
    name=name or "Прежний Убийца"
    return {name=name,id=id or "name:"..name,active=true,className="Маг"}
end
local serial=0
local function death(name,victim,options)
    options=options or {};serial=serial+1
    local ok=R.RecordDeath({id="death-"..serial,name=name or "Прежний Убийца",sourceGUID="Player-2-KILLER",
        victimGUID=victim or me,victimName="Мой Персонаж",at=options.at or wall-86400,source=options.source or "death_recap",
        zone=options.zone or "Старая переправа",subZone=options.subZone})
    assert(ok,"test death must pass actual Relations validation")
end
local function consume(events,alerts)
    output={};F.Consume(events or {},alerts or {});return output[1]
end
local function returned(r,absent) return {kind="return",record=r,absent=absent} end

reset()
local a=player()
check(not F.IsKnownKiller(a),"fresh enemy without confirmed death is not a remembered killer")
R.Set(a.name,"rival",true);R.Set(a.name,"favorite",true)
S.db.notes[a.name]="Он меня убивал. Это только мои слова."
check(not F.IsKnownKiller(a) and not F.IsDanger(a),"manual tags and note wording never create death proof")
death(a.name,"Player-1-OTHER")
check(not F.IsKnownKiller(a) and not consume({}, {a}),"death of another own character does not warn as killed-you")
death(a.name)
check(F.IsKnownKiller(a) and F.IsDanger(a) and F.Allows(a),"current character death makes a fresh record eligible in background danger profile")
local one=consume({}, {a})
check(one and one.heading=="СНОВА ЗАМЕЧЕН" and one.priority==4,"prior killer arrival produces distinct historical warning")
check(one.context.kind=="new" and not one.context.targetsMe and not one.context.watched,
    "remembered-risk warning does not invent a current attack, target or manual watch")
check(one.detail:find("Раньше убивал тебя",1,true) and one.detail:find("Он меня убивал",1,true),
    "brief warning foregrounds verified history while retaining personal note excerpt")
check(one.context.note==S.db.notes[a.name],"full note survives historical priority")
check(one.context.knownKiller.victimGUID==me and one.context.knownKiller.count==1,
    "proof is bound to exact current victim rather than account-wide totals")
check(one.context.knownKillerText:find("Старая переправа",1,true)
    and one.context.knownKillerText:find("Новая атака не подтверждена",1,true),"full warning retains place and historical uncertainty")
check(one.context.relationText and one.context.relationText:find("Сохранённые подтверждения",1,true),
    "full relation evidence remains alongside specialized warning")
check(next(S.db.watchlist)==nil and one.force==false,"warning neither auto-blacklists nor forces sound through mute policy")
local snapshot=one.context.knownKiller
death(a.name,nil,{zone="Другая зона"})
check(snapshot.count==1 and snapshot.zone=="Старая переправа","queued proof is immutable after another death record")

-- Repeat scans and replacement tokens share a name-keyed minimum gap.
check(not consume({}, {a}),"duplicate new stream does not repeat prior-killer banner immediately")
now=159
check(not consume({}, {player(a.name,"replacement-guid")}),"new unit identity cannot evade sixty-second per-name gap")
now=160
check(consume({}, {player(a.name,"another-guid")})~=nil,"name-keyed warning resumes at sixty seconds")
now=161
check(not consume({returned(a,0.5)},{a}),"brief disappearance cannot bypass policy via duplicate new stream")
now=220
check(not consume({returned(a,1.99)},{a}),"remembered killer nameplate flicker below two seconds is quiet")
check(consume({returned(a,2)},{a})~=nil,"eligible return warns after minimum absence and warning gap")
now=221
check(not consume({},{}),"continuous presence has no synthetic warning events")
check(F.cooldown["known:"..a.name]==220,"warning gap is keyed by exact name")

-- The fresh eligibility boundary fails closed for missing or stale identity.
a.active=false
check(not F.IsKnownKiller(a) and not F.IsDanger(a) and not consume({}, {a}),"stale snapshots never become historical dangers")
a.active=true;a.demo=true
check(not F.IsKnownKiller(a) and not F.IsDanger(a),"demo samples cannot borrow real death evidence")
a.demo=nil;a.id=nil
check(not F.IsKnownKiller(a),"missing public record identity does not trigger warning")
a.id="name:Другой Игрок"
check(not F.IsKnownKiller(a),"mismatched name identity is rejected")
a.id="name:"..a.name;a.name=nil
check(not F.IsKnownKiller(a),"unknown player name cannot query another person's evidence")
a=player();me=nil
check(not F.IsKnownKiller(a),"missing current character GUID cannot infer victim from display name")
me="Creature-1-SELF"
check(not F.IsKnownKiller(a),"non-player current GUID is rejected")
me="Player-1-OTHER"
check(F.IsKnownKiller(a),"switching to another character uses its own saved proof only")
me="Player-1-UNSEEN"
check(not F.IsKnownKiller(a),"character with no proof receives no killed-you warning")
me="Player-1-SELF"
for _,kind in ipairs({"pvp","arena","party","raid","scenario"}) do
    inside=true;instance=kind
    check(not F.IsKnownKiller(a),"remembered-risk warnings are open-world only: "..kind)
end
inside=nil;instance=nil
check(not F.IsKnownKiller(a),"unknown instance context fails closed")
inside=false;instance="none"

S.db.warnKnownKillers=false
check(not F.IsKnownKiller(a) and not F.IsDanger(a) and not consume({}, {a}),"disabling preference suppresses independent historical warnings")
check(R.Has(a.name,"killed"),"disabling warning does not erase death record or tag")
S.db.warnKnownKillers=true;S.db.enabled=false
check(not F.IsKnownKiller(a) and not F.Allows(a) and not consume({}, {a}),"disabled observation requests no alert")
S.db.enabled=true;S.db.profile="silent"
check(not consume({}, {a}),"silent profile suppresses remembered risk")
S.db.profile="danger";S.Context={Muted=function() return true end}
now=400
check(not consume({}, {a}),"context pause suppresses prior-killer requests")
check(F.cooldown["known:"..a.name]~=400,"muted request does not consume historical warning gap")
S.Context=nil
check(consume({}, {a})~=nil,"first eligible alert is available after context mute ends")

-- Fresh targeting outranks old history and keeps the original target cooldown.
reset();death();a=player()
one=consume({}, {a});now=101;a.targetsMe=true
one=consume({{kind="target",record=a}},{a})
check(one and one.priority==5 and one.heading=="ЦЕЛЯТСЯ В ТЕБЯ","real targeting is not suppressed by old-history cooldown")
check(one.context.targetsMe and one.context.knownKiller~=nil,"current targeting and separate old evidence both survive")
now=102
check(not consume({{kind="target",record=a}},{}),"repeated targeting preserves original eight-second throttle")
now=109
check(consume({{kind="target",record=a}},{})~=nil,"target warning resumes on original eight-second boundary")
reset();death();a=player();local current=player("Текущий Противник");current.targetsMe=true
one=consume({{kind="target",record=current}},{a,current})
check(one.priority==5 and one.context.name==current.name,"another player's current targeting outranks previous killer")
check(one.context.cohortCount==2,"aggregated warning counts both visible eligible identities")
reset();death();a=player();S.db.watchlist[a.name]=true
one=consume({}, {a})
check(one.heading=="ОПАСНЫЙ ИГРОК РЯДОМ" and one.context.watched,"manual watch retains its existing arrival header")
now=108
check(consume({returned(a,2)},{a})~=nil,"manual watch retains eight-second return behavior despite death proof")

-- A configured detail-admission cap cannot suppress exact victim evidence.
reset();S.db.archiveDeaths=12;a=player()
for i=1,15 do death(a.name,"Player-1-OTHER",{at=wall-80000+i}) end
death(a.name)
check(#R.Deaths(a.name)==12,"actual relations provider respects the configured detail-admission cap")
for _,d in ipairs(R.Deaths(a.name)) do check(d.victimGUID~=me,"a full detail cap leaves existing other-character evidence intact") end
R.Initialize()
check(F.IsKnownKiller(a),"verified victim aggregate still recognizes current-character death without a detail row after reload")
one=consume({}, {a})
check(one.context.knownKiller.count==1,"summary-only warning uses exact current-character total")

reset();a=player();death(a.name,nil,{at=wall+3600})
check(not F.IsKnownKiller(a),"future-dated evidence does not create a prior-death warning")
reset();a=player();R.Remember(a.name)
S.db.relations.people[a.name].tags.killed=true
S.db.blacklist[a.name]={event="SPELL_DAMAGE",count=3,lastAt=wall-1000}
check(not F.IsKnownKiller(a),"forged manual killed label and legacy attack history are not death evidence")
S.db.relations.people[a.name].victims[me]={count=1,lastAt=wall-1000,source="manual"}
check(not F.IsKnownKiller(a),"unrecognized proof source is rejected")
S.db.relations.people[a.name].victims[me]={count=0,lastAt=wall-1000,source="death_recap"}
check(not F.IsKnownKiller(a),"zero confirmed deaths cannot qualify")
S.db.relations.people[a.name].victims[me]={count=1.5,lastAt=wall-1000,source="death_recap"}
check(not F.IsKnownKiller(a),"invalid fractional count is rejected")
reset();a=player();death(a.name,nil,{source="party_kill"})
check(F.IsKnownKiller(a),"valid legacy exact-victim death remains eligible without reactivating capture")
check(next(S.db.watchlist)==nil,"all historical paths leave manual watch list untouched")
reset();a=player();death(a.name,nil,{zone="Азшара",subZone="Храбростан"})
local locationContext=F.KnownKillerContext(a)
check(locationContext.zone=="Азшара" and locationContext.subZone=="Храбростан" and locationContext.text:find("Азшара / Храбростан",1,true),"repeat-offender context keeps the confirmed death subzone")
-- The shared delivery policy may reject this historical warning while a
-- current-target warning owns the banner. Do not spend a 60-second gap for it.
reset();a=player();death(a.name)
local captureAlert=S.Alert;local requests=0
S.Alert=function(...) requests=requests+1;captureAlert(...);return false,"priority" end
consume({}, {a})
check(requests==1 and F.cooldown["known:"..a.name]==nil,"rejected prior-killer delivery consumes no historical cooldown")
now=109;consume({}, {})
check(requests==1,"continuous scans do not invent a delayed historical warning")
S.Alert=captureAlert
one=consume({returned(a,3)}, {})
check(one and one.context.knownKiller.victimGUID==me and F.cooldown["known:"..a.name]==109,
    "genuine later reappearance can warn with the same exact victim evidence")
now=118
check(not consume({returned(a,3)}, {}),"accepted historical warning preserves the sixty-second limit")
check(next(S.db.watchlist)==nil and R.Has(a.name,"killed"),"delivery outcome never changes manual tags or verified death history")
print("PASS knownkillers: "..checks.." assertions; Lua 5.1.")
