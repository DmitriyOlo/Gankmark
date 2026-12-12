-- Public cast attribution and alert policy; native event availability is separate.
local base=arg and arg[1] or "."
local S, checks = {}, 0
local now, units, output, history, logged = 100, {}, {}, {}, {}
local secret={}
local function check(value,label) assert(value,label);checks=checks+1 end
issecretvalue=function(value) return value==secret end
GetTime=function() return now end
GetLocale=function() return "ruRU" end
IsInInstance=function() return false,"none" end
local function unit(key) return units[key] or {} end
UnitExists=function(key) return unit(key).exists end
UnitGUID=function(key) return unit(key).guid end
UnitName=function(key) return unit(key).first,unit(key).surname end
UnitIsPlayer=function(key) return unit(key).player end
UnitIsEnemy=function(_,key) return unit(key).enemy end
UnitIsFriend=function(_,key) return unit(key).friend end
UnitCanAttack=function(_,key) return unit(key).attackable end
UnitFactionGroup=function(key) return unit(key).faction end
UnitClass=function(key) return unit(key).className,unit(key).class end
UnitLevel=function(key) return unit(key).level end
UnitIsUnit=function(left,right)
    return unit(left).guid~=nil and unit(left).guid==unit(right).guid
end
assert(loadfile(base.."/Compat.lua"))("Gankmark",S)
assert(loadfile(base.."/Locale.lua"))("Gankmark",S)
assert(loadfile(base.."/LocaleStealth.lua"))("Gankmark",S)
assert(loadfile(base.."/Context.lua"))("Gankmark",S)
assert(loadfile(base.."/Runtime.lua"))("Gankmark",S)
assert(loadfile(base.."/Stealth.lua"))("Gankmark",S)
local T=S.Stealth
local function opponent(first,surname,id)
    return {first=first or "Точный",surname=surname or "Противник",guid=id or "Player-2-0001",
        exists=true,player=true,enemy=true,attackable=true,faction="Horde",class="ROGUE",className="Разбойник",level=60}
end
local function reset()
    now=100;output={};history={};logged={}
    S.db={enabled=true,observeStealth=true,warnStealth=true,quietBG=true,profile="all",watchlist={},notes={}}
    S.Panels={}
    S.Print=function() end
    S.Runtime.failures={}
    S.Context.snoozeUntil=nil;S.Context.quiet=false
    IsInInstance=function() return false,"none" end
    units={player={first="Мой",surname="Персонаж",guid="Player-1-0001",exists=true,player=true,faction="Alliance"},nameplate1=opponent()}
    S.Locale:Initialize({language="ruRU"})
    S.Features={Log=function(kind,r) logged[#logged+1]={kind=kind,name=r.name} end}
    S.Memory={RecordStealth=function(r,kind,spellID) history[#history+1]={r=r,kind=kind,spellID=spellID} end}
    S.Alert=function(force,heading,name,priority,detail,context,category)
        output[#output+1]={force=force,heading=heading,name=name,priority=priority,detail=detail,context=context,category=category}
    end
    T.Initialize()
end
local function cast(id,castID,key) return T.OnEvent("UNIT_SPELLCAST_SUCCEEDED",key or "nameplate1",castID or "Cast-1",id or 1784) end
local function observe()
    T.Observe({{name="Точный Противник",guid="Player-2-0001",id="name:Точный Противник",active=true,
        tokens={"nameplate1"},class="ROGUE",className="Разбойник",level=60}})
end

reset()
check(cast()==true,"public exact successful cast is accepted")
check(#history==1 and history[1].r.name=="Точный Противник" and history[1].r.guid=="Player-2-0001","history preserves exact full name and GUID")
check(history[1].kind=="stealth" and history[1].spellID==1784 and logged[1].kind=="stealth","factual event is separate from attacks and encounters")
check(#output==1 and output[1].force==false and output[1].category=="stealth" and output[1].priority==4,"alert uses common automatic policy category")
check(output[1].context.name=="Точный Противник" and output[1].context.observationText:find("не подтверждает",1,true),"tooltip binds exact identity and limits the claim")
check(next(S.db.watchlist)==nil,"cast never creates manual watch-list membership")
check(output[1].detail:find("Нападение не подтверждено",1,true),"short banner does not call a cast an attack")
for id,kind in pairs({[1784]="stealth",[1785]="stealth",[1786]="stealth",[1787]="stealth",[5215]="prowl",[6783]="prowl",[9913]="prowl",[1856]="vanish",[1857]="vanish"}) do
    reset();cast(id);check(history[1] and history[1].kind==kind,"known public spell ID is classified: "..id)
end

reset()
check(not cast(999999) and #history==0,"unknown spells cannot create stealth observations")
check(not cast(secret) and #history==0,"hidden spell IDs remain unknown")
check(not cast(1784.5) and #history==0,"fractional spell IDs are rejected")
check(not cast(1784,"Cast-1","player") and #history==0,"own spells are not hostile observations")
units.nameplate1=units.player
check(not cast() and #history==0,"own GUID cannot be attributed through an enemy token")
reset();units.nameplate1.guid=secret
check(not cast() and #history==0,"hidden GUID cannot borrow a public name")
reset();units.nameplate1.first=secret
check(not cast() and #history==0,"hidden name cannot borrow a guessed identity")
reset();units.nameplate1.enemy=nil;units.nameplate1.attackable=nil;units.nameplate1.faction=nil
check(not cast() and #history==0,"unconfirmed hostility is not assumed")
reset();units.nameplate1.enemy=false;units.nameplate1.attackable=false;units.nameplate1.faction="Alliance"
check(not cast() and #history==0,"friendly cast is ignored")
reset();units.nameplate1.player=false
check(not cast() and #history==0,"NPC cast is ignored even with matching spell")
reset();units.nameplate1.surname="Противник\n/target Другой"
check(not cast() and #history==0,"malformed identity is rejected")
reset()
local originalClass=UnitClass
UnitClass=function(key) units[key].guid="Player-2-0002";return "Разбойник","ROGUE" end
check(not cast() and #history==0,"token changes during sampling cannot splice identities")
UnitClass=originalClass

reset();cast();units.focus=units.nameplate1
check(not cast(1784,"Cast-1","focus") and #history==1,"same cast through multiple unit tokens is recorded once")
check(not cast(1784,"Different-cast-ID","focus") and #history==1,"short alias burst is also deduplicated by exact GUID and spell")
now=102
check(not cast(1784,"Cast-1") and #history==1,"cast GUID dedup survives brief time gap")
check(cast(1784,"Cast-2") and #history==2 and #output==1,"a later genuine cast is recorded while per-player banner is quiet")
now=108
check(cast(1856,"Cast-3") and #history==3 and #output==2,"a later vanish can warn after the per-player interval")
units.nameplate2=opponent("Другой","Противник","Player-2-0002")
check(cast(1784,"Cast-4","nameplate2") and #output==3,"one player's throttle does not hide another player")

reset();observe();T.OnEvent("NAME_PLATE_UNIT_REMOVED","nameplate1")
check(#history==0 and #output==0,"removal alone never means stealth")
units.nameplate1={guid="Player-2-0001"}
check(cast(1856)==true and #history==1,"removed plate can be resolved only while its exact GUID remains publicly readable")
check(history[1].r.unit==nil and history[1].r.targetsMe==false,"removed unit does not retain a click handle or targeting state")
reset();observe();T.OnEvent("NAME_PLATE_UNIT_REMOVED","nameplate1");units.nameplate1={}
check(not cast() and #history==0,"gone GUID cannot be replaced by last plate occupant")
reset();observe();T.OnEvent("NAME_PLATE_UNIT_REMOVED","nameplate1");units.nameplate1={guid=secret}
check(not cast() and #history==0,"hidden GUID cannot use removal grace")
reset();observe();T.OnEvent("NAME_PLATE_UNIT_REMOVED","nameplate1");units.nameplate1={guid="Player-2-0002"}
check(not cast() and #history==0,"different GUID cannot inherit old plate name")
reset();observe();T.OnEvent("NAME_PLATE_UNIT_REMOVED","nameplate1");units.nameplate1={guid="Player-2-0001",first="Другой",surname="Персонаж"}
check(not cast() and #history==0,"public mismatched name invalidates removal cache")
reset();observe();T.OnEvent("NAME_PLATE_UNIT_REMOVED","nameplate1");units.nameplate1={guid="Player-2-0001",friend=true}
check(not cast() and #history==0,"explicit friendly state invalidates cached enemy eligibility")
reset();observe();T.OnEvent("NAME_PLATE_UNIT_REMOVED","nameplate1");units.nameplate1={guid="Player-2-0001"};now=101.51
check(not cast() and #history==0,"removed identity grace expires promptly")
reset();observe();T.OnEvent("NAME_PLATE_UNIT_REMOVED","nameplate1")
units.nameplate1=opponent("Другой","Противник","Player-2-0002")
T.OnEvent("NAME_PLATE_UNIT_ADDED","nameplate1")
local accepted,reason=cast()
check(not accepted and reason=="reused" and #history==0,"recent plate reassignment quarantines ambiguous delayed cast")
now=101.6
check(cast(1784,"Cast-2")==true and history[1].r.name=="Другой Противник","new plate occupant becomes eligible after ambiguity window")
reset();observe();units.nameplate1=opponent("Другой","Противник","Player-2-0002")
accepted,reason=cast()
check(not accepted and reason=="reused","missed nameplate events still detect a changed cached GUID")
reset();observe();T.OnEvent("PLAYER_ENTERING_WORLD");units.nameplate1={guid="Player-2-0001"}
check(not cast() and next(T.tokens)==nil,"world changes discard unit identity caches")

reset();S.db.background=true;S.db.profile="danger";cast()
check(#history==1 and #output==1 and next(S.db.watchlist)==nil,"fresh cast can briefly warn in background without creating a roster danger or tag")
reset();S.db.profile="silent";cast()
check(#history==1 and #output==0,"silent profile records facts without warnings")
reset();S.db.warnStealth=false;cast()
check(#history==1 and #output==0,"warning toggle does not delete or disable factual observations")
reset();S.Context:Snooze(1);cast()
check(#history==1 and #output==0,"snooze suppresses the banner while observation persists")
reset();IsInInstance=function() return true,"pvp" end;cast()
check(#history==1 and #output==0,"quiet battleground state is refreshed before warning")
reset();S.db.observeStealth=false;cast()
check(#history==0 and #output==0,"capture can be independently disabled")
reset();observe();S.db.enabled=false;cast()
check(#history==0 and next(T.tokens)==nil,"disabled observation clears cached event identities")

for _,refusal in ipairs({"priority","duplicate"}) do
    reset()
    local deliver=S.Alert
    S.Alert=function() return false,refusal end
    local ok,state=cast()
    check(ok and state=="recorded" and #history==1 and #logged==1,"refused warning still records the cast")
    check(next(T.warned)==nil and T.stats.suppressed==1,"refused warning leaves the eight-second interval unused")
    S.Alert=deliver
    now=102
    check(not cast() and #history==1 and #output==0,"the original cast stays deduplicated after a refused warning")
    ok,state=cast(1856,"Cast-2")
    check(ok and state=="alerted" and #output==1 and #history==2,"a different cast can alert as soon as delivery is available")
    now=104;cast(5215,"Cast-3")
    check(#output==1 and #history==3,"accepted warning still throttles the next distinct cast")
end

reset();S.Locale:Initialize({language="enUS"});cast(1856)
check(output[1].heading=="STEALTH CAST OBSERVED" and output[1].detail=="Cast: Vanish. No attack confirmed.","English localization applies at display time")
check(output[1].name=="Точный Противник" and output[1].context.observationText:find("public spell cast",1,true),"localization preserves raw identity and translates evidence tooltip")
check(S.L("Обнаружено применение скрытности")=="Stealth cast observed","archive label is localized")
check(#S.Locale.conflicts==0,"locale catalog adds no conflicting translation")

reset()
S.Memory.RecordStealth=function() error("archive unavailable") end
local includeArchive
S.Features.AlertContext=function(r,kind,include)
    includeArchive=include
    return nil,{name=r.name,id=r.id,kind=kind}
end
check(cast()==true and #output==1 and #history==0,"archive write failure does not lose the validated cast warning")
check(S.Runtime.failures["stealth-memory"] and includeArchive==false,"failed archive is diagnosed and omitted from alert enrichment")
now=102;cast(1856,"Cast-2")
check(S.Runtime.failures["stealth-memory"].count==1,"failing archive retries are bounded across distinct casts")
reset()
S.Features.Log=function() error("session journal unavailable") end
check(cast()==true and #output==1 and #history==1,"technical journal error does not block archive write or warning")
check(S.Runtime.failures["stealth-log"]~=nil,"technical journal failure remains visible in diagnostics")
reset()
S.Features.AlertContext=function() error("context unavailable") end
check(cast()==true and #output==1 and output[1].context.name=="Точный Противник","optional historical context failure preserves exact factual fallback")
check(S.Runtime.failures["stealth-context"]~=nil,"context fallback does not hide its failure")

reset()
for i=1,400 do
    units.nameplate1=opponent("Игрок",tostring(i),"Player-2-"..i)
    T.OnEvent("NAME_PLATE_UNIT_ADDED","nameplate1")
    now=now+2
    cast(1784,"Cast-"..i)
end
local function size(map) local count=0;for _ in pairs(map) do count=count+1 end;return count end
check(size(T.tokens)<=256 and size(T.casts)<=256 and size(T.recent)<=256 and size(T.warned)<=256,"runtime caches stay bounded")
-- Count actual cache traversals independently of local CPU speed.
local function crowd(count,generation)
    local records={}
    for i=1,count do
        local key="nameplate"..i
        local id="Player-"..generation.."-"..i
        units[key]=opponent("Crowd"..generation,tostring(i),id)
        records[i]={name=units[key].first.." "..i,guid=id,active=true,tokens={key},class="ROGUE",level=60}
    end
    return records
end
reset()
local people=crowd(150,1)
T.Observe(people)
local loops,visits=0,0
local oldPairs=pairs
pairs=function(map)
    if map~=T.tokens then return oldPairs(map) end
    loops=loops+1
    return function(t,k)
        local key,value=next(t,k)
        if key then visits=visits+1 end
        return key,value
    end,map,nil
end
now=now+0.2
T.Observe(people)
pairs=oldPairs
check(loops<=1 and visits<=150,"a fresh crowd costs one linear sweep through the token cache")
check(size(T.tokens)==150 and T.tokens.nameplate150.at==now,"every validated observation stays fresh")
now=now+2.01
T.Observe({})
check(not next(T.tokens),"old observations still age out when the scene empties")

reset()
T.Observe(crowd(256,1))
check(size(T.tokens)==256,"all slots in the bounded token cache can be used")
T.Observe(crowd(256,2))
local count=0
for i=1,256 do
    local ok,why=cast(1784,"Delayed-"..i,"nameplate"..i)
    if not ok and why=="reused" then count=count+1 end
end
check(count==256 and #history==0,"a full cache cannot evict a recent rebind and accept the old cast")
now=now+1.51
check(cast(1784,"Fresh-1") and history[1].r.name=="Crowd2 1","quarantine expires for the new occupant")
reset()
T.Observe(crowd(450,1))
check(cast(1784,"Valid-1","nameplate1"),"capacity pressure leaves verified tokens eligible")
T.Observe(crowd(450,2))
check(size(T.tokens)<=256 and size(T.rebound)<=256,"oversized scans keep both identity maps bounded")
accepted,reason=cast(1784,"Delayed-450","nameplate450")
check(not accepted and reason=="reused","overflow cannot falsely attribute a delayed event to an unknown token")
now=now+2.01
T.Observe({})
check(cast(1784,"Valid-450","nameplate450"),"an untracked token is eligible again when pressure clears")
reset()
observe();units.nameplate1=opponent("Replacement","Name","Player-2-0002")
observe() -- stale model entry, token already reassigned by the client
accepted,reason=cast()
check(not accepted and reason=="reused" and #history==0,"a failed binding recheck cannot erase evidence of a recent token swap")
print("Stealth checks passed: "..checks)
