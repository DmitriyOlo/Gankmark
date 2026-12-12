-- Archive hot-path regression tests. Assert work counts and retained facts,
-- not wall-clock timing, to keep the suite portable across machines.
local base=arg and arg[1] or "."
local checks=0
local function check(value,label) assert(value,label);checks=checks+1 end
local mono,wall=10,1800000000
GetTime=function() return mono end
GetServerTime=function() return wall end
GetRealZoneText=function() return "Valley" end
date=os.date
local S={}
for _,file in ipairs({"Compat","Memory","Relations"}) do
    assert(loadfile(base.."/"..file..".lua"))("Gankmark",S)
end
local M=S.Memory
local function reset(input)
    S.db=S.Settings(input)
    S.Relations.Initialize();M.Initialize()
end
local function advance(seconds) mono=mono+seconds;wall=wall+seconds end
local function player(i,target) return {name="Name "..i,active=true,class="MAGE",targetsMe=target} end

-- One encounter + one target entry per player, newest first. Vary limits
-- across an entire batch, a cut through a pair, and an unlimited history.
for _,maximum in ipairs({0,1,2,3,7,8,9,10,12,20}) do
    reset({archiveEvents=maximum})
    M.Update({player(1,true),player(2,true)})
    M.Update({player(3,true),player(4,true),player(5,true),player(6,true)})
    local expected=maximum==0 and 12 or math.min(maximum,12)
    check(#M.db.events==expected and M.db.serial==12,"event window retains the right length and serial")
    for i,e in ipairs(M.db.events) do
        local seq=13-i
        check(e.seq==seq and e.kind==(seq%2==0 and "target" or "encounter")
            and e.name=="Name "..math.ceil(seq/2),"target and encounter order survives a burst")
    end
    check(#M.Timeline()==expected and #M.Timeline("Name 6")==math.min(2,expected),"timeline sees the committed window")
    local saved=M.Sanitize(M.db)
    check(#saved.events==expected and saved.events[1].seq==12,"dense event prefix survives a save/load")
end

-- Seed the default 3,000 profiles and 12,000 events through four sightings.
reset()
local all={}
for i=1,3000 do all[i]=player(i) end
for i=1,4 do
    M.Update(all);M.Update({});advance(120)
end
check(M.db.serial==12000 and #M.db.events==12000,"full default archive")
S.db.notes["Name 1"]="Personal"
S.db.watchlist["Name 2"]=true
check(M.SaveRecollection("Name 3","Saved text"),"authored entry protects its owner")
check(S.Relations.Set("Name 4","favorite",true),"relationship protects a profile")
local wave={player(5),{name="Name 6",active=false,remaining=30}}
for i=3001,3040 do wave[#wave+1]=player(i,true) end
local original,calls=S.Relations.HasAny,0
S.Relations.HasAny=function(...) calls=calls+1;return original(...) end
M.Update(wave)
S.Relations.HasAny=original
check(calls<200,"a wave does not repeat relationship lookups for the whole archive")
for i=1,5 do check(M.db.people["Name "..i],"protected and current names kept") end
for i=6,45 do
    local name="Name "..i
    check(not M.db.people[name] and not M.runtime[name],"inactive evictions honor the sequence tiebreaker and clear session tracking")
end
check(M.db.people["Name 46"] and M.db.people["Name 3040"] and M.db.serial==12081,"only the required number of profiles replaced")
check(M.Presence("Name 6").state=="stale" and #M.Timeline("Name 6")==0,"lost snapshot is independent of pruned observations")
check(M.db.events[1].seq==12081 and M.db.events[1].kind=="target","newest targeting event first")
local serial=M.db.serial
M.Update(wave)
check(M.db.serial==serial,"steady scan does not repeat the burst")

-- Idle scans must not iterate an entire session of absent names.
M.Update({})
local originalPairs=pairs
local walked=false
pairs=function(t)
    if t==M.runtime or t==M.db.people or t==M.db.events then walked=true end
    return originalPairs(t)
end
M.Update({})
pairs=originalPairs
check(not walked,"no archive-wide or session-wide iteration on an idle refresh between maintenance checks")

-- An explicit preview may not change runtime admission, even temporarily.
local old=M.runtime["Name 46"]
check(old and old.missing,"missing state retained for an absent profile")
local preview=M.PreviewStorageLimits({people=4})
check(preview.peopleRemoved==2996 and old==M.runtime["Name 46"],"preview uses independent profiles only")
check(not M.ApplyStorageLimits({people=4}) and old==M.runtime["Name 46"],"unconfirmed reduction keeps runtime history")
check(M.ApplyStorageLimits({people=4},true) and not M.runtime["Name 46"],"confirmed reduction clears discarded tracking")
local contender=player(7000)
M.Update({contender})
check(contender.memoryFull and M.Presence(contender.name).state=="live","all-protected overflow still reports current presence")
S.db.notes["Name 1"]=nil
M.Update({contender})
check(not contender.memoryFull and M.db.people[contender.name] and not M.db.people["Name 1"],"removed protection takes effect on the next scan")
check(S.db.watchlist["Name 2"] and M.Recollections("Name 3")[1].text=="Saved text"
    and S.Relations.Has("Name 4","favorite"),"manual records survive automatic replacement")

-- Even if recency changes mid-batch, a marked newcomer has the original
-- right to displace the oldest ordinary active profile. Ordinary names do not.
reset({archivePeople=2,rememberJournal=false})
M.Update({player(1),player(2)})
advance(5)
S.db.watchlist["Name 3"]=true
local second=player(2)
M.Update({player(1),player(3),second})
check(M.db.people["Name 1"] and M.db.people["Name 3"] and second.memoryFull,"same-scan recency respected for live eviction")
check(next(S.db.memory)==nil and #M.Timeline("Name 3")==1,"session-only archive remains unsaved")
M.SetPersistence(true)
check(S.db.memory==M.db and #S.db.memory.events==2,"turning persistence back on keeps retained events")

-- No expiry of an old event from a recently seen protected profile, even
-- though the profile itself no longer needs a time exemption.
reset({archiveDays=1})
S.db.notes["Name 1"]="Keep history"
M.Update({player(1),player(2)})
advance(2*86400)
M.Update({player(1),player(2)})
check(#M.Timeline("Name 1")==1 and #M.Timeline("Name 2")==0,"age protections apply to individual events")
check(M.db.people["Name 1"].encounters==1 and M.db.people["Name 2"].encounters==1,"continuous visibility does not fabricate a return")
M.Update({{name="Name 1",active=false,remaining=60}})
advance(120)
M.Update({player(1),player(2)})
check(M.db.people["Name 1"].encounters==2 and M.db.people["Name 2"].encounters==2,"both stale and missing transitions restart after a real gap")

print("PASS archive performance: "..checks.." assertions")
