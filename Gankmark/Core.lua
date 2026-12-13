local addonName, S = ...
local L = S.L or function(text) return text end
local events = CreateFrame("Frame")
local plates, active = S.Detection.plates, false
local state = S.Model.New()
local tick, discovery, maintenance = 0, 0, 0
local dirty=false
local initializationStarted=false
local function stage(name,fn,...)
    if S.Runtime then return S.Runtime.Call(name,fn,...) end
    return true,fn(...)
end
function S.RequestRefresh() dirty=true end
S.phase="загрузка аддона"
S.blockedActions={}
function S.RecordBlocked(event,operation)
    local op=S.CleanText(S.Text(operation) or L("вызов не указан клиентом"),256)
    local _,build=S.Read(GetBuildInfo)
    local record={event=event,operation=op,phase=S.phase or L("работа"),build=S.clientBuild or S.Text(build) or "?",
        at=S.Memory and S.Memory.WallNow() or nil}
    table.insert(S.blockedActions,1,record)
    while #S.blockedActions>8 do table.remove(S.blockedActions) end
    if S.db then S.db.blockedActions=S.blockedActions end
    S.Print(L("Blizzard заблокировал ")..op.." ["..L(record.phase)..L("]. Подробности: /gankmark diagnose."))
    return op
end
local function blockedAction(event,owner,operation)
    if S.Text(owner)~=addonName then return end
    local op=S.RecordBlocked(event,operation)
    if S.UI.collapseMutation and op:find("SetPadding",1,true) then
        S.UI.collapseDenied=true
    elseif op:find("DeathRecap",1,true) and S.SocialCapture then
        S.SocialCapture.Disable("restricted")
    elseif S.Blacklist.probing or op:find("CombatLog",1,true) or op:find("COMBAT_LOG",1,true) then
        S.Blacklist.registrationDenied=true;S.Blacklist.Disable("restricted")
    elseif op:find("IsItemInRange",1,true) or op:find("IsSpellInRange",1,true) or op:find("UnitDistanceSquared",1,true) then
        S.Range.disabled=true
        S.Print(L("Клиент ограничил определение дистанции; клики остаются доступны."))
    elseif op:find("SetCVar",1,true) then
        S.Detection.disabled=true
        S.Print(L("Клиент отказал в изменении настроек пластин. Повторные попытки остановлены до /reload."))
    elseif op:find("RegisterEvent",1,true) then
        S.Print(L("Клиент отказал в регистрации события. Имя вызова сохранено в диагностике."))
    else S.Click:Fail(op) end
end

local function plateList() S.Detection.Discover() end
local function units() return S.Detection.Units(state.byId) end

function S.Alert(force, heading, name, priority, detail, context, category)
    if S.Alerts then return S.Alerts:Deliver(force,heading,name,priority,detail,context,category) end
    if S.Context:Muted() then return end
    if S.db.profile=="silent" and not force then return end
    local now = S.Now()
    S.alertUntil = now + 3
    if heading and S.db.banners then S.Panels:Banner(heading,name,priority or 1,detail,context) end
    if S.db.sound and (force or not S.lastSound or now - S.lastSound >= S.db.soundGap) then
        S.lastSound = now
        if type(PlaySound) == "function" then
            pcall(PlaySound, (SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959, S.db.soundChannel)
        end
    end
end

function S.Refresh()
    if not active then return end
    dirty=false
    stage("context",S.Context.Update,S.Context)
    if not S.db.enabled then S.Model.Clear(state) end
    local ready,list,alerts,transitions=stage("model",function()
        return S.Model.Refresh(state,S.db.enabled and units() or {},S.Now())
    end)
    if S.Minimap and S.Minimap.Observe then stage("minimap-observe",S.Minimap.Observe,S.Minimap,ready and list or {}) end
    local live=ready and list or nil
    if S.Replay then stage("replay",S.Replay.Scan,S.Replay,live) end
    if S.AlertCard and S.AlertCard.UpdateLive then
        stage("banner-live",S.AlertCard.UpdateLive,S.Panels,live)
    end
    local crossings
    if S.Perimeter then
        local scanned,result=stage("perimeter",S.Perimeter.Scan,S.Perimeter,live)
        if scanned then crossings=result else S.Perimeter:Reset() end
    end
    local rendered=false
    if ready then
        if S.SocialCapture then
            stage("death-observe",S.SocialCapture.Observe,list)
            stage("death-capture",S.SocialCapture.Tick)
        end
        local recorded=stage("memory",S.Memory.Update,list)
        if S.Stealth then stage("stealth-observe",S.Stealth.Observe,list) end
        -- Fresh targeting/visibility facts remain useful even if the archive
        -- stage failed. Skip only enrichment that depends on that write.
        stage("features",S.Features.Consume,transitions,alerts,recorded,crossings,live)
        rendered=stage("roster",S.UI.Render,S.UI,list)
    end
    if ready and rendered then
        -- Only a complete fresh model/render pair restores roster certainty.
        S.UI.observationUnavailable=nil
    elseif S.UI.DegradeObservation then
        stage("roster-unavailable",S.UI.DegradeObservation,S.UI)
    end
    stage("visibility",S.Context.ApplyVisibility,S.Context)
    if S.People then stage("people",S.People.Tick) end
    if S.Minimap then stage("minimap",S.Minimap.Update,S.Minimap) end
    stage("panels",S.Panels.Tick,S.Panels)
    if S.LiveWatch and not stage("live-watch",S.LiveWatch.Update,S.LiveWatch,live) then
        stage("live-watch-hide",S.LiveWatch.Hide,S.LiveWatch)
    end
    stage("book",S.Book.Tick,S.Book)
    if S.StatisticsUI then stage("statistics",S.StatisticsUI.Tick,S.StatisticsUI) end
    if S.MapUI and S.MapUI.Tick then stage("map",S.MapUI.Tick,S.MapUI) end
end

local function initializeBody()
    if active then return end
    if S.Locale then S.Locale:Initialize(GankmarkDB) end
    S.phase="вход: проверка клиента"
    -- GetBuildInfo has four results; read it without discarding the TOC.
    local ok, version, build, _, toc = pcall(GetBuildInfo)
    if not ok then S.Print(L("Не удалось определить версию клиента.")); return end
    toc = S.Number(toc)
    if not toc or toc < 16000 or toc >= 20000 then
        S.Print(L("Эта версия рассчитана на WoW Forever 1.60.x. Наблюдение не запущено."))
        return
    end
    S.clientVersion, S.clientBuild, S.clientTOC = S.Text(version), S.Text(build), toc
    -- A fresh installation owns only GankmarkDB. Missing data uses defaults;
    -- an existing database is sanitized rather than reset on startup.
    local input = GankmarkDB
    if input~=nil and type(input)~="table" then
        S.startupError=L("Сохранённая база Gankmark повреждена. Наблюдение не запущено, база не заменена; сохрани резервную копию перед восстановлением.")
        S.Print(S.startupError)
        return
    end
    local schema=input and input.schema
    if type(schema)=="string" then schema=tonumber(schema) end
    if (S.Number(schema) or 0)>S.defaults.schema then
        S.startupError=L("Эта база создана более новой версией Gankmark. Обнови аддон. Данные оставлены без изменений.")
        S.Print(S.startupError)
        return
    end
    S.startupError=nil
    S.db = S.Settings(input)
    GankmarkDB = S.db
    for i=#S.blockedActions,1,-1 do table.insert(S.db.blockedActions,1,S.blockedActions[i]) end
    while #S.db.blockedActions>8 do table.remove(S.db.blockedActions) end
    S.blockedActions=S.db.blockedActions
    S.phase="вход: память"
    S.Features.Initialize()
    if S.Relations then S.Relations.Initialize() end
    S.Memory.Initialize()
    if S.Stealth then stage("stealth-init",S.Stealth.Initialize) end
    S.Context:Update()
    S.phase="вход: сохранённые отношения"
    S.Blacklist.Initialize()
    if S.SocialCapture then S.SocialCapture.Initialize() end
    if S.People then stage("people-init",S.People.Initialize) end
    S.phase="вход: дистанция"
    stage("range-init",S.Range.Rebuild)
    S.phase="вход: пластины"
    if S.db.managePlates then stage("plates-config",S.Detection.Configure,false,true) end
    stage("plates",plateList)
    S.phase="вход: интерфейс"
    S.UI:Build()
    if S.Minimap then stage("minimap-build",S.Minimap.Build,S.Minimap) end
    active = true
    S.Print("v" .. S.VERSION .. L(". /gankmark - настройки. MAX - запрос дальности клиента; пропавшие хранятся ")..S.db.retention..L(" с."))
    S.Refresh()
    S.phase="работа"
end
local function initialize()
    if initializationStarted then return end
    initializationStarted=true
    local ok=stage("startup",initializeBody)
    if not ok then
        active=false
        S.startupError=L("Запуск не завершён. Данные сохранены; после проверки ошибки выполни /reload.")
        S.Print(S.startupError)
    end
end

local function getCVar(name)
    local getter = C_CVar and C_CVar.GetCVar or GetCVar
    return S.Read(getter, name)
end

local function debugReport()
    if S.Runtime then S.Print(S.Runtime.Report()) end
    S.Print("v" .. S.VERSION .. L(" | клиент ") .. (S.clientVersion or "?") .. " (" .. (S.clientBuild or "?") .. L(") | бой=") .. tostring(S.Combat()))
    S.Print(L("Активных=") .. state.activeCount .. L("; пропавших=") .. state.staleCount .. L("; всего=") .. #state.list .. L(" | кнопок=") .. S.Click.built .. L(" | ошибка=") .. tostring(S.Click.reason or L("нет")))
    S.Print("nameplateShowEnemies=" .. tostring(getCVar("nameplateShowEnemies")) .. "; nameplateShowAll=" .. tostring(getCVar("nameplateShowAll")))
    S.Print(L("Режим=") .. S.db.rangeMode .. L("; запрос=") .. (S.db.rangeMode=="max" and S.Detection.MAX_REQUEST or S.db.range) .. "; nameplateMaxDistance=" .. tostring(getCVar("nameplateMaxDistance")) .. "; nameplatePlayerMaxDistance=" .. tostring(getCVar("nameplatePlayerMaxDistance")))
    for _, name in ipairs({"nameplateMaxDistance","nameplatePlayerMaxDistance"}) do
        local status=S.Detection.status[name]
        if status and status.external then S.Print(name..L(" / сохранена внешняя настройка ")..tostring(status.stored))
        elseif status and status.requested then S.Print(name..L(": последний запрос=")..tostring(status.requested)..L("; сохранено=")..tostring(status.stored)) end
    end
    S.Print(L("Память=")..S.db.retention..L("с; профиль=")..S.db.profile..L("; фон=")..tostring(S.db.background)..L("; фильтр=")..(S.db.filter~="" and S.db.filter or L("нет")))
    if S.SocialCapture then
        local status,detail=S.SocialCapture.Status();S.Print(L("Память о PvP: ")..status..". "..detail)
    end
    for _,r in ipairs(S.blockedActions) do
        S.Print(L("Блокировка: ")..r.event.." / "..r.operation.." / "..L(r.phase)..L(" / сборка ")..r.build)
    end
    S.Print(L("Точность дистанции: доступные диапазоны; сохранённый CVar не доказывает фактический радиус."))
    for i, row in ipairs(S.UI.rows) do
        if row.record then
            S.Print(L("Строка ") .. i .. ": " .. (row.record.name or "?") .. L(" | клик=") .. tostring(row.ready) .. L(" | активен=") .. tostring(row.record.active) .. L(" | дистанция=") .. S.Range.Text(row.record) .. " | HP API=" .. tostring(row.record.hasHP) .. "/" .. tostring(row.record.hasPercent) .. L(" | источник=") .. (row.record.unit or "snapshot"))
        end
    end
    if S.lastClick then
        S.Print(L("Последний клик: бой=") .. tostring(S.lastClick.combat) .. L("; ожидалось=") .. (S.lastClick.expected or "?") .. L("; выбрано=") .. (S.lastClick.actual or L("нет/неизвестно")))
    end
end

function S.LayoutValue(key)
    if S.pendingLayout and S.pendingLayout[key]~=nil then return S.pendingLayout[key] end
    return S.db[key]
end
function S.SetLayout(changes)
    if S.Combat() then
        S.pendingLayout=S.pendingLayout or {}
        for key,value in pairs(changes) do S.pendingLayout[key]=value end
        S.UI.pending=true
        S.Print(L("Изменение размера/вида сохранено и применится после боя."))
    else
        for key,value in pairs(changes) do S.db[key]=value end
        S.UI:Layout()
    end
end

-- Explicit contact capture works for friendly players too. It neither switches
-- target nor invents a radar encounter. Bind name and metadata to one public GUID.
function S.CurrentPerson()
    if S.Read(UnitExists,"target")~=true or S.Read(UnitIsPlayer,"target")~=true then
        return nil,L("Выбери игрока целью, чтобы открыть его досье.")
    end
    local guid=S.Text(S.Read(UnitGUID,"target"))
    local name=S.FullName("target")
    if not guid or not guid:match("^Player%-") or not S.ValidName(name) then
        return nil,L("Клиент пока не предоставляет открытое имя этого игрока.")
    end
    if S.Read(UnitIsUnit,"target","player")==true or guid==S.Text(S.Read(UnitGUID,"player")) then
        return nil,L("Это твой персонаж. Выбери другого игрока.")
    end
    local className,class=S.Read(UnitClass,"target")
    local metadata={class=S.Text(class),className=S.Text(className),level=S.Number(S.Read(UnitLevel,"target")),guild=S.Text(S.Read(GetGuildInfo,"target"))}
    if S.Text(S.Read(UnitGUID,"target"))~=guid or S.FullName("target")~=name then
        return nil,L("Цель изменилась. Открой досье ещё раз.")
    end
    return name,metadata
end
function S.OpenCurrentPerson()
    if not active then return false end
    local name,metadata=S.CurrentPerson()
    if not name then S.Print(metadata);return false end
    if S.Relations then
        local ok,reason=S.Relations.Remember(name,metadata)
        if not ok then
            S.Print(reason or L("Не удалось сохранить имя."))
            if not S.Memory.Get(name) then return false end
        end
    end
    S.Book:Open(name);return true
end

function S.Command(message)
    local command, value = (message or ""):match("^%s*(%S*)%s*(.-)%s*$")
    command = (command or ""):lower()
    if not active then
        S.Print(S.startupError or L("Ожидается загрузка подходящего клиента Forever."))
        if (command=="diagnose" or command=="debug") and S.Runtime then S.Print(S.Runtime.Report()) end
        return
    end
    if command == "" or command == "settings" then S.Panels:ToggleSettings(); return
    elseif command=="drafts" then S.Panels:ShowDrafts();return
    elseif command=="rivals" then if S.Rivals then S.Rivals:Open() end;return
    elseif command=="clip" then
        if not S.Replay then return end
        local ok,saved,why=stage("bookmark",S.Replay.Bookmark,S.Replay)
        if ok then
            S.Print(L(saved and "Закладка создана до конца сеанса. Посмотреть — /gankmark replay clip"
                or why=="empty" and "За последние 30 секунд нет именных наблюдений или тревог. Закладка не изменена."
                or "Запись сейчас недоступна. Проверь, включено ли наблюдение."))
        end
        return
    elseif command=="replay" then
        local mode=value:lower()
        if mode~="" and mode~="live" and mode~="death" and mode~="clip" and mode~="demo" then
            S.Print("/gankmark replay [live|death|clip|demo]")
        elseif S.ReplayUI then stage("replay-view",S.ReplayUI.Show,S.ReplayUI,mode~="" and mode or nil) end
        return
    elseif command=="session" then if S.Session then S.Session:Show() end;return
    elseif command=="demo" or (command=="test" and not S.db.enabled) then
        S.Panels:ShowDemo();return
    elseif command=="guard" then S.Panels:ShowGuard();return
    elseif command=="map" then if S.MapUI then S.MapUI:Open() end;return
    elseif command=="player" then if S.People then S.People.Open(value~="" and value or nil) end;return
    elseif command == "minimize" then
        S.db.minimap=true
        -- Minimize changes presentation only. Detection and personal records
        -- keep their existing enabled state, filters and alert preferences.
        S.Panels:ActivatePrimaryWindow(nil)
        S.Command("background on");return
    elseif command == "minimap" then
        if value=="reset" then
            S.db.minimap=true;S.db.minimapAngle=S.defaults.minimapAngle;S.db.minimapRadius=S.defaults.minimapRadius
        elseif value=="on" then S.db.minimap=true
        elseif value=="off" then S.db.minimap=false
        elseif value=="" or value=="toggle" then S.db.minimap=not S.db.minimap
        else S.Print(L("/gankmark minimap on|off|reset — значок у миникарты."));return end
    elseif command == "minimapgap" then
        local gap=S.Number(tonumber(value))
        if not gap then S.Print(L("/gankmark minimapgap 10 — отступ значка от миникарты, 0–40."));return end
        S.db.minimapRadius=math.max(0,math.min(40,gap))
    elseif command == "background" then
        if value~="" and value~="toggle" and value~="on" and value~="off" then
            S.Print(L("/gankmark background on|off — фоновый режим: показывать только актуальные угрозы."));return
        end
        local enabled=value=="on" or (value~="off" and not S.db.background)
        if enabled~=S.db.background then
            S.db.background=enabled
            S.UI:HideTooltip();S.UI.frozen=nil;S.UI.page=1;S.UI.skipFreeze=true
            -- A display-mode change is not a new encounter. Keep model and
            -- cooldown state intact; discard the old banner instead of replaying it.
            S.alertUntil=nil
            if S.Panels.banner then S.Panels.banner:Hide() end
            S.RequestRefresh()
        end
    elseif command == "bg" then
        if value=="on" then S.db.quietBG=true elseif value=="off" then S.db.quietBG=false else S.db.quietBG=not S.db.quietBG end
    elseif command == "snooze" then
        local n=value=="" and 5 or S.Number(tonumber(value))
        if not n or n<0 or n>120 then S.Print(L("/gankmark snooze 5 - пауза тревог; snooze 0 - продолжить.")); return end
        S.Context:Snooze(n)
    elseif command == "banners" then S.db.banners=not S.db.banners
    elseif command == "channel" then
        if value~="Master" and value~="SFX" then S.Print("/gankmark channel Master|SFX");return end
        S.db.soundChannel=value
    elseif command == "soundgap" then
        local n=S.Number(tonumber(value));if not n then return end
        S.db.soundGap=math.max(1.5,math.min(15,n))
    elseif command == "tooltips" then S.db.tooltips=not S.db.tooltips;S.UI:HideTooltip()
    elseif command == "remember" then
        local enabled=value=="on" or (value=="" and not S.db.rememberJournal)
        if value=="confirm" then
            if not S.Panels:ConsumeHistoryPrompt("forget") then return end
        elseif value=="off" or (value=="" and not enabled) then
            if S.db.rememberJournal then S.Panels:AskHistory("forget") end
            return
        elseif not enabled then
            S.Print(L("/gankmark remember on|off — сохранение наблюдений между сеансами."));return
        elseif S.Panels.historyPrompt then S.Panels.historyPrompt:Hide() end
        S.Memory.SetPersistence(enabled)
        S.db.journal=enabled and S.Features.journal or {}
    elseif command == "deaths" then
        if value~="" and value~="on" and value~="off" then S.Print(L("/gankmark deaths on|off — запоминать подтверждённые смерти от игроков."));return end
        local enabled=value=="on" or (value~="off" and not S.db.rememberDeaths)
        if S.SocialCapture then S.SocialCapture.SetEnabled(enabled) else S.db.rememberDeaths=enabled end
    elseif command == "tags" then
        S.Panels:BuildSettings();S.Panels:Sync();S.Panels:SelectTab("blacklist");S.Panels.settings:Show();return
    elseif command == "favorites" then
        S.Book:Open();S.Book:SetPeopleFilter("favorite");return
    elseif command == "person" then
        if value=="" then S.OpenCurrentPerson();return end
        if not S.ValidName(value) then S.Print(L("/gankmark person Имя Фамилия — сохранить контакт и открыть досье."));return end
        local ok,reason=S.Relations.Remember(value)
        if not ok then S.Print(reason);if not S.Memory.Get(value) then return end end
        S.Book:Open(value);return
    elseif command == "favorite" then
        local name,reason=value,nil
        if name=="" then name,reason=S.CurrentPerson() end
        if not S.ValidName(name) then S.Print(type(reason)=="string" and reason or L("/gankmark favorite Имя Фамилия"));return end
        local ok,message=S.Relations.Toggle(name,"favorite")
        if not ok then S.Print(message);return end
        S.Print(name..(S.Relations.Has(name,"favorite") and L(" — в избранном.") or L(" — убран из избранного.")))
    elseif command == "combatcompact" then S.SetLayout({combatCompact=not S.LayoutValue("combatCompact")})
    elseif command == "combatrows" then
        local n=S.Number(tonumber(value));if not n then S.Print(L("/gankmark combatrows 3 - строки боевого вида, 3-8."));return end
        S.SetLayout({combatRows=math.max(3,math.min(S.MAX_ROWS,math.floor(n)))})
    elseif command == "scale" then
        local n=S.Number(tonumber(value));if not n then S.Print(L("/gankmark scale 100 - масштаб 60-160 процентов."));return end
        S.SetLayout({scale=math.max(0.6,math.min(1.6,n/100))})
    elseif command == "note" then
        local name,reason=value,nil
        if name=="" then name,reason=S.CurrentPerson() end
        if not name and reason then S.Print(reason);return end
        if not S.ValidName(name) then S.Print(L("/gankmark note Имя Фамилия - заметка об игроке."));return end
        S.Panels:ShowNote(name);return
    elseif command == "preset" then
        if value=="balanced" then S.SetLayout({rows=6,width=380,compact=false,combatRows=3,combatCompact=true,autoHeight=true})
        elseif value=="minimal" then S.SetLayout({rows=3,width=340,compact=true,combatRows=3,combatCompact=true,autoHeight=true})
        elseif value=="large" then S.SetLayout({rows=8,width=460,compact=false,combatRows=6,combatCompact=false,autoHeight=true})
        else S.Print("/gankmark preset balanced|minimal|large");return end
    elseif command == "recent" then S.Panels:ShowRecentAlerts();return
    elseif command == "journal" or command == "watchlist" or command == "blacklist" then S.Book:Open(nil,command~="journal"); return
    elseif command == "autoblacklist" then
        if value=="on" or value=="off" then S.Blacklist.SetEnabled(value=="on")
        elseif value~="" and value~="status" then S.Print("/gankmark autoblacklist on|off|status");return end
        local status,detail=S.Blacklist.Status();S.Print(status..". "..detail)
    elseif command == "book" then S.Book:Toggle(); return
    elseif command == "stats" then S.StatisticsUI:Open(); return
    elseif command == "news" then S.WhatsNew:Show(); return
    elseif command == "language" then
        if value=="apply" then S.Locale:Reload();return end
        local choice=({auto="auto",ru="ruRU",en="enUS",ruRU="ruRU",enUS="enUS"})[value]
        if not choice then S.Print(L("/gankmark language auto|ru|en — язык; language apply — применить вне боя."));return end
        S.Locale:SetPreference(choice)
        S.Print(L("Язык сохранён. Применить: /gankmark language apply или кнопка в настройках."))
        S.Panels:Sync();return
    elseif command == "dossier" then
        if value=="" then S.OpenCurrentPerson();return end
        if not S.ValidName(value) then S.Print(L("/gankmark dossier Имя Фамилия"));return end
        S.Book:Open(value);return
    elseif command == "archive" then S.Panels:ShowJournal(false);return
    elseif command == "booktest" then S.Book:Demo();return
    elseif command == "watch" then
        local name,reason=value,nil
        if name=="" then name,reason=S.CurrentPerson() end
        if not name and reason then S.Print(reason);return end
        if not S.ValidName(name) then S.Print(L("/gankmark watch Имя Фамилия - добавить или убрать метку.")); return end
        S.Features.ToggleWatch({name=name}); return
    elseif command == "find" then S.Features.SetFilter(value); S.Panels:Sync(); return
    elseif command == "knownkillers" then
        if value~="on" and value~="off" then S.Print(L("/gankmark knownkillers on|off - предупреждать о прежних убийцах."));return end
        S.db.warnKnownKillers=value=="on"
        S.Print(S.db.warnKnownKillers and L("Предупреждения о прежних убийцах включены.") or L("Предупреждения о прежних убийцах выключены; история сохранена."))
    elseif command == "profile" then
        if value~="all" and value~="danger" and value~="silent" then S.Print("/gankmark profile all|danger|silent"); return end
        S.db.profile=value
    elseif command == "diagnose" then S.Panels:ShowDiagnosis(state); return
    elseif command == "autoheight" then S.SetLayout({autoHeight=not S.LayoutValue("autoHeight")})
    elseif command == "opacity" then
        local n=S.Number(tonumber(value))
        if not n then S.Print(L("/gankmark opacity 92 - непрозрачность фона, 40-100.")); return end
        S.db.opacity=math.max(0.4,math.min(1,n/100))
    elseif command == "compact" then S.SetLayout({compact=not S.LayoutValue("compact")})
    elseif command == "retention" then
        local n=S.Number(tonumber(value))
        if not n then S.Print(L("/gankmark retention 60 - секунды хранения (5-120).")); return end
        S.db.retention=math.max(5,math.min(120,math.floor(n)))
    elseif command == "on" or command == "off" then
        S.db.enabled = command == "on"
        if not S.db.enabled and S.ReplayUI then S.ReplayUI:Hide() end
        S.UI.preview = false
        S.UI:Layout()
        S.Print(S.db.enabled and L("Наблюдение включено.") or L("Наблюдение выключено."))
    elseif command == "sound" then
        if value == "on" then S.db.sound = true
        elseif value == "off" then S.db.sound = false
        else S.db.sound = not S.db.sound end
        S.Print(S.db.sound and L("Звук включён.") or L("Звук выключен."))
    elseif command == "lock" then
        S.db.locked = not S.db.locked
        S.Print(S.db.locked and L("Положение закреплено.") or L("Можно перетаскивать окно за заголовок вне боя."))
    elseif command == "test" then
        S.UI.preview = not S.UI.preview
        if S.UI.preview then S.UI:Layout(); S.Alert(true) end
        S.Print(#state.list > 0 and L("Рядом есть реальные противники: демонстрация не заменит их.") or L("Демонстрационные строки не выбирают цели."))
    elseif command == "plates" or command == "range" then
        if command == "range" then
            if value:lower()=="max" then S.db.rangeMode="max"
            else
                local number = S.Number(tonumber(value))
                if not number then S.Print(L("/gankmark range max - максимальный запрос клиенту; /gankmark range 100 - свой запрос.")); return end
                S.db.range, S.db.rangeMode = math.max(1,math.floor(number)), "custom"
            end
        end
        local restore = command == "plates" and value == "restore"
        S.db.managePlates = not restore
        local done,status = S.Detection.Configure(restore)
        if not done then
            S.Print(status=="combat" and L("Настройки пластин применятся после боя.")
                or status=="restricted" and L("Клиент запретил изменение пластин; повторные попытки остановлены до /reload.")
                or L("API настроек пластин недоступен. Подробности: /gankmark diagnose."))
        elseif status=="partial" then S.Print(L("Часть настроек пластин не восстановлена. Сохранённые значения оставлены для повторной попытки."))
        elseif restore then S.Print(L("Восстановлены настройки пластин, которые не были изменены другими аддонами."))
        else S.Print(L("Настройки запрошены. Режим=") .. S.db.rangeMode .. L("; запрос=") .. (S.db.rangeMode=="max" and S.Detection.MAX_REQUEST or S.db.range) .. L("; клиент сохранил: общая=") .. tostring(getCVar("nameplateMaxDistance")) .. L(", игроки=") .. tostring(getCVar("nameplatePlayerMaxDistance")) .. L(". Это настройки, а не измерение радиуса.")) end
        S.platesWarning = getCVar("nameplateShowEnemies") ~= "1" or getCVar("nameplateShowAll") ~= "1"
    elseif command == "rows" or command == "width" or command == "reset" then
        local changes={}
        if command == "reset" then
            changes={x=S.defaults.x,y=S.defaults.y,width=S.defaults.width,rows=S.defaults.rows,compact=false,autoHeight=true,scale=1,combatRows=3,combatCompact=true}
        else
            local number = S.Number(tonumber(value))
            if not number then S.Print(L("Пример: /gankmark rows 6; /gankmark width 380")); return end
            if command == "rows" then changes.rows = math.max(3, math.min(S.MAX_ROWS, math.floor(number)))
            else changes.width = math.max(340, math.min(520, math.floor(number))) end
        end
        S.SetLayout(changes)
    elseif command == "debug" then debugReport(); return
    else
        S.Print(L("/gankmark - настройки; range max; retention 60; journal; watchlist; watch Имя; find текст; profile all|danger|silent"))
        S.Print(L("demo — пример тревоги и досье / session — итоги вылазки"))
        S.Print(L("replay — последние 30 секунд / replay demo — пример повтора"))
        S.Print(L("clip — сделать закладку / replay clip — открыть закладку"))
        S.Print(L("guard — дозор и дистанция; rivals — личные счёты"))
        S.Print(L("drafts — несохранённые заметки и воспоминания"))
        S.Print(L("/gankmark recent - недавние тревоги за этот сеанс"))
        S.Print("on|off; sound on|off; lock; compact; autoheight; opacity 40-100; diagnose; rows 3-8; width 340-520; reset; test; debug; plates restore")
        S.Print(L("bg on|off; snooze 0-120; combatrows 3-8; combatcompact; scale 60-160; note Имя; preset balanced|minimal|large; banners; tooltips; remember"))
        S.Print(L("background on|off — фоновый режим, наблюдаемые угрозы и прежние убийцы; scale 75|100|125 — быстрый размер"))
        S.Print(L("minimize — свернуть к миникарте; minimap on|off|reset — значок; minimapgap 0-40 — отступ"))
        S.Print(L("book - полевой журнал; dossier Имя - досье; booktest - пример журнала; archive - технический архив прежних версий"))
        S.Print(L("stats — статистика встреч: классы, уровни, локации и активность"))
        S.Print(L("news — что нового; language auto|ru|en — язык интерфейса"))
        S.Print(L("map — карта личных событий; player [Имя] — действия и уведомления игрока"))
        S.Print(L("person — досье текущей цели; favorites — избранное; favorite Имя — переключить избранное; tags — отношения; deaths on|off — память PvP"))
        S.Print(L("knownkillers on|off — предупреждать при новой встрече с подтверждённым прежним убийцей"))
        S.Print(L("ЛКМ - цель; ПКМ - опасный; колесо - страницы. Статусы БЛИЖЕ / ДАЛЬШЕ показывают изменение расстояния. Под курсором порядок удерживается."))
        return
    end
    S.Refresh()
    S.Panels:Sync()
end

SLASH_GANKMARK1 = "/gankmark"
SLASH_GANKMARK2 = "/fsentry" -- compatibility alias for existing keybinds/macros
SlashCmdList.GANKMARK = S.Command

events:SetScript("OnEvent", function(_, event, arg1, arg2, arg3)
    -- Startup can trigger forbidden actions before active=true. Always record
    -- the exact operation first; otherwise the most useful diagnostic is lost.
    if event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then blockedAction(event,arg1,arg2);return
    elseif event == "ADDON_LOADED" then
        if arg1 == addonName and IsLoggedIn and IsLoggedIn() then initialize() end
    elseif event == "PLAYER_LOGIN" then initialize()
    elseif not active then return end
    if event=="UNIT_TARGET" then
        -- Target swaps can precede the next periodic scan. Coalesce player
        -- changes with other dirty events, ignoring NPCs and hidden tokens.
        local unit=S.Text(arg1)
        if S.db.enabled and unit and not dirty and S.Read(UnitIsPlayer,unit)==true then dirty=true end
        return
    end
    if active and S.SocialCapture then stage("death-events",S.SocialCapture.OnEvent,event,arg1,arg2) end
    if active and S.Stealth then stage("stealth-events",S.Stealth.OnEvent,event,arg1,arg2,arg3) end
    if event == "PLAYER_DEAD" or event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" then
        dirty=true
    elseif event == "NAME_PLATE_UNIT_ADDED" then
        local token = S.Text(arg1)
        if token and token:match("^nameplate%d+$") then plates[token] = true end
        dirty=true
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        local token = S.Text(arg1)
        if token then plates[token] = nil end
        dirty=true
    elseif event == "PLAYER_REGEN_ENABLED" then
        if S.pendingLayout then
            for key,value in pairs(S.pendingLayout) do S.db[key]=value end
            S.pendingLayout=nil
        end
        if S.Detection.pending then
            local action=S.Detection.pending
            stage("plates-config",S.Detection.Configure,action=="restore",action=="login")
        end
        if S.Range.pending then S.Range.Rebuild() end
        S.UI:Build()
        S.UI:Layout()
        S.Click:RefreshCalibration()
        S.Refresh()
        S.Panels:Sync()
    elseif event == "PLAYER_REGEN_DISABLED" then
        S.UI:StopDrag()
        -- Combat switches to the current-only view. Do not immediately freeze
        -- the previous snapshot widgets again before the new rows are painted.
        S.UI:HideTooltip()
        S.UI.frozen=nil;S.UI.skipFreeze=true;S.UI.page=1
        S.Refresh()
    elseif event == "PLAYER_LEAVING_WORLD" or event=="PLAYER_ENTERING_WORLD" then
        if S.Perimeter then S.Perimeter:Reset() end
        if S.LiveWatch then stage("live-watch-hide",S.LiveWatch.Hide,S.LiveWatch) end
        if S.Panels.banner then S.Panels.banner:Hide() end
        if event=="PLAYER_LEAVING_WORLD" then return end
        for unit in pairs(plates) do plates[unit] = nil end
        S.Model.Clear(state)
        S.Detection.recovered={}; S.Detection.recoverAt=0
        S.UI.frozen=nil; S.UI.skipFreeze=true
        S.UI.page=1
        plateList()
        S.Refresh()
    elseif event == "SPELLS_CHANGED" then S.Range.Rebuild()
    elseif event == "UI_SCALE_CHANGED" or event == "DISPLAY_SIZE_CHANGED" then
        S.UI:Layout()
        if S.Book.root then S.Book:Scale() end
        if S.Rivals and S.Rivals.frame and S.Rivals.data then stage("rivals-scale",S.Rivals.Size,S.Rivals) end
        S.Panels:ScaleWindows()
        if S.MapUI and S.MapUI.Scale then stage("map-scale",S.MapUI.Scale,S.MapUI) end
        if S.People and S.People.Scale then stage("people-scale",S.People.Scale) end
        S.UI:BlockAll()
        for _, row in pairs(S.Click.rows) do row.calibrated = false end
        S.Click:RefreshCalibration()
    else dirty=true end
end)

for _, event in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_LEAVING_WORLD", "PLAYER_TARGET_CHANGED", "UNIT_TARGET", "PLAYER_FOCUS_CHANGED", "UPDATE_MOUSEOVER_UNIT", "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN", "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED", "SPELLS_CHANGED", "UNIT_SPELLCAST_SUCCEEDED" }) do
    pcall(events.RegisterEvent, events, event)
end

events:SetScript("OnUpdate", function(_, elapsed)
    if not active then return end
    if not S.Combat() and not S.Click.failed then
        stage("roster-build",S.UI.Build,S.UI)
        -- Spread protected tooltip construction across frames to avoid a login hitch.
        if S.UI.root then
            for i = 1, math.max(S.db.rows,S.db.combatRows) do
                if not S.Click.rows[i] then
                    local ok, err = pcall(S.Click.BuildRow, S.Click, i, S.UI.rows[i].hit)
                    if not ok then S.Click:Fail(err) end
                    break
                end
            end
        end
    end
    tick, discovery, maintenance = tick + elapsed, discovery + elapsed, maintenance + elapsed
    if discovery >= 0.5 then
        discovery = 0
        if S.db.enabled then stage("plates",plateList) end
        S.platesWarning = getCVar("nameplateShowEnemies") ~= "1" or getCVar("nameplateShowAll") ~= "1"
    end
    if maintenance >= 3 then
        maintenance = 0
        S.Click:RefreshCalibration()
        -- Removed events normally do this. Prune old tokens after missed events too.
        for unit in pairs(plates) do if S.Read(UnitExists, unit) ~= true then plates[unit] = nil end end
    end
    -- Coalesce bursts of plate/target events into one scan. The regular refresh
    -- still updates HP and timers at 5 Hz, even without incoming events.
    if tick >= 0.2 or (dirty and tick>=0.05) then tick = 0; S.Refresh() end
end)

S.TestHooks = { eventFrame = events, initialize = initialize, state = state }
