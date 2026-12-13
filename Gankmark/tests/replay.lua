-- Session recorder. Uses public model rows and local synthetic time. No client,
-- saved archive scans, additional opponent API reads or target changes.
local base=arg[1] or "Gankmark"
local S,checks,now,wall,me={},0,100,1800000000,"Player-1-Me"
local secret=setmetatable({},{__tostring=function() error("formatted secret") end})
local function check(ok,label) assert(ok,label);checks=checks+1 end
GetTime=function() return now end
GetServerTime=function() return wall end
UnitGUID=function(unit) assert(unit=="player","opponent query");return me end
IsInInstance=function() return false,"none" end
issecretvalue=function(raw) return rawequal(raw,secret) end
date=os.date
for _,file in ipairs({"Compat","Locale","LocaleCore","LocaleRoster","LocaleAlerts","Range","Features",
    "Context","Alerts","Relations","SocialCapture","Replay"}) do
    assert(loadfile(base.."/"..file..".lua"))("Gankmark",S)
end
local R,C=S.Replay,S.SocialCapture
local function reset(locale)
    now=100;me="Player-1-Me"
    S.db=S.Settings({language=locale,banners=false,sound=false})
    S.Locale:Initialize(S.db)
    S.Context.quiet=false;S.Context.snoozeUntil=nil
    S.Relations.Initialize();C.Initialize();R:Clear()
    S.Alerts.recent={};S.Alerts.recentCount=0
end
local function row(i)
    local n="Player "..i
    return {name=n,id="name:"..n,active=true,guid="Player-2-"..i,class="ROGUE",rangeLo=i,
        rangeHi=i,rangeExact=true,unit="nameplate"..i,displayHP=secret,note="private",tokens={}}
end
local function evidence(id)
    return {name="Player 32",sourceGUID="Player-2-32",id=id,at=wall,victimGUID=me,source="death_recap"}
end
local function scan(delta,list)
    now=now+delta;R:Scan(list)
end
local function capture(locale)
    reset(locale)
    local a=row(1)
    R:Scan({a})
    a.targetsMe=true;a.class="MAGE";a.rangeLo=8
    scan(0.25,{a})
    local old=R:Snapshot()
    local first=old.frames[1].rows[1]
    check(#old.frames==1 and not old.dead and old.owner==me,"at most one frame per half second")
    check(first.range==(locale=="ruRU" and "1 ярд" or "1 yd") and first.class=="ROGUE"
        and not first.targetsMe and first.guid=="Player-2-1","range and identity frozen in current locale")
    local allowed={name=true,guid=true,class=true,range=true,targetsMe=true,killer=true,watched=true}
    for key in pairs(first) do check(allowed[key],"no unit, secret or private data in a replay row") end
    scan(0.25,nil);scan(2,{});scan(0.5,{a})
    local list=R:Snapshot().frames
    check(#list==3 and #list[2].rows==0 and list[2].at==102.5 and list[3].rows[1].targetsMe,
        "nil is a gap and an empty roster is a real observation")
    local masked=row(2)
    masked.class=secret;masked.rangeLo=secret;masked.guid=secret;masked.targetsMe=secret
    local bad={masked,secret}
    for field,value in pairs({demo=true,active=false,removed=true,name=secret,id="name:Wrong",lastSeen=now-2}) do
        local r=row(#bad+1)
        r[field]=value
        bad[#bad+1]=r
    end
    local conflict=row(12);conflict.rangeConflict=true;bad[#bad+1]=conflict
    scan(0.5,bad)
    local public=R:Snapshot().frames[4].rows
    local hidden=public[1].name==masked.name and public[1] or public[2]
    check(#public==2 and hidden.name==masked.name and not hidden.class and not hidden.guid
        and not hidden.targetsMe and not public[1].range and not public[2].range,"public exact data only")
    for i=1,130 do scan(0.5,{a}) end
    list=R:Snapshot().frames
    check(#list==61 and list[1].at==now-30 and list[61].at==now,"inclusive 30 second window after ring wrap")
    for i=2,#list do assert(list[i].at==list[i-1].at+0.5) end
    check(first.range~=list[1].rows[1].range and old.frames[1].at==100,"playback references outlive ring reuse")
    now=now+31
    check(#R:Snapshot().frames==0,"a stall cannot synthesize or extend old observations")
    R:Scan({a});now=now-1
    check(#R:Snapshot().frames==0,"clock reversal invalidates the life")
    R:Scan({a});S.db.enabled=false;R:Scan({})
    check(#R:Snapshot().frames==0 and not R.owner,"disabled observation clears the recorder")
    check(not S.db.replay and not S.db.frames,"nothing saved to the account")
end
capture("ruRU");capture("enUS")

reset("enUS")
local crowd={}
for i=35,1,-1 do crowd[#crowd+1]=row(i) end
crowd[1].targetsMe=true
S.db.watchlist["Player 31"]=true
assert(S.Relations.RecordDeath(evidence("recorded")))
local alt=evidence("alternate");alt.victimGUID="Player-2-Other";alt.name="Player 33";alt.sourceGUID="Player-2-33"
assert(S.Relations.RecordDeath(alt))
R:Scan(crowd)
local frame=R:Snapshot().frames[1]
check(frame.truncated and #frame.rows==12,"crowd size capped and declared")
check(frame.rows[1].name=="Player 35" and frame.rows[1].targetsMe and frame.rows[2].killer
    and frame.rows[2].name=="Player 32" and frame.rows[3].watched and frame.rows[3].name=="Player 31",
    "current targeting, verified current character history and manual marks outrank range")
for i=4,12 do check(frame.rows[i].name=="Player "..(i-3),"closest ordinary names win") end
R:Boundary()
local enemy=row(9)
local alert={name=enemy.name,leadGUID=enemy.guid,kind="closing",note="private",others={
    {name="Other",context={name="Other",leadGUID="Player-3-Two",kind="target"}},
    {name="Other",context={name="Other",kind="new"}},
    {name="Mismatch",context={name="Bad",kind="near"}},
    {name="Demo",context={name="Demo",kind="target",demo=true}},
    {name="Friend",context={name="Friend",kind="friendly"}},
}}
R:Scan({enemy});now=now+0.17;R:OnAlert(alert,"target")
alert.kind="other";alert.others[1].context.name="Changed"
R:OnAlert({demo=true,name="Preview"},"target")
R:OnAlert({name="Friend"},"friendly")
R:OnAlert({name=secret},"stealth")
R:OnAlert({name="Bad|Link"},"near")
local snapshot=R:Snapshot()
check(#snapshot.alerts==2 and snapshot.alerts[1].at==now and snapshot.alerts[1].kind=="closing"
    and snapshot.alerts[1].name==enemy.name and not snapshot.alerts[1].note
    and snapshot.alerts[2].guid=="Player-3-Two" and snapshot.alerts[2].name=="Other",
    "exact group markers are separately timed and never retain the alert payload")
check(#snapshot.frames==1 and #snapshot.frames[1].rows==1,"an alert never creates a visibility sample")
R:Boundary()
for i=1,181 do R:OnAlert({name="Marker "..i},"new") end
snapshot=R:Snapshot()
check(snapshot.alertsTruncated and #snapshot.alerts==180 and snapshot.alerts[1].name=="Marker 2"
    and snapshot.alerts[180].name=="Marker 181","bounded separate ring of named markers")
scan(30.1,{})
check(#R:Snapshot().alerts==0 and not R:Snapshot().alertsTruncated,"overflow belongs to the active window only")

reset("enUS")
local function pending(id)
    local d={id=id,started=now,at=wall,victimGUID=me,zone="Valley",subZone="Crossing",tries=0}
    R:OnOutcome("pending",d)
    return d
end
R:Scan({enemy});R:OnAlert({name=enemy.name},"target")
now=now+0.21
local d=pending("one")
local frozen=R.death
d.zone="Elsewhere"
scan(0.5,{row(2)});R:OnAlert({name="After"},"near")
check(frozen.dead and frozen.at==d.started and frozen.wall==wall and frozen.zone=="Valley" and frozen.subZone=="Crossing"
    and not frozen.name and #frozen.frames==1 and #frozen.alerts==1 and #R:Snapshot().frames==0,
    "a pending death freezes immediately, before the recap reader is available")
R:OnOutcome("pending",d)
check(frozen==R.death,"duplicate pending signal is idempotent")
R:Boundary();scan(1,{row(2)});R:OnAlert({name="Next life"},"new")
for k,v in pairs({id="wrong",at=wall-1,victimGUID="Player-1-Other",name=secret,source="manual",sourceGUID=me}) do
    local mismatch=evidence("one");mismatch[k]=v
    R:OnConfirmed(mismatch)
    check(not frozen.name and not frozen.guid,"recap mismatch: "..k)
end
R:OnOutcome("unreadable",d)
R:OnConfirmed(evidence("one"))
check(frozen.name=="Player 32" and frozen.guid=="Player-2-32" and frozen.code=="recorded"
    and #frozen.frames==1 and #frozen.alerts==1 and frozen.alerts[1].name==enemy.name,
    "delayed evidence annotates the right death without adding post-death sightings")
check(R:Snapshot().frames[1].rows[1].name=="Player 2" and R:Snapshot().alerts[1].name=="Next life",
    "new life remains independent")
R:OnOutcome("pending",{id="two",started=now,at=wall,victimGUID=me,tries=0})
R:OnConfirmed(evidence("one"));check(not R.death.name,"old recap cannot overwrite next death")
R:OnOutcome("interrupted");R:OnConfirmed(evidence("two"))
check(R.death.code=="interrupted" and not R.death.name,"invalidated reader never supplies an identity")
R:Boundary()
local other=pending("three")
R:OnOutcome("environment",other);R:OnConfirmed(evidence("three"))
check(not R.death.name and R.death.code=="environment","environmental deaths have no killer")
R:Boundary();me="Player-1-Alt";R:Scan({})
check(not R.death and #R:Snapshot().alerts==0,"character swap clears private history")
S.db.rememberDeaths=false;R:OnOutcome("off")
scan(1,{enemy});pending("disabled")
check(not R.death and #R:Snapshot().frames==1,"ordinary observation remains available without death capture")
S.db.rememberDeaths=true;R:OnOutcome("waiting")
check(#R:Snapshot().frames==0,"disabling death capture leaves no earlier candidates on re-enable")
S.db.profile="silent";scan(1,{enemy});R:OnAlert({name="Muted"},"new")
check(#R:Snapshot().frames==1 and #R:Snapshot().alerts==0,"silent profile still records facts, never warning markers")
R:Clear()
check(not R.death and not R.owner and R.frames.count==0 and R.alerts.count==0,"clear discards live and frozen records")

-- Exercise the production adapters together. No emitted warning can backfill
-- an observation. Living players can still review a clip with persistence off.
reset("enUS")
S.db.rememberJournal=false
S.Alert=function(...) return S.Alerts:Deliver(...) end
local target,bystander=row(3),row(4)
target.targetsMe=true
local players={target,bystander}
R:Scan(players)
S.Features.Consume({{kind="target",record=target}},players,false,nil,players)
local markers=R:Snapshot().alerts
check(#markers==2 and markers[1].guid==target.guid and markers[1].kind=="target"
    and markers[2].guid==bystander.guid and markers[2].kind=="new",
    "accepted lead and secondary names keep their own GUIDs through delivery")
local context={name=target.name,leadGUID=target.guid,kind="target"}
local ok,why=S.Alert(false,"title",target.name,5,nil,context)
check(not ok and why=="duplicate","repeat declined")
S.Alert(true,"title",target.name,5,nil,context)
S.Alert(false,"title","Friend",1,nil,{name="Friend",kind="friendly"})
S.Context.snoozeUntil=now+5
S.Alert(false,"title","Muted",5,nil,{name="Muted",kind="target"})
S.Context.snoozeUntil=nil
S.db.profile="silent"
S.Alert(false,"title","Quiet",5,nil,{name="Quiet",kind="target"})
check(#R:Snapshot().alerts==2 and #R:Snapshot().frames==1,
    "refused duplicates, previews, friendly sightings, snooze and silence add no warning")
S.db.profile="all"
now=now+0.17;context.kind="stealth"
S.Alert(false,"title",target.name,4,nil,context,"stealth")
check(#R:Snapshot().frames==1 and R:Snapshot().alerts[3].kind=="stealth","a public cast adds a marker only")
C.Observe(players)
local combat=true
InCombatLockdown=function() return combat end
GetRealZoneText=function() return "Camp" end
local hit={timestamp=wall,destGUID=me,sourceGUID=bystander.guid,
    event="SPELL_DAMAGE",sourceFlags=0x548,overkill=1}
C_DeathRecap={GetRecapEvents=function() return {hit} end}
now=now+0.1;C.OnEvent("PLAYER_DEAD");C.Tick()
check(R.death and R.death.code=="combat" and not R.death.name and R.death.zone=="Camp"
    and #R.death.alerts==3 and #R.death.frames==1,"capture is independent of death recap timing")
now=now+0.5;C.OnEvent("PLAYER_ALIVE");R:Scan({row(30)})
combat=false;C.OnEvent("PLAYER_REGEN_ENABLED")
check(R.death.code=="recorded" and R.death.name==bystander.name and R.death.guid==bystander.guid
    and R:Snapshot().frames[1].rows[1].name=="Player 30","verified source wins over the previous targeting player")
check(not S.db.replay and #S.db.journal==0 and S.db.rememberJournal==false,"session-only playback with persistence off")
C.OnEvent("PLAYER_LEAVING_WORLD");C.OnEvent("PLAYER_ENTERING_WORLD")
check(R.death.name==bystander.name and #R:Snapshot().frames==0,"loading screens separate lives and retain the frozen clip")
C.SetEnabled(false);R:Scan(players)
check(not R.death and #R:Snapshot().frames==1,"disabling death capture leaves the rolling view available")
C.SetEnabled(true);R:Scan(players)
S.Features.ClearJournal()
check(#R:Snapshot().frames==0 and not R.death,"clearing observation history discards the recorder")
R:Scan(players);now=now+1;C.OnEvent("PLAYER_DEAD")
S.db.enabled=false;R:Scan(nil)
check(not R.death and not R.pending and not R.owner,"observation off clears a pending death even on failed scan")

reset("enUS")
check(not R:Bookmark() and not R.clip,"empty initial capture ignored")
R:Scan({row(25)})
check(R:Bookmark() and R.clip.frames[1].rows[1].name=="Player 25","pin the rolling buffer")
local bookmark=R.clip
scan(31,{})
check(not R:Bookmark() and R.clip==bookmark,"empty capture cannot replace a previous bookmark")
R:Boundary()
check(R.clip==bookmark and #R:Snapshot().frames==0,"a boundary must only clear the current clip")
R:OnAlert({name="Alert only",kind="stealth"})
check(R:Bookmark() and R.clip~=bookmark and #R.clip.alerts==1 and #R.clip.frames==0,"preserve a verified alert in a sampling gap")
S.db.enabled=false
check(not R:Bookmark() and not R.clip,"observation off clears bookmark")

reset("ruRU")
C.Disable("restricted")
R:Scan({row(8)})
C.OnEvent("PLAYER_DEAD")
check(C.disabled and not C.pending and C.reads==0 and R.death and R.death.code=="restricted"
    and not R.pending and not R.death.name and #R.death.frames==1,"restricted API has no probe or attribution")
C.OnEvent("PLAYER_ALIVE")
C.SetEnabled(false)
R:Scan({row(5)})
check(R:Bookmark() and not R.death,"manual bookmark available without death memory")
C.OnEvent("PLAYER_DEAD")
check(R.clip and not R.death and #R:Snapshot().frames==0,"disabled death memory must not discard a deliberate bookmark")

-- Worst-case fixture with a constantly changing shortlist and many scans per
-- time bucket. Bound storage by elapsed time and visible rows, not population.
reset("ruRU")
local busy={}
for i=1,120 do busy[i]=row(i) end
for i=1,150 do
    busy[i%120+1].targetsMe=true
    scan(0.5,busy);R:Scan(busy);R:Scan(busy)
    busy[i%120+1].targetsMe=false
end
local peak=R:Snapshot()
check(#peak.frames==61 and R.frames.count==61 and #peak.alerts==0,"bounded under sustained crowd load")
for _,entry in ipairs(peak.frames) do
    assert(#entry.rows==12 and entry.truncated and entry.rows[1].targetsMe)
end
check(peak.frames[61].rows[1].name=="Player 31","changing priorities are not cached across samples")
print("Session replay recorder: "..checks.." checks passed")
