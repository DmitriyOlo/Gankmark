-- Real saved relations, two character identities, one simulated panel.
local base=arg and arg[1] or "."
local S,checks={},0
local function check(value,label) assert(value,label);checks=checks+1 end
local me,other,clock="Player-1-SELF","Player-2-ALT",1800000000
UnitGUID=function(unit) if unit=="player" then return me end end
UnitName=function() return "Current","Character" end
GetServerTime=function() return clock end
GetTime=GetServerTime
date=os.date
for _,file in ipairs({"Compat","Locale","LocaleCore","LocaleStats","LocaleBook","LocaleMap","LocaleAlerts","LocalePanels",
        "Features","Memory","Relations","Panels","Rivals"}) do
    assert(loadfile(base.."/"..file..".lua"))("Gankmark",S)
end
local R,V=S.Relations,S.Rivals
local function reset(cap)
    S.db=S.Settings({archiveDeaths=cap or 0,enabled=false,warnKnownKillers=false,profile="silent"})
    R.Initialize();S.Memory.Initialize()
end
local serial=0
local function death(name,at,guid,zone,sub,spell,source)
    serial=serial+1
    assert(R.RecordDeath({id="recap-"..serial,name=name,sourceGUID="Player-9-KILLER",victimGUID=guid or me,
        victimName="Same Name",at=at,source=source or "death_recap",zone=zone,subZone=sub,spell=spell}))
end
local function copy(t)
    if type(t)~="table" then return t end
    local out={}
    for k,v in pairs(t) do out[k]=copy(v) end
    return out
end
local function same(a,b)
    if type(a)~=type(b) then return false end
    if type(a)~="table" then return a==b end
    for k,v in pairs(a) do if not same(v,b[k]) then return false end end
    for k in pairs(b) do if a[k]==nil then return false end end
    return true
end
reset(1)
local alpha,beta,alt="Alpha Child","Beta Twin","Other Alt"
R.Set("Manual Rival","rival",true);S.db.watchlist["Manual Rival"]=true
S.db.notes["Manual Rival"]="Killed me twice"
death(alt,clock-200,other);death(alpha,clock-120,other)
check(V.Snapshot().total==0,"neither other characters nor player writing can qualify")
death(alpha,clock-90,me,"Vale","Bridge")
death(alpha,clock-60,me,"Vale","Lake")
death(beta,clock-30,me,"Bay","Bay","Frostbolt","party_kill")
death("Future Name",clock+9999)
local before=copy(S.db)
local data=V.Snapshot()
check(data.total==3 and #data.rows==2 and data.repeated==1,"aggregate counts survive detail cap, silence and disabled observation")
check(data.rows[1].name==beta and data.rows[1].subZone==nil,"recent order and duplicate subzone normalization")
check(data.rows[2].name==alpha and data.rows[2].subZone=="Lake","latest death is not the latest retained detail")
check(#V.Details(data,data.rows[2])==0,"missing death details are never filled with another character's records")
check(V.Details(data,data.rows[1])[1].source=="party_kill","source survives")
check(V.Snapshot("count").rows[1].name==alpha,"repeat sort")
local original=me;me=other
check(V.Snapshot().total==2 and #V.Details(data,data.rows[1])==0,"identity change invalidates the first snapshot")
me=nil;check(#V.Snapshot().rows==0,"no victim inference from character name")
me="Creature-3";check(V.Snapshot().guid==nil,"non-player identity is rejected")
me=original
check(same(before,S.db),"no changes to settings, writing or evidence")
local victim=S.db.relations.people[beta].victims[me]
victim.source="manual";check(V.Snapshot().total==2,"manual source rejected")
victim.source="party_kill";victim.count=1.5;check(V.Snapshot().total==2,"invalid counts rejected")
victim.count=1
check(#S.Locale.conflicts==0,"new catalog agrees with earlier phrases")

local methods,created={},{}
local function make(kind,name,parent,template)
    assert(not template or not template:find("Secure"),"no protected controls")
    local f=setmetatable({kind=kind,name=name,parent=parent,shown=true,scripts={},points={}},{__index=methods})
    created[#created+1]=f;return f
end
CreateFrame=make
function methods:CreateTexture(name,layer) local t=make("Texture",name,self);t.drawLayer=layer;return t end
function methods:CreateFontString(name,layer) local t=make("FontString",name,self);t.drawLayer=layer;return t end
function methods:SetPoint(key,ref,point,x,y) self.points[key]={relative=ref,point=point,x=x,y=y} end
function methods:ClearAllPoints() self.points={} end
function methods:SetSize(w,h) self.w,self.h=w,h end
function methods:SetWidth(w) self.w=w end
function methods:SetHeight(h) self.h=h end
function methods:GetWidth() return self.w end
function methods:GetHeight() return self.h end
function methods:SetText(t) self.text=t end
function methods:SetScript(k,v) self.scripts[k]=v end
function methods:Show() local old=self.shown;self.shown=true;if not old and self.scripts.OnShow then self.scripts.OnShow(self) end end
function methods:Hide() local old=self.shown;self.shown=false;if old and self.scripts.OnHide then self.scripts.OnHide(self) end end
function methods:IsShown() return self.shown end
function methods:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function methods:SetScale(n) self.scale=n end
function methods:SetOwner(f) self.owner=f end
function methods:GetOwner() return self.owner end
function methods:AddLine(t) self.lastLine=t end
for _,k in ipairs({"SetBackdrop","SetBackdropColor","SetBackdropBorderColor","SetColorTexture","SetFont","SetTextColor",
        "SetJustifyH","SetJustifyV","SetWordWrap","SetFrameStrata","SetClampedToScreen","EnableMouse","EnableMouseWheel",
        "SetMovable","RegisterForDrag","StartMoving","StopMovingOrSizing"}) do methods[k]=function() end end
UIParent=make("Frame");UIParent:SetSize(640,350)
GameTooltip=make("Tooltip");UISpecialFrames={}
local old=make("Frame");S.Panels:RegisterPrimaryWindow(old)
local opened,path,origin
S.Book={CaptureOrigin=function() return {mode="journal",query="keep"} end,
    ResumeOrigin=function(_,view) origin=view;S.Panels:ActivatePrimaryWindow(nil) end,
    Open=function(_,name,_,view) opened=name;path=view;S.Panels:ActivatePrimaryWindow(nil) end}
local function run(f,script,...) assert(f.scripts[script])(f,...) end
local function click(f) run(f,"OnClick") end
S.Locale:Initialize({language="enUS"})
V:Open()
check(not old:IsShown() and #UISpecialFrames==1 and #S.Panels.windows==1,"exclusive panel and escape key registration")
check(V.frame.scale*V.frame.w<=616 and V.frame.scale*V.frame.h<=326,"fits small screens")
check(V.item.name==beta and V.hero.place.text=="Bay" and V.lines[1].spell.text=="Frostbolt","last death and reported spell visible")
check(V.metrics[1].text=="2" and V.metrics[2].text=="1" and V.metrics[3].text=="3","statistic definitions are distinct")
click(V.byCount)
check(V.item.name==alpha and V.noDetails:IsVisible() and V.coverage.text=="0 of 2 saved","missing details do not erase aggregate")
for _,f in ipairs(created) do
    if f.text and f:IsVisible() then check(not f.text:find("[\208\209][\128-\191]"),"English fallback for "..f.text) end
end
local built=#created
V:Hide();reset();V:Open()
check(V.empty:IsVisible() and not V.dossier:IsVisible() and not V.body:IsVisible(),"empty state hides stale controls")
me=nil;clock=clock+1;run(V.frame,"OnUpdate")
check(V.headline.text=="Character identity unavailable","identity loss differs from zero deaths")
me=original
for i=1,7 do death("Name "..i,clock-100*i) end
for i=1,6 do death("Name 7",clock-800-i,nil,"Road","Crossing","Charge") end
R.Remember("Name 7",{class="WARRIOR"})
clock=clock+1;run(V.frame,"OnUpdate")
check(V.item.name=="Name 1" and V.listPager.next:IsVisible(),"new evidence refreshes the open sheet")
run(V.left,"OnMouseWheel",-1)
check(V.page==2 and V.item.name=="Name 6" and not V.people[3]:IsVisible(),"no stale second-page rows")
click(V.people[2]);check(V.item.name=="Name 7" and V.hero.info.text:find("Warrior"),"click exact profile and render known class")
run(V.right,"OnMouseWheel",-1)
check(V.detailPage==2 and V.lines[3]:IsVisible() and not V.lines[4]:IsVisible(),"independent detail paging")
run(V.lines[1],"OnEnter")
check(GameTooltip:IsShown() and GameTooltip:GetOwner()==V.lines[1],"tooltip is owned")
click(V.dossier)
check(not V.frame:IsShown() and not GameTooltip:IsShown() and opened=="Name 7" and path.key=="rivals","dossier click uses identity and clears hover")
local anchor=path.anchor
for i=1,4 do death("Name 7",clock-10*i) end
V:Open(path)
check(V.item.name==opened and V.detailPage==3 and V.lines[1].record.id==anchor and V.page==1,"find the same person and record after both pages shift")
check(built==#created and #UISpecialFrames==1,"no new widgets or escape duplicates after reopen")
run(V.people[1],"OnEnter")
death("New Arrival",clock);clock=clock+1;run(V.frame,"OnUpdate")
check(V.people[1].record.name=="Name 7","automatic updates wait while hovering")
run(V.people[1],"OnLeave");clock=clock+1;run(V.frame,"OnUpdate")
check(V.people[1].record.name=="New Arrival" and V.item.name=="Name 7","refresh after leave preserves selection")
click(V.back)
check(origin.query=="keep" and not V.frame:IsShown(),"original journal context survives round-trip")
-- A switched character cannot open a dossier left under the cursor.
reset()
local long=string.rep("W",64)
death(long,clock-200,me,string.rep("W",100),"Bridge")
S.Locale:Initialize({language="ruRU"})
V:Open()
check(V.item.name==long and V.hero.title.text:match("%.%.%.$") and V.lines[1].place.text:match("%.%.%.$"),"compact presentation keeps the complete identity")
check(V.hero.info.text:find("Убивал тебя 1 раз",1,true),"one in Russian")
check(V.people[1].when.text==date("%d.%m.%Y",clock-200),"full last-death date has its own column even with an unknown Russian class")

run(V.hero,"OnEnter");check(GameTooltip.text==long,"full name in tooltip");run(V.hero,"OnLeave")
death(long,clock-100);V:Refresh()
check(V.hero.info.text:find("Убивал тебя 2 раза",1,true),"two in Russian")
for i=3,12 do death(long,clock-i) end
V:Refresh()
check(V.hero.info.text:find("Убивал тебя 12 раз",1,true),"teen in Russian")
me=other;opened=nil;click(V.dossier)
check(not opened and V.empty:IsVisible() and not V.item and not V.hero.record,"previous character's button cannot navigate after a change")
check(not V.lines[1].record and not V.people[1].record,"hidden rows relinquish previous character data")
print("Rivals: "..checks.." checks passed")
