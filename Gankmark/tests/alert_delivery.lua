-- Priority delivery and unprotected banner layout simulations; no native-client claims.
local base=arg and arg[1] or "."
local checks,now,played=0,100,{}
local function check(ok,label) assert(ok,label);checks=checks+1 end
local methods={}
local function make(kind,name,parent,template)
    assert(not template or not template:find("Secure"),"alert UI remains unprotected")
    return setmetatable({kind=kind,parent=parent,scripts={},points={},shown=false,scale=1},{__index=methods})
end
CreateFrame=make
function methods:CreateTexture() return make("Texture",nil,self) end
function methods:CreateFontString() return make("FontString",nil,self) end
function methods:SetSize(w,h) self.w,self.h=w,h end
function methods:SetWidth(w) self.w=w end
function methods:SetHeight(h) self.h=h end
function methods:GetWidth() return self.w or 100 end
function methods:GetHeight() return self.h or 100 end
function methods:SetPoint(point,parent,relative,x,y) self.points[point]={x=x,y=y,parent=parent,relative=relative} end
function methods:ClearAllPoints() self.points={} end
function methods:SetText(value) self.text=value end
function methods:GetText() return self.text end
function methods:SetScript(key,fn) self.scripts[key]=fn end
function methods:SetScale(value) self.scale=value end
function methods:GetEffectiveScale() return self.scale end
function methods:GetCenter() return self.mockX or self:GetWidth()/2,self:GetHeight()/2 end
function methods:GetTop() return self.mockTop or self:GetHeight() end
function methods:EnableMouse(on) self.mouse=on end
function methods:Show() local prior=self.shown;self.shown=true;if not prior and self.scripts.OnShow then self.scripts.OnShow(self) end end
function methods:Hide() local prior=self.shown;self.shown=false;if prior and self.scripts.OnHide then self.scripts.OnHide(self) end end
function methods:IsShown() return self.shown end
function methods:IsMouseOver() return self.mouseOver end
function methods:StartMoving() self.moving=true end
function methods:StopMovingOrSizing() self.moving=false;self.stops=(self.stops or 0)+1 end
function methods:SetMinMaxValues(a,b) self.minimum,self.maximum=a,b end
function methods:SetValue(v) self.value=v;if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self,v) end end
function methods:GetValue() return self.value or 0 end
for _,key in ipairs({"SetAllPoints","SetClampedToScreen","SetFont","SetJustifyH","SetTextColor","SetMovable","SetBackdrop","SetBackdropColor","SetBackdropBorderColor","RegisterForDrag","SetColorTexture","SetWordWrap","SetFrameStrata","SetOrientation","SetValueStep","SetObeyStepOnDrag","SetThumbTexture","SetAutoFocus","SetTextInsets","SetMaxLetters"}) do methods[key]=function() end end
UIParent=make("Frame","UIParent");UIParent:SetSize(1200,900)
STANDARD_TEXT_FONT="Test";UISpecialFrames={};GetTime=function() return now end;GetLocale=function() return "ruRU" end
InCombatLockdown=function() return false end
GameTooltip={lines={},GetOwner=function(self) return self.owner end,SetOwner=function(self,owner) self.owner=owner end,
    SetText=function(self,text) self.lines={text} end,AddLine=function(self,text) self.lines[#self.lines+1]=text end,
    Show=function() end,Hide=function(self) self.owner=nil end}
PlaySound=function(id,channel) played[#played+1]={id=id,channel=channel};return true end
local S={}
for _,file in ipairs({"Compat.lua","Locale.lua","LocaleAlerts.lua","LocaleBook.lua","LocalePeople.lua","LocaleRoster.lua","LocaleStats.lua","LocalePanels.lua","Context.lua","Range.lua","Features.lua","Alerts.lua","AlertCard.lua","Panels.lua","AlertHistory.lua"}) do assert(loadfile(base.."/"..file))("Gankmark",S) end
local A,P=S.Alerts,S.Panels
S.Memory={Get=function(name) return {name=name} end,Sanitize=function(value) return value or {} end};S.Book={Open=function(self,name) self.opened=name end}
S.Command=function() end;S.Refresh=function() end
local function reset(input)
    if P.banner then P.banner:Hide() end
    S.db=S.Settings(input or {});S.Context.quiet=false;S.Context.snoozeUntil=nil
    A.recent={};A.recentCount=0;A.lastSoundPriority=nil;S.lastSound=nil;S.alertUntil=nil;played={};now=100
end
local function deliver(name,priority,kind,category)
    return A:Deliver(false,"heading",name,priority,"detail",{name=name,kind=kind},category)
end
reset()
check(S.db.alertLocked and S.db.alertScale==1 and S.db.alertX==0 and S.db.alertY==-140,"legacy settings get independent safe banner placement")
check(S.db.soundNew=="notice" and S.db.soundTarget=="alarm","category defaults are explicit")
local cleaned={};A.NormalizeSettings(cleaned,{alertScale=0/0,alertX=math.huge,alertY=-math.huge,soundNew="arbitrary-path",soundWatch="off",alertLocked=false})
check(cleaned.alertScale==1 and cleaned.alertX==0 and cleaned.alertY==-140,"non-finite positions and scale cannot enter layout")
check(cleaned.soundNew=="notice" and cleaned.soundWatch=="off" and not cleaned.alertLocked,"only catalog sound choices accepted")
local persisted=S.Settings({alertScale=1.3,alertX=241,alertY=-112,alertLocked=false,soundStealth="warning"})
check(persisted.alertScale==1.3 and persisted.alertX==241 and persisted.alertY==-112 and not persisted.alertLocked and persisted.soundStealth=="warning","reload preserves user banner and category preferences")

check(deliver("Первый Игрок",1,"new"),"ordinary sighting delivered")
check(#played==1 and played[1].id==3081 and P.bannerContext.name=="Первый Игрок","category sound and exact banner identity")
local started=P.bannerStarted;now=100.1
local ok,why=deliver("Первый Игрок",1,"new")
check(not ok and why=="duplicate" and #played==1 and P.bannerStarted==started,"same sighting does not restart sound or banner")
check(deliver("Первый Игрок",5,"target") and #played==2 and played[2].id==8960,"target escalation bypasses ordinary global cooldown")
local untilAt=S.alertUntil
now=100.2;ok,why=deliver("Другой Игрок",1,"new")
check(not ok and why=="priority" and #played==2 and P.bannerContext.name=="Первый Игрок","lower-priority warning cannot replace or sound over active important banner")
check(S.alertUntil==untilAt and A.recent["new:Другой Игрок"]==nil,"blocked warning does not consume future eligibility")
now=100.3;ok,why=deliver("Первый Игрок",5,"target")
check(not ok and why=="duplicate" and #played==2,"same important event is throttled")
now=100.4;check(deliver("Третий Игрок",5,"target") and #played==2,"equal-priority new identity updates visible warning while audio gap applies")
check(P.bannerContext.name=="Третий Игрок","identity follows accepted banner rather than old row")
now=104;check(deliver("Четвёртый Игрок",5,"target") and #played==3,"important warning sounds after normal gap")

reset({soundWatch="off"})
check(deliver("Старый Враг",4,"new","watch") and #played==0 and P.banner:IsShown(),"category off keeps visual warning")
check(S.lastSound==nil,"silent category does not consume sound cooldown")
now=100.1;check(deliver("Скрытый Игрок",4,"stealth") and #played==1,"stealth has independent category and remains a current factual event")
reset({soundFriendly="off",soundNew="warning"})
check(deliver("Знакомый Союзник",2,"friendly") and #played==0 and A.recent["friendly:Знакомый Союзник"]~=nil,"friendly reminders use independent audio preference")
P.banner:Hide();check(deliver("Новый Враг",1,"new") and #played==1 and played[1].id==8959,"friendly silence leaves opponent sound unchanged")
reset({sound=false})
check(deliver("Игрок Молча",5,"target") and #played==0,"master sound switch suppresses even escalation")
check(not A:PreviewSound("target") and #played==0,"preview respects master sound mute")
reset()
S.Context:Snooze(5);ok,why=deliver("Игрок Пауза",5,"target")
check(not ok and why=="muted" and #played==0 and A.recentCount==0,"snooze suppresses all outputs without consuming dedup")
check(not A:PreviewSound("target") and not A:PreviewBanner(),"previews respect snooze")
S.Context.snoozeUntil=nil;S.Context.quiet=true
check(not A:Deliver(true,"forced","name",5) and #played==0,"force cannot bypass quiet battleground")
S.Context.quiet=false;S.db.enabled=false
check(not A:Deliver(true,"forced","name",5),"force cannot bypass disabled observation")
S.db.enabled=true;S.db.profile="silent"
check(not deliver("Тихий Игрок",5,"target"),"silent profile suppresses gameplay warnings")

reset()
check(A:PreviewSound("watch") and #played==1 and played[1].id==8959,"sound preview plays selected catalog entry")
check(S.lastSound==nil and S.alertUntil==nil and A.recentCount==0 and not P.banner:IsShown(),"sound preview changes no gameplay cooldown or history")
S.db.soundChannel="SFX";A:PreviewSound("new")
check(played[2].channel=="SFX","preview follows selected audio channel")
local originalPlay=PlaySound;PlaySound=function() error("unavailable") end
check(deliver("Сбой Звука",5,"target") and S.lastSound==nil,"unavailable sound cannot abort banner or consume cooldown")
PlaySound=originalPlay
reset({profile="silent",banners=false})
check(A:PreviewBanner() and P.banner:IsShown() and P.bannerPreview,"explicit banner preview can explain disabled visual setting")
check(not P.bannerContext and not P.bannerOpen:IsShown() and #played==0 and A.recentCount==0,"preview has no fictional identity, sound or history")
P:Tick();check(P.banner:IsShown(),"silent preference does not instantly erase explicit placement preview")
now=131;P:Tick();check(not P.banner:IsShown(),"placement preview has bounded lifetime")
reset();A:PreviewBanner();now=100.1
check(deliver("Настоящий Игрок",1,"new") and not P.bannerPreview and P.bannerContext.name=="Настоящий Игрок","real warning replaces preview immediately")
check(not A:PreviewBanner(),"preview cannot overwrite an active real warning")
P.bannerOpen.mouseOver=true;P.bannerOpen.scripts.OnEnter()
now=101;deliver("Новый Приоритет",5,"target")
check(P.bannerContext.name=="Новый Приоритет" and P.bannerOpen.label:GetText()=="Обновлено","priority escalation keeps hovered dossier action visibly invalidated")
check(not P:OpenBannerDossier() and not S.Book.opened,"hovered action never opens substituted identity")
P.bannerOpen.mouseOver=false;P.bannerOpen.scripts.OnLeave()
check(P:OpenBannerDossier() and S.Book.opened=="Новый Приоритет","fresh explicit click opens exact accepted warning identity")

reset();deliver("Перетаскиваемый Игрок",1,"new")
P.banner.scripts.OnDragStart();check(not P.banner.moving and not P.banner.mouse,"locked banner does not intercept drag")
S.db.alertLocked=false;A:LayoutBanner(P.banner);P.banner.scripts.OnDragStart()
check(P.banner.moving and P.banner.alertDragging and P.banner.mouse,"unlocked banner drag starts explicitly")
P.banner:SetScale(1.25);P.banner.mockX=640;P.banner.mockTop=680
P.banner.scripts.OnDragStop()
check(not P.banner.moving and not P.banner.alertDragging and S.db.alertX==200 and S.db.alertY==-50,"drag saves parent-space coordinates independently of frame scale")
A:SetScale(1.25)
check(P.banner.scale==1.25 and P.banner.points.TOP.x==160 and P.banner.points.TOP.y==-40,"scale keeps saved screen anchor fixed")
P.banner.scripts.OnDragStart();P.banner:Hide()
check(not P.banner.moving and not P.banner.alertDragging,"hide stops an in-progress drag")
A:ResetPlacement()
check(S.db.alertScale==1 and S.db.alertX==0 and S.db.alertY==-140 and S.db.alertLocked and not P.banner.mouse,"reset restores independent locked banner only")
check(S.db.width==380 and S.db.scale==1,"banner reset does not modify roster settings")
UIParent:SetSize(320,180);S.db.alertScale=1.6;S.db.alertX=10000;S.db.alertY=10000
A:LayoutBanner(P.banner)
check(P.banner.scale<1 and P.banner.points.TOP.y<0,"banner fits small viewport and remains below top edge")
check(S.db.alertScale==1.6 and S.db.alertX==10000,"temporary viewport fit does not overwrite saved preference")
UIParent:SetSize(1200,900)

reset()
for i=1,400 do now=100+i*4;deliver("Игрок "..i,1,"new") end
check(A.recentCount<=31,"old transient dedup entries expire independently of journal")
A.recent={};A.recentCount=0;now=2000
for i=1,400 do deliver("Игрок "..i,1,"new") end
check(A.recentCount<=256,"burst identities cannot grow transient cache unbounded")
A.recent={};A.recentCount=0;now=3000
deliver("Oldest",1,"new")
now=3000.1
for i=1,255 do deliver("Other "..i,1,"new") end
ok,why=deliver("Oldest",1,"new")
check(not ok and why=="duplicate" and A.recentCount==256,"a full cache cannot evict the matching identity during lookup")
reset();P:BuildSettings();P:SyncAlerts()
check(P.activeAlertSection=="rules" and P.alertSections.rules:IsShown() and not P.alertSections.sounds:IsShown(),"alert settings open on one readable policy page")
P.alertSectionButtons.sounds.scripts.OnClick();check(P.alertSections.sounds:IsShown() and not P.alertSections.rules:IsShown(),"sound subpage hides policy controls")
P.categorySounds.new.scripts.OnClick();check(S.db.soundNew=="warning","per-category choice cycles through bounded catalog")
P.alertScaleControl.slider:SetValue(130);P.alertScaleControl:Commit()
check(S.db.alertScale==1.3,"banner scale slider commits its own preference")
local external=make("Frame");local another=make("Frame");local overlay=make("Frame")
P:RegisterPrimaryWindow(external);P:RegisterPrimaryWindow(external);P:RegisterPrimaryWindow(another)
external:Show();another:Show();overlay:Show();P:ActivatePrimaryWindow(external)
check(external:IsShown() and not another:IsShown() and overlay:IsShown(),"registered primary panels are exclusive while transient overlay survives")
local n=0;for _ in pairs(P.primaryWindows) do n=n+1 end;check(n==2,"primary registry deduplicates frames")
S.Locale:Initialize({language="enUS"})
check(A:CategoryLabel("stealth")=="Stealth observed" and A:SoundLabel("new")=="Warning","new category controls translate at display time")
reset()
S.Locale:Initialize({language="ruRU"})
local history=S.AlertHistory
local prior=history.serial
P.alertSectionButtons.banner.scripts.OnClick()
P.alertDocks.left.scripts.OnClick()
check(P.bannerPreview and P.banner.points.TOP.x==-382 and P.banner.points.TOP.y==-64,"left dock previews with an eight-unit margin")
check(history.serial==prior and not P.bannerContext,"docking preview neither logs a player nor consumes an alert")
check(S.Settings(S.db).alertDock=="left" and not S.Settings({alertDock="invalid"}).alertDock,"docks persist with a strict allowlist")
P.alertDocks.right.scripts.OnClick()
A:SetScale(1.25)
check(math.abs(P.banner.points.TOP.x*1.25+420*1.25/2-592)<0.001,"right edge stays docked across scales")
UIParent:SetSize(800,600);A:LayoutBanner(P.banner)
check(math.abs(P.banner.points.TOP.x*1.25+420*1.25/2-392)<0.001,"right edge follows resolution changes")
UIParent:SetSize(1200,900);A:Dock("center")
check(P.banner.points.TOP.x==0 and S.db.alertDock=="center","center is a distinct dock")
check(A:SaveBannerPosition(P.banner) and not S.db.alertDock,"free positioning clears dock preference")
A:ResetPlacement()
S.Memory.WallNow=function() return 1800000000 end
local ctx={name="Mr Child",kind="new",classFile="ROGUE",level=57,rangeText="10-30 ярд",cohortCount=2,
    knownKiller={lastAt=1800000000-8*86400,count=1,zone="Тернистая долина"},
    previousEncounterText="Unrelated sighting",others={{name="Scout",kind="new",context={name="Scout",watched=true}}}}
C_Texture={GetAtlasInfo=function() return {} end}
function methods:SetAtlas(atlas) self.atlas=atlas end
check(A:Deliver(false,"СНОВА ЗАМЕЧЕН","Mr Child / ещё 1",4,"Text",ctx),"group accepted")
check(P.bannerName.text=="Mr Child" and P.bannerCount.text=="Ещё 1" and P:BannerActionName()=="Mr Child","group size never alters dossier identity")
check(P.bannerDetail.text=="Убивал тебя 1 раз  /  8 дней назад  /  Тернистая долина","card leads with the verified death, not a more recent sighting")
check(P.bannerIcon.shown and P.bannerIcon.atlas=="classicon-rogue" and not P.bannerFallback.shown and P.bannerMeta.text:find("57",1,true),"native class icon and level are bound together")
ctx.others[1].name="Changed";ctx.others[1].context.name="Changed"
P:BannerTooltip()
check(P.bannerPrevious.text:find("Scout",1,true) and table.concat(GameTooltip.lines," "):find("Scout / Чёрный список",1,true),"group names and facts are immutable")
check(history.serial==prior+2 and history.entries[2].name=="Scout","one grouped card records each named player once")
now=103;P:Tick()
check(P.bannerProgress.w==207.5,"lifetime bar is half full three seconds into the warning")
C_Texture.GetAtlasInfo=function() error("unknown atlas") end
S.Locale:Initialize({language="enUS"})
ctx.knownKiller.count=2;ctx.knownKiller.lastAt=1800000000-21*86400
ctx.cohortCount=1;ctx.others=nil
P:Banner("TARGETING YOU","Mr Child",5,"",ctx)
check(P.bannerFallback.shown and not P.bannerIcon.shown and P.bannerCount.text=="","missing atlas and solo entry clear previous visual state")
check(P.bannerDetail.text=="Killed you 2 times  /  21 days ago  /  Тернистая долина","English plural preserves the recorded place")
S.Locale:Initialize({language="ruRU"})
P:Banner("heading","Mr Child",5,nil,ctx)
check(P.bannerDetail.text:find("2 раза  /  21 день назад",1,true),"Russian count inflection covers both numbers")
P:Banner("heading","Solo",5,nil,{name="Solo"})
check(P.banner.h==70 and P.bannerMeta.text=="" and P.bannerPrevious.text=="" and P.bannerDetail.text=="","unknown fields clear all old context")
now=110;P:Tick()
check(not P.banner:IsShown() and not P.bannerContext,"expired cards release the old group")
local who={name="Falcon",kind="target",targetsMe=true}
P:Banner("ЦЕЛЯТСЯ В ТЕБЯ","Falcon",5,nil,who)
local row={name="Falcon",active=true,targetsMe=true,rangeExact=true,rangeLo=23,rangeHi=23}
S.AlertCard.UpdateLive(P,{row})
check(P.bannerMeta.text=="23 ярд" and P.bannerName.points.TOPLEFT.y==-23,"late distance makes room under the name")
row.rangeLo,row.rangeHi,row.rangeExact=10,30,false
S.AlertCard.UpdateLive(P,{row})
check(P.bannerMeta.text=="10-30 ярд","an estimated interval carries the unit, just like exact distances")
row.rangeLo,row.rangeHi,row.rangeExact=23,23,true
row.rangeConflict=true;S.AlertCard.UpdateLive(P,{row})
check(P.bannerMeta.text=="" and P.bannerPriority==5,"conflicting range never cancels a real targeting observation")
row.rangeConflict=false;row.targetsMe=false;S.AlertCard.UpdateLive(P,{row})
check(P.bannerMeta.text=="" and P.bannerPriority==1 and P.bannerTitle.text=="РАНЕЕ ВЫБИРАЛ ТЕБЯ","target ended, stale priority and range cleared")
check(P:Banner("Other","Other",2,nil,{name="Other",kind="new",rangeText="15"})~=false,"historical target never blocks a fresh warning")
S.AlertCard.UpdateLive(P,{row})
check(P.bannerTitle.text=="НЕТ СВЕЖИХ ДАННЫХ" and P.bannerMeta.text=="" and P.bannerName.points.TOPLEFT.y==-29,"unrelated name cannot inherit the banner")
P:Banner("Within range","Falcon",4,nil,{name="Falcon",kind="near",rangeText="15"})
S.AlertCard.UpdateLive(P,{row})
check(P.bannerTitle.text=="БЫЛ РЯДОМ" and P.bannerPriority==1,"leaving range drops active heading and priority")
who.leadGUID="Player-1-ONE"
P:Banner("ЦЕЛЯТСЯ В ТЕБЯ","Falcon",5,nil,who)
row.guid="Player-1-TWO";row.targetsMe=true
S.AlertCard.UpdateLive(P,{row})
check(P.bannerTitle.text=="НЕТ СВЕЖИХ ДАННЫХ" and P.bannerPriority==1,"a conflicting GUID cannot refresh the old banner")
check(P.bannerFallback.text=="G","an expired fallback never retains the urgent exclamation")
P:Banner("ЦЕЛЯТСЯ В ТЕБЯ","Falcon",5,nil,who)
row.guid=who.leadGUID;row.lastSeen=now-2
S.AlertCard.UpdateLive(P,{row})
check(P.bannerTitle.text=="НЕТ СВЕЖИХ ДАННЫХ" and P.bannerPriority==1,"a matching old row cannot retain urgency")
local _,ally=S.AlertCard.Group({others={{name="Friend",context={name="Friend",kind="friendly"}}}})
check(ally[1]=="Friend / Знакомый союзник","friendly companions get a friendly group label")
P:Banner("Stealth","Falcon",4,nil,{name="Falcon",kind="stealth"})
S.AlertCard.UpdateLive(P,nil)
check(P.bannerTitle.text=="Stealth","server cast event is a snapshot")
print("Alert delivery/layout: "..checks.." checks passed (simulated Lua 5.1)")
