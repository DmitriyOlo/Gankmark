local _,S=...
local L=S.L or function(text) return text end
local A={}
S.Statistics=A

-- This is a view of retained encounter records, never a second saved database.
-- Profile counters can outlive evicted events and profile levels can be newer
-- than a selected period. Neither is used to reconstruct historical counts.
local classDefinitions={
    {"WARRIOR","Воин"},{"PALADIN","Паладин"},{"HUNTER","Охотник"},
    {"ROGUE","Разбойник"},{"PRIEST","Жрец"},{"SHAMAN","Шаман"},
    {"MAGE","Маг"},{"WARLOCK","Чернокнижник"},{"DRUID","Друид"},
}
local classNames={};for _,entry in ipairs(classDefinitions) do classNames[entry[1]]=entry[2] end
local levelDefinitions={
    {"1-9","1–9",1,9},{"10-19","10–19",10,19},{"20-29","20–29",20,29},
    {"30-39","30–39",30,39},{"40-49","40–49",40,49},{"50-59","50–59",50,59},
    {"60","60",60,60},{"61+","61+",61,255},
}
local periodLabels={all="Весь архив",today="Сегодня",["7d"]="7 дней",["30d"]="30 дней"}
local function object(value) value=S.Public(value);return type(value)=="table" and value or nil end
local function field(t,key) return t and S.Public(t[key]) or nil end
local function epoch(value)
    value=S.Number(value)
    return value and value>=946684800 and value<=4102444800 and math.floor(value) or nil
end
local function integer(value,low,high)
    value=S.Number(value)
    return value and value>=low and value<=high and value==math.floor(value) and value or nil
end
local function entries(array)
    array=object(array) or {}
    local keys,out={},{}
    for key in pairs(array) do if integer(key,1,2147483647) then keys[#keys+1]=key end end
    table.sort(keys)
    for _,key in ipairs(keys) do out[#out+1]=array[key] end
    return out
end
local function leap(year) return year%4==0 and (year%100~=0 or year%400==0) end
local monthDays={31,28,31,30,31,30,31,31,30,31,30,31}
local function daysInMonth(year,month) return month==2 and leap(year) and 29 or monthDays[month] end
local function civil(at)
    if not at then return end
    local t=object(S.Read(date,"*t",at))
    local year=t and integer(field(t,"year"),1970,2200)
    local month=t and integer(field(t,"month"),1,12)
    local day=t and integer(field(t,"day"),1,31)
    if not year or not month or not day or day>daysInMonth(year,month) then return end
    -- Gregorian day numbers compare local calendar dates across DST changes;
    -- no assumption that a local day lasts exactly 86,400 seconds is needed.
    local previous=year-1
    local ordinal=previous*365+math.floor(previous/4)-math.floor(previous/100)+math.floor(previous/400)+day
    for m=1,month-1 do ordinal=ordinal+daysInMonth(year,m) end
    return {year=year,month=month,day=day,ordinal=ordinal,hour=integer(field(t,"hour"),0,23)}
end
local function dateKey(t) return string.format("%04d-%02d-%02d",t.year,t.month,t.day) end
local function previousDay(t)
    local year,month,day=t.year,t.month,t.day-1
    if day==0 then month=month-1;if month==0 then month=12;year=year-1 end;day=daysInMonth(year,month) end
    return {year=year,month=month,day=day,ordinal=t.ordinal-1}
end
local function recent(a,b)
    if not b then return true end
    if (a.at or 0)~=(b.at or 0) then return (a.at or 0)>(b.at or 0) end
    if a.seq~=b.seq then return a.seq>b.seq end
    -- A repaired archive can have equal or absent sequence numbers. Break
    -- ties by content so iteration order never changes the shown distribution.
    if (a.class or "")~=(b.class or "") then return (a.class or "")<(b.class or "") end
    if (a.level or 0)~=(b.level or 0) then return (a.level or 0)>(b.level or 0) end
    if (a.zone or "")~=(b.zone or "") then return (a.zone or "")<(b.zone or "") end
    return (a.subZone or "")<(b.subZone or "")
end
local function rank(a,b)
    if a.count~=b.count then return a.count>b.count end
    local left,right=a.name or a.label,b.name or b.label
    if left~=right then return left<right end
    return (a.key or "")<(b.key or "")
end
local function namesFrom(counts)
    local rows,names={},{}
    for name,count in pairs(counts) do rows[#rows+1]={name=name,count=count} end
    table.sort(rows,rank)
    for _,row in ipairs(rows) do names[#names+1]=row.name end
    return names
end
local function newRow(key,label) return {key=key,label=label,count=0,percent=0,names={},nameCounts={}} end
local function finish(row,total)
    row.percent=total>0 and row.count/total*100 or 0
    row.names=namesFrom(row.nameCounts)
    -- For a zone this is the frequency in that zone, not the person's total
    -- across the selected period. Keep the denominator available to drawers.
    row.encountersByName=row.nameCounts;row.nameCounts=nil
end
local function archiveSource(data)
    if data~=nil then return object(data) or {} end
    return object(S.Memory and S.Memory.db) or {}
end
local function currentTime(now)
    if now~=nil then return epoch(now) end
    return epoch(S.Read(S.Memory and S.Memory.WallNow))
end

function A.Build(period,data,now)
    period=periodLabels[period] and period or "all"
    data=archiveSource(data);now=currentTime(now)
    local today=civil(now)
    local limits=S.GetStorageLimits(S.db)
    local out={period=period,periodLabel=L(periodLabels[period]),now=now,clockAvailable=today~=nil,
        summary={encounters=0,players=0,repeatPlayers=0,repeatEncounters=0,repeatPercent=0,zones=0,subzones=0,activeDays=0,knownLevels=0,undated=0},
        classes={},levels={},zones={},subzones={},days={},hours={},people={},
        coverage={archivePeople=0,archiveEvents=0,undated=0,future=0,invalid=0,duplicates=0,ignored=0,
            unknownClass=0,unknownLevel=0,unknownZone=0,unknownSubZone=0,maxEvents=limits.events,
            maxPeople=limits.people,ttlDays=limits.days,limitedArchive=limits.people>0 or limits.events>0 or limits.days>0,
            rememberJournal=not S.db or S.db.rememberJournal~=false}}
    local summary,coverage=out.summary,out.coverage
    local rawPeople=object(field(data,"people")) or {}
    for name,p in pairs(rawPeople) do if S.ValidName(name) and object(p) then coverage.archivePeople=coverage.archivePeople+1 end end
    local span=period=="today" and 1 or period=="7d" and 7 or period=="30d" and 30 or nil
    local dayRows={}
    if today then
        local day=today
        for i=14,1,-1 do
            local row={key=dateKey(day),label=string.format("%02d.%02d",day.day,day.month),count=0,players=0,names={},nameCounts={},
                inPeriod=not span or day.ordinal>=today.ordinal-span+1}
            out.days[i]=row;dayRows[day.ordinal]=row;day=previousDay(day)
        end
    end
    for hour=0,23 do
        out.hours[hour+1]={key=hour,label=string.format("%02d",hour),count=0,nameCounts={}}
    end
    local minimumDay=today and span and today.ordinal-span+1 or nil
    local selected,seenSequences={},{}
    for _,raw in ipairs(entries(field(data,"events"))) do
        coverage.archiveEvents=coverage.archiveEvents+1
        local e=object(raw)
        if not e then coverage.invalid=coverage.invalid+1
        elseif field(e,"kind")~="encounter" then coverage.ignored=coverage.ignored+1
        else
            local name=S.Text(field(e,"name"))
            if not name or not S.ValidName(name) or field(e,"demo")==true then coverage.invalid=coverage.invalid+1
            else
                local at=epoch(field(e,"at"));local seq=integer(field(e,"seq"),1,2147483647)
                -- A positive sequence identifies one archived event for a
                -- name. Legacy seq=0 entries remain separate observations.
                local id=seq and name.."\0"..seq or nil
                local zone,subZone=S.LocationParts(field(e,"zone"),field(e,"subZone"))
                local event={name=name,at=at,seq=seq or 0,zone=zone,subZone=subZone,
                    class=classNames[S.Text(field(e,"class"))] and field(e,"class") or nil,
                    level=integer(field(e,"level"),1,255)}
                -- A clock-skewed copy cannot displace an eligible event.
                if at and now and at>now then
                    coverage.future=coverage.future+1
                    coverage.nextFutureAt=math.min(coverage.nextFutureAt or at,at)
                elseif id and seenSequences[id] then
                    coverage.duplicates=coverage.duplicates+1
                    if recent(event,seenSequences[id]) then seenSequences[id]=event end
                elseif id then seenSequences[id]=event
                else selected[#selected+1]=event end
            end
        end
    end
    for _,event in pairs(seenSequences) do selected[#selected+1]=event end
    local people,zoneRows,subzoneRows,activeDays={},{},{},{}
    for _,event in ipairs(selected) do
        local at=event.at;local day=civil(at)
        if not at then coverage.undated=coverage.undated+1 end
        if period=="all" or (minimumDay and day and day.ordinal>=minimumDay and day.ordinal<=today.ordinal) then
            summary.encounters=summary.encounters+1
            if not at then summary.undated=summary.undated+1 end
            if at then
                coverage.oldestAt=math.min(coverage.oldestAt or at,at)
                coverage.newestAt=math.max(coverage.newestAt or at,at)
            end
            local p=people[event.name]
            if not p then p={name=event.name,count=0};people[event.name]=p;summary.players=summary.players+1 end
            p.count=p.count+1
            if at then p.lastAt=math.max(p.lastAt or at,at);p.firstAt=math.min(p.firstAt or at,at) end
            if event.class and recent(event,p.classEvent) then p.class=event.class;p.classEvent=event end
            if event.level and recent(event,p.levelEvent) then p.level=event.level;p.levelEvent=event end
            local zoneKey=event.zone and "zone:"..event.zone or "unknown"
            local zone=zoneRows[zoneKey]
            if not zone then
                zone=newRow(zoneKey,event.zone or L("Локация неизвестна"))
                zone.unknown=not event.zone;zone.players=0;zoneRows[zoneKey]=zone
            end
            zone.count=zone.count+1
            if not zone.nameCounts[event.name] then zone.players=zone.players+1 end
            zone.nameCounts[event.name]=(zone.nameCounts[event.name] or 0)+1
            if not event.zone then coverage.unknownZone=coverage.unknownZone+1 end
            -- Length-prefixed parts keep identical subzone names in different
            -- parent zones separate; missing values have their own typed key.
            local parent,sub=event.zone or "",event.subZone or ""
            local subKey="subzone:"..#parent..":"..parent..":"..#sub..":"..sub
            local subzone=subzoneRows[subKey]
            if not subzone then
                local label=event.subZone and S.LocationText(event.zone,event.subZone)
                    or (event.zone and event.zone.." / "..L("Подзона не записана") or L("Локация неизвестна"))
                subzone=newRow(subKey,label);subzone.zone=event.zone;subzone.subZone=event.subZone
                subzone.unknown=not event.subZone;subzone.players=0;subzoneRows[subKey]=subzone
            end
            subzone.count=subzone.count+1
            if not subzone.nameCounts[event.name] then subzone.players=subzone.players+1 end
            subzone.nameCounts[event.name]=(subzone.nameCounts[event.name] or 0)+1
            if not event.subZone then coverage.unknownSubZone=coverage.unknownSubZone+1 end
            if day then
                activeDays[day.ordinal]=true
                local row=dayRows[day.ordinal]
                if row then row.count=row.count+1;row.nameCounts[event.name]=(row.nameCounts[event.name] or 0)+1 end
                if day.hour then
                    local hour=out.hours[day.hour+1]
                    hour.count=hour.count+1
                    hour.nameCounts[event.name]=(hour.nameCounts[event.name] or 0)+1
                end
            end
        end
    end
    local classRows,levelRows={},{}
    for _,entry in ipairs(classDefinitions) do local row=newRow(entry[1],L(entry[2]));out.classes[#out.classes+1]=row;classRows[entry[1]]=row end
    local unknownClass=newRow("UNKNOWN",L("Класс неизвестен"));out.classes[#out.classes+1]=unknownClass;classRows.UNKNOWN=unknownClass
    for _,entry in ipairs(levelDefinitions) do local row=newRow(entry[1],entry[2]);out.levels[#out.levels+1]=row;levelRows[entry[1]]=row end
    local unknownLevel=newRow("UNKNOWN",L("Уровень неизвестен"));out.levels[#out.levels+1]=unknownLevel;levelRows.UNKNOWN=unknownLevel
    local levelValues,levelSum={},0
    for _,p in pairs(people) do
        if p.count>1 then summary.repeatPlayers=summary.repeatPlayers+1;summary.repeatEncounters=summary.repeatEncounters+p.count-1 end
        local class=classRows[p.class or "UNKNOWN"];class.count=class.count+1;class.nameCounts[p.name]=p.count
        local level=unknownLevel
        if p.level then
            for _,entry in ipairs(levelDefinitions) do if p.level>=entry[3] and p.level<=entry[4] then level=levelRows[entry[1]];break end end
            levelValues[#levelValues+1]=p.level;levelSum=levelSum+p.level
        end
        level.count=level.count+1;level.nameCounts[p.name]=p.count
        p.classEvent=nil;p.levelEvent=nil;out.people[#out.people+1]=p
    end
    table.sort(out.people,rank)
    table.sort(levelValues)
    summary.knownLevels=#levelValues
    if #levelValues>0 then
        summary.averageLevel=levelSum/#levelValues;summary.minLevel=levelValues[1];summary.maxLevel=levelValues[#levelValues]
        summary.medianLevel=(levelValues[math.floor((#levelValues+1)/2)]+levelValues[math.floor((#levelValues+2)/2)])/2
    end
    summary.repeatPercent=summary.players>0 and summary.repeatPlayers/summary.players*100 or 0
    for _ in pairs(activeDays) do summary.activeDays=summary.activeDays+1 end
    coverage.unknownClass=unknownClass.count;coverage.unknownLevel=unknownLevel.count
    for _,row in ipairs(out.classes) do finish(row,summary.players) end
    table.sort(out.classes,function(a,b)
        if (a.key=="UNKNOWN")~=(b.key=="UNKNOWN") then return b.key=="UNKNOWN" end
        return rank(a,b)
    end)
    for _,row in ipairs(out.levels) do finish(row,summary.players) end
    for _,row in pairs(zoneRows) do
        finish(row,summary.encounters);out.zones[#out.zones+1]=row
        if not row.unknown then summary.zones=summary.zones+1 end
    end
    table.sort(out.zones,function(a,b)
        if a.unknown~=b.unknown then return not a.unknown end
        return rank(a,b)
    end)
    for _,row in pairs(subzoneRows) do
        finish(row,summary.encounters);out.subzones[#out.subzones+1]=row
        if not row.unknown then summary.subzones=summary.subzones+1 end
    end
    table.sort(out.subzones,function(a,b)
        if a.unknown~=b.unknown then return not a.unknown end
        return rank(a,b)
    end)
    for _,buckets in ipairs({out.days,out.hours}) do
        for _,row in ipairs(buckets) do
            finish(row,summary.encounters)
            row.players=#row.names
        end
    end
    coverage.atCapacity=(coverage.maxPeople>0 and coverage.archivePeople>=coverage.maxPeople)
        or (coverage.maxEvents>0 and coverage.archiveEvents>=coverage.maxEvents)
    return out
end

function A.Analyze(data,period,now) return A.Build(period,data,now) end

function A.Get(period)
    period=periodLabels[period] and period or "all"
    local data=archiveSource();local now=currentTime();local day=civil(now)
    local revision=S.Memory and S.Memory.revision or 0
    local remember=not S.db or S.db.rememberJournal~=false
    local limits=S.GetStorageLimits(S.db)
    local storageKey=limits.people..":"..limits.events..":"..limits.days
    local cache=A.cache
    if cache and cache.source==data and cache.revision==revision and cache.period==period and cache.locale==(S.Locale and S.Locale.active)
        and cache.day==(day and day.ordinal) and cache.remember==remember and cache.storageKey==storageKey
        and (cache.now~=nil)==(now~=nil) and (not now or now>=cache.now)
        and (not cache.nextFutureAt or (now and now<cache.nextFutureAt)) then return cache.result end
    local result=A.Build(period,data,now or false)
    A.cache={source=data,revision=revision,period=period,locale=S.Locale and S.Locale.active,day=day and day.ordinal,remember=remember,now=now,
        nextFutureAt=result.coverage.nextFutureAt,result=result,storageKey=storageKey}
    return result
end

function A.ClearCache() A.cache=nil end
