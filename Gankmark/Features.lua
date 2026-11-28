local _, S = ...
local L=S.L or function(text) return text end
local F = { journal = {}, cooldown = {}, maxJournal = 200, knownKillerGap = 60 }
S.Features = F
local kinds = {new="Обнаружен", ["return"]="Вернулся", target="Выбрал тебя целью", lost="Нет свежих данных", watch="Добавлен в чёрный список", unwatch="Удалён из чёрного списка", attack="Атака по тебе в открытом мире",stealth="Обнаружено применение скрытности"}
function F.Initialize()
    F.journal=S.db.rememberJournal and S.db.journal or {}
    F.cooldown={}
end
function F.ClearJournal()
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
function F.IsWatched(r) return r and r.name and S.db.watchlist[r.name] == true or false end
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
    -- The stored victim is an exact character GUID, not the current player's
    -- display name, another character on the account, or a personal tag.
    local me=S.Text(S.Read(UnitGUID,"player"))
    if not me or #me>128 or not me:match("^Player%-%w[%w%-]*$") then return nil end
    local inside,kind=S.Read(IsInInstance)
    if inside~=false or kind~="none" then return nil end
    local relations=object(S.db.relations)
    local people=object(field(relations,"people"))
    local person=object(field(people,name))
    local victims=object(field(person,"victims"))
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
function F.RelationContext(name)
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
            if rank>bestRank then best,bestRank=copy,rank end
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
function F.Allows(r)
    if S.db.enabled==false or (S.Context and S.Context.Muted and S.Context:Muted()) then return false end
    if S.db.background and not F.IsDanger(r) then return false end
    return S.db.profile=="all" or (S.db.profile=="danger" and F.IsDanger(r))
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
function F.AlertContext(r,kind,includeArchive)
    local name=S.Text(r.name)
    if not S.ValidName(name) then name=nil end
    local context={name=name,id=S.Text(r.id),kind=kind,watched=F.IsWatched(r),targetsMe=r.targetsMe==true,
        observedAt=S.Now(),provenance=L("Наблюдение клиента")}
    -- A queued banner names the observed player, never whichever row happens
    -- to occupy the same place when the user later opens its dossier.
    if not name then return nil,context end
    local relations=includeArchive~=false and not r.demo and F.RelationContext(name) or {tags={}}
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
function F.Consume(events, alerts, archiveReady)
    local candidates, now = {}, S.Now()
    local returning={}
    for _,e in ipairs(events) do if e.kind=="return" then returning[e.record.id or e.record.name or e.record]=true end end
    for _,r in ipairs(alerts) do
        -- The model can announce a return in both streams. It is one episode;
        -- the return policy below must not be bypassed by a second "new" alert.
        if not returning[r.id or r.name or r] then candidates[#candidates+1]={kind="new",record=r,priority=(F.IsWatched(r) or F.IsKnownKiller(r)) and 4 or (r.familiar and 2 or 1)} end
    end
    for _,e in ipairs(events) do
        local r=e.record
        F.Log(e.kind,r)
        local key=e.kind..":"..tostring(r.id or r.name or r)
        local last=F.cooldown[key]
        local important=F.IsWatched(r) or r.targetsMe or F.IsKnownKiller(r)
        local delay=e.kind=="target" and 8 or (important and 8 or 20)
        local returned=e.kind=="return" and e.absent+0.000001>=(important and 2 or 8)
        if (e.kind=="target" or returned) and (not last or now-last>=delay) then
            candidates[#candidates+1]={kind=e.kind,record=r,cooldownKey=key,priority=e.kind=="target" and 5 or (important and 4 or 3)}
        end
    end
    for key,at in pairs(F.cooldown) do if now-at>120 then F.cooldown[key]=nil end end
    local best, count, identities
    count=0;identities={}
    for _,e in ipairs(candidates) do
        local remembered=F.IsKnownKiller(e.record)
        -- Preserve the existing current-target/manual-watch policy. Only an
        -- alert promoted by past death uses the additional per-name limit;
        -- a recreated unit token/GUID must not evade the 60-second gap.
        local memoryOnly=remembered and e.kind~="target" and not e.record.targetsMe and not F.IsWatched(e.record)
        local recallKey=memoryOnly and ("known:"..e.record.name) or nil
        local lastRecall=recallKey and F.cooldown[recallKey]
        if F.Allows(e.record) and (not S.People or S.People.AllowsAlert(e.record,e.kind)) and (not lastRecall or now-lastRecall>=F.knownKillerGap) then
            e.remembered=remembered;e.recallKey=recallKey
            local identity=remembered and ("name:"..e.record.name) or e.record.id or e.record.name or e.record
            if not identities[identity] then count=count+1;identities[identity]=true end
            if not best or e.priority>best.priority or (e.priority==best.priority and e.kind=="return" and best.kind=="new") then best=e end
        end
    end
    if best then
        local r=best.record
        local heading=best.kind=="target" and L("ЦЕЛЯТСЯ В ТЕБЯ") or (best.kind=="return" and L("ПРОТИВНИК ВЕРНУЛСЯ") or (F.IsWatched(r) and L("ОПАСНЫЙ ИГРОК РЯДОМ") or L("ОБНАРУЖЕН ПРОТИВНИК")))
        if best.kind~="target" and best.remembered and not F.IsWatched(r) then heading=L("СНОВА ЗАМЕЧЕН")
        elseif best.kind=="new" and r.familiar and not F.IsWatched(r) then heading=L("ЗНАКОМЫЙ ПРОТИВНИК РЯДОМ") end
        local detail,context=F.AlertContext(r,best.kind,archiveReady)
        context.cohortCount=count
        local name=(r.name or L("Имя скрыто"))..(count>1 and (L(" / ещё ")..(count-1)) or "")
        local delivered=S.Alert(false,heading,name,best.priority,detail,context)
        -- A stronger visible warning can reject this one. Only an accepted
        -- selected warning consumes its delivery gaps; factual history above
        -- remains unchanged. Nothing is queued: another attempt requires a
        -- fresh model transition, never a timer replay at a later place.
        if delivered~=false then
            if best.cooldownKey then F.cooldown[best.cooldownKey]=now end
            if best.recallKey then F.cooldown[best.recallKey]=now end
        end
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
