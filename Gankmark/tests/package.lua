-- Load exactly the modules shipped to players, in manifest order, with a
-- fresh simulated client and a saved profile for each supported language.
local base=arg and arg[1] or "."
local checks=0
local function check(ok,why)
    assert(ok,why)
    checks=checks+1
end
local function client(locale)
    local args=arg
    arg={base,"package"}
    local c=assert(loadfile(base.."/tests/run.lua"))()
    arg=args
    local function noop() end
    for _,key in ipairs({"SetJustifyV","SetVerticalScroll","SetRotation","SetPushedTexture","SetNormalTexture",
        "SetBlendMode","SetVertexColor","SetDrawLayer","SetHitRectInsets"}) do c.methods[key]=noop end
    function c.methods:SetShown(shown) if shown then self:Show() else self:Hide() end end
    IsInInstance=function() return false,"none" end
    GetLocale=function() return locale end
    c.entities.player={guid="Player-1-ME",first="Local",last="Player",visible=true,player=true}
    Minimap=CreateFrame("Frame","Minimap",UIParent)
    Minimap:SetSize(150,150)
    GankmarkDB=nil
    return c
end
local function loadPackage()
    local S,files,version={},{},nil
    for line in io.lines(base.."/Gankmark.toc") do
        line=line:gsub("%s+$","")
        version=line:match("^## Version:%s*(.+)") or version
        if line:match("%.lua$") and not line:match("^#") then
            assert(not files[line],"duplicate file in manifest: "..line)
            files[line]=true
            assert(loadfile(base.."/"..line))("Gankmark",S)
        end
    end
    check(version and S.VERSION==version,"runtime and manifest versions differ")
    check(S.Locale and #S.Locale.conflicts==0,"conflicting translations loaded from manifest")
    return S
end
local function click(button)
    assert(button:IsVisible(),"cannot click a hidden control")
    assert(button:GetScript("OnClick"))(button,"LeftButton")
end
local function run(locale)
    local c=client(locale)
    local S=loadPackage()
    local p,entities=S.Panels,c.entities
    local eventFrame=S.TestHooks.eventFrame
    local function event(name,...)
        c.advance(0)
        eventFrame.scripts.OnEvent(eventFrame,name,...)
        eventFrame.scripts.OnUpdate(eventFrame,0.06)
    end
    local function update(count)
        for i=1,count or 1 do
            c.advance(0.21)
            eventFrame.scripts.OnUpdate(eventFrame,0.21)
        end
        for stage,err in pairs(S.Runtime.failures) do error(locale.." "..stage.." "..err.message) end
    end
    local name="Mr Child"
    GankmarkDB={language=locale,schema=11,retention=60,notes={[name]="remember"},watchlist={[name]=true}}
    event("ADDON_LOADED","Gankmark");event("PLAYER_LOGIN");event("PLAYER_ENTERING_WORLD");update(10)
    check(S.LocaleCode()==locale and S.db.schema==11,"profile loaded in the wrong language or schema")
    check(S.db.notes[name]=="remember" and S.Features.IsWatched({name=name}),"lost personal notes or marks on startup")
    check(S.db.watchRadius==20 and S.db.liveWatch=="smart","missing Guard defaults on upgrade")
    entities.nameplate2={first="Same",last=c.secret}
    check(S.FullName("nameplate2")==nil,"restricted surname produced an ambiguous target")
    entities.nameplate2=nil

    -- Upgrade an existing profile, then exercise the onboarding and recap
    -- through the installed command and panel paths in both locales.
    S.Command("off");update()
    local before=S.Session:Summary()
    local archiveCount=#S.Memory.db.events
    S.Command("test");update()
    check(not S.db.enabled and p.demoWindow:IsVisible(),"test re-enabled scanning on a disabled profile")
    click(p.demoView.open)
    check(p.demoView.dossier:IsVisible() and not p.demoView.alert:IsVisible(),"preview did not open its sample dossier")
    click(p.demoView.home)
    check(p.settings:IsVisible() and not p.demoWindow:IsVisible(),"preview and settings overlapped")
    click(p.homeReplay);update()
    local player=S.ReplayUI
    check(player.frame:IsVisible() and not p.settings:IsVisible() and player.empty:IsVisible(),"disabled capture should offer the sample")
    click(player.tryDemo);update()
    check(player.view.mode=="demo" and player.index==37 and #player.view.tracks==3,"demo playback or starting event")
    click(player.play)
    player.frame:GetScript("OnUpdate")(player.frame,1)
    check(player.index==39,"playback did not advance")
    S.Command("demo");click(p.demoView.replay)
    check(not p.demoWindow:IsShown() and player.view.mode=="demo" and player.index==37,"tutorial did not link to the replay")
    S.Command("settings");update()
    check(not player.view and not player.frame:GetScript("OnUpdate") and not S.db.enabled,"sample data leaked into live state")
    click(p.homeSession);update()
    check(S.Session.frame:IsVisible() and not p.settings:IsVisible(),"Home did not switch to Session recap")
    S.Command("demo");update()
    check(not S.Session.frame:IsVisible() and p.demoView.alert:IsVisible(),"demo did not reset or overlapped the recap")
    check(S.Session:Summary()==before and #S.Memory.db.events==archiveCount and not S.db.enabled
        and S.db.notes[name]=="remember","preview affected the saved profile or session counters")
    S.Command("on");update()
    S.Command("guard");update()
    check(p.settings:IsVisible() and p.activeTab=="alerts" and p.activeAlertSection=="guard","Guard navigation failed")
    check(p.alertHeading:GetText()==(locale=="enUS" and "Guard and range" or "Дозор и дистанция"),"Guard heading in wrong language")
    click(p.guardModes.off);click(p.guardRadii[0])
    check(S.db.watchRadius==0 and S.db.liveWatch=="off" and p.guardOff:IsVisible(),"Guard off preview or range control unavailable")
    click(p.guardModes.risks);click(p.guardRadii[40])
    check(S.db.watchRadius==40 and S.db.liveWatch=="risks" and not p.guardOff:IsShown(),"Guard mode and warning radius are not independent")
    click(p.guardModes.smart);click(p.guardRadii[20])
    click(p.tabButtons.home);click(p.homeGuard)
    check(p.guardExample:IsVisible() and p.guardModes.smart.selected and p.guardRadii[20].selected,"Home shortcut lost Guard selections")
    S.Command("rivals");update()
    check(S.Rivals.frame:IsVisible() and not p.settings:IsShown(),"Rivals overlaps settings")
    S.Rivals.frame:Hide()

    local enemy={player=true,visible=true,faction="Horde",hostile=true,guid="Player-1-MR",
        first="Mr",last="Child",level=57,hp=2500,maxHP=5000,targetsMe=true,exactDistance=34}
    entities.nameplate1=enemy;entities.target=enemy
    event("NAME_PLATE_UNIT_ADDED","nameplate1");update(2)
    c.drive(true);event("PLAYER_REGEN_DISABLED");update(35)
    check(S.LiveWatch.frame:IsVisible() and not S.LiveWatch.frame.mouseEnabled and not p.banner:IsShown(),
        "persistent combat indicator lost focus, intercepted input or duplicated a banner")
    local btn=S.Minimap.button
    btn:GetScript("OnMouseDown")(btn,"MiddleButton")
    btn:GetScript("OnClick")(btn,"MiddleButton")
    local clip=S.Replay.clip
    check(clip and not player.frame:IsShown() and #clip.alerts>=1 and clip.alerts[1].name==name,
        "combat bookmark opened a window or omitted targeted opponent")
    enemy.targetsMe=false;event("UNIT_TARGET","nameplate1");update()
    check(not S.LiveWatch.frame:IsShown(),"smart Guard persisted after loss of targeting")
    enemy.targetsMe=true;event("UNIT_TARGET","nameplate1");update(35)
    check(S.LiveWatch.frame:IsVisible(),"Guard not restored when targeting resumed")
    S.Command("snooze 5");update()
    check(not S.LiveWatch.frame:IsShown(),"snooze left a warning on screen")
    c.drive(false);event("PLAYER_REGEN_ENABLED");update(3)
    enemy.targetsMe=false
    S.Command("snooze 0");update(5)
    enemy.exactDistance=18;update()
    check(not (p.bannerContext and p.bannerContext.radius),"distance warning without a confirmed crossing")
    update(2)
    check(p.bannerContext and p.bannerContext.radius==20 and p.bannerContext.cohortCount==1,"missing or duplicated perimeter alert")
    S.Command("session");update()
    check(S.Session.frame:IsVisible() and S.Session.encounters==1 and S.Session.targets>=1 and S.Session.alerts>0,
        "real roster events did not reach the recap or duplicate sources counted twice")
    check(not S.Session:Summary():find(name,1,true) and not S.Session:Summary():find("remember",1,true),
        "summary exposed the saved contact or a note")
    click(S.Session.replay);update()
    check(player.view.mode=="live" and not S.Session.frame:IsVisible() and #player.view.tracks==1
        and player.view.tracks[1].name==name,"merged aliases must feed one replay track from Session")
    local t=player.view.tracks[1]
    local targeted,warned,closing=false,false,false
    for _,slot in pairs(t.slots) do
        if slot.targetsMe then targeted=true end
        if slot.alert then warned=true end
        if slot.kind=="near" then closing=true end
    end
    check(targeted and warned and closing,"live model/alert hooks omitted distance or target facts")
    S.Command("replay clip")
    check(player.view.mode=="clip" and player.view.tracks[1].slots[60].targetsMe and S.Replay.clip==clip,"bookmark drift")
    S.Command("clip")
    check(S.Replay.clip~=clip and player.view.tracks[1].slots[60].targetsMe,"replacement changed a viewer already open")
    S.Command("recent");update()
    check(not player.frame:IsVisible() and not player.view,"hidden viewer retained a replay")
    check(not S.Session.frame:IsVisible(),"recent alerts overlap the session recap")
    check(p.alertSections.history:IsVisible() and p.activeAlertSection=="history","recent alerts did not open from the command")

    click(p.tabButtons.data);click(p.openStorage)
    check(p.storage:IsVisible() and not p.settings:IsShown(),"storage overlaps settings")
    p.storage:Hide();p:SelectTab("home");p.settings:Show();p:Sync()
    local stats,scans=S.Memory.StorageStats,0
    S.Memory.StorageStats=function(...) scans=scans+1;return stats(...) end
    for i=1,100 do c.advance(0.2);p:Tick() end
    S.Memory.StorageStats=stats
    check(scans==0,"hidden archive scanned "..scans.." times while Home was visible")
    click(p.tabButtons.data);p:Tick()
    check(p.archiveStatus:GetText()~="" and p.remember:IsVisible(),"storage summary unavailable after returning from Home")

    local archive=S.Memory.db
    local function saved()
        return S.db.rememberJournal and S.db.memory==archive and S.Memory.db==archive and #archive.events>0
    end
    check(saved(),"no encounter history before confirmation tests")
    S.Command("remember confirm")
    check(saved(),"command alone disabled persistence")
    click(p.remember);click(p.remember)
    check(saved() and p.historyAction=="forget" and p.historyPrompt:IsVisible(),"repeated toggle skipped confirmation")
    check(p.historyApply.label:GetText()==(locale=="enUS" and "Turn off saving" or "Отключить сохранение"),"wrong persistence confirmation")
    click(p.historyCancel);S.Command("remember confirm")
    check(saved() and not p.historyPrompt:IsShown(),"cancelled persistence prompt was reused")
    S.Command("remember off");c.advance(31);S.Command("remember confirm")
    check(saved() and not p.historyPrompt:IsShown(),"expired persistence prompt was accepted before the next panel tick")
    click(p.remember);click(p.tabButtons.home);S.Command("remember confirm")
    check(saved() and not p.historyPrompt:IsShown(),"navigation left a destructive confirmation armed")
    click(p.tabButtons.data);click(p.remember);click(p.historyApply)
    check(not S.db.rememberJournal and not next(S.db.memory) and S.Memory.db==archive and #archive.events>0,
        "confirmed session-only mode lost current observations or retained persistent data")
    S.Command("remember on");S.Command("remember confirm")
    check(saved(),"saving did not restore the session archive or reused a consumed confirmation")

    p.settings:Hide();p:ShowJournal(false);click(p.clearJournal)
    check(S.Replay.clip,"unrelated confirmation erased the bookmark")
    check(saved() and p.historyAction=="clear" and p.historyApply.label:GetText()==(locale=="enUS" and "Clear observations" or "Удалить наблюдения"),
        "clear operation skipped its own localized confirmation")
    S.Command("remember confirm")
    check(saved() and p.historyAction=="clear","persistence command consumed a clear prompt")
    click(p.historyCancel)
    check(saved() and not p.historyPrompt:IsShown(),"cancelled clear removed observations")
    click(p.clearJournal);c.advance(31);p:Tick()
    check(saved() and not p.historyPrompt:IsShown() and not p:ConsumeHistoryPrompt("clear"),"clear prompt did not expire")
    click(p.clearJournal);p.logWindow:Hide()
    check(saved() and not p.historyPrompt:IsShown(),"closing journal left a clear operation armed")
    p:ShowJournal(false);click(p.clearJournal);click(p.historyApply)
    check(S.db.rememberJournal and S.db.memory==S.Memory.db and #S.Memory.db.events==0 and not next(S.Memory.db.people)
        and #S.Features.journal==0 and not p.historyPrompt:IsShown(),"confirmed clear did not remove the archive and event log")
    check(not S.Replay.clip,"bookmark survived explicit observation clear")
    check(S.db.notes[name]=="remember" and S.db.watchlist[name],"clearing observations erased personal information")
    p.logWindow:Hide()

    -- Notes, indexed entries and uncommitted settings share a session list
    -- without ever moving private drafts into the saved database.
    local reloads=0
    ReloadUI=function() reloads=reloads+1 end
    p:ShowNote(name);p.noteEdit:SetText("Встреча у переправы");p.noteWindow:Hide()
    check(p:DraftCount()==1 and S.db.notes[name]=="remember","closing a note lost or auto-saved the draft")
    S.Command("drafts")
    check(p.draftWindow:IsVisible() and p.draftRows[1].preview:GetText()=="Встреча у переправы"
        and not p.draftNext:IsShown() and p.draftWindow.panelHeight<300,"single note preview or compact layout unavailable")
    click(p.draftBack)
    check(p.draftsShortcut:IsVisible() and not p.draftWindow:IsShown(),"settings did not offer to resume the draft")
    click(p.draftsShortcut);click(p.draftRows[1])
    check(p.noteWindow:IsVisible() and p.noteEdit:GetText()=="Встреча у переправы" and p.noteTarget==name,"wrong note reopened")
    click(p.noteSave)
    check(p:DraftCount()==0 and S.db.notes[name]=="Встреча у переправы","saving left stale changes")
    p:ShowNote(name);p.noteEdit:SetText("")
    check(not S.Locale:Reload() and reloads==0 and p.draftWindow:IsVisible() and p:DraftCount()==1,
        "an intentionally blank change was lost on a language reload")
    click(p.draftRows[1]);click(p.noteCancel)
    check(p:DraftCount()==0 and S.db.notes[name]=="Встреча у переправы","discarding an empty edit erased the original")
    local b=S.Book
    b:Open(name);b:EditRecollection();b.memoryEdit:SetText("North road")
    S.Command("drafts")
    check(p:DraftCount()==1 and p.draftRows[1].draft.kind=="memory" and not b.root:IsShown(),"lost new memory when opening drafts")
    click(p.draftRows[1])
    check(b.root:IsVisible() and b.memoryEditor:IsVisible() and b.memoryEdit:GetText()=="North road","new memory could not resume")
    b:SaveRecollection()
    local record=S.Memory.Recollections(name)[1]
    check(record and record.text=="North road" and p:DraftCount()==0,"saving a new memory failed")
    b:EditRecollection(record);b.memoryEdit:SetText("East road");b:CloseRecollection()
    p:ShowStorage()
    local box=p.storageInputs.people
    local function stage(value) box:SetText(value);box:GetScript("OnTextChanged")(box,true) end
    local previous=box:GetText()
    stage("77");stage(previous)
    check(p:DraftCount()==1,"retyping the stored limit blocked language changes")
    stage("71");S.Command("drafts")
    check(p:DraftCount()==2 and p.draftRows[1].draft.kind=="limits","storage draft missing")
    click(p.draftRows[1])
    check(p.storage:IsVisible() and box:GetText()=="71","resuming staged settings rewrote them")
    click(p.storageCancel);S.Command("drafts");click(p.draftRows[1])
    check(b.memoryID==record.id and b.memoryEdit:GetText()=="East road","lost the target ID when resuming an existing memory")
    b:SaveRecollection();b:Hide()
    check(#S.Memory.Recollections(name)==1 and S.Memory.Recollections(name)[1].text=="East road","editing an entry appended a duplicate")
    for i=1,7 do
        p:ShowNote("Visitor "..string.char(64+i));p.noteEdit:SetText("Draft "..i);p.noteWindow:Hide()
    end
    S.Command("drafts");click(p.draftNext)
    check(p.draftPage==2 and p.draftRows[1].preview:GetText()=="Draft 7" and not p.draftRows[2]:IsShown(),"stale drafts after paging")
    click(p.draftPrev)
    check(p.draftPage==1 and p.draftRows[1].preview:GetText()=="Draft 1" and not p.draftPrev:IsShown(),"draft page did not return")
    for i=1,7 do click(p.draftRows[1]);click(p.noteCancel);S.Command("drafts") end
    check(p.draftEmpty:IsVisible() and p:DraftCount()==0 and S.Locale:Reload() and reloads==1,"discarded drafts block language reloads")

    -- Freeze before the recap is readable, then annotate the open viewer
    -- without seeking, starting playback or using the current target.
    S.Command("on");update(5)
    local death=GetServerTime()
    C_DeathRecap={GetRecapEvents=function()
        return {{timestamp=death,destGUID=entities.player.guid,sourceGUID=enemy.guid,
            sourceFlags=0x548,event="SPELL_DAMAGE",overkill=10,hideCaster=false}}
    end}
    event("PLAYER_DEAD")
    S.Command("replay")
    check(player.view.dead and not player.view.killer,"death replay guessed an identity")
    player:Seek(27)
    update(4)
    check(player.view.killer==name and player.view.tracks[1].confirmed and player.index==27 and not player.playing,
        "deferred confirmation must keep the cursor and bind to the exact source")
    S.Command("replay live")
    check(#player.view.tracks==0,"live recording continued after death")
    S.Command("replay death")
    check(player.view.killer==name,"frozen death lost during mode change")
    event("PLAYER_ALIVE");update(4)
    S.Command("replay live")
    check(#player.view.tracks==1 and not player.view.dead and not player.view.killer,"prior death leaked into a new life")
    S.Command("off");update()
    check(not player.view and not S.Replay.death and #S.Replay:Snapshot().frames==0,"disabling observation left private samples")
    check(not S.db.replay and not S.db.Replay and not S.db.tracks and not S.db.frames,"replay became persistent")
    update()
end
run("enUS")
run("ruRU")
print("PASS package: "..checks.." assertions in enUS and ruRU, manifest order, Lua 5.1.")
