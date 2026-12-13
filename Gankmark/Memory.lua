local _,S=...
local L=S.L or function(value) return value end
local M={MAX_PEOPLE=300,MAX_EVENTS=600,MAX_ZONES=12,MAX_RECOLLECTIONS=200,GAP=120,TTL=30*86400,revision=0,liveRevision=0,recollectionRevision=0,runtime={},live={}}
S.Memory=M
local function limits(preferences)
    if S.GetStorageLimits then return S.GetStorageLimits(preferences) end
    return {people=M.MAX_PEOPLE,events=M.MAX_EVENTS,days=M.TTL/86400,zones=M.MAX_ZONES,recollections=M.MAX_RECOLLECTIONS,contacts=300,deaths=12}
end
local function reached(value,maximum) return maximum>0 and value>=maximum end

local classes={WARRIOR=true,ROGUE=true,MAGE=true,WARLOCK=true,PRIEST=true,DRUID=true,HUNTER=true,SHAMAN=true,PALADIN=true}
local kinds={encounter=true,target=true,note=true,watch=true,unwatch=true,attack=true,stealth=true}
local stealthSpells={[1784]="stealth",[1785]="stealth",[1786]="stealth",[1787]="stealth",
    [5215]="prowl",[6783]="prowl",[9913]="prowl",[1856]="vanish",[1857]="vanish"}
local attackEvents={SWING_DAMAGE=true,RANGE_DAMAGE=true,SPELL_DAMAGE=true,SPELL_PERIODIC_DAMAGE=true,
    DAMAGE_SHIELD=true,DAMAGE_SPLIT=true,SWING_MISSED=true,RANGE_MISSED=true,SPELL_MISSED=true,
    DAMAGE_SHIELD_MISSED=true,SPELL_AURA_APPLIED=true,SPELL_AURA_REFRESH=true,SPELL_INTERRUPT=true}
local function public(value) return S.Public(value) end
local function object(value) value=public(value);return type(value)=="table" and value or nil end
local function field(t,key) if t then return public(t[key]) end end
local function mapPosition(into,raw)
    local position=S.MapHistory and S.MapHistory.Position(raw)
    if position then into.mapID=position.mapID;into.mapX=position.mapX;into.mapY=position.mapY end
    return into
end
-- Saved arrays may contain gaps after a partial import or manual repair. Read
-- their existing numeric entries in order; ipairs alone silently drops every
-- later entry, including the user's writing, after the first missing index.
local function arrayItems(value)
    value=object(value) or {}
    local keys,items={},{}
    for key in pairs(value) do
        local index=S.Number(key)
        if index and index>=1 and index==math.floor(index) then keys[#keys+1]=index end
    end
    table.sort(keys)
    for _,key in ipairs(keys) do items[#items+1]=value[key] end
    return items
end
local function clean(value,limit)
    value=S.Text(value)
    if not value then return nil end
    value=S.CleanText(value,limit)
    return value~="" and value or nil
end
-- Subzones are meaningful only within their recorded zone. Never restore a
-- missing historical value from the player's current location.
local function subZone(zone,value)
    local _,sub=S.LocationParts(zone,value)
    return sub
end
local function location(zone,sub)
    return S.LocationText(zone,sub)
end
local function cleanNote(value)
    value=S.Text(value)
    if not value then return nil end
    value=S.CleanNote and S.CleanNote(value) or S.CleanText(value,1600)
    return value~="" and value or nil
end
local function count(value,limit)
    value=S.Number(value)
    return value and math.max(0,math.min(limit or 100000000,math.floor(value))) or 0
end
local function epoch(value)
    value=S.Number(value)
    if value and value>=946684800 and value<=4102444800 then return math.floor(value) end
end
local function wallNow()
    return epoch(S.Read(GetServerTime)) or epoch(S.Read(time))
end
M.WallNow=wallNow
-- Legacy event.stamp stays language-independent in storage. Views use dates/keys.
local function stamp(at)
    return at and clean(S.Read(date,"%d.%m.%Y %H:%M",at),32) or "Время не записано"
end
local function exact(at)
    at=epoch(at)
    if not at then return L("время не записано") end
    return clean(S.Read(date,"%d.%m.%Y %H:%M:%S",at),32) or L("дата недоступна")
end

-- Authored memories are separate from the disposable observation archive.
-- Never silently evict somebody's writing to make room for a new entry.
local MAX_ID=2147483647
local function recollectionID(value)
    value=S.Number(value)
    return value and value>=1 and value<=MAX_ID and value==math.floor(value) and value or nil
end
local function recollectionCopy(entry)
    return {id=entry.id,name=entry.name,text=entry.text,at=entry.at,zone=entry.zone,subZone=entry.subZone,
        editedAt=entry.editedAt,provenance=L("Записано тобой")}
end
local function recollectionOrder(a,b)
    if (a.at or 0)~=(b.at or 0) then return (a.at or 0)>(b.at or 0) end
    return a.id>b.id
end
function M.SanitizeRecollections(input)
    input=object(input) or {}
    local out={serial=count(field(input,"serial"),MAX_ID),entries={}}
    local used={}
    for _,raw in ipairs(arrayItems(field(input,"entries"))) do
        raw=object(raw)
        local name=raw and S.Text(field(raw,"name"))
        local text=raw and cleanNote(field(raw,"text"))
        if name and S.ValidName(name) and text then
            local id=recollectionID(field(raw,"id"))
            if id and used[id] then id=nil end
            if id then used[id]=true;out.serial=math.max(out.serial,id) end
            local zone=clean(field(raw,"zone"),100)
            out.entries[#out.entries+1]={id=id,name=name,text=text,at=epoch(field(raw,"at")),
                zone=zone,subZone=subZone(zone,field(raw,"subZone")),editedAt=epoch(field(raw,"editedAt"))}
        end
    end
    -- A malformed duplicate ID must not overwrite another person's writing.
    local free=1
    for _,entry in ipairs(out.entries) do
        if not entry.id then
            local id=out.serial<MAX_ID and out.serial+1 or nil
            if not id then while used[free] do free=free+1 end;id=free end
            entry.id=id;used[id]=true;out.serial=math.max(out.serial,id)
        end
    end
    table.sort(out.entries,recollectionOrder)
    -- Imported valid overflow is retained and exposed as overLimit. Only
    -- explicit new writes obey the admission cap; loading is not deletion.
    return out
end

local recollectionCache
local function recollectionIndex(preferences)
    local db=object(preferences) or object(S.db) or {}
    local source=object(field(db,"recollections"))
    local entries=source and object(field(source,"entries"))
    local serial=source and field(source,"serial")
    if recollectionCache and recollectionCache.source==source and recollectionCache.entries==entries
        and recollectionCache.serial==serial and recollectionCache.revision==M.recollectionRevision then return recollectionCache end
    local index={source=source,entries=entries,serial=serial,revision=M.recollectionRevision,all={},byName={},text={}}
    for _,raw in ipairs(arrayItems(entries)) do
        raw=object(raw)
        local name=raw and S.Text(field(raw,"name"));local text=raw and cleanNote(field(raw,"text"))
        local id=raw and recollectionID(field(raw,"id"))
        if name and S.ValidName(name) and text and id then
            local zone=clean(field(raw,"zone"),100)
            local entry=recollectionCopy({id=id,name=name,text=text,at=epoch(field(raw,"at")),zone=zone,
                subZone=subZone(zone,field(raw,"subZone")),editedAt=epoch(field(raw,"editedAt"))})
            index.all[#index.all+1]=entry
        end
    end
    table.sort(index.all,recollectionOrder)
    for _,entry in ipairs(index.all) do
        local list=index.byName[entry.name] or {};index.byName[entry.name]=list
        list[#list+1]=entry
        local parts=index.text[entry.name] or {}
        parts[#parts+1]=entry.text.." "..(location(entry.zone,entry.subZone) or "")
        index.text[entry.name]=parts
    end
    for name,parts in pairs(index.text) do index.text[name]=table.concat(parts,"\n") end
    recollectionCache=index
    return index
end
-- Read-model arrays are cached snapshots, not SavedVariables. Readers must
-- treat them as read-only; save/delete APIs invalidate them on every change.
function M.Recollections(name)
    local specified=type(name)~="nil";name=S.Text(name)
    if specified and not S.ValidName(name) then return {} end
    local index=recollectionIndex()
    return name and (index.byName[name] or {}) or index.all
end
function M.RecollectionStats()
    local n=#recollectionIndex().all
    local maximum=limits().recollections
    return {count=n,max=maximum,full=reached(n,maximum),overLimit=maximum>0 and math.max(0,n-maximum) or 0}
end
local authoredSource
local function authoredStore()
    local db=object(S.db)
    if not db then return nil end
    if authoredSource~=field(db,"recollections") or not authoredSource then
        db.recollections=M.SanitizeRecollections(db.recollections)
        authoredSource=db.recollections
    end
    return db.recollections
end
function M.SaveRecollection(name,text,id)
    if not S.ValidName(name) then return nil,L("Не удалось определить имя игрока.") end
    text=S.Text(text)
    if not text or not cleanNote(text) then return nil,L("Напиши воспоминание перед сохранением.") end
    if S.NoteLength and S.NoteLength(text)>(S.NOTE_LIMIT or 400) then return nil,L("В воспоминании можно сохранить до 400 символов.") end
    text=cleanNote(text)
    local store=authoredStore()
    if not store then return nil,L("Дневник пока не готов. Открой его после загрузки.") end
    local editing=type(id)~="nil"
    if editing then
        id=recollectionID(id)
        if not id then return nil,L("Не удалось найти эту запись. Открой её заново.") end
        for _,entry in ipairs(store.entries) do
            if entry.id==id then
                if entry.name~=name then return nil,L("Эта запись относится к другому игроку.") end
                if entry.text~=text then
                    entry.text=text;entry.editedAt=wallNow()
                    M.recollectionRevision=M.recollectionRevision+1;M.revision=M.revision+1
                end
                return recollectionCopy(entry)
            end
        end
        return nil,L("Запись уже удалена. Создай новое воспоминание, если хочешь сохранить текст.")
    end
    local maximum=limits().recollections
    if reached(#store.entries,maximum) then
        return nil,L("Сохранено ")..#store.entries..L(" воспоминаний. Лимит — ")..maximum..L(". Увеличь лимит в настройках хранения, чтобы добавить новую запись.")
    end
    local serial=count(store.serial,MAX_ID)
    for _,entry in ipairs(store.entries) do serial=math.max(serial,recollectionID(entry.id) or 0) end
    if serial>=MAX_ID then return nil,L("Не удалось создать номер записи. Существующие воспоминания сохранены.") end
    local zone,sub=S.LocationSnapshot()
    local entry={id=serial+1,name=name,text=text,at=wallNow(),zone=zone,subZone=sub}
    store.serial=entry.id;store.entries[#store.entries+1]=entry
    table.sort(store.entries,recollectionOrder)
    M.recollectionRevision=M.recollectionRevision+1;M.revision=M.revision+1
    return recollectionCopy(entry)
end
function M.DeleteRecollection(id)
    id=recollectionID(id)
    if not id then return false end
    local store=authoredStore()
    if not store then return false end
    for i,entry in ipairs(store.entries) do
        if entry.id==id then
            table.remove(store.entries,i)
            M.recollectionRevision=M.recollectionRevision+1;M.revision=M.revision+1
            return true
        end
    end
    return false
end
local function protectedName(name,preferences)
    local db=object(preferences) or object(S.db) or {}
    local watched,notes=object(field(db,"watchlist")),object(field(db,"notes"))
    return field(watched,name)==true or cleanNote(field(notes,name))~=nil or recollectionIndex(db).byName[name]~=nil
        or (S.Relations and S.Relations.HasAny(name,db)) or false
end
local function normalizeClass(value)
    value=S.Text(value)
    return value and classes[value] and value or nil
end
local function attackEvent(value)
    value=S.Text(value)
    return value and attackEvents[value] and value or nil
end
local function profile(name,raw,maximumZones)
    local first,last=epoch(field(raw,"firstSeen")),epoch(field(raw,"lastSeen"))
    -- Do not turn a corrupt reversed date interval into a fictitious chronology.
    if first and last and first>last then first=nil end
    local p={name=name,class=normalizeClass(field(raw,"class")),className=clean(field(raw,"className"),48),
        level=S.Number(field(raw,"level")),guild=clean(field(raw,"guild"),100),firstSeen=first,lastSeen=last,
        firstZone=clean(field(raw,"firstZone"),100),lastZone=clean(field(raw,"lastZone"),100),
        encounters=count(field(raw,"encounters")),targets=count(field(raw,"targets")),zones={},
        encounterStart=epoch(field(raw,"encounterStart")),encounterTargeted=field(raw,"encounterTargeted")==true,
        encounterKnown=field(raw,"encounterKnown")==true,lastSeq=count(field(raw,"lastSeq"))}
    p.firstSubZone=subZone(p.firstZone,field(raw,"firstSubZone"))
    p.lastSubZone=subZone(p.lastZone,field(raw,"lastSubZone"))
    if not p.level or p.level<1 or p.level>255 then p.level=nil else p.level=math.floor(p.level) end
    p.targets=math.min(p.targets,p.encounters)
    maximumZones=maximumZones or limits().zones
    local zones=object(field(raw,"zones"));local seen={}
    if zones then
        for _,rawZone in ipairs(arrayItems(zones)) do
            local name=clean(rawZone,100)
            if name and not seen[name] then p.zones[#p.zones+1]=name;seen[name]=true end
            if reached(#p.zones,maximumZones) then break end
        end
    end
    return p
end
-- Newest first, with deterministic tie breaking even without server dates.
local function recencyLess(a,b)
    if (a.lastSeen or 0)~=(b.lastSeen or 0) then return (a.lastSeen or 0)>(b.lastSeen or 0) end
    if (a.lastSeq or 0)~=(b.lastSeq or 0) then return (a.lastSeq or 0)>(b.lastSeq or 0) end
    return a.name<b.name
end
local function evict(db,name)
    db.people[name]=nil
    -- Sanitization and deletion previews work on copies. Only a removal from
    -- the current archive can end this session's encounter for that identity.
    if db==M.db then M.runtime[name]=nil end
end
local function trim(db,now,preferences,evicted)
    local cap=limits(preferences);local ttl=cap.days*86400
    local protected={};local total=0
    local function keep(name)
        if protected[name]==nil then protected[name]=protectedName(name,preferences) end
        return protected[name]
    end
    local removed={peopleRemoved=0,eventsRemoved=0,zonesRemoved=0}
    for name,p in pairs(db.people) do
        if ttl>0 and now and p.lastSeen and now>=p.lastSeen and now-p.lastSeen>ttl and not keep(name) then
            evict(db,name);removed.peopleRemoved=removed.peopleRemoved+1
        else
            total=total+1
            while cap.zones>0 and #p.zones>cap.zones do table.remove(p.zones);removed.zonesRemoved=removed.zonesRemoved+1 end
        end
    end
    -- Personal-associated profiles are never evicted by a lowered observation
    -- cap. Overflow is reported; ordinary newcomers wait for available space.
    if cap.people>0 and total>cap.people then
        local ordinary={}
        for name,p in pairs(db.people) do if not keep(name) then ordinary[#ordinary+1]=p end end
        table.sort(ordinary,recencyLess)
        local discard=math.min(#ordinary,total-cap.people)
        for i=#ordinary-discard+1,#ordinary do
            evict(db,ordinary[i].name);removed.peopleRemoved=removed.peopleRemoved+1
        end
    end
    -- Apply the event cap only after eliminating expired and orphaned
    -- entries. A departing player's rows must not consume another slot.
    if evicted or removed.peopleRemoved>0 or ttl>0 or (cap.events>0 and #db.events>cap.events) then
        local kept={}
        for _,e in ipairs(db.events) do
            if db.people[e.name] and not reached(#kept,cap.events)
                and (ttl==0 or not now or not e.at or now<e.at or now-e.at<=ttl or keep(e.name)) then kept[#kept+1]=e
            else removed.eventsRemoved=removed.eventsRemoved+1 end
        end
        if removed.eventsRemoved>0 then db.events=kept end
    end
    removed.requiresConfirmation=removed.peopleRemoved>0 or removed.eventsRemoved>0 or removed.zonesRemoved>0
    return removed.requiresConfirmation,removed
end

function M.Sanitize(input,preferences)
    input=object(input) or {}
    local out={schema=1,people={},events={},serial=count(field(input,"serial"))}
    local cap=limits(preferences)
    local rawPeople=object(field(input,"people"))
    if rawPeople then
        for name,raw in pairs(rawPeople) do
            name=S.Text(name);raw=object(raw)
            if name and S.ValidName(name) and raw then out.people[name]=profile(name,raw,cap.zones) end
        end
    end
    local rawEvents=object(field(input,"events"))
    if rawEvents then
        for _,raw in ipairs(arrayItems(rawEvents)) do
            raw=object(raw)
            local name=raw and S.Text(field(raw,"name"));local kind=raw and S.Text(field(raw,"kind"))
            local attack=kind=="attack" and attackEvent(field(raw,"event")) or nil
            local spellID=kind=="stealth" and S.Number(field(raw,"spellID")) or nil
            local stealthKind=spellID and stealthSpells[spellID] or nil
            if name and S.ValidName(name) and out.people[name] and kind and kinds[kind] and (kind~="attack" or attack)
                and (kind~="stealth" or (stealthKind and stealthKind==field(raw,"stealthKind"))) then
                local at=epoch(field(raw,"at"));local seq=count(field(raw,"seq"));local level=S.Number(field(raw,"level"))
                if not level or level<1 or level>255 then level=nil else level=math.floor(level) end
                local action
                if kind=="note" then
                    action=S.Text(field(raw,"action"))
                    if action~="updated" and action~="removed" then action=cleanNote(field(raw,"text")) and "updated" or "removed" end
                end
                -- Notes are private current annotations, not a hidden version
                -- history. Discard legacy note bodies even on migration.
                local zone=clean(field(raw,"zone"),100)
                out.events[#out.events+1]=mapPosition({seq=seq,kind=kind,name=name,at=at,zone=zone,subZone=subZone(zone,field(raw,"subZone")),
                    stamp=at and stamp(at) or "Время не записано",class=normalizeClass(field(raw,"class")),
                    className=clean(field(raw,"className"),48),level=level,action=action,
                    event=attack,spell=attack and clean(field(raw,"spell"),100) or nil,
                    spellID=stealthKind and spellID or nil,stealthKind=stealthKind},raw)
                out.serial=math.max(out.serial,seq)
            end
        end
        table.sort(out.events,function(a,b)
            if a.seq~=b.seq then return a.seq>b.seq end
            if (a.at or 0)~=(b.at or 0) then return (a.at or 0)>(b.at or 0) end
            return a.name<b.name
        end)
    end
    trim(out,wallNow(),preferences)
    return out
end

local blockedPool
function M.Initialize()
    blockedPool=nil
    authoredSource=nil;authoredStore();M.recollectionRevision=M.recollectionRevision+1
    M.db=M.Sanitize(S.db.rememberJournal~=false and S.db.memory or nil)
    M.data=M.db;S.db.memory=S.db.rememberJournal~=false and M.db or {}
    M.runtime={};M.live={};M.liveRevision=M.liveRevision+1;M.revision=M.revision+1;M.nextPrune=0
    M.stealthRecent={}
end
local function ensure()
    if not M.db then M.Initialize() end
    return M.db
end
local function getOrCreate(name)
    local db=ensure();local p=db.people[name]
    if not p then p=profile(name,{});db.people[name]=p end
    return p
end
local function addEvent(kind,p,at,zone,action,sub,position,batch)
    local db=ensure();db.serial=db.serial+1
    local e=mapPosition({seq=db.serial,kind=kind,name=p.name,at=at,zone=zone,subZone=subZone(zone,sub),stamp=stamp(at),class=p.class,className=p.className,level=p.level,action=action},position)
    p.lastSeq=e.seq
    if batch and S.Session and S.Session.OnJournal then S.Session:OnJournal(kind,p.encounterKnown) end
    if batch then batch[#batch+1]=e;return e end
    -- Single additions (note, watch, attack, stealth) are pruned by
    -- their caller after profile membership has been finalized.
    table.insert(db.events,1,e)
    return e
end
-- The model may discover a whole raid in one refresh. Move the retained
-- suffix once, preserving the exact order and cap of repeated front inserts.
local function prependBatch(events,batch,maximum)
    local n=#batch
    if n==0 then return end
    local size=#events
    local retained=maximum>0 and math.min(size+n,maximum) or size+n
    for i=retained,n+1,-1 do events[i]=events[i-n] end
    for i=1,math.min(retained,n) do events[i]=batch[n-i+1] end
    for i=retained+1,size do events[i]=nil end
end

-- Presence is a disposable public snapshot. Never attach it to M.db or copy
-- the source Model object: it may contain health, GUIDs and private unit handles.
local function updatePresence(records,mono)
    local live={}
    for _,raw in ipairs(records) do
        local r=object(raw);local name=r and S.Text(field(r,"name"))
        local active=r and field(r,"active")
        if name and S.ValidName(name) and field(r,"demo")~=true and (active==true or active==false) then
            local state=active and "live" or "stale"
            local prior=live[name]
            if not prior or (state=="live" and prior.state~="live") then
                local lostAt=not active and S.Number(field(r,"lostAt")) or nil
                local remaining=not active and S.Number(field(r,"remaining")) or nil
                local retention=S.Number(S.db.retention) or (S.defaults and S.Number(S.defaults.retention)) or 60
                if lostAt then lostAt=math.min(mono,lostAt) end
                if remaining then remaining=math.max(0,math.min(120,remaining)) end
                if not active and not lostAt and remaining then lostAt=mono-math.max(0,retention-remaining) end
                live[name]={state=state,lostAt=lostAt,
                    expiresAt=not active and ((remaining and mono+remaining) or (lostAt and lostAt+retention)) or nil,
                    source=clean(field(r,"source"),32),targetsMe=active and field(r,"targetsMe")==true or false}
            elseif prior.state=="live" and active then
                prior.targetsMe=prior.targetsMe or field(r,"targetsMe")==true
            end
        end
    end
    local changed=false
    for name,p in pairs(live) do
        local previous=M.live[name]
        if not previous or previous.state~=p.state or previous.source~=p.source or previous.targetsMe~=p.targetsMe then changed=true;break end
    end
    -- Once missing, a session needs no work until that name returns. Walk
    -- the previous visible/stale rows, never all names seen since login.
    for name,p in pairs(M.live) do
        local current=live[name]
        if not current then changed=true end
        if p.state=="live" and (not current or current.state~="live") then
            local rt=M.runtime[name]
            if rt then rt.missing=true end
        end
    end
    M.live=live
    if changed then M.liveRevision=M.liveRevision+1 end
end

function M.Presence(name)
    if not S.ValidName(name) then return {state="archive",targetsMe=false} end
    local p=M.live[name]
    if not p then return {state="archive",targetsMe=false} end
    local result={state=p.state,targetsMe=p.targetsMe,source=p.source}
    if p.state=="stale" then
        local now=S.Now()
        if p.expiresAt and now>=p.expiresAt then return {state="archive",targetsMe=false} end
        result.age=p.lostAt and math.max(0,math.floor(now-p.lostAt)) or nil
        result.remaining=p.expiresAt and math.max(0,math.ceil(p.expiresAt-now)) or nil
    end
    return result
end
local function rememberZone(p,zone,sub)
    if not zone then return false end
    local changed=p.lastZone~=zone or p.lastSubZone~=sub
    p.lastZone=zone;p.lastSubZone=sub
    for i,known in ipairs(p.zones) do
        if known==zone then
            if i>1 then table.remove(p.zones,i);table.insert(p.zones,1,zone) end
            return changed
        end
    end
    table.insert(p.zones,1,zone)
    local maximum=limits().zones
    while maximum>0 and #p.zones>maximum do table.remove(p.zones) end
    return true
end

-- A fully protected archive cannot admit ordinary newcomers. Cache only
-- this negative result, never a list of possible victims. A changed roster,
-- archive or social record invalidates it. Manual notes and marks can be
-- edited directly, so verify their exact values before reusing a refusal.
local function stillBlocked(db,cap)
    local hit=blockedPool
    if not hit then return false end
    blockedPool=nil
    if hit.db~=db or hit.cap~=cap or hit.revision~=M.revision or hit.live~=M.liveRevision
        or hit.relations~=S.db.relations or hit.recollections~=S.db.recollections then return false end
    local notes,watch=S.db.notes or {},S.db.watchlist or {}
    for name,value in pairs(hit.notes) do if S.Text(notes[name])~=value then return false end end
    for name in pairs(hit.watch) do if S.Public(watch[name])~=true then return false end end
    blockedPool=hit
    return true
end

function M.Update(records)
    local db=ensure();records=object(records) or {}
    local now,mono=wallNow(),S.Now();local changed=false;local needsPrune=false
    local cap=limits()
    updatePresence(records,mono)
    local zone,sub=S.LocationSnapshot()
    local position,captured
    local seen,batch={},{}
    local size -- Count only when a new identity actually needs admission.
    -- Inactive profiles cannot change recency during this refresh. Order
    -- them once on demand, then check protection only as each one comes up
    -- for eviction. Do not retain this pool across changes to notes or tags.
    local inactive,allProtected
    local function oldest(important)
        if allProtected then return nil end
        if not inactive then
            inactive={}
            for name,p in pairs(db.people) do
                local presence=M.live[name]
                if not presence or presence.state~="live" then inactive[#inactive+1]=p end
            end
            table.sort(inactive,recencyLess)
        end
        local victim=inactive[#inactive]
        while victim and protectedName(victim.name) do
            inactive[#inactive]=nil;victim=inactive[#inactive]
        end
        if not victim and not blockedPool and not changed then
            local pool={db=db,cap=cap.people,size=size,revision=M.revision,live=M.liveRevision,
                relations=S.db.relations,recollections=S.db.recollections,notes={},watch={}}
            for name in pairs(db.people) do
                local note=field(S.db.notes,name)
                if S.Text(note) then pool.notes[name]=note end
                if field(S.db.watchlist,name)==true then pool.watch[name]=true end
            end
            blockedPool=pool
        end
        -- A personally marked newcomer may also displace an ordinary live
        -- record. Recheck this much smaller set because a profile earlier
        -- in the same scan may just have received a new sequence number.
        if important then
            for name,presence in pairs(M.live) do
                local p=db.people[name]
                if p and presence.state=="live" and (not victim or recencyLess(victim,p))
                    and not protectedName(name) then victim=p end
            end
            if not victim then allProtected=true end
        end
        if victim and inactive[#inactive]==victim then inactive[#inactive]=nil end
        return victim
    end
    local function admit(name)
        if db.people[name] then return db.people[name] end
        if cap.people>0 and not size then
            if stillBlocked(db,cap.people) then
                size=blockedPool.size;inactive={}
            else
                size=0;for _ in pairs(db.people) do size=size+1 end
            end
        end
        if cap.people>0 and size>=cap.people then
            local victim=oldest(protectedName(name))
            if not victim then return nil end
            evict(db,victim.name);size=size-1;changed=true;needsPrune=true
        end
        if size then size=size+1 end
        return getOrCreate(name)
    end
    for _,r in ipairs(records) do
        r=object(r)
        local name=r and S.Text(field(r,"name"))
        if name and S.ValidName(name) and field(r,"active")==true and field(r,"demo")~=true and not seen[name] then
            seen[name]=true
            local p=admit(name)
            if not p then
                r.previousEncounterAt=nil;r.previousEncounterZone=nil;r.previousEncounterSubZone=nil
                r.familiar=false;r.encounters=0;r.memoryFull=true
            else
            r.memoryFull=nil;r.previousEncounterAt=nil;r.previousEncounterZone=nil;r.previousEncounterSubZone=nil
            local priorCount=p.encounters
            local rt=M.runtime[name]
            local gap
            -- A paused scan is not proof that a continuously visible player left.
            if rt and rt.missing and mono>=rt.lastMono then gap=mono-rt.lastMono
            elseif not rt and now and p.lastSeen and now>=p.lastSeen then gap=now-p.lastSeen end
            local isNew=priorCount==0 or (gap and gap>=M.GAP) or false
            local oldZone,oldSubZone,oldSeen=p.lastZone,p.lastSubZone,p.lastSeen
            local class=normalizeClass(field(r,"class"));local className=clean(field(r,"className"),48)
            local guild=clean(field(r,"guild"),100);local level=S.Number(field(r,"level"))
            if class and class~=p.class then p.class=class;changed=true end
            if className and className~=p.className then p.className=className;changed=true end
            if guild and guild~=p.guild then p.guild=guild;changed=true end
            if level and level>=1 and level<=255 and math.floor(level)~=p.level then p.level=math.floor(level);changed=true end
            if isNew then
                p.encounters=p.encounters+1;p.encounterKnown=priorCount>0;p.encounterTargeted=false;p.encounterStart=now
                if priorCount==0 then p.firstSeen=now;p.firstZone=zone;p.firstSubZone=sub end
                r.previousEncounterAt=oldSeen;r.previousEncounterZone=oldZone;r.previousEncounterSubZone=oldSubZone
                if not captured then position=S.MapHistory and S.MapHistory.Capture();captured=true end
                addEvent("encounter",p,now,zone,nil,sub,position,batch);changed=true
            end
            if now then p.lastSeen=math.max(p.lastSeen or now,now) end
            if rememberZone(p,zone,sub) then changed=true end
            if field(r,"targetsMe")==true and not p.encounterTargeted then
                p.encounterTargeted=true;p.targets=math.min(p.encounters,p.targets+1)
                addEvent("target",p,now,zone,nil,sub,nil,batch);changed=true
            end
            r.familiar=p.encounterKnown;r.encounters=p.encounters
            M.runtime[name]={lastMono=mono}
            end
        end
    end
    local pruning=needsPrune or mono>=M.nextPrune
    prependBatch(db.events,batch,pruning and 0 or cap.events)
    if pruning then
        if trim(db,now,nil,needsPrune) then changed=true end
        M.nextPrune=mono+60
    end
    if changed then M.revision=M.revision+1 end
end

local function presentProfile(name,p)
    local metadata=S.Relations and S.Relations.Profile(name)
    if not metadata then return p end
    local merged
    for _,key in ipairs({"class","className","guild","level"}) do
        if p[key]==nil and metadata[key]~=nil then
            if not merged then merged={};for field,value in pairs(p) do merged[field]=value end end
            merged[key]=metadata[key]
        end
    end
    return merged or p
end
function M.Get(name)
    if not S.ValidName(name) then return nil end
    local p=ensure().people[name] or (protectedName(name) and profile(name,{}) or nil)
    return p and presentProfile(name,p) or nil
end
-- Capture/load already normalize location labels. Build this search-only
-- index from those plain strings once per archive revision, not per keystroke.
-- It includes old event locations even after the latest observation moves on.
local locationSearchCache
local function locationSearchIndex(db,people,fold)
    local relations=S.Relations
    local relationRevision=relations and relations.revision
    local relationSource=S.db and S.db.relations
    local relationSearch=relations and relations.LocationSearch
    local locale=S.Locale and S.Locale.active
    local hit=locationSearchCache
    if hit and hit.source==db and hit.settings==S.db and hit.events==db.events and hit.serial==db.serial
        and hit.revision==M.revision and hit.fold==fold and hit.locale==locale and hit.relations==relations
        and hit.relationRevision==relationRevision and hit.relationSource==relationSource and hit.relationSearch==relationSearch then return hit end
    local index={source=db,settings=S.db,events=db.events,serial=db.serial,revision=M.revision,fold=fold,locale=locale,
        relations=relations,relationRevision=relationRevision,relationSource=relationSource,relationSearch=relationSearch,text={}}
    local entries,seen={},{}
    local function append(name,value)
        if not value or value=="" then return end
        local unique=seen[name]
        if not unique then unique={};seen[name]=unique;entries[name]={} end
        if not unique[value] then unique[value]=true;entries[name][#entries[name]+1]=value end
    end
    local function place(name,zone,sub)
        if zone then append(name,sub and (zone.." / "..sub) or zone) end
    end
    for _,event in ipairs(db.events) do place(event.name,event.zone,event.subZone) end
    for name,p in pairs(people) do
        place(name,p.firstZone,p.firstSubZone);place(name,p.lastZone,p.lastSubZone)
        for _,zone in ipairs(p.zones or {}) do append(name,zone) end
        if relationSearch then append(name,relationSearch(name)) end
    end
    for name,values in pairs(entries) do index.text[name]=fold(table.concat(values," ")) end
    locationSearchCache=index
    return index
end
function M.People(query,watchedOnly)
    local db=ensure();local list={};query=clean(query,96) or ""
    local fold=S.Features and S.Features.Fold or string.lower
    query=fold(query)
    local people={}
    for name,p in pairs(db.people) do people[name]=p end
    for name in pairs(S.db.watchlist or {}) do
        if S.ValidName(name) and protectedName(name) and not people[name] then people[name]=profile(name,{}) end
    end
    for name in pairs(S.db.notes or {}) do
        if S.ValidName(name) and protectedName(name) and not people[name] then people[name]=profile(name,{}) end
    end
    local authored=recollectionIndex()
    for name in pairs(authored.byName) do if not people[name] then people[name]=profile(name,{}) end end
    if S.Relations then
        for _,name in ipairs(S.Relations.Names()) do
            if not people[name] then people[name]=profile(name,S.Relations.Profile(name) or {}) end
        end
    end
    local locations=query~="" and locationSearchIndex(db,people,fold).text or nil
    for name,p in pairs(people) do
        p=presentProfile(name,p)
        local matches=not watchedOnly or (S.db.watchlist and S.db.watchlist[name]==true)
        if matches and query~="" then
            -- Most location queries can use the cached result directly. Other
            -- search fields remain live, including unsaved/current notes.
            matches=locations[name] and locations[name]:find(query,1,true)
            if not matches then
                local haystack=name.." "..(p.className or "").." "..(S.ClassName and S.ClassName(p.class,p.className) or "").." "..(p.guild or "")
                    .." "..(cleanNote(field(object(S.db.notes),name)) or "").." "..(authored.text[name] or "")
                if S.Relations then haystack=haystack.." "..S.Relations.Text(name) end
                matches=fold(haystack):find(query,1,true)
            end
        end
        if matches then list[#list+1]=p end
    end
    table.sort(list,function(a,b)
        if (a.lastSeen or 0)~=(b.lastSeen or 0) then return (a.lastSeen or 0)>(b.lastSeen or 0) end
        return a.name<b.name
    end)
    return list
end
function M.StorageStats()
    -- Count stored profiles, not the virtual names supplied by notes/marks.
    -- This is deliberately read-only, including before Initialize().
    local db=object(M.db)
    local people=db and object(field(db,"people")) or {}
    local events=db and object(field(db,"events")) or {}
    local cap=limits()
    local stats={people=0,events=#events,zones=0,maxPeople=cap.people,maxEvents=cap.events,maxZones=cap.zones,maxDays=cap.days,unsavedActive=0}
    for name,p in pairs(people) do
        if S.ValidName(name) and object(p) then stats.people=stats.people+1;stats.zones=stats.zones+#(object(p.zones) or {}) end
    end
    for name,p in pairs(M.live or {}) do
        if S.ValidName(name) and field(object(p),"state")=="live" and not object(field(people,name)) then
            stats.unsavedActive=stats.unsavedActive+1
        end
    end
    stats.full=reached(stats.people,stats.maxPeople) or reached(stats.events,stats.maxEvents)
    stats.peopleOverflow=cap.people>0 and math.max(0,stats.people-cap.people) or 0
    stats.contacts=0;stats.deaths=0;stats.maxContacts=cap.contacts;stats.maxDeaths=cap.deaths
    local relations=object(field(object(S.db),"relations"))
    for _,contact in pairs(object(field(relations,"people")) or {}) do
        contact=object(contact)
        if contact then stats.contacts=stats.contacts+1;stats.deaths=stats.deaths+#(object(field(contact,"deaths")) or {}) end
    end
    local authored=M.RecollectionStats()
    stats.recollections=authored.count;stats.maxRecollections=authored.max;stats.recollectionsOverLimit=authored.overLimit
    return stats
end
local function storagePreferences(values)
    local db=object(S.db)
    if not db then return nil,L("Дневник пока не готов. Открой его после загрузки.") end
    values=object(values)
    if not values then return nil,L("Укажи целые числа от 0 до 1000000. 0 означает без лимита.") end
    local preferences={};for key,value in pairs(db) do preferences[key]=value end
    for short,key in pairs(S.STORAGE_KEYS) do
        local raw=field(values,key)
        if raw==nil then raw=field(values,short) end
        if raw~=nil then
            local value=S.Number(raw)
            if not value or value<0 or value>1000000 or value~=math.floor(value) then
                return nil,L("Укажи целые числа от 0 до 1000000. 0 означает без лимита.")
            end
            preferences[key]=value
        end
    end
    return preferences
end
local function storagePreview(preferences,now)
    -- A shallow profile copy with independent zone lists is enough: pruning
    -- only removes map/array entries, never changes event or authored contents.
    local source=object(M.db) or object(field(object(S.db),"memory")) or {}
    local copy={people={},events={}}
    for name,raw in pairs(object(field(source,"people")) or {}) do
        local p={};for key,value in pairs(raw) do p[key]=value end
        p.zones={};for i,zone in ipairs(raw.zones or {}) do p.zones[i]=zone end
        copy.people[name]=p
    end
    for i,event in ipairs(object(field(source,"events")) or {}) do copy.events[i]=event end
    local _,preview=trim(copy,now,preferences)
    return preview
end
function M.PreviewStorageLimits(values)
    local preferences,message=storagePreferences(values)
    if not preferences then return {peopleRemoved=0,eventsRemoved=0,zonesRemoved=0,requiresConfirmation=false,invalid=true,message=message} end
    return storagePreview(preferences,wallNow())
end
function M.ApplyStorageLimits(values,confirmed)
    local preferences,message=storagePreferences(values)
    if not preferences then return false,message end
    local now=wallNow()
    local preview=storagePreview(preferences,now)
    if preview.requiresConfirmation and confirmed~=true then
        return false,L("Сокращение архива удалит старые наблюдения. Подтверди применение."),preview
    end
    -- No setting or archive mutation occurs until validation and the current
    -- deletion preview have passed. Personal records use admission-only caps.
    for _,key in pairs(S.STORAGE_KEYS) do S.db[key]=preferences[key] end
    if M.db then
        trim(M.db,now,S.db)
        M.revision=M.revision+1
    else M.Initialize() end
    M.nextPrune=S.Now()+60
    return true,nil,preview
end

function M.SetPersistence(enabled)
    ensure();S.db.rememberJournal=enabled==true
    S.db.memory=S.db.rememberJournal and M.db or {}
    M.revision=M.revision+1
end
function M.Clear()
    blockedPool=nil
    M.db={schema=1,people={},events={},serial=0};M.data=M.db;M.runtime={};M.live={};M.liveRevision=M.liveRevision+1
    S.db.memory=S.db.rememberJournal~=false and M.db or {}
    M.nextPrune=0;M.revision=M.revision+1
end
local timelineCache
local function timelineIndex()
    local db=ensure()
    -- Serial catches additions inside an update before its public revision is
    -- advanced. A changed event array catches pruning in that same interval.
    if timelineCache and timelineCache.source==db and timelineCache.events==db.events
        and timelineCache.serial==db.serial and timelineCache.revision==M.revision then return timelineCache end
    local index={source=db,events=db.events,serial=db.serial,revision=M.revision,byName={}}
    for _,event in ipairs(db.events) do
        local entries=index.byName[event.name]
        if not entries then entries={};index.byName[event.name]=entries end
        entries[#entries+1]=event
    end
    timelineCache=index
    return index
end
function M.Timeline(name)
    if name~=nil and not S.ValidName(name) then return {} end
    local index=timelineIndex();local list={}
    for _,event in ipairs(name and (index.byName[name] or {}) or index.events) do
        local copy={};for key,value in pairs(event) do copy[key]=value end
        list[#list+1]=copy
    end
    return list
end
function M.Mark(kind,name)
    kind=S.Text(kind)
    if not kind or (kind~="note" and kind~="watch" and kind~="unwatch") or not S.ValidName(name) then return false end
    local p=getOrCreate(name)
    local action=kind=="note" and (cleanNote(field(object(S.db.notes),name)) and "updated" or "removed") or nil
    local zone,sub=S.LocationSnapshot()
    addEvent(kind,p,wallNow(),zone,action,sub)
    trim(M.db,wallNow());M.revision=M.revision+1
    return true
end
function M.Attack(name,evidence)
    -- Blacklist validates the hostile action and groups combat-log repetitions
    -- before calling this API. An attack is not a live-unit sighting, a kill,
    -- or proof of who initiated the fight.
    if not S.ValidName(name) then return false end
    evidence=object(evidence)
    local event=evidence and attackEvent(field(evidence,"event"))
    if not event then return false end
    local db=ensure();local p=db.people[name]
    if not p then
        local size=0;for _ in pairs(db.people) do size=size+1 end
        if reached(size,limits().people) then
            local victim
            for old,candidate in pairs(db.people) do
                local presence=M.live[old]
                if not protectedName(old) and (not presence or presence.state~="live") then
                    if not victim or recencyLess(victim,candidate) then victim=candidate end
                end
            end
            -- Retain all important/current dossiers. The independently saved
            -- blacklist metadata remains useful when the history is full.
            if not victim then return false end
            evict(db,victim.name)
        end
        p=getOrCreate(name)
    end
    local e=addEvent("attack",p,epoch(field(evidence,"at")),clean(field(evidence,"zone"),100),nil,field(evidence,"subZone"))
    e.event=event;e.spell=clean(field(evidence,"spell"),100)
    trim(db,wallNow(),nil,true);M.revision=M.revision+1
    return true
end
function M.RecordStealth(record,stealthKind,spellID)
    -- The event owner validates the public caster. Persist only its factual
    -- snapshot; no target lookup, encounter increment or social inference.
    record=object(record);stealthKind=S.Text(stealthKind);spellID=S.Number(spellID)
    local name=record and S.Text(field(record,"name"))
    if not S.ValidName(name) or field(record,"active")~=true or field(record,"demo")==true
        or not spellID or stealthSpells[spellID]~=stealthKind then return false end
    local db=ensure();local mono=S.Now()
    M.stealthRecent=M.stealthRecent or {}
    for key,at in pairs(M.stealthRecent) do if mono<at or mono-at>30 then M.stealthRecent[key]=nil end end
    local key=name..":"..spellID
    local previous=M.stealthRecent[key]
    if previous and mono>=previous and mono-previous<1 then return false end
    local p=db.people[name]
    if not p then
        local size=0;for _ in pairs(db.people) do size=size+1 end
        if reached(size,limits().people) then return false end
        p=getOrCreate(name)
    end
    local zone,sub=S.LocationSnapshot()
    local position=S.MapHistory and S.MapHistory.Capture()
    local e=addEvent("stealth",p,wallNow(),zone,nil,sub,position)
    e.stealthKind=stealthKind;e.spellID=spellID
    e.class=normalizeClass(field(record,"class"));e.className=clean(field(record,"className"),48)
    local level=S.Number(field(record,"level"))
    e.level=level and level>=1 and level<=255 and math.floor(level) or nil
    M.stealthRecent[key]=mono
    trim(db,wallNow());M.revision=M.revision+1
    return true
end
function M.Age(at)
    at=epoch(at)
    if not at then return L("время не записано") end
    local now=wallNow()
    if not now or at>now then return clean(S.Read(date,"%d.%m.%Y",at),32) or L("дата недоступна") end
    local seconds=now-at
    if seconds<60 then return L("только что") end
    if seconds<3600 then return math.floor(seconds/60)..L(" мин назад") end
    if seconds<86400 then return math.floor(seconds/3600)..L(" ч назад") end
    if seconds<172800 then return L("день назад") end
    if seconds<7*86400 then return math.floor(seconds/86400)..L(" дн назад") end
    return clean(S.Read(date,"%d.%m.%Y",at),32) or L("более недели назад")
end
function M.DescribeEvent(e)
    e=object(e)
    if not e then return "" end
    local kind=S.Text(field(e,"kind"));local zone=location(field(e,"zone"),field(e,"subZone"))
    if kind=="encounter" then return L("Встреча")..(zone and (": "..zone) or L(" в неизвестной зоне")) end
    if kind=="target" then return L("Выбрал тебя целью") end
    if kind=="stealth" then return L("Обнаружено применение скрытности") end
    if kind=="watch" then return L("Ты пометил игрока как опасного") end
    if kind=="unwatch" then return L("Ты снял метку опасности") end
    if kind=="note" then return field(e,"action")=="removed" and L("Ты удалил заметку") or L("Ты обновил заметку") end
    if kind=="attack" then
        local spell=clean(field(e,"spell"),100)
        return L("Атака по тебе в открытом мире")..(spell and (": "..spell) or "")
    end
    if kind=="death" then
        local victim=clean(field(e,"victimName"),64)
        return L("Подтверждённая смерть")..(victim and (": "..victim) or L(" твоего персонажа"))
    end
    return L("Запись о встрече")
end
function M.EventProvenance(e)
    local kind=S.Text(field(object(e),"kind"))
    if kind=="attack" then return L("Сохранённое подтверждение атаки") end
    if kind=="death" then return L("Подтверждённый источник смерти") end
    if kind=="stealth" then return L("Событие скрытности клиента") end
    if kind=="note" or kind=="watch" or kind=="unwatch" then return L("Твоё действие") end
    if kind=="encounter" or kind=="target" then return L("Наблюдение клиента") end
    return L("Сохранённая запись")
end

local episodeCache
local function episodesIndex()
    local db=ensure()
    if episodeCache and episodeCache.source==db and episodeCache.events==db.events and episodeCache.revision==M.revision then return episodeCache end
    local index={source=db,events=db.events,revision=M.revision,all={},byName={},attacks={}}
    local active,ids={},{}
    local function start(e)
        local base=e.name..":"..e.seq
        ids[base]=(ids[base] or 0)+1
        local episode={id=base..(ids[base]>1 and (":"..ids[base]) or ""),kind="episode",name=e.name,
            seq=e.seq,at=e.at,startedAt=e.at,zone=e.zone,subZone=e.subZone,events={},count=0,origin=e.kind,provenance=M.EventProvenance(e)}
        index.all[#index.all+1]=episode
        return episode
    end
    -- Archive sequence is the observation order, even after a clock rollback.
    -- A target belongs to the latest recorded encounter, never creates one.
    -- Each attack already represents a separately classified attack episode;
    -- neither it nor a user's edit can merge two actual encounters.
    for i=#db.events,1,-1 do
        local e=db.events[i]
        local copy={seq=e.seq,name=e.name,kind=e.kind,at=e.at,zone=e.zone,subZone=e.subZone,stamp=e.stamp,
            class=e.class,className=e.className,level=e.level,action=e.action,event=e.event,spell=e.spell,
            stealthKind=e.stealthKind,spellID=e.spellID,mapID=e.mapID,mapX=e.mapX,mapY=e.mapY}
        copy.provenance=M.EventProvenance(copy)
        local episode
        if e.kind=="encounter" then
            episode=start(e);active[e.name]=episode
        elseif e.kind=="target" and active[e.name] then
            episode=active[e.name]
        else episode=start(e) end
        if e.kind=="attack" then index.attacks[e.name]=true end
        table.insert(episode.events,1,copy);episode.count=episode.count+1
        episode.seq=e.seq;episode.at=e.at
        if e.zone then episode.zone=e.zone;episode.subZone=e.subZone end
    end
    if S.Relations then
        for _,name in ipairs(S.Relations.Names()) do
            for _,d in ipairs(S.Relations.Deaths(name)) do
                local e={kind="death",name=name,at=d.at,zone=d.zone,subZone=d.subZone,victimName=d.victimName,spell=d.spell,source=d.source,
                    seq=0,provenance=L("Подтверждённый источник смерти")}
                index.all[#index.all+1]={id="death:"..d.id,kind="episode",origin="death",name=name,seq=0,at=d.at,startedAt=d.at,
                    zone=d.zone,subZone=d.subZone,events={e},count=1,provenance=e.provenance}
            end
        end
    end
    for _,episode in ipairs(index.all) do
        if episode.origin=="encounter" then
            local place=location(episode.zone,episode.subZone)
            episode.title=L("Встреча")..(place and (" / "..place) or "")
            episode.summary=episode.count>1 and L("Во время этой встречи выбрал тебя целью. Выбор цели не подтверждает атаку.")
                or L("Записано наблюдение игрока. Подробности доступны при раскрытии.")
        else
            episode.title=M.DescribeEvent(episode.events[1])
            if episode.origin=="target" then episode.summary=L("Выбор тебя целью. Начало встречи не сохранилось; это не подтверждение атаки.")
            elseif episode.origin=="attack" then episode.summary=L("Сохранено действие против тебя. Кто начал бой и чем он закончился, эта запись не устанавливает.")
            elseif episode.origin=="stealth" then episode.summary=L("Публичное применение способности. Оно не подтверждает нападение или продолжающееся присутствие.")
            elseif episode.origin=="death" then
                local e=episode.events[1]
                episode.summary=(e.source=="party_kill" and L("Точное событие убийства") or L("Подтверждённый отчёт о смерти"))
                    ..(e.spell and (" / "..e.spell) or "")..L(". Кто начал бой, не установлено.")
            else episode.summary=L("Личное действие в досье. Оно не добавляет наблюдений или встреч.") end
        end
    end
    table.sort(index.all,function(a,b)
        -- Death confirmations live outside the optional observation archive;
        -- their IDs and epochs cannot be compared with its local sequence.
        if (a.at or 0)~=(b.at or 0) then return (a.at or 0)>(b.at or 0) end
        if a.seq~=b.seq then return a.seq>b.seq end
        return a.id<b.id
    end)
    for _,episode in ipairs(index.all) do
        local list=index.byName[episode.name] or {};index.byName[episode.name]=list
        list[#list+1]=episode
    end
    episodeCache=index
    return index
end
function M.Episodes(name)
    local specified=type(name)~="nil";name=S.Text(name)
    if specified and not S.ValidName(name) then return {} end
    local index=episodesIndex()
    return name and (index.byName[name] or {}) or index.all
end
local function hasAttack(name)
    local automatic=object(field(object(S.db.blacklist),name))
    if automatic and attackEvent(field(automatic,"event")) and count(field(automatic,"count"))>0 then return true end
    return episodesIndex().attacks[name]==true
end
function M.SummaryText(name)
    local p=M.Get(name)
    if not p then return L("Истории встреч пока нет. Она начнётся, когда игрок появится рядом.") end
    if p.encounters==0 then
        if hasAttack(name) then return L("Зафиксирована атака по тебе в открытом мире. Встреч в живом списке пока не записано.") end
        if S.Relations and S.Relations.Has(name,"killed") then return L("Есть подтверждённая запись о смерти твоего персонажа. Встреч в живом списке пока не записано.") end
        return L("Ты сохранил этого игрока. Подтверждённых наблюдений пока нет.")
    end
    local parts={}
    if p.firstZone then parts[#parts+1]=L("Первая встреча: ")..location(p.firstZone,p.firstSubZone)..(p.firstSeen and (", "..M.Age(p.firstSeen)) or "").."."
    else parts[#parts+1]=L("Место первой встречи не записано.") end
    parts[#parts+1]=L("Встреч в дневнике: ")..p.encounters.."."
    if p.lastZone then parts[#parts+1]=L("Последний раз: ")..location(p.lastZone,p.lastSubZone)..", "..M.Age(p.lastSeen).."." end
    if p.targets>0 then parts[#parts+1]=L("Выбирал тебя целью во время встреч: ")..p.targets.."." end
    return table.concat(parts," ")
end

local summaryCache={}
local summaryRevision
function M.Summary(name)
    local p=M.Get(name)
    if not p then return {headline=L("Истории встреч пока нет"),lines={L("Сохранённых фактов об этом игроке нет.")},provenance=L("Нет сохранённых данных")} end
    if summaryRevision~=M.revision then summaryCache={};summaryRevision=M.revision end
    local note=cleanNote(field(object(S.db.notes),name))
    local watched=field(object(S.db.watchlist),name)==true
    local automatic=object(field(object(S.db.blacklist),name))
    local automaticRevision=S.Blacklist and S.Blacklist.revision
    local relationText=S.Relations and S.Relations.Text(name)
    local cached=summaryCache[name]
    if cached and cached.note==note and cached.watched==watched and cached.automatic==automatic
        and cached.automaticRevision==automaticRevision and cached.recollections==M.recollectionRevision and cached.relations==relationText then return cached.result end
    local authored=M.Recollections(name)
    local attack=hasAttack(name)
    local death=S.Relations and S.Relations.Has(name,"killed")
    local result={lines={},provenance=L("Наблюдение клиента"),relations=relationText}
    if attack then result.headline=L("Зафиксирована атака по тебе")
    elseif p.encounters>1 then result.headline=L("Знакомый игрок / встреч: ")..p.encounters
    elseif p.encounters==1 then result.headline=L("Одна записанная встреча")
    elseif death then result.headline=L("Сохранён подтверждённый факт")
    elseif #authored>0 then result.headline=L("Личное воспоминание об игроке")
    else result.headline=L("Ты сохранил этого игрока") end
    if watched then
        result.reason=S.Blacklist and clean(S.Read(S.Blacklist.Summary,name),1200)
        if not result.reason then result.reason=L("Твоя метка в чёрном списке. Сама метка не подтверждает нападение.") end
    end
    if note then result.lines[#result.lines+1]=L("Твоя заметка: ")..note end
    if p.encounters>0 then
        result.lines[#result.lines+1]=L("Первая встреча: ")..(location(p.firstZone,p.firstSubZone) or L("место не записано"))
            ..(p.firstSeen and (" / "..stamp(p.firstSeen)) or L(" / время не записано")).."."
        if p.encounters>1 then
            result.lines[#result.lines+1]=L("Последнее место наблюдения: ")..(location(p.lastZone,p.lastSubZone) or L("не записано")).."."
        elseif p.targets>0 then
            result.lines[#result.lines+1]=L("Выбирал тебя целью. Это не подтверждение атаки.")
        end
    else
        result.lines[#result.lines+1]=(attack or death) and L("Встреч в живом списке пока не записано.") or L("Подтверждённых наблюдений пока нет.")
    end
    if #authored>0 and #result.lines<3 then
        result.lines[#result.lines+1]=L("Твоих воспоминаний: ")..#authored..L(". Последнее: ")..L(stamp(authored[1].at)).."."
    end
    if #result.lines==0 then result.lines[1]=L("Подтверждённых наблюдений пока нет.") end
    if attack then result.provenance=L("Сохранённое подтверждение атаки") end
    if death then result.provenance=L("Подтверждённая смерть твоего персонажа") end
    if p.encounters==0 and not attack and not death and S.Relations and S.Relations.HasAny(name) then result.provenance=L("Твоя отметка") end
    if note or #authored>0 or watched then
        result.provenance=(p.encounters>0 or attack or death) and (result.provenance..L(" / Записано тобой")) or L("Записано тобой")
    end
    summaryCache[name]={note=note,watched=watched,automatic=automatic,automaticRevision=automaticRevision,
        recollections=M.recollectionRevision,relations=relationText,result=result}
    return result
end

function M.Export(name)
    local p=M.Get(name)
    if not p then return nil end
    local lines={L("GANKMARK / ДОСЬЕ"),p.name}
    local identity={S.ClassName and S.ClassName(p.class,p.className) or p.className or L("Класс неизвестен")}
    if p.level then identity[#identity+1]=p.level..L(" ур.") end
    if p.guild then identity[#identity+1]=p.guild end
    lines[#lines+1]=table.concat(identity," / ")
    local presence=M.Presence(name)
    if presence.state=="live" then
        lines[#lines+1]=L("Сейчас: есть свежие данные")..(presence.targetsMe and L("; выбрал тебя целью") or "")
    elseif presence.state=="stale" then
        lines[#lines+1]=L("Сейчас: свежих данных нет")..(presence.age and (L("; снимку ")..presence.age..L(" с")) or "")
    else lines[#lines+1]=L("Сейчас: архив; свежего наблюдения нет") end
    lines[#lines+1]=L("Чёрный список: ")..(field(object(S.db.watchlist),name)==true and L("да") or L("нет"))
    local blacklist=S.Blacklist and clean(S.Read(S.Blacklist.Summary,name),1200)
    if blacklist then lines[#lines+1]=blacklist end
    local summary=M.Summary(name)
    lines[#lines+1]=L("Кратко: ")..summary.headline
    lines[#lines+1]=L("Основание: ")..summary.provenance
    if S.Relations then
        local tags=S.Relations.Tags(name)
        if #tags>0 then
            lines[#lines+1]=L("ОТНОШЕНИЯ И СОХРАНЁННЫЕ ФАКТЫ")
            local origins={manual=L("Твоя отметка"),observation=L("Наблюдение клиента"),confirmed=L("Подтверждённый источник")}
            for _,tag in ipairs(tags) do
                local detail=tag.detail
                if tag.key=="killed" and S.Relations.DeathText then
                    local history=S.Relations.DeathText(name)
                    detail=tag.summary or detail
                    if history~="" then detail=detail..L("\n\nСохранённые подтверждения:\n")..history end
                end
                lines[#lines+1]=tag.label.." / "..(origins[tag.source] or L("Сохранённые данные"))..": "..detail
            end
        end
    end
    if p.encounters>0 then
        lines[#lines+1]=L("Первая встреча: ")..exact(p.firstSeen).." / "..(location(p.firstZone,p.firstSubZone) or L("место не записано"))
        lines[#lines+1]=L("Последнее наблюдение: ")..exact(p.lastSeen).." / "..(location(p.lastZone,p.lastSubZone) or L("место не записано"))
        lines[#lines+1]=L("Всего встреч в досье: ")..p.encounters
        lines[#lines+1]=L("Встреч с выбором тебя целью: ")..p.targets
    elseif hasAttack(name) or (S.Relations and S.Relations.Has(name,"killed")) then lines[#lines+1]=L("Встреч в живом списке пока не записано.")
    else lines[#lines+1]=L("Подтверждённых наблюдений пока нет.") end
    lines[#lines+1]=""
    lines[#lines+1]=L("ТЕКУЩАЯ ЗАМЕТКА")
    lines[#lines+1]=cleanNote(field(object(S.db.notes),name)) or L("Заметки нет.")
    lines[#lines+1]=""
    local recollections=M.Recollections(name)
    lines[#lines+1]=L("ЛИЧНЫЕ ВОСПОМИНАНИЯ / записей: ")..#recollections
    lines[#lines+1]=L("Записано тобой. Это авторский текст, а не автоматически подтверждённые события.")
    if #recollections==0 then lines[#lines+1]=L("Воспоминаний пока нет.") end
    for _,entry in ipairs(recollections) do
        lines[#lines+1]=exact(entry.at).." / "..(location(entry.zone,entry.subZone) or L("место не записано"))
        lines[#lines+1]=entry.text
        if entry.editedAt then lines[#lines+1]=L("Отредактировано: ")..exact(entry.editedAt) end
        lines[#lines+1]=""
    end
    lines[#lines+1]=""
    local timeline=M.Timeline(name)
    lines[#lines+1]=L("СОХРАНЁННАЯ ХРОНИКА / записей: ")..#timeline
    if #timeline==0 then lines[#lines+1]=L("Записей пока нет.") end
    for _,e in ipairs(timeline) do
        local place=location(e.zone,e.subZone)
        lines[#lines+1]=exact(e.at).." / "..M.DescribeEvent(e)..(e.kind~="encounter" and place and (" / "..place) or "").." / "..M.EventProvenance(e)
    end
    lines[#lines+1]=""
    lines[#lines+1]=L("Даты по локальному времени клиента. Хроника ограничена сохранёнными наблюдениями; выбор цели не означает атаку или победу.")
    return table.concat(lines,"\n")
end
