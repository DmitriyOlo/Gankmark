-- Simulate only ordinary frames. A live watch must never need an action button.
local base=arg and arg[1] or "."
local checks,created,writes=0,0,0
local function check(x,msg) assert(x,msg);checks=checks+1 end
local now,me,instance=100,"Player-1-SELF","none"
GetTime=function() return now end
GetServerTime=function() return 1800000000 end
GetLocale=function() return "ruRU" end
IsInInstance=function() return instance~="none",instance end
UnitGUID=function(unit) assert(unit=="player");return me end
InCombatLockdown=function() return true end
local hidden={}
issecretvalue=function(value) return value==hidden end
local methods={}
function CreateFrame(kind,name,parent,template)
    assert(not template and (kind=="Frame" or kind=="Texture" or kind=="FontString"),"plain frames only")
    created=created+1
    return setmetatable({kind=kind,parent=parent,shown=true},{__index=methods})
end
function methods:CreateTexture() return CreateFrame("Texture",nil,self) end
function methods:CreateFontString() return CreateFrame("FontString",nil,self) end
function methods:SetPoint(a,parent,b,x,y) self.anchor=parent;self.x,self.y=x,y end
function methods:ClearAllPoints() self.anchor=nil end
function methods:SetSize(w,h) self.w,self.h=w,h end
function methods:SetHeight(h) self.h=h end
function methods:GetWidth() return self.w end
function methods:GetHeight() return self.h end
function methods:SetText(v) self.text=v;writes=writes+1 end
function methods:SetTextColor(r,g,b) self.r,self.g,self.b=r,g,b end
function methods:SetAlpha(v) self.alpha=v end
function methods:SetAtlas(v) self.atlas=v end
function methods:EnableMouse(v) assert(not v,"display must not capture mouse");self.mouse=v end
function methods:SetScale(v) self.scale=v end
function methods:Show() self.shown=true end
function methods:Hide() self.shown=false end
function methods:IsShown() return self.shown end
function methods:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
for _,key in ipairs({"SetFrameStrata","SetFont","SetWordWrap","SetJustifyH","SetColorTexture","SetTexCoord"}) do methods[key]=function() end end
UIParent=CreateFrame("Frame");UIParent:SetSize(1440,900)
C_Texture={GetAtlasInfo=function(name) if name=="classicon-mage" then return {} end end}
RAID_CLASS_COLORS={MAGE={r=0.25,g=0.78,b=0.92}}
local S={}
for _,file in ipairs({"Compat","Locale","LocaleCore","LocaleRoster","LocaleStats","LocaleBook","LocaleAlerts","LocalePanels",
        "Features","Context","Alerts","Relations","Range","UI","LiveWatch"}) do
    assert(loadfile(base.."/"..file..".lua"))("Gankmark",S)
end
S.db=S.Settings({background=true,sound=false,profile="danger"})
S.Panels={}
S.Relations.Initialize();S.Features.Initialize()
S.Alert=function() error("display must not emit alerts") end
S.AlertHistory={Record=function() error("display must not create alert history") end}
local W=S.LiveWatch
check(#S.Locale.conflicts==0,"live translations agree with other catalogs")
local function player(name,targets,order,distance)
    return {name=name,id="name:"..name,active=true,targetsMe=targets,order=order,class="MAGE",
        rangeLo=distance,rangeHi=distance,rangeExact=distance~=nil}
end
local seen=player("Тихий Ворон",false,2,6)
local current=player("Other Player",true,1,7)
S.db.watchlist[seen.name]=true
S.db.liveWatch=nil
W:Update({seen})
check(not W.frame,"default smart mode creates no frame for a watch-list sighting")
W:Update({current,seen})
local f=W.frame
local first=f.rows[1]
check(f:IsShown() and f.mouse==false and f.h==28 and not f.summary:IsVisible(),"solo targeter has one click-through line")
check(first.name.text==current.name and first.reason.text=="Целится в тебя" and first.range.text=="7 ярд","Russian targeting, name and current range")
check(first.icon.atlas=="classicon-mage" and first.icon.alpha==1 and first.name.b>first.name.r,"native icon and brightened class tint")
check(not f.rows[2]:IsVisible() and not first.attached:IsVisible(),"no empty area or duplicate label")
local objects,initialWrites=created,writes
for _=1,20 do W:Update({current,seen}) end
check(writes==initialWrites,"unchanged scans never rewrite text")
check(created==objects and #S.db.journal==0 and S.Alerts.recentCount==0 and not S.alertUntil,"steady state reuses widgets without touching history or cooldowns")
W:Update({seen})
check(not f:IsShown(),"smart view leaves immediately after a target drops")
for _,bad in ipairs({{active=false},{removed=true},{demo=true},{name=hidden},{name="Broken|Name"},{id="name:Different"},
    {lastSeen=98},{lastSeen=101},{targetsMe=hidden},{active=hidden}}) do
    local item=player("Reject Me",true)
    for k,v in pairs(bad) do item[k]=v end
    W:Update({current});W:Update({item})
    check(not f:IsShown(),"discard invalid, private or stale input")
end
W:Update({current});W:Update(nil);check(not f:IsShown(),"failed scan clears the last live display")
W:Update({current});W:Update({});check(not f:IsShown(),"empty scan clears the last live display")
for key,value in pairs({enabled=false,banners=false,profile="silent",liveWatch="off"}) do
    local old=S.db[key]
    W:Update({current});S.db[key]=value;W:Update({current})
    check(not f:IsShown(),key.." suppresses live signals")
    S.db[key]=old
end
UnitIsDeadOrGhost=function(unit) assert(unit=="player");return true end
W:Update({current});check(not f:IsShown(),"death and ghost suppress the watch")
UnitIsDeadOrGhost=nil
S.Context:Snooze(5);W:Update({current});check(not f:IsShown(),"snooze applies")
S.Context:Snooze(0);instance="pvp";S.Context:Update();W:Update({current});check(not f:IsShown(),"quiet battleground")
instance="none";S.Context:Update()
S.db.liveWatch="risks"
W:Update({seen})
check(f:IsShown() and first.reason.text=="Чёрный список","risks can show a current manual mark")
S.db.watchlist[seen.name]=nil
S.db.notes[seen.name]="Убивал меня"
W:Update({seen});check(not f:IsShown(),"personal text is not danger evidence")
assert(S.Relations.RecordDeath({id="death-1",name=seen.name,sourceGUID="Player-2-KILLER",victimGUID=me,
    victimName="My Character",at=1799990000,source="death_recap"}))
W:Update({seen})
check(first.reason.text=="Убивал тебя" and not first.target:IsVisible(),"confirmed death creates a historical label only")
me="Player-1-OTHER";W:Update({seen});check(not f:IsShown(),"other character history excluded")
me="Player-1-SELF";instance="raid";W:Update({seen});check(not f:IsShown(),"open-world evidence only")
instance="none";S.db.warnKnownKillers=false;W:Update({seen});check(not f:IsShown(),"killer preference respected")
S.db.warnKnownKillers=true;seen.targetsMe=true
W:Update({seen,current})
check(first.target:IsVisible() and first.target.text=="Целится в тебя" and first.history.text=="Убивал тебя" and not first.reason:IsVisible(),"targeting and historical labels remain separate")
check(first.name.text==seen.name and f.h==80,"past killer also targeting takes priority over an ordinary targeter")
seen.targetsMe=false
local third=player("Third",true,3,8)
local fourth=player("Fourth",true,4,30)
W:Update({seen,current,third,fourth,third})
check(first.name.text==current.name and f.rows[2].name.text=="Third" and f.rows[3].name.text=="Fourth","threat then distance band and stable arrival order")
check(f.count.text=="Целятся в тебя   3" and f.other.text=="Другие риски   1" and f.extra.text=="Ещё 1" and f.h==108,"unique totals, overflow and bounded row count")
third.rangeLo=5;third.rangeHi=5;W:Update({third,current,fourth,seen})
check(first.name.text==current.name and f.rows[2].name.text=="Third","crossing inside a range band keeps order")
S.Locale:Initialize({language="enUS"})
current.motion="in";current.motionUntil=102;current.rangeLo=10;current.rangeHi=20;current.rangeExact=false
W:Update({current,seen})
check(f.count.text=="Targeting you   1" and f.other.text=="Other risks   1" and f.extra.text=="","English counters")
check(first.motion.text=="CLOSER" and first.range.text=="10-20 yd" and first.reason.text=="Targeting you","motion and range interval are distinct")
check(f.rows[2].name.text==seen.name and f.rows[2].reason.text=="Killed you","preserve exact Cyrillic names in English")
now=102;W:Update({current});check(first.motion.text=="","expired motion disappears")
current.motion="out";current.motionUntil=103;current.rangeHi=math.huge;W:Update({current})
check(first.range.text==">10 yd" and first.motion.text=="FARTHER","open-ended range stays explicit")
current.rangeConflict=true;W:Update({current})
check(first.range.text=="-" and first.motion.text=="","conflicting range cannot claim motion")
current.rangeConflict=nil;current.rangeLo=hidden;current.class=hidden;W:Update({current})
check(first.range.text=="-" and first.icon.alpha==0 and first.classFallback.alpha==1,"secret range and class clear old values")
current.class="MAGE";current.rangeLo=0;current.rangeHi=40
local banner=CreateFrame("Frame",nil,UIParent);banner:SetSize(420,114)
S.Panels.banner=banner;S.Panels.bannerContext={name=current.name}
S.db.alertScale=1.5;S.db.alertDock="right";W:Update({current})
check(first.attached:IsVisible() and not first.name:IsVisible() and first.icon.alpha==0 and first.range.text=="<=40 yd","single shared identity avoids a duplicate name and icon")
check(f.scale==1.5 and math.abs(f.x*f.scale-397)<0.001 and f.y*f.scale==-64-114*1.5-4,"align to scaled banner with a visible gap")
S.Panels.bannerContext.tracking=true;S.Panels.bannerContext.targeted=true
current.motion=nil;W:Update({current})
check(not f:IsShown(),"no redundant strip while the card tracks the same single targeter")
current.guid="Player-1-TWO";S.Panels.bannerContext.leadGUID="Player-1-ONE"
W:Update({current})
check(f:IsShown() and first.name:IsVisible() and not first.attached:IsVisible(),
    "a reused name with a different GUID gets a separate live identity")
current.guid=nil;S.Panels.bannerContext.leadGUID=nil
current.motion="in";W:Update({current})
check(first.attached:IsVisible() and first.motion.text=="CLOSER","movement adds useful information to a live card")
current.motion=nil;S.Panels.bannerContext.targeted=false;W:Update({current})
check(first.attached:IsVisible(),"new targeting remains visible even if a different alert for this person is still up")
S.Panels.bannerContext.targeted=true;W:Update({current,third})
check(first.name:IsVisible() and f.rows[2].name:IsVisible(),"a second live targeter expands the display immediately")
S.Panels.bannerPreview=true;W:Update({current})
check(first.name:IsVisible() and first.icon.alpha==1 and not first.attached:IsVisible(),"preview never disguises a real identity")
S.Panels.bannerPreview=nil;S.Panels.bannerContext.name=seen.name;W:Update({current})
check(first.name:IsVisible() and first.name.text==current.name,"different identity keeps its own name")
S.db.alertDock=nil;S.db.alertX=-10000;S.db.alertY=-10000;W:Update({current,third})
check(math.abs(f.x*f.scale+397)<0.001 and math.abs(f.y*f.scale-(-900+8+114*1.5+4+80*1.5))<0.01,"lower edge flips the watch above the banner")
banner.alertDragging=true;W:Update({current});check(not f:IsShown(),"dragging avoids a detached duplicate")
banner.alertDragging=nil;banner:Hide();W:Update({current})
check(f:IsShown() and f.y*f.scale==-900+8+28*1.5 and math.abs(f.x*f.scale+397)<0.001,"when the card fades only the compact strip remains")
UIParent:SetSize(340,320);S.db.alertDock="left";W:Update({current,seen,third})
check(f.scale<1 and f.scale*f.w<=324 and -f.scale*f.y+f.h*f.scale<=312,"narrow viewport fits the full list")
W:Hide()
local example=W:CreateExample(UIParent)
W:PaintExample(example,"smart")
check(example:IsShown() and example.h==80 and example.count.text=="Targeting you   2" and example.rows[2].reason.text=="Targeting you","independent smart illustration")
W:PaintExample(example,"risks")
check(example.h==80 and example.count.text=="Targeting you   1" and example.rows[2].reason.text=="Killed you","independent risks illustration")
S.Locale:Initialize({language="ruRU"})
W:PaintExample(example,"risks")
check(example.count.text=="Целятся в тебя   1" and example.rows[2].reason.text=="Убивал тебя","locale invalidates cached labels without changing risk flags")
W:PaintExample(example,"off")
check(not example:IsShown() and not f:IsShown() and not S.alertUntil and #S.db.journal==0,"demo never enters live view or alert paths")
print("Live watch: "..checks.." checks passed")
