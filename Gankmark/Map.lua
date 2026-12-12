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
    if ok then return S.Public(value) end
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
local function fold(value)
    local fn=S.Features and S.Features.Fold or string.lower
    return fn(value or "")
end
local function locationKey(zone,subZone)
    -- The separator cannot occur in sanitized location labels. A subzone is
    -- scoped by its complete zone pair, never matched by its name alone.
    return (zone or "").."\031"..(subZone or "")
end
-- Only arrays built from validated, sorted projections can use this path.
-- A weak key cannot keep a closed archive or a previous filter alive.
local projected=setmetatable({},{__mode="k"})
local function summarize(records,dense,trusted)
    local result={records={},count=0,total=0,players=0,located=0,unlocated=0,encounters=0,deaths=0}
    local names={}
    if trusted then projected[records]=true;result.records=records end
    for _,record in ipairs(dense and records or entries(records)) do
        local name=trusted and record.name or S.Text(field(record,"name"));local kind=trusted and record.kind or field(record,"kind")
        if trusted or (S.ValidName(name) and (kind=="encounter" or kind=="death")) then
            if not trusted then result.records[#result.records+1]=record end
            result.count=result.count+1
            if not names[name] then names[name]=true;result.players=result.players+1 end
            if kind=="death" then result.deaths=result.deaths+1 else result.encounters=result.encounters+1 end
            if (trusted and record.mapID) or (not trusted and H.Position(record)) then result.located=result.located+1 else result.unlocated=result.unlocated+1 end
            local at=trusted and record.at or (not trusted and epoch(field(record,"at")))
            if at then result.firstAt=math.min(result.firstAt or at,at);result.lastAt=math.max(result.lastAt or at,at) end
        end
    end
    result.total=result.count
    return result
end
function H.Summary(records) return summarize(records,false) end
function H.Select(data,options)
    data=object(data) or {};options=object(options) or {}
    local requestedMap=field(options,"mapID")
    local mapID=integer(requestedMap,1,2147483647)
    local groupKey=S.Text(field(options,"groupKey"))
    local query=fold(clean(field(options,"search"),96) or ""):gsub("%s+"," "):match("^%s*(.-)%s*$")
    local records={}
    local candidates=field(data,"records")
    -- Build exposes bounded-scope indexes of the same read-only records. A
    -- query inside one location need not rescan the entire retained archive.
    if requestedMap==false and groupKey and object(field(data,"unlocatedGroups")) then
        candidates={}
        for _,group in ipairs(entries(field(data,"unlocatedGroups"))) do
            if field(group,"key")==groupKey then candidates=field(group,"records");break end
        end
    elseif requestedMap==false and object(field(data,"unlocatedRecords")) then candidates=field(data,"unlocatedRecords")
    elseif mapID and object(field(data,"maps")) then
        candidates={}
        for _,map in ipairs(entries(field(data,"maps"))) do
            if field(map,"id")==mapID then candidates=field(map,"records");break end
        end
    end
    if projected[candidates] then
        for _,r in ipairs(candidates) do
            if (requestedMap==nil or (requestedMap==false and not r.mapID) or (mapID and r.mapID==mapID))
                and (not groupKey or groupKey==r.groupKey) and (query=="" or r.searchText:find(query,1,true)) then
                records[#records+1]=r
            end
        end
        return summarize(records,true,true)
    end
    -- This only selects already captured read-model records. A zone label
    -- never assigns a map ID or coordinates to a legacy event.
    for _,record in ipairs(entries(candidates)) do
        local position=H.Position(record)
        local accepted=(requestedMap==nil) or (requestedMap==false and not position)
            or (mapID and position and position.mapID==mapID)
        if accepted and groupKey then accepted=field(record,"groupKey")==groupKey end
        if accepted and query~="" then
            local search=S.Text(field(record,"searchText")) or fold(table.concat({S.Text(field(record,"name")) or "",
                S.Text(field(record,"zone")) or "",S.Text(field(record,"subZone")) or "",S.Text(field(record,"victimName")) or ""}," "))
            accepted=search:find(query,1,true)~=nil
        end
        if accepted then records[#records+1]=record end
    end
    return summarize(records,true)
end
function H.Build(options)
    options=object(options) or {}
    local period=field(options,"period")
    if period~="all" and period~="today" and period~="7d" and period~="30d" then period="7d" end
    local kind=field(options,"kind")
    if kind~="encounter" and kind~="death" then kind="all" end
    local now=epoch(field(options,"now")) or epoch(S.Read(GetServerTime)) or epoch(S.Read(time))
    local result={records={},maps={},unlocatedGroups={},unlocatedRecords={},total=0,located=0,unlocated=0,excludedFuture=0,invalid=0,now=now,period=period,kind=kind}
    local today=now and civil(now);result.clockAvailable=today~=nil
    local span=period=="today" and 1 or period=="7d" and 7 or 30
    local used,maps={},{}
    local function add(raw,name,eventKind,id)
        raw=object(raw)
        if not raw or not S.ValidName(name) or field(raw,"demo")==true then result.invalid=result.invalid+1;return end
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
        record.groupKey=locationKey(zone,subZone)
        record.searchText=fold(table.concat({name,zone or "",subZone or "",record.victimName or ""}," ")):gsub("%s+"," ")
        local position=H.Position(raw)
        if position then
            record.mapID=position.mapID;record.mapX=position.mapX;record.mapY=position.mapY
            result.located=result.located+1
            local map=maps[position.mapID]
            if not map then
                local api=object(C_Map)
                local info=object(S.Read(field(api,"GetMapInfo"),position.mapID))
                map={id=position.mapID,name=clean(field(info,"name"),100) or zone or ("#"..position.mapID),count=0,records={}}
                maps[position.mapID]=map;result.maps[#result.maps+1]=map
            end
            map.count=map.count+1
        else result.unlocated=result.unlocated+1 end
        result.total=result.total+1;result.records[#result.records+1]=record
    end
    local preferences=object(S.db) or {}
    local memory=S.Memory and object(S.Memory.db or S.Memory.data) or object(field(preferences,"memory"))
    if kind~="death" then
        -- Use the same event identity as the atlas. Older archives without
        -- a positive sequence can contain distinct visits in the same second.
        local preferred,order={},{}
        for index,event in ipairs(entries(field(memory,"events"))) do
            if field(event,"kind")=="encounter" then
                local name=S.Text(field(event,"name"))
                local seq=integer(field(event,"seq"),1,2147483647)
                local at=epoch(field(event,"at"))
                if not seq or not name or field(event,"demo")==true or (at and now and at>now) then
                    add(event,name,"encounter","legacy:"..index..":"..(name or "")..":"..(at or "?"))
                else
                    local key="encounter:"..seq..":"..name
                    if not preferred[key] then order[#order+1]=key end
                    if not preferred[key] or (at or 0)>(preferred[key].at or 0) then
                        preferred[key]={event=event,name=name,at=at}
                    end
                end
            end
        end
        for _,key in ipairs(order) do
            local entry=preferred[key]
            add(entry.event,entry.name,"encounter",key..":"..(entry.at or "?"))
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
    local groups={}
    for _,record in ipairs(result.records) do
        if record.mapID then
            local map=maps[record.mapID];map.records[#map.records+1]=record
        else
            result.unlocatedRecords[#result.unlocatedRecords+1]=record
            local group=groups[record.groupKey]
            if not group then
                group={key=record.groupKey,zone=record.zone,subZone=record.subZone,
                    name=S.LocationText(record.zone,record.subZone) or L("Локация неизвестна"),records={}}
                groups[record.groupKey]=group;result.unlocatedGroups[#result.unlocatedGroups+1]=group
            end
            group.records[#group.records+1]=record
        end
    end
    projected[result.unlocatedRecords]=true
    local summary=summarize(result.records,true,true)
    result.totalPlayers=summary.players;result.encounters=summary.encounters;result.deaths=summary.deaths
    for _,map in ipairs(result.maps) do
        local totals=summarize(map.records,true,true)
        map.players=totals.players;map.located=totals.located;map.unlocated=totals.unlocated
        map.encounters=totals.encounters;map.deaths=totals.deaths
    end
    for _,group in ipairs(result.unlocatedGroups) do
        local totals=summarize(group.records,true,true)
        group.count=totals.count;group.players=totals.players;group.located=0;group.unlocated=totals.unlocated
        group.encounters=totals.encounters;group.deaths=totals.deaths
    end
    table.sort(result.unlocatedGroups,function(a,b)
        if a.count~=b.count then return a.count>b.count end
        if a.name~=b.name then return a.name<b.name end
        return a.key<b.key
    end)
    table.sort(result.maps,function(a,b)
        if a.count~=b.count then return a.count>b.count end
        if a.name~=b.name then return a.name<b.name end
        return a.id<b.id
    end)
    return result
end
function H.Cluster(records,mapID,limit,width,height)
    local result={pins={},total=0,shown=0,players=0,encounters=0,deaths=0}
    mapID=integer(mapID,1,2147483647)
    if not mapID then return result end
    limit=integer(limit,1,128) or H.PIN_LIMIT
    local side=math.max(1,math.floor(math.sqrt(limit)))
    local groups,eligible={},{}
    local trusted=projected[object(records)]
    if trusted then
        for _,record in ipairs(records) do
            if record.mapID==mapID then eligible[#eligible+1]=record end
        end
    else
        for _,record in ipairs(entries(records)) do
            local p=H.Position(record)
            if p and p.mapID==mapID and S.ValidName(field(record,"name")) and S.Text(field(record,"id"))
                and (field(record,"kind")=="encounter" or field(record,"kind")=="death") then eligible[#eligible+1]=record end
        end
        table.sort(eligible,newest)
    end
    width,height=S.Number(width),S.Number(height)
    local function center(value,size) return math.max(13,math.min(size-13,value*size)) end
    for _,record in ipairs(eligible) do
        local col=math.min(side-1,math.floor(record.mapX*side))
        local row=math.min(side-1,math.floor(record.mapY*side))
        local key=row*side+col
        local pin=groups[key]
        -- Points on opposite sides of a grid line may share a pixel. Test
        -- actual clamped badge positions, keeping the newest real anchor.
        if not pin and width and height and width>0 and height>0 then
            local x,y=center(record.mapX,width),center(record.mapY,height)
            for _,other in ipairs(result.pins) do
                if math.abs(x-center(other.x,width))<28 and math.abs(y-center(other.y,height))<28 then
                    pin=other;groups[key]=pin;break
                end
            end
        end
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
    local summary=summarize(eligible,true,trusted)
    result.players=summary.players;result.encounters=summary.encounters;result.deaths=summary.deaths
    for _,pin in ipairs(result.pins) do
        local totals=summarize(pin.records,true,trusted)
        pin.players=totals.players;pin.encounters=totals.encounters;pin.deaths=totals.deaths
    end
    return result
end
