local _, S = ...
S.VERSION = "0.23.0"
S.MAX_ROWS = 8
S.MAX_NAME_BYTES = 64
S.NOTE_LIMIT = 400

-- Never compare, index, format or calculate with a secret value.
function S.Public(value)
    if type(issecretvalue) == "function" then
        local ok, hidden = pcall(issecretvalue, value)
        if not ok or hidden then return nil end
    end
    return value
end

function S.Read(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c = pcall(fn, ...)
    if not ok then return nil end
    return S.Public(a), S.Public(b), S.Public(c)
end

function S.Number(value)
    value = S.Public(value)
    if type(value) == "number" and value == value and value > -math.huge and value < math.huge then
        return value
    end
end

function S.Text(value)
    value = S.Public(value)
    if type(value) == "string" and value ~= "" then return value end
end

function S.Combat()
    return S.Read(InCombatLockdown) == true
end

function S.Now()
    return S.Number(S.Read(GetTime)) or 0
end

function S.FullName(unit)
    if type(UnitName)~="function" then return nil end
    local ok,first,surname=pcall(UnitName,unit)
    if not ok then return nil end
    first=S.Text(first)
    if not first or first==UNKNOWNOBJECT or first==UNKNOWN then return nil end
    -- Forever may already supply the full public name in slot one. Otherwise
    -- an unavailable surname must not be mistaken for an absent surname.
    if first:find(" ",1,true) then return first end
    if type(issecretvalue)=="function" then
        local readable,hidden=pcall(issecretvalue,surname)
        if not readable or hidden then return nil end
    end
    if surname==nil or surname=="" then return first end
    if type(surname)~="string" or surname==UNKNOWNOBJECT or surname==UNKNOWN then return nil end
    return first.." "..surname
end

function S.ValidName(name)
    name = S.Text(name)
    if not name or #name > S.MAX_NAME_BYTES then return false end
    -- Keep a generated macro to exactly one target command. No links/markup.
    return not name:find("[%c|/\\%[%];]") and not name:match("^%s") and not name:match("%s$")
end

-- Trim without cutting a multibyte character. Strip UI markup from saved text.
function S.CleanText(value, limit, keepNewlines)
    value=S.Public(value)
    if type(value) ~= "string" then return "" end
    if keepNewlines then
        value=value:gsub("\r\n","\n"):gsub("\r","\n"):gsub("[%z\1-\9\11-\31\127|]"," ")
    else value=value:gsub("[%c|]", " ") end
    value=value:match("^%s*(.-)%s*$")
    if #value <= limit then return value end
    local cut=limit+1
    while cut>1 and value:byte(cut)>=128 and value:byte(cut)<192 do cut=cut-1 end
    return value:sub(1,cut-1)
end

-- Location is the observer's context at capture time, not another player's
-- coordinates. Keep both labels separate in saved data; never backfill history.
function S.LocationParts(zone, subZone)
    zone=S.Text(S.CleanText(zone,100))
    subZone=S.Text(S.CleanText(subZone,100))
    if not zone or subZone==zone then subZone=nil end
    return zone,subZone
end

function S.LocationSnapshot()
    local zone=S.Text(S.CleanText(S.Read(GetRealZoneText),100))
        or S.Text(S.CleanText(S.Read(GetZoneText),100))
    return S.LocationParts(zone,S.Read(GetSubZoneText))
end

function S.LocationText(zone, subZone)
    zone,subZone=S.LocationParts(zone,subZone)
    return zone and (subZone and (zone.." / "..subZone) or zone) or nil
end

-- Notes have a character limit, independent of the alphabet. Keep paragraphs;
-- reject malformed UTF-8 and UI escapes before saved text reaches widgets.
local function noteCharacters(value, limit)
    value=S.Public(value)
    if type(value)~="string" then return "",0 end
    local pieces,count,i={},0,1
    while i<=#value do
        local b=value:byte(i);local width=b<128 and 1 or (b>=194 and b<=223 and 2 or (b>=224 and b<=239 and 3 or (b>=240 and b<=244 and 4 or 0)))
        local valid=width>0 and i+width-1<=#value
        if valid and width>1 then
            for j=1,width-1 do local c=value:byte(i+j);if c<128 or c>191 then valid=false;break end end
            local c=value:byte(i+1)
            if (b==224 and c<160) or (b==237 and c>=160) or (b==240 and c<144) or (b==244 and c>=144) then valid=false end
        end
        count=count+1
        if not limit or count<=limit then pieces[#pieces+1]=valid and value:sub(i,i+width-1) or "?" end
        i=i+(valid and width or 1)
    end
    return table.concat(pieces),count
end
function S.NoteLength(value)
    local _,count=noteCharacters(value,0);return count
end
function S.CleanNote(value)
    value=S.Public(value)
    if type(value)~="string" then return "" end
    value=value:gsub("\r\n","\n"):gsub("\r","\n"):gsub("[%z\1-\9\11-\31\127|]"," "):match("^%s*(.-)%s*$")
    local cleaned=noteCharacters(value,S.NOTE_LIMIT)
    return cleaned
end

function S.Print(message)
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage("|cffefbd62Gankmark:|r " .. message)
    end
end

S.defaults = { enabled = true, sound = true, locked = false, width = 380, rows = 6, x = -370, y = 170, range = 60, rangeMode = "max", managePlates = true, schema = 11, autoHeight = true, anchorMode = "topleft", opacity = 0.94, compact = false, profile = "all", filter = "", retention = 60,
    quietBG=true, combatRows=3, combatCompact=true, scale=1, tooltips=true, banners=true, rememberJournal=true, rememberDeaths=true, soundChannel="Master", soundGap=3, autoBlacklist=true, background=false, warnKnownKillers=true,
    liveWatch="smart", watchRadius=20,
    minimap=true, minimapAngle=225, minimapRadius=10, language="auto", newsReadVersion="", observeStealth=true, warnStealth=true,
    archivePeople=3000, archiveEvents=12000, archiveDays=0, archiveZones=0, archiveRecollections=0, archiveContacts=0, archiveDeaths=0 }

-- Zero means unlimited, never disabled. This pure resolver also works while
-- loading incoming SavedVariables, before S.db has been assigned.
S.STORAGE_KEYS={people="archivePeople",events="archiveEvents",days="archiveDays",zones="archiveZones",
    recollections="archiveRecollections",contacts="archiveContacts",deaths="archiveDeaths"}
function S.NormalizeStorageLimits(input)
    input=S.Public(input);if type(input)~="table" then input={} end
    local normalized={}
    for _,key in pairs(S.STORAGE_KEYS) do
        local value=S.Number(input[key])
        normalized[key]=value and value>=0 and value<=1000000 and value==math.floor(value) and value or S.defaults[key]
    end
    return normalized
end
function S.GetStorageLimits(preferences)
    local normalized=S.NormalizeStorageLimits(preferences or S.db)
    local limits={}
    for short,key in pairs(S.STORAGE_KEYS) do limits[short]=normalized[key] end
    return limits
end

function S.Settings(input)
    local result = {}
    if type(input) ~= "table" then input = {} end
    for key, default in pairs(S.defaults) do
        local value = input[key]
        if type(value) == type(default) then result[key] = value
        else result[key] = default end
    end
    for key,value in pairs(S.NormalizeStorageLimits(input)) do result[key]=value end
    for _, key in ipairs({ "width", "rows", "x", "y" }) do
        if not S.Number(result[key]) then result[key] = S.defaults[key] end
    end
    if (not S.Number(input.schema) or input.schema < 2) and input.width == 340 then result.width = 380 end
    result.width = math.max(340, math.min(520, math.floor(result.width)))
    result.rows = math.max(3, math.min(S.MAX_ROWS, math.floor(result.rows)))
    result.range = math.max(1, S.Number(result.range) or 60)
    result.rangeMode = result.rangeMode == "custom" and "custom" or "max"
    if result.profile ~= "all" and result.profile ~= "danger" and result.profile ~= "silent" then result.profile = "all" end
    result.filter = S.CleanText(result.filter,96)
    result.retention = math.max(5, math.min(120, S.Number(result.retention) or S.defaults.retention))
    if input.anchorMode ~= "topleft" and S.Number(input.x) and S.Number(input.y) then
        result.x = input.x - result.width / 2
        result.y = input.y + (88 + result.rows * (result.compact and 42 or 54)) / 2
    end
    -- Bound the migrated coordinates too: legacy raw x/y must not overwrite
    -- the sanitized range after conversion from the old center anchor.
    result.x = math.max(-3000, math.min(3000, result.x))
    result.y = math.max(-2000, math.min(2000, result.y))
    result.anchorMode = "topleft"
    result.opacity = math.max(0.4, math.min(1, S.Number(result.opacity) or 0.92))
    if (S.Number(input.schema) or 0)<8 and result.retention==40 then result.retention=60 end
    result.schema = 11
    if result.language~="ruRU" and result.language~="enUS" then result.language="auto" end
    result.newsReadVersion=S.CleanText(result.newsReadVersion,32)
    result.combatRows=math.max(3,math.min(S.MAX_ROWS,math.floor(S.Number(result.combatRows) or 3)))
    result.scale=math.max(0.6,math.min(1.6,S.Number(result.scale) or 1))
    result.minimapAngle=(S.Number(result.minimapAngle) or S.defaults.minimapAngle)%360
    result.minimapRadius=math.max(0,math.min(40,S.Number(result.minimapRadius) or S.defaults.minimapRadius))
    if result.liveWatch~="off" and result.liveWatch~="risks" then result.liveWatch="smart" end
    if not ({[0]=true,[10]=true,[20]=true,[30]=true,[40]=true})[S.Number(result.watchRadius)] then result.watchRadius=20 end
    result.soundGap=math.max(1.5,math.min(15,S.Number(result.soundGap) or 3))
    if result.soundChannel~="SFX" and result.soundChannel~="Master" then result.soundChannel="Master" end
    result.watchlist = {}
    if type(input.watchlist) == "table" then
        for name, value in pairs(input.watchlist) do
            if value == true and S.ValidName(name) then result.watchlist[name] = true end
        end
    end
    result.blacklist=S.Blacklist and S.Blacklist.Sanitize(input.blacklist,result.watchlist) or {}
    result.notes={}
    if type(input.notes)=="table" then
        for name,note in pairs(input.notes) do
            if S.ValidName(name) then
                local clean=S.CleanNote(note)
                if clean~="" then result.notes[name]=clean end
            end
        end
    end
    result.journal={}
    if result.rememberJournal and type(input.journal)=="table" then
        for i=1,math.min(200,#input.journal) do
            local e=input.journal[i]
            if type(e)=="table" and type(e.name)=="string" and type(e.kind)=="string" then
                result.journal[#result.journal+1]={name=S.CleanText(e.name,64),kind=S.CleanText(e.kind,16),label=S.CleanText(e.label,60),
                    stamp=S.CleanText(e.stamp,32),classToken=S.CleanText(e.classToken,32),class=S.CleanText(e.class,40),zone=S.CleanText(e.zone,100),level=S.Number(e.level)}
            end
        end
    end
    result.plateBackup = type(input.plateBackup) == "table" and input.plateBackup or {}
    result.blockedActions={}
    if type(S.Public(input.blockedActions))=="table" then
        for _,raw in ipairs(input.blockedActions) do
            raw=S.Public(raw)
            if type(raw)=="table" then
                local kind,op=S.Text(raw.event),S.Text(raw.operation)
                if (kind=="ADDON_ACTION_BLOCKED" or kind=="ADDON_ACTION_FORBIDDEN") and op then
                    local at=S.Number(raw.at)
                    result.blockedActions[#result.blockedActions+1]={event=kind,operation=S.CleanText(op,256),
                        phase=S.CleanText(S.Text(raw.phase) or "неизвестно",64),build=S.CleanText(S.Text(raw.build) or "?",32),
                        at=at and at>=946684800 and at<=4102444800 and math.floor(at) or nil}
                    if #result.blockedActions==8 then break end
                end
            end
        end
    end
    -- Authored recollections are independent of the optional observation log.
    -- Sanitize them first so a memoir-only name participates in retention.
    result.recollections=S.Memory and S.Memory.SanitizeRecollections and S.Memory.SanitizeRecollections(input.recollections) or {serial=0,entries={}}
    result.relations=S.Relations and S.Relations.Sanitize(input.relations,result) or {people={}}
    result.memory=result.rememberJournal and S.Memory and S.Memory.Sanitize(input.memory,result) or {}
    if S.Alerts and S.Alerts.NormalizeSettings then S.Alerts.NormalizeSettings(result,input) end
    if S.People and S.People.NormalizeSettings then S.People.NormalizeSettings(result,input) end
    return result
end

-- Secret numeric values may only go to display widgets, never Lua calculations.
function S.DisplayNumber(fn, ...)
    if type(fn) ~= "function" then return nil, false end
    local ok, value = pcall(fn, ...)
    if not ok then return nil, false end
    if type(issecretvalue) == "function" then
        local readable, hidden = pcall(issecretvalue, value)
        if not readable then return nil, false end
        if hidden then return value, true end
    end
    if S.Number(value) then return value, true end
    return nil, false
end

function S.ClassColor(class)
    local colors = RAID_CLASS_COLORS or {}
    local c = class and colors[class]
    if c then return c.r, c.g, c.b end
    return 0.85, 0.85, 0.85
end

function S.HealthText(record)
    local hp, maximum = record.hp, record.maxHP
    if not hp or not maximum or maximum <= 0 then return "HP: ?", 0 end
    local fraction = math.max(0, math.min(1, hp / maximum))
    return string.format("%d / %d  /  %d%%", hp, maximum, math.floor(fraction * 100 + 0.5)), fraction
end

-- Follow the client's locale font. Avoid punctuation not present in its font.
function S.Font(widget, size)
    local object = GameFontHighlightSmall or GameFontNormal
    local path = object and S.Text(S.Read(object.GetFont, object)) or STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
    -- Manual Russian on an English client needs a Cyrillic-capable game font.
    -- SetFont returns false when the path is unavailable; retain the client font.
    if S.Locale and S.Locale.active=="ruRU" then
        local ok, result=pcall(widget.SetFont,widget,"Fonts\\FRIZQT___CYR.TTF",size,"")
        if ok and result~=false then return end
    end
    widget:SetFont(path, size, "")
end
