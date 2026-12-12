-- Language/settings UI contracts in simulated Lua 5.1; no native font or security claim.
-- Usage: lua tests/locale_panels.lua /path/to/Gankmark
local base=arg and arg[1] or "."
local checks=0
local function check(ok,name) assert(ok,name);checks=checks+1 end
local methods={}
local function make(kind,name,parent,template)
    assert(not template or not template:find("Secure"),"notes and copy windows must be unprotected")
    return setmetatable({kind=kind,name=name,parent=parent,scripts={},points={},shown=true},{__index=methods})
end
CreateFrame=make
function methods:CreateTexture() return make("Texture",nil,self) end
function methods:CreateFontString() return make("FontString",nil,self) end
function methods:SetPoint(point,relative,relativePoint,x,y) self.points[point]={relative=relative,point=relativePoint,x=x,y=y} end
function methods:ClearAllPoints() self.points={} end
function methods:SetSize(w,h) self.w,self.h=w,h end
function methods:SetWidth(w) self.w=w end
function methods:SetHeight(h) self.h=h end
function methods:GetWidth() return self.w or 100 end
function methods:GetHeight() return self.h or 100 end
function methods:SetText(v) self.text=v or "";if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self,false) end end
function methods:GetText() return self.text or "" end
function methods:SetScript(key,fn) self.scripts[key]=fn end
function methods:SetScale(v) self.scale=v end
function methods:SetFrameStrata(v) self.strata=v end
function methods:SetMultiLine(v) self.multiline=v end
function methods:SetMaxLetters(v) self.maxLetters=v end
function methods:ClearFocus() self.focused=false end
function methods:SetFocus() self.focused=true end
function methods:HighlightText() self.highlighted=true end
function methods:Show() local was=self.shown;self.shown=true;if not was and self.scripts.OnShow then self.scripts.OnShow(self) end end
function methods:Hide() self.shown=false;if self.scripts.OnHide then self.scripts.OnHide(self) end end
function methods:IsShown() return self.shown end
function methods:SetScrollChild(c) self.child=c end
function methods:GetVerticalScroll() return self.offset or 0 end
function methods:SetVerticalScroll(value) self.offset=value end
function methods:GetCursorPosition() return self.cursor or 0 end
function methods:SetCursorPosition(value) self.cursor=value end
function methods:SetMinMaxValues(lo,hi) self.minimum,self.maximum=lo,hi end
function methods:SetValue(value) self.value=value;if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self,value) end end
function methods:GetValue() return self.value or 0 end
for _,n in ipairs({"SetOrientation","SetValueStep","SetObeyStepOnDrag","SetThumbTexture","SetAutoFocus","SetAllPoints","SetAlpha","SetClampedToScreen","SetFont","SetJustifyH","SetTextColor","SetMovable","SetBackdrop","SetBackdropColor","SetBackdropBorderColor","RegisterForDrag","SetColorTexture","SetWordWrap","SetTextInsets","EnableMouse"}) do methods[n]=function() end end
UIParent=make("Frame","UIParent");UIParent:SetSize(1200,900)
UISpecialFrames={};STANDARD_TEXT_FONT="Test";GetLocale=function() return "ruRU" end
local S={}
local combat,reloads=false,0
InCombatLockdown=function() return combat end
ReloadUI=function() reloads=reloads+1 end
assert(loadfile(base.."/Compat.lua"))("Gankmark",S)
assert(loadfile(base.."/Locale.lua"))("Gankmark",S)
assert(loadfile(base.."/LocalePanels.lua"))("Gankmark",S)
assert(loadfile(base.."/LocaleAlerts.lua"))("Gankmark",S)
assert(loadfile(base.."/LocaleMap.lua"))("Gankmark",S)
assert(loadfile(base.."/Panels.lua"))("Gankmark",S)
-- Modules load before the persisted language is initialized.
S.db=S.Settings({notes={["Игрок с Именем"]="Моя русская заметка"}})
S.db.language="enUS";S.Locale:Initialize(S.db)
local savedNotes=S.db.notes
local P=S.Panels
local seen=false
S.WhatsNew={frame=make("Frame"),Unread=function() return not seen end,Show=function(self)
    seen=true;P:ActivatePrimaryWindow(self.frame);self.frame:Show()
end}
S.Command=function() end
P:BuildSettings();P:SyncLanguage()
local function click(widget) widget.scripts.OnClick(widget) end
check(P.tabButtons.language.label.text=="Language & news *","unread release has a small settings-tab marker")
check(P.languageButtons.auto.label.text=="Automatic" and P.languageButtons.ruRU.label.text=="Русский" and P.languageButtons.enUS.label.text=="English","language options identify themselves")
check(P.languageButtons.enUS.selected and P.languageStatus.text=="Currently: English","persisted English choice is shown after module loading")
check(P.whatsNew.label.text=="What's new / new version" and not seen,"news is not opened by settings construction")
check(P.activeTab=="home" and P.tabs.home:IsShown() and not P.tabs.observe:IsShown(),"settings start with everyday choices instead of range internals")
check(P.tabButtons.home.label.text=="Home" and P.homeProfiles.silent.label.text=="Quiet journal","the landing screen is localized")
local commands={}
S.Command=function(command)
    commands[#commands+1]=command
    local profile=command:match("^profile (.+)$")
    if profile then S.db.profile=profile
    elseif command=="background" then S.db.background=not S.db.background
    elseif command=="on" then S.db.enabled=true
    elseif command=="off" then S.db.enabled=false end
end
local originalWidth,originalSound,originalRetention=S.db.width,S.db.sound,S.db.retention
S.db.enabled=false;S.db.background=true
click(P.homeProfiles.silent)
check(commands[#commands]=="profile silent" and S.db.profile=="silent","profile cards reuse the existing profile command")
check(P.homeProfiles.silent.selected and not P.homeProfiles.all.selected and not P.homeProfiles.danger.selected,"exactly the selected profile is highlighted")
check(not S.db.enabled and S.db.background and S.db.notes==savedNotes and S.db.width==originalWidth and S.db.sound==originalSound and S.db.retention==originalRetention,"profile choice preserves disabled capture, background, personal data and layout")
check(P.homeBackgroundHelp.text:find("Observation is off",1,true),"off-state guidance does not claim that capture continues")
click(P.homeBackground)
check(commands[#commands]=="background" and not S.db.background and not S.db.enabled and S.db.profile=="silent","background action changes presentation without re-enabling capture or changing alert policy")
click(P.homeObservation)
check(commands[#commands]=="on" and S.db.enabled and P.homeObservation.selected,"observation changes only by its explicit control")
click(P.homeAlertSettings)
check(P.activeTab=="alerts" and not P.tabs.home:IsShown(),"landing shortcut opens the existing alert policy page")
click(P.mapShortcut);check(commands[#commands]=="map" and P.mapShortcut.label.text=="Encounter map","map is directly discoverable from settings")
click(P.journalShortcut);check(commands[#commands]=="journal","journal shortcut reuses navigation command")
click(P.bookExample);check(commands[#commands]=="booktest","demo remains available under journal settings")
check(P.controlsHelp.helpBody:find("Ctrl+right-click",1,true) and P.controlsHelp.helpBody:find("personal note",1,true),"compact controls help includes personal actions without a permanent dense legend")
click(P.homeProfiles.all);P:SelectTab("home")
local sidebar={}
for _,b in pairs(P.tabButtons) do sidebar[#sidebar+1]=b end
for _,b in ipairs({P.controlsHelp,P.journalShortcut,P.mapShortcut,P.statisticsButton,P.diagnoseShortcut}) do sidebar[#sidebar+1]=b end
table.sort(sidebar,function(a,b) return a.points.TOPLEFT.y>b.points.TOPLEFT.y end)
for i=2,#sidebar do
    check(-sidebar[i-1].points.TOPLEFT.y+sidebar[i-1].h<=-sidebar[i].points.TOPLEFT.y,"sidebar tabs do not overlap")
end
click(P.languageReload)
check(reloads==0,"active language does not reload unnecessarily")
click(P.languageButtons.ruRU)
check(S.db.language=="ruRU" and S.Locale.active=="enUS" and S.Locale:Pending(),"selection saves immediately but does not partially switch the interface")
check(P.languageButtons.ruRU.selected and P.languageStatus.text:find("reload",1,true),"pending selection explains the explicit reload")
combat=true;P:SyncLanguage();click(P.languageReload)
check(reloads==0 and P.languageReload.label.text=="Apply after combat","combat prevents a language reload and explains why")
combat=false;P:SyncLanguage();click(P.languageReload)
check(reloads==1,"user can explicitly apply outside combat")
check(S.db.notes==savedNotes and S.db.notes["Игрок с Именем"]=="Моя русская заметка","language selection leaves saved personal text intact")
click(P.languageButtons.enUS)
check(not S.Locale:Pending(),"selecting the current language cancels pending application")
P.settings:Show();click(P.whatsNew)
check(seen and S.WhatsNew.frame:IsShown() and not P.settings:IsShown(),"opening news replaces settings")
check(P.tabButtons.language.label.text=="Language & news" and P.whatsNew.label.text=="What's new","reading news removes both unread indicators")
P:ActivatePrimaryWindow(P.settings);P.settings:Show()
check(not S.WhatsNew.frame:IsShown(),"opening another main panel hides news")
S.Memory={StorageStats=function() return {people=11,events=14,unsavedActive=0,maxPeople=300,maxEvents=600} end}
P:UpdateArchiveStatus()
check(P.archiveStatus.text=="Archive: 11 names / 14 entries","English counts use plural names and entries rather than Russian endings")
-- Storage inputs are staged independently from the ordinary immediate-save
-- settings. Use a predictable backend to exercise confirmation, not its pruning.
local stored={people=11,events=14,zones=6,recollections=4,contacts=3,deaths=2}
local applyCalls,confirmedCalls=0,0
local savedStorage={}
S.Memory.StorageStats=function() return stored end
S.Memory.PreviewStorageLimits=function(values)
    local function removed(count,limit) return limit>0 and math.max(0,count-limit) or 0 end
    local preview={peopleRemoved=removed(stored.people,values.people),eventsRemoved=removed(stored.events,values.events),zonesRemoved=0}
    preview.requiresConfirmation=preview.peopleRemoved+preview.eventsRemoved>0
    return preview
end
S.Memory.ApplyStorageLimits=function(values,confirmed)
    applyCalls=applyCalls+1;if confirmed then confirmedCalls=confirmedCalls+1 end
    for key,value in pairs(values) do
        local setting="archive"..key:sub(1,1):upper()..key:sub(2)
        savedStorage[setting]=value;S.db[setting]=value
    end
    local preview=S.Memory.PreviewStorageLimits(values)
    stored.people=stored.people-preview.peopleRemoved;stored.events=stored.events-preview.eventsRemoved
    return true
end
S.Context={Status=function() return "ready" end};S.UI={}
local previewNow=100
local originalNow=S.Now;S.Now=function() return previewNow end
local previewOK,previewReason=true,nil
S.Alerts={PreviewSound=function() return previewOK,previewReason end,CategoryLabel=function() return "Targeting you" end}
click(P.soundPreviews.target)
check(P.soundStatus.text=="Playing: Targeting you","sound preview gives local success feedback")
previewOK=false;previewReason="off";click(P.soundPreviews.target)
check(P.soundStatus.text=="This event is set to No sound.","category silence explains why Listen produced no audio")
previewReason="muted";S.db.sound=false;click(P.soundPreviews.target)
check(P.soundStatus.text:find("Sound is off",1,true),"master sound mute gives actionable feedback")
S.db.sound=true;S.Context.Muted=function() return true end;click(P.soundPreviews.target)
check(P.soundStatus.text=="Preview paused: ready","preview honors context mute and reports its cause")
S.Context.Muted=function() return false end;previewReason="unavailable";click(P.soundPreviews.target)
check(P.soundStatus.text:find("Sound unavailable",1,true),"unavailable audio reports failure without claiming playback")
previewNow=107
check(not P:GetPreviewFeedback("sound"),"temporary preview feedback expires without stored preferences")
S.Alerts=nil;S.Now=originalNow
GameTooltip={GetOwner=function(self) return self.owner end,SetOwner=function(self,owner) self.owner=owner end,SetText=function(self,value) self.text=value end,AddLine=function(self,value) self.body=value end,Show=function(self) self.shown=true end,Hide=function(self) self.owner=nil;self.shown=false end}
P.controlsHelp.scripts.OnEnter();check(GameTooltip.owner==P.controlsHelp and GameTooltip.body==P.controlsHelp.helpBody,"controls help can be discovered by hover")
P.controlsHelp:Hide();check(not GameTooltip.shown,"hiding controls dismisses its owned tooltip")
P.controlsHelp:Show();click(P.controlsHelp);check(GameTooltip.owner==P.controlsHelp,"controls help also opens on click")
P.controlsHelp.scripts.OnLeave();check(not GameTooltip.shown,"leaving controls dismisses help")
S.LayoutValue=function(key) return S.db[key] end
S.RequestRefresh=function() end
click(P.homeGuard)
check(P.activeAlertSection=="guard" and P.guardModes.smart.selected and P.guardRadii[20].selected,"Guard shows enabled defaults")
click(P.guardModes.risks);click(P.guardRadii[30])
check(S.db.liveWatch=="risks" and S.db.watchRadius==30 and P.guardModes.risks.selected and not P.guardRadii[20].selected,"Guard updates options independently")
click(P.guardModes.off);check(P.guardOff:IsShown() and S.db.watchRadius==30,"live display off does not disable range alerts")
click(P.homeRivals);check(commands[#commands]=="rivals","home opens rivals")
click(P.homeRecent);check(P.activeAlertSection=="history","recent shortcut selects session list")
local function edit(key,value)
    local box=P.storageInputs[key];box:SetText(value);box.scripts.OnTextChanged(box,true)
end
click(P.openStorage)
check(P.storage:IsShown() and not P.settings:IsShown(),"storage replaces the settings reading window")
check(P.storageInputs.people.text=="3000" and P.storageInputs.events.text=="12000","new archive defaults are shown without the old fixed limits")
check(P.storageCounts.deaths.text=="Total saved: 2 / Limit: unlimited","per-player death limit distinguishes the aggregate count and unlimited capacity")
check(P.storageApply.label.text=="Apply limits" and P.storageCancel.label.text=="Discard changes","storage action labels are localized")
edit("people","");P:Sync()
check(P.storageInputs.people.text=="" and S.db.archivePeople==3000,"periodic settings sync preserves an unfinished draft without saving it")
click(P.storageApply)
check(applyCalls==0 and P.storageMessage.text:find("whole numbers",1,true),"empty input is rejected without silently choosing a destructive value")
for _,invalid in ipairs({"-1","1.5","1e3","1000001"}) do
    edit("people",invalid);click(P.storageApply)
    check(applyCalls==0,"invalid numeric draft is rejected: "..invalid)
end
edit("people","0");edit("events","0");edit("days","0");edit("zones","0")
edit("recollections","0");edit("contacts","0");edit("deaths","0")
click(P.storageApply)
check(applyCalls==1 and confirmedCalls==0 and S.db.archivePeople==0 and S.db.archiveEvents==0,"unlimited storage applies without destructive confirmation")
check(P.archiveDetail.text=="Limits: names — unlimited / events — unlimited","ordinary data summary reports configured unlimited limits")
edit("people","2");edit("events","5");click(P.storageApply)
check(applyCalls==1 and P.storageApply.label.text=="Confirm deletion","shrinking waits for explicit confirmation before applying")
check(P.storageMessage.text:find("9 names, 9 events",1,true) and stored.people==11 and stored.events==14,"preview reports exact deletion counts without changing data")
P:Sync()
check(P.storageInputs.people.text=="2" and P.storageConfirmation~=nil,"periodic sync preserves the staged confirmation and inputs")
click(P.storageCancel)
check(applyCalls==1 and P.storageInputs.people.text=="0" and not P.storageConfirmation and stored.people==11,"discard restores saved limits and leaves all data intact")
edit("people","2");edit("events","5");click(P.storageApply)
edit("people","3")
check(not P.storageConfirmation and P.storageApply.label.text=="Apply limits","editing after a preview invalidates its confirmation")
click(P.storageApply);stored.people=12;click(P.storageApply)
check(applyCalls==1 and P.storageMessage.text:find("9 names, 9 events",1,true),"new removal counts require a refreshed confirmation")
click(P.storageApply)
check(applyCalls==2 and confirmedCalls==1 and stored.people==3 and stored.events==5,"second click applies only the confirmed preview")
edit("recollections","1");edit("contacts","1");edit("deaths","1");click(P.storageApply)
check(applyCalls==3 and confirmedCalls==1 and stored.recollections==4 and stored.contacts==3 and stored.deaths==2,"lower personal limits preserve existing records without requesting deletion")
edit("people","1");click(P.storageApply);P.storage:Hide();P:ShowStorage()
check(P.storageInputs.people.text=="1" and not P.storageConfirmation,"reopening preserves drafts but requires a fresh removal preview")
P:ActivatePrimaryWindow(P.settings);P.settings:Show()
check(not P.storage:IsShown(),"returning to settings hides the storage reading window")
P:ShowNote("Игрок с Именем")
check(P.noteName.text=="Игрок с Именем" and P.noteEdit.text=="Моя русская заметка","translated note editor preserves the player name and authored note")
check(P.noteSave.label.text=="Save" and P.noteCancel.label.text=="Discard changes","note controls use selected language")
click(P.languageButtons.auto)
check(S.db.language=="auto" and S.Locale:Pending(),"automatic choice resolves against the Russian client without live switching")
S.Locale:Initialize(S.db);P:SyncLanguage();P:UpdateArchiveStatus()
check(P.languageStatus.text=="Сейчас: Русский" and P.archiveStatus.text=="Архив: 3 имени / 5 записей","Russian display and plural forms remain available after initialization")
P:ResetStorageDraft();P:SyncStorage()
check(P.storageApply.label.text=="Применить лимиты" and P.storageCounts.deaths.text=="Сохранено всего: 2 / Лимит: 1","Russian storage actions and current counts use the selected language")
print("PASS locale panels: "..checks.." assertions (simulated Lua 5.1)")
