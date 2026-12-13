local _, S = ...
local L=S.L or function(text) return text end
local F = { journal = {}, cooldown = {}, cooldownGUID = {}, maxJournal = 200, knownKillerGap = 60 }
S.Features = F
local kinds = {new="Обнаружен", ["return"]="Вернулся", target="Выбрал тебя целью", lost="Нет свежих данных", watch="Добавлен в чёрный список", unwatch="Удалён из чёрного списка", attack="Атака по тебе в открытом мире",stealth="Обнаружено применение скрытности"}
function F.Initialize()
    F.journal=S.db.rememberJournal and S.db.journal or {}
    F.cooldown={};F.cooldownGUID={}
end
function F.ClearJournal()
    if S.Replay then S.Replay:Clear() end
    if S.ReplayUI then S.ReplayUI:Hide() end
    F.journal={};S.db.journal=F.journal
    if S.Memory then S.Memory.Clear() end
    if S.Panels then S.Panels.journalDirty=true end
end
function F.SetNote(name,note)
    if not S.ValidName(name) then return false end
    local clean=S.CleanNote(note)
    local value=clean~="" and clean or nil
    if S.db.notes[name]==value then return true end
    S.db.notes[name]=value
    if S.Memory then S.Memory.Mark("note",name) end
    if S.Panels then S.Panels.journalDirty=true end
    return true
end
local caps, lower = {}, "абвгдеёжзийклмнопрстуфхцчшщъыьэюя"
local i=1
for letter in ("АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ"):gmatch("..") do caps[letter]=lower:sub(i,i+1); i=i+2 end
function F.Fold(value)
    return (value or ""):lower():gsub("[\208\209][\128-\191]", caps)
end
function F.IsWatched(r)
    local name=r and S.Text(r.name)
    return name and S.db.watchlist[name]==true or false
end
local deathSources={death_recap="Подтверждённый отчёт о смерти",party_kill="Событие убийства с точной жертвой"}
local function object(value) value=S.Public(value);return type(value)=="table" and value or nil end
local function field(value,key) return value and S.Public(value[key]) or nil end
local function knownDeath(r)
    r=object(r)
    if not r or not S.db or S.db.warnKnownKillers~=true or S.db.enabled==false
        or field(r,"active")~=true or field(r,"demo")==true then return nil end
    local name,id=S.Text(field(r,"name")),S.Text(field(r,"id"))
    if not S.ValidName(name) or not id or id:find("[%c|]")
        or (id:sub(1,5)=="name:" and id~="name:"..name) then return nil end
    local relations=object(S.db.relations)
    local people=object(field(relations,"people"))
    local person=object(field(people,name))
    local victims=object(field(person,"victims"))
    -- Most observed players have no death record. Avoid invoking client
    -- APIs for them on every roster, minimap, range and live-watch update.
    if not victims then return end
    -- The stored victim is an exact character GUID, not the current player's
    -- display name, another character on the account, or a personal tag.
    local me=S.Text(S.Read(UnitGUID,"player"))
    if not me or #me>128 or not me:match("^Player%-%w[%w%-]*$") then return nil end
    local inside,kind=S.Read(IsInInstance)
    if inside~=false or kind~="none" then return nil end
    local victim=object(field(victims,me))
    local count,lastAt,source=S.Number(field(victim,"count")),S.Number(field(victim,"lastAt")),S.Text(field(victim,"source"))
    local wall=S.Memory and S.Memory.WallNow and S.Memory.WallNow()
        or S.Number(S.Read(GetServerTime)) or S.Number(S.Read(time))
    if not count or count<1 or count~=math.floor(count) or not lastAt or lastAt<946684800 or lastAt>4102444800
        or (wall and lastAt>wall) or not source or not deathSources[source] then return nil end
    -- Relations.Initialize sanitizes this aggregate from verified death
    -- records. It survives pruning of the bounded detailed-death tail.
    return victim,me,name,count,lastAt,source
end
function F.IsKnownKiller(r) return knownDeath(r)~=nil end
function F.KnownKillerContext(r)
    local victim,me,name,count,lastAt,source=knownDeath(r)
    if not victim then return nil end
    local zone,subZone=S.LocationParts(field(victim,"lastZone"),field(victim,"lastSubZone"))
    local place=S.LocationText(zone,subZone)
    local stamp=S.Text(S.Read(date,"%d.%m.%Y %H:%M",lastAt)) or L("дата недоступна")
    local description=L("Раньше убивал тебя: ")..count..L(". Последняя смерть: ")..stamp
        ..(place and (" / "..place) or "")..". "..L(deathSources[source])..L(". Новая атака не подтверждена.")
    return {name=name,victimGUID=me,count=count,lastAt=lastAt,zone=zone,subZone=subZone,source=source,
        sourceLabel=L(deathSources[source]),text=description}
end
function F.IsDanger(r)
    r=S.Public(r)
    if type(r)~="table" or S.Public(r.active)~=true or S.Public(r.demo)==true or not S.ValidName(r.name) then return false end
    return S.Public(r.targetsMe)==true or F.IsWatched(r) or F.IsKnownKiller(r)
end
-- Most social memory is presentation only. An exact saved death of the
-- current character can separately qualify for a remembered-risk warning;
-- it never becomes proof of a current attack or manual blacklist membership.
local relationSources={manual="Твоя отметка",observation="Наблюдение клиента",confirmed="Сохранённое подтверждение"}
local relationRanks={killed=80,attacked=70,targeted=50,helpful=45,friend=40,rival=35,favorite=30}
local relationBadges={killed="раньше убивал",attacked="раньше атаковал",targeted="выбирал тебя",helpful="помогал",friend="приятель",rival="соперник"}
function F.RelationContext(name,currentTarget)
    local result={tags={}}
    if not S.ValidName(name) or not S.Relations or not S.Relations.Tags then return result end
    local lines,best,bestRank={},nil,0
    for i,tag in ipairs(S.Relations.Tags(name) or {}) do
        if i>12 then break end
        local key=S.Text(tag.key)
        local label=S.CleanText(S.Text(tag.label) or "",160)
        if key and label~="" then
            local source=S.Text(tag.source)
            local detail=S.CleanText(S.Text(tag.detail) or "",700)
            local copy={key=key,label=label,source=source,sourceLabel=L(relationSources[source] or "Сохранённая запись"),detail=detail}
            result.tags[#result.tags+1]=copy
            result.favorite=result.favorite or key=="favorite"
            lines[#lines+1]=label.." / "..copy.sourceLabel..(detail~="" and ("\n"..detail) or "")
            local rank=relationRanks[key] or 0
            -- The journal already includes this scan. Never repeat the
            -- targeting headline as if it were an earlier encounter.
            if rank>bestRank and not (currentTarget and key=="targeted") then best,bestRank=copy,rank end
        end
    end
    if #lines>0 then result.text=table.concat(lines,"\n") end
    if best then
        result.detail=(best.source=="manual" and L("Твоя отметка: ") or L("В истории: "))..best.label
        result.badge=relationBadges[best.key] and L(relationBadges[best.key])
    end
    return result
end
function F.Log(kind, r)
    -- Store only public metadata; health and unit handles never enter the journal.
    local stamp = type(date)=="function" and S.Read(date,"%d.%m %H:%M:%S") or nil
    local e={kind=kind, label=kinds[kind] or kind, name=r.name or L("Имя скрыто"), class=r.className, classToken=r.class, level=r.level,
        zone=S.CleanText(S.Read(GetRealZoneText),100), stamp=stamp or string.format("%02d:%02d",math.floor(S.Now()/60)%60,math.floor(S.Now())%60)}
    table.insert(F.journal,1,e)
    if #F.journal>F.maxJournal then table.remove(F.journal) end
    S.db.journal=S.db.rememberJournal and F.journal or {}
    if S.Panels then S.Panels.journalDirty=true end
end
function F.ToggleWatch(r)
    if not r or r.demo or not S.ValidName(r.name) then return false end
    local watched=not F.IsWatched(r)
    if not watched and S.Blacklist then S.Blacklist.Forget(r.name) end
    S.db.watchlist[r.name]=watched or nil
    if S.Memory then S.Memory.Mark(watched and "watch" or "unwatch",r.name) end
    F.Log(watched and "watch" or "unwatch",r)
    S.Print(r.name..(watched and L(" - в чёрном списке.") or L(" - удалён из чёрного списка.")))
    if S.Refresh then S.Refresh() end
    if S.Panels then S.Panels:Sync() end
    return true
end
function F.Filter(records)
    local query=F.Fold(S.db.filter):match("^%s*(.-)%s*$")
    if query=="" then return records end
    local result={}
    for _,r in ipairs(records) do
        local name=S.Text(r.name)
        local note=name and S.db.notes[name] or ""
        local tags=not r.demo and name and S.Relations and S.Relations.Text and S.Relations.Text(name)
        -- Full current annotations are bounded at 400 characters. Tags are a
        -- short cached label list; searching never scans all historical events.
        local localizedClass=S.ClassName and S.ClassName(r.class,r.className) or r.className
        local haystack=(name or "").." "..(r.className or "").." "..(localizedClass or "").." "..(r.class or "")
            .." "..S.CleanNote(note).." "..S.CleanText(S.Text(tags) or "",1600)
        if F.Fold(haystack:gsub("%s+"," ")):find(query,1,true) then result[#result+1]=r end
    end
    return result
end
function F.SetFilter(query)
    S.db.filter=S.CleanText(S.Text(query) or "",96)
    S.UI.page, S.UI.frozen = 1, nil
    S.UI.skipFreeze=true
    S.Refresh()
end
-- All live surfaces use the same observation horizon. Records without a
-- sample clock may still carry an authoritative active flag from the model.
function F.IsFresh(r,now)
    if type(r)~="table" or S.Public(r.active)~=true or S.Public(r.demo) or S.Public(r.removed) then return false end
    local seen=S.Number(r.lastSeen)
    if seen and (seen>now or now-seen>1) then return false end
    local id=S.Text(r.id)
    if id and id:sub(1,5)=="name:" then return S.ValidName(r.name) and id=="name:"..r.name end
    return true
end
function F.Allows(r,now)
    if S.db.enabled==false or (S.Context and S.Context.Muted and S.Context:Muted()) then return false end
    if not F.IsFresh(r,now or S.Now()) then return false end
    if S.db.background and not F.IsDanger(r) then return false end
    return S.db.profile=="all" or (S.db.profile=="danger" and F.IsDanger(r))
end
-- The alert batch and the current focus are different sets. A player
-- already targeting you may be absent from this batch, while a new
-- sighting in the batch may be looking at someone else entirely.
function F.TargetCount(list,now)
    local names,guids,count
    for _,raw in ipairs(list or {}) do
        local r=S.Public(raw)
        if type(r)=="table" and S.Public(r.targetsMe)==true and F.IsFresh(r,now) and S.ValidName(r.name) then
            local name,guid=S.Text(r.name),S.Text(r.guid)
            if not names then names,guids,count={},{},0 end
            if not names[name] and not (guid and guids[guid]) then count=count+1 end
            names[name]=true
            if guid then guids[guid]=true end
        end
    end
    return count or 0
end
-- Keep the banner short; the immutable payload carries the complete personal
-- writing for its tooltip/dossier link. Count characters, not UTF-8 bytes.
local function compact(value,limit)
    local text=S.CleanNote(value):gsub("%s+"," ")
    if text=="" then return nil end
    local parts={}
    for character in text:gmatch("[^\128-\191][\128-\191]*") do
        if #parts==limit then return table.concat(parts).."..." end
        parts[#parts+1]=character
    end
    return table.concat(parts)
end
local function historicalTime(value)
    local at=S.Number(value)
    if not at or at<946684800 or at>4102444800 then return nil end
    local wall=S.Memory and S.Memory.WallNow and S.Memory.WallNow()
    if wall and at>wall then return nil end
    return at,S.Read(date,"%d.%m.%Y %H:%M",at)
end
-- Use the same public bounds as the roster. A conflict, a lost observation,
-- or an expired nameplate cannot supply a range for a fresh warning.
local function alertRange(r)
    if S.Public(r.active)~=true or S.Public(r.removed) or S.Public(r.rangeConflict) then return end
    local lo=S.Number(r.rangeLo)
    if not lo or lo<0 then return end
    if S.Public(r.rangeExact)==true then return lo,lo,true end
    local hi=S.Public(r.rangeHi)
    if (hi==math.huge or S.Number(hi)) and hi>lo then return lo,hi,false end
end
function F.AlertRangeText(r,now)
    local lo,hi,exact=alertRange(r)
    if lo and S.Range and S.Range.Text then
        local text=S.Text(S.Read(S.Range.Text,{rangeLo=lo,rangeHi=hi,rangeExact=exact}))
        -- Use one public observation for both fields, including the first
        -- frame of a crossing. Never infer movement from a cached position.
        local motion=text and (S.Number(r.motionUntil) or 0)>(now or S.Now()) and S.Text(r.motion)
        if motion=="in" or motion=="out" then return text,motion end
        return text
    end
end
function F.AlertContext(r,kind,includeArchive)
    local name=S.Text(r.name)
    if not S.ValidName(name) then name=nil end
    local context={name=name,id=S.Text(r.id),kind=kind,leadGUID=S.Text(r.guid),watched=F.IsWatched(r),targetsMe=S.Public(r.targetsMe)==true,
        observedAt=S.Now(),provenance=L("Наблюдение клиента")}
    -- A queued banner names the observed player, never whichever row happens
    -- to occupy the same place when the user later opens its dossier.
    if not name then return nil,context end
    local class,level=S.Text(r.class),S.Number(r.level)
    if class and #class<=16 and class:match("^[A-Z]+$") then context.classFile=class end
    if level and level>0 and level<=999 and level==math.floor(level) then context.level=level end
    if F.IsFresh(r,context.observedAt) then
        context.rangeText,context.motion=F.AlertRangeText(r,context.observedAt)
    end
    local relations=includeArchive~=false and not r.demo and F.RelationContext(name,kind=="target" or context.targetsMe) or {tags={}}
    context.relations=relations.tags;context.relationText=relations.text
    context.knownKiller=F.KnownKillerContext(r)
    context.knownKillerText=context.knownKiller and context.knownKiller.text or nil
    local note=S.CleanNote(S.db.notes[name])
    if note~="" then context.note=note end
    if context.watched then
        local reason=S.Blacklist and S.Blacklist.Summary and S.Blacklist.Summary(name)
        context.reason=reason and (L("Сохранённая причина ЧС: ")..reason) or L("В твоём чёрном списке")
    end
    if includeArchive~=false and not context.note and S.Memory and S.Memory.Recollections then
        for _,entry in ipairs(S.Memory.Recollections(name) or {}) do
            -- Recollections are newest first. Bind by exact full name even
            -- if an optional provider accidentally returns a wider list.
            local text=entry.name==name and S.CleanNote(entry.text) or ""
            if text~="" then
                local at,stamp=historicalTime(entry.at)
                context.recollection={id=entry.id,name=name,text=text,at=at,
                    zone=S.CleanText(S.Text(entry.zone) or "",100),provenance=L("Записано тобой")}
                context.recollectionText=L("Ты записал")..(stamp and (" "..stamp) or "")..": "..text
                break
            end
        end
    end
    -- Memory.Update captures these BEFORE writing this scan. Its Summary/Get
    -- already describe the new observation and cannot tell us the prior one.
    local at,stamp=historicalTime(includeArchive~=false and r.previousEncounterAt or nil)
    if at then
        local zone,subZone=S.LocationParts(r.previousEncounterZone,r.previousEncounterSubZone)
        local place=S.LocationText(zone,subZone)
        context.previousEncounterAt=at
        context.previousEncounterZone=zone;context.previousEncounterSubZone=subZone
        context.previousEncounterText=L("Предыдущее наблюдение: ")..(stamp or L("дата недоступна"))
            ..(place and (" / "..place) or "")
    end
    local detail
    if context.knownKiller then
        detail=L("Раньше убивал тебя / смертей: ")..context.knownKiller.count
            ..(context.note and (" / "..compact(context.note,70)) or "")
    elseif context.note then detail=L("Твоя заметка: ")..compact(context.note,100)
    elseif context.recollection then detail=compact(context.recollectionText,120)
    elseif context.reason then detail=compact(context.reason,120)
    elseif relations.detail then detail=compact(relations.detail,120)
    elseif context.previousEncounterText then detail=compact(context.previousEncounterText,120)
    elseif r.familiar then detail=L("Вы уже встречались") end
    context.detail=detail
    return detail,context
end
local function identityOf(r)
    if S.ValidName(r.name) then return "name:"..r.name end
    local id=S.Text(r.id)
    return id and ("id:"..id) or r
end
-- A token's discovery order is not a threat signal. Prefer current targeting,
-- verified history and then a manual mark within each delivery priority.
-- Compare upper/lower bounds like the roster; unknown distances sort last.
local function before(a,b)
    if a.priority~=b.priority then return a.priority>b.priority end
    if a.risk~=b.risk then return a.risk>b.risk end
    if a.hi~=b.hi then return a.hi<b.hi end
    if a.lo~=b.lo then return a.lo<b.lo end
    if a.kind~=b.kind then
        if a.kind=="return" or b.kind=="return" then return a.kind=="return" end
        return a.kind<b.kind
    end
    if a.name and b.name and a.name~=b.name then return a.name<b.name end
    if a.name~=b.name then return a.name~=nil end
    if a.id~=b.id then return a.id<b.id end
    return a.index<b.index
end
local function snapshot(candidate,archiveReady)
    if not candidate.context then
        -- An optional archive lookup on a secondary name must not suppress a
        -- fresh warning for the entire group. Retry without archive lookups.
        local r,kind=candidate.record,candidate.kind
        if S.Runtime and S.Runtime.Call and archiveReady~=false then
            local ok,detail,context=S.Runtime.Call("alert-context",F.AlertContext,r,kind,true)
            if ok then candidate.detail,candidate.context=detail,context end
            archiveReady=false
        end
        if not candidate.context then
            candidate.detail,candidate.context=F.AlertContext(r,kind,archiveReady)
        end
    end
    return candidate.context
end
local function groupContext(ranked,index,archiveReady)
    -- A runner-up may become the lead after duplicate rejection. Keep its
    -- individual snapshot independent of either group's presentation.
    local context={}
    for key,value in pairs(snapshot(ranked[index],archiveReady)) do context[key]=value end
    context.otherCount=#ranked-index
    context.cohortCount=context.otherCount+1
    context.others={}
    -- Copy only the bounded visible group. No unit tokens, mutable roster
    -- records, nested groups or anonymous dossier links enter the snapshot.
    for i=index+1,#ranked do
        local other=ranked[i]
        if other.name then
            context.others[#context.others+1]={name=other.name,kind=other.kind,context=snapshot(other,archiveReady)}
            if #context.others==5 then break end
        end
    end
    return context
end
function F.Consume(events, alerts, archiveReady, crossings,live)
    local candidates, now = {}, S.Now()
    local returning={}
    for _,e in ipairs(events) do if e.kind=="return" then returning[identityOf(e.record)]=true end end
    for _,r in ipairs(alerts) do
        -- The model can announce a return in both streams. It is one episode;
        -- the return policy below must not be bypassed by a second "new" alert.
        if not returning[identityOf(r)] then candidates[#candidates+1]={kind="new",record=r} end
    end
    for _,e in ipairs(events) do
        local r=e.record
        F.Log(e.kind,r)
        local key=e.kind..":"..tostring(r.id or r.name or r)
        local last=F.cooldown[key]
        -- Distinguish proven replacements without changing the historical
        -- killer gap, which is deliberately based on the exact name.
        local guid=S.Text(r.guid)
        if guid and F.cooldownGUID[key] and F.cooldownGUID[key]~=guid then last=nil end
        local important=F.IsWatched(r) or r.targetsMe or F.IsKnownKiller(r)
        local delay=e.kind=="target" and 8 or (important and 8 or 20)
        local returned=e.kind=="return" and e.absent+0.000001>=(important and 2 or 8)
        if (e.kind=="target" or returned) and (not last or now-last>=delay) then
            candidates[#candidates+1]={kind=e.kind,record=r,cooldownKey=key,priority=e.kind=="target" and 5 or (important and 4 or 3)}
        end
    end
    -- Crossing is a fresh distance fact, separate from a sighting. It
    -- competes in the same ranked batch and never adds a journal encounter.
    if crossings then
        for _,r in ipairs(crossings) do
            local targeting=S.Public(r.targetsMe)==true
            local kind=targeting and "closing" or "near"
            local key=kind..":"..r.name
            local last=F.cooldown[key]
            local guid=S.Text(r.guid)
            if not last or now-last>=30 or (guid and F.cooldownGUID[key] and F.cooldownGUID[key]~=guid) then
                candidates[#candidates+1]={kind=kind,record=r,cooldownKey=key,priority=targeting and 5 or 4}
            end
        end
    end
    for key,at in pairs(F.cooldown) do
        if now<at or now-at>120 then F.cooldown[key]=nil;F.cooldownGUID[key]=nil end
    end
    if #candidates==0 then return end
    local ranked,identities={},{}
    for index,e in ipairs(candidates) do
        local remembered=F.IsKnownKiller(e.record)
        -- Preserve the existing current-target/manual-watch policy. Only an
        -- alert promoted by past death uses the additional per-name limit;
        -- a recreated unit token/GUID must not evade the 60-second gap.
        local memoryOnly=remembered and e.kind~="near" and e.kind~="target" and not e.record.targetsMe and not F.IsWatched(e.record)
        local recallKey=memoryOnly and ("known:"..e.record.name) or nil
        local lastRecall=recallKey and F.cooldown[recallKey]
        if F.Allows(e.record,now) and (not S.People or S.People.AllowsAlert(e.record,e.kind)) and (not lastRecall or now-lastRecall>=F.knownKillerGap) then
            e.remembered=remembered;e.recallKey=recallKey
            local r=e.record
            local watched=F.IsWatched(r)
            e.priority=e.priority or ((watched or remembered) and 4 or (r.familiar and 2 or 1))
            e.risk=(S.Public(r.targetsMe)==true and 4 or 0)+(remembered and 2 or 0)+(watched and 1 or 0)
            e.name=S.ValidName(r.name) and r.name or nil
            e.id=S.Text(r.id) or ""
            e.index=index
            local lo,hi=alertRange(r)
            e.lo,e.hi=lo or math.huge,hi or math.huge
            local identity=identityOf(r)
            local slot=identities[identity]
            if not slot then
                slot=#ranked+1;identities[identity]=slot;ranked[slot]=e
            elseif before(e,ranked[slot]) then ranked[slot]=e end
        end
    end
    table.sort(ranked,before)
    -- Delivery handles the lead and its fallback. A blocked runner-up must
    -- not inflate the badge or reappear through somebody else's history.
    if #ranked>1 and S.Alerts and S.Alerts.IsDuplicate then
        local keep=1
        for i=2,#ranked do
            local e=ranked[i]
            local category=S.Alerts:Category({kind=e.kind,targetsMe=S.Public(e.record.targetsMe)==true,
                watched=F.IsWatched(e.record),knownKiller=e.remembered},nil,e.priority)
            if not S.Alerts:IsDuplicate(category,e.name or e.id,e.priority,now,S.Text(e.record.guid)) then
                keep=keep+1;ranked[keep]=e
            end
        end
        for i=#ranked,keep+1,-1 do ranked[i]=nil end
    end
    local targetCount
    for index,best in ipairs(ranked) do
        local r=best.record
        local heading=best.kind=="target" and L("ЦЕЛЯТСЯ В ТЕБЯ") or (best.kind=="return" and L("ПРОТИВНИК ВЕРНУЛСЯ") or (F.IsWatched(r) and L("ОПАСНЫЙ ИГРОК РЯДОМ") or L("ОБНАРУЖЕН ПРОТИВНИК")))
        if best.kind=="closing" then heading=string.format(L("ТЫ В ЦЕЛИ  /  ДО %d ЯРДОВ"),S.db.watchRadius)
        elseif S.Public(r.targetsMe)==true then heading=L("ЦЕЛЯТСЯ В ТЕБЯ")
        elseif best.kind=="near" then heading=string.format(L("В РАДИУСЕ %d ЯРДОВ"),S.db.watchRadius)
        elseif best.kind~="target" and best.remembered and not F.IsWatched(r) then heading=L("СНОВА ЗАМЕЧЕН")
        elseif best.kind=="new" and r.familiar and not F.IsWatched(r) then heading=L("ЗНАКОМЫЙ ПРОТИВНИК РЯДОМ") end
        local context=groupContext(ranked,index,archiveReady)
        if context.targetsMe and live then
            targetCount=targetCount or F.TargetCount(live,now)
            context.targetCount=targetCount
        end
        context.leadGUID=S.Text(r.guid) -- transient card and duplicate checks only
        local name=(context.name or L("Имя скрыто"))..(context.otherCount>0 and (L(" / ещё ")..context.otherCount) or "")
        local delivered,reason=S.Alert(false,heading,name,best.priority,best.detail,context)
        -- A stronger visible warning can reject this one. Only an accepted
        -- selected warning consumes its delivery gaps; factual history above
        -- remains unchanged. Nothing is queued: another attempt requires a
        -- fresh model transition, never a timer replay at a later place.
        if delivered~=false then
            if best.cooldownKey then
                F.cooldown[best.cooldownKey]=now
                F.cooldownGUID[best.cooldownKey]=context.leadGUID
            end
            if best.recallKey then F.cooldown[best.recallKey]=now end
            return
        end
        -- Only this identity is blocked by a duplicate. Global mute or
        -- priority rejection applies to the remaining lower-ranked group.
        if reason~="duplicate" then return end
    end
end
function F.JournalText(watchedOnly)
    local result={}
    if watchedOnly then
        for name in pairs(S.db.watchlist) do result[#result+1]=name..(S.db.notes[name] and (" / "..S.db.notes[name]) or "") end
        table.sort(result)
        return #result>0 and table.concat(result,"\n") or L("Список пуст. ПКМ по игроку в основном окне - добавить.")
    end
    for _,e in ipairs(F.journal) do
        local eventLabel=kinds[e.kind] and L(kinds[e.kind]) or e.label or e.kind or ""
        local class=S.ClassName and S.ClassName(e.classToken,e.class) or e.class
        result[#result+1]=e.stamp.."  "..eventLabel.."  /  "..e.name..(class and class~="" and ("  ["..class.."]") or "")..(e.zone and e.zone~="" and ("  / "..e.zone) or "")
    end
    return #result>0 and table.concat(result,"\n") or L("В этой сессии встреч ещё не было.")
end
