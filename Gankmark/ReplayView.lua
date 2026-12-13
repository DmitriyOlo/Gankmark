-- Build a detached, seekable view on request. The live scan never sorts a
-- replay, opens a frame, reads the archive or waits for the viewer.
local _,S=...
local L=S.L
local V={}
S.ReplayView=V
S.RegisterLocale({
    ["Лис Медный"]="Copper Fox",
    ["Ива Белая"]="White Willow",
    ["В цели и ближе"]="Targeted and closer",
    ["Игрок с меткой"]="Marked player",
})

local reasons={
    target="Выбрал тебя целью",near="Сократилась дистанция",closing="В цели и ближе",
    stealth="Замечена скрытность",["return"]="Повторная встреча",watch="Игрок с меткой",new="Встреча",
}
local weights={stealth=6,closing=5,target=4,near=3,watch=2,["return"]=2,new=1}
local function example()
    -- This example illustrates Important only. The first sighting of the
    -- stranger is observable well before a targeting alert is delivered.
    local rogue,hunter,mage=L("Ворон Тихий"),L("Лис Медный"),L("Ива Белая")
    local data={at=30,dead=true,name=rogue,guid="example-1",zone=L("Тернистая долина"),frames={},alerts={}}
    for i=1,61 do
        local rows={}
        local function add(name,id,class,yards,target)
            rows[#rows+1]={name=name,guid="example-"..id,class=class,targetsMe=target,
                range=string.format(L("%.0f ярд"),yards)}
        end
        if i>=23 and (i<=50 or i>=57) then
            local yards=i<37 and 44-(i-23) or i<45 and 30-(i-37)*1.3 or i<51 and 18-(i-45)*2 or 5
            add(rogue,1,"ROGUE",yards,i>=37)
        end
        if i>=31 and i<60 then add(hunter,2,"HUNTER",math.max(24,47-(i-31)),i>=47 and i<=56) end
        if i>=6 and i<=39 then add(mage,3,"MAGE",22+math.abs(i-18),false) end
        data.frames[i]={at=(i-1)/2,rows=rows}
    end
    local function alert(i,name,id,kind)
        data.alerts[#data.alerts+1]={at=(i-1)/2,name=name,guid="example-"..id,kind=kind}
    end
    alert(37,rogue,1,"target")
    alert(45,rogue,1,"closing")
    alert(47,hunter,2,"target")
    alert(51,rogue,1,"stealth")
    alert(57,rogue,1,"target")
    return data
end

local function precedes(a,b)
    if a.rank~=b.rank then return a.rank>b.rank end
    if a.last~=b.last then return a.last>b.last end
    if a.name~=b.name then return a.name<b.name end
    return a.order<b.order
end
local function project(d,mode)
    local result={mode=mode,id=d.id,dead=d.dead==true,killer=d.name,at=d.wall,zone=S.LocationText(d.zone,d.subZone),
        truncated=d.alertsTruncated==true,tracks={},events={},start=1}
    local byIdentity,keys={},{}
    local function index(at)
        if at and at<=d.at and at>=d.at-30 then
            -- Same bins as the recorder. Rounding relative time instead
            -- would occasionally collapse two successive samples into one.
            return 61-math.floor(d.at*2)+math.floor(at*2)
        end
    end
    local function track(row,i)
        -- A public name without a GUID is useful in isolation. Never merge
        -- it into an identified character or credit it with a killing blow.
        local key=row.name.."\0"..(row.guid or "")
        local t=byIdentity[key]
        if not t then
            local confirmed=d.dead and d.guid~=nil and row.guid==d.guid and row.name==d.name or false
            t={name=row.name,confirmed=confirmed,slots={},rank=confirmed and 100 or 0,
                last=i,order=#result.tracks+1}
            byIdentity[key]=t
            result.tracks[t.order]=t
        end
        t.last=math.max(t.last,i)
        return t
    end
    for _,frame in ipairs(d.frames) do
        local i=index(frame.at)
        if i then
            if frame.truncated then result.truncated=true end
            for _,r in ipairs(frame.rows) do
                local t=track(r,i)
                t.class=t.class or r.class
                local range=r.range
                if range and range:match("^%d+%-%d+$") then range=range..L(" ярд") end
                if range and S.LocaleCode()=="ruRU" then range=range:gsub(" ярд$"," ярд.") end
                local aimed=r.targetsMe==true
                t.slots[i]={visible=true,targetsMe=aimed,range=range,killer=r.killer,watched=r.watched}
                t.rank=math.max(t.rank,aimed and 8 or r.killer and 3 or r.watched and 2 or 1)
            end
        end
    end
    for _,a in ipairs(d.alerts) do
        local i=index(a.at)
        if i and weights[a.kind] then
            local t=track(a,i)
            local s=t.slots[i] or {visible=false,targetsMe=false}
            -- Alert-only bins are possible (for example a public cast just
            -- after a plate disappears). Do not fill the gap with a player.
            if not s.alert or weights[a.kind]>weights[s.kind] then
                s.alert,s.kind,s.reason=true,a.kind,L(reasons[a.kind])
            end
            t.slots[i]=s
            t.rank=math.max(t.rank,4)
        end
    end
    table.sort(result.tracks,precedes)
    for _,t in ipairs(result.tracks) do
        local previous
        for i=1,61 do
            local s=t.slots[i]
            if s then
                if s.alert or (s.visible and (not previous or not previous.visible or previous.targetsMe~=s.targetsMe)) then
                    keys[i]=true
                end
                if t.confirmed then
                    if s.visible then result.firstSeen=result.firstSeen or i end
                    if s.targetsMe then result.firstTarget=result.firstTarget or i end
                    if s.alert and not d.alertsTruncated then result.firstAlert=result.firstAlert or i end
                end
            end
            previous=s
        end
    end
    if result.dead then keys[61]=true end
    for i=1,61 do if keys[i] then result.events[#result.events+1]=i end end
    result.start=result.events[1] or 1
    return result
end

function V:Build(mode)
    if mode=="demo" then return project(example(),mode) end
    -- Snapshot validates the owner/clock and clears stale private data before
    -- access to the frozen death, even for an explicit death request.
    local live=S.Replay:Snapshot()
    if mode=="clip" then return project(S.Replay.clip or {frames={},alerts={}},mode) end
    local death=S.Replay.death
    if mode~="live" and mode~="death" then mode=death and "death" or "live" end
    if mode=="death" then
        return project(death or {frames={},alerts={}},mode)
    end
    live.wall=S.Memory.WallNow()
    return project(live,"live")
end
