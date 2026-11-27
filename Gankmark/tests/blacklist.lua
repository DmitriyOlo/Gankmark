-- Lua 5.1 saved-evidence policy tests and 0.9.1 no-live-probe regression.
-- Consume is exercised directly: no live combat-log adapter is enabled.
local base=arg and arg[1] or "."
local checks=0
local function check(ok,label) assert(ok,label);checks=checks+1 end
local now,epochNow=100,1800000000
local inside,instance=false,"none"
local combat,restricted,deny=false,false,false
local playerGUID="Player-Self"
local secret=setmetatable({},{__tostring=function() error("secret string") end,__lt=function() error("secret compare") end,__index=function() error("secret index") end})
issecretvalue=function(value) return rawequal(value,secret) end
GetTime=function() return now end
GetServerTime=function() return epochNow end
GetRealZoneText=function() return "Хилсбрад" end
date=function(_,at) return "26.11.2026 "..tostring(at or epochNow) end
IsInInstance=function() return inside,instance end
InCombatLockdown=function() return combat end
UnitGUID=function(unit) if unit=="player" then return playerGUID end end
UnitTokenFromGUID=function() return nil end
CreateFrame=function()
    local f={scripts={},registered={},calls=0}
    function f:SetScript(kind,fn) self.scripts[kind]=fn end
    function f:RegisterEvent(event)
        if event=="COMBAT_LOG_EVENT_UNFILTERED" then self.calls=self.calls+1;if deny then error("blocked") end end
        self.registered[event]=true
    end
    function f:UnregisterEvent(event) self.registered[event]=nil end
    return f
end
local S={}
for _,name in ipairs({"Compat","Features","Memory","Blacklist"}) do assert(loadfile(base.."/"..name..".lua"))("Gankmark",S) end
local A=S.Blacklist
local printed,alerted,refreshes=0,0,0
S.Print=function() printed=printed+1 end
S.Alert=function() alerted=alerted+1 end
S.RequestRefresh=function() refreshes=refreshes+1 end
S.Refresh=function() end
local packet
local function reader() return unpack(packet or {}) end
local function reset()
    now=100;epochNow=1800000000;inside=false;instance="none";combat=false;restricted=false;deny=false
    playerGUID="Player-Self";printed=0;alerted=0;refreshes=0
    C_CombatLog={IsCombatLogRestricted=function() return restricted end,GetCurrentEventInfo=reader}
    CombatLogGetCurrentEventInfo=nil
    S.db=S.Settings({});S.Features.Initialize();S.Memory.Initialize();A.Initialize()
end
local function payload(kind,name,flags,dest)
    return {now,kind or "SPELL_DAMAGE",false,"Player-Enemy",name or "Враг Игрок",flags or 0x548,0,dest or playerGUID,"Я",0x511,0,133,"Огненный шар",4,"DEBUFF"}
end
local function event(name) assert(name=="COMBAT_LOG_EVENT_UNFILTERED");A.Consume(packet) end
local function advance(seconds) now=now+seconds;epochNow=epochNow+seconds end
reset()
check(S.db.autoBlacklist==true and S.db.retention==60 and S.db.schema==11,"fresh settings retain minute and legacy preference")
check(not A.registered and A.status=="suspended" and not A.frame,"initialization creates no live combat-log frame")
packet=payload();event("COMBAT_LOG_EVENT_UNFILTERED")
local e=S.db.blacklist["Враг Игрок"]
check(e and S.db.watchlist["Враг Игрок"] and e.count==1,"confirmed incoming player damage adds once to unified blacklist")
check(e.firstAt==epochNow and e.lastAt==epochNow and e.firstZone=="Хилсбрад" and e.event=="SPELL_DAMAGE","entry preserves public evidence time and place")
check(printed==1 and alerted==1 and S.db.notes["Враг Игрок"]==nil,"first automatic entry announces once without inventing note")
check(S.Memory.Get("Враг Игрок").encounters==0 and S.Memory.Timeline("Враг Игрок")[1].kind=="attack","attack event does not invent a visible encounter")
check(A.Summary("Враг Игрок"):find("Автоматически",1,true),"dossier and status explain successful evidence")
check(A.Summary("Враг Игрок"):find("Эпизодов: 1",1,true) and A.Summary("Враг Игрок"):find("Первая:",1,true) and A.Summary("Враг Игрок"):find("Огненный шар",1,true),"dossier exposes first and last evidence, episode count and ability")
for i=1,20 do advance(1);packet=payload("SPELL_PERIODIC_DAMAGE");event("COMBAT_LOG_EVENT_UNFILTERED") end
check(e.count==1 and #S.Memory.Timeline("Враг Игрок")==1 and printed==1,"DoT ticks coalesce into one episode without notification spam")
advance(120);packet=payload("SWING_MISSED");event("COMBAT_LOG_EVENT_UNFILTERED")
check(e.count==2 and #S.Memory.Timeline("Враг Игрок")==2,"new harmful attempt after exact 120-second gap starts another episode")
S.Features.SetNote("Враг Игрок","Личная заметка")
S.Features.ToggleWatch({name="Враг Игрок"})
check(not S.db.watchlist["Враг Игрок"] and not S.db.blacklist["Враг Игрок"] and S.db.notes["Враг Игрок"]=="Личная заметка","manual removal clears automatic membership but preserves personal note")
advance(119);packet=payload();event("COMBAT_LOG_EVENT_UNFILTERED")
advance(119);event("COMBAT_LOG_EVENT_UNFILTERED")
check(not S.db.watchlist["Враг Игрок"],"forgiving an ongoing episode survives repeated ticks and refreshes quiet-period boundary")
advance(120);event("COMBAT_LOG_EVENT_UNFILTERED")
check(S.db.watchlist["Враг Игрок"] and S.db.notes["Враг Игрок"]=="Личная заметка","a fresh attack after quiet period can re-add while retaining note")
S.db.rememberJournal=false
local reloaded=S.Settings(S.db)
check(reloaded.blacklist["Враг Игрок"] and reloaded.watchlist["Враг Игрок"] and next(reloaded.memory)==nil,"blacklist evidence persists independently of optional journal")
S.db=reloaded;S.Features.Initialize();S.Memory.Initialize();A.Initialize();advance(10);packet=payload();event("COMBAT_LOG_EVENT_UNFILTERED")
check(S.db.blacklist["Враг Игрок"].count==1 and #S.Memory.Timeline("Враг Игрок")==0,"reload continues a recently evidenced episode without inventing another attack")
local invalid=S.Settings({watchlist={["Bad Name"]=true},blacklist={["Bad Name"]={event="SPELL_HEAL",count=99}}})
check(not invalid.blacklist["Bad Name"],"saved non-harmful evidence cannot masquerade as automatic attack")
local raw={watchlist={["Safe Name"]=true},blacklist={["Safe Name"]={event="SPELL_DAMAGE",count=0/0,lastAt=secret,spell=secret,firstZone=secret}},notes={["Safe Name"]="keep"}}
local sanitized=S.Settings(raw)
check(sanitized.blacklist["Safe Name"].count==1 and not sanitized.blacklist["Safe Name"].lastAt and not sanitized.blacklist["Safe Name"].spell,"saved automatic metadata rejects secret and invalid scalar values")
check(not A.Sanitize({["Orphan Name"]={event="SPELL_DAMAGE"}}, {})["Orphan Name"],"orphan automatic metadata does not resurrect a removed mark")

local harmful={"SWING_DAMAGE","RANGE_DAMAGE","SPELL_DAMAGE","SPELL_PERIODIC_DAMAGE","DAMAGE_SHIELD","DAMAGE_SPLIT","SWING_MISSED","RANGE_MISSED","SPELL_MISSED","DAMAGE_SHIELD_MISSED","SPELL_AURA_APPLIED","SPELL_AURA_REFRESH","SPELL_INTERRUPT"}
for _,kind in ipairs(harmful) do reset();check(A.Consume(payload(kind)),"accept confirmed event "..kind) end
for _,kind in ipairs({"SPELL_HEAL","SPELL_CAST_START","SPELL_CAST_SUCCESS","SPELL_AURA_REMOVED","UNIT_DIED","ENVIRONMENTAL_DAMAGE"}) do
    reset();check(not A.Consume(payload(kind)) and not next(S.db.blacklist),"ignore unrelated or non-evidentiary "..kind)
end
reset();packet=payload("SPELL_AURA_APPLIED");packet[15]="BUFF"
check(not A.Consume(packet),"friendly buff is not an attack")
packet=payload();packet[8]="Player-Other"
check(not A.Consume(packet),"attack on another recipient is excluded")
packet=payload();packet[4]=playerGUID
check(not A.Consume(packet),"own damage is excluded")
for _,flags in ipairs({0xA48,0x1148,0x514,0x548+2,0x548+4}) do
    reset();check(not A.Consume(payload(nil,nil,flags)),"NPC unowned pet friendly or group source excluded "..flags)
end
for _,context in ipairs({"pvp","arena","party","raid","scenario"}) do
    reset();inside=true;instance=context
    check(not A.Consume(payload()) and not next(S.db.blacklist),"instance context excluded "..context)
end
reset();inside=nil;instance=nil;check(not A.Consume(payload()),"unknown world context fails closed")
reset();inside=secret;instance=secret;check(not A.Consume(payload()),"secret world context fails closed")
reset();A.duel=true;check(not A.Consume(payload()),"dormant classification policy excludes duel context")
reset();A.joinedInCombat=true;check(not A.Consume(payload()),"dormant policy excludes unknown ongoing combat after loading")
reset();S.db.enabled=false;check(not A.Consume(payload()),"disabled observation never silently adds names")
reset();A.SetEnabled(false);check(not A.Consume(payload()) and not A.registered,"automation off unregisters reader and preserves other behavior")
A.SetEnabled(true);check(not A.registered and A.status=="suspended","on stores preference but cannot reactivate the suspended source")
for _,index in ipairs({2,4,5,6,8}) do
    reset();packet=payload();packet[index]=secret
    check(not A.Consume(packet) and not next(S.db.blacklist),"secret required event field rejected "..index)
end
reset();playerGUID=secret;packet=payload();packet[8]="Player-Self"
check(not A.Consume(packet),"secret current player GUID is not compared")
reset();packet=payload();packet[16]=secret;packet[13]=secret
check(A.Consume(packet) and not S.db.blacklist["Враг Игрок"].spell,"hidden damage amount and optional spell are neither read nor required")
reset();packet=payload();packet[5]="Bad|Name"
check(not A.Consume(packet),"malformed name cannot enter saved blacklist")
reset()
local oldGUID,oldToken,oldName,oldPlayer=UnitGUID,UnitTokenFromGUID,UnitName,UnitIsPlayer
local tokenGUID="Player-Enemy"
UnitTokenFromGUID=function() return "nameplate1" end
UnitGUID=function(unit) if unit=="nameplate1" then return tokenGUID end;return oldGUID(unit) end
UnitIsPlayer=function(unit) return unit=="nameplate1" end
UnitName=function() tokenGUID="Player-Reused";return "Подменённое","Имя" end
A.Consume(payload(nil,"Исходный Игрок"))
check(not S.db.watchlist["Подменённое Имя"] and S.db.watchlist["Исходный Игрок"],"dormant policy rejects a reused nameplate identity after reading its full name")
UnitGUID,UnitTokenFromGUID,UnitName,UnitIsPlayer=oldGUID,oldToken,oldName,oldPlayer
reset();restricted=true;check(not A.Consume(payload()),"runtime restricted flag blocks attribution")
restricted=secret;check(not A.Consume(payload()),"secret restriction state also blocks attribution")

reset();packet=payload("SPELL_SUMMON");packet[8]="Pet-Enemy";packet[10]=0x1148
check(not A.Consume(packet) and A.owners["Pet-Enemy"],"public hostile-player summon proves pet ownership without recording an attack")
packet=payload("SWING_DAMAGE","Питомец",0x1148);packet[4]="Pet-Enemy"
check(A.Consume(packet) and S.db.blacklist["Враг Игрок"].viaPet and not S.db.watchlist["Питомец"],"proven pet attack is attributed to player owner rather than pet name")
reset();packet=payload("SPELL_SUMMON");packet[8]="Pet-Enemy";packet[10]=0x1148;A.Consume(packet);A.Initialize()
packet=payload(nil,"Питомец",0x1148);packet[4]="Pet-Enemy"
check(not A.Consume(packet),"initialization discards transient ownership evidence")
reset();packet=payload("SPELL_SUMMON");packet[8]="Pet-Enemy";packet[10]=0x1148;A.Consume(packet);advance(601)
packet=payload(nil,"Питомец",0x1148);packet[4]="Pet-Enemy"
check(not A.Consume(packet),"expired pet ownership is not guessed")

-- A reader existing and returning unrestricted does not grant permission to
-- subscribe. Even those seemingly favorable APIs must never be probed here.
reset()
local created,reads,queries=0,0,0
local originalCreate=CreateFrame
CreateFrame=function(...) created=created+1;return originalCreate(...) end
C_CombatLog={GetCurrentEventInfo=function() reads=reads+1;error("forbidden reader") end,
    IsCombatLogRestricted=function() queries=queries+1;return false end}
CombatLogGetCurrentEventInfo=C_CombatLog.GetCurrentEventInfo
A.Initialize();A.Connect();A.SetEnabled(true);A.ReadEvent()
check(created==0 and reads==0 and queries==0,"login and explicit enable make zero combat-log calls or frame registrations")
check(A.Status():find("приостановлен",1,true) and not A.registered,"suspended status cannot be mistaken for active automatic detection")
S.db.enabled=false;check(A.Status():find("приостановлен",1,true),"disabled observation cannot promise to resume a suspended adapter");S.db.enabled=true
A.SetEnabled(false);check(A.Status():find("выключено",1,true),"off preference remains visible")
S.db.watchlist["Saved Player"]=true
S.db.blacklist["Saved Player"]={event="SPELL_DAMAGE",count=2,firstAt=epochNow,lastAt=epochNow,firstZone="Хилсбрад",lastZone="Хилсбрад"}
S.db.notes["Saved Player"]="Remember"
A.Initialize();A.SetEnabled(true)
check(S.db.blacklist["Saved Player"].count==2 and S.db.watchlist["Saved Player"] and S.db.notes["Saved Player"]=="Remember","suspending live source preserves automatic evidence and private notes")
S.Features.ToggleWatch({name="Manual Player"})
check(S.db.watchlist["Manual Player"] and not S.db.blacklist["Manual Player"],"manual list remains functional without any live event source")
CreateFrame=originalCreate
print("PASS blacklist: "..checks.." assertions; Lua 5.1.")
