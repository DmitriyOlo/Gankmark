-- Lua 5.1 simulations of personal preferences, public identity and reminders.
-- Native menu layout, protected behavior and rendering need the game client.
local base=arg and arg[1] or "."
local S,checks={},0
local function check(value,message) assert(value,message);checks=checks+1 end
local now,epoch=100,1800000000
local secret={}
issecretvalue=function(value) return rawequal(value,secret) end
GetTime=function() return now end
GetServerTime=function() return epoch end
GetLocale=function() return "enUS" end
InCombatLockdown=function() return false end
assert(loadfile(base.."/Compat.lua"))("Gankmark",S)
assert(loadfile(base.."/Locale.lua"))("Gankmark",S)
assert(loadfile(base.."/LocalePeople.lua"))("Gankmark",S)
assert(loadfile(base.."/People.lua"))("Gankmark",S)
local P=S.People
local normalize=P.Sanitize({["Full Name"]={muteUntil=epoch+900,remind=true,session=true},["Other Name"]={mutePermanent=true},
    ["Bad\nName"]={remind=true},["Hidden Person"]=secret,["Empty Person"]={},["Invalid Date"]={muteUntil=0/0}})
check(normalize["Full Name"].remind and not normalize["Full Name"].session,"preferences preserve deliberate reminder, not session-only state")
check(normalize["Other Name"].mutePermanent and not normalize["Bad\nName"] and not normalize["Hidden Person"] and not normalize["Empty Person"] and not normalize["Invalid Date"],"invalid names, secrets and empty entries are discarded")
local output={notes={['Full Name']='Authored note'},memory={events={1}}}
P.NormalizeSettings(output,{peoplePrefs=normalize})
check(output.peoplePrefs["Full Name"]~=normalize["Full Name"] and output.notes["Full Name"]=="Authored note" and output.memory.events[1]==1,"normalization owns a copy and preserves other authored/history data")
local roundtrip=S.Settings({schema=11,peoplePrefs=normalize,notes={['Full Name']='Authored note'}})
check(roundtrip.peoplePrefs and roundtrip.peoplePrefs["Full Name"].remind and roundtrip.peoplePrefs["Other Name"].mutePermanent and roundtrip.notes["Full Name"]=="Authored note","ordinary settings reload preserves validated notification preferences and notes")
S.db={enabled=true,background=false,profile="all",notes={['Full Name']='Helps with quests.'},watchlist={},peoplePrefs={}}
S.Features={IsWatched=function(r) return S.db.watchlist[r.name]==true end,IsKnownKiller=function(r) return r.known==true end}
S.Context={Muted=function() return false end}
P.Initialize()
check(P.SetMute("Full Name","15m") and P.Muted("Full Name"),"15-minute mute starts")
check(S.db.peoplePrefs["Full Name"].muteUntil==epoch+900,"timed mute uses absolute wall time across reloads")
check(not P.Muted("Full Name Other") and not P.Muted("Full"),"mute matches only an exact full name")
check(not P.AllowsAlert({name="Full Name"},"new") and P.AllowsAlert({name="Full Name"},"target"),"ordinary detection muted, targeting bypasses")
check(P.AllowsAlert({name="Full Name",targetsMe=true},"new") and P.AllowsAlert({name="Full Name"},"attack"),"actual targeting and attack never silenced by ordinary mute")
S.db.watchlist["Full Name"]=true
check(P.AllowsAlert({name="Full Name"},"return"),"explicit danger tag bypasses ordinary mute")
S.db.watchlist={}
check(P.AllowsAlert({name="Full Name",known=true},"return"),"verified past killer bypasses ordinary mute")
epoch=epoch+901
check(not P.Muted("Full Name"),"elapsed timed mute resumes without mutating authored history")
P.SetMute("Full Name","session")
check(P.Muted("Full Name") and not S.db.peoplePrefs["Full Name"],"session mute is not persisted")
P.Initialize()
check(not P.Muted("Full Name"),"UI session initialization clears session mute")
P.SetReminder("Full Name",true);P.SetMute("Full Name","permanent");P.Initialize()
check(P.Muted("Full Name") and S.db.peoplePrefs["Full Name"].remind,"permanent mute survives session; reminder preference independently retained")
P.SetMute("Full Name","off")
check(not P.Muted("Full Name") and S.db.peoplePrefs["Full Name"].remind,"resuming ordinary notifications does not erase reminder preference")
local stored=S.db.peoplePrefs["Full Name"]
local originalServer=GetServerTime;GetServerTime=function() return secret end
check(not P.SetMute("Full Name","15m") and S.db.peoplePrefs["Full Name"]==stored,"unreadable clock refuses timed action without modifying previous preferences")
GetServerTime=originalServer
local units={target={name="Full Name",guid="Player-1-123",friendly=true,visible=true},party1={name="Full Name",guid="Player-1-123",friendly=true,visible=false}}
UnitExists=function(unit) return units[unit]~=nil end
UnitIsPlayer=function(unit) return units[unit] and not units[unit].npc end
UnitIsUnit=function(unit,other) return unit==other end
UnitGUID=function(unit) return units[unit] and units[unit].guid end
UnitName=function(unit) return units[unit] and units[unit].name end
UnitIsFriend=function(_,unit) return units[unit] and units[unit].friendly end
UnitCanAttack=function(_,unit) return units[unit] and not units[unit].friendly end
UnitIsConnected=function(unit) return not (units[unit] and units[unit].offline) end
UnitIsVisible=function(unit) return units[unit] and units[unit].visible end
local sent={}
S.Alert=function(...) sent[#sent+1]={...} end
check(P.Observe({"target"},{"party1"},100)==1 and #sent==1,"same exact player in group and target yields one reminder")
check(sent[1][2]=="PLAYER REMINDER: GROUP" and sent[1][3]=="Full Name" and sent[1][6].note=="Helps with quests.","group event has captured exact identity and full personal note")
check(S.db.notes["Full Name"]=="Helps with quests." and not next(S.db.watchlist),"reminder does not invent friendship tags, danger or modify notes")
P.Observe({"target"},{"party1"},101)
check(#sent==1,"unchanged group membership is quiet")
P.Observe({}, {},102);P.Observe({"target"},{"party1"},140)
check(#sent==1,"quick leave and rejoin respects per-name cooldown")
P.Observe({}, {},400);P.Observe({"target"},{"party1"},401)
check(#sent==2,"later group rejoin can remind again")
units.target.friendly=false;P.Observe({}, {},800);P.Observe({"target"},{},801)
check(#sent==2,"hostile players cannot trigger friendly reminders")
units.target.friendly=true;units.target.visible=false;P.Observe({"target"},{},802)
check(#sent==2,"nonvisible target is not claimed nearby")
units.target.visible=true;units.target.guid=secret;P.Observe({"target"},{},803)
check(#sent==2,"secret identity is not used for reminders")
units.target.guid="Player-1-123";units.target.offline=true;P.Observe({"target"},{},804)
check(#sent==2,"offline players cannot trigger reminders")
units.target.offline=nil
local oldGUID=UnitGUID;local reads=0
UnitGUID=function(unit) reads=reads+1;return reads%2==1 and "Player-1-123" or "Player-1-999" end
check(not P.UnitName("target"),"token reuse during name capture is rejected")
UnitGUID=oldGUID
S.db.background=true;P.Observe({"target"},{},805)
check(#sent==2,"background mode stays danger-only")
S.db.background=false;S.db.profile="silent";P.Observe({}, {},1100);P.Observe({"target"},{},1101)
check(#sent==2,"silent profile suppresses friendly reminder")
S.db.profile="all";S.Context.Muted=function() return true end;P.Observe({}, {},1500);P.Observe({"target"},{},1501)
check(#sent==2,"context quieting suppresses friendly reminder")
S.Context.Muted=function() return false end;P.SetMute("Full Name","permanent");P.Observe({}, {},1800);P.Observe({"target"},{},1801)
check(#sent==2,"per-person ordinary mute also suppresses opted-in social reminder")
P.SetMute("Full Name","off");P.SetReminder("Full Name",false);P.Observe({"target"},{},2200)
check(#sent==2 and not S.db.peoplePrefs["Full Name"],"opt-out removes notification preference only")
check(not P.MenuName({name="Full"}) and P.MenuName({name="Full Name"})=="Full Name","unitless context accepts only an exact known local identity")
check(not P.MenuName({name="Full Name",fullName="Other Name"}) and not P.MenuName({name="Full Name",surname="Other"})
    and not P.MenuName({name="Full Name",server="OtherRealm"}),"ambiguous unitless full-name, surname or realm context cannot select a local namesake")
check(P.MenuName({unit="target",name="Wrong Person"})=="Full Name","public unit identity wins over stale menu display label")
local captured
S.Book={Open=function(_,name) captured=name end}
local callbacks={};Menu={ModifyMenu=function(key,callback) callbacks[key]=callback end}
P.RegisterMenus()
check(type(callbacks.MENU_UNIT_TARGET)=="function","available modern menu API registered")
local entries={};local menu={CreateButton=function(_,title,fn) entries[#entries+1]={title=title,fn=fn} end}
callbacks.MENU_UNIT_TARGET(nil,menu,{unit="target"})
check(#entries==4 and entries[1].title=="Open dossier","context provides localized explicit actions")
units.target.name="Changed Player";entries[1].fn()
check(captured=="Full Name","menu action keeps captured identity after target changes")
local before=next(callbacks);P.RegisterMenus()
check(next(callbacks)==before,"repeated registration does not replace registered callbacks")
local registered=0;Menu.ModifyMenu=function() registered=registered+1;error("unsupported menu") end
P.registeredMenus={};check(P.RegisterMenus() and registered>0,"unsupported individual menus fail harmlessly")
Menu=nil;check(P.RegisterMenus()==false,"missing menu API leaves command/panel fallback")
units.target.name="Full Name";P.SetReminder("Full Name",true);P.cooldown={};P.seen={};P.groups={}
local accepted=0
S.Alert=function() accepted=accepted+1;return false,"priority" end
P.Observe({"target"},{},2300);P.Observe({"target"},{},2301)
check(accepted==1 and not P.cooldown["Full Name"],"priority suppression consumes no personal cooldown and does not retry every scan")
P.Observe({}, {},2310);P.Observe({"target"},{},2332)
check(accepted==2,"a later genuine reappearance can remind after a declined warning")
P.SetReminder("Full Name",false)
do
    local group,tokens=nil,{}
    local previous=S.Alert
    S.Alert=function(...) group=select(6,...);return true end
    for i=1,7 do
        local u="party"..(i+8);tokens[#tokens+1]=u
        units[u]={name="Group "..i,guid="Player-1-G"..i,friendly=true,visible=true}
        P.SetReminder("Group "..i,true)
    end
    P.Observe({},tokens,2600)
    check(group and group.cohortCount==7 and #group.others==5 and group.others[1].name=="Group 2" and group.others[5].kind=="friendly","group alert carries exact additional reminder identities")
    check(P.cooldown["Group 6"] and not P.cooldown["Group 7"],"unlisted identities retain their next reminder")
    P.Observe({}, {},2620)
    S.Alerts={IsDuplicate=function(_,category,name) return category=="friendly" and name=="Group 1" end}
    P.Observe({},tokens,3050)
    check(group.name=="Group 2" and group.cohortCount==6 and group.others[5].name=="Group 7","duplicate reminder cannot shadow the rest of a group")
    S.Alerts=nil
    for i=1,7 do P.SetReminder("Group "..i,false) end
    S.Alert=previous
end

-- Minimap information is independent from filtered presentation and snapshots.
assert(loadfile(base.."/Minimap.lua"))("Gankmark",S)
S.UI={fullRecords={{name="Stale Danger",active=false,targetsMe=true},{name="Full Name",active=true,targetsMe=true},
    {name="Killer Name",active=true,known=true},{name="Marked Name",active=true},{name="Other Mark",active=true},
    {name="Demo Player",active=true,demo=true},{name="Full Name",active=false}}}
S.db.watchlist={['Marked Name']=true,['Other Mark']=true}
local summary=S.Minimap:Summary()
check(summary.active==4 and summary.stale==1 and summary.important==4,"minimap counts actual unique active/stale records, excludes demo")
check(#summary.names==3 and summary.names[1].name=="Full Name" and summary.names[2].name=="Killer Name","minimap caps names and prioritizes current targeting before past danger")
check(summary.names[1].reason=="Сейчас выбрал тебя целью","minimap active targeting wording is explicit")
S.Minimap:Observe({})
check(S.Minimap:Summary().active==0 and S.Minimap:Summary().important==0,"failed or empty model observation clears certainty despite an old rendered roster")
S.Minimap:Observe({{name="New Observation",active=true,targetsMe=true}})
check(S.Minimap:Summary().active==1 and S.Minimap:Summary().names[1].name=="New Observation","minimap receives new model observations independently of UI rendering")
S.db.enabled=false;summary=S.Minimap:Summary()
check(summary.active==0 and summary.stale==0 and summary.important==0,"disabled observation cannot show a cached active danger badge")
check(S.L("Сейчас выбрал тебя целью")=="Currently targeting you" and #S.Locale.conflicts==0,"new translations register without conflicts")
local visible,primary,registeredFrame,created=nil,nil,nil,0
local function widget()
    local w={scripts={},shown=true}
    local noop=function() end
    setmetatable(w,{__index=function(_,key) return noop end})
    function w:SetScript(key,fn) self.scripts[key]=fn end
    function w:Show() self.shown=true;if self.scripts.OnShow then self.scripts.OnShow(self) end end
    function w:IsShown() return self.shown end
    function w:Hide() self.shown=false;if self.scripts.OnHide then self.scripts.OnHide(self) end end
    function w:SetText(text) self.text=text end
    function w:SetScale(scale) self.scale=scale end
    function w:CreateFontString() return widget() end
    function w:CreateTexture() return widget() end
    return w
end
CreateFrame=function() created=created+1;return widget() end
UIParent={GetHeight=function() return 768 end,GetWidth=function() return 1024 end}
UISpecialFrames={}
S.Panels={RegisterPrimaryWindow=function(_,frame) registeredFrame=frame end,ActivatePrimaryWindow=function(_,frame) primary=frame end}
S.db.enabled=true
check(P.Open("Full Name") and P.frame.shown and registeredFrame==P.frame and primary==P.frame,"player panel participates in main-panel exclusivity")
do
    local view={mode="dossier",selected="Full Name"};local resumed
    S.Book.ResumeOrigin=function(_,v) resumed=v end
    P.Open("Full Name",view);P.dossierButton.scripts.OnClick()
    check(resumed==view,"player panel restores original dossier")
    resumed=nil;P.Open("Other Name",view);P.dossierButton.scripts.OnClick()
    check(not resumed and captured=="Other Name","stale origin never overrides a different name")
    local old=units.target;units.target=nil
    S.Book.mode="dossier";S.Book.selected="Full Name";S.Book.root={IsShown=function() return false end}
    check(not P.Open() and P.name=="Other Name","closed dossiers cannot silently target an old identity")
    units.target=old
    P.Open("Full Name")
end
check(P.nameLabel.text=="Full Name" and P.reminder.text.text=="Friendly-player reminders: off","panel displays captured full identity and translated preference state")
P.reminder.scripts.OnClick()
check(S.db.peoplePrefs["Full Name"].remind==true and P.reminder.text.text=="Friendly-player reminders: on","panel reminder control is explicit and immediately reflected")
local made=created
P.Open("Other Name")
check(P.name=="Other Name" and created==made,"reopening reuses controls with the selected identity")
check(not P.Open("Bad\nName") and P.name=="Other Name","invalid explicit identity cannot silently retarget the action panel")
local longName=string.rep("W",64)
P.Open(longName)
check(P.name==longName and P.nameLabel.text==string.rep("W",28).."...","wide maximum-length name is shortened for display only; exact action identity remains")
GameTooltip={SetOwner=function(self,owner) self.owner=owner end,SetText=function() end,AddLine=function(self,line) self.line=line end,
    Show=function(self) self.shown=true end,GetOwner=function(self) return self.owner end,Hide=function(self) self.shown=false end}
P.nameHit.scripts.OnEnter()
check(GameTooltip.line==longName and GameTooltip.shown,"hover exposes the complete exact name")
P.frame:Hide()
check(not GameTooltip.shown,"closing action panel hides its own name tooltip")
UIParent.GetHeight=function() return 200 end;UIParent.GetWidth=function() return 300 end
P.Scale()
check(P.frame.scale<0.5 and P.frame.scale*496<=164 and P.frame.scale*560<=264,"small viewport fits action panel without a forced half-size overflow")
P.Open("Full Name");P.SetMute("Full Name","15m")
check(P.status.text=="Ordinary notifications: minutes remaining 15","timed pause shows its remaining minutes")
epoch=epoch+901;now=now+2;P.Tick()
check(P.status.text=="Ordinary notifications are on","open panel refreshes when its timed pause expires")
P.SetMute("Full Name","permanent")
check(P.muteButtons.permanent.selected and not P.muteButtons["15m"].selected and not P.resume.selected,"pause choices visibly reflect the exact selected scope")
P.SetMute("Full Name","off")
check(P.resume.selected and not P.muteButtons.permanent.selected,"resuming updates selection without changing stored history")
S.db.profile="danger";P.SetReminder("Full Name",true)
check(P.reminder.selected and P.reminderStatus.text:find("Paused by the current mode",1,true),"enabled reminder explains when the global profile suppresses it")
S.db.profile="all";S.db.background=false;S.Context.quiet=false;S.Context.snoozeUntil=nil;P.RefreshPanel()
check(P.reminderStatus.text:find("Reminder enabled",1,true),"reminder status recovers when its real delivery conditions permit it")
P.SetMute("Full Name","permanent")
check(P.reminder.selected and P.reminderStatus.text:find("Reminder paused by this player",1,true),"per-name pause takes precedence over a globally enabled reminder")
P.SetMute("Full Name","off");S.Context.Muted=function() return true end;S.Context.Status=function() return "Alerts paused 5:00" end;P.RefreshPanel()
check(P.reminderStatus.text=="Reminder paused: Alerts paused 5:00","global snooze explains its actual reason rather than an already selected profile")
S.Context.Status=function() return "Quiet battleground" end;P.RefreshPanel()
check(P.reminderStatus.text=="Reminder paused: Quiet battleground","quiet context uses the active context explanation")
print("People: "..checks.." simulated checks passed")
