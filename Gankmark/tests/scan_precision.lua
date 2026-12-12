-- Simulated 5.1 scans. Exercise simultaneous aliases, motion and range probes.
local base=arg and arg[1] or "."
local S={}
for _,file in ipairs({"Compat","Health","Range","Detection","Model"}) do
    assert(loadfile(base.."/"..file..".lua"))("Gankmark",S)
end
local checks=0
local function check(ok,msg)
    assert(ok,msg)
    checks=checks+1
end
local units={}
S.db={retention=60}
UnitExists=function(unit) return units[unit]~=nil end
UnitIsPlayer=UnitExists
UnitIsVisible=UnitExists
UnitIsDeadOrGhost=function() return false end
UnitIsUnit=function(unit,other)
    if other=="player" and unit~="target" then
        local u=units[unit:match("^(.*)target$") or ""]
        return u and u.aim or false
    end
    return unit==other
end
UnitFactionGroup=function(unit) return unit=="player" and "Alliance" or "Horde" end
UnitCanAttack=function(_,unit) return units[unit]~=nil end
UnitGUID=function(unit) return units[unit].guid end
UnitName=function(unit) return units[unit].name end
UnitClass=function(unit) local c=units[unit].class;return c,c end
UnitLevel=function(unit) return units[unit].level end
UnitDistanceSquared=function(unit) local d=units[unit].distance;if d then return d*d,true end end
local function scan(state,now,...)
    return S.Model.Refresh(state,{...},now)
end

-- The third source bridges the first two. No source on its own contains
-- all of the current player's public metadata.
units.target={name="Ivy Moon",distance=10}
units.nameplate1={guid="P1",aim=true,distance=10}
units.party2target={guid="P1",name="Ivy Moon",level=55,class="MAGE",distance=10}
local aliases={"target","nameplate1","party2target"}
for i=1,3 do
    for j=1,3 do
        if i~=j then
            local state=S.Model.New()
            local list,alerts,events=scan(state,1,aliases[i],aliases[j],aliases[6-i-j])
            local r=list[1]
            check(#list==1 and state.activeCount==1 and #alerts==1 and #events==2,"A bridged identity emits one arrival and one targeting change")
            check(r.name=="Ivy Moon" and r.guid=="P1" and r.id=="name:Ivy Moon" and r.selected and r.targetsMe,"Both ends of the bridge belong to the same current observation")
            check(r.level==55 and r.class=="MAGE" and r.source=="plate" and #r.tokens==3,"Missing metadata filled from matching current aliases")
            list,alerts,events=scan(state,1.1,aliases[6-i-j],aliases[j],aliases[i])
            check(#list==1 and #alerts==0 and #events==0 and state.staleCount==0,"Reordering aliases causes no stale duplicate or repeated alarm")
        end
    end
end

-- Unrelated tokens remain usable when the client reports contradictory
-- bindings. A later fresh scan can safely restore the original player.
units.focus={guid="P2",name="Calm Lake",distance=21}
for _,conflict in ipairs({{name="Ivy Moon",guid="P3",aim=true},{name="Other Player",guid="P1",aim=true}}) do
    units.raid1target=conflict
    for _,order in ipairs({{"raid1target","target","nameplate1","party2target","focus"},{"focus","party2target","nameplate1","target","raid1target"}}) do
        local state=S.Model.New()
        scan(state,1,"party2target")
        local list,alerts,events=scan(state,2,unpack(order))
        check(state.activeCount==1 and list[1].name=="Calm Lake" and #alerts==1,"Contradictory identity cannot absorb another player's target or distance")
        check(state.staleCount==1 and not list[2].active and list[2].unit==nil and not list[2].targetsMe,"Last valid row stays an untargetable snapshot")
        for _,e in ipairs(events) do check(e.kind~="target","Conflicting aliases create no targeting events") end
        list,alerts,events=scan(state,3,"focus","party2target")
        check(#list==2 and #alerts==0 and #events==1 and events[1].kind=="return","Unambiguous observation can return without a second arrival")
    end
end

local state=S.Model.New()
scan(state,0,"focus")
units.focus.distance=10
local list=scan(state,0.81,"focus")
check(list[1].motion=="in","Direction is measured from the first valid sample")
units.focus.distance=20
list=scan(state,1,"focus")
check(list[1].motion~="in","A proven reversal clears a misleading direction promptly")
units.focus.distance=9
list=scan(state,9,"focus")
check(list[1].motion==nil,"A scan pause cannot produce a current direction")
units.focus.guid="P9";units.focus.distance=4
list=scan(state,10,"focus")
check(list[1].motion==nil,"No movement carried across different public GUIDs for the same name")
local function move(a,b)
    a.active=true;a.lastSeen=10
    S.Model.Movement(b,a,11)
    return b.motion
end
local function band(lo,hi) return {rangeLo=lo,rangeHi=hi} end
local function exact(d) return {rangeLo=d,rangeHi=d,rangeExact=true} end
check(move(band(10,15),exact(15))==nil,"Exact upper edge is still inside the old band")
check(move(band(0,5),exact(0))==nil,"Zero belongs to the first band")
check(move(exact(10),band(10,15))=="out","A positive lower bound is exclusive")
check(move(band(10,15),exact(10))=="in","An exact measurement at an excluded edge is closer")
check(move(band(10,15),band(15,20))=="out","Touching nonoverlapping bands permit a change")
check(move(exact(15),band(10,15))==nil,"Upper edge is inclusive in both orders")
check(move(band(10,20),band(15,35))==nil,"Overlap never implies a direction")

local calls=0
C_Item={IsItemInRange=function() calls=calls+1;return true end}
units.focus.distance=nil
local lo,hi,_,proof=S.Range.Get("focus")
check(lo==0 and hi==5 and calls==7 and proof.upper:find("#8149",1,true),"Only one positive per distinct item distance is needed")
C_Item.IsItemInRange=function(id) if id==8149 then return false elseif id==22432 then return true end end
lo,hi,_,proof=S.Range.Get("focus")
check(lo==0 and hi==5 and proof.upper:find("#22432",1,true),"A negative does not skip an alternative positive")
C_Spell={IsSpellInRange=function() return false end}
S.Range.spells={{100,42}}
lo,hi,_,proof=S.Range.Get("focus")
check(not lo and not hi and proof.status=="conflict" and proof.lower:find("#42",1,true) and proof.upper:find("#22432",1,true),"Retain proof of both conflicting bounds")
units.target={name="Calm Lake",guid="P9",distance=5}
for _,tokens in ipairs({{"focus","target"},{"target","focus"}}) do
    list=scan(S.Model.New(),1,unpack(tokens))
    check(#list==1 and list[1].rangeConflict and not list[1].rangeLo and list[1].rangeEvidence.status=="conflict","An inconsistent token cannot be masked by another alias")
end
-- A recovered token can be recycled between enumeration and sampling.
-- Its old GUID is binding only when it is the sole reason to read that token.
units={alternate={guid="P20",name="One Person",distance=10}}
UnitTokenFromGUID=function() return "alternate" end
GetTime=function() return 20 end
local tokens=S.Detection.Units({source={guid="P20"}})
list=S.Model.Refresh(S.Model.New(),tokens,20)
check(#list==1 and list[1].guid=="P20","Resolved token with original GUID is valid")
units.alternate={guid="P21",name="Another Player",aim=true,distance=11}
local alerts,events
list,alerts,events=S.Model.Refresh(S.Model.New(),tokens,20.1)
check(#list==0 and #alerts==0 and #events==0,"A recycled recovery token cannot manufacture a new observation")
units.target=units.alternate
S.Detection.recovered.target="P21"
tokens=S.Detection.Units({})
units.target={guid="P22",name="Real Target",distance=13}
units.alternate=nil
list=S.Model.Refresh(S.Model.New(),tokens,20.2)
check(#list==1 and list[1].guid=="P22","Normal target changes remain independently observable")
print("Scan precision: "..checks.." checks passed")
