-- Real Core events and saved-data sanitizers, with rendering/client sources
-- stubbed. This does not simulate the native SavedVariables loader or taint.
local base=arg and arg[1] or "."
local checks=0
local function check(condition,message) assert(condition,message);checks=checks+1 end
local wall=1800000000
local function boot(current,legacy,bridge,loggedIn,options)
    options=options or {}
    local messages,counts={}, {build=0,refresh=0,configure=0,range=0,probes=0,memory=0,minimap=0,features=0,banners=0}
    local mono=100
    local env=setmetatable({GankmarkDB=current,ForeverSentryDB=legacy,GankmarkLegacyBridge=bridge}, {__index=_G})
    env._G=env
    env.GetBuildInfo=function() return "1.60.1","71037","test",16001 end
    env.IsLoggedIn=function() return loggedIn==true end
    env.GetTime=function() return mono end
    env.GetServerTime=function() return wall end
    env.time=env.GetServerTime;env.date=os.date
    env.InCombatLockdown=function() return false end
    env.IsInInstance=function() return false,"none" end
    env.GetRealZoneText=function() return "Тестовая зона" end
    env.UnitGUID=function(unit) return unit=="player" and "Player-1-SELF" or options.observeTarget and unit=="target" and "Player-1-OTHER" or nil end
    env.UnitName=function(unit) return options.observeTarget and unit=="target" and "Observed Opponent" or nil end
    env.UnitExists=function(unit) return options.observeTarget and unit=="target" or false end
    env.UnitIsPlayer=env.UnitExists;env.UnitIsVisible=env.UnitExists
    env.UnitIsUnit=function(a,b) return options.observeTarget and a=="targettarget" and b=="player" or false end
    env.UnitFactionGroup=function(unit) return unit=="player" and "Alliance" or "Horde" end
    env.SlashCmdList={}
    env.DEFAULT_CHAT_FRAME={AddMessage=function(_,message) messages[#messages+1]=message end}
    local function unsupportedProbe()
        counts.probes=counts.probes+1;error("startup must not load or probe another addon")
    end
    env.LoadAddOn=unsupportedProbe;env.IsAddOnLoaded=unsupportedProbe
    env.C_AddOns={LoadAddOn=unsupportedProbe,IsAddOnLoaded=unsupportedProbe,GetAddOnInfo=unsupportedProbe}
    env.CreateFrame=function()
        local frame={scripts={},registered={}}
        function frame:SetScript(name,callback) self.scripts[name]=callback end
        function frame:RegisterEvent(name) self.registered[name]=true end
        return frame
    end
    local S={}
    local function load(name)
        local chunk=assert(loadfile(base.."/"..name..".lua"));setfenv(chunk,env);chunk("Gankmark",S)
    end
    for _,name in ipairs({"Compat","Runtime","Model","Features","Context","Memory","Relations","Blacklist"}) do load(name) end
    local memoryUpdate=S.Memory.Update
    S.Memory.Update=function(list)
        counts.memory=counts.memory+1
        if options.failMemory then error("injected capture failure") end
        return memoryUpdate(list)
    end
    local consume=S.Features.Consume
    S.Features.Consume=function(...)
        counts.features=counts.features+1;return consume(...)
    end
    S.Detection={plates={},Discover=function() end,Units=function() return options.observeTarget and {"target"} or {} end,
        Configure=function() counts.configure=counts.configure+1 end,Source=function() return "target" end,sourcePriority={target=1}}
    S.Range={Rebuild=function() counts.range=counts.range+1 end,Get=function() end}
    S.Health={Sample=function() end}
    S.UI={Build=function()
            counts.build=counts.build+1
            if options.failBuild then error("injected initial UI construction failure") end
        end,
        Render=function()
            counts.refresh=counts.refresh+1
            if options.failRender then error("injected roster render failure") end
        end}
    S.Panels={Tick=function() end,Sync=function() end,Banner=function(_,heading,name,priority)
        counts.banners=counts.banners+1;counts.lastBannerPriority=priority;counts.lastBannerName=name
    end}
    S.Book={Tick=function() end}
    S.Click={failed=true,built=0}
    if options.failMinimap then
        S.Minimap={Build=function() end,Update=function()
            counts.minimap=counts.minimap+1;error("injected optional minimap failure")
        end}
    end
    load("Core")
    local frame=S.TestHooks.eventFrame
    local function event(name,first,second) frame.scripts.OnEvent(frame,name,first,second) end
    return {S=S,env=env,counts=counts,messages=messages,event=event,frame=frame,
        advance=function(seconds) mono=mono+seconds end}
end

local fresh=boot()
fresh.event("ADDON_LOADED","Gankmark")
check(fresh.env.GankmarkDB==nil and fresh.counts.build==0,"pre-login addon load does not initialize saved data early")
fresh.event("PLAYER_LOGIN")
check(type(fresh.env.GankmarkDB)=="table" and fresh.env.GankmarkDB==fresh.S.db,"fresh login creates Gankmark's own database without a helper")
check(fresh.S.db.schema==11 and fresh.S.db.retention==60 and fresh.S.db.warnKnownKillers==true,"fresh startup retains gameplay defaults")
check(next(fresh.S.db.notes)==nil and next(fresh.S.db.relations.people)==nil and #fresh.S.db.recollections.entries==0,"fresh startup has no inherited personal records")
check(fresh.counts.build==1 and fresh.counts.refresh==1 and fresh.counts.range==1,"fresh login reaches normal runtime initialization and refresh")
check(fresh.S.startupError==nil and fresh.counts.probes==0,"fresh startup requires no migration state or addon probe")
check(fresh.env.ForeverSentryDB==nil and fresh.env.GankmarkLegacyBridge==nil,"fresh startup does not create legacy globals")
local firstDB=fresh.S.db
fresh.S.db.notes["Мой Знакомый"]="Запись после входа"
fresh.event("PLAYER_LOGIN");fresh.event("ADDON_LOADED","Gankmark")
check(fresh.S.db==firstDB and fresh.env.GankmarkDB==firstDB and fresh.S.db.notes["Мой Знакомый"]=="Запись после входа","duplicate startup events cannot reset records created in this session")
check(fresh.counts.build==1,"duplicate login does not initialize the runtime twice")

local late=boot(nil,nil,nil,true)
late.event("ADDON_LOADED","AnotherAddon")
check(late.env.GankmarkDB==nil,"another addon's event cannot initialize Gankmark")
late.event("ADDON_LOADED","Gankmark")
check(late.env.GankmarkDB==late.S.db and late.counts.build==1,"loading Gankmark after login starts normally without a helper")

local legacy={schema=11,notes={["Старый Знакомый"]="Не переносить"},
    plateBackup={nameplateMaxDistance={original="45",applied="60"}},
    relations={people={["Старый Знакомый"]={tags={favorite=true}}}}}
for _,marker in ipairs({false,1}) do
    local old=boot(nil,legacy,marker==1 and 1 or nil)
    old.event("PLAYER_LOGIN")
    check(type(old.env.GankmarkDB)=="table" and old.env.GankmarkDB~=legacy and old.counts.build==1,"a legacy database does not block a fresh independent installation")
    check(next(old.S.db.notes)==nil and next(old.S.db.relations.people)==nil and next(old.S.db.plateBackup)==nil,"legacy notes, relationships and setting backups are not imported")
    old.S.db.notes["Старый Знакомый"]="Новая независимая запись"
    check(old.env.ForeverSentryDB==legacy and legacy.notes["Старый Знакомый"]=="Не переносить" and legacy.plateBackup.nameplateMaxDistance.original=="45","legacy data is not mutated or aliased by new writes")
    check(old.counts.probes==0 and old.env.GankmarkLegacyBridge==(marker==1 and 1 or nil),"legacy globals are ignored without loading, probing or changing a helper")
end

-- Build valid saved personal evidence through the real providers, then run
-- the complete startup path again with those saved values as a new session.
local seed=boot();seed.event("PLAYER_LOGIN")
local saved=seed.S.db
saved.notes["Мой Знакомый"]="Первая строка\nВторая строка"
saved.watchlist["Мой Знакомый"]=true
saved.width=460;saved.scale=1.25;saved.retention=90;saved.warnKnownKillers=false;saved.managePlates=false
saved.plateBackup={nameplateMaxDistance={original="45",applied="60"}}
assert(seed.S.Relations.Set("Мой Знакомый","favorite",true))
assert(seed.S.Relations.RecordDeath({id="confirmed-1",name="Мой Знакомый",sourceGUID="Player-2-KILLER",
    victimGUID="Player-1-SELF",victimName="Мой Персонаж",at=wall-100,source="death_recap",zone="Переправа"}))
saved.recollections={serial=1,entries={{id=1,name="Мой Знакомый",text="Личное воспоминание\nПродолжение",at=wall-200,zone="Переправа"}}}
seed.S.Memory.Mark("note","Мой Знакомый")
local current=boot(saved,legacy)
current.event("PLAYER_LOGIN")
check(current.env.GankmarkDB==current.S.db and current.counts.build==1,"existing Gankmark database starts without any helper")
check(current.S.db.notes["Мой Знакомый"]==saved.notes["Мой Знакомый"] and current.S.db.notes["Старый Знакомый"]==nil,"existing notes and paragraphs survive without legacy replacement")
check(current.S.db.watchlist["Мой Знакомый"] and current.S.Relations.Has("Мой Знакомый","favorite"),"manual watch and favorite survive startup")
check(current.S.db.relations.people["Мой Знакомый"].victims["Player-1-SELF"].count==1 and #current.S.Relations.Deaths("Мой Знакомый")==1,"confirmed death evidence retains the exact victim")
check(#current.S.db.recollections.entries==1 and current.S.db.recollections.entries[1].text=="Личное воспоминание\nПродолжение","dated personal writing survives startup")
check(#current.S.Memory.Timeline("Мой Знакомый")==#seed.S.Memory.Timeline("Мой Знакомый"),"existing observation records are retained")
check(current.S.db.width==460 and current.S.db.scale==1.25 and current.S.db.retention==90 and not current.S.db.warnKnownKillers,"saved layout and disabled warning preference are retained")
check(current.S.db.plateBackup.nameplateMaxDistance.original=="45" and current.counts.configure==0,"saved plate backup and opt-out from plate management survive")
check(legacy.notes["Старый Знакомый"]=="Не переносить" and current.counts.probes==0,"existing-data startup neither touches legacy records nor probes addons")
current.S.db.notes["Новый Знакомый"]="Записано в новой сессии"
local reloaded=boot(current.env.GankmarkDB)
reloaded.event("PLAYER_LOGIN")
check(reloaded.S.db.notes["Новый Знакомый"]=="Записано в новой сессии" and reloaded.S.db.notes["Мой Знакомый"]==saved.notes["Мой Знакомый"],"a simulated reload retains both existing and newly authored notes")
check(reloaded.S.db.relations.people["Мой Знакомый"].victims["Player-1-SELF"].count==1 and #reloaded.S.db.recollections.entries==1,"reload does not reset or duplicate personal evidence")
check(reloaded.S.db.warnKnownKillers==false and reloaded.S.db.retention==90,"reload keeps explicit nondefault settings")

local empty=boot({},legacy)
empty.event("PLAYER_LOGIN")
check(next(empty.S.db.notes)==nil and next(empty.S.db.relations.people)==nil,"an existing empty Gankmark database stays independent from legacy data")

-- A downgrade followed by another /reload must leave future data untouched.
-- Exercise both normal login and loading after the player has logged in.
do
    local payload={version=2,entries={{id=71,text="Не менять"}}}
    local future={schema=12,notes={["Future Friend"]="Запись"},futureArchive=payload}
    for _,loggedIn in ipairs({false,true}) do
        local older=boot(future,legacy,nil,loggedIn,{observeTarget=true})
        older.event("ADDON_LOADED","Gankmark")
        older.event("PLAYER_LOGIN")
        older.event("PLAYER_ENTERING_WORLD")
        older.frame.scripts.OnUpdate(older.frame,1)
        check(older.env.GankmarkDB==future and older.S.db==nil and future.schema==12,"a newer schema is never replaced with local defaults")
        check(future.futureArchive==payload and payload.entries[1].text=="Не менять" and future.notes["Future Friend"]=="Запись"
            and future.memory==nil,"newer fields and notes remain untouched without initializing an archive")
        check(older.counts.build==0 and older.counts.configure==0 and older.counts.memory==0 and older.counts.refresh==0,
            "an unsupported schema does not start UI, scanner or plate changes")
        check(older.S.startupError and older.S.startupError:find("Обнови аддон",1,true) and #older.messages==1,
            "a downgrade reports one actionable update notice even on duplicate login")
        older.S.Command("book")
        check(#older.messages==2 and older.messages[2]:find(older.S.startupError,1,true),"commands repeat the downgrade notice")
        future=older.env.GankmarkDB
    end
    local futureString={schema="12",archive=payload}
    local downgraded=boot(futureString)
    downgraded.event("PLAYER_LOGIN")
    check(downgraded.env.GankmarkDB==futureString and not downgraded.S.db and downgraded.S.startupError,
        "a future schema encoded as a string is also preserved")
    local older=boot({schema=7,retention=40,notes={["Old Friend"]="Не терять"}})
    older.event("PLAYER_LOGIN")
    check(older.S.db.schema==11 and older.S.db.retention==60 and older.S.db.notes["Old Friend"]=="Не терять",
        "the downgrade guard still permits known migrations")
end

-- A hidden surname and a missing surname are different identities. Verify
-- that the startup scan does not persist the public fragment as a new name.
do
    local session=boot(nil,nil,nil,false,{observeTarget=true})
    local first,last="Observed","Hidden"
    session.env.UnitName=function(unit) if unit=="target" then return first,last end end
    session.env.issecretvalue=function(value)
        if value=="Unreadable" then error("injected visibility failure") end
        return value=="Hidden"
    end
    session.event("PLAYER_LOGIN")
    check(session.S.FullName("target")==nil and session.S.startupError==nil and session.counts.memory==1,
        "a hidden surname suppresses the ambiguous name without stopping the scan")
    check(not session.S.Memory.Get("Observed") and #session.S.Memory.Timeline()==0,"no short-name profile or event is saved")
    last="Unreadable"
    session.S.Refresh()
    check(session.S.FullName("target")==nil and #session.S.Memory.Timeline()==0,"an error checking the surname also fails closed")
    last="Opponent"
    session.S.Refresh()
    check(session.S.Memory.Get("Observed Opponent") and not session.S.Memory.Get("Observed"),"the first public surname records just the exact identity")
    local again=boot(session.env.GankmarkDB)
    again.event("PLAYER_LOGIN")
    check(again.S.Memory.Get("Observed Opponent") and not again.S.Memory.Get("Observed"),"reload retains only the full identity")
    first,last="Observed Opponent","Hidden"
    check(session.S.FullName("target")=="Observed Opponent","a full public name in slot one is sufficient")
    first,last="Observed",nil
    check(session.S.FullName("target")=="Observed","a genuinely absent surname allows a single name")
    last=""
    check(session.S.FullName("target")=="Observed","an empty public surname allows a single name")
end

for _,invalid in ipairs({false,true,7,"damaged"}) do
    local broken=boot(invalid,legacy)
    broken.event("PLAYER_LOGIN")
    check(broken.env.GankmarkDB==invalid and broken.S.db==nil,"invalid current database is retained without replacement")
    check(broken.counts.build==0 and broken.counts.configure==0 and broken.counts.range==0,"invalid data stops gameplay initialization")
    check(broken.S.startupError and broken.S.startupError:find("база не заменена",1,true) and #broken.messages==1,"invalid data reports a clear preservation and recovery message")
    broken.S.Command("book")
    check(#broken.messages==2 and broken.messages[2]:find(broken.S.startupError,1,true),"commands repeat the actual startup failure instead of claiming a missing client")
    broken.frame.scripts.OnUpdate(broken.frame,1)
    broken.event("PLAYER_ENTERING_WORLD")
    check(broken.env.GankmarkDB==invalid and broken.counts.refresh==0 and broken.counts.probes==0,"updates and world events remain inactive after invalid data")
end

-- A failed essential UI build must not leave a half-active scanner or repeat
-- initialization against a database that already contains this session's data.
local failedUI=boot({notes={["Сохранённый Игрок"]="Не терять"}},nil,nil,false,{failBuild=true})
local started,startError=pcall(failedUI.event,"PLAYER_LOGIN")
check(started,"initial UI failure is reported without escaping the event handler: "..tostring(startError))
check(failedUI.S.startupError~=nil and failedUI.counts.build==1,"essential UI failure leaves an explicit inactive startup error")
check(failedUI.S.db.notes["Сохранённый Игрок"]=="Не терять","UI startup failure keeps saved authored data")
local partialDB=failedUI.S.db
partialDB.notes["После Ошибки"]="Сохраняется"
failedUI.event("PLAYER_LOGIN");failedUI.event("ADDON_LOADED","Gankmark")
check(failedUI.S.db==partialDB and failedUI.env.GankmarkDB==partialDB and failedUI.counts.build==1,"duplicate login cannot restart a partial initialization")
failedUI.frame.scripts.OnUpdate(failedUI.frame,1)
check(failedUI.counts.refresh==0 and partialDB.notes["После Ошибки"]=="Сохраняется","partial initialization does not activate update/render or reset data")

-- A cosmetic optional-module error must not stop capture, and a fast scan loop
-- must not turn the same failure into hundreds of chat messages or retries.
local degraded=boot({notes={["Сохранённый Игрок"]="Не терять"}},nil,nil,false,{failMinimap=true})
check(pcall(degraded.event,"PLAYER_LOGIN"),"optional minimap failure does not escape startup")
check(degraded.S.startupError==nil and degraded.counts.memory==1 and degraded.counts.refresh==1,"optional failure keeps essential runtime active")
local baselineMessages=#degraded.messages
for _=1,15 do degraded.S.Refresh() end
check(degraded.counts.memory==16 and degraded.counts.refresh==16,"recording and roster updates continue despite optional failure")
check(degraded.counts.minimap==1 and #degraded.messages==baselineMessages,"repeated optional failure is throttled and does not spam chat")
degraded.advance(6);degraded.S.Refresh()
check(degraded.counts.minimap==2 and degraded.counts.memory==17,"optional stage is retried after its backoff without interrupting recording")
check(#degraded.messages==baselineMessages and degraded.S.db.notes["Сохранённый Игрок"]=="Не терять","retry preserves notes and does not repeat the first-error notice")

local brokenRenderer=boot(nil,nil,nil,false,{failRender=true})
check(pcall(brokenRenderer.event,"PLAYER_LOGIN"),"render failure is isolated after the required UI construction")
local captured=brokenRenderer.counts.memory
brokenRenderer.S.Refresh()
check(brokenRenderer.counts.memory==captured+1,"a failed render stage does not suppress the next capture cycle")

local captureOptions={failMemory=true,observeTarget=true}
local brokenCapture=boot(nil,nil,nil,false,captureOptions)
check(pcall(brokenCapture.event,"PLAYER_LOGIN"),"capture failure does not escape the event handler")
check(brokenCapture.counts.memory==1 and brokenCapture.counts.features==1,"failed archive capture does not suppress fresh live alert processing")
check(brokenCapture.counts.banners==1 and brokenCapture.counts.lastBannerPriority==5
    and brokenCapture.counts.lastBannerName=="Observed Opponent","the real model targeting transition still reaches a live banner during capture failure")
captureOptions.failMemory=false
brokenCapture.S.Refresh()
check(brokenCapture.counts.memory==1 and brokenCapture.counts.features==2,"capture backoff keeps live observation policy available")
brokenCapture.advance(6);brokenCapture.S.Refresh()
check(brokenCapture.counts.memory==2 and brokenCapture.counts.features==3,"capture recovery resumes enrichment without interrupting live policy")

local runtime=fresh.S.Runtime
local callCount=0
local runtimeMessages=#fresh.messages
local function injectedFailure() callCount=callCount+1;error("first useful fault") end
local ok=runtime.Call("fixture",injectedFailure)
check(not ok and callCount==1 and runtime.failures.fixture.count==1,"runtime records the first failing attempt")
local firstMessage=runtime.failures.fixture.message
ok=runtime.Call("fixture",injectedFailure)
check(not ok and callCount==1 and runtime.failures.fixture.count==1,"backoff does not count calls which were never executed")
fresh.advance(6)
runtime.Call("fixture",function() error("later less useful fault") end)
check(runtime.failures.fixture.count==2 and runtime.failures.fixture.message==firstMessage,"later failures preserve the first diagnostic and update attempts")
check(#fresh.messages==runtimeMessages+1,"one stage emits a single first-error notice")
fresh.advance(6)
local recovered,a,b,c=runtime.Call("fixture",function() return "a",nil,"c" end)
check(recovered and a=="a" and b==nil and c=="c","runtime boundaries preserve meaningful return values including holes")
check(runtime.failures.fixture.recovered and runtime.failures.fixture.recoveredAt~=nil,"successful retry is visible as recovered in diagnostics")
check(runtime.Call("fixture",function() return true end),"a recovered stage immediately resumes ordinary calls")

local focus=boot(nil,nil,nil,false,{observeTarget=true})
focus.event("PLAYER_LOGIN")
focus.frame.scripts.OnUpdate(focus.frame,0.21)
local before=focus.counts.refresh
focus.event("UNIT_TARGET","nameplate99")
focus.frame.scripts.OnUpdate(focus.frame,0.06)
check(focus.counts.refresh==before,"a non-player target change does not accelerate the scan")
focus.event("UNIT_TARGET","target")
focus.event("UNIT_TARGET","target")
focus.frame.scripts.OnUpdate(focus.frame,0.06)
check(focus.counts.refresh==before+1,"coalesced player target changes accelerate the scan")
print("PASS startup: "..checks.." assertions; Core events and saved-data providers simulated, native client loading untested.")
