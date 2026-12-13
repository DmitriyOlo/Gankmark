-- Timeline bins, source identity and a deterministic bilingual walkthrough.
local dir=arg[1] or "Gankmark"
local S,n={},0
local function check(condition,reason) assert(condition,reason);n=n+1 end
for _,file in ipairs({"Compat","Locale","LocaleCore","LocaleBook","LocaleAlerts","LocaleRoster","ReplayView"}) do
    assert(loadfile(dir.."/"..file..".lua"))("Gankmark",S)
end
local v=S.ReplayView
for _,locale in ipairs({"ruRU","enUS"}) do
    S.Locale:Initialize({language=locale})
    local m=v:Build("demo")
    local hero,second,passer=unpack(m.tracks)
    check(m.mode=="demo" and m.dead and m.killer==hero.name and #m.tracks==3,"isolated demo identity")
    check(m.firstSeen==23 and m.firstAlert==37 and m.firstTarget==37,"expected 19/12 second lead times")
    check(hero.slots[45].kind=="closing" and hero.slots[45].targetsMe,"first closing")
    check(hero.slots[47].targetsMe and second.slots[47].targetsMe and not passer.slots[47],"two targeting, one missing")
    check(not hero.slots[51].visible and hero.slots[51].alert and not hero.slots[54] and hero.slots[57].visible,"stealth does not track a hidden player")
    check(hero.slots[45].range==(locale=="enUS" and "18 yd" or "18 ярд."),"localized range")
    check(hero.slots[51].reason==(locale=="enUS" and "Stealth observed" or "Замечена скрытность"),"cast label")
    check(hero.name==(locale=="enUS" and "Raven Quietstep" or "Ворон Тихий"),"name differs from alert example")
    for i=2,#m.events do check(m.events[i-1]<m.events[i],"seek stops must be unique and chronological") end
end
local alias="Shared Name"
local death={id="old",at=90.32,wall=1800000001,dead=true,guid="Player-2-B",name=alias,zone="Area",subZone="Camp",
    frames={
      {at=60.30,rows={{name="Outside",guid="Player-2-B"}}},
      {at=60.32,rows={{name=alias,guid="Player-2-A",targetsMe=true}}},
      {at=61,rows={{name=alias,targetsMe=true}}},
      {at=62.499,rows={{name=alias,guid="Player-2-B",range="10-20"}}},
      {at=62.501,rows={{name=alias,guid="Player-2-B",targetsMe=true}}},
      {at=90.32,rows={{name="Other Name",guid="Player-2-B"}},truncated=true}},
    alerts={
      {at=60.99,name=alias,guid="Player-2-A",kind="target"},
      {at=61,name=alias,kind="new"},
      {at=62.51,name=alias,guid="Player-2-B",kind="new"},
      {at=62.56,name=alias,guid="Player-2-B",kind="target"},
      {at=80,name=alias,guid="Player-2-B",kind="stealth"},
      {at=90.33,name="Future",kind="target"}}}
S.Replay={death=death,Snapshot=function() return {at=120,frames={},alerts={}} end}
S.Memory={WallNow=function() return 1800000009 end}
local m=v:Build()
local t=m.tracks[1]
check(m.id=="old" and m.at==1800000001 and m.zone=="Area / Camp","death position or clock")
check(m.truncated and #m.tracks==4 and t.confirmed and t.name==alias,"identity split or crowd truncation")
check(m.firstSeen==5 and m.firstTarget==6 and m.firstAlert==6,"full identity, bin boundaries and first alert")
check(not t.slots[1] and t.slots[5].range=="10-20 yd" and t.slots[6].kind=="target","timeline attribution or alert priority")
check(not t.slots[41].visible and not t.slots[40] and not t.slots[42],"missing interval invented a position")
check(not m.tracks[2].confirmed and not m.tracks[3].confirmed and not m.tracks[4].confirmed,"attributed a different identity")
death.frames[4].rows[1].range="100"
check(t.slots[5].range=="10-20 yd","open view mutated")
death.alertsTruncated=true
check(not v:Build().firstAlert,"discarded older alerts must not give a false first alert time")
local live=v:Build("live")
check(live.mode=="live" and not live.dead and not live.killer and #live.tracks==0 and live.at==1800000009,"frozen snapshot leaked into live")
S.Replay.death=nil
check(v:Build().mode=="live" and not v:Build("death").dead,"missing death should be explicit")
print("PASS replay_view: "..n.." assertions (simulated Lua 5.1)")
