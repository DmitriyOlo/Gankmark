-- Real alert policy plus deterministic motion samples. No unit targeting.
local base=arg[1] or "Gankmark"
local S,checks,now,wall,secret={},0,100,1800000000,{}
local function check(value,label) assert(value,label);checks=checks+1 end
GetTime=function() return now end
GetServerTime=function() return wall end
UnitGUID=function(unit) if unit=="player" then return "Player-1-ME" end end
IsInInstance=function() return false,"none" end
issecretvalue=function(v) return v==secret end
date=os.date
for _,file in ipairs({"Compat","Locale","LocaleCore","LocaleAlerts","LocaleRoster","Range","Features","Perimeter","Context","Alerts","Relations","People","AlertHistory"}) do
    assert(loadfile(base.."/"..file..".lua"))("Gankmark",S)
end
local A,H,F,P=S.Alerts,S.AlertHistory,S.Features,S.Perimeter
local name="Mr Child"
local notices,plays
PlaySound=function() plays=plays+1;return true end
S.Alert=function(force,title,display,priority,detail,context)
    local ok,reason=A:Deliver(force,title,display,priority,detail,context)
    if ok then notices[#notices+1]={title=title,priority=priority,data=context} end
    return ok,reason
end
local function reset(input)
    now=100;notices={};plays=0;S.lastSound=nil
    S.db=S.Settings(input or {});S.db.banners=false
    S.Locale:Initialize({language="enUS"})
    S.Context.quiet=false;S.Context.snoozeUntil=nil
    S.Relations.Initialize();F.Initialize();P:Reset()
    H.entries={};H.serial=0
    A.recent={};A.recentCount=0;A.lastSoundPriority=0
    S.db.watchlist[name]=true
end
local function row(lo,hi,n)
    n=n or name
    return {name=n,id="name:"..n,guid="Player-1-ONE",active=true,class="ROGUE",level=57,
        rangeLo=lo,rangeHi=hi or lo,rangeExact=hi==nil}
end
local function scan(list,events,alerts)
    now=now+0.2
    local candidates=P:Scan(list)
    F.Consume(events or {},alerts or {},true,candidates)
end
local function cross()
    scan({row(30,40)});scan({row(10,20)});scan({row(10,20)})
end

reset()
check(S.db.liveWatch=="smart" and S.db.watchRadius==20,"meaningful legacy defaults")
for _,rad in ipairs({0,10,20,30,40}) do
    local db=S.Settings({watchRadius=rad,liveWatch="risks"})
    check(S.Settings(db).watchRadius==rad and db.liveWatch=="risks","allowed range survives a settings round trip")
end
for _,value in ipairs({-1,12,100,math.huge,0/0,"bad"}) do
    local db=S.Settings({watchRadius=value,liveWatch="invalid"})
    check(db.watchRadius==20 and db.liveWatch=="smart","invalid preferences normalized")
end
scan({row(12)});scan({row(12)})
check(#notices==0,"first sighting already close cannot prove a crossing")
scan({row(21)});scan({row(10,30)});scan({row(20)})
check(#notices==0,"one bound inside is insufficient")
scan({row(19)})
check(#notices==1 and notices[1].title=="WITHIN 20 YARDS" and plays==1,"two inside confirmations warn once")
check(#F.journal==0 and H.serial==1 and H.entries[1].important and H.entries[1].reason=="Сократилась дистанция","new sound does not fabricate an encounter")
cross();check(#notices==1,"flapping contacts respect per-name gap")
now=now+31;scan({row(10)});check(#notices==1,"no replay at timeout")
cross();check(#notices==2,"fresh crossing after gap")
for _,reason in ipairs({"conflict","stale","aged","future","missing","demo","removed","changed","unknown","lag","dead","settings","overlap","disabled","secret","muted","silent","instance","failed","same scan"}) do
    reset();scan({row(20,math.huge)})
    local r=row(10)
    if reason=="conflict" then r.rangeConflict=true
    elseif reason=="aged" then r.lastSeen=now-3
    elseif reason=="future" then r.lastSeen=now+3
    elseif reason=="stale" then r.active=false
    elseif reason=="demo" then r.demo=true
    elseif reason=="removed" then r.removed=true
    elseif reason=="changed" then r.guid="Player-1-TWO"
    elseif reason=="missing" then r=nil
    elseif reason=="secret" then r.rangeLo=secret
    elseif reason=="unknown" then r.rangeLo=nil
    elseif reason=="lag" then now=now+2
    elseif reason=="dead" then UnitIsDeadOrGhost=function() return true end
    elseif reason=="settings" then S.db.watchRadius=30
    elseif reason=="overlap" then r=row(10,30)
    elseif reason=="disabled" then S.db.watchRadius=0
    elseif reason=="muted" then S.Context.snoozeUntil=now+20
    elseif reason=="instance" then S.Context.quiet=true
    elseif reason=="silent" then S.db.profile="silent"
    elseif reason=="failed" then P:Scan(nil)
    end
    scan({r})
    UnitIsDeadOrGhost=nil;S.db.profile="all";S.db.watchRadius=20;S.Context.quiet=false;S.Context.snoozeUntil=nil
    if reason=="same scan" then now=now-0.2 end
    scan({row(10)})
    if reason~="overlap" and reason~="same scan" then scan({row(10)}) end
    check(#notices==0 and H.serial==0 and not F.cooldown["near:"..name],"never infer from "..reason)
end
reset({background=true,profile="danger",liveWatch="off",soundWatch="off"})
cross()
check(#notices==1 and plays==0,"watch sound preference, strip setting and distance alert are independent")
reset()
S.db.watchlist[name]=nil;cross()
check(#notices==0,"ordinary passers-by stay quiet")
local function death(victim)
    assert(S.Relations.RecordDeath({id="death-"..victim,name=name,sourceGUID="Player-1-ONE",victimGUID=victim,
        victimName="Hero",at=wall-86400,source="death_recap",zone="Vale",subZone="Crossing"}))
end
death("Player-1-ALT");cross()
check(#notices==0,"other characters do not qualify")
death(UnitGUID("player"));S.db.warnKnownKillers=false;cross()
check(#notices==0,"disabled killer history ignored")
S.db.warnKnownKillers=true
local far=row(40);scan({far},{},{far})
cross()
check(#notices==2 and notices[2].data.knownKiller.count==1 and notices[2].data.kind=="near","distance escalation is a separate fact after recognition")
check(not S.db.watchlist[name] and plays==1,"no auto watch and no double sound during global gap")
reset()
scan({row(25)});scan({row(12)})
local rival=row(10);rival.targetsMe=true
scan({rival},{{kind="target",record=rival}})
check(#notices==1 and notices[1].priority==5 and notices[1].data.cohortCount==1,"current targeting outranks proximity")
now=now+4
scan({rival},{{kind="return",record=rival,absent=4},{kind="target",record=rival}},{rival})
check(#notices==2 and notices[2].title==S.L("ЦЕЛЯТСЯ В ТЕБЯ"),"target fact stays visible when return wins the cooldown")
reset()
scan({row(50)});scan({row(15)})
local second=row(31,nil,"Another");second.targetsMe=true
scan({row(14),second},{{kind="target",record=second}})
check(#notices==1 and notices[1].data.name=="Another" and notices[1].data.others[1].kind=="near","grouped in the same ranked alert")
check(not F.cooldown["near:"..name],"secondary names don't consume a warning gap")
reset()
S.Locale:Initialize({language="ruRU"})
cross()
check(notices[1].title=="В РАДИУСЕ 20 ЯРДОВ" and H.entries[1].name==name,"Russian notice preserves exact name")
print("Range warning: "..checks.." checks passed")
