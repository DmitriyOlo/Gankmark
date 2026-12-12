local _,S=...
local L=S.L or function(text) return text end
local R={revision=0,MAX_PEOPLE=0,MAX_DEATHS=0,MAX_DEATH_IDS=600}
S.Relations=R
local manual={favorite="Избранное",friend="Приятель",helpful="Помогал",rival="Соперник"}
local order={"favorite","friend","helpful","rival"}
local sources={party_kill="Событие убийства с точной жертвой",death_recap="Подтверждённый отчёт о смерти"}
local attacks={SWING_DAMAGE=true,RANGE_DAMAGE=true,SPELL_DAMAGE=true,SPELL_PERIODIC_DAMAGE=true,DAMAGE_SHIELD=true,DAMAGE_SPLIT=true,
    SWING_MISSED=true,RANGE_MISSED=true,SPELL_MISSED=true,DAMAGE_SHIELD_MISSED=true,SPELL_AURA_APPLIED=true,SPELL_AURA_REFRESH=true,SPELL_INTERRUPT=true}
local classes={WARRIOR=true,ROGUE=true,MAGE=true,WARLOCK=true,PRIEST=true,DRUID=true,HUNTER=true,SHAMAN=true,PALADIN=true}
local function obj(value) value=S.Public(value);return type(value)=="table" and value or nil end
local function get(t,key) return t and S.Public(t[key]) or nil end
local function arrayItems(value)
    value=obj(value) or {}
    local keys,items={},{}
    for key in pairs(value) do
        local index=S.Number(key)
        if index and index>=1 and index==math.floor(index) then keys[#keys+1]=index end
    end
    table.sort(keys)
    for _,key in ipairs(keys) do items[#items+1]=value[key] end
    return items
end
local function text(value,limit)
    value=S.Text(value);if not value then return nil end
    value=S.CleanText(value,limit);return value~="" and value or nil
end
local function at(value)
    value=S.Number(value)
    return value and value>=946684800 and value<=4102444800 and math.floor(value) or nil
end
local function number(value) return math.max(0,math.min(100000000,math.floor(S.Number(value) or 0))) end
local function guid(value)
    value=S.Text(value)
    return value and #value<=128 and value:match("^Player%-%w[%w%-]*$") and value or nil
end
local function deathID(value)
    value=S.Public(value)
    if type(value)=="number" then value=S.Number(value);value=value and value>=0 and value==math.floor(value) and tostring(value) or nil end
    value=S.Text(value)
    return value and #value<=160 and not value:find("[%c|]") and value or nil
end
local function stamp(value)
    return value and text(S.Read(date,"%d.%m.%Y %H:%M",value),40) or L("дата не записана")
end
local function metadata(into,raw)
    local class=S.Text(get(raw,"class"));if class and classes[class] then into.class=class end
    local level=S.Number(get(raw,"level"));if level and level>=1 and level<=255 then into.level=math.floor(level) end
    for key,limit in pairs({className=48,guild=100}) do local value=text(get(raw,key),limit);if value then into[key]=value end end
end
local function anyTags(p)
    local tags=obj(get(p,"tags"))
    for _,key in ipairs(order) do if get(tags,key)==true then return true end end
    return false
end
local function meaningful(p)
    return p and (get(p,"remembered")==true or anyTags(p) or number(get(p,"deathCount"))>0)
end
local function recent(a,b)
    if a.at~=b.at then return a.at>b.at end
    return a.id>b.id
end
local function trimIDs(store)
    table.sort(store.deathIds,recent)
    while #store.deathIds>R.MAX_DEATH_IDS do
        local gone=table.remove(store.deathIds)
        store.prunedBefore=math.max(store.prunedBefore or 0,gone.at)
    end
end
local function storageLimits(preferences)
    local limits=S.GetStorageLimits and S.GetStorageLimits(preferences) or {}
    return limits.contacts or R.MAX_PEOPLE,limits.deaths or R.MAX_DEATHS
end
local function cleanDeath(raw)
    raw=obj(raw);if not raw then return nil end
    local id=deathID(get(raw,"id"));local time=at(get(raw,"at"));local victim=guid(get(raw,"victimGUID"))
    local source=S.Text(get(raw,"source"))
    if not id or not time or not victim or not source or not sources[source] then return nil end
    local name=S.Text(get(raw,"victimName"));if not S.ValidName(name) then name=nil end
    local zone,subZone=S.LocationParts(get(raw,"zone"),get(raw,"subZone"))
    local result={id=id,at=time,victimGUID=victim,victimName=name,zone=zone,subZone=subZone,source=source,spell=text(get(raw,"spell"),100)}
    local position=S.MapHistory and S.MapHistory.Position(raw)
    if position then result.mapID=position.mapID;result.mapX=position.mapX;result.mapY=position.mapY end
    return result
end
local function cleanVictim(raw)
    raw=obj(raw);if not raw then return nil end
    local first,last=at(get(raw,"firstAt")),at(get(raw,"lastAt"))
    local count=number(get(raw,"count"));local source=S.Text(get(raw,"source"))
    if count<1 or not last or not source or not sources[source] then return nil end
    if first and first>last then first=nil end
    local name=S.Text(get(raw,"name"));if not S.ValidName(name) then name=nil end
    local zone,subZone=S.LocationParts(get(raw,"lastZone"),get(raw,"lastSubZone"))
    return {name=name,count=count,firstAt=first,lastAt=last,lastZone=zone,lastSubZone=subZone,source=source}
end
function R.Sanitize(input,preferences)
    input=obj(input) or {}
    local out={people={},deathIds={},prunedBefore=at(get(input,"prunedBefore"))}
    local ids={}
    for _,raw in ipairs(arrayItems(get(input,"deathIds"))) do
        raw=obj(raw);local id=raw and deathID(get(raw,"id"));local time=raw and at(get(raw,"at"))
        if id and time and not ids[id] then ids[id]=true;out.deathIds[#out.deathIds+1]={id=id,at=time} end
    end
    for name,raw in pairs(obj(get(input,"people")) or {}) do
        name=S.Text(name);raw=obj(raw)
        if S.ValidName(name) and raw then
            local p={tags={},deaths={},victims={},deathCount=0}
            for _,key in ipairs(order) do if get(obj(get(raw,"tags")),key)==true then p.tags[key]=true end end
            if get(raw,"remembered")==true then p.remembered=true;p.rememberedAt=at(get(raw,"rememberedAt")) end
            metadata(p,raw)
            local victims={}
            for victim,v in pairs(obj(get(raw,"victims")) or {}) do
                victim=guid(victim);v=cleanVictim(v)
                if victim and v then victims[#victims+1]={guid=victim,value=v} end
            end
            table.sort(victims,function(a,b) if a.value.lastAt~=b.value.lastAt then return a.value.lastAt>b.value.lastAt end;return a.guid<b.guid end)
            for _,v in ipairs(victims) do p.victims[v.guid]=v.value end
            local deathSeen,rawCounts={},{}
            for _,d in ipairs(arrayItems(get(raw,"deaths"))) do
                d=cleanDeath(d)
                if d and not deathSeen[d.id] then
                    deathSeen[d.id]=true;p.deaths[#p.deaths+1]=d
                    rawCounts[d.victimGUID]=(rawCounts[d.victimGUID] or 0)+1
                    if not ids[d.id] then ids[d.id]=true;out.deathIds[#out.deathIds+1]={id=d.id,at=d.at} end
                    local v=p.victims[d.victimGUID]
                    if not v then v={count=0};p.victims[d.victimGUID]=v end
                    if v then
                        v.count=math.max(v.count,rawCounts[d.victimGUID]);v.firstAt=math.min(v.firstAt or d.at,d.at)
                        if not v.lastAt or d.at>=v.lastAt then v.lastAt=d.at;v.lastZone=d.zone;v.lastSubZone=d.subZone;v.source=d.source;v.name=d.victimName or v.name end
                    end
                end
            end
            table.sort(p.deaths,recent)
            for _,v in pairs(p.victims) do p.deathCount=math.min(100000000,p.deathCount+v.count) end
            if meaningful(p) then out.people[name]=p end
        end
    end
    -- Both limits are admission-only. Loading incoming preferences or lowering
    -- them must never erase valid personal choices or confirmed death evidence.
    trimIDs(out)
    return out
end
local empty={people={},deathIds={}}
local function store(preferences)
    local db=obj(preferences) or obj(S.db)
    return obj(get(db,"relations")) or empty
end
function R.HasAny(name,preferences)
    if not S.ValidName(name) then return false end
    return meaningful(obj(get(obj(get(store(preferences),"people")),name))) and true or false
end
function R.Profile(name)
    if not S.ValidName(name) then return nil end
    local p=obj(get(obj(get(store(),"people")),name))
    if not meaningful(p) then return nil end
    return {class=p.class,className=p.className,guild=p.guild,level=p.level}
end
function R.Names()
    local names={}
    for name,p in pairs(obj(get(store(),"people")) or {}) do if S.ValidName(name) and meaningful(obj(p)) then names[#names+1]=name end end
    table.sort(names);return names
end
function R.StorageStats(preferences)
    local maxPeople,maxDeaths=storageLimits(preferences)
    local count,deaths,deathsOverLimit=0,0,0
    for _,p in pairs(obj(get(store(preferences),"people")) or {}) do
        if meaningful(p) then
            count=count+1
            local total=#(obj(get(p,"deaths")) or {})
            deaths=deaths+total
            if maxDeaths>0 then deathsOverLimit=deathsOverLimit+math.max(0,total-maxDeaths) end
        end
    end
    return {people=count,maxPeople=maxPeople,full=maxPeople>0 and count>=maxPeople,
        overLimit=maxPeople>0 and math.max(0,count-maxPeople) or 0,
        deaths=deaths,maxDeaths=maxDeaths,deathsOverLimit=deathsOverLimit}
end
local writtenSource
local retainedSource,retainedIDs
local function writable()
    if not S.db then return nil end
    if writtenSource~=S.db.relations or not writtenSource then S.db.relations=R.Sanitize(S.db.relations,S.db);writtenSource=S.db.relations end
    return writtenSource
end
local function retainedDeathIDs(db)
    if retainedSource~=db then
        retainedSource=db;retainedIDs={}
        for _,p in pairs(db.people) do
            for _,d in ipairs(p.deaths) do retainedIDs[d.id]=true end
        end
    end
    return retainedIDs
end
local cache={}
local function changed()
    R.revision=R.revision+1;cache={}
    if S.Memory then S.Memory.revision=S.Memory.revision+1 end
end
function R.Initialize() writtenSource=nil;writable();changed() end
local function admit(db,name)
    if db.people[name] then return db.people[name] end
    local maxPeople=storageLimits()
    if maxPeople>0 then
        local size=0;for _ in pairs(db.people) do size=size+1 end
        if size>=maxPeople then return nil,L("Достигнут лимит контактов. Увеличь его в настройках хранения; сохранённые отношения останутся.") end
    end
    local p={tags={},deaths={},victims={},deathCount=0};db.people[name]=p;return p
end
function R.Set(name,key,on)
    key=S.Text(key);on=S.Public(on)
    if not S.ValidName(name) or not key or not manual[key] or type(on)~="boolean" then return false,L("Эту отметку нельзя изменить вручную.") end
    local db=writable();if not db then return false,L("Контакты пока не загружены.") end
    local p=db.people[name]
    if not p and not on then return true end
    local err;if not p then p,err=admit(db,name) end;if not p then return false,err end
    if (p.tags[key]==true)==on then return true end
    p.tags[key]=on or nil
    if not meaningful(p) then db.people[name]=nil end
    changed();return true
end
function R.Toggle(name,key)
    key=S.Text(key)
    if not key or not manual[key] then return false,L("Автоматическая отметка определяется сохранёнными фактами.") end
    local p=obj(get(obj(get(store(),"people")),S.Text(name) or ""))
    return R.Set(name,key,get(obj(get(p,"tags")),key)~=true)
end
function R.Remember(name,info)
    if not S.ValidName(name) then return false,L("Не удалось определить полное имя игрока.") end
    local db=writable();if not db then return false,L("Контакты пока не загружены.") end
    local p,err=admit(db,name);if not p then return false,err end
    local before={p.class,p.className,p.guild,p.level};local was=p.remembered
    p.remembered=true;p.rememberedAt=p.rememberedAt or at(S.Read(GetServerTime)) or at(S.Read(time))
    metadata(p,obj(info))
    if not was or p.class~=before[1] or p.className~=before[2] or p.guild~=before[3] or p.level~=before[4] then changed() end
    return true
end
function R.Forget(name)
    if not S.ValidName(name) then return false end
    local db=writable();if not db or not db.people[name] then return false end
    db.people[name]=nil;retainedSource=nil;changed();return true
end
function R.RecordDeath(payload)
    payload=obj(payload);if not payload then return false,L("Нет подтверждённых сведений о смерти.") end
    local name=S.Text(get(payload,"name"));local source=guid(get(payload,"sourceGUID"));local victim=guid(get(payload,"victimGUID"))
    local d=cleanDeath({id=get(payload,"id") or get(payload,"deathId"),at=get(payload,"at"),source=get(payload,"source"),
        victimGUID=victim,victimName=get(payload,"victimName"),zone=get(payload,"zone"),subZone=get(payload,"subZone"),spell=get(payload,"spell"),
        mapID=get(payload,"mapID"),mapX=get(payload,"mapX"),mapY=get(payload,"mapY")})
    if not S.ValidName(name) or not source or not victim or source==victim or not d then return false,L("Личность убийцы, жертва или время смерти не подтверждены.") end
    local db=writable();if not db then return false,L("Контакты пока не загружены.") end
    for _,known in ipairs(db.deathIds) do if known.id==d.id then return false,"duplicate" end end
    -- Detailed evidence may outlive the bounded recent-ID ring. Its stable IDs
    -- still reject replays even if a later source supplies a different time.
    local detailIDs=retainedDeathIDs(db)
    if detailIDs[d.id] then return false,"duplicate" end
    if db.prunedBefore and d.at<=db.prunedBefore then return false,L("Слишком старое подтверждение: повтор нельзя надёжно исключить.") end
    local p,err=admit(db,name);if not p then return false,err end
    local v=p.victims[victim]
    if not v then v={count=0};p.victims[victim]=v end
    v.count=math.min(100000000,v.count+1);v.firstAt=math.min(v.firstAt or d.at,d.at)
    if not v.lastAt or d.at>=v.lastAt then v.lastAt=d.at;v.lastZone=d.zone;v.lastSubZone=d.subZone;v.source=d.source;v.name=d.victimName or v.name end
    p.deathCount=math.min(100000000,p.deathCount+1)
    local _,maxDeaths=storageLimits()
    if maxDeaths==0 or #p.deaths<maxDeaths then
        p.deaths[#p.deaths+1]=d;table.sort(p.deaths,recent);detailIDs[d.id]=true
    end
    db.deathIds[#db.deathIds+1]={id=d.id,at=d.at};trimIDs(db)
    changed();return true,cleanDeath(d)
end
function R.Deaths(name)
    if not S.ValidName(name) then return {} end
    local p=obj(get(obj(get(store(),"people")),name));local result={}
    for _,d in ipairs(p and p.deaths or {}) do result[#result+1]=cleanDeath(d) end
    return result
end
local function deathText(name,maxRows)
    if not S.ValidName(name) then return "" end
    local p=obj(get(obj(get(store(),"people")),name))
    local deaths=p and p.deaths or {}
    local shown=math.min(maxRows or #deaths,#deaths)
    local lines={}
    for i=1,shown do
        local d=cleanDeath(deaths[i])
        if d then
            local when=text(S.Read(date,"%d.%m.%Y %H:%M:%S",d.at),40) or L("дата недоступна")
            lines[#lines+1]=when..L(" / Смерть персонажа ")..(d.victimName or L("на твоём аккаунте")).." / "..(S.LocationText(d.zone,d.subZone) or L("место не записано"))
                .."\n"..L(sources[d.source])..(d.spell and (" / "..d.spell) or "")
        end
    end
    if shown<#deaths then lines[#lines+1]=string.format(L("Ещё записей: %d. Полная история — в досье."),#deaths-shown) end
    return table.concat(lines,"\n\n")
end
function R.DeathText(name) return deathText(name) end
local function currentGUID() return guid(S.Read(UnitGUID,"player")) end
function R.Tags(name)
    if not S.ValidName(name) then return {} end
    local db=store();local me=currentGUID();local memoryRevision=S.Memory and S.Memory.revision
    local blackRevision=S.Blacklist and S.Blacklist.revision
    local hit=cache[name]
    if hit and hit.db==db and hit.revision==R.revision and hit.memory==memoryRevision and hit.black==blackRevision and hit.me==me and hit.locale==(S.Locale and S.Locale.active) then return hit.tags end
    local p=obj(get(obj(get(db,"people")),name));local observed=S.Memory and S.Memory.Get(name)
    local tags={}
    local function add(key,label,source,detail,time)
        local tag={key=key,label=label,source=source,detail=detail,at=time};tags[#tags+1]=tag;return tag
    end
    for _,key in ipairs(order) do if p and get(obj(get(p,"tags")),key)==true then add(key,L(manual[key]),"manual",L("Твоя отметка. Она не означает чёрный список или подтверждённую атаку.")) end end
    if p and p.deathCount>0 then
        local v=me and p.victims[me];local current=v~=nil
        if not v then for _,candidate in pairs(p.victims) do if not v or candidate.lastAt>v.lastAt then v=candidate end end end
        if v then
            local detail=(current and L("Подтверждённых смертей твоего текущего персонажа: ") or L("Подтверждённых смертей персонажа ")..(v.name or L("на твоём аккаунте"))..": ")..v.count
                ..L(". Последняя: ")..stamp(v.lastAt)..(v.lastZone and (" / "..S.LocationText(v.lastZone,v.lastSubZone)) or "")..". "..L(sources[v.source])..L(". Кто начал бой, не установлено.")
            local summary=detail
            local history=deathText(name,5)
            if history~="" then detail=detail..L("\n\nСохранённые подтверждения:\n")..history end
            local tag=add("killed",current and L("Убивал тебя") or L("Убивал твоего персонажа"),"confirmed",detail,v.lastAt)
            tag.summary=summary
        end
    end
    local attack=obj(get(obj(get(S.db,"blacklist")),name))
    local attacked=attack and attacks[S.Text(get(attack,"event")) or ""] and number(get(attack,"count"))>0
    local attackedAt=attacked and at(get(attack,"lastAt")) or nil
    -- A personal blacklist decision cannot erase a separately retained fact.
    -- Read the validated raw evidence; never promote a target/watch event.
    if not attacked and S.Memory and S.Memory.Timeline then
        for _,raw in ipairs(S.Memory.Timeline(name)) do
            raw=obj(raw)
            if raw and S.Text(get(raw,"name"))==name and S.Text(get(raw,"kind"))=="attack"
                and attacks[S.Text(get(raw,"event")) or ""] then
                attacked=true;attackedAt=at(get(raw,"at"));break
            end
        end
    end
    if attacked then
        add("attacked",L("Атаковал твоего персонажа"),"confirmed",L("В прежних данных записана атака по твоему персонажу в открытом мире. Имя жертвы не сохранено. Не устанавливает, кто начал бой и чем он закончился."),attackedAt)
    end
    local encounters=observed and number(observed.encounters) or 0
    if encounters>=3 then add("familiar",L("Знакомое лицо"),"observation",L("В дневнике записано встреч: ")..encounters..L(". Повторные сканы внутри встречи не увеличивают счётчик."))
    elseif encounters>0 then add("seen",L("Встречались"),"observation",L("В дневнике записано встреч: ")..encounters..L(". Это твои наблюдения, а не подтверждение взаимного знакомства.")) end
    if observed and number(observed.targets)>0 then add("targeted",L("Выбирал тебя целью"),"observation",L("Выбор тебя целью отмечен во время встреч: ")..observed.targets..L(". Эти наблюдения относятся к игровым персонажам в этой базе; имя жертвы отдельно не сохранялось. Выбор цели не подтверждает атаку.")) end
    if p and p.remembered and encounters==0 then add("saved",L("Сохранён вручную"),"manual",L("Ты сохранил контакт. Автоматических наблюдений пока нет."),p.rememberedAt) end
    cache[name]={db=db,revision=R.revision,memory=memoryRevision,black=blackRevision,me=me,locale=S.Locale and S.Locale.active,tags=tags}
    return tags
end
function R.Has(name,key)
    key=S.Text(key)
    if not key or not S.ValidName(name) then return false end
    -- Favorite filters touch every visible name. Reading a manual choice
    -- never requires reconstructing death details or the attack timeline.
    if manual[key] then
        local p=obj(get(obj(get(store(),"people")),name))
        return get(obj(get(p,"tags")),key)==true
    end
    if key=="seen" then local p=S.Memory and S.Memory.Get(name);return p and number(p.encounters)>0 or false end
    for _,tag in ipairs(R.Tags(name)) do if tag.key==key then return true end end
    return false
end
function R.Text(name)
    local labels={};for _,tag in ipairs(R.Tags(name)) do labels[#labels+1]=tag.label end
    return table.concat(labels," / ")
end
-- Search all retained evidence, not just the five newest tooltip entries.
function R.LocationSearch(name)
    if not S.ValidName(name) then return "" end
    local p=obj(get(obj(get(store(),"people")),name))
    if not p then return "" end
    local locations={}
    for _,d in ipairs(p.deaths or {}) do
        local place=S.LocationText(d.zone,d.subZone)
        if place then locations[#locations+1]=place end
    end
    for _,v in pairs(p.victims or {}) do
        local place=S.LocationText(v.lastZone,v.lastSubZone)
        if place then locations[#locations+1]=place end
    end
    return table.concat(locations," ")
end
