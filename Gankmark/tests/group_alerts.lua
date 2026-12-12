-- Real warning selection, confirmed deaths, muting and delivery in Lua 5.1.
local base=arg and arg[1] or "."
local S,checks,now,wall,secret={},0,100,1800000000,{}
local function check(value,label) assert(value,label);checks=checks+1 end
GetTime=function() return now end
GetServerTime=function() return wall end
UnitGUID=function(unit) if unit=="player" then return "Player-1-SELF" end end
IsInInstance=function() return false,"none" end
issecretvalue=function(value) return value==secret end
date=os.date
for _,file in ipairs({"Compat","Locale","Runtime","Range","Features","Context","Alerts","Relations","People","AlertHistory"}) do
    assert(loadfile(base.."/"..file..".lua"))("Gankmark",S)
end
local F,A,H=S.Features,S.Alerts,S.AlertHistory
local attempts
local function reset()
    now=100;attempts={}
    S.Memory=nil;S.Runtime.failures={};S.Print=function() end
    S.db=S.Settings({profile="all",sound=false,banners=false,warnKnownKillers=true})
    S.Locale:Initialize({language="ruRU"})
    S.People.sessionMuted={};A.recent={};A.recentCount=0
    H.entries={};H.serial=0
    S.Relations.Initialize();F.Initialize()
    S.Alert=function(force,heading,display,priority,detail,context)
        local ok,reason=A:Deliver(force,heading,display,priority,detail,context)
        attempts[#attempts+1]={display=display,context=context,ok=ok,reason=reason}
        return ok,reason
    end
end
local function player(name,lo,hi)
    return {name=name,id="name:"..name,active=true,class="MAGE",level=52,
        rangeLo=lo,rangeHi=hi,unit="target",tokens={"target"},guid="Player-2-TEST"}
end
local function event(kind,r,absent) return {kind=kind,record=r,absent=absent} end
local function death(r,victim)
    assert(S.Relations.RecordDeath({id="death-"..r.name,name=r.name,sourceGUID="Player-2-KILLER",
        victimGUID=victim or UnitGUID("player"),victimName="My Character",at=wall-86400,
        source="death_recap",zone="Azshara",subZone="Valormok"}))
end

-- A watched return can satisfy its two-second absence threshold while the
-- initial announcement is still within shared duplicate suppression.
reset()
local a,b=player("Alpha"),player("Beta")
S.db.watchlist[a.name]=true;S.db.watchlist[b.name]=true
F.Consume({event("new",a)},{a})
now=100.1;F.Consume({event("lost",a)},{})
now=102.2;F.Consume({event("return",a,2.1),event("new",b)},{a,b})
check(#attempts==3 and attempts[1].ok and attempts[2].reason=="duplicate","return blocked only for Alpha")
local accepted=attempts[3]
check(accepted.ok and accepted.display=="Beta" and accepted.context.name=="Beta","next eligible player warns during the same scan")
check(accepted.context.cohortCount==1 and accepted.context.otherCount==0 and #accepted.context.others==0,
    "fallback excludes refused identity and preserves exact totals")
check(not attempts[2].context.others[1].context.others,"a fallback does not mutate earlier individual snapshots")
check(not F.cooldown["return:"..a.id] and #F.journal==4,"a duplicate consumes no new event cooldown or factual entry")
check(#H.entries==2 and H.entries[1].name=="Beta" and H.entries[2].name=="Alpha",
    "only accepted warnings enter session history, including a successful fallback")
now=110;F.Consume({},{});check(#attempts==3,"nothing is replayed by an empty refresh")

-- Visibility rank is independent of enumeration order, cooldowns and archive
-- identity remain per player, and only eligible names appear in the group.
for _,reverse in ipairs({false,true}) do
    reset()
    local watched,killer,other,focus=player("Watch",0,5),player("Killer",50,80),player("Alt"),player("Focus")
    local muted,alias=player("Muted"),player("Killer",50,80)
    alias.id="replacement-guid";focus.targetsMe=true
    S.db.watchlist[watched.name]=true;S.db.notes[killer.name]="Road to the bridge"
    death(killer);death(other,"Player-1-ALT")
    assert(S.People.SetMute(muted.name,"session"))
    local input={watched,other,killer,focus,muted,alias}
    if reverse then for i=1,3 do input[i],input[7-i]=input[7-i],input[i] end end
    F.Consume({event("target",focus)},input)
    local c=attempts[1].context
    check(#attempts==1 and c.name=="Focus" and c.kind=="target","current targeting wins over verified history")
    check(c.otherCount==3 and #c.others==3 and c.cohortCount==4,"muted names and duplicate streams do not inflate totals")
    check(c.others[1].name=="Killer" and c.others[2].name=="Watch" and c.others[3].name=="Alt",
        "verified current-character history precedes a watch, another character's death stays ordinary")
    local k=c.others[1].context
    check(k.knownKiller and k.knownKiller.subZone=="Valormok" and not c.others[3].context.knownKiller,
        "runner-up evidence is bound to the exact victim")
    check(k.classFile=="MAGE" and k.level==52 and k.rangeText=="50-80","snapshot holds public class, level and roster range")
    check(not k.record and not k.unit and not k.guid and not k.tokens and not k.others,"individual snapshots contain no live handles or nested groups")
    killer.name="Changed";killer.class="WARRIOR";S.db.notes.Killer="Changed"
    check(k.name=="Killer" and k.classFile=="MAGE" and k.note=="Road to the bridge","snapshot does not follow roster or note changes")
    local saved=H.entries[2]
    check(#H.entries==4 and saved.name=="Killer" and saved.class=="MAGE" and saved.range=="50-80" and saved.deaths==1
        and not saved.note and not saved.guid and not saved.knownKiller,"session history keeps bounded public summaries in ranked order")
    check(not F.cooldown["known:Killer"] and F.cooldown["target:"..focus.id]==100,"only the lead consumes a warning gap")
end

reset()
local crowd={}
for i=12,1,-1 do crowd[#crowd+1]=player(string.format("Player %02d",i),0,20) end
crowd[1].rangeHi=8
crowd[2].rangeHi=math.huge;crowd[2].rangeLo=100
crowd[3].rangeLo=nil;crowd[3].rangeHi=nil
local lookups=0
S.Memory={Get=function() end,Recollections=function() lookups=lookups+1;return {} end}
F.Consume({},crowd)
local c=attempts[1].context
check(c.name=="Player 12" and c.rangeText=="<=8 ярд","nearest finite upper bound wins over name, unknown and open-ended distances")
check(c.otherCount==11 and #c.others==5 and lookups==6,"only the lead and five runners are enriched, and the total is exact")
check(c.others[1].name=="Player 01" and c.others[5].name=="Player 05","equal distances follow exact name order")
local hidden=player("Unknown")
hidden.class=secret;hidden.level=secret;hidden.rangeLo=secret;hidden.rangeHi=secret
local _,public=F.AlertContext(hidden,"new")
check(not public.classFile and not public.level and not public.rangeText,"hidden fields cannot reach history")
hidden.rangeLo=0;hidden.rangeHi=8;hidden.removed=true;hidden.level=-1
_,public=F.AlertContext(hidden,"stealth")
check(not public.rangeText and not public.level,"a lost plate supplies no current range, unknown level is omitted")

reset()
local old,demo=player("Stale"),player("Sample")
old.active=false;demo.demo=true
S.db.watchlist.Stale=true;S.db.watchlist.Sample=true
F.Consume({}, {old,demo,hidden,a})
check(#attempts==1 and attempts[1].display=="Alpha" and attempts[1].context.otherCount==0,
    "inactive, removed and example rows cannot become live group members in the All profile")

for _,refusal in ipairs({"priority","muted","silent","unexpected"}) do
    reset()
    local calls=0
    S.Alert=function() calls=calls+1;return false,refusal end
    F.Consume({event("return",a,12),event("return",b,12)},{a,b})
    check(calls==1 and not next(F.cooldown),"only a per-identity duplicate permits fallback")
end
reset()
S.Memory={Get=function() end,Recollections=function(name) if name=="Beta" then error("unavailable") end end}
F.Consume({}, {a,b})
check(#attempts==1 and attempts[1].ok and attempts[1].context.others[1].name=="Beta" and S.Runtime.failures["alert-context"],
    "a secondary archive failure is diagnosed and preserves the live group warning")
-- Reversing the ranking must not smuggle the blocked identity into a
-- different player's accepted warning, count or Recent entries.
reset()
local repeating,freshTarget=player("Repeat",12,20),player("First",5,15)
freshTarget.targetsMe=true
S.db.watchlist.Repeat=true
F.Consume({event("new",repeating)},{repeating})
now=102.2
F.Consume({event("return",repeating,2.1),event("target",freshTarget)},{freshTarget})
check(#attempts==2 and attempts[2].context.cohortCount==1 and #attempts[2].context.others==0 and attempts[2].display=="First",
    "a duplicate runner-up is excluded from an accepted card")
check(H.serial==2 and H.entries[1].name=="First" and not F.cooldown["return:"..repeating.id],
    "no hidden duplicate or cooldown is created through history")
now=103.2;F.Consume({event("return",repeating,2.1)},{repeating})
check(#attempts==3 and attempts[3].ok,"another transition can warn when the original gap ends")
now=103.3;repeating.targetsMe=true
local second=player("Second",0,5);second.targetsMe=true
F.Consume({event("target",second),event("target",repeating)},{repeating,second})
check(attempts[4].context.cohortCount==2,"watch cooldown cannot silence a new targeting fact")

reset()
local firstPlayer=player("Ranger",8,15)
firstPlayer.targetsMe=true
F.Consume({event("target",firstPlayer)},{firstPlayer})
local replacement=player("Ranger",8,15)
replacement.targetsMe=true;replacement.guid="Player-2-OTHER"
now=100.2
F.Consume({event("target",replacement)},{replacement})
check(#attempts==2 and attempts[2].ok and attempts[2].context.kind=="target"
    and attempts[2].context.leadGUID==replacement.guid,"two public GUIDs can each deliver a target warning under the same name")
check(H.serial==2 and not H.entries[1].guid and not H.entries[1].leadGUID,"only transient cooldowns use the current GUID")
now=100.3;replacement.guid=nil
F.Consume({event("target",replacement)},{replacement})
check(#attempts==3 and attempts[3].reason=="duplicate" and H.serial==2,"an unreadable GUID cannot bypass grouped delivery cooldowns")
now=100.4;replacement.guid="Player-2-OTHER"
F.Consume({event("target",replacement)},{})
check(#attempts==3 and H.serial==2,"the replacement has its own target cooldown")
now=100.5;replacement.guid="Player-2-NEXT"
local lead=player("Lead",0,5);lead.targetsMe=true
F.Consume({event("target",lead),event("target",replacement)},{lead,replacement})
check(attempts[4].context.name=="Lead" and attempts[4].context.cohortCount==2
    and attempts[4].context.others[1].name=="Ranger","secondary cooldowns also distinguish proven replacements")

reset()
local past=player("History")
death(past)
F.Consume({},{past})
now=102;past.guid="Player-2-REPLACED"
F.Consume({},{past})
check(#attempts==1 and F.cooldown["known:History"]==100,"the historical warning gap remains name-based across GUID replacements")

print("PASS group alerts: "..checks.." assertions; Lua 5.1.")
