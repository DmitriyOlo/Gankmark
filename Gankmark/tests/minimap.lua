-- Simulated minimap lifecycle, geometry and controls. Native art/taint need WoW.
local base=arg and arg[1] or "."
local S,checks={},0
local function check(value,description) assert(value,description);checks=checks+1 end
local function near(a,b) return type(a)=="number" and math.abs(a-b)<0.00001 end
local now,combat,shift,cursorX,cursorY=100,false,false,0,0
local secret={}
issecretvalue=function(value) return rawequal(value,secret) end
GetTime=function() return now end
InCombatLockdown=function() return combat end
IsShiftKeyDown=function() return shift end
GetCursorPosition=function() return cursorX,cursorY end
local shape="ROUND"
GetMinimapShape=function() return shape end
local made=0
local function texture()
    local t={shown=true}
    function t:Show() self.shown=true end
    function t:Hide() self.shown=false end
    function t:SetSize(w,h) self.width,self.height=w,h end
    function t:SetPoint(...) self.point={...} end
    function t:SetTexture(path)self.texture=path end
    function t:SetVertexColor(...)self.color={...}end
    return t
end
CreateFrame=function(kind,name,parent)
    made=made+1
    local b={kind=kind,name=name,parent=parent,shown=true,scripts={},positions=0}
    function b:SetSize(w,h) self.width,self.height=w,h end
    function b:EnableMouse(value)self.mouse=value end
    function b:RegisterForClicks(...)self.clicks={...}end
    function b:RegisterForDrag(...)self.drags={...}end
    function b:SetFrameStrata(value)self.strata=value end
    function b:SetFrameLevel(value)self.level=value end
    function b:SetHighlightTexture(value)self.highlight=value end
    function b:SetPushedTexture(value)self.pushed=value end
    function b:SetParent(value)self.parent=value end
    function b:SetScript(key,callback)self.scripts[key]=callback end
    function b:CreateTexture() return texture() end
    function b:CreateFontString()
        local f=texture()
        function f:SetFont(path,size) self.size=size end
        function f:SetText(text) self.text=text;self.writes=(self.writes or 0)+1 end
        function f:SetJustifyH(v) self.align=v end
        function f:SetWordWrap(v) self.wrap=v end
        function f:SetTextColor(...) self.color={...} end
        return f
    end
    function b:ClearAllPoints()self.point=nil end
    function b:SetPoint(...)self.point={...};self.positions=self.positions+1 end
    function b:IsShown()return self.shown end
    function b:Show()self.shown=true end
    function b:Hide()
        local shown=self.shown;self.shown=false
        if shown and self.scripts.OnHide then self.scripts.OnHide(self) end
    end
    return b
end
GameTooltip={shown=false}
function GameTooltip:SetOwner(owner,anchor)self.owner,self.anchor=owner,anchor end
function GameTooltip:GetOwner()return self.owner end
function GameTooltip:SetText(text)self.text=text;self.lines={}end
function GameTooltip:AddLine(text)table.insert(self.lines,text)end
function GameTooltip:Show()self.shown=true end
function GameTooltip:Hide()self.shown=false end
local function map(width,height,scale,x,y)
    local m={width=width,height=height,scale=scale,x=x,y=y,shown=true,level=3}
    function m:GetWidth()return self.width end
    function m:GetHeight()return self.height end
    function m:GetEffectiveScale()return self.scale end
    function m:GetCenter()return self.x,self.y end
    function m:IsVisible()return self.shown end
    function m:IsShown()return self.shown end
    function m:GetFrameLevel()return self.level end
    return m
end
assert(loadfile(base.."/Compat.lua"))("Gankmark",S)
assert(loadfile(base.."/Minimap.lua"))("Gankmark",S)
S.db={minimap=true,minimapAngle=225,minimapRadius=10,enabled=true,background=false}
local commands={}
S.Command=function(value)
    commands[#commands+1]=value
    if value=="minimize" then S.db.background=true
    elseif value=="background off" then S.db.background=false end
end
local M=S.Minimap
M:Update()
check(made==0 and not M.button,"a missing minimap does not create a detached invisible control")
Minimap=map(140,140,0.8,900,600)
M:Update()
local b=M.button
check(made==1 and b:IsShown() and b.parent==Minimap,"the late minimap creates one visible child button")
check(b.width==32 and b.height==32 and b.mouse and b.level==8,"button has a usable 32px hit area above its map")
check(b.clicks[1]=="LeftButtonUp" and b.clicks[2]=="RightButtonUp" and b.drags[1]=="LeftButton","controls use explicit mouse releases and left drag")
check(b.highlight and b.pushed,"native icon has visible hover and press feedback")
check(not b.scripts.OnUpdate,"idle minimap icon does not install a per-frame poller")
check(near(b.point[4],-80/math.sqrt(2)) and near(b.point[5],-80/math.sqrt(2)),"default icon sits on the lower-left edge")
local positions=b.positions
for i=1,20 do M:Update() end
check(made==1 and b.positions==positions,"unchanged refreshes neither create frames nor rewrite anchors")
for _,sample in ipairs({{0,80,0},{90,0,80},{180,-80,0},{270,0,-80}}) do
    S.db.minimapAngle=sample[1];M:Update()
    check(near(b.point[4],sample[2]) and near(b.point[5],sample[3]),"round placement at "..sample[1].." degrees")
end
Minimap.width=200;Minimap.height=100;S.db.minimapRadius=20;S.db.minimapAngle=90;M:Update()
check(near(b.point[4],0) and near(b.point[5],70),"rectangular minimap dimensions and selected gap affect placement")
shape="SQUARE";S.db.minimapAngle=45;M:Update()
check(near(b.point[4],70) and near(b.point[5],70),"square perimeter intersects the rectangle rather than its inscribed ellipse")
Minimap.width=140;Minimap.height=140;S.db.minimapRadius=10;M:Update()
check(near(b.point[4],80) and near(b.point[5],80),"square corner remains outside the map edge")
for _,sample in ipairs({
    {"CORNER-TOPLEFT",135,true},{"CORNER-TOPLEFT",45,false},
    {"SIDE-RIGHT",315,true},{"SIDE-RIGHT",225,false},
    {"TRICORNER-BOTTOMRIGHT",45,true},{"TRICORNER-BOTTOMRIGHT",135,false},
}) do
    shape=sample[1];S.db.minimapAngle=sample[2];M:Update()
    local distance=sample[3] and 80/math.sqrt(2) or 80
    check(near(math.abs(b.point[4]),distance) and near(math.abs(b.point[5]),distance),"shaped minimap respects "..sample[1].." at "..sample[2].." degrees")
end
S.db.minimapAngle=45
shape="UNKNOWN_CUSTOM_SHAPE";M:Update()
check(near(b.point[4],80/math.sqrt(2)) and near(b.point[5],80/math.sqrt(2)),"unknown shape falls back to a circular perimeter")
shape=secret;M:Update()
check(M.lastShape=="ROUND","secret shape names are not compared or indexed")
shape="ROUND"
local function click(mouse)
    b.scripts.OnMouseDown(b,mouse);b.scripts.OnClick(b,mouse)
end
b.scripts.OnEnter(b)
check(GameTooltip.shown and GameTooltip.owner==b and GameTooltip.text=="Gankmark","hover describes the owned minimap button")
click("LeftButton")
check(commands[#commands]=="minimize" and S.db.background,"left click requests the shared minimize action")
check(table.concat(GameTooltip.lines," "):find("вернуть обычный список",1,true),"hover action updates immediately after minimizing")
click("LeftButton")
check(commands[#commands]=="background off" and not S.db.background,"a second left click restores the ordinary roster request")
click("RightButton")
check(commands[#commands]=="settings","right click opens settings")
shift=true;click("LeftButton");shift=false
check(commands[#commands]=="journal" and not S.db.background,"shift-left opens the journal without changing background mode")
IsControlKeyDown=function() return true end
click("LeftButton");IsControlKeyDown=nil
check(commands[#commands]=="recent" and not S.db.background,"Ctrl-click reviews recent alerts without minimizing")
S.Session={};IsAltKeyDown=function() return true end
click("LeftButton");IsAltKeyDown=nil
check(commands[#commands]=="session" and not S.db.background,"Alt-click opens the session report without toggling the roster")
b.scripts.OnEnter(b)
check(table.concat(GameTooltip.lines," "):find("итоги вылазки",1,true),"session shortcut is discoverable")
S.Session=nil
S.Replay={}
b.scripts.OnEnter(b)
check(b.clicks[3]=="MiddleButtonUp" and table.concat(GameTooltip.lines," "):find("30",1,true),"bookmark shortcut discoverable")
combat=true;click("MiddleButton");combat=false
check(commands[#commands]=="clip" and not S.db.background and not GameTooltip.shown,"bookmark in combat uses only clip")
S.Replay=nil
b.scripts.OnEnter(b)
S.db.profile="silent";M:Update()
check(table.concat(GameTooltip.lines," "):find("Тревоги выключены",1,true),"profile changes refresh the open minimap tooltip")
S.db.profile="all";S.db.sound=true;S.db.banners=true;M:Update()
check(table.concat(GameTooltip.lines," "):find("Звук включён / баннеры включены",1,true),"both current channels are displayed")
S.db.sound=false;M:Update()
check(table.concat(GameTooltip.lines," "):find("Звук выключен / баннеры включены",1,true),"a changed audio channel refreshes without losing hover")
S.db.banners=false;M:Update()
check(table.concat(GameTooltip.lines," "):find("баннеры выключены",1,true),"a changed banner preference refreshes without losing hover")
S.db.enabled=false;M:Update()
check(b:IsShown() and M.mode=="off","disabled observation still leaves the launcher available")
b.scripts.OnEnter(b);click("LeftButton")
check(not S.db.enabled and table.concat(GameTooltip.lines," "):find("Наблюдение выключено",1,true),"launcher click does not silently enable disabled observation")
S.db.enabled=true;M:Update()
local before=#commands
cursorX=(Minimap.x+100)*Minimap.scale;cursorY=Minimap.y*Minimap.scale
b.scripts.OnMouseDown(b,"LeftButton");b.scripts.OnDragStart(b)
check(M.dragging and type(b.scripts.OnUpdate)=="function" and not GameTooltip.shown,"drag has a temporary updater and hides its tooltip")
click("RightButton")
check(M.dragging and M.suppressClick and #commands==before,"pressing another mouse button during a drag cannot open panels or reset click suppression")
check(near(S.db.minimapAngle,0),"drag converts cursor pixels through the minimap effective scale")
local quadrants={{0,100,90},{-100,100,135},{-100,-100,225},{100,-100,315},{0,-100,270}}
for _,sample in ipairs(quadrants) do
    cursorX=(Minimap.x+sample[1])*Minimap.scale;cursorY=(Minimap.y+sample[2])*Minimap.scale
    b.scripts.OnUpdate(b)
    check(near(S.db.minimapAngle,sample[3]),"drag quadrant saves angle "..sample[3])
end
local angle=S.db.minimapAngle
cursorX=Minimap.x*Minimap.scale;cursorY=Minimap.y*Minimap.scale;b.scripts.OnUpdate(b)
check(S.db.minimapAngle==angle,"cursor at map center preserves the previous angle")
cursorX=secret;b.scripts.OnUpdate(b)
check(S.db.minimapAngle==angle,"secret cursor values never enter angle arithmetic")
cursorX=100;Minimap.scale=0;b.scripts.OnUpdate(b)
check(S.db.minimapAngle==angle,"zero minimap scale does not divide by zero")
Minimap.scale=0.5;cursorX=(Minimap.x-100)*0.5;cursorY=Minimap.y*0.5;b.scripts.OnDragStop(b)
check(near(S.db.minimapAngle,180) and not M.dragging and not b.scripts.OnUpdate,"drag release saves its final scaled angle and removes its updater")
b.scripts.OnClick(b,"LeftButton")
check(#commands==before,"releasing a drag does not toggle the roster")
click("LeftButton")
check(#commands==before+1,"the next genuine click still works even if no click followed the drag")
combat=true;click("RightButton");combat=false
check(commands[#commands]=="settings","the unprotected launcher works in combat without touching targeting")
b.scripts.OnEnter(b);b.scripts.OnMouseDown(b,"LeftButton");b.scripts.OnDragStart(b);S.db.minimap=false;M:Update()
check(not b:IsShown() and not M.dragging and not b.scripts.OnUpdate and not GameTooltip.shown,"hiding the icon stops dragging and clears its own tooltip")
S.db.minimap=true;M:Update()
check(b:IsShown() and made==1 and near(S.db.minimapAngle,180),"showing again preserves the saved angle and reuses its frame")
GameTooltip.owner={};GameTooltip.shown=true;b.scripts.OnLeave(b)
check(GameTooltip.shown,"leaving our icon does not hide another addon's tooltip")
Minimap.shown=false;M:Update()
check(not b:IsShown(),"a hidden minimap does not leave a floating clickable icon")
Minimap.shown=true;M:Update()
check(b:IsShown(),"restoring the minimap restores the icon")
Minimap=nil;M:Update()
check(not b:IsShown(),"removing the minimap hides the old child")
Minimap=map(180,180,1,750,500);Minimap.level=12;M:Update()
check(made==1 and b.parent==Minimap and b.level==17 and b:IsShown(),"replacement minimap reparents and reuses the launcher at the new frame level")
check(near(b.point[4],-100),"replacement minimap immediately recalculates its dimensions")
Minimap.width=0;M:Update()
check(not b:IsShown(),"temporarily zero-sized minimaps do not create invalid anchors")
Minimap.width=180;S.db.minimapAngle=0/0;S.db.minimapRadius=math.huge;M:Update()
check(b:IsShown() and near(b.point[4],-100/math.sqrt(2)),"invalid stored geometry falls back to safe defaults")
S.db.minimapAngle=-90;S.db.minimapRadius=-100;M:Update()
check(near(b.point[5],-90),"negative angles normalize and radius is bounded")
S.db.minimapRadius=100;M:Update()
check(near(b.point[5],-130),"oversized radius is bounded without modifying unrelated settings")
assert(loadfile(base.."/Context.lua"))("Gankmark",S)
S.db.background=false;M:Update();b.scripts.OnEnter(b)
S.Context.quiet=true;M:Update()
local quietShown=table.concat(GameTooltip.lines," "):find("Не мешать на БГ",1,true)
click("LeftButton");click("LeftButton")
check(quietShown and S.Context.quiet and not S.db.background and table.concat(GameTooltip.lines," "):find("Не мешать на БГ",1,true),"hover refresh explains a newly quiet battleground and restore preserves that restriction")
S.Context.quiet=false;S.Context.snoozeUntil=now+65;M:Update()
local snoozeShown=table.concat(GameTooltip.lines," "):find("Тревоги на паузе 1:05",1,true)
now=now+5;M:Update();click("LeftButton");click("LeftButton")
check(snoozeShown and S.Context.snoozeUntil==now+60 and table.concat(GameTooltip.lines," "):find("Тревоги на паузе 1:00",1,true),"owned tooltip updates its snooze countdown while clicks preserve the pause")
now=now+60;M:Update()
check(not table.concat(GameTooltip.lines," "):find("Тревоги на паузе",1,true) and not M.restriction,"expired snooze disappears from an already open tooltip without re-entering the icon")
-- A live minimap numeral must never be driven by a roster filter, a
-- snapshot, another character's death, a removed token or an alert timer.
assert(loadfile(base.."/Features.lua"))("Gankmark",S)
S.db.sound=true;S.db.banners=false;S.db.background=true
S.db.watchlist={Amber=true};S.db.warnKnownKillers=true
UnitGUID=function(unit) return unit=="player" and "Player-1-Me" or nil end
IsInInstance=function() return false,"none" end
GetServerTime=function() return 1800000000 end
local death={source="death_recap",count=2,lastAt=1799999999}
S.db.relations={people={Past={victims={["Player-1-Me"]=death}},Other={victims={["Player-1-Alt"]=death}}}}
local group={
    {name="Past",active=true,id="name:Past"},
    {name="Other",active=true,id="name:Other"},
    {name="Amber",active=true},
    {name="Enemy",active=true,targetsMe=true},
    {name="Enemy",active=true,targetsMe=false},
    {name="Enemy",active=false},
    {name="Stale",active=false,targetsMe=true},
    {name="Removed",active=true,removed=true,targetsMe=true},
    {name="Demo",active=true,demo=true,targetsMe=true},
    {name=secret,active=true,targetsMe=true},
    {name="Unknown",active=secret,targetsMe=true},
}
local function hint(text)
    return table.concat(GameTooltip.lines," "):find(text,1,true)
end
M:Observe(group);M:Update()
local summary=M:Summary()
check(summary.active==4 and summary.stale==1 and summary.important==3 and summary.targeting==1,"one current count per public name, strongest active evidence wins")
check(M.indicator=="target" and M.seal[1].shown and M.count.shown and M.count.text=="3" and not M.dot.shown and M.ticks[1].shown and M.ticks[2].shown,"target state replaces the compass with an exact number and two ticks")
check(hint("Важные имена: 3  /  Целятся в тебя: 1") and hint("Enemy / Сейчас выбрал тебя целью") and not hint("Other"),"tooltip distinguishes current locks from history")
local writes=M.count.writes
for i=1,20 do M:Update() end
check(M.count.writes==writes and not b.scripts.OnUpdate and made==1,"no new indicator widgets, per-frame animation or repeated text writes")
group[4].targetsMe=false;M:Update()
check(M.indicator=="watch" and M.count.text=="2" and not M.ticks[1].shown and hint("Целятся в тебя: 0"),"losing a target lock leaves only the two actual watch reasons")
S.db.warnKnownKillers=false;M:Update()
check(M.count.text=="1" and hint("Amber") and not hint("Past"),"known-killer preference applies immediately")
group[3].active=false;M:Update()
check(not M.count.shown and M.dot.shown and M.indicator=="background","neutral idle mode after losing the final important player")
group[4].targetsMe=true;M:Update()
for _,key in ipairs({"silent","snooze","quiet","disabled","channels"}) do
    S.db.profile=key=="silent" and "silent" or "all"
    S.Context.snoozeUntil=key=="snooze" and now+20 or nil
    S.Context.quiet=key=="quiet";S.db.enabled=key~="disabled";S.db.sound=key~="channels"
    M:Update()
    check(M.indicator=="quiet" and not M.seal[1].shown and not M.count.shown and M.dot.shown and not M.ticks[2].shown and not hint("Enemy") and not hint("Важные имена"),key.." masks all automatic and hovered risk hints")
    S.db.profile="all";S.Context.quiet=false;S.Context.snoozeUntil=nil;S.db.enabled=true;S.db.sound=true;M:Update()
    check(M.count.shown and M.count.text=="1" and hint("Enemy"),"unmuting returns to the current data after "..key)
end
GameTooltip.owner={};M:Observe({});M:Update()
check(not M.count.shown and M.indicatorCount==0 and M.reticle[1].shown and M.reticle[2].shown,"a failed or empty observation immediately clears the indicator")
local crowd={}
for i=1,101 do crowd[i]={name="Opponent"..i,active=true,targetsMe=true} end
M:Observe(crowd);M:Update()
check(M.count.text=="101" and M.count.size==10 and M.count.width<b.width and M.count.wrap==false,"three-digit crowd remains a single number inside the original hit area")
check(#M:Summary(true).names==0 and #M:Summary().names==3,"background counting skips the tooltip shortlist")
M:Observe({{name="Wrong",active=true,id="name:Other",targetsMe=true},
    {name="Outdated",active=true,lastSeen=now-20,targetsMe=true},
    {name="Future",active=true,lastSeen=now+3,targetsMe=true}})
M:Update()
check(M:Summary().targeting==0 and not M.count.shown,"minimap agrees with live watch on stale or conflicting observations")

print("PASS minimap: "..checks.." assertions (simulated Lua 5.1)")
