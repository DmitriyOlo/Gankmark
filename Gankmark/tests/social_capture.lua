-- Lua 5.1: actual public reader adapter, no client security simulation claim.
local base=arg and arg[1] or "."
local checks=0
local function check(value,label) assert(value,label);checks=checks+1 end
local now,at,combat,inside,kind,feign,ownGUID,packet,readError,blocked
local reads,frames,forbidden,records,seen,units,token,refreshes
local secret=setmetatable({},{__index=function() error("indexed secret") end,__tostring=function() error("formatted secret") end,__lt=function() error("compared secret") end})
issecretvalue=function(v) return rawequal(v,secret) end
GetTime=function() return now end
GetServerTime=function() return at end
InCombatLockdown=function() return combat end
IsInInstance=function() return inside,kind end
UnitIsFeignDeath=function() return feign end
GetRealZoneText=function() return "Хилсбрад" end
UnitGUID=function(unit) if unit=="player" then return ownGUID end;return units[unit] and units[unit].guid end
UnitName=function(unit) if unit=="player" then return "Наш","Персонаж" end;local u=units[unit];if u then return u.first,u.last end end
UnitIsPlayer=function(unit) return units[unit] and units[unit].player end
UnitTokenFromGUID=function() return token end
CreateFrame=function() frames=frames+1;error("capture must not create a frame") end
CombatLogGetCurrentEventInfo=function() forbidden=forbidden+1;error("forbidden") end
C_CombatLog={GetCurrentEventInfo=CombatLogGetCurrentEventInfo,IsCombatLogRestricted=CombatLogGetCurrentEventInfo}
local S={}
assert(loadfile(base.."/Compat.lua"))("Gankmark",S)
assert(loadfile(base.."/SocialCapture.lua"))("Gankmark",S)
local C=S.SocialCapture
local function reset()
    now=100;at=1800000000;combat=false;inside=false;kind="none";feign=false;ownGUID="Player-1-Self"
    packet=nil;readError=false;blocked=false;reads=0;frames=0;forbidden=0;records={};seen={};units={};token=nil;refreshes=0
    S.db={enabled=true,rememberDeaths=true,watchlist={},blacklist={},notes={}}
    S.RequestRefresh=function() refreshes=refreshes+1 end
    S.Relations={RecordDeath=function(e)
        if seen[e.id] then return false,"duplicate" end
        seen[e.id]=true;records[#records+1]=e;return true,e
    end}
    C_DeathRecap={GetRecapEvents=function(recapID)
        reads=reads+1;check(recapID==nil,"only own latest recap is requested")
        if blocked then C.Disable("restricted") end
        if readError then error("reader unavailable") end
        return packet
    end}
    C.Initialize()
end
local function advance(t) now=now+t;at=at+t end
local function remember(guid,name)
    C.Observe({{guid=guid or "Player-2-Enemy",name=name or "Точный Противник",active=true}})
end
local function hit(changes)
    local e={timestamp=at,destGUID=ownGUID,sourceGUID="Player-2-Enemy",sourceName="Given-Realm",sourceFlags=0x548,
        event="SPELL_DAMAGE",amount=500,overkill=1,spellName="Огненный шар",hideCaster=false}
    for k,v in pairs(changes or {}) do e[k]=v end
    return e
end
local function death(events)
    packet=events or {hit()};C.OnEvent("PLAYER_DEAD");advance(0.31);C.Tick()
end

reset();C.Status();C.Tick();C.OnEvent("PLAYER_ENTERING_WORLD");C.OnEvent("PLAYER_REGEN_ENABLED");C.SetEnabled(false);C.SetEnabled(true)
check(reads==0 and frames==0 and forbidden==0,"login, status, world entry and preference make zero reader/frame/combat-log probes")
reset();remember();death()
check(#records==1 and C.recorded==1 and C.pending==nil,"public lethal own-world recap records exactly once")
local e=records[1]
check(e.name=="Точный Противник" and e.source=="death_recap" and e.sourceGUID=="Player-2-Enemy","source GUID binds to exact observed full name, never recap given-realm alias")
check(e.victimGUID==ownGUID and e.victimName=="Наш Персонаж" and e.at==1800000000 and e.zone=="Хилсбрад","victim identity, original death time and place survive deferred read")
check(e.spell=="Огненный шар" and next(S.db.watchlist)==nil and next(S.db.blacklist)==nil and next(S.db.notes)==nil,"capture writes factual relation evidence only")
C.OnEvent("PLAYER_DEAD");C.Tick();advance(10);C.OnEvent("PLAYER_REGEN_ENABLED")
check(#records==1 and reads==1,"duplicate PLAYER_DEAD and later refresh cannot duplicate an episode")
check(C.Status():find("открытый мир",1,true),"status explicitly names supported scope")

reset();remember();combat=true;death();advance(2);C.Tick()
check(reads==0 and C.pending and C.status=="combat","deferred reader makes no combat calls")
combat=secret;C.Tick();check(reads==0,"unknown secret combat state is not out-of-combat permission")
combat=false;C.OnEvent("PLAYER_REGEN_ENABLED")
check(#records==1 and reads==1,"out-of-combat lifecycle resolves the original pending death")
reset();remember();combat=true;death();advance(60);combat=false;C.Tick()
check(reads==0 and C.status=="expired" and not C.pending,"deadline checked before even the first reader call")
reset();remember();death({});check(C.pending and #records==0,"empty initial recap is retried without guessing")
packet={hit({timestamp=1800000000})};advance(1);C.Tick();check(#records==1 and reads==2,"a delayed fresh recap can complete the same episode")
reset();remember();death({});for i=1,8 do advance(1);C.Tick() end
check(reads==C.MAX_TRIES and not C.pending and #records==0,"unreadable retry count is bounded")

for _,scope in ipairs({"pvp","arena","party","raid","scenario"}) do
    reset();remember();inside=true;kind=scope;death()
    check(reads==0 and #records==0 and C.status=="scope","exclude instanced death "..scope)
end
reset();inside=secret;kind=secret;death();check(reads==0 and C.status=="scope","unknown world scope fails closed")
reset();remember();C.OnEvent("PLAYER_DEAD");inside=true;kind="pvp";advance(1);C.Tick()
check(reads==0 and not C.pending,"changing to an instance cannot resolve a world pending event")
reset();feign=true;death();check(reads==0 and C.status=="feign","feign death cannot create a relation")
reset();S.db.enabled=false;death();check(reads==0 and C.status=="off","disabled observation does not capture")
reset();S.db.rememberDeaths=false;death();check(reads==0 and C.status=="off","capture preference does not follow unrelated watchlist settings")
reset();remember();C.OnEvent("PLAYER_DEAD");C.SetEnabled(false);advance(1);C.Tick();C.SetEnabled(true);C.Tick()
check(reads==0 and not C.pending,"disable immediately cancels pending work; re-enable does not revive it")

reset();remember();C.SetEnabled(false);C.SetEnabled(true);death()
check(#records==0 and C.status=="unknown_name","reenabling cannot reuse the prior identity cache")
reset();remember();combat=true;C.OnEvent("PLAYER_DEAD")
C.OnEvent("PLAYER_LEAVING_WORLD");combat=false;advance(1);C.OnEvent("PLAYER_REGEN_ENABLED")
check(reads==0 and not C.pending and not next(C.names),"a recap cannot run in the gap between leaving and entering a world")
C.OnEvent("PLAYER_ENTERING_WORLD")
check(C.status=="interrupted","entering a world preserves the interrupted status")

local invalid={
    {destGUID="Player-Other"},{timestamp=1800000001.01},{timestamp=1799999997.99},{timestamp=100},
    {sourceGUID="Pet-1-Enemy"},{sourceGUID="Creature-1-Enemy"},{sourceGUID="Player-1-Self"},
    {sourceFlags=0x1148},{sourceFlags=0x2548},{sourceFlags=0x514},{sourceFlags=0x54A},{sourceFlags=0x54C},
    {sourceFlags=0/0},{sourceFlags=1.5},{sourceFlags=-1},{sourceFlags=4294967296},
    {event="SPELL_HEAL"},{event="ENVIRONMENTAL_DAMAGE"},{event="SWING_MISSED"},
    {overkill=-1},{overkill=0},{overkill=0/0},{hideCaster=true},{environmentalType="FALLING"},
}
for i,changes in ipairs(invalid) do
    reset();remember();death({hit(changes)})
    check(#records==0,"reject unproven fatal player attribution variant "..i)
end
for _,key in ipairs({"timestamp","destGUID","sourceGUID","sourceFlags","event","overkill","hideCaster","environmentalType"}) do
    reset();remember();death({hit({[key]=secret})})
    check(#records==0,"required secret field never participates: "..key)
end
reset();remember();death(secret);check(#records==0,"secret recap table rejected before indexing")
reset();remember();death({secret});check(#records==0,"secret first entry rejected before indexing")
reset();remember();death({hit({spellName=secret,sourceName=secret})})
check(#records==1 and records[1].spell=="","optional hidden spell and unused recap alias never leak")
reset();ownGUID=secret;death({});check(reads==0 and C.status=="identity","hidden own GUID prevents any attribution")
reset();at=secret;packet={};C.OnEvent("PLAYER_DEAD");check(reads==0 and C.status=="identity","hidden death clock prevents scheduling")

reset();remember();death({hit({sourceGUID="Creature-1-Npc"}),hit()})
check(#records==0,"earlier player damage cannot replace first lethal NPC source")
reset();remember();death({hit({timestamp=1799999998.5,sourceGUID="Creature-1-Npc"}),hit({timestamp=1800000000})})
check(#records==0,"maximum timestamp does not override Blizzard's first lethal entry")
reset();death();check(#records==0 and C.status=="unknown_name","recap given-realm name alone is insufficient identity")
reset();token="target";units.target={guid="Player-Other",first="Другая",last="Цель",player=true};death()
check(#records==0,"current target cannot substitute a different GUID")
reset();token="nameplate7";units.nameplate7={guid="Player-2-Enemy",first="Точное",last="Имя",player=true};death()
check(#records==1 and records[1].name=="Точное Имя","live public token with matching GUID safely resolves full name")
reset();token="nameplate7";units.nameplate7={guid="Player-2-Enemy",first="Подменённое",last="Имя",player=true}
local originalUnitName=UnitName
UnitName=function(unit)
    local first,last=originalUnitName(unit)
    if unit=="nameplate7" then units.nameplate7.guid="Player-3-Reused" end
    return first,last
end
death();UnitName=originalUnitName
check(#records==0,"GUID is rechecked after reading name to reject a reused token")
reset();token="nameplate7";units.nameplate7={guid="Player-2-Enemy",first="Питомец",player=false};death()
check(#records==0,"name lookup also requires player identity")
reset();remember();advance(C.NAME_TTL+1);death();check(#records==0,"expired observation name is not reused")
reset();C.Observe({{guid="Player-2-Enemy",name="Демо Имя",active=true,demo=true}});death()
check(#records==0,"demo roster cannot supply a factual killer identity")
reset();C.Observe({{guid="Player-2-Enemy",name=secret,active=true}});death()
check(#records==0,"secret roster name cannot enter identity cache")
reset();for i=1,350 do remember("Player-2-"..i,"Игрок "..i);advance(0.01) end
local count=0;for _ in pairs(C.names) do count=count+1 end
check(count==C.MAX_NAMES,"transient identity cache is bounded")

reset();remember();local old={hit()};death(old);C.OnEvent("PLAYER_ALIVE");advance(0.69);packet=old;C.OnEvent("PLAYER_DEAD");advance(0.31);C.Tick()
check(#records==1 and C.status=="stale","nearby repeated deaths cannot reuse the previous lethal recap")
for _,excluded in ipairs({"off","scope","identity"}) do
    reset();remember();local prior={hit({timestamp=1800000000.1})}
    if excluded=="off" then S.db.rememberDeaths=false
    elseif excluded=="scope" then inside=true;kind="pvp"
    else ownGUID=secret end
    C.OnEvent("PLAYER_DEAD");C.OnEvent("PLAYER_ALIVE");advance(1)
    S.db.rememberDeaths=true;inside=false;kind="none";ownGUID="Player-1-Self"
    death(prior)
    check(#records==0 and C.status=="stale","excluded prior death still guards against stale recap: "..excluded)
end
reset();remember();packet={hit()};C.OnEvent("PLAYER_DEAD");C.OnEvent("PLAYER_ALIVE");advance(3);C.OnEvent("PLAYER_DEAD");packet={hit()};advance(0.31);C.Tick()
check(#records==1 and records[1].at==1800000003,"new death supersedes unresolved earlier death rather than mixing recaps")
reset();remember();death();local firstID=records[1].id;C.Initialize();remember();at=1800000000;C.OnEvent("PLAYER_DEAD");packet={hit()};advance(0.31);C.Tick()
check(#records==1 and C.lastOutcome=="duplicate" and seen[firstID],"reloaded same death keeps stable identity for persistence dedupe")
reset();remember();C.OnEvent("PLAYER_DEAD");C.OnEvent("PLAYER_ENTERING_WORLD");advance(1);C.Tick()
check(reads==0 and next(C.names)==nil,"world transition cancels pending work and clears ephemeral identities")
check(C.status=="interrupted" and C.Status() and not C.pending,"cancelled world-transition capture cannot keep reporting a pending recap")
local _,cancelledDetail=C.Status()
check(cancelledDetail:find("отменена",1,true),"status explains why a deferred recap no longer waits after world entry")
remember();advance(3);death()
check(#records==1 and C.status=="recorded","a new world death starts a fresh capture after cancellation")
reset();remember();combat=true;C.OnEvent("PLAYER_DEAD");advance(1);C.Tick();C.OnEvent("PLAYER_ENTERING_WORLD")
check(reads==0 and C.status=="interrupted" and not C.pending,"world transition also clears a stale waiting-for-combat status")
reset();C.Disable("restricted");C.OnEvent("PLAYER_ENTERING_WORLD")
check(C.disabled and C.status=="restricted","world-entry cancellation cannot reset a disabled source's restriction diagnosis")
reset();remember();C.OnEvent("PLAYER_DEAD");now=99;C.Tick()
check(reads==0 and C.status=="expired","monotonic clock reset cancels pending generation")

reset();C_DeathRecap=nil;remember();death();check(reads==0 and C.status=="unavailable","missing public API is diagnosed without probing alternatives")
reset();readError=true;remember();death();advance(1);C.Tick()
check(reads==1 and #records==0 and C.status=="unavailable","reader exception does not escape or repeatedly probe")
reset();blocked=true;remember();death();C.SetEnabled(true);C.Tick()
check(C.disabled and reads==1 and #records==0 and C.status=="restricted","synchronous denied-action callback cancels attribution even if getter returned data")
reset();S.Relations.RecordDeath=function() error("storage denied") end;remember();death()
check(C.status=="storage_unavailable" and not C.pending,"storage failure stays isolated from combat UI")
reset();remember();C.OnEvent("PARTY_KILL","Player-2-Enemy",ownGUID);C.OnEvent("UNIT_DIED",ownGUID);C.Tick()
check(reads==0 and #records==0,"outgoing PARTY_KILL and generic death notifications do not fabricate own death evidence")
check(forbidden==0 and frames==0,"all scenarios leave combat-log readers and frame registration untouched")
-- Location must be frozen at PLAYER_DEAD, not when a deferred recap arrives.
reset();remember();combat=true
local zoneBefore,subBefore=GetRealZoneText,GetSubZoneText
GetRealZoneText=function() return "Азшара" end
GetSubZoneText=function() return "Храбростан" end
packet={hit()};C.OnEvent("PLAYER_DEAD")
GetRealZoneText=function() return "Дуротар" end
GetSubZoneText=function() return "Колючий Холм" end
advance(2);combat=false;C.Tick()
check(#records==1 and records[1].zone=="Азшара" and records[1].subZone=="Храбростан","deferred death keeps original zone and subzone rather than graveyard location")
GetRealZoneText=zoneBefore;GetSubZoneText=subBefore

print("PASS social_capture: "..checks.." assertions; Lua 5.1.")
