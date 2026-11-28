local _,S=...
local L=S.L or function(text) return text end
-- Read-only projection of retained history. Coordinates belong to the observer
-- at capture time; they never locate an opponent in the current world.
local H={PIN_LIMIT=64,captureStatus="waiting",captures=0}
S.MapHistory=H
local function object(value) value=S.Public(value);return type(value)=="table" and value or nil end
local function field(t,key)
    t=object(t);if not t then return nil end
    local ok,value=pcall(rawget,t,key)
    return ok and S.Public(value) or nil
end
local function integer(value,min,max)
    value=S.Number(value)
    return value and value>=min and value<=max and value==math.floor(value) and value or nil
end
local function epoch(value) return integer(value,946684800,4102444800) end
local function entries(raw)
    local keys,result={},{};raw=object(raw) or {}
    for key in pairs(raw) do if integer(key,1,2147483647) then keys[#keys+1]=key end end
    table.sort(keys)
    for _,key in ipairs(keys) do result[#result+1]=field(raw,key) end
    return result
end
function H.Position(raw)
    local id=integer(field(raw,"mapID"),1,2147483647)
    local x,y=S.Number(field(raw,"mapX")),S.Number(field(raw,"mapY"))
    if not id or not x or not y or x<0 or x>1 or y<0 or y>1 then return nil end
    return {mapID=id,mapX=x,mapY=y}
end
function H.Capture()
    local api=object(C_Map)
    if not api or type(field(api,"GetBestMapForUnit"))~="function" or type(field(api,"GetPlayerMapPosition"))~="function" then
        H.captureStatus="unavailable";return nil
    end
    local mapID=integer(S.Read(field(api,"GetBestMapForUnit"),"player"),1,2147483647)
    if not mapID then H.captureStatus="unknown_map";return nil end
    local position=object(S.Read(field(api,"GetPlayerMapPosition"),mapID,"player"))
    if not position then H.captureStatus="unknown_position";return nil end
    local getter
    -- Vector2D methods may live in a metatable. Resolve it under pcall, and do
    -- not index a secret vector or calculate with secret components.
    local ok,value=pcall(function() return position.GetXY end)
    if ok then getter=S.Public(value) end
    local x,y=S.Read(getter,position)
    if x==nil or y==nil then x,y=field(position,"x"),field(position,"y") end
    local result=H.Position({mapID=mapID,mapX=x,mapY=y})
    H.captureStatus=result and "available" or "unknown_position"
    if result then H.captures=H.captures+1 end
    return result
end
function H.Status()
    -- Diagnostics never probe client APIs or materialize an archive.
    return {capture=H.captureStatus,captures=H.captures,pinLimit=H.PIN_LIMIT}
end
local function civil(at)
    local t=object(S.Read(date,"*t",at))
    local y=integer(field(t,"year"),1970,2200)
    local m=integer(field(t,"month"),1,12)
    local d=integer(field(t,"day"),1,31)
    if not y or not m or not d then return nil end
    local leap=y%4==0 and (y%100~=0 or y%400==0)
    local days={31,leap and 29 or 28,31,30,31,30,31,31,30,31,30,31}
    if d>days[m] then return nil end
    local previous=y-1
    local ordinal=previous*365+math.floor(previous/4)-math.floor(previous/100)+math.floor(previous/400)+d
    for month=1,m-1 do ordinal=ordinal+days[month] end
    return ordinal
end
local function clean(value,length)
    value=S.Text(value);return value and S.CleanText(value,length) or nil
end
local function newest(a,b)
    if (a.at or 0)~=(b.at or 0) then return (a.at or 0)>(b.at or 0) end
    if a.name~=b.name then return a.name<b.name end
    return a.id<b.id
end
function H.Build(options)
    options=object(options) or {}
    local period=field(options,"period")
    if period~="all" and period~="today" and period~="7d" and period~="30d" then period="7d" end
    local kind=field(options,"kind")
    if kind~="encounter" and kind~="death" then kind="all" end
    local now=epoch(field(options,"now")) or epoch(S.Read(GetServerTime)) or epoch(S.Read(time))
    local result={records={},maps={},total=0,located=0,unlocated=0,excludedFuture=0,invalid=0,now=now,period=period,kind=kind}
    local today=now and civil(now)
    local span=period=="today" and 1 or period=="7d" and 7 or 30
    local used,maps={},{}
    local function add(raw,name,eventKind,id)
        raw=object(raw)
        if not raw or not S.ValidName(name) then result.invalid=result.invalid+1;return end
        local at=epoch(field(raw,"at"))
        if at and now and at>now then result.excludedFuture=result.excludedFuture+1;return end
        if period~="all" then
            local day=at and civil(at)
            if not today or not day or day>today or day<today-span+1 then return end
        end
        if used[id] then return end;used[id]=true
        local zone,subZone=S.LocationParts(field(raw,"zone"),field(raw,"subZone"))
        local record={id=id,name=name,kind=eventKind,at=at,zone=zone,subZone=subZone,
            victimName=eventKind=="death" and clean(field(raw,"victimName"),64) or nil,
            victimGUID=eventKind=="death" and clean(field(raw,"victimGUID"),128) or nil,
            source=eventKind=="death" and clean(field(raw,"source"),32) or nil}
        local position=H.Position(raw)
        if position then
            record.mapID=position.mapID;record.mapX=position.mapX;record.mapY=position.mapY
            result.located=result.located+1
            local map=maps[position.mapID]
            if not map then
                local api=object(C_Map)
                local info=object(S.Read(field(api,"GetMapInfo"),position.mapID))
                map={id=position.mapID,name=clean(field(info,"name"),100) or zone or ("#"..position.mapID),count=0}
                maps[position.mapID]=map;result.maps[#result.maps+1]=map
            end
            map.count=map.count+1
        else result.unlocated=result.unlocated+1 end
        result.total=result.total+1;result.records[#result.records+1]=record
    end
    local preferences=object(S.db) or {}
    local memory=S.Memory and object(S.Memory.db or S.Memory.data) or object(field(preferences,"memory"))
    if kind~="death" then
        for index,event in ipairs(entries(field(memory,"events"))) do
            if field(event,"kind")=="encounter" then
                local name=S.Text(field(event,"name"))
                -- Sequence is stable for normal archives. A content suffix also
                -- keeps repaired equal sequence numbers from merging people.
                local seq=integer(field(event,"seq"),0,2147483647)
                local id="encounter:"..(seq or index)..":"..(name or "")..":"..(epoch(field(event,"at")) or "?")
                add(event,name,"encounter",id)
            end
        end
    end
    if kind~="encounter" then
        local people=object(field(object(field(preferences,"relations")),"people")) or {}
        for name,person in pairs(people) do
            name=S.Text(name)
            for _,event in ipairs(entries(field(person,"deaths"))) do
                local id=clean(field(event,"id"),160)
                local source=field(event,"source")
                local victim=S.Text(field(event,"victimGUID"))
                if id and victim and victim:match("^Player%-%w[%w%-]*$") and (source=="death_recap" or source=="party_kill") then
                    add(event,name,"death","death:"..id)
                else result.invalid=result.invalid+1 end
            end
        end
    end
    table.sort(result.records,newest)
    table.sort(result.maps,function(a,b)
        if a.count~=b.count then return a.count>b.count end
        if a.name~=b.name then return a.name<b.name end
        return a.id<b.id
    end)
    return result
end
function H.Cluster(records,mapID,limit)
    local result={pins={},total=0,shown=0}
    mapID=integer(mapID,1,2147483647)
    if not mapID then return result end
    limit=integer(limit,1,128) or H.PIN_LIMIT
    local side=math.max(1,math.floor(math.sqrt(limit)))
    local groups,eligible={},{}
    for _,record in ipairs(entries(records)) do
        local p=H.Position(record)
        if p and p.mapID==mapID then eligible[#eligible+1]=record end
    end
    table.sort(eligible,newest)
    for _,record in ipairs(eligible) do
        local col=math.min(side-1,math.floor(record.mapX*side))
        local row=math.min(side-1,math.floor(record.mapY*side))
        local key=row*side+col
        local pin=groups[key]
        if not pin then
            -- Pin stands at a real captured point, not an invented midpoint.
            pin={x=record.mapX,y=record.mapY,count=0,records={},kind=record.kind}
            groups[key]=pin;result.pins[#result.pins+1]=pin
        end
        pin.count=pin.count+1;pin.records[#pin.records+1]=record
        if pin.kind~=record.kind then pin.kind="mixed" end
        result.total=result.total+1
    end
    result.shown=#result.pins
    return result
end
