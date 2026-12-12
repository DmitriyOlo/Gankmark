-- Lua 5.1 simulation. Does NOT reproduce the client security implementation.
-- Usage: lua tests/run.lua /path/to/Gankmark
local base = arg and arg[1] or "."
local checks = 0
local function check(condition, name)
    assert(condition, name)
    checks = checks + 1
end
local combat, secure, now = false, false, 100
local entities, frames, messages = {}, {}, {}
local drivers={}
local updateDrivers
local soundCount, paddingFailure = 0, false
local collapsePaddingTarget,collapsePaddingCallback
local collapsePaddingRejections=0
local secret = setmetatable({}, { __tostring = function() error("formatted secret") end, __lt = function() error("compared secret") end })
issecretvalue = function(value) return rawequal(value, secret) end
InCombatLockdown = function() return combat end
GetTime = function() return now end
GetServerTime = function() return 1795600000+math.floor(now) end
time=function() return GetServerTime() end
date=os.date
GetBuildInfo = function() return "1.60.1", "71037", "test", 16001 end
IsLoggedIn = function() return true end
GetLocale = function() return "ruRU" end
STANDARD_TEXT_FONT = "Test"
SOUNDKIT = { RAID_WARNING = 8959 }
RAID_CLASS_COLORS = { MAGE = {r=0.4,g=0.8,b=1}, ROGUE = {r=1,g=0.9,b=0.4} }
SlashCmdList = {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) messages[#messages + 1] = m end }
PlaySound = function() soundCount = soundCount + 1 end
C_Timer = { After = function(_, fn) fn() end }
local cvars = {nameplateShowEnemies="1", nameplateShowAll="1", nameplateMaxDistance="45", nameplatePlayerMaxDistance="40", nameplateCheckDistanceForTarget="1"}
C_CVar = { GetCVar = function(key) return cvars[key] end, SetCVar = function(key,value) cvars[key]=key=="nameplatePlayerMaxDistance" and tostring(math.min(45,tonumber(value))) or value end }

local methods = {}
local function protected(self, operation)
    if combat and self.protected and not secure then error("Protected mutation: " .. operation) end
end
function methods:SetAttribute(key,value) protected(self,"SetAttribute");self.attrs[key]=value end
function methods:GetAttribute(key) return self.attrs[key] end
function methods:GetFrameRef(key) return self.refs[key] end
function methods:SetPoint(point, relative, relativePoint, x, y)
    protected(self,"SetPoint")
    self.points[point] = {relative=relative,point=relativePoint,x=x,y=y}
end
function methods:ClearAllPoints() protected(self,"ClearAllPoints");self.points={} end
function methods:SetAllPoints(other) protected(self,"SetAllPoints");self.all=other end
function methods:SetSize(w,h) protected(self,"SetSize");self.w,self.h=w,h end
function methods:SetWidth(w) protected(self,"SetWidth");self.w=w end
function methods:SetHeight(h) protected(self,"SetHeight");self.h=h end
function methods:GetWidth()
    if self.name == "GameTooltip" then return self.w or 300 end
    if self.kind == "GameTooltip" then return 12+(self.padx or 0) end
    if self.points.TOPRIGHT and self.points.TOPRIGHT.relative.kind == "GameTooltip" then return self.points.TOPRIGHT.relative:GetWidth() end
    if self.all then return self.all:GetWidth() end
    return self.w or 100
end
function methods:GetHeight()
    if self.name == "GameTooltip" then return self.h or 160 end
    if self.kind == "GameTooltip" then return 17+(self.pady or 0) end
    if self.points.TOPRIGHT and self.points.TOPRIGHT.relative.kind == "GameTooltip" then return self.points.TOPRIGHT.relative:GetHeight() end
    if self.all then return self.all:GetHeight() end
    return self.h or 100
end
function methods:GetEffectiveScale() return (self.scale or 1)*(self.parent and self.parent:GetEffectiveScale() or 1) end
function methods:SetScale(v) protected(self,"SetScale");self.scale=v end
function methods:GetCenter() return 500,400 end
-- Resolve only the roster's private collapse bridge. Other frame geometry
-- intentionally keeps this fixture's existing conventions and explicit overrides.
local function collapseAnchor(self)
    local point=self.name=="GankmarkWindow" and self.points.TOPLEFT
    local bridge=point and point.relative
    local bottom=bridge and bridge.kind=="GameTooltip" and bridge.points.BOTTOMLEFT
    if bottom and bottom.relative==UIParent and bottom.point=="CENTER" then return point,bridge,bottom end
end
local function collapseDirectAnchor(self)
    local point=(self.name=="GankmarkWindow" or self.name=="GankmarkCollapsed") and self.points.TOPLEFT
    if point and point.relative==UIParent and point.point=="CENTER" then return point end
end
function methods:GetLeft()
    if self.left~=nil then return self.left end
    local point,bridge,bottom=collapseAnchor(self)
    if point then
        local x=UIParent:GetCenter()
        return x*UIParent:GetEffectiveScale()/bridge:GetEffectiveScale()+(bottom.x or 0)+(point.x or 0)
    end
    point=collapseDirectAnchor(self)
    if point then local x=UIParent:GetCenter();return x*UIParent:GetEffectiveScale()/self:GetEffectiveScale()+(point.x or 0) end
    return 300
end
function methods:GetRight() return self:GetLeft()+self:GetWidth() end
function methods:GetTop()
    if self.top~=nil then return self.top end
    local point,bridge,bottom=collapseAnchor(self)
    if point then
        local _,y=UIParent:GetCenter()
        return y*UIParent:GetEffectiveScale()/bridge:GetEffectiveScale()+(bottom.y or 0)+bridge:GetHeight()+(point.y or 0)
    end
    point=collapseDirectAnchor(self)
    if point then local _,y=UIParent:GetCenter();return y*UIParent:GetEffectiveScale()/self:GetEffectiveScale()+(point.y or 0) end
    return 500
end
function methods:GetBottom() return self:GetTop()-self:GetHeight() end
function methods:SetAtlas(name) self.atlas=name end
function methods:SetPadding(x,y)
    if self==collapsePaddingTarget then
        collapsePaddingRejections=collapsePaddingRejections+1
        if collapsePaddingCallback then collapsePaddingCallback();return end
        error("padding rejected by test client")
    end
    if paddingFailure then error("padding rejected by test client") end
    self.padx,self.pady=x,y
end
function methods:SetText(value) self.text=value; if self.kind=="GameTooltip" then self.lines={value} end;if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self,false) end end
function methods:GetText() return self.text or "" end
function methods:IsMouseOver() return self.mouseOver or false end
function methods:ClearFocus() self.focused=false end
function methods:SetScrollChild(child) self.child=child end
function methods:SetFormattedText(format,...)
    local args={...}
    for i=1,#args do if rawequal(args[i],secret) then args[i]=2500 end end
    self.text=string.format(format,unpack(args))
    self.formatted=true
end
function methods:SetMinMaxValues(lo,hi) self.minimum,self.maximum=lo,hi end
function methods:AddLine(value) self.lines=self.lines or {}; self.lines[#self.lines+1]=value end
function methods:SetOwner(owner,anchor) self.owner,self.anchor=owner,anchor end
function methods:GetOwner() return self.owner end
function methods:Show()
    protected(self,"Show")
    local was=self.shown;self.shown=true
    if not was and self.scripts.OnShow then self.scripts.OnShow(self) end
end
function methods:Hide() protected(self,"Hide");local was=self.shown;self.shown=false;if was and self.scripts.OnHide then self.scripts.OnHide(self) end end
function methods:IsShown() return self.shown end
function methods:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function methods:SetScript(event,fn) self.scripts[event]=fn end
function methods:GetScript(event) return self.scripts[event] end
function methods:HookScript(event,fn)
    local old=self.scripts[event]
    self.scripts[event]=function(...) if old then old(...) end;fn(...) end
end
function methods:SetFrameLevel(value) self.level=value end
function methods:GetFrameLevel() return self.level or 1 end
function methods:SetValue(value) self.value=value;if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self,value) end end
function methods:GetValue() return self.value or 0 end
function methods:StartMoving() protected(self,"StartMoving");self.moving=true end
function methods:StopMovingOrSizing() self.moving=false end
function methods:EnableMouse(value) self.mouseEnabled=value end
function methods:EnableMouseWheel(value) self.mouseWheelEnabled=value end
local noop=function() end
for _, name in ipairs({"SetOrientation","SetValueStep","SetObeyStepOnDrag","SetThumbTexture","SetTextInsets","SetAutoFocus","SetMaxLetters","SetMultiLine","SetAlpha","SetClampedToScreen","SetFont","SetJustifyH","SetTextColor","SetMovable","SetBackdrop","SetBackdropColor","SetBackdropBorderColor","SetFrameStrata","RegisterForDrag","SetColorTexture","SetStatusBarTexture","SetStatusBarColor","SetTexture","SetTexCoord","SetDesaturated","RegisterForClicks","SetHighlightTexture","SetWordWrap","RegisterEvent"}) do methods[name]=noop end
function methods:SetTextColor(r,g,b,a) self.textColor={r,g,b,a or 1} end
local function make(kind,name,parent,template)
    local f=setmetatable({kind=kind,name=name,parent=parent,attrs={},refs={},points={},scripts={},shown=true}, {__index=methods})
    f.protected = template and template:find("Secure",1,true) ~= nil or false
    if combat and f.protected then error("Protected creation in combat") end
    if f.protected then
        local p=parent
        while p and p~=UIParent do p.protected=true;p=p.parent end
    end
    frames[#frames+1]=f
    return f
end
CreateFrame=make
function methods:CreateFontString() return make("FontString",nil,self) end
function methods:CreateTexture() return make("Texture",nil,self) end
UIParent=make("Frame","UIParent")
UIParent:SetSize(1200,900)
GameTooltip=make("GameTooltip","GameTooltip",UIParent)
SecureHandlerSetFrameRef=function(button,key,frame) button.refs[key]=frame end
SecureHandlerWrapScript=function(button,event,header,source) button.snippet=source end
RegisterStateDriver=function(frame,id,condition) drivers[#drivers+1]={frame=frame,id=id,condition=condition} end
updateDrivers=function()
    for _,d in ipairs(drivers) do
        local value=combat and "yes" or "no"
        if d.last~=value then
            d.last=value
            local fn=assert(loadstring(d.frame.attrs["_onstate-"..d.id]))
            setfenv(fn,{self=d.frame,newstate=value})
            secure=true; local ok,err=pcall(fn);secure=false;assert(ok,err)
        end
    end
end
C_Texture={GetAtlasInfo=function(name) return {file=123} end}

UnitExists=function(u) return entities[u]~=nil end
UnitIsPlayer=function(u) return entities[u] and entities[u].player end
UnitIsVisible=function(u) return entities[u] and entities[u].visible end
UnitIsDeadOrGhost=function(u) return entities[u] and entities[u].dead or false end
UnitFactionGroup=function(u) return u=="player" and "Alliance" or (entities[u] and entities[u].faction) end
UnitCanAttack=function(_,u) return entities[u] and entities[u].hostile or false end
UnitIsEnemy=UnitCanAttack
UnitIsUnit=function(a,b)
    if a:match("target$") and a~="target" and b=="player" then
        local e=entities[a:sub(1,-7)];return e and e.targetsMe or false
    end
    return entities[a] and entities[b] and entities[a].guid==entities[b].guid or false
end
UnitName=function(u) local e=entities[u];if e then return e.first,e.last end end
UnitGUID=function(u) return entities[u] and entities[u].guid end
UnitClass=function(u) local e=entities[u];if e then return e.className or "Маг",e.class or "MAGE" end end
UnitLevel=function(u) return entities[u] and entities[u].level end
UnitHealth=function(u) return entities[u] and entities[u].hp end
UnitHealthMax=function(u) return entities[u] and entities[u].maxHP end
C_NamePlate={GetNamePlates=function()
    local result={}
    for unit in pairs(entities) do if unit:match("^nameplate") then result[#result+1]={namePlateUnitToken=unit} end end
    return result
end}

CurveConstants={ScaleTo100={}}
UnitHealthPercent=function(unit)
    local e=entities[unit]
    if not e then return nil end
    if rawequal(e.hp,secret) or rawequal(e.maxHP,secret) then return secret end
    if not e.hp or not e.maxHP or e.maxHP<=0 then return nil end
    return e.hp/e.maxHP*100
end
UnitDistanceSquared=function(unit)
    local e=entities[unit]
    if e and e.exactDistance then return e.exactDistance*e.exactDistance,true end
    return 0,false
end
local itemRanges={[8149]=5,[22432]=5,[17626]=10,[10699]=10,[10645]=20,[1191]=20,[13289]=25,[835]=30,[7734]=30,[18904]=35,[4945]=40,[8348]=40}
C_Item={IsItemInRange=function(id,unit)
    local e=entities[unit]
    if not e or e.rangeUnavailable then return nil end
    if e.rangeSecret then return secret end
    if e.distance and itemRanges[id] then return e.distance<=itemRanges[id] end
end,RequestLoadItemDataByID=function() end}
TargetUnit=function() error("automatic target change is forbidden") end
local savedStartupRecap=C_DeathRecap
local startupRecapReads=0
C_DeathRecap={GetRecapEvents=function() startupRecapReads=startupRecapReads+1;return {} end}
-- The package suite reuses this client without loading the partial module list.
if arg and arg[2]=="package" then
    return {methods=methods,entities=entities,secret=secret,
        drive=function(value) combat=value;updateDrivers() end,
        advance=function(delta) now=now+delta;updateDrivers() end}
end
local S={}
for _, name in ipairs({"Compat.lua","Health.lua","Range.lua","Detection.lua","Model.lua","Features.lua","Context.lua","Memory.lua","Statistics.lua","Relations.lua","SocialCapture.lua","Blacklist.lua","CombatClick.lua","UI.lua","AlertCard.lua","Panels.lua","Book.lua","StatisticsUI.lua","Minimap.lua","Core.lua"}) do
    assert(loadfile(base .. "/" .. name))("Gankmark",S)
end
local eventFrame=S.TestHooks.eventFrame
local function event(name,a,b) updateDrivers();eventFrame.scripts.OnEvent(eventFrame,name,a,b);eventFrame.scripts.OnUpdate(eventFrame,0.06) end
eventFrame.scripts.OnEvent(eventFrame,"ADDON_ACTION_FORBIDDEN","Gankmark","Frame:RegisterEvent(startup)")
check(S.blockedActions[1] and S.blockedActions[1].phase=="загрузка аддона" and not S.Click.failed,"startup refusal is captured before active or settings initialization")
local function update(count)
    for i=1,(count or 1) do now=now+0.21;updateDrivers();eventFrame.scripts.OnUpdate(eventFrame,0.21) end
end
local function enemy(id,first,last)
    return {player=true,visible=true,faction="Horde",hostile=true,guid=id,first=first,last=last,level=60,hp=2500,maxHP=5000}
end
local function click(index)
    local row=S.UI.rows[index]
    if not row.hit:IsVisible() or row.shield:IsVisible() then return nil end
    local fn=assert(loadstring(row.hit.snippet))
    setfenv(fn,{self=row.hit,floor=math.floor,abs=math.abs,strchar=string.char})
    secure=true
    local ok,err=pcall(fn)
    secure=false
    assert(ok,err)
    return row.hit.attrs.macrotext1
end

event("PLAYER_LOGIN")
local recapReadsAtLogin=startupRecapReads
C_DeathRecap=savedStartupRecap
check(S.db.blockedActions[1] and S.db.blockedActions[1].operation=="Frame:RegisterEvent(startup)","failure recorded before initialization survives attachment to saved settings")
update(8)
check(S.Click.built==6,"six target rows prepared")
check(S.UI.root:IsShown(),"window visible on initialization")
check(#S.TestHooks.state.list==0,"empty startup")
check(cvars.nameplateCheckDistanceForTarget=="0","distant selected-target exception enabled when available")
check(click(1)==nil,"empty row intercepts clicks")

entities.nameplate1=enemy("P1","Enemy","One")
event("NAME_PLATE_UNIT_ADDED","nameplate1")
check(#S.TestHooks.state.list==1,"enemy added")
check(S.UI.rows[1].record.name=="Enemy One","Forever surname uses a space")
check(click(1)=="/targetexact Enemy One","out of combat target payload")
check(soundCount==1,"new enemy sound")
entities.target=entities.nameplate1
event("PLAYER_TARGET_CHANGED")
check(#S.TestHooks.state.list==1,"duplicate target and nameplate merged")
check(S.UI.rows[1].record.selected,"target highlight")
entities.nameplate1.hp=1000
update()
check(S.UI.rows[1].bar.value==20,"live HP updates")

combat=true
event("PLAYER_REGEN_DISABLED")
entities.nameplate2=enemy("P2","Новый","Противник")
entities.nameplate2.targetsMe=true
event("NAME_PLATE_UNIT_ADDED","nameplate2")
check(#S.TestHooks.state.list==2,"brand new enemy discovered in combat")
check(click(2)=="/targetexact Новый Противник","new UTF-8 name transmitted during combat")
check(S.UI.rows[2].record.targetsMe,"enemy targets player flag")
entities.nameplate2.hp=secret
entities.nameplate2.level=secret
update()
check(S.UI.rows[2].record.hp==nil,"secret HP safely omitted")
check(S.UI.rows[2].record.level==nil,"secret level safely omitted")
check(click(2)=="/targetexact Новый Противник","hidden HP does not corrupt target name")

entities.nameplate2=enemy("P3","Replacement","Player")
event("NAME_PLATE_UNIT_ADDED","nameplate2")
check(click(2)=="/targetexact Replacement Player","reused token selects new identity")
entities.nameplate1=nil;entities.target=nil
event("NAME_PLATE_UNIT_REMOVED","nameplate1")
check(S.TestHooks.state.activeCount==1 and S.TestHooks.state.staleCount==2,"disappeared units become inactive during combat")
check(click(1)=="/targetexact Replacement Player","compacted row rebinds correctly in combat")
check(click(2)==nil,"vacated row cannot target former occupant")
check(S.Click.rows[2].meta.tip.padx==0,"vacated payload is invalidated")
entities.nameplate2=nil
event("NAME_PLATE_UNIT_REMOVED","nameplate2")
check(click(1)==nil,"last departed player no longer clickable")
check(#S.TestHooks.state.list==3,"all departed players retained for sixty seconds")
update(286)
check(#S.TestHooks.state.list==0,"sixty second retention expires")

entities.nameplate3=enemy("NPC","Mob","");entities.nameplate3.player=false
entities.nameplate4=enemy("FRIEND","Friend","");entities.nameplate4.faction="Alliance";entities.nameplate4.hostile=false
entities.nameplate5=enemy("DEAD","Dead","");entities.nameplate5.dead=true
entities.nameplate6=enemy("HIDDEN","Invisible","");entities.nameplate6.visible=false
for i=3,6 do event("NAME_PLATE_UNIT_ADDED","nameplate"..i) end
check(#S.TestHooks.state.list==0,"NPCs friendly dead invisible excluded")

entities.nameplate7=enemy("SECRET","Unknown","");entities.nameplate7.first=secret;entities.nameplate7.guid=secret
event("NAME_PLATE_UNIT_ADDED","nameplate7")
check(#S.TestHooks.state.list==0,"hidden identity excluded safely")
entities.nameplate7=nil;event("NAME_PLATE_UNIT_REMOVED","nameplate7")

for i=10,18 do entities["nameplate"..i]=enemy("B"..i,"Player"..i,"Test");event("NAME_PLATE_UNIT_ADDED","nameplate"..i) end
check(#S.TestHooks.state.list==9,"list retains overflow beyond visible rows")
S.UI.root.scripts.OnMouseWheel(S.UI.root,-1)
check(S.UI.page==2,"pagination works during combat")
check(click(1)=="/targetexact "..S.UI.rows[1].record.name,"page change updates click destination")
local current=S.Click.rows[1]
current.data[1].tip.padx=current.data[1].tip.padx+1
check(click(1)=="","corrupt payload rejected by secure checksum")
S.Refresh()
check(S.UI.rows[1].shield:IsShown(),"geometry mismatch blocks click surface")
current.name=false;S.Refresh()
check(not S.UI.rows[1].shield:IsShown(),"valid resend restores click surface")

S.Command("off")
check(S.UI.root:IsShown(),"protected window hide deferred in combat")
check(click(1)==nil,"off immediately blocks target actions")
check(#S.TestHooks.state.list==0,"off clears live list")
combat=false;event("PLAYER_REGEN_ENABLED")
check((not S.UI.root:IsShown() or S.UI:CollapseBounds(true)) and not S.UI.collapseBar:IsShown(),"off leaves no roster or strip in the viewport after combat")
S.Command("on")
check(S.UI.root:IsShown(),"on restores window")

S.Command("rows 3")
check(S.db.rows==3,"row setting applied")
check(not S.UI.rows[4].shield:IsVisible(),"hidden rows never intercept world clicks")
S.Command("width 9999")
check(S.db.width==520,"width clamped")
S.Command("reset")
check(S.db.rows==6 and S.db.width==380,"layout reset")

entities={};event("PLAYER_ENTERING_WORLD")
S.Command("test")
check(S.UI.rows[1].record.name=="Пример Разбойник","preview displays mock rows")
check(click(1)==nil,"preview never targets a real unit")
entities.nameplate1=enemy("REAL","Actual","Enemy")
event("NAME_PLATE_UNIT_ADDED","nameplate1")
check(not S.UI.preview and click(1)=="/targetexact Actual Enemy","real sighting replaces preview immediately")

local before=soundCount
entities.nameplate1=nil;event("NAME_PLATE_UNIT_REMOVED","nameplate1")
entities.nameplate1=enemy("REAL","Actual","Enemy");event("NAME_PLATE_UNIT_ADDED","nameplate1")
check(soundCount==before,"reappearance cooldown prevents sound spam")
now=now+21
entities.nameplate1=nil;event("NAME_PLATE_UNIT_REMOVED","nameplate1")
entities.nameplate1=enemy("REAL","Actual","Enemy");event("NAME_PLATE_UNIT_ADDED","nameplate1")
check(soundCount==before,"an old alert cooldown does not turn immediate source flicker into a new warning")
entities.nameplate1=nil;event("NAME_PLATE_UNIT_REMOVED","nameplate1")
now=now+8.1;entities.nameplate1=enemy("REAL","Actual","Enemy");event("NAME_PLATE_UNIT_ADDED","nameplate1")
check(soundCount==before+1,"ordinary return after a meaningful eight-second gap warns once")

check(S.Click.Encode("Bad\n/run exploit")==nil,"macro newline injection rejected")
check(S.Click.Encode("|Hplayer:X|hX|h")==nil,"markup rejected")
check(S.Click.Encode(string.rep("a",65))==nil,"overlong name rejected")
check(S.Click.Encode(string.rep("a",64)).length==64,"64-byte payload supported")
check(S.Settings({rows=0/0,width=math.huge}).rows==6,"invalid saved numeric settings repaired")
check(S.Settings({sound=false}).sound==false,"disabled sound persists across reload")
check(S.Settings({enabled=false}).enabled==false,"disabled addon persists across reload")

-- Property-like UTF-8/ASCII round trips through real addon encode + secure decode.
local nameTests={"Short","First Last","Имя Фамилия",string.rep("Я",25),string.rep("a",64)}
math.randomseed(1945)
for i=1,80 do
    local name=""
    for j=1,math.random(1,64) do name=name..string.char(math.random(65,90)) end
    nameTests[#nameTests+1]=name
end
for _,name in ipairs(nameTests) do
    S.Click.rows[1].name=false
    check(S.Click:Assign(1,name),"transport geometry roundtrip")
    S.UI.rows[1].shield:Hide()
    check(click(1)=="/targetexact "..name,"secure name roundtrip")
end


-- New 0.2 regression scenarios.
combat=false;entities={};event("PLAYER_ENTERING_WORLD")
check(cvars.nameplateMaxDistance=="1000000" and cvars.nameplatePlayerMaxDistance=="45","range request reads client clamp, does not claim a measured 60 yards")
entities.nameplate1=enemy("Far","Far","Player");entities.nameplate1.distance=36
entities.nameplate2=enemy("Near","Near","Player");entities.nameplate2.distance=7
entities.nameplate3=enemy("Unknown","Unknown","Player")
event("NAME_PLATE_UNIT_ADDED","nameplate1");event("NAME_PLATE_UNIT_ADDED","nameplate2");event("NAME_PLATE_UNIT_ADDED","nameplate3")
check(S.UI.rows[1].record.name=="Near Player","closest range band sorts first")
check(S.UI.rows[2].record.name=="Far Player","farther band sorts second")
check(S.UI.rows[3].record.name=="Unknown Player","unknown distance follows measured active players")
check(S.UI.rows[1].record.rangeLo==5 and S.UI.rows[1].record.rangeHi==10,"honest 5-10 yard band")
check(S.UI.rows[2].record.rangeLo==35 and S.UI.rows[2].record.rangeHi==40,"honest 35-40 yard band")
combat=true
entities.nameplate1.distance=3;S.Refresh()
check(S.UI.rows[1].record.name=="Far Player" and click(1)=="/targetexact Far Player","distance resort changes combat click destination")
entities.nameplate1.hp=secret;entities.nameplate1.maxHP=secret;S.Refresh()
check(S.UI.rows[1].record.hp==nil and S.UI.rows[1].record.hasHP,"secret retained for display but not calculations")
check(S.UI.rows[1].hpText.formatted and S.UI.rows[1].hpText.text=="2500 / 2500","secret HP forwarded to trusted formatting widget")
check(rawequal(S.UI.rows[1].bar.value,secret),"secret percent forwarded directly to status bar")
entities.nameplate1=nil;event("NAME_PLATE_UNIT_REMOVED","nameplate1")
local stale=S.TestHooks.state.byId["name:Far Player"]
check(S.TestHooks.state.list[3]==stale and stale.name=="Far Player" and not stale.active,"lost enemy remains below all active players in the retained observation model")
check(not S.UI.rows[3].record,"combat presentation omits the retained inactive row")
check(stale.unit==nil and stale.remaining==60,"no live token on stale snapshot; starts at sixty seconds")
check(click(3)==nil and S.Click.rows[3].meta.tip.padx==0,"inactive row cannot target a vanished rogue")
check(rawequal(stale.displayHP,secret),"last health retained as display-only snapshot")
now=now+59.9;S.Refresh()
check(S.TestHooks.state.staleCount==1,"not prematurely expired at 59.9 seconds")
now=now+0.11;S.Refresh()
check(S.TestHooks.state.staleCount==0,"expired after sixty seconds")
entities.nameplate1=enemy("Far","Far","Player");entities.nameplate1.distance=3
event("NAME_PLATE_UNIT_ADDED","nameplate1")
check(S.UI.rows[1].record.active and click(1)=="/targetexact Far Player","returning enemy active and clickable again")
entities.nameplate1.guid=secret;S.Refresh()
check(#S.TestHooks.state.list==3,"secret GUID does not duplicate a known name")
entities.nameplate1.rangeSecret=true;S.Refresh()
check(S.UI.rows[1].record.name=="Near Player","secret range yields unknown instead of invented distance")
entities.nameplate1.rangeSecret=false;entities.nameplate1.rangeUnavailable=true;S.Refresh()
check(S.Range.Get("nameplate1")==nil,"nil range probe results never become out-of-range")
entities.nameplate1.exactDistance=8.5
local lo,hi,exact=S.Range.Get("nameplate1")
check(lo==8.5 and hi==8.5 and exact,"validated exact API supported when available")
combat=false;entities={};event("PLAYER_ENTERING_WORLD")
local originalGetPlates=C_NamePlate.GetNamePlates
C_NamePlate.GetNamePlates=function() return {} end
entities.nameplate99=enemy("Scan","Auto","Found")
update(3)
check(S.TestHooks.state.activeCount==1,"automatic fallback scan detects unselected player without added event")
check(S.UI.rows[1].record.name=="Auto Found","fallback scan uses correct identity")
entities.nameplate200=enemy("Event","Event","Found")
event("NAME_PLATE_UNIT_ADDED","nameplate200")
check(S.TestHooks.state.activeCount==2,"event discovery is not capped to 100 tokens")
C_NamePlate.GetNamePlates=originalGetPlates
S.Command("plates restore")
check(cvars.nameplateMaxDistance=="45" and cvars.nameplatePlayerMaxDistance=="40","original distance settings restored")
check(cvars.nameplateCheckDistanceForTarget=="1","target exception restored with original settings")
S.Command("range 60")
check(cvars.nameplateMaxDistance=="60" and cvars.nameplatePlayerMaxDistance=="45","request and readback after restoration")
event("ADDON_ACTION_BLOCKED","Gankmark","C_Item.IsItemInRange()")
check(S.Range.disabled and not S.Click.failed,"range API rejection does not disable working combat clicks")
S.Range.disabled=false
entities={};event("PLAYER_ENTERING_WORLD")
entities.nameplate1=enemy("REAL","Actual","Enemy");event("NAME_PLATE_UNIT_ADDED","nameplate1")

-- 0.3: MAX, retention, transitions, watchlist, filtering, UI and click safety.
combat=false; entities={}; event("PLAYER_ENTERING_WORLD")
S.Command("range 1000")
check(S.db.range==1000 and cvars.nameplateMaxDistance=="1000","custom request no longer capped at 60")
S.Command("range max")
check(S.db.rangeMode=="max" and cvars.nameplateMaxDistance=="1000000","MAX sends high client request")
check(S.Detection.status.nameplatePlayerMaxDistance.stored=="45","MAX diagnostic keeps honest clamped readback")
local oldSetter=C_CVar.SetCVar
C_CVar.SetCVar=function(k,v)
    if k=="nameplateMaxDistance" and tonumber(v)>500 then return false end
    return oldSetter(k,v)
end
cvars.nameplateMaxDistance="45"
S.Detection.Configure()
check(cvars.nameplateMaxDistance=="500","rejected MAX request falls back to highest accepted candidate")
C_CVar.SetCVar=oldSetter
S.Command("range max")
local migrated=S.Settings({schema=2,width=340,range=60,sound=false,watchlist={["Old Enemy"]=true,["Bad\nName"]=true,["Not Watched"]=false}})
check(migrated.width==340 and migrated.rangeMode=="max" and migrated.retention==60,"0.2 migration retains chosen width and upgrades range and memory")
check(migrated.watchlist["Old Enemy"] and not migrated.watchlist["Bad\nName"],"watchlist sanitizes persisted names")
check(S.Settings({profile="bad",range=math.huge,retention=0/0}).profile=="all","invalid new settings repaired")

entities.nameplate1=enemy("A","Ближний","Разбойник"); entities.nameplate1.distance=7;entities.nameplate1.className="Разбойник";entities.nameplate1.class="ROGUE"
entities.nameplate2=enemy("B","Дальний","Маг"); entities.nameplate2.distance=36
S.Detection.Discover(); S.Refresh()
check(S.UI.rows[1].record.name=="Ближний Разбойник","initial nearest-first order")
S.UI.root.mouseOver=true; S.UI.rows[1].hit.mouseOver=true;S.UI.rows[1].hit.scripts.OnEnter()
entities.nameplate2.distance=3; S.Refresh()
check(S.UI.rows[1].record.name=="Ближний Разбойник" and click(1)=="/targetexact Ближний Разбойник","hover keeps label and click mapped to original player despite sort")
check(click(2)=="/targetexact Дальний Маг","other visible rows never duplicate the pinned identity after a resort")
S.UI:Page(1);S.UI:Page(-1)
check(S.UI.page==1 and click(1)=="/targetexact Ближний Разбойник","wheel at page boundary never silently switches the pinned player")
S.UI.rows[1].hit.scripts.OnEnter()
entities.nameplate1.guid="REPLACEMENT";S.Refresh()
check(not S.UI.rows[1].record and not S.UI.hoverTooltip and click(1)==nil,"same display name with a different GUID cannot inherit a hovered target")
entities.nameplate1.guid="A";S.Refresh()
check(click(1)=="/targetexact Ближний Разбойник","return of the pinned GUID restores the correct target")
entities.nameplate1=nil;event("NAME_PLATE_UNIT_REMOVED","nameplate1")
check(not S.UI.rows[1].record.active and click(1)==nil,"hovered departed row is inactive, not rebound")
S.UI.rows[1].hit.mouseOver=false;S.UI.rows[1].shield.mouseOver=true
now=now+60.01; S.Refresh()
check(S.UI.rows[1].record==nil and click(1)==nil,"expired frozen slot remains blank and nonclickable")
check(click(2)=="/targetexact Дальний Маг","expired slot stays shielded without hiding the remaining player")
S.UI.rows[1].shield.mouseOver=false;S.UI.root.mouseOver=false; S.Refresh()
check(S.UI.rows[1].record.name=="Дальний Маг" and click(1)=="/targetexact Дальний Маг","leaving window resumes nearest-first mapping")
S.UI.rows[1].hit.scripts.PostClick(S.UI.rows[1].hit,"RightButton",false)
check(S.db.watchlist["Дальний Маг"],"right click toggles persistent danger mark")
check(click(1)=="/targetexact Дальний Маг","danger mark does not corrupt left-click target")
check(S.Settings(S.db).watchlist["Дальний Маг"],"danger mark survives saved settings reload")
S.Command("find ДАЛЬНИЙ")
check(S.UI.rows[1].record.name=="Дальний Маг","Cyrillic case-insensitive name search")
S.Command("find mage")
check(S.UI.rows[1].record.name=="Дальний Маг","class token search")
S.Command("find Разбойник")
check(S.UI.rows[1].record==nil and click(1)==nil,"filter excludes unmatched records and targeting")
S.Command("find")
check(S.UI.rows[1].record~=nil,"clearing filter restores records")

S.Features.journal={};S.Features.cooldown={}
local source=entities.nameplate2
source.targetsMe=true; now=now+2; local soundBefore=soundCount;S.Refresh()
check(S.Panels.bannerTitle.text=="ЦЕЛЯТСЯ В ТЕБЯ" and soundCount==soundBefore+1,"target-you transition triggers dedicated visible and audible warning")
check(S.Features.journal[1].kind=="target","target-you recorded in journal")
check(S.Features.journal[1].displayHP==nil and S.Features.journal[1].unit==nil,"journal contains no secret health or handles")
source.targetsMe=false; S.Refresh();now=now+4.1; S.Refresh()
entities.nameplate2=nil;event("NAME_PLATE_UNIT_REMOVED","nameplate2")
now=now+2;entities.nameplate2=source;event("NAME_PLATE_UNIT_ADDED","nameplate2")
check(S.Panels.bannerTitle.text=="ПРОТИВНИК ВЕРНУЛСЯ","return after meaningful disappearance has dedicated banner")
check(S.Features.journal[1].kind=="return","return event in session journal")
check(S.TestHooks.state.byId["name:Дальний Маг"].lostAt==nil,"return resets disappearance timer")
entities.nameplate2=nil;event("NAME_PLATE_UNIT_REMOVED","nameplate2")
check(S.TestHooks.state.byId["name:Дальний Маг"].remaining==60,"second disappearance starts a fresh sixty-second timer")
entities.nameplate2=source;event("NAME_PLATE_UNIT_ADDED","nameplate2")
S.Command("profile danger");now=now+5; soundBefore=soundCount
entities.nameplate3=enemy("C","Ordinary","Player");event("NAME_PLATE_UNIT_ADDED","nameplate3")
check(soundCount==soundBefore,"danger-only profile suppresses ordinary encounter audio")
now=now+2;entities.nameplate3.targetsMe=true;S.Refresh()
check(soundCount==soundBefore+1,"danger-only still warns about opponent targeting you")
S.Command("profile silent");now=now+5;soundBefore=soundCount
entities.nameplate4=enemy("D","Quiet","Player");event("NAME_PLATE_UNIT_ADDED","nameplate4")
check(soundCount==soundBefore and not S.Panels.banner:IsShown(),"silent profile suppresses audio and banner")
check(S.TestHooks.state.activeCount==3,"silent profile still detects all players")
S.Command("profile all")

local r={rangeLo=5,rangeHi=10};local previous={active=true,rangeLo=20,rangeHi=25,motionAnchor={lo=20,hi=25,at=now-1}}
S.Model.Movement(r,previous,now)
check(r.motion=="in","nonoverlapping nearer interval shows approaching")
r={rangeLo=30,rangeHi=35};S.Model.Movement(r,previous,now)
check(r.motion=="out","nonoverlapping farther interval shows receding")
r={rangeLo=15,rangeHi=30};S.Model.Movement(r,previous,now)
check(r.motion==nil,"overlapping intervals do not invent direction")
r={};S.Model.Movement(r,previous,now)
check(r.motion==nil,"unknown range has no movement claim")
r={rangeLo=10.5,rangeHi=10.5,rangeExact=true};previous={active=true,motionAnchor={lo=10,hi=10,exact=true,at=now-1}}
S.Model.Movement(r,previous,now)
check(r.motion==nil,"small exact-distance noise does not show false movement")

S.Command("settings")
check(S.Panels.settings:IsShown(),"graphical settings open")
check(S.defaults.warnKnownKillers==true and S.Panels.warnKnownKillers:GetChecked(),"known killer reminders default on and are visible in settings")
check(S.Settings({warnKnownKillers=false}).warnKnownKillers==false and S.Settings({warnKnownKillers="false"}).warnKnownKillers==true,"explicit disabled reminder persists while invalid setting uses the default")
local reminderNotes,reminderWatch=S.db.notes,S.db.watchlist
S.Panels.warnKnownKillers.scripts.OnClick()
check(not S.db.warnKnownKillers and not S.Panels.warnKnownKillers:GetChecked() and S.db.notes==reminderNotes and S.db.watchlist==reminderWatch,"reminder checkbox disables warnings without altering notes or manual list")
S.Panels.warnKnownKillers.scripts.OnClick()
check(S.db.warnKnownKillers and S.Panels.warnKnownKillers:GetChecked(),"reminder checkbox restores warning preference and checked state")
S.Panels.search.text="Quiet";S.Panels.search.scripts.OnTextChanged(S.Panels.search,true)
check(S.UI.rows[1].record.name=="Quiet Player","graphical search field changes list")
S.Command("find")
combat=true;event("PLAYER_REGEN_DISABLED")
local oldHeight=S.UI.root.h
S.Command("compact"); S.Command("rows 8")
check(S.db.compact==false and S.db.rows==6 and S.pendingLayout.compact and S.pendingLayout.rows==8,"combat layout changes queued without touching protected geometry")
check(S.UI.root.h==oldHeight and click(1)~=nil,"queued settings preserve active combat target controls")
S.Command("archive"); check(S.Panels.logWindow:IsShown(),"unprotected archive opens during combat")
S.Panels:ShowJournal(true); check(S.Panels.logText.text:find("Дальний Маг",1,true),"saved danger archive view works")
combat=false;event("PLAYER_REGEN_ENABLED");update(3)
check(S.db.compact and S.db.rows==8 and S.UI.root.h==S.UI.TOP+S.UI.visibleSlots*S.UI.COMPACT_ROW+S.UI.BOTTOM,"queued compact layout applied after combat")
check(S.Click.built==8 and click(1)~=nil,"extra target buttons built without changing secure transport")
S.Command("compact");S.Command("rows 6")
check(S.UI.root.h==S.UI.TOP+S.UI.visibleSlots*S.UI.ROW+S.UI.BOTTOM,"full layout restored")
for n=1,230 do S.Features.Log("new",{name="Entry "..n}) end
check(#S.Features.journal==200 and S.Features.journal[1].name=="Entry 230","journal bounded to most recent 200 events")
S.Command("archive")
check(S.Panels.logText.h>=6000,"journal scroll child grows to expose all retained entries")
S.Command("retention 60")
check(S.db.retention==60,"retention setting accepts requested minute")

entities={};event("PLAYER_ENTERING_WORLD")
entities.nameplate1=enemy("REAL","Actual","Enemy");event("NAME_PLATE_UNIT_ADDED","nameplate1")

-- 0.4: known-GUID recovery, source honesty, auto-fit and native class atlases.
combat=false;entities={};event("PLAYER_ENTERING_WORLD")
S.Command("find");S.Command("rows 6")
if S.db.compact then S.Command("compact") end
if not S.db.autoHeight then S.Command("autoheight") end
S.UI.root.mouseOver=false;S.Refresh()
check(S.UI.visibleSlots==1 and S.UI.root.h==S.UI.TOP+S.UI.ROW+S.UI.BOTTOM,"empty window auto-fits to one informative row")
check(not S.UI.rows[2].hit:IsVisible(),"unused out-of-combat target buttons are hidden, not invisible click traps")
check(S.UI.version.text==S.VERSION,"version visible in header")
entities.target=enemy("FarKnown","Дальний","Игрок");entities.target.exactDistance=130
S.Refresh()
check(S.TestHooks.state.activeCount==1 and S.UI.rows[1].record.source=="target","far target-only source identified explicitly")
check(S.UI.rows[1].record.source=="target" and S.UI.rows[1].info.text~="", "row retains source metadata and shows encounter context")
check(S.UI.rows[1].nativeIcon and S.UI.rows[1].icon.atlas=="classicon-mage","native atlas selected by class name without hardcoded sprite coordinates")
entities.nameplate1=entities.target;S.Detection.Discover();S.Refresh()
check(S.UI.rows[1].record.source=="plate" and S.UI.rows[1].record.sources.target,"duplicates preserve all sources and prefer independent plate source")
entities.nameplate1=nil;event("NAME_PLATE_UNIT_REMOVED","nameplate1")
local remembered=entities.target
entities.retained1=remembered;entities.target=nil
UnitTokenFromGUID=function(guid) if guid=="FarKnown" then return "retained1" end end
now=now+0.6;S.Refresh()
check(S.TestHooks.state.activeCount==1 and S.UI.rows[1].record.name=="Дальний Игрок","known far player remains live if client exposes a replacement token")
check(S.UI.rows[1].record.source=="client","resolved token honestly labelled client data")
UnitTokenFromGUID=function() return secret end
now=now+0.6;S.Refresh()
check(S.TestHooks.state.activeCount==0 and S.TestHooks.state.staleCount==1,"secret resolver result is not treated as an accessible unit")
check(S.UI.rows[1].state.text=="НЕТ ДАННЫХ 60с" and click(1)==nil,"lost API access labelled no data and nonclickable for sixty seconds")
now=now+59.9;S.Refresh();check(S.TestHooks.state.staleCount==1,"far-player memory survives until sixty seconds")
now=now+0.11;S.Refresh();check(S.TestHooks.state.staleCount==0,"far-player memory expires at sixty seconds")
entities.retained1=nil;entities.unexposedFar=enemy("Never","Unexposed","Player")
UnitTokenFromGUID=nil;S.Refresh()
check(S.TestHooks.state.activeCount==0,"visible model without a unit token is not invented as an addon detection")
entities.unexposedFar=nil

entities.target=enemy("Mismatch","Wrong","Identity")
S.Detection.Recover({old={guid="OtherGUID"}})
check(next(S.Detection.recovered)==nil,"missing resolver makes no fabricated recovery")
UnitTokenFromGUID=function() return "target" end
S.Detection.Recover({old={guid="OtherGUID"}})
check(next(S.Detection.recovered)==nil,"reused target token with different GUID rejected")
UnitTokenFromGUID=nil
S.Refresh()
local savedAtlas=C_Texture.GetAtlasInfo
C_Texture.GetAtlasInfo=function() return nil end
S.UI.rows[1].iconInitialized=false;S.Refresh()
check(not S.UI.rows[1].nativeIcon and S.UI.rows[1].classFallback.text=="МА","unavailable atlas uses readable class badge instead of wrong art")
C_Texture.GetAtlasInfo=savedAtlas;S.UI.rows[1].iconInitialized=false;S.Refresh()
entities.nameplate2=enemy("Second","Second","Enemy");S.Detection.Discover();S.Refresh()
check(S.UI.visibleSlots==2 and S.UI.root.h==S.UI.TOP+2*S.UI.ROW+S.UI.BOTTOM,"window grows to two occupied rows")
local anchor=S.UI.root.points.TOPLEFT
entities.nameplate3=enemy("Third","Third","Enemy");S.Detection.Discover();S.Refresh()
check(S.UI.root.points.TOPLEFT==anchor,"auto-fit preserves title bar position")
S.UI.root.mouseOver=true;S.UI:HoldRows()
entities.nameplate4=enemy("Fourth","Fourth","Enemy");S.Detection.Discover();S.Refresh()
check(S.UI.visibleSlots==3,"auto-height does not move footer under hovering cursor")
S.UI.headerArea.mouseOver=true;S.Refresh()
check(S.UI.visibleSlots==4 and not S.UI.frozen and click(4)=="/targetexact Fourth Enemy","heading hover permits safe growth without freezing any row")
S.UI.headerArea.mouseOver=false;S.UI.root.mouseOver=false;S.Refresh()
check(S.UI.visibleSlots==4,"auto-fit remains current when cursor leaves")
combat=true;event("PLAYER_REGEN_DISABLED")
check(S.UI.root.h==S.UI.TOP+3*S.UI.COMPACT_ROW+S.UI.BOTTOM and S.UI.rows[3].hit:IsVisible() and not S.UI.rows[4].hit:IsVisible(),"secure state reserves all combat slots without insecure protected mutation")
entities.nameplate5=enemy("Fifth","Fifth","Enemy");event("NAME_PLATE_UNIT_ADDED","nameplate5")
S.UI:Page(1)
check(click(2)=="/targetexact Fifth Enemy","new player on overflow page can be targeted in combat")
S.Command("diagnose")
check(S.Panels.diagnosisWindow:IsShown() and S.Panels.diagnosisText.text:find("Gankmark "..S.VERSION,1,true),"copyable diagnosis opens in combat with visible version")
check(S.Panels.diagnosisText.text:find("Пластина",1,true),"diagnosis lists actual record sources")
combat=false;event("PLAYER_REGEN_ENABLED")
check(S.UI.visibleSlots==5 and S.UI.root.h==S.UI.TOP+5*S.UI.ROW+S.UI.BOTTOM,"window fits occupied rows again after combat")
S.Command("autoheight")
check(S.UI.visibleSlots==6,"fixed-height preference retains capacity")
S.Command("autoheight");S.Command("opacity 80")
check(S.db.opacity==0.8 and S.Settings(S.db).opacity==0.8,"background opacity preference persists")
local migrated04=S.Settings({schema=3,x=-370,y=170,width=380,rows=6})
check(migrated04.anchorMode=="topleft" and migrated04.x==-560 and migrated04.y==376,"old centered window migrates to same top-left corner")
check(S.Settings(migrated04).x==migrated04.x,"anchor migration is not repeated on reload")
local nativeDriverReady=S.UI.driverReady;S.UI.driverReady=false;S.UI:Layout()
check(S.UI.visibleSlots==6,"unavailable state driver falls back to fixed capacity preserving combat clicks")
S.UI.driverReady=nativeDriverReady;S.UI:Layout()
entities={};event("PLAYER_ENTERING_WORLD")
entities.nameplate1=enemy("REAL","Actual","Enemy");event("NAME_PLATE_UNIT_ADDED","nameplate1")

-- 0.4.1: live diagnosis, copy pause, range evidence and compatible-token merge.
combat=false;entities={};event("PLAYER_ENTERING_WORLD")
entities.nameplate42=enemy("Diag","Диагностика","Игрок");entities.nameplate42.distance=7
S.Command("diagnose")
check(S.TestHooks.state.activeCount==1,"manual diagnosis refresh discovers already-existing plates before capturing model")
check(S.Panels.diagnosisText.text:find("5-10",1,true) and S.Panels.diagnosisText.text:find("nameplate42",1,true),"diagnosis records actual unit token and range from current model")
check(S.Panels.diagnosisText.text:find("предмет #",1,true) and S.Panels.diagnosisText.text:find("Снимок:",1,true),"range probe evidence and snapshot timestamp included")
entities.nameplate42.distance=3;now=now+0.61;S.Refresh()
check(S.Panels.diagnosisText.text:find("<=5 ярд",1,true),"visible diagnostic range follows live table automatically")
S.Panels.diagnosisText.scripts.OnEditFocusGained()
local copySnapshot=S.Panels.diagnosisText.text
entities.nameplate42.distance=23;now=now+1.2;S.Refresh()
check(S.Panels.diagnosisText.text==copySnapshot,"focusing report pauses auto-update to preserve selected text")
check(S.Panels.diagnosisInfo.text:find("ПАУЗА",1,true) and S.Panels.diagnosisInfo.text:find("1.2",1,true),"paused report displays increasing snapshot age")
check(S.UI.rows[1].record.rangeLo==20 and S.UI.rows[1].record.rangeHi==25,"pausing diagnosis does not pause live detection")
S.Panels:ShowDiagnosis()
check(S.Panels.diagnosisText.text:find("20-25",1,true) and S.Panels.diagnosisPaused,"manual refresh updates one snapshot while preserving pause mode")
S.Panels.diagnosisPause.scripts.OnClick()
check(not S.Panels.diagnosisPaused and S.Panels.diagnosisInfo.text:find("АВТО",1,true),"resume restores auto updates")
S.Panels.diagnosisWindow:Hide();copySnapshot=S.Panels.diagnosisText.text
entities.nameplate42.distance=36;now=now+0.6;S.Refresh()
check(S.Panels.diagnosisText.text==copySnapshot,"closed diagnostic window does not rebuild reports")

local a={unit="target",rangeLo=40,rangeHi=100,rangeEvidence={lower="target lower",upper="target upper"}}
local b={unit="nameplate1",rangeLo=0,rangeHi=50,rangeEvidence={upper="plate upper"}}
S.Model.MergeRange(a,b)
check(a.rangeLo==40 and a.rangeHi==50 and a.rangeEvidence.upper=="plate upper","compatible alias estimates intersect using stronger upper bound")
a={unit="target",rangeLo=100,rangeHi=math.huge};b={unit="nameplate1",rangeLo=0,rangeHi=5}
S.Model.MergeRange(a,b)
check(a.rangeLo==nil and a.rangeConflict and a.rangeEvidence.status=="conflict","contradictory target and plate estimates produce unknown range")
S.Model.MergeRange(a,{rangeLo=20,rangeHi=25})
check(a.rangeLo==nil,"later aliases cannot erase a detected contradiction")
a={rangeLo=0,rangeHi=5};S.Model.MergeRange(a,{rangeLo=5,rangeHi=5,rangeExact=true})
check(a.rangeLo==5 and a.rangeExact,"exact distance at inclusive upper bound retained")
a={rangeLo=5,rangeHi=10};S.Model.MergeRange(a,{rangeLo=5,rangeHi=5,rangeExact=true})
check(a.rangeLo==nil,"exact distance at exclusive lower bound is contradictory")

local savedSpellBook,savedSpell,savedEnum=C_SpellBook,C_Spell,Enum
Enum={SpellBookSpellBank={Player=0}}
C_SpellBook={GetNumSpellBookSkillLines=function() return 3 end,
 GetSpellBookSkillLineInfo=function(i)
    if i==1 then return {offSpecID=0,itemIndexOffset=0,numSpellBookItems=5} end
    if i==2 then return {offSpecID=23,itemIndexOffset=5,numSpellBookItems=1} end
    return {offSpecID=0,shouldHide=true,itemIndexOffset=6,numSpellBookItems=1}
 end,
 GetSpellBookItemInfo=function(index) return {spellID=122+index} end}
local spellCalls=0
C_Spell={IsSpellHarmful=function() return true end,IsSpellPassive=function(id) return id==127 end,
 GetSpellInfo=function(id) return {minRange=id==126 and 8 or 0,maxRange=id==125 and 100 or 40} end,
 IsSpellInRange=function(id) spellCalls=spellCalls+1;if id==124 then return true end end}
S.Range.Rebuild()
check(#S.Range.spells==3,"active spellbook lines with offSpecID zero included; hidden offspec passive and min-range spells excluded")
entities.nameplate42.rangeUnavailable=true
local lo,hi,exact,proof=S.Range.Get("nameplate42")
check(lo==0 and hi==40 and proof.upper:find("#124",1,true),"alternative spell at same range used when first returns unknown")
entities.nameplate42.hostile=false;spellCalls=0
lo,hi,exact,proof=S.Range.Get("nameplate42")
check(lo==nil and proof.status=="unattackable" and spellCalls==0,"harmful probes skipped for non-attackable enemy-faction units")
entities.nameplate42.hostile=true;entities.nameplate42.rangeUnavailable=false;entities.nameplate42.distance=3
S.Range.spells={{100,125}};C_Spell.IsSpellInRange=function() return false end
lo,hi,exact,proof=S.Range.Get("nameplate42")
check(lo==nil and proof.status=="conflict" and proof.lower:find("#125",1,true),"conflicting long spell and near item checks retain diagnostic evidence without a fake distance")
C_SpellBook,C_Spell,Enum=savedSpellBook,savedSpell,savedEnum;S.Range.Rebuild()
entities={};event("PLAYER_ENTERING_WORLD")
entities.nameplate1=enemy("REAL","Actual","Enemy");event("NAME_PLATE_UNIT_ADDED","nameplate1")

-- 0.4.2: tooltips share live snapshots, stay outside the list and respect other owners.
local function tipText() return table.concat(GameTooltip.lines or {},"\n") end
local function hoverRow(row,owner)
    S.UI.root.mouseOver=true;owner.mouseOver=true;owner.scripts.OnEnter()
end
local tipRow=S.UI.rows[1]
entities.nameplate1.distance=7;S.Refresh()
hoverRow(tipRow,tipRow.hit)
check(GameTooltip:GetOwner()==tipRow.hit and GameTooltip.anchor=="ANCHOR_NONE","active row owns manually anchored tooltip")
check(GameTooltip.points.TOPLEFT and GameTooltip.points.TOPLEFT.point=="TOPRIGHT","tooltip fits to the right of the whole window")
check(tipText():find("Дистанция: 5-10 ярд",1,true),"range interval has one unit label")
check(not tipText():find("(ярды)",1,true),"duplicate distance units removed")
local shownEnemy=entities.nameplate1
entities={};S.Refresh()
local lostAt=tipRow.record.lostAt
now=lostAt+6.2;S.Refresh()
check(tipText():find("Нет данных 6 с / удаление через 54 с",1,true),"tooltip becomes stale without leaving the row")
hoverRow(tipRow,tipRow.shield)
check(GameTooltip:GetOwner()==tipRow.shield,"inactive row uses actual hovered shield as owner")
tipRow.hit.scripts.OnLeave()
check(GameTooltip:IsShown(),"late leave from hit does not dismiss shield tooltip")
now=lostAt+12.2;S.Refresh()
check(tipText():find("удаление через 48 с",1,true) and tipRow.state.text:find("48с",1,true),"row and tooltip countdown advance together without re-entering")
check(tipText():find("HP и расстояние сохранены ранее",1,true) and #GameTooltip.lines<=13,"stale tooltip uses explicit cached-data description and bounded dossier context")
check(tipText():find("Игрок может быть ещё на экране",1,true),"stale state does not claim player left or entered stealth")
combat=true;event("PLAYER_REGEN_DISABLED");update(5)
check(not GameTooltip:IsShown() and not S.UI.hoverTooltip and math.ceil(S.TestHooks.state.byId["name:Actual Enemy"].remaining)==47,"combat closes the stale tooltip while its retained model countdown continues")
check(click(1)==nil,"stale hovered row remains untargetable")
combat=false;event("PLAYER_REGEN_ENABLED")
hoverRow(tipRow,tipRow.hit)
entities.nameplate1=shownEnemy;event("NAME_PLATE_UNIT_ADDED","nameplate1")
check(not tipText():find("удаление через",1,true) and tipText():find("ЛКМ: выбрать целью",1,true),"returning player changes tooltip to current live data")
check(click(1)=="/targetexact Actual Enemy","tooltip refresh leaves target payload intact")
entities.nameplate1.distance=3;S.Refresh()
check(tipText():find("Дистанция: <=5 ярд",1,true),"live distance updates on hover without duplicate units")
entities.nameplate1.rangeUnavailable=true;S.Refresh()
check(tipText():find("Дистанция: неизвестна",1,true),"unknown distance has no misleading yard label")
entities.nameplate1.rangeUnavailable=false

GameTooltip:SetOwner(S.UI.sound,"ANCHOR_TOP");GameTooltip:SetText("Другая подсказка");GameTooltip:Show();S.Refresh()
check(GameTooltip:IsShown() and tipText()=="Другая подсказка" and not S.UI.hoverTooltip,"refresh does not steal another tooltip owner's content")
tipRow.hit.scripts.OnLeave()
check(GameTooltip:IsShown(),"old row leave does not hide another owner's tooltip")
hoverRow(tipRow,tipRow.hit);tipRow.hit.mouseOver=false;S.Refresh()
check(not GameTooltip:IsShown() and not S.UI.hoverTooltip,"lost cursor closes tooltip even if leave event was missed")
hoverRow(tipRow,tipRow.hit);GameTooltip:Hide();S.Refresh()
check(not GameTooltip:IsShown() and not S.UI.hoverTooltip,"externally hidden tooltip is not reopened on every refresh")

local root=S.UI.root
root.left=800;hoverRow(tipRow,tipRow.hit)
check(GameTooltip.points.TOPRIGHT and GameTooltip.points.TOPRIGHT.point=="TOPLEFT","window near right edge puts tooltip on the left")
root.left=320;root.scale=1.5;GameTooltip.scale=1.5;S.UI:RefreshTooltip()
check(GameTooltip.points.TOPRIGHT and GameTooltip.points.TOPRIGHT.point=="TOPLEFT","side choice accounts for effective scales")
root.scale=1;GameTooltip.scale=1;UIParent.w=600;root.left=100;root.top=500;S.UI:RefreshTooltip()
check(GameTooltip.points.TOPLEFT and GameTooltip.points.TOPLEFT.point=="BOTTOMLEFT","narrow viewport uses space below without covering the list")
root.top=160;S.UI:RefreshTooltip()
check(GameTooltip.points.BOTTOMLEFT and GameTooltip.points.BOTTOMLEFT.point=="TOPLEFT","bottom edge falls back above the list")
root.left=nil;root.top=nil;UIParent.w=1200
S.UI:Layout()
check(not GameTooltip:IsShown() and not S.UI.hoverTooltip,"layout changes clear old tooltip position and identity")
S.Refresh();hoverRow(tipRow,tipRow.hit)
S.UI.root.scripts.OnMouseWheel(nil,-1)
check(not GameTooltip:IsShown() and not S.UI.hoverTooltip,"paging dismisses old row tooltip")
hoverRow(tipRow,tipRow.hit);S.Command("off")
check(not GameTooltip:IsShown() and not S.UI.hoverTooltip,"disabling addon dismisses tooltip")
S.Command("on");S.Refresh();hoverRow(tipRow,tipRow.hit)
entities={};S.Refresh();now=tipRow.record.lostAt+60.1;S.Refresh()
check(not GameTooltip:IsShown() and not S.UI.hoverTooltip and not tipRow.record,"expired remembered player leaves no floating tooltip")
tipRow.hit.mouseOver=false;tipRow.shield.mouseOver=false;root.mouseOver=false
event("PLAYER_ENTERING_WORLD")
entities.nameplate1=enemy("REAL","Actual","Enemy");event("NAME_PLATE_UNIT_ADDED","nameplate1")

-- 0.5: BG lifecycle, compact combat capacity, notes, persisted journal and event storms.
combat=false;entities={};S.UI.root.mouseOver=false;S.UI.frozen=nil
S.Command("preset balanced");S.Command("find");S.Command("profile danger");S.Command("sound on")
local instanceType="none"
IsInInstance=function() return instanceType~="none",instanceType end
GetRealZoneText=function() return "Тестовая зона" end
S.Command("bg on");event("PLAYER_ENTERING_WORLD")
entities.nameplate1=enemy("Home","Home","Enemy");event("NAME_PLATE_UNIT_ADDED","nameplate1")
local profileBefore,soundBefore=S.db.profile,S.db.sound
instanceType="pvp";event("PLAYER_ENTERING_WORLD")
check(S.Context.quiet and (not S.UI.root:IsShown() or S.UI:CollapseBounds(true)),"BG entry removes the window from the viewport without disabling detection")
check(S.db.enabled and S.db.profile==profileBefore and S.db.sound==soundBefore,"BG does not overwrite saved alert preferences")
local silentCount=soundCount
S.Alert(true,"TEST","No sound",5)
check(soundCount==silentCount,"even explicit alert test respects BG silence")
entities.nameplate2=enemy("BG","Battleground","Enemy");entities.nameplate2.targetsMe=true
event("NAME_PLATE_UNIT_ADDED","nameplate2")
check(S.TestHooks.state.activeCount==2 and soundCount==silentCount,"BG collects enemies silently")
check(not S.Panels.banner:IsShown() and click(1)==nil,"BG has neither banner nor hidden target click")
check(S.Features.journal[1].zone=="Тестовая зона","journal records public zone")
S.Command("bg off")
check(not S.Context.quiet and S.UI.root:IsShown(),"BG opt-out restores live list")
S.Command("bg on");instanceType="none";event("PLAYER_ENTERING_WORLD")
check(not S.Context.quiet and S.UI.root:IsShown() and S.db.profile==profileBefore,"leaving BG restores prior mode")
S.Command("off");instanceType="pvp";event("PLAYER_ENTERING_WORLD");instanceType="none";event("PLAYER_ENTERING_WORLD")
check(not S.db.enabled and (not S.UI.root:IsShown() or S.UI:CollapseBounds(true)),"BG cycle cannot re-enable user-disabled addon")
S.Command("on");S.Command("profile all");entities={};event("PLAYER_ENTERING_WORLD")
entities.nameplate1=enemy("Open","Open","Enemy");event("NAME_PLATE_UNIT_ADDED","nameplate1")
combat=true;event("PLAYER_REGEN_DISABLED");instanceType="pvp";S.Refresh()
check(S.Context.quiet and not S.Context.visibilityPending and S.UI.root:IsShown() and S.UI:CollapseBounds(true),"mid-combat quiet mode parks the supported window without a misleading deferred-hide status")
check(click(1)==nil,"deferred BG hide immediately blocks targeting")
silentCount=soundCount;S.Alert(true,"TEST","Silenced",5)
check(soundCount==silentCount,"mid-combat BG is immediately silent")
combat=false;event("PLAYER_REGEN_ENABLED")
check((not S.UI.root:IsShown() or S.UI:CollapseBounds(true)) and not S.Context.visibilityPending,"quiet BG stays out of the viewport after combat")
IsInInstance=function() return secret,secret end;S.Refresh()
check(S.Context.quiet,"unknown instance response does not accidentally unmute a quiet BG")
IsInInstance=function() return instanceType~="none",instanceType end
instanceType="none";event("PLAYER_ENTERING_WORLD")
check(S.UI.root:IsShown(),"BG exit restores visibility after deferred hide")

S.Command("snooze 5");local untilAt=S.Context.snoozeUntil
check(S.Context:Muted() and S.UI.root:IsShown() and click(1)~=nil,"snooze leaves detection and targeting usable")
silentCount=soundCount;S.Alert(true,"TEST","Muted",5)
check(soundCount==silentCount,"snooze suppresses even explicit sound test")
S.Command("profile danger");now=untilAt+0.1;S.Refresh()
check(not S.Context:Muted() and S.db.profile=="danger","snooze expiry retains user profile changes")
S.Command("snooze 5");S.Command("snooze 0")
check(not S.Context:Muted(),"manual snooze resume works")
S.Command("banners");S.Alert(false,"Test","No banner",5);S.Panels:Tick()
check(not S.Panels.banner:IsShown(),"banner preference independently suppresses visible alerts")
S.Command("banners");S.Command("channel SFX");S.Command("soundgap 7")
check(S.db.soundChannel=="SFX" and S.db.soundGap==7,"alert channel and sound interval editable")
S.Command("channel bad");S.Command("soundgap 999")
check(S.db.soundChannel=="SFX" and S.db.soundGap==15,"invalid channel rejected and sound gap bounded")
S.Command("soundgap 3");S.Command("profile all")

S.Command("note Open Enemy")
check(S.Panels.noteWindow:IsShown() and S.Panels.noteTarget=="Open Enemy","note editor opens for full name")
S.Panels.noteEdit:SetText("Напал у переправы")
S.Panels.noteSave.scripts.OnClick()
check(S.db.notes["Open Enemy"]=="Напал у переправы" and not S.Panels.noteWindow:IsShown(),"note saves and closes with explicit Save")
check(S.Settings(S.db).notes["Open Enemy"]=="Напал у переправы","note survives settings migration")
check(S.Features.SetNote("Open Enemy","  ") and not S.db.notes["Open Enemy"],"blank note removes old note")
S.Features.SetNote("Open Enemy","|cffff0000Test\nnext")
check(not S.db.notes["Open Enemy"]:find("[|%z\1-\9\11-\31\127]") and S.db.notes["Open Enemy"]:find("\n",1,true),"saved notes strip markup and dangerous control bytes while preserving paragraphs")
local unicodeNote=string.rep("Я",120).."x"
check(S.CleanText(unicodeNote,239)==string.rep("Я",119),"note truncation never splits UTF-8 character")
check(not S.Features.SetNote("[target=player]","bad") and not S.Click.Encode("Name; Other"),"macro conditional and alternative injection rejected")
S.Features.SetNote("Open Enemy","Переправа")
IsShiftKeyDown=function() return true end
S.UI.rows[1].hit.scripts.PostClick(nil,"RightButton",false)
check(S.Panels.noteTarget=="Open Enemy" and S.Panels.noteWindow:IsShown(),"shift right click edits note without changing target")
IsShiftKeyDown=nil;S.Panels.noteWindow:Hide()
check(click(1)=="/targetexact Open Enemy","notes preserve full target identity")

S.Features.ClearJournal()
for i=1,260 do S.Features.Log("new",{name="Saved "..i,className="Маг",level=60}) end
local saved=S.Settings(S.db)
check(#saved.journal==200 and saved.journal[1].name=="Saved 260","persisted journal bounded and ordered")
check(saved.journal[1].hp==nil and saved.journal[1].unit==nil and saved.journal[1].at==nil,"saved journal has neither health nor unit handles nor session clock")
S.Command("remember off");S.Command("remember confirm")
check(not S.db.rememberJournal and #S.db.journal==0 and #S.Features.journal==200,"disabling persistence retains current session but removes saved history")
S.Features.Log("new",{name="Unsaved Event"})
check(#S.db.journal==0,"subsequent events do not repopulate disabled saved journal")
S.Command("remember")
check(#S.db.journal==200 and S.db.journal[1].name=="Unsaved Event","re-enabling persistence includes session history")
S.Panels:ShowJournal(false);local journalSnapshot=S.Panels.logText.text
S.Panels.logText.scripts.OnEditFocusGained()
S.Features.Log("new",{name="During Copy"});S.Panels:RefreshJournal()
check(S.Panels.logText.text==journalSnapshot and S.Panels.journalPaused,"new events do not disrupt journal selection")
S.Panels:ShowJournal(false)
check(S.Panels.logText.text:find("During Copy",1,true),"journal refresh resumes with collected events")
S.Features.ClearJournal();S.Panels:RefreshJournal()
check(#S.db.journal==0 and #S.Features.journal==0,"clear removes persisted and current journal")
local badSaved=S.Settings({scale=0/0,combatRows=math.huge,notes={["Valid Name"]=12},journal={{name="N",kind="new",displayHP=secret,unit="target"}},soundChannel="bogus"})
check(badSaved.scale==1 and badSaved.combatRows==3 and badSaved.soundChannel=="Master","corrupt new numeric and enum settings repaired")
check(badSaved.notes["Valid Name"]==nil and badSaved.journal[1].displayHP==nil,"corrupt notes and extra journal fields discarded")

S.Command("preset balanced");entities={};event("PLAYER_ENTERING_WORLD")
for i=1,8 do entities["nameplate"..i]=enemy("Flow"..i,"Flow"..i,"Enemy");entities["nameplate"..i].distance=i*3 end
S.Detection.Discover();S.Refresh()
check(S.UI.visibleSlots==6 and S.UI:PageSize()==6,"balanced preset uses six outside-combat slots")
combat=true;event("PLAYER_REGEN_DISABLED")
check(S.UI:PageSize()==3 and S.UI.root.h==222,"balanced combat window occupies 222 UI units")
check(S.UI.rows[1].holder.h==S.UI.COMPACT_ROW-4 and S.UI.rows[3].holder.points.TOPLEFT.y==-(S.UI.TOP+2*S.UI.COMPACT_ROW),"secure compact combat geometry has matching row spacing")
for i=4,8 do check(not S.UI.rows[i].hit:IsVisible(),"unused combat slots are genuinely hidden "..i) end
for page=1,3 do
    S.UI.page=page;S.UI.skipFreeze=true;S.Refresh()
    for i=1,3 do
        local r=S.UI.rows[i].record
        if r then check(click(i)=="/targetexact "..r.name,"all overflow combat rows target their visible name") end
    end
end
S.Command("combatrows 5");S.Command("combatcompact");S.Command("scale 120")
check(S.db.combatRows==3 and S.pendingLayout.combatRows==5 and S.UI.root.scale==1,"new combat settings and scale defer until combat ends")
combat=false;event("PLAYER_REGEN_ENABLED");update(10)
check(S.db.combatRows==5 and not S.db.combatCompact and S.UI.root.scale==1.2,"queued combat preset and scale applied")
combat=true;event("PLAYER_REGEN_DISABLED")
check(S.UI:PageSize()==5 and S.UI.root.h==S.UI.TOP+5*S.UI.ROW+S.UI.BOTTOM,"next combat uses updated full-height capacity")
combat=false;event("PLAYER_REGEN_ENABLED");S.Command("preset balanced");S.Command("scale 100")
S.Command("settings");S.Panels:SelectTab("alerts")
check(S.Panels.tabs.alerts:IsShown() and not S.Panels.tabs.observe:IsShown(),"settings show one section at a time")
S.Command("tooltips");hoverRow(S.UI.rows[1],S.UI.rows[1].hit)
check(not S.UI.hoverTooltip,"tooltip preference suppresses row tooltip")
S.Command("tooltips");S.UI.root.mouseOver=false;S.UI.rows[1].hit.mouseOver=false;S.UI:HideTooltip()

local originalRefresh=S.Model.Refresh;local scanCount=0
S.Model.Refresh=function(...) scanCount=scanCount+1;return originalRefresh(...) end
S.Refresh();scanCount=0
for i=1,50 do eventFrame.scripts.OnEvent(eventFrame,"NAME_PLATE_UNIT_ADDED","nameplate"..i) end
check(scanCount==0,"plate event storm queues one scan instead of scanning per event")
eventFrame.scripts.OnUpdate(eventFrame,0.21)
check(scanCount==1,"batched events flush in one regular refresh")
S.Model.Refresh=originalRefresh
for i=1,100 do entities["nameplate"..i]=enemy("Load"..i,"Load"..i,"Enemy");entities["nameplate"..i].distance=i end
S.Detection.Discover();S.Refresh()
check(S.TestHooks.state.activeCount==100,"crowded scene retains every available player without artificial cap")
local t0=os.clock()
for i=1,50 do now=now+0.2;S.Refresh() end
print(string.format("LOAD: 100 players x 50 refreshes, %.3f s in simulated Lua API",os.clock()-t0))
check(S.TestHooks.state.activeCount==100 and #S.Features.journal<=200,"crowded scene retains complete live model and bounded journal")
S.Command("off");local plateQueries=0;local originalDiscover=S.Detection.Discover
S.Detection.Discover=function(...) plateQueries=plateQueries+1;return originalDiscover(...) end
update(10)
check(plateQueries==0,"disabled addon does not continue background plate enumeration")
S.Detection.Discover=originalDiscover;S.Command("on")
entities={};event("PLAYER_ENTERING_WORLD")
entities.nameplate1=enemy("REAL","Actual","Enemy");event("NAME_PLATE_UNIT_ADDED","nameplate1")


-- 0.6 integration: meaningfully persistent meetings and independent fieldbook.
do
    combat=false;paddingFailure=false;event("PLAYER_REGEN_ENABLED")
    entities={};event("PLAYER_ENTERING_WORLD");S.UI.preview=false;S.UI.root.mouseOver=false
    S.db.notes={};S.db.watchlist={};S.Memory.Clear();S.Features.cooldown={}
    entities.nameplate1=enemy("JOURNAL-A","Альфа","Игрок")
    event("NAME_PLATE_UNIT_ADDED","nameplate1")
    local first=S.Memory.Get("Альфа Игрок").firstSeen
    check(S.Memory.Get("Альфа Игрок").encounters==1,"first live observation creates one dossier")
    event("PLAYER_ENTERING_WORLD");event("PLAYER_ENTERING_WORLD")
    check(S.Memory.Get("Альфа Игрок").encounters==1 and S.Memory.Get("Альфа Игрок").firstSeen==first,"world-entry rescans do not invent encounters")
    entities.target=entities.nameplate1;S.Refresh()
    check(#S.Memory.People()==1 and #S.Memory.Timeline()==1,"duplicate source tokens produce one person and encounter")
    now=now+600;S.Refresh()
    check(S.Memory.Get("Альфа Игрок").encounters==1 and S.Memory.Get("Альфа Игрок").lastSeen==GetServerTime(),"continuous observation refreshes lastSeen without new meeting")
    local a=entities.nameplate1;entities={};S.Refresh();now=now+5;entities.nameplate1=a;S.Refresh()
    check(S.Memory.Get("Альфа Игрок").encounters==1,"brief source flicker stays one encounter")
    entities={};S.Refresh();now=now+121;entities.nameplate1=a;S.Refresh()
    check(S.Memory.Get("Альфа Игрок").encounters==2 and S.UI.rows[1].record.familiar,"real return connects memory to live familiar context")
    check(#S.Memory.Timeline()==2,"model lost-return noise does not flood encounter timeline")
    combat=true;event("PLAYER_REGEN_DISABLED")
    local beforeFrames=#frames
    S.Command("dossier Альфа Игрок")
    check(S.Book.root:IsShown() and S.Book.selected=="Альфа Игрок","dossier opens for exact full name in combat")
    check(S.Book.root.parent==UIParent and not S.Book.root.protected,"book is independent of protected live roster")
    local protectedAdded=false
    for i=beforeFrames+1,#frames do if frames[i].protected then protectedAdded=true end end
    check(not protectedAdded,"first fieldbook creation in combat creates no protected widgets")
    local b=enemy("JOURNAL-B","Бета","Игрок");entities.nameplate2=b;event("NAME_PLATE_UNIT_ADDED","nameplate2")
    check(S.Book.selected=="Альфа Игрок","arrival and resort do not change selected dossier")
    S.Book:EditNote();S.Panels.noteEdit:SetText("Несохранённая личная заметка")
    now=now+1;entities.nameplate2.targetsMe=true;S.Refresh()
    check(S.Panels.noteTarget=="Альфа Игрок" and S.Panels.noteEdit:GetText()=="Несохранённая личная заметка","background observations preserve note target and draft")
    S.Panels.noteSave.scripts.OnClick()
    check(S.db.notes["Альфа Игрок"]=="Несохранённая личная заметка" and not S.db.notes["Бета Игрок"],"note saves to selected identity after resort")
    -- Real relation data uses a compact index tooltip, with provenance available
    -- through Tags rather than silently discarded to meet the hover budget.
    S.Relations.Set("Бета Игрок","friend",true);S.Book:Open("Бета Игрок")
    local person
    for _,row in ipairs(S.Book.rows) do if row.record and row.record.name=="Бета Игрок" then person=row;break end end
    person.scripts.OnEnter()
    local personBody=table.concat(GameTooltip.lines or {},"\n",2)
    local _,personBreaks=personBody:gsub("\n","")
    check(GameTooltip.lines[1]=="Бета Игрок" and personBody:find("Маг",1,true) and personBody:find(S.Memory.Age(S.Memory.Get("Бета Игрок").lastSeen),1,true),"real fieldbook index hover retains exact identity class and saved observation age")
    check(S.NoteLength(personBody)<=550 and personBreaks+1<=8 and personBody:find("Приятель",1,true) and personBody:find("Выбирал тебя целью",1,true),"real manual and observed labels fit a bounded index hover")
    person.scripts.OnLeave();S.Book:OpenTags("Бета Игрок")
    local observed,evidenceRow
    for _,tag in ipairs(S.Relations.Tags("Бета Игрок")) do if tag.key=="targeted" then observed=tag end end
    for _,row in ipairs(S.Book.autoTagRows) do if observed and row.tooltipHeading==observed.label then evidenceRow=row;break end end
    check(observed and evidenceRow and observed.detail~="" and evidenceRow.tooltipBody:find(observed.detail,1,true),"Tags retains the complete actual observation explanation omitted from compact index hover")
    evidenceRow.scripts.OnEnter()
    check(S.Book.tagsName.text=="Бета Игрок" and GameTooltip:GetOwner()==evidenceRow and table.concat(GameTooltip.lines or {},"\n"):find(observed.detail,1,true),"full observation provenance is reachable from the exact person's Tags sheet during combat")
    evidenceRow.scripts.OnLeave();S.Book:CloseTags();S.Relations.Set("Бета Игрок","friend",false);S.Book:Open("Альфа Игрок")
    local eventsBefore=#S.Memory.Timeline()
    S.Features.SetNote("Альфа Игрок","Несохранённая личная заметка")
    check(#S.Memory.Timeline()==eventsBefore,"saving unchanged note does not manufacture an event")
    S.Book:Hide();S.UI.root.mouseOver=false;S.UI.frozen=nil;S.Refresh()
    local targetable=false
    for i=1,S.UI:PageSize() do if click(i)=="/targetexact Бета Игрок" then targetable=true end end
    check(targetable,"newly arrived enemy remains targetable after closing dossier")
    IsAltKeyDown=function() return true end
    local oldWatch=S.db.watchlist["Альфа Игрок"]
    S.UI.rows[1].hit.scripts.PostClick(S.UI.rows[1].hit,"RightButton",false)
    check(S.Book.root:IsShown() and S.Book.selected=="Альфа Игрок","Alt right click opens hovered identity dossier")
    check(S.db.watchlist["Альфа Игрок"]==oldWatch,"Alt right click does not toggle danger mark")
    IsAltKeyDown=nil;S.Book:Hide()
    S.Command("journal")
    check(S.Book.mode=="journal" and S.Book.root:IsShown(),"journal command opens encounter feed")
    local episode=S.Book.eventRows[1].item
    S.Book.eventRows[1].scripts.OnClick()
    check(S.Book.mode=="journal" and S.Book.expanded[episode.id] and S.Book.eventRows[2].item.kind=="raw","chronicle episode reveals its original evidence without leaving the reading page")
    S.Book.eventRows[1].openPerson.scripts.OnClick()
    check(S.Book.mode=="dossier" and S.Book.selected==episode.name,"episode dossier link opens its associated exact identity")
    S.Features.ToggleWatch({name="Альфа Игрок"});S.Command("watchlist")
    check(S.Book.watchedOnly and S.Book.rows[1].record.name=="Альфа Игрок" and not S.Book.rows[2]:IsShown(),"watch catalog filters to actual marked identities")
    local serial=S.Memory.db.serial;local peopleCount=#S.Memory.People()
    S.Command("booktest");S.Book.danger.scripts.OnClick();S.Book.editNote.scripts.OnClick()
    check(S.Book.demo and S.Book.subtitle.text:find("ВЫМЫШЛЕНЫ",1,true),"book demo explicitly labels synthetic data")
    check(S.Memory.db.serial==serial and #S.Memory.People()==peopleCount,"demo reading and disabled actions cannot write real memory")
    S.Book.demoExit.scripts.OnClick()
    check(not S.Book.demo,"demo exit returns to real archive")
    S.Command("remember off");S.Command("remember confirm")
    check(not S.db.rememberJournal and next(S.db.memory)==nil and #S.Memory.People()==peopleCount,"persistence off clears saved memory but retains session")
    S.Command("remember")
    check(S.db.memory==S.Memory.db and S.db.rememberJournal,"persistence on reconnects current session archive")
    S.Command("off");serial=S.Memory.db.serial
    entities.nameplate3=enemy("OFF","Не","Записывать");update(2)
    check(S.Memory.db.serial==serial and not S.Memory.Get("Не Записывать"),"disabled observation cannot record new meetings")
    entities.nameplate3=nil;S.Command("on")
    -- Slider refresh, drag and deferred geometry use the same command path.
    local c=S.Panels.widthControl;local previous=S.LayoutValue("width");local messageCount=#messages
    c:Sync(previous)
    check(#messages==messageCount,"programmatic slider sync issues no command")
    c.slider.scripts.OnMouseDown(c.slider,"LeftButton");c.slider:SetValue(410);S.Panels:Sync()
    check(c.value.text=="410 px" and S.LayoutValue("width")==previous,"drag previews number without committing or refresh snapping")
    c.slider.scripts.OnMouseUp(c.slider,"LeftButton")
    check(S.LayoutValue("width")==410 and S.db.width~=410,"slider release queues protected width during combat")
    messageCount=#messages;c:Commit()
    check(#messages==messageCount,"no-op slider release does not issue duplicate command")
    UIParent:SetSize(640,480);event("DISPLAY_SIZE_CHANGED")
    check(S.Book.root.scale*860<=640 and S.Book.root.scale*592<=480,"open fieldbook fits changed viewport during combat")
    check(S.Panels.settings.scale*604<=640 and S.Panels.settings.scale*552<=480,"existing settings rescale with viewport")
    UIParent:SetSize(1200,900);event("UI_SCALE_CHANGED")
    check(S.Book.root.scale==1,"fieldbook returns to full scale on larger viewport")
    combat=false;event("PLAYER_REGEN_ENABLED")
    check(S.db.width==410,"queued slider width applies after combat")
    S.Command("width 380")
    entities={};S.Refresh();S.Features.ClearJournal();now=now+1;S.Book:Tick()
    check(#S.Memory.Timeline()==0 and #S.Features.journal==0,"journal clear removes meaningful and technical events")
    check(S.db.watchlist["Альфа Игрок"] and S.db.notes["Альфа Игрок"],"clearing history preserves personal notes and marks")
    check(S.Memory.Get("Альфа Игрок").encounters==0,"saved annotation after clearing does not invent past observation")
    check(S.Book.identity.text~="Ворон Тихий","cleared real book cannot retain demo profile")
    S.Book:Hide();S.Panels.noteWindow:Hide()
    entities.nameplate1=enemy("REAL","Actual","Enemy");event("NAME_PLATE_UNIT_ADDED","nameplate1")
end

-- Insert before the final fail-closed scenario in tests/run.lua.
do
    combat=false;event("PLAYER_REGEN_ENABLED");S.UI.root.mouseOver=false;S.UI.frozen=nil
    entities={};event("PLAYER_ENTERING_WORLD")
    entities.nameplate1=enemy("FILTER-A","Filter","Alpha");entities.nameplate1.distance=8
    entities.nameplate2=enemy("FILTER-B","Filter","Beta");entities.nameplate2.distance=18
    S.Detection.Discover();S.Refresh()
    S.Features.SetFilter("Alpha")
    check(S.UI.clearFilter:IsShown() and not S.UI.rangeHeader:IsShown(),"active filter exposes clear control in subtitle band")
    check(S.UI.subtitle.text=="Показано 1 из 2","filtered subtitle counts matched and total available records")
    check(S.TestHooks.state.activeCount==2,"list filter never changes observation model")
    S.Features.SetFilter("No Matches")
    check(S.UI.rows[1].name.text=="Нет совпадений" and S.UI.rows[1].info.text:find("Сбросить",1,true),"empty filtered state directs to visible reset control")
    combat=true;event("PLAYER_REGEN_DISABLED")
    S.UI.clearFilter.scripts.OnClick()
    check(S.db.filter=="" and not S.UI.clearFilter:IsShown() and S.UI.rangeHeader:IsShown(),"clear works in combat and restores distance label")
    check(click(1)=="/targetexact Filter Alpha" and click(2)=="/targetexact Filter Beta","clearing filter preserves complete manual target payloads")
    S.Features.SetFilter("Beta");entities.nameplate2=nil;S.Refresh()
    check(S.UI.subtitle.text=="Показано 0 из 1" and not S.UI.collapsed and S.TestHooks.state.staleCount==1,"combat search counts available live players and does not collapse while the unfiltered source still has one")
    check(click(1)==nil,"filtered stale snapshot never becomes clickable")
    combat=false;event("PLAYER_REGEN_ENABLED")
    check(S.UI.subtitle.text=="Показано 1 из 2 / снимков 1","out-of-combat filtered cached observation is explicitly counted as a snapshot again")
    S.UI.clearFilter.scripts.OnClick()
    entities={};event("PLAYER_ENTERING_WORLD");entities.nameplate1=enemy("REAL","Actual","Enemy");event("NAME_PLATE_UNIT_ADDED","nameplate1")
end


-- 0.7: connect presence, rich notes, migration and copy to real model updates.
do
    combat=false;event("PLAYER_REGEN_ENABLED");S.UI.root.mouseOver=false;S.Features.SetFilter("")
    S.Book:Open("Actual Enemy")
    check(S.Book.presence.text:find("Есть свежие данные",1,true),"dossier presence follows actual live model")
    local record=entities.nameplate1
    entities={};S.Refresh();now=now+5;S.Refresh()
    check(S.Book.presence.text:find("5 с без данных",1,true),"dossier presence ages a cached observation without alleging departure")
    local person=S.Book.rows[1];person.scripts.OnEnter();local heldName=person.record.name
    now=now+2;S.Refresh()
    check(S.Book.presence.text:find("7 с без данных",1,true) and person.record.name==heldName,"presence countdown updates while hovered identities stay fixed")
    person.scripts.OnLeave();now=now+55;S.Refresh()
    check(S.Book.presence.text:find("Архив",1,true) and S.Memory.Get("Actual Enemy").encounters>0,"expired live row remains a historical dossier")
    entities.nameplate1=record;S.Refresh()
    S.Panels:ShowNote("Actual Enemy")
    local paragraph=string.rep("Я",200).."\n"..string.rep("Ю",199)
    S.Panels.noteEdit:SetText(paragraph)
    check(S.NoteLength(paragraph)==400 and S.Panels.noteCount.text:find("400",1,true),"editor count uses characters for a four-hundred-character Russian note")
    S.Panels.noteSave.scripts.OnClick()
    check(S.db.notes["Actual Enemy"]==paragraph and S.Settings(S.db).notes["Actual Enemy"]==paragraph,"full Unicode paragraphs survive editor save and settings reload")
    check(S.NoteLength(S.CleanNote(string.rep("😀",401)))==400,"four-byte Unicode notes truncate only at a complete character")
    check(S.CleanNote(secret)=="" and S.NoteLength(secret)==0,"note helpers reject secret values before examining their bytes")
    S.Panels:ShowNote("Actual Enemy");S.Panels.noteEdit:SetText("Черновик А")
    S.Panels:ShowNote("Second Draft");S.Panels.noteEdit:SetText("Черновик Б")
    S.Panels:ShowNote("Actual Enemy")
    check(S.Panels.noteEdit:GetText()=="Черновик А","switching dossier notes preserves separate session drafts")
    local watched=S.db.watchlist["Actual Enemy"]
    S.Panels.noteWatch.scripts.OnClick()
    check(S.db.watchlist["Actual Enemy"]==watched,"editor danger change is staged")
    S.Panels.noteCancel.scripts.OnClick()
    check(S.db.notes["Actual Enemy"]==paragraph and S.db.watchlist["Actual Enemy"]==watched,"discard restores saved note and mark without altering either")
    S.Book:Open("Actual Enemy");S.Book.copy.scripts.OnClick()
    local snapshot=S.Panels.copyText.text
    check(S.Panels.copyWindow:IsShown() and snapshot:find(paragraph,1,true),"copy dossier includes complete current note")
    S.Features.SetNote("Actual Enemy","");S.Refresh()
    check(S.Panels.copyText.text==snapshot,"copying freezes a snapshot against incoming updates")
    local exported=S.Memory.Export("Actual Enemy")
    check(not exported:find(paragraph,1,true),"new export cannot reveal text from a deleted note")
    for _,e in ipairs(S.Memory.Timeline("Actual Enemy")) do check(e.text==nil,"real timeline does not retain old note bodies") end
    S.Panels.copyWindow:Hide();S.Book:Hide();S.Panels.noteWindow:Hide()
end


-- 0.8: migrate the requested minute and exercise its exact expiry boundary.
do
    local old={schema=7,retention=40,notes={["Kept Person"]="Сохранить"},watchlist={["Kept Person"]=true},sound=false,width=460,rows=8,filter="Kept"}
    local upgraded=S.Settings(old)
    check(upgraded.retention==60 and upgraded.schema==11 and old.retention==40,"old forty-second setting migrates to a minute without mutating input")
    check(upgraded.notes["Kept Person"]=="Сохранить" and upgraded.watchlist["Kept Person"] and upgraded.filter=="Kept" and upgraded.width==460 and upgraded.rows==8 and not upgraded.sound,"minute migration preserves user's notes and layout choices")
    check(S.Settings({schema=7,retention=90}).retention==90 and S.Settings({schema=7,retention=30}).retention==30,"other explicit duration choices survive upgrade")
    check(S.Settings({schema=8,retention=40}).retention==40,"newly chosen non-default duration is respected")
    check(S.Settings({retention=0/0}).retention==60 and S.Settings({}).retention==60,"fresh and invalid settings use a sixty-second default")
    combat=false;event("PLAYER_REGEN_ENABLED");S.UI.root.mouseOver=false;S.UI.frozen=nil
    entities={};event("PLAYER_ENTERING_WORLD");S.Command("retention 60")
    entities.nameplate1=enemy("MINUTE","Minute","Player");event("NAME_PLATE_UNIT_ADDED","nameplate1")
    local observed=entities.nameplate1;entities={};S.Refresh()
    local lost=S.TestHooks.state.byId["name:Minute Player"].lostAt
    check(S.UI.rows[1].record.remaining==60 and click(1)==nil,"one minute starts immediately on data loss and snapshot cannot target")
    now=lost+59.999;S.Refresh()
    check(S.TestHooks.state.staleCount==1 and S.Memory.Presence("Minute Player").state=="stale","live list and dossier retain the snapshot until just before sixty seconds")
    now=lost+60;S.Refresh()
    check(S.TestHooks.state.staleCount==0 and S.Memory.Presence("Minute Player").state=="archive","live list and dossier expire at exactly sixty seconds")
    entities.nameplate1=observed;S.Refresh();entities={};S.Refresh()
    check(S.TestHooks.state.byId["name:Minute Player"].remaining==60,"another disappearance starts a fresh full minute")
    S.Panels:BuildSettings();S.Command("retention 90");S.Panels.retentionMinute.scripts.OnClick()
    check(S.db.retention==60 and S.Panels.retentionControl.value.text:find("60",1,true),"one-minute settings button applies and displays sixty seconds")
    local stats=S.Memory.StorageStats();S.Panels:UpdateArchiveStatus()
    check(S.Panels.archiveStatus.text:find(tostring(stats.people),1,true) and stats.unsavedActive==0,"archive settings summarize real stored identities without a false overflow warning")
    entities={};event("PLAYER_ENTERING_WORLD");entities.nameplate1=enemy("REAL","Actual","Enemy");event("NAME_PLATE_UNIT_ADDED","nameplate1")
end

-- Insert before final fail-closed scenario in tests/run.lua.
do
    combat=false;event("PLAYER_REGEN_ENABLED");S.UI.root.mouseOver=false;S.UI.frozen=nil
    S.Features.SetFilter("");S.Command("rows 3");S.Command("combatrows 3")
    S.db.watchlist={};entities={};event("PLAYER_ENTERING_WORLD")
    for i=1,7 do
        entities["nameplate"..i]=enemy("ROSTER"..i,"Roster"..i,"Enemy")
        entities["nameplate"..i].exactDistance=i*10
    end
    S.db.watchlist["Roster4 Enemy"]=true;entities.nameplate7.targetsMe=true
    S.Detection.Discover();S.UI.page=1;S.Refresh()
    check(S.UI.threat:IsShown() and not S.UI.threatFiltered:IsShown() and S.UI.hiddenThreatCount==2,"hidden active threats have one visible count control")
    check(S.UI.threatChoice.name=="Roster7 Enemy","target-you threat takes priority over a nearer marked enemy")
    check(S.UI.footer.text=="1/3   Выбрал тебя целью / Roster7 Enemy","first page identifies the hidden priority player and live reason without hovering")
    check(S.UI.rows[1].record.name=="Roster1 Enemy" and S.UI.rows[3].record.name=="Roster3 Enemy","threat affordance never reorders nearest-first roster")
    local priorClick=S.lastClick
    check(S.UI:JumpToThreat() and S.UI.page==3 and S.UI.rows[1].record.name=="Roster7 Enemy","manual threat jump opens correct nearest-sort page")
    check(S.lastClick==priorClick and entities.target==nil,"threat jump never selects or automatically clicks a target")
    S.db.watchlist["Roster4 Enemy"]=nil;S.Refresh()
    check(not S.UI.threat:IsShown() and not S.UI.threatFiltered:IsShown(),"already displayed threats need no jump affordance")
    S.UI:Page(-2);combat=true;event("PLAYER_REGEN_DISABLED")
    local combatHeight=S.UI.root.h
    S.UI.threat.scripts.OnClick()
    check(S.UI.page==3 and S.UI.root.h==combatHeight,"threat page jump works in combat without protected geometry changes")
    check(click(1)=="/targetexact Roster7 Enemy","threat target remains available only through subsequent manual row click")
    S.Features.SetFilter("Roster1")
    check(S.UI.clearFilter:IsShown() and S.UI.threatFiltered:IsShown() and not S.UI.threat:IsShown(),"filtered roster displays separate clear and threat controls")
    S.UI.threatFiltered.scripts.OnClick()
    check(S.db.filter=="" and S.UI.page==3,"threat jump clears only a filter hiding its exact chosen identity")
    S.Features.SetFilter("Enemy");S.UI.threatFiltered.scripts.OnClick()
    check(S.db.filter=="Enemy" and S.UI.page==3,"matching filter survives intentional threat navigation")
    S.Features.SetFilter("");S.db.watchlist["Roster4 Enemy"]=true;S.Refresh()
    local choice=S.UI.threatChoice
    check(choice.name=="Roster7 Enemy","fresh hidden choice captured before disappearance")
    entities.nameplate7=nil
    local pageBefore=S.UI.page
    check(not S.UI:JumpToThreat(choice) and S.UI.page==pageBefore,"vanished threat safely does not jump to a different eligible player")
    check(S.UI.threatChoice.name=="Roster4 Enemy" and S.UI.hiddenThreatCount==1,"fresh scan excludes stale threat despite retained snapshot")
    entities.nameplate7=enemy("ROSTER7","Roster7","Enemy");entities.nameplate7.exactDistance=70;entities.nameplate7.targetsMe=true
    S.Refresh();S.UI.threat.scripts.OnEnter()
    check(S.UI.threat.threatIdentity.name=="Roster7 Enemy","tooltip holds advertised identity while hovered")
    entities.nameplate7.guid="REPLACED7";S.Refresh()
    check(not S.UI:JumpToThreat(S.UI.threat.threatIdentity) and S.UI.page==1,"threat shortcut rejects a replacement GUID with the same displayed name")
    entities.nameplate7.guid="ROSTER7";S.Refresh()
    entities.nameplate7.exactDistance=42
    S.UI.threat.scripts.OnClick()
    check(S.UI.page==2,"click resolves latest sorted position rather than stale cached page")
    check(S.UI.rows[2].record.name=="Roster7 Enemy","latest chosen identity appears in its correct sorted row")
    S.UI.threat.scripts.OnLeave()
    combat=false;event("PLAYER_REGEN_ENABLED");S.Features.SetFilter("");S.Command("rows 6")
    S.db.watchlist={};entities={};event("PLAYER_ENTERING_WORLD")
    check(not S.UI.threat:IsShown() and not S.UI.threatFiltered:IsShown(),"empty roster leaves no stale threat shortcut")
    entities.nameplate1=enemy("REAL","Actual","Enemy");event("NAME_PLATE_UNIT_ADDED","nameplate1")
end

-- Two focused integration assertions, before final fail-closed scenario.
do
    combat=false;event("PLAYER_REGEN_ENABLED");S.UI.root.mouseOver=false;S.UI.frozen=nil
    S.Features.SetFilter("");S.Command("rows 3");S.db.watchlist={};entities={};event("PLAYER_ENTERING_WORLD")
    for i=1,7 do entities["nameplate"..i]=enemy("TIP"..i,"Tip"..i,"Enemy");entities["nameplate"..i].exactDistance=i*10 end
    entities.nameplate7.targetsMe=true;S.db.watchlist["Tip4 Enemy"]=true
    S.Detection.Discover();S.UI.page=1;S.Refresh();S.UI.threat.scripts.OnEnter()
    local targetReason=table.concat(GameTooltip.lines or {},"\n"):find("Выбрал тебя целью",1,true)
    S.UI.threat.scripts.OnLeave();entities.nameplate7.targetsMe=false;S.Refresh();S.UI.threat.scripts.OnEnter()
    local markedReason=table.concat(GameTooltip.lines or {},"\n"):find("В чёрном списке",1,true)
    check(targetReason and markedReason,"threat tooltip explains targeting or personal mark for the chosen identity")
    S.UI.threat.scripts.OnLeave();entities.nameplate7.targetsMe=true;S.Refresh();S.UI.threat.scripts.OnEnter()
    entities.nameplate7.targetsMe=false;S.Refresh()
    local changedTip=table.concat(GameTooltip.lines or {},"\n")
    check(not S.UI.footer.text:find("Tip",1,true),"expired pinned shortcut cannot advertise a replacement as its destination")
    local changed=changedTip:find("Переход недоступен",1,true) and not changedTip:find("Показать в списке:",1,true)
    entities.nameplate7=nil;S.Refresh()
    local vanishedTip=table.concat(GameTooltip.lines or {},"\n")
    check(changed and S.UI.threat.threatIdentity.name=="Tip7 Enemy" and vanishedTip:find("Переход недоступен",1,true) and not vanishedTip:find("Показать в списке:",1,true),"pinned threat tooltip becomes unavailable without advertising or substituting a vanished or no-longer-threatening player")
    S.UI.threat.scripts.OnLeave();S.db.watchlist={};entities={};event("PLAYER_ENTERING_WORLD");S.Command("rows 6")
    entities.nameplate1=enemy("REAL","Actual","Enemy");event("NAME_PLATE_UNIT_ADDED","nameplate1")
end

-- Insert before final fail-closed scenario in tests/run.lua.
do
    combat=false;event("PLAYER_REGEN_ENABLED");S.UI.root.mouseOver=false;S.UI.frozen=nil;S.Features.SetFilter("")
    entities={};event("PLAYER_ENTERING_WORLD");S.db.watchlist={}
    entities.nameplate1=enemy("REASON-A","Reason","Alpha");entities.nameplate1.exactDistance=30
    S.db.watchlist["Reason Alpha"]=true;event("NAME_PLATE_UNIT_ADDED","nameplate1")
    local originalBlacklist=S.Blacklist
    S.Blacklist=nil
    local row=S.UI.rows[1];S.UI.root.mouseOver=true;row.hit.mouseOver=true;row.hit.scripts.OnEnter()
    check(table.concat(GameTooltip.lines or {},"\n"):find("Чёрный список: ручная отметка",1,true),"marked row has honest manual reason when classifier is absent")
    S.Blacklist={Summary=function(name) return name=="Reason Alpha" and "Наблюдалось нападение" or "Другой игрок" end}
    S.UI:DrawTooltip(row)
    check(table.concat(GameTooltip.lines or {},"\n"):find("Чёрный список: Наблюдалось нападение",1,true),"marked row displays optional automatic blacklist explanation")
    S.Blacklist.Summary=function() return secret end;S.UI:DrawTooltip(row)
    check(table.concat(GameTooltip.lines or {},"\n"):find("Чёрный список: ручная отметка",1,true),"secret classifier output is neither formatted nor exposed")
    S.Blacklist.Summary=function() error("classifier unavailable") end;S.UI:DrawTooltip(row)
    check(table.concat(GameTooltip.lines or {},"\n"):find("Чёрный список: ручная отметка",1,true),"unavailable classifier keeps a readable marked row tooltip")
    S.Blacklist.Summary=function(name) return name=="Reason Alpha" and "Наблюдалось нападение" or "Другой игрок" end
    entities.nameplate2=enemy("REASON-B","Reason","Beta");entities.nameplate2.exactDistance=5
    event("NAME_PLATE_UNIT_ADDED","nameplate2")
    check(row.record.name=="Reason Alpha" and table.concat(GameTooltip.lines or {},"\n"):find("Наблюдалось нападение",1,true),"new nearer player cannot replace the hovered identity or its reason")
    S.Blacklist=originalBlacklist;S.UI.root.mouseOver=false;row.hit.mouseOver=false;S.UI:HideTooltip();S.db.watchlist={}
    entities={};event("PLAYER_ENTERING_WORLD");entities.nameplate1=enemy("REAL","Actual","Enemy");event("NAME_PLATE_UNIT_ADDED","nameplate1")
end

-- 0.9.1: preserve saved 0.9 evidence while the live source stays suspended.
do
    combat=false;event("PLAYER_REGEN_ENABLED");instanceType="none";S.Features.SetFilter("")
    S.db.watchlist["Attack Player"]=true
    S.db.blacklist["Attack Player"]={event="SPELL_DAMAGE",count=1,firstAt=GetServerTime(),lastAt=GetServerTime(),firstZone="Saved Zone",lastZone="Saved Zone"}
    S.Blacklist.Initialize();S.Command("blacklist")
    check(S.Book.watchedOnly and S.Book.peopleTitle.text=="ЧЁРНЫЙ СПИСОК","blacklist command retains explicit filtered book")
    S.Book:Open("Attack Player")
    check(S.Book.fullReason:find("Автоматически",1,true) and S.Book.reason.text:find("Чёрный список",1,true),"historical automatic reason remains visible in its own block while live source is suspended")
    S.Command("autoblacklist off")
    check(not S.db.autoBlacklist and S.db.blacklist["Attack Player"],"off retains prior evidence")
    S.Command("autoblacklist on")
    check(S.db.autoBlacklist and not S.Blacklist.registered and S.Blacklist.status=="suspended","on cannot re-enable unsafe startup probing")
    event("ADDON_ACTION_FORBIDDEN","Gankmark","Frame:RegisterEvent()")
    check(not S.Click.failed and S.blockedActions[1].operation=="Frame:RegisterEvent()","blocked registration is recorded without disabling targeting")
    event("ADDON_ACTION_BLOCKED","Gankmark","C_CombatLog.GetCurrentEventInfo()")
    check(not S.Click.failed and S.blockedActions[1].event=="ADDON_ACTION_BLOCKED","combat-log refusal stays isolated and identifiable")
    S.Panels:ShowDiagnosis(S.TestHooks.state)
    check(S.Panels.diagnosisText:GetText():find("C_CombatLog.GetCurrentEventInfo()",1,true) and S.Panels.diagnosisText:GetText():find("71037",1,true),"copyable diagnosis includes exact blocked operation and client build")
    for i=1,12 do S.RecordBlocked("ADDON_ACTION_FORBIDDEN","Frame:RegisterEvent(test"..i..")") end
    local saved=S.Settings(S.db)
    check(#saved.blockedActions==8 and saved.blockedActions[1].operation=="Frame:RegisterEvent(test12)" and saved.blockedActions[1].at,"bounded diagnostics persist the latest failures with timestamps")
    local count=#S.blockedActions;event("ADDON_ACTION_FORBIDDEN","OtherAddon","SomeFunction()")
    check(#S.blockedActions==count and S.blockedActions[1].operation=="Frame:RegisterEvent(test12)","other addon failures are not attributed to Gankmark")
    local sanitized=S.Settings({blockedActions={{event="ADDON_ACTION_BLOCKED",operation=secret},{event="ADDON_ACTION_FORBIDDEN",operation="SetCVar()",phase=secret,build=secret,at=secret}}})
    check(#sanitized.blockedActions==1 and not sanitized.blockedActions[1].at and sanitized.blockedActions[1].phase=="неизвестно","diagnostic metadata rejects secret fields before formatting")
    S.Panels.diagnosisWindow:Hide();S.Book:Hide();S.Blacklist.Initialize()
    entities={};event("PLAYER_ENTERING_WORLD");entities.nameplate1=enemy("REAL","Actual","Enemy");event("NAME_PLATE_UNIT_ADDED","nameplate1")
end

-- 0.10.0 integrated ownership, recovery controls and contextual banner navigation.
do
    combat=false
    S.db.enabled=true;S.db.quietBG=false;S.db.profile="all";S.db.banners=true
    S.Context:Snooze(0);S.Context:Update();S.Panels:BuildSettings();S.Panels:Sync()
    local P=S.Panels
    P.search:SetText("Enemy ");P.search.scripts.OnTextChanged(P.search,true);P:Sync()
    check(P.search:GetText()=="Enemy " and S.db.filter=="Enemy","settings keeps trailing space while normalizing model query")
    P.search:SetText("Enemy Surname");P.search.scripts.OnTextChanged(P.search,true);P:Sync()
    check(S.db.filter=="Enemy Surname","two-part name can be typed without the words being joined")
    S.Features.SetFilter("")
    P.observation.scripts.OnClick()
    check(not S.db.enabled and P.observation.label:GetText()=="Наблюдение: выкл","settings can pause observation and explains state")
    P.observation.scripts.OnClick()
    check(S.db.enabled and S.UI.root:IsShown(),"settings restores the closed roster without memorized slash command")
    P:ShowNote("Проверка Состояния");P.noteDraft.watched=false;P:RefreshNoteMark()
    check(P.noteWatch.label:GetText()=="После сохранения: вне чёрного списка","note mark describes actual saved result when unmarked")
    P.noteWatch.scripts.OnClick()
    check(P.noteWatch.label:GetText()=="После сохранения: в чёрном списке","note mark describes actual saved result when marked")
    P:DiscardNoteDraft()
    local one=S.Memory.SaveRecollection("Первый Знакомый","Помог у моста")
    local two=S.Memory.SaveRecollection("Второй Знакомый","Обошли ущелье")
    check(one and two,"authored people can own dossiers without invented observations")
    local saved=S.Settings({schema=9,rememberJournal=false,notes={["Первый Знакомый"]="Текущая пометка"},recollections=S.db.recollections})
    check(saved.schema==11 and #saved.recollections.entries>=2 and next(saved.memory)==nil and saved.notes["Первый Знакомый"]=="Текущая пометка","upgrade keeps authored memory independently of disabled observation persistence")
    P.banner:Hide()
    local a={name="Первый Знакомый",cohortCount=1,note="Текущая пометка",previousEncounterText="Ранее: у моста"}
    P:Banner("ЗНАКОМЫЙ ПРОТИВНИК РЯДОМ",a.name,2,"Текущая пометка",a)
    check(P.bannerOpen:IsShown() and P.bannerPrevious:GetText()=="Ранее: у моста","contextual banner exposes a dossier and former encounter")
    a.name="Подмена Имени";a.note="Изменённый текст"
    check(P.bannerContext.name=="Первый Знакомый" and P.bannerContext.note=="Текущая пометка","banner keeps a snapshot instead of mutable notification input")
    P.bannerOpen.mouseOver=true;P.bannerOpen.scripts.OnEnter()
    P:Banner("ЦЕЛИТСЯ В ТЕБЯ","Второй Знакомый",5,"Новая угроза",{name="Второй Знакомый"})
    check(P.bannerName:GetText()=="Второй Знакомый" and P.bannerOpen.label:GetText()=="Обновлено","higher priority remains visible without silently changing hovered action")
    local oldOpen=S.Book.Open;local opened
    S.Book.Open=function(_,name) opened=name end
    check(not P:OpenBannerDossier() and opened==nil,"hovered action cannot open a substituted identity")
    P.bannerOpen.mouseOver=false;P.bannerOpen.scripts.OnLeave()
    P.bannerOpen.scripts.OnClick()
    check(opened=="Второй Знакомый" and not P.banner:IsShown(),"explicit click opens exact dossier and dismisses banner")
    S.Book.Open=oldOpen
    P:Banner("ЦЕЛИТСЯ В ТЕБЯ","Второй Знакомый",5,nil,{name="Второй Знакомый"})
    S.Context:Snooze(5);S.Context:Snooze(0)
    P:Banner("ОБНАРУЖЕН ПРОТИВНИК","Первый Знакомый",1,nil,{name="Первый Знакомый"})
    check(P.banner:IsShown() and P.bannerContext.name=="Первый Знакомый","dismissed high priority cannot suppress a resumed warning")
    P.bannerOpen.mouseOver=true;P.bannerOpen.scripts.OnEnter();now=now+7;P:Tick()
    check(P.banner:IsShown(),"hover allows reading a contextual warning beyond ordinary timeout")
    now=now+6;P:Tick();check(not P.banner:IsShown(),"hover does not pin banner indefinitely")
    P.bannerOpen.mouseOver=false
    P:Banner("Test","Первый Знакомый",1,nil,{name="Первый Знакомый"})
    S.Context:Snooze(5);P:Tick()
    check(not P.banner:IsShown() and not P:OpenBannerDossier(),"muted context removes banner and its action immediately")
    S.Context:Snooze(0);S.Memory.DeleteRecollection(one.id);S.Memory.DeleteRecollection(two.id)
    S.db.quietBG=true;S.Refresh()
end

-- 0.11.0: the real Core event path defers and deduplicates death evidence.
do
    local function snapshot(object)
        local result={};for key,value in pairs(object) do result[key]=value end;return result
    end
    local function restore(object,saved)
        for key in pairs(object) do object[key]=nil end
        for key,value in pairs(saved) do object[key]=value end
    end
    local savedDB,savedBlocked=S.db,S.blockedActions
    local savedEntities,savedCombat,savedInstance,savedNow=entities,combat,instanceType,now
    local savedRecap=C_DeathRecap
    local savedSound,savedAlert,savedLastSound=soundCount,S.alertUntil,S.lastSound
    local savedState=snapshot(S.TestHooks.state)
    local savedPlates=snapshot(S.Detection.plates)
    local savedDetection=snapshot(S.Detection)
    local modules={S.Features,S.Memory,S.Relations,S.SocialCapture}
    local moduleStates={};for i,module in ipairs(modules) do moduleStates[i]=snapshot(module) end
    local reads,deny,packet=0,false,nil
    C_DeathRecap={GetRecapEvents=function()
        reads=reads+1
        if deny then eventFrame.scripts.OnEvent(eventFrame,"ADDON_ACTION_FORBIDDEN","Gankmark","C_DeathRecap.GetRecapEvents()") end
        return packet
    end}
    S.db=S.Settings({enabled=true,quietBG=false,rememberDeaths=true,profile="all",sound=false})
    S.blockedActions=S.db.blockedActions
    S.Features.Initialize();S.Relations.Initialize();S.Memory.Initialize();S.SocialCapture.Initialize()
    combat=false;instanceType="none";entities={};event("PLAYER_ENTERING_WORLD")
    check(recapReadsAtLogin==0 and reads==0,"login initialization and world entry never probe the death recap reader")
    entities.player=enemy("Player-Lifecycle-Self","Наш","Персонаж")
    entities.player.faction="Alliance";entities.player.hostile=false
    entities.nameplate1=enemy("Player-Lifecycle-Killer","Проверенный","Противник")
    event("NAME_PLATE_UNIT_ADDED","nameplate1")
    local function fatalPacket()
        return {{timestamp=GetServerTime(),destGUID=entities.player.guid,sourceGUID=entities.nameplate1.guid,
            sourceFlags=0x548,event="SPELL_DAMAGE",overkill=10,hideCaster=false,spellName="Огненный шар"}}
    end
    combat=true;event("PLAYER_REGEN_DISABLED");packet=fatalPacket()
    event("PLAYER_DEAD");event("PLAYER_DEAD");update(5)
    check(reads==0 and S.SocialCapture.pending~=nil,"repeated Core death events wait for combat to end without reading recap")
    combat=false;event("PLAYER_REGEN_ENABLED");S.Refresh()
    local killer="Проверенный Противник"
    check(reads==1 and S.Relations.Has(killer,"killed") and S.db.relations.people[killer].deathCount==1,
        "regen event and following refresh consume one actual recap and persist the confirmed relation")
    event("PLAYER_DEAD");update(3);S.Refresh()
    check(reads==1 and S.db.relations.people[killer].deathCount==1,"duplicate lifecycle events never recount an accepted death")
    event("PLAYER_ALIVE");now=now+3;packet=fatalPacket();deny=true
    event("PLAYER_DEAD");update(3)
    event("PLAYER_ALIVE");now=now+3;event("PLAYER_DEAD");update(3)
    check(reads==2 and S.SocialCapture.disabled and S.SocialCapture.status=="restricted" and not S.Click.failed
        and S.db.relations.people[killer].deathCount==1 and click(1)=="/targetexact Проверенный Противник",
        "synchronous reader refusal rejects returned data and future reads while actual targeting remains usable")

    -- An exact death record remains visible even when the player is also
    -- selected and manually marked. Neither decoration belongs in the click payload.
    S.db.watchlist[killer]=true;entities.target=entities.nameplate1;S.Refresh()
    local row=S.UI.rows[1]
    check(row.name.text=="> ! "..killer and row.state.text=="УБИВАЛ ТЕБЯ" and row.compactState.text=="УБИВАЛ"
        and click(1)=="/targetexact "..killer,"selection, watch and verified history stay distinct in both row densities")
    local priorShift=IsShiftKeyDown;IsShiftKeyDown=function() return true end
    S.UI:DrawTooltip(row)
    check(tipText():find("Раньше убивал тебя: 1.",1,true) and tipText():find("Последняя смерть:",1,true)
        and tipText():find("Новая атака не подтверждена.",1,true),"Shift shows verified death evidence without claiming a new attack")
    IsShiftKeyDown=priorShift;GameTooltip:Hide()
    entities.nameplate1.targetsMe=true;S.Refresh()
    check(row.state.text=="НА ТЕБЯ" and row.compactState.text=="НА ТЕБЯ" and row.record.selected,
        "fresh targeting takes precedence over past history and retains selection")
    entities.nameplate1.targetsMe=false
    local me=entities.player.guid;entities.player.guid="Player-Different-Character";S.Refresh()
    check(row.state.text=="ОПАСНЫЙ" and row.compactState.text=="МЕТКА" and click(1)=="/targetexact "..killer,
        "another character's death grants no personal warning and selection preserves a manual mark")
    entities.player.guid=me;S.db.rows=1;S.UI:Layout()
    entities.target=nil;entities.nameplate1.exactDistance=80
    entities.nameplate2=enemy("Player-Near","Nearby","Player");entities.nameplate2.exactDistance=3
    entities.nameplate3=enemy("Player-Marked","Marked","Player");entities.nameplate3.exactDistance=25
    S.db.watchlist["Marked Player"]=true;S.Detection.Discover();S.Refresh()
    check(S.UI.threatChoice.name==killer and S.UI.hiddenThreatCount==2 and click(1)=="/targetexact Nearby Player",
        "hidden verified killer outranks a nearer manual mark without reordering visible rows")
    check(S.UI.footer.text:find("Раньше убивал тебя / "..killer,1,true),"off-page risk summary distinguishes past death from a current attack")
    S.UI.threat.scripts.OnEnter()
    check(tipText():find("Раньше убивал тебя",1,true) and tipText():find("не подтверждение новой атаки",1,true),
        "hidden risk tooltip identifies personal history without claiming an attack")
    S.UI.threat.scripts.OnLeave()
    entities.nameplate1=nil;S.Refresh()
    check(S.UI.threatChoice.name=="Marked Player" and S.UI.hiddenThreatCount==1,"lost observations no longer rank as current threats")
    check(S.UI.footer.text:find("В чёрном списке / Marked Player",1,true),"off-page summary immediately replaces a departed player with the manual mark")

    -- Leave the surrounding suite's globals, saved data and model untouched.
    C_DeathRecap=savedRecap;S.db=savedDB;S.blockedActions=savedBlocked
    entities=savedEntities;combat=savedCombat;instanceType=savedInstance;now=savedNow
    for i,module in ipairs(modules) do restore(module,moduleStates[i]) end
    restore(S.TestHooks.state,savedState);restore(S.Detection,savedDetection);restore(S.Detection.plates,savedPlates)
    updateDrivers();S.UI:Layout();S.Refresh()
    soundCount=savedSound;S.alertUntil=savedAlert;S.lastSound=savedLastSound
end

-- 0.11.0: social memory and explicit contact capture never alter target or danger.
do
    combat=false;instanceType="none";S.db.enabled=true;S.db.quietBG=false;S.db.profile="all"
    S.Features.SetFilter("");S.Context:Snooze(0);S.UI.root.mouseOver=false
    entities={};event("PLAYER_ENTERING_WORLD")
    entities.target={guid="Creature-123",player=false,first="Мирный",last="Житель"}
    check(not S.OpenCurrentPerson() and not S.Memory.Get("Мирный Житель"),"contact action rejects NPC without creating a dossier")
    entities.target=enemy("Player-Contact","Добрый","Спутник");entities.target.hostile=false;entities.target.faction="Alliance"
    local targetGUID=entities.target.guid
    check(S.OpenCurrentPerson() and S.Book.selected=="Добрый Спутник","friendly current target opens an exact-name contact outside hostile radar")
    check(S.Memory.Get("Добрый Спутник").encounters==0 and S.Relations.Has("Добрый Спутник","saved"),"explicit contact save does not fabricate an observed encounter")
    S.Command("favorite")
    check(S.Relations.Has("Добрый Спутник","favorite") and not S.db.watchlist["Добрый Спутник"],"quick favorite is independent of blacklist")
    S.Command("favorites")
    check(S.Book.relationFilter=="favorite" and entities.target.guid==targetGUID,"favorites command preserves the game target")
    local imported=S.Settings({schema=10,rememberJournal=false,relations=S.db.relations})
    check(imported.schema==11 and imported.relations.people["Добрый Спутник"].tags.favorite and next(imported.memory)==nil,"social choices survive migration with optional archive off")
    entities.target.guid=secret
    check(not S.OpenCurrentPerson(),"secret current target identity cannot create an invented contact")
    entities.target=nil
    S.Command("person Тихий Попутчик")
    check(S.Book.selected=="Тихий Попутчик" and S.Memory.Get("Тихий Попутчик").encounters==0,"explicit typed contact is saved without guessing observations")
    S.Command("tags")
    check(S.Panels.tabs.blacklist:IsShown() and S.Panels.tabButtons.blacklist.label.text=="Люди и метки","tags command opens social controls")
    S.Command("deaths off")
    check(not S.db.rememberDeaths and S.Relations.Has("Добрый Спутник","favorite"),"disabling death capture preserves social memory")
    S.Command("deaths on")
    check(S.db.rememberDeaths,"death capture preference restores independently")
    entities.nameplate1=enemy("Player-Fav","Знакомый","Соперник");event("NAME_PLATE_UNIT_ADDED","nameplate1")
    S.Command("person Знакомый Соперник")
    check(S.db.relations.people["Знакомый Соперник"].remembered,"explicitly saving an already observed person promotes it to a retained contact")
    S.Relations.Set("Знакомый Соперник","favorite",true);S.Relations.Set("Знакомый Соперник","rival",true);S.Refresh()
    local row=S.UI.rows[1]
    check(row.record.name=="Знакомый Соперник" and row.name.text:find("* ",1,true),"font-safe favorite mark is presentation only; public identity stays exact")
    check(click(1)=="/targetexact Знакомый Соперник","social decoration never enters protected target command")
    S.db.profile="danger"
    check(not S.Features.Allows(row.record),"favorite and rival labels do not become current danger")
    S.db.profile="all"
    S.Features.SetFilter("соперник")
    check(S.UI.rows[1].record and S.UI.rows[1].record.name=="Знакомый Соперник","live search accepts social label text")
    local payload={name="Добрый Спутник",relationText="Избранное · Приятель"}
    S.Panels.banner:Hide();S.Panels:Banner("ЗНАКОМЫЙ РЯДОМ",payload.name,1,payload.relationText,payload)
    payload.relationText="Подмена"
    check(S.Panels.bannerContext.relationText=="Избранное · Приятель","banner binds social context to an immutable exact-name snapshot")
    event("ADDON_ACTION_FORBIDDEN","Gankmark","C_DeathRecap.GetRecapEvents()")
    check(not S.Click.failed and S.blockedActions[1].operation=="C_DeathRecap.GetRecapEvents()","recap refusal stays isolated from combat targeting")
    S.Memory.Clear()
    check(S.Memory.Get("Знакомый Соперник") and S.Memory.Get("Знакомый Соперник").encounters==0 and S.Relations.Has("Знакомый Соперник","favorite"),"explicit contacts and favorites survive observation-history clear without carrying old encounter counts")
    S.Panels.banner:Hide();S.Panels.settings:Hide();S.Book:Hide();S.Features.SetFilter("")
    S.Relations.Forget("Добрый Спутник");S.Relations.Forget("Тихий Попутчик");S.Relations.Forget("Знакомый Соперник")
    entities={};event("PLAYER_ENTERING_WORLD");S.db.quietBG=true
end

-- 0.12.3 audit: implicit player actions, readable live hover and combat resume.
do
    combat=false;event("PLAYER_REGEN_ENABLED");instanceType="none"
    S.db.enabled=true;S.db.background=false;S.db.quietBG=false;S.db.tooltips=true
    S.Features.SetFilter("");S.UI.root.mouseOver=false;S.UI:HideTooltip()
    entities={};event("PLAYER_ENTERING_WORLD")
    S.Panels.noteWindow:Hide();local selected=S.Book.selected
    entities.target={guid="Creature-Audit",player=false,first="Аудит",last="Василиск"}
    S.Command("note");S.Command("watch");S.Command("dossier")
    check(not S.Panels.noteWindow:IsShown() and not S.db.watchlist["Аудит Василиск"] and not S.Memory.Get("Аудит Василиск") and S.Book.selected==selected,"implicit social commands reject an NPC without creating a player record or changing the open dossier")
    entities.player=enemy("Player-Audit-Self","Свой","Персонаж");entities.target=entities.player
    S.Command("note");S.Command("watch");S.Command("dossier")
    check(not S.Panels.noteWindow:IsShown() and not S.db.watchlist["Свой Персонаж"] and S.Book.selected==selected,"implicit social commands reject the user's own character")
    entities.target=enemy("Player-Audit-Friendly","Аудит","Попутчик");entities.target.hostile=false;entities.target.faction="Alliance"
    S.Command("note")
    check(S.Panels.noteWindow:IsShown() and S.Panels.noteTarget=="Аудит Попутчик","validated friendly player remains eligible for implicit personal notes")
    S.Panels.noteWindow:Hide();S.Command("dossier")
    check(S.Book.selected=="Аудит Попутчик","validated full target name opens its exact dossier")
    S.Command("watch")
    check(S.db.watchlist["Аудит Попутчик"] and entities.target.guid=="Player-Audit-Friendly","validated friendly target can be marked explicitly without switching the game target")
    S.Command("watch")
    entities.target=nil;S.Command("note Ручной Контакт")
    check(S.Panels.noteWindow:IsShown() and S.Panels.noteTarget=="Ручной Контакт","explicit typed social identity remains available without a current target")
    S.Panels.noteWindow:Hide();S.Book:Hide()

    entities={};event("PLAYER_ENTERING_WORLD")
    entities.nameplate1=enemy("Player-Audit-Hover","Аудит","Знакомый");entities.nameplate1.targetsMe=true
    entities.nameplate1.class="SHAMAN";entities.nameplate1.className="Шаман"
    RAID_CLASS_COLORS.SHAMAN={r=0,g=0.44,b=0.87}
    event("NAME_PLATE_UNIT_ADDED","nameplate1")
    S.Relations.Set("Аудит Знакомый","friend",true)
    local fullNote=S.CleanNote(string.rep("Важная пометка. ",20));local fullMemo=S.CleanNote(string.rep("Подробности встречи. ",17))
    S.Features.SetNote("Аудит Знакомый",fullNote);local savedMemo=S.Memory.SaveRecollection("Аудит Знакомый",fullMemo)
    S.Refresh();local row=S.UI.rows[1];hoverRow(row,row.hit)
    check(GameTooltip.lines[1]=="Аудит Знакомый" and tipText():find("Приятель",1,true) and tipText():find("Выбрал тебя целью",1,true) and tipText():find("Зажми Shift",1,true) and tipText():find("Alt+ПКМ",1,true),"compact live hover preserves identity, personal tags, current reason and route to full details")
    check(not tipText():find("Эти наблюдения относятся",1,true) and not tipText():find(fullNote,1,true) and #GameTooltip.lines<=16 and S.NoteLength(tipText())<1000,"live hover no longer expands full provenance and long personal paragraphs over combat")
    check(S.db.notes["Аудит Знакомый"]==fullNote and savedMemo and S.Memory.Recollections("Аудит Знакомый")[1].text==fullMemo,"compact live hover leaves complete personal writing intact")
    local function luminance(color)
        local result=0;for i,weight in ipairs({0.2126,0.7152,0.0722}) do local c=color[i];result=result+weight*(c<=0.04045 and c/12.92 or ((c+0.055)/1.055)^2.4) end;return result
    end
    check((luminance(row.name.textColor)+0.05)/(luminance({0.20,0.065,0.035})+0.05)>=4.5,"blue class names retain readable contrast on the strongest targeting highlight")
    IsAltKeyDown=function() return true end;S.UI:RightClick(row);IsAltKeyDown=nil
    check(S.Book.selected=="Аудит Знакомый" and S.Book:GetNote(S.Book.selected)==fullNote,"full personal note remains accessible from the hovered player's dossier")
    S.Book:Hide();S.UI.root.mouseOver=false;row.hit.mouseOver=false;S.UI:HideTooltip()

    S.Command("off")
    check(S.UI.root:IsShown() and S.UI:CollapseBounds(true) and not S.UI.collapseBar:IsShown() and click(1)==nil,"supported inactive roster stays shown but fully parked without any target action")
    combat=true;event("PLAYER_REGEN_DISABLED");S.Command("on")
    check(S.UI.root:IsShown() and not S.UI:CollapseBounds(true) and not S.Context.visibilityPending and click(1)=="/targetexact Аудит Знакомый","enabling after an out-of-combat pause restores the exact live target during combat")
    combat=false;event("PLAYER_REGEN_ENABLED");instanceType="pvp";S.Command("bg on")
    check(S.Context.quiet and S.UI:CollapseBounds(true) and not S.UI.collapseBar:IsShown(),"quiet battleground parks the prepared tree outside combat")
    combat=true;event("PLAYER_REGEN_DISABLED");S.Command("bg off")
    check(not S.Context.quiet and S.UI.root:IsShown() and not S.UI:CollapseBounds(true) and click(1)=="/targetexact Аудит Знакомый","leaving a quiet battleground mode during combat restores a previously parked roster")
    combat=false;event("PLAYER_REGEN_ENABLED");instanceType="none"
    S.Features.SetNote("Аудит Знакомый","");S.Memory.DeleteRecollection(savedMemo.id);S.Relations.Set("Аудит Знакомый","friend",false)
    entities={};event("PLAYER_ENTERING_WORLD");S.UI:Layout();S.Refresh()

    local setter,disabled,backup=C_CVar.SetCVar,S.Detection.disabled,S.db.plateBackup
    S.db.plateBackup={};local writes=0
    C_CVar.SetCVar=function() writes=writes+1;event("ADDON_ACTION_BLOCKED","Gankmark","C_CVar.SetCVar()") end
    S.Command("plates")
    check(writes==1 and S.Detection.disabled and not S.Click.failed,"actual Core blocked-action routing stops the CVar batch immediately without disabling target clicks")
    S.Command("plates")
    check(writes==1 and messages[#messages]:find("запретил",1,true) and not messages[#messages]:find("после боя",1,true),"restricted plate capability is not retried or misreported as a combat delay")
    S.Detection.disabled=nil;C_CVar.SetCVar=nil;S.Command("plates")
    check(messages[#messages]:find("API настроек пластин недоступен",1,true),"missing plate API reports unavailable instead of promising a deferred write")
    C_CVar.SetCVar=function() return false end
    S.db.plateBackup={nameplateShowEnemies={original="0",applied=cvars.nameplateShowEnemies}}
    S.Command("plates restore")
    check(S.db.plateBackup.nameplateShowEnemies and messages[#messages]:find("Часть настроек",1,true),"a refused restore remains retryable and is not reported as successfully restored")
    C_CVar.SetCVar=setter;S.Detection.disabled=disabled;S.db.plateBackup=backup
end

-- 0.12.1: reproduces zero live / two retained snapshots at NPC combat entry.
-- Combat presentation changes immediately; retention and archive are unchanged.
do
    local U=S.UI
    local saved={}
    for _,key in ipairs({"enabled","quietBG","background","filter","profile","sound","retention","rows","combatRows","compact","combatCompact","autoHeight","scale","x","y"}) do saved[key]=S.db[key] end
    local savedInstance=instanceType
    combat=false;instanceType="none";S.Context:Snooze(0)
    S.db.enabled=true;S.db.quietBG=false;S.db.background=false;S.db.filter="";S.db.profile="all";S.db.sound=false;S.db.retention=60
    S.db.rows=6;S.db.combatRows=3;S.db.compact=false;S.db.combatCompact=true;S.db.autoHeight=true;S.db.scale=1;S.db.x=-220;S.db.y=300
    U.root.mouseOver=false;U.frozen=nil;U.preview=false;entities={};event("PLAYER_REGEN_ENABLED");event("PLAYER_ENTERING_WORLD")
    local function parked()
        return U.root:GetBottom()*U.root:GetEffectiveScale()>UIParent:GetHeight()*UIParent:GetEffectiveScale()
    end
    local function noRows()
        for i,row in ipairs(U.rows) do if row.record or click(i)~=nil then return false end end
        return true
    end
    entities.nameplate1=enemy("Player-PvE-Stale-One","Ранний","Первый");entities.nameplate1.distance=5
    entities.nameplate2=enemy("Player-PvE-Stale-Two","Ранний","Второй");entities.nameplate2.distance=12
    S.Detection.Discover();S.Refresh();entities={};S.Refresh()
    local lost=S.TestHooks.state.byId["name:Ранний Первый"].lostAt
    check(U.liveCount==0 and U.staleCount==2 and not U.collapsed and U.rows[1].record and U.rows[2].record and not U.rows[1].record.active,"two lost observations remain readable snapshots outside combat")
    local held=U.rows[1];local heldName=held.record.name;hoverRow(held,held.shield)
    entities.target={guid="Creature-PvE-Boar",player=false,visible=true,hostile=true,first="Пеплогривый",last="Кабан"}
    combat=true;event("PLAYER_REGEN_DISABLED")
    check(U.liveCount==0 and U.staleCount==2 and U.collapsed and parked() and U.collapseBar:IsShown() and U.collapseLabel.text=="Память: 2","NPC combat with zero live and two remembered players parks the whole roster and shows a memory strip")
    check(noRows() and not U.hoverTooltip and not GameTooltip:IsShown(),"combat entry removes every cached row and its hovered tooltip without leaving target payloads")
    check(S.TestHooks.state.activeCount==0 and S.TestHooks.state.staleCount==2 and #U.fullRecords==2 and S.Memory.Presence("Ранний Первый").state=="stale" and S.Memory.Get("Ранний Первый").encounters==1,"collapsing the two-snapshot roster preserves the observation model dossier presence and encounter history")
    U.root.mouseOver=false;held.shield.mouseOver=false
    combat=false;event("PLAYER_REGEN_ENABLED")
    check(not U.collapsed and not parked() and U.rows[1].record and U.rows[2].record and not U.rows[1].record.active and click(1)==nil,"leaving the NPC fight restores both unexpired snapshots as non-targetable rows")

    held=U.rows[1];heldName=held.record.name;hoverRow(held,held.shield)
    now=lost+5;entities.nameplate3=enemy("Player-PvE-Live","Живой","Третий");entities.nameplate3.distance=8
    event("NAME_PLATE_UNIT_ADDED","nameplate3")
    check(held.record.name==heldName and not held.record.active,"out-of-combat hovering still freezes the saved identity before the presentation mode changes")
    check(click(1)==nil and click(2)=="/targetexact Живой Третий" and U.rows[3].record.name~=heldName and U.visibleSlots==3,
        "a fresh arrival remains visible beside the hovered snapshot, which is not duplicated or rebound")
    combat=true;event("PLAYER_REGEN_DISABLED")
    check(U.liveCount==1 and U.staleCount==2 and not U.collapsed and U.rows[1].record and U.rows[1].record.name=="Живой Третий" and not U.rows[2].record and click(1)=="/targetexact Живой Третий","combat replaces the previous stale presentation with the current live player after the normal combat-entry freeze reset")
    U.root.mouseOver=false;held.shield.mouseOver=false
    S.Features.SetFilter("Ранний")
    check(U.subtitle.text=="Показано 0 из 1" and not U.collapsed and not parked() and U.clearFilter:IsShown() and noRows() and S.TestHooks.state.staleCount==2,"a search matching only snapshots does not fold the combat window while its unfiltered source has a live player")
    U.clearFilter.scripts.OnClick()
    check(U.rows[1].record.name=="Живой Третий" and click(1)=="/targetexact Живой Третий","clearing the combat search restores the live identity instead of a matching snapshot")
    held=U.rows[1];hoverRow(held,held.hit);now=lost+10;entities.nameplate3=nil;S.Refresh()
    check(U.collapsed and parked() and U.collapseLabel.text=="Память: 3" and noRows() and not U.hoverTooltip and S.TestHooks.state.staleCount==3,"last live player disappearing under hover folds immediately without deleting any of the three snapshots")
    U.root.mouseOver=false;held.hit.mouseOver=false
    now=lost+11;entities.nameplate4=enemy("Player-PvE-Arrival","Новый","Четвёртый");event("NAME_PLATE_UNIT_ADDED","nameplate4")
    check(not U.collapsed and not parked() and U.rows[1].record.name=="Новый Четвёртый" and not U.rows[2].record and click(1)=="/targetexact Новый Четвёртый" and S.TestHooks.state.staleCount==3,"a real arrival during the same NPC fight expands the live-only roster while old snapshots remain in memory")
    entities.nameplate4=nil;S.Refresh()
    check(U.collapsed and U.collapseLabel.text=="Память: 4" and S.TestHooks.state.staleCount==4,"a second departure folds again without resetting the earlier snapshot timers")

    S.Command("background on")
    check(parked() and not U.collapseBar:IsShown() and S.TestHooks.state.staleCount==4,"background mode suppresses the memory strip without erasing combat snapshots")
    S.Command("background off");S.db.quietBG=true;instanceType="pvp";S.Refresh()
    check(parked() and not U.collapseBar:IsShown() and noRows() and S.TestHooks.state.staleCount==4,"quiet battleground context hides the combat memory strip while preserving retention")
    instanceType="none";S.Refresh()
    check(U.collapseBar:IsShown() and U.collapseLabel.text=="Память: 4","leaving quiet battleground context restores the correct remembered-player count")
    now=lost+59.9;S.Refresh()
    check(U.collapsed and parked() and S.TestHooks.state.staleCount==4 and S.Memory.Presence("Ранний Первый").state=="stale","folded combat snapshots still survive through 59.9 seconds")
    now=lost+60;S.Refresh()
    check(U.collapsed and parked() and S.TestHooks.state.staleCount==2 and U.collapseLabel.text=="Память: 2" and S.Memory.Presence("Ранний Первый").state=="archive","at sixty seconds only the two original snapshots expire and the strip counts the later ones")
    now=lost+70;S.Refresh()
    check(S.TestHooks.state.staleCount==1 and U.collapseLabel.text=="Память: 1","each later combat snapshot keeps its own original disappearance deadline")
    now=lost+71;S.Refresh()
    check(U.collapsed and parked() and S.TestHooks.state.staleCount==0 and U.collapseLabel.text=="Нет игроков" and noRows() and S.Memory.Get("Ранний Первый").encounters==1,"last expiry changes the strip to no players while the archived encounter remains available")
    U.preview=true;S.Refresh()
    check(not U.collapsed and not parked() and U.rows[1].record.demo and click(1)==nil,"explicit demo remains visible in combat and never becomes real targeting")
    U.preview=false;S.Refresh();S.Command("off")
    check(parked() and not U.collapseBar:IsShown() and noRows(),"observation off takes precedence over the combat memory strip")
    S.Command("on");combat=false;event("PLAYER_REGEN_ENABLED")
    for key,value in pairs(saved) do S.db[key]=value end
    instanceType=savedInstance;entities={};U.root.mouseOver=false;U.frozen=nil;U.preview=false;event("PLAYER_ENTERING_WORLD");U:Layout();S.Refresh()
end

-- 0.12: scale preferences survive reload, and the collapsed strip can reach
-- actual screen edges without reserving an invisible expanded-window margin.
do
    local U=S.UI
    local saved={}
    for _,key in ipairs({"enabled","quietBG","autoHeight","rows","compact","combatRows","combatCompact","x","y","scale","filter","background"}) do saved[key]=S.db[key] end
    local savedInstance=instanceType
    local oldCenter=rawget(UIParent,"GetCenter")
    UIParent.GetCenter=function(self) return self:GetWidth()/2,self:GetHeight()/2 end
    combat=false;instanceType="none";S.Context:Snooze(0)
    S.db.enabled=true;S.db.quietBG=false;S.db.background=false;S.db.filter="";S.db.autoHeight=false
    S.db.rows=6;S.db.combatRows=3;S.db.compact=false;S.db.combatCompact=true
    U.root.mouseOver=false;U.frozen=nil;U.preview=false;entities={};event("PLAYER_REGEN_ENABLED");event("PLAYER_ENTERING_WORLD")
    local small=S.Settings({scale=0.6,background=true,filter="Сохранённый поиск",profile="silent"})
    local large=S.Settings({scale=1.6,background=true})
    check(small.scale==0.6 and large.scale==1.6 and small.background and large.background and not S.Settings({}).background,"reload sanitation preserves both supported scale endpoints and explicit background preference")
    check(S.Settings(small).filter=="Сохранённый поиск" and S.Settings(small).profile=="silent" and S.Settings(small).background,"background preference round trip keeps alert profile and search")
    S.Command("scale 60")
    check(S.db.scale==0.6 and U.root.scale==0.6 and U.collapseBar.scale==0.6,"minimum scale command reaches sixty percent on both roster and strip")
    combat=true;event("PLAYER_REGEN_DISABLED");S.Command("scale 160")
    check(S.db.scale==0.6 and U.root.scale==0.6 and S.pendingLayout.scale==1.6,"maximum scale requested in combat is queued without changing protected geometry")
    combat=false;event("PLAYER_REGEN_ENABLED")
    check(S.db.scale==1.6 and U.root.scale==1.6 and U.collapseBar.scale==1.6,"queued maximum scale applies to roster and strip after combat")

    for _,factor in ipairs({0.6,1.6}) do
        for _,corner in ipairs({{left=true,bottom=false},{left=false,bottom=false},{left=true,bottom=true},{left=false,bottom=true}}) do
            combat=false;entities={};event("PLAYER_ENTERING_WORLD")
            S.db.scale=factor;S.db.x=corner.left and -10000 or 10000;S.db.y=corner.bottom and -10000 or 10000
            U:Layout();S.Refresh()
            local bar=U.collapseBar;local pixels=bar:GetEffectiveScale()
            local horizontal=corner.left and bar:GetLeft()*pixels or bar:GetRight()*pixels-UIParent:GetWidth()
            local vertical=corner.bottom and bar:GetBottom()*pixels or bar:GetTop()*pixels-UIParent:GetHeight()
            check(U.collapsed and bar:IsShown() and math.abs(horizontal)<0.01 and math.abs(vertical)<0.01,"empty strip reaches its actual "..(corner.bottom and "bottom" or "top").." "..(corner.left and "left" or "right").." corner at "..factor.." scale")
            local left,top,bottom=bar:GetLeft(),bar:GetTop(),bar:GetBottom()
            combat=true;event("PLAYER_REGEN_DISABLED")
            entities.nameplate1=enemy("Player-Edge-"..factor..tostring(corner.left)..tostring(corner.bottom),"Угловой","Игрок")
            event("NAME_PLATE_UNIT_ADDED","nameplate1")
            local aligned=corner.bottom and math.abs(U.root:GetBottom()-bottom)<0.01 or (not corner.bottom and math.abs(U.root:GetTop()-top)<0.01)
            check(not U.collapsed and aligned and math.abs(U.root:GetLeft()-left)<0.01 and U.root:GetBottom()*pixels>=-0.01 and U.root:GetTop()*pixels<=UIParent:GetHeight()+0.01 and click(1)=="/targetexact Угловой Игрок","player arrival opens "..(corner.bottom and "upward" or "downward").." inside the screen with exact targeting at "..factor.." scale")
            combat=false;event("PLAYER_REGEN_ENABLED")
            entities={};event("PLAYER_ENTERING_WORLD")
            check(U.collapsed and math.abs(bar:GetLeft()-left)<0.01 and math.abs(bar:GetTop()-top)<0.01,"empty return preserves the chosen strip corner rather than the expanded window's lifted position")
        end
    end
    local oldParentScale=UIParent.scale
    local oldWidth,oldHeight=UIParent:GetWidth(),UIParent:GetHeight()
    UIParent.scale=0.64;S.db.scale=1.6;S.db.x=10000;S.db.y=-10000
    event("UI_SCALE_CHANGED");S.Refresh()
    local actual=U.collapseBar:GetEffectiveScale()
    check(U.collapsed and math.abs(U.collapseBar:GetBottom()*actual)<0.01 and math.abs(U.collapseBar:GetRight()*actual-UIParent:GetWidth()*UIParent:GetEffectiveScale())<0.01,"native UI scale 0.64 still permits the strip to touch the real bottom-right corner after a scale event")
    combat=true;event("PLAYER_REGEN_DISABLED")
    entities.nameplate1=enemy("Player-Native-Scale","Родной","Масштаб");event("NAME_PLATE_UNIT_ADDED","nameplate1")
    check(not U.collapsed and U.root:GetBottom()*actual>=-0.01 and U.root:GetRight()*actual<=UIParent:GetWidth()*UIParent:GetEffectiveScale()+0.01 and click(1)=="/targetexact Родной Масштаб","player arrival at native UI scale 0.64 expands upward entirely within physical screen bounds")
    combat=false;event("PLAYER_REGEN_ENABLED")

    -- A small viewport can reduce the applied scale without overwriting the
    -- user's requested 160 percent setting for later full-size screens.
    UIParent:SetSize(640,360);S.db.x=10000;S.db.y=-10000
    event("DISPLAY_SIZE_CHANGED");S.Refresh();actual=U.root:GetEffectiveScale()
    check(S.db.scale==1.6 and U.root.scale<1.6 and U.root:GetWidth()*actual<=640*UIParent:GetEffectiveScale()+0.01 and U.root:GetHeight()*actual<=360*UIParent:GetEffectiveScale()+0.01,"viewport fit keeps all rows usable while preserving the requested 160 percent preference")
    check(math.abs(U.collapseBar:GetBottom())<0.01 and math.abs(U.root:GetBottom())<0.01 and not U.collapseDisabled,"display-size event recomputes the strip anchor and upward expansion out of combat")
    UIParent:SetSize(oldWidth,oldHeight);event("DISPLAY_SIZE_CHANGED");S.Refresh()
    check(U.root.scale==1.6 and S.db.scale==1.6,"returning to a larger viewport restores the user's requested scale automatically")
    combat=true;event("PLAYER_REGEN_DISABLED");UIParent.scale=0.72;UIParent:SetSize(800,500)
    event("UI_SCALE_CHANGED");S.Refresh()
    check(U.pending and not U.collapseDisabled and not S.Click.failed and U.rows[1].record.name=="Родной Масштаб" and U.rows[1].shield:IsShown() and click(1)==nil,"native scale change during combat queues layout and safely blocks uncalibrated clicks without permanently rejecting either capability")
    combat=false;event("PLAYER_REGEN_ENABLED");actual=U.root:GetEffectiveScale()
    check(not U.pending and U.collapseReady and S.db.scale==1.6 and U.root:GetRight()*actual<=800*UIParent:GetEffectiveScale()+0.01 and U.root:GetBottom()*actual>=-0.01 and click(1)=="/targetexact Родной Масштаб","queued viewport layout recovers visible bounds and calibrated exact targeting after combat without losing the preferred scale")
    UIParent:SetSize(oldWidth,oldHeight);UIParent.scale=oldParentScale

    -- Starting a fight while dragging the independent strip must not strand a
    -- new player on the parked tree or silently save its offscreen coordinates.
    entities={};event("PLAYER_ENTERING_WORLD");S.db.scale=1;S.db.x=-200;S.db.y=250;U:Layout();S.Refresh()
    local stripGrip
    for _,frame in ipairs(frames) do if frame.parent==U.collapseBar and frame.scripts.OnDragStart then stripGrip=frame;break end end
    local oldLeft,oldTop=U.collapseBar:GetLeft(),U.collapseBar:GetTop()
    stripGrip.scripts.OnDragStart();U.collapseBar.left=450;U.collapseBar.top=600
    combat=true;event("PLAYER_REGEN_DISABLED")
    U.collapseBar.left=nil;U.collapseBar.top=nil
    check(not U.dragging and U.pending and U.collapseReady and U.collapseBar:GetLeft()==oldLeft and U.collapseBar:GetTop()==oldTop and S.db.x==-150 and S.db.y==150,"combat-interrupted strip drag preserves its working old anchor while saving the desired new position")
    entities.nameplate1=enemy("Player-Interrupted-Drag","После","Перетаскивания");event("NAME_PLATE_UNIT_ADDED","nameplate1")
    check(not U.collapsed and U.root:GetLeft()==oldLeft and U.root:GetTop()==oldTop and click(1)=="/targetexact После Перетаскивания","a player appearing during interrupted strip drag remains targetable at the old working position")
    combat=false;event("PLAYER_REGEN_ENABLED")
    check(U.root:GetLeft()==450 and U.root:GetTop()==600 and U.collapseBar:GetLeft()==450 and U.collapseBar:GetTop()==600 and click(1)=="/targetexact После Перетаскивания","combat end applies the desired dragged position to both strip and populated roster")
    local fullGrip
    for _,frame in ipairs(frames) do if frame.parent==U.root and frame.scripts.OnDragStart then fullGrip=frame;break end end
    fullGrip.scripts.OnDragStart()
    -- Native StartMoving detaches a movable frame. Represent only that known
    -- position change here; this fixture does not simulate physical input.
    U.root:ClearAllPoints();U.root:SetPoint("TOPLEFT",UIParent,"CENTER",-180,200)
    combat=true;event("PLAYER_REGEN_DISABLED")
    check(not U.dragging and not U.collapseReady and not U.collapseDisabled and U.root:GetLeft()==420 and U.root:GetTop()==650 and click(1)=="/targetexact После Перетаскивания","combat-interrupted full-window drag leaves its visible exact target working instead of parking the detached tree")
    combat=false;event("PLAYER_REGEN_ENABLED")
    check(U.collapseReady and U.root:GetLeft()==420 and U.root:GetTop()==650 and click(1)=="/targetexact После Перетаскивания","full-window drag reattaches the working collapse bridge at the saved position after combat")
    UIParent.GetCenter=oldCenter
    for key,value in pairs(saved) do S.db[key]=value end
    instanceType=savedInstance;entities={};U.root.mouseOver=false;U.frozen=nil;event("PLAYER_ENTERING_WORLD");U:Layout();S.Refresh()
end

-- 0.12: background observation is a presentation/alert mode. It does not
-- disable scanning, rewrite saved search, or turn social history into danger.
do
    local U=S.UI
    local saved={}
    for _,key in ipairs({"enabled","quietBG","background","profile","filter","sound","banners","rememberJournal","autoHeight","scale","x","y"}) do saved[key]=S.db[key] end
    local savedInstance=instanceType
    combat=false;instanceType="none";S.Context:Snooze(0)
    S.db.enabled=true;S.db.quietBG=false;S.db.background=false;S.db.profile="all";S.db.filter="Путник"
    S.db.sound=true;S.db.banners=true;S.db.rememberJournal=true;S.db.autoHeight=true;S.db.scale=1;S.db.x=-220;S.db.y=300
    U.root.mouseOver=false;U.frozen=nil;U.preview=false;entities={};event("PLAYER_REGEN_ENABLED");event("PLAYER_ENTERING_WORLD")
    entities.nameplate1=enemy("Player-Background-Ordinary","Обычный","Путник")
    entities.nameplate2=enemy("Player-Background-Favorite","Знакомый","Путник")
    S.Relations.Set("Знакомый Путник","favorite",true)
    S.Detection.Discover();S.Refresh()
    local held=U.rows[1];hoverRow(held,held.hit)
    S.Panels.banner:Hide();local quietSounds=soundCount
    U.backgroundButton.scripts.OnClick()
    local function parked()
        return U.root:GetBottom()*U.root:GetEffectiveScale()>UIParent:GetHeight()*UIParent:GetEffectiveScale()
    end
    check(S.db.background and S.db.profile=="all" and S.db.filter=="Путник" and parked() and not U.collapseBar:IsShown(),"background removes both ordinary roster and strip while retaining the chosen alert profile and search")
    check(not held.record and click(1)==nil and not U.hoverTooltip and not GameTooltip:IsShown(),"enabling background under a hovered ordinary player immediately removes its tooltip and actionable identity")
    check(soundCount==quietSounds and not S.Panels.banner:IsShown(),"enabling background does not manufacture an alert for already observed people")
    U.root.mouseOver=false;held.hit.mouseOver=false;U.frozen=nil
    entities.nameplate3=enemy("Player-Background-New","Новый","Путник")
    event("NAME_PLATE_UNIT_ADDED","nameplate3")
    check(S.TestHooks.state.activeCount==3 and S.Memory.Get("Новый Путник").encounters==1 and #S.Memory.Episodes("Новый Путник")>0 and parked(),"hidden background mode still discovers players and writes actual encounter history")
    check(soundCount==quietSounds and not S.Panels.banner:IsShown(),"ordinary arrivals and favorite relations never wake or sound in background mode")
    local recorded=S.Relations.RecordDeath({id="background-old-death",name="Знакомый Путник",sourceGUID="Player-Background-Favorite",victimGUID="Player-Background-Victim",victimName="Наш Персонаж",source="death_recap",at=GetServerTime()-100})
    S.Refresh()
    check(recorded and S.Relations.Has("Знакомый Путник","killed") and parked() and not U.collapseBar:IsShown(),"historical confirmed death evidence alone cannot wake background observation")
    check(not S.Features.IsDanger({active=false,name="Знакомый Путник",targetsMe=true}) and not S.Features.IsDanger({active=true,demo=true,name="Пример Игрок",targetsMe=true}) and not S.Features.IsDanger({active=true,name=secret,targetsMe=true}),"stale demo and unavailable identities cannot qualify as current danger")

    combat=true;event("PLAYER_REGEN_DISABLED")
    entities.nameplate4=enemy("Player-Background-Target","Смотрящий","Игрок");entities.nameplate4.targetsMe=true
    event("NAME_PLATE_UNIT_ADDED","nameplate4")
    check(not U.collapsed and not parked() and not U.collapseBar:IsShown() and U.rows[1].record.name=="Смотрящий Игрок" and not U.rows[2].record and click(1)=="/targetexact Смотрящий Игрок","current targeting wakes exactly the danger row during combat despite a nonmatching saved search")
    check(S.db.filter=="Путник" and S.db.profile=="all" and S.TestHooks.state.activeCount==4,"danger-only display leaves ordinary observations search and alert profile intact")
    held=U.rows[1];hoverRow(held,held.hit);entities.nameplate4.targetsMe=false;S.Refresh()
    check(parked() and not U.collapseBar:IsShown() and not held.record and click(1)==nil and not U.hoverTooltip,"last hovered danger losing its current target relation hides immediately without retaining an actionable stale identity")
    check(S.Relations.Has("Смотрящий Игрок","targeted") and parked(),"remembered prior targeting does not keep background awake")
    U.root.mouseOver=false;held.hit.mouseOver=false;U.frozen=nil
    entities.nameplate5=enemy("Player-Background-Watch","Помеченный","Игрок");event("NAME_PLATE_UNIT_ADDED","nameplate5")
    S.Features.ToggleWatch({name="Помеченный Игрок"})
    check(not parked() and U.rows[1].record.name=="Помеченный Игрок" and not U.rows[2].record and click(1)=="/targetexact Помеченный Игрок" and S.db.filter=="Путник","an explicitly watched live player wakes background without making matching ordinary players visible")
    held=U.rows[1];hoverRow(held,held.hit);S.Features.ToggleWatch({name="Помеченный Игрок"})
    check(parked() and not U.hoverTooltip and not held.record and click(1)==nil,"removing the last watched danger under the pointer hides its surface immediately")
    U.root.mouseOver=false;held.hit.mouseOver=false;U.frozen=nil
    S.Features.ToggleWatch({name="Помеченный Игрок"});entities.nameplate5=nil;S.Refresh()
    check(S.TestHooks.state.staleCount==1 and S.Memory.Presence("Помеченный Игрок").state=="stale" and parked() and not U.collapseBar:IsShown(),"a watched sixty-second snapshot stays in memory but never keeps background UI awake")

    S.Command("background off")
    check(not S.db.background and not parked() and U.rows[1].record.name:find("Путник",1,true) and S.db.filter=="Путник" and S.db.profile=="all","leaving background restores the original matching ordinary roster and search")
    S.Command("background nonsense")
    check(not S.db.background and S.db.filter=="Путник","invalid background command leaves the chosen mode and search untouched")
    S.Command("background toggle");S.Command("background on")
    check(S.db.background and parked() and S.db.filter=="Путник" and S.db.profile=="all","explicit background on is idempotent after toggle and preserves saved view preferences")
    S.Command("settings")
    check(S.Panels.settings:IsShown() and parked() and not U.collapseBar:IsShown(),"settings remain explicitly accessible while both background surfaces are absent")
    S.Panels.settings:Hide()

    quietSounds=soundCount;S.Panels.banner:Hide();S.db.quietBG=true;instanceType="pvp";S.Refresh()
    entities.nameplate6=enemy("Player-Background-Quiet","Тихая","Угроза");entities.nameplate6.targetsMe=true
    event("NAME_PLATE_UNIT_ADDED","nameplate6")
    check(S.Context.quiet and parked() and not U.collapseBar:IsShown() and soundCount==quietSounds and not S.Panels.banner:IsShown() and click(1)==nil,"quiet battleground context suppresses background danger surfaces and alerts while detection continues")
    check(S.Memory.Get("Тихая Угроза").encounters==1,"quiet background still records a real observed danger in the journal")
    S.Command("off")
    check(not S.db.enabled and parked() and not U.collapseBar:IsShown() and soundCount==quietSounds and click(1)==nil,"off takes precedence over background danger without forcing an alert")
    S.Command("on");S.Context:Snooze(5);instanceType="none";S.Refresh()
    check(S.Context:Muted() and not parked() and U.rows[1].record.name=="Тихая Угроза" and click(1)=="/targetexact Тихая Угроза" and soundCount==quietSounds and not S.Panels.banner:IsShown(),"snooze stays active when real danger becomes visible and never forces a sound or banner")
    S.Context:Snooze(0);entities.nameplate6.targetsMe=false;S.Refresh()
    check(parked() and not U.collapseBar:IsShown(),"background returns to no visible surfaces as soon as the last current danger ends")
    S.Command("background off");entities={};event("PLAYER_ENTERING_WORLD")
    U.collapseBackground.scripts.OnClick()
    check(S.db.background and S.db.enabled and parked() and not U.collapseBar:IsShown() and S.db.filter=="Путник" and S.db.profile=="all","the empty strip's minimize control enters background without disabling observation or changing search and profile")

    combat=false;event("PLAYER_REGEN_ENABLED")
    S.db.watchlist["Помеченный Игрок"]=nil;S.Relations.Forget("Знакомый Путник")
    for key,value in pairs(saved) do S.db[key]=value end
    instanceType=savedInstance;entities={};U.root.mouseOver=false;U.frozen=nil;S.Panels.banner:Hide();event("PLAYER_ENTERING_WORLD");U:Layout();S.Refresh()
end

-- Empty PvE roster: the protected target window leaves the viewport instead of
-- becoming an invisible click surface, and returns when a real player appears.
do
    local U=S.UI
    local saved={}
    for _,key in ipairs({"enabled","quietBG","autoHeight","rows","compact","combatRows","combatCompact","x","y","scale","filter","locked"}) do saved[key]=S.db[key] end
    local savedInstance=instanceType
    combat=false;instanceType="none";S.Context:Snooze(0)
    S.db.enabled=true;S.db.quietBG=false;S.db.autoHeight=false;S.db.rows=6;S.db.compact=false
    S.db.combatRows=5;S.db.combatCompact=false;S.db.x=-220;S.db.y=230;S.db.scale=1;S.db.filter="";S.db.locked=false
    U.root.mouseOver=false;U.root.left=nil;U.root.top=nil;U.frozen=nil;U.preview=false
    for _,row in ipairs(U.rows) do row.hit.mouseOver=false;row.shield.mouseOver=false end
    entities={};event("PLAYER_REGEN_ENABLED");event("PLAYER_ENTERING_WORLD")
    local function parked()
        return U.root:GetBottom()*U.root:GetEffectiveScale()>UIParent:GetHeight()*UIParent:GetEffectiveScale()
    end
    local function atSavedPosition()
        local x,y=UIParent:GetCenter()
        local ratio=UIParent:GetEffectiveScale()/U.root:GetEffectiveScale()
        return math.abs(U.root:GetLeft()-(x*ratio+S.db.x))<0.01 and math.abs(U.root:GetTop()-(y*ratio+S.db.y))<0.01
    end
    check(U.collapseReady and U.collapsed and U.collapseBar:IsShown() and U.collapseBar:GetHeight()==36,"empty roster uses a small visible strip with its geometry channel ready")
    check(parked(),"the entire empty target window is physically above the viewport, not transparent over the game")
    check(U.collapseBar.parent==UIParent and not U.collapseBar.protected and U.collapseBridge.mouseEnabled==false and U.collapseBridge.mouseWheelEnabled~=true,"strip is independent of protected rows and the private bridge cannot intercept mouse input")
    local stripPoint=U.collapseBar.points.TOPLEFT
    check(stripPoint and stripPoint.relative==UIParent and stripPoint.point=="CENTER" and stripPoint.x==S.db.x and stripPoint.y==S.db.y,"empty strip occupies the user's saved roster location")
    local stripGrip
    for _,frame in ipairs(frames) do if frame.parent==U.collapseBar and frame.scripts.OnDragStart then stripGrip=frame;break end end
    check(stripGrip~=nil,"the empty strip has a usable independent drag handle")
    stripGrip.scripts.OnDragStart();U.collapseBar.left=350;U.collapseBar.top=700;stripGrip.scripts.OnDragStop()
    U.collapseBar.left=nil;U.collapseBar.top=nil
    check(not U.dragging and not U.collapseBar.moving and S.db.x==-150 and S.db.y==300 and U.collapsed and parked(),"moving the empty strip saves its visible position without saving the parked window offset")
    U.preview=true;S.Refresh()
    check(not U.collapsed and not U.collapseBar:IsShown() and U.rows[1].record.demo and click(1)==nil,"explicit demonstration stays visible without exposing real targeting")
    U.preview=false;S.Refresh()

    entities.target={guid="Creature-PvE",player=false,visible=true,first="Пеплогривый",last="Кабан",hostile=true}
    combat=true;event("PLAYER_REGEN_DISABLED")
    check(#S.TestHooks.state.list==0 and U.collapsed and U.collapseBar:IsShown() and parked(),"NPC combat cannot expand a roster with zero players")
    stripGrip.scripts.OnDragStart()
    check(not U.dragging and not U.collapseBar.moving,"combat cannot start a drag of the independent strip")
    entities.nameplate1=enemy("Player-Collapse-One","Пришедший","Игрок")
    event("NAME_PLATE_UNIT_ADDED","nameplate1")
    check(not U.collapsed and not U.collapseBar:IsShown() and atSavedPosition(),"a newly observed player restores the whole roster at its original position during the same combat")
    check(U.root:GetHeight()==U.TOP+5*U.ROW+U.BOTTOM and click(1)=="/targetexact Пришедший Игрок","expansion restores configured full combat capacity and the exact manual target payload")
    S.Features.SetFilter("Ничего не найдено")
    check(not U.collapsed and U.clearFilter:IsShown() and U.subtitle.text=="Показано 0 из 1" and click(1)==nil,"search hiding a real player is not mistaken for an empty observation roster")
    U.clearFilter.scripts.OnClick()
    check(not U.collapsed and click(1)=="/targetexact Пришедший Игрок","clearing a zero-match filter restores the exact player during combat")

    local held=U.rows[1];hoverRow(held,held.hit)
    entities.nameplate1=nil;S.Refresh()
    local lost=S.TestHooks.state.byId["name:Пришедший Игрок"].lostAt
    check(U.collapsed and parked() and not held.record and S.TestHooks.state.staleCount==1 and click(1)==nil,"last hovered combat player losing live data immediately collapses while retaining its untargetable snapshot")
    now=lost+59.9;S.Refresh()
    check(U.collapsed and parked() and S.TestHooks.state.staleCount==1,"last snapshot remains in memory through 59.9 seconds without reopening the combat roster")
    now=lost+60;S.Refresh()
    check(U.collapsed and parked() and S.TestHooks.state.staleCount==0 and not held.record and click(1)==nil,"at sixty seconds the last snapshot expires and all target surfaces leave the viewport even under hover")
    check(not U.hoverTooltip and not GameTooltip:IsShown(),"expiry and collapse remove the old player's floating tooltip")
    U.root.mouseOver=false;held.hit.mouseOver=false;U.frozen=nil

    S.db.quietBG=true;instanceType="pvp";S.Refresh()
    check(S.Context.quiet and not U.collapseBar:IsShown() and parked() and click(1)==nil,"quiet battleground context also hides the empty strip without exposing parked target rows")
    instanceType="none";S.Refresh()
    check(U.collapseBar:IsShown() and U.collapsed,"leaving a quiet battleground restores the empty strip")
    S.Command("off")
    check(not U.collapseBar:IsShown() and click(1)==nil,"disabling observation suppresses the strip as well as targeting during combat")
    S.Command("on")
    check(U.collapseBar:IsShown() and U.collapsed,"reenabling an empty roster returns the strip without opening reserved combat rows")
    S.Context:Snooze(5);S.Refresh()
    check(S.Context:Muted() and U.collapseBar:IsShown(),"alert snooze keeps the empty observation strip available")
    entities.nameplate2=enemy("Player-Collapse-Two","Следующий","Игрок")
    event("NAME_PLATE_UNIT_ADDED","nameplate2")
    check(S.Context:Muted() and not U.collapsed and atSavedPosition() and click(1)=="/targetexact Следующий Игрок","a new player expands the roster during snooze without cancelling silence or manual targeting")
    S.Context:Snooze(0);combat=false;event("PLAYER_REGEN_ENABLED")
    check(U.visibleSlots==6 and U.root:GetHeight()==U.TOP+6*U.ROW+U.BOTTOM and not S.db.autoHeight and not S.db.compact and S.db.combatRows==5 and not S.db.combatCompact,"automatic empty collapse never rewrites full fixed-height layout preferences")

    entities={};event("PLAYER_ENTERING_WORLD")
    S.db.compact=true;S.db.combatCompact=true;S.db.combatRows=3;U:Layout();S.Refresh()
    combat=true;event("PLAYER_REGEN_DISABLED")
    check(U.collapsed and parked(),"compact combat configuration also keeps an empty roster parked")
    entities.nameplate3=enemy("Player-Collapse-Three","Компактный","Игрок")
    event("NAME_PLATE_UNIT_ADDED","nameplate3")
    check(not U.collapsed and U.root:GetHeight()==U.TOP+3*U.COMPACT_ROW+U.BOTTOM and click(1)=="/targetexact Компактный Игрок","unparking restores compact combat rows without altering their exact targeting")

    -- For edge geometry use the real client relationship between screen bounds
    -- and center; retain the older fixture's center convention elsewhere.
    combat=false;event("PLAYER_REGEN_ENABLED")
    local previousCenter=rawget(UIParent,"GetCenter")
    local beforeX,beforeY,beforeScale=S.db.x,S.db.y,S.db.scale
    UIParent.GetCenter=function(self) return self:GetWidth()/2,self:GetHeight()/2 end
    S.db.x=10000;S.db.y=-10000;S.db.scale=1.25;U:Layout();S.Refresh()
    local scale=U.root:GetEffectiveScale()
    check(U.root:GetLeft()*scale>=0 and U.root:GetRight()*scale<=UIParent:GetWidth()+0.01 and U.root:GetBottom()*scale>=-0.01 and U.root:GetTop()*scale<=UIParent:GetHeight()+0.01,"scaled full window near the bottom right expands within the screen without requiring a saved empty margin")
    entities={};event("PLAYER_ENTERING_WORLD")
    local edgeLeft,edgeBottom=U.collapseBar:GetLeft(),U.collapseBar:GetBottom()
    check(U.collapsed and parked() and U.collapseBar:GetBottom()*scale>=0 and U.collapseBar:GetRight()*scale<=UIParent:GetWidth()+0.01,"scaled empty strip stays visible while every reserved row is parked off screen")
    combat=true;event("PLAYER_REGEN_DISABLED")
    entities.nameplate3=enemy("Player-Collapse-Edge","Край","Экрана")
    event("NAME_PLATE_UNIT_ADDED","nameplate3")
    check(not U.collapsed and math.abs(U.root:GetLeft()-edgeLeft)<0.01 and math.abs(U.root:GetBottom()-edgeBottom)<0.01 and U.root:GetBottom()*scale>=0 and click(1)=="/targetexact Край Экрана","new combat observation expands above the scaled strip position without extending below the screen")
    combat=false;event("PLAYER_REGEN_ENABLED")
    S.db.autoHeight=true;U:Layout();S.Refresh()
    local originalTop=U.root:GetTop()
    hoverRow(U.rows[1],U.rows[1].hit)
    entities.nameplate4=enemy("Player-Edge-New","Другой","Игрок");entities.nameplate4.targetsMe=true
    event("NAME_PLATE_UNIT_ADDED","nameplate4")
    check(U.visibleSlots==1 and U.root:GetTop()==originalTop and click(1)=="/targetexact Край Экрана"
        and U.threatChoice.name=="Другой Игрок","near the bottom, auto-fit keeps the hovered target still and signals the offscreen arrival")
    U.rows[1].hit.mouseOver=false;U.root.mouseOver=false;S.Refresh()
    check(U.visibleSlots==2 and U.root:GetTop()>originalTop and not U.threatChoice,"leaving the edge roster releases deferred upward growth")
    U.headerArea.mouseOver=true;U.root.mouseOver=true
    entities.nameplate5=enemy("Player-Edge-Manual","Пятый","Игрок");entities.nameplate5.targetsMe=true
    event("NAME_PLATE_UNIT_ADDED","nameplate5")
    check(U.visibleSlots==2 and U.threatChoice and U.threatChoice.name=="Пятый Игрок","threat below edge stays available from the shortcut while the pointer holds the header")
    local refresh,scans=S.Refresh,0
    S.Refresh=function() scans=scans+1;return refresh() end
    local jumped=U:JumpToThreat()
    S.Refresh=refresh
    check(jumped and scans==1 and U.visibleSlots==3 and U.rows[3].record.name=="Пятый Игрок"
        and click(3)=="/targetexact Пятый Игрок" and not U.threatChoice,"explicit threat navigation reveals the requested row in one scan at the bottom edge")
    U.headerArea.mouseOver=false;U.root.mouseOver=false
    S.db.autoHeight=false
    UIParent.GetCenter=previousCenter;S.db.x=beforeX;S.db.y=beforeY;S.db.scale=beforeScale;U:Layout();S.Refresh()
    combat=true;event("PLAYER_REGEN_DISABLED")

    -- A refusal belongs to this optional layout capability, never to name transport.
    -- Simulate the synchronous client event (the setter itself does not throw).
    entities={};event("PLAYER_ENTERING_WORLD")
    collapsePaddingTarget=U.collapseBridge
    collapsePaddingCallback=function()
        eventFrame.scripts.OnEvent(eventFrame,"ADDON_ACTION_FORBIDDEN","Gankmark","GameTooltip:SetPadding()")
    end
    entities.nameplate4=enemy("Player-Collapse-Recovery","После","Отказа")
    event("NAME_PLATE_UNIT_ADDED","nameplate4")
    check(not U.collapseReady and U.collapseRecoveryPending and not S.Click.failed and U.collapseBar:IsShown() and U.collapseLabel.text:find("1",1,true),"synchronous collapse-channel refusal preserves targeting capability and reports the new player's count on the independent strip")
    check(parked() and click(1)==nil and U.rows[1].shield:IsShown(),"failed unpark cannot leave an invisible actionable target or pretend its row was restored")
    local rejected=collapsePaddingRejections;S.Refresh();S.Refresh()
    check(collapsePaddingRejections==rejected,"a denied optional layout channel is not repeatedly probed on refresh")
    collapsePaddingTarget=nil;collapsePaddingCallback=nil
    combat=false;event("PLAYER_REGEN_ENABLED")
    check(not U.collapseRecoveryPending and not U.collapsed and not U.collapseBar:IsShown() and U.root:IsShown() and atSavedPosition() and click(1)=="/targetexact После Отказа","after combat a denied channel recovers through ordinary layout with the correct player and saved position")
    entities={};event("PLAYER_ENTERING_WORLD")
    check(not U.collapsed and U.root:IsShown() and not U.collapseBar:IsShown(),"unsupported collapse capability keeps the original empty roster visible so later combat players can appear")
    combat=true;event("PLAYER_REGEN_DISABLED")
    entities.nameplate5=enemy("Player-Collapse-Fallback","Обычный","Режим")
    event("NAME_PLATE_UNIT_ADDED","nameplate5")
    check(U.root:IsShown() and atSavedPosition() and click(1)=="/targetexact Обычный Режим" and not S.Click.failed,"future combat remains usable after collapse transport has been disabled")

    -- With the optional bridge unavailable, automatic fitting must still leave
    -- room for newly occupied rows and the larger preconfigured combat window.
    combat=false;event("PLAYER_REGEN_ENABLED")
    local fallbackCenter=rawget(UIParent,"GetCenter")
    UIParent.GetCenter=function(self) return self:GetWidth()/2,self:GetHeight()/2 end
    entities={};event("PLAYER_ENTERING_WORLD")
    S.db.rows=8;S.db.combatRows=8;S.db.compact=false;S.db.combatCompact=false;S.db.autoHeight=true;S.db.scale=1;S.db.x=-10000;S.db.y=-10000
    U:Layout();S.Refresh()
    check(U.collapseDisabled and U.root:IsShown() and U.visibleSlots==1 and U.root:GetBottom()>=0,"disabled-channel fallback keeps its informative empty row on screen near a saved bottom corner")
    for i=1,4 do entities["nameplate"..i]=enemy("Player-Fallback-Grow"..i,"Запас"..i,"Игрок");entities["nameplate"..i].distance=i;event("NAME_PLATE_UNIT_ADDED","nameplate"..i) end
    check(U.visibleSlots==4 and U.root:GetBottom()>=0 and U.root:GetTop()<=UIParent:GetHeight() and click(4)=="/targetexact Запас4 Игрок","fallback growth from empty to four observed players stays fully on screen with correct row targets")
    combat=true;event("PLAYER_REGEN_DISABLED")
    check(U.root:GetHeight()==U.TOP+8*U.ROW+U.BOTTOM and U.root:GetBottom()>=0 and U.root:GetTop()<=UIParent:GetHeight() and click(1)=="/targetexact Запас1 Игрок" and click(4)=="/targetexact Запас4 Игрок","fallback reserves enough visible room for all eight configured combat rows without losing exact targets")
    combat=false;event("PLAYER_REGEN_ENABLED");UIParent.GetCenter=fallbackCenter

    combat=false;event("PLAYER_REGEN_ENABLED")
    for key,value in pairs(saved) do S.db[key]=value end
    instanceType=savedInstance;entities={};U.root.mouseOver=false;U.frozen=nil;event("PLAYER_ENTERING_WORLD");U:Layout();S.Refresh()
end

-- An unsupported optional layout channel still explains an unavoidable
-- protected Show deferral rather than silently leaving an enabled addon blank.
do
    combat=false;event("PLAYER_REGEN_ENABLED");instanceType="none"
    S.db.background=false;S.db.quietBG=false;S.Features.SetFilter("")
    entities={};event("PLAYER_ENTERING_WORLD")
    entities.nameplate1=enemy("Player-Audit-Fallback","Ожидание","Окна");event("NAME_PLATE_UNIT_ADDED","nameplate1")
    check(S.UI.collapseDisabled and S.UI.root:IsShown(),"deferred-visibility fixture uses the already refused optional bridge")
    S.Command("off")
    check(not S.UI.root:IsShown() and not S.UI.collapseBar:IsShown(),"unsupported inactive root is actually hidden outside combat")
    combat=true;event("PLAYER_REGEN_DISABLED");S.Command("on")
    check(not S.UI.root:IsShown() and S.Context.visibilityPending and S.UI.collapseBar:IsShown() and S.UI.collapseLabel.text=="После боя" and click(1)==nil,"fallback combat enable exposes a truthful independent status strip without invisible target clicks")
    local noticeCount=#messages;S.Refresh();S.Refresh()
    check(#messages==noticeCount,"deferred-visibility notice is not repeated on every refresh")
    combat=false;event("PLAYER_REGEN_ENABLED")
    check(S.UI.root:IsShown() and not S.UI.collapseBar:IsShown() and not S.Context.visibilityPending and click(1)=="/targetexact Ожидание Окна","deferred root restores exact target actions after combat and dismisses the temporary strip")
end

-- Screenshot regressions: branded compact status and mutually exclusive main
-- reading windows. Native font rasterization and visual layers still need WoW.
do
    local U,P,B=S.UI,S.Panels,S.Book
    local left,right=U.collapseLabel.points.TOPLEFT,U.collapseLabel.points.TOPRIGHT
    check(left and left.relative==U.collapseTitle and left.point=="TOPRIGHT" and left.x>=8,
        "compact status begins after the actual brand with a visible gap")
    check(right and right.relative==U.collapseSound and right.point=="TOPLEFT" and right.x<=-8,
        "compact status ends before sound controls instead of crossing buttons")
    local oldWidth=S.db.width
    for _,width in ipairs({340,380,520}) do
        S.Command("width "..width)
        check(U.collapseBar:GetWidth()==width and U.collapseLabel.w==nil,
            "compact status remains anchor-bounded at supported width "..width)
    end
    S.Command("width "..oldWidth)
    local function primaryCount()
        local count=B.root and B.root:IsShown() and 1 or 0
        for _,w in ipairs(P.windows or {}) do if w.primaryPanel and w:IsShown() then count=count+1 end end
        return count
    end
    local name="Ожидание Окна"
    P:BuildSettings();P.settings:Show()
    check(primaryCount()==1 and not B.root:IsShown(),"settings open replaces the existing main reading window")
    B:Open(name);B:EditRecollection();B.memoryEdit:SetText("Черновик воспоминания до перехода")
    local draftKey=B.memoryKey
    P.settings:Show()
    check(primaryCount()==1 and not B.memoryEditor:IsShown() and B.drafts[draftKey]=="Черновик воспоминания до перехода",
        "switching to settings closes the book editor while retaining its unsaved draft")
    B:Open(name);B:EditRecollection()
    check(B.memoryEdit:GetText()=="Черновик воспоминания до перехода","returning to the dossier restores the dated-memory draft")
    B:CloseRecollection()
    P:ShowNote(name);P.noteEdit:SetText("Личная заметка до перехода")
    P.settings:Show();B:Open(name)
    check(P.noteWindow:IsShown() and P.noteEdit:GetText()=="Личная заметка до перехода" and primaryCount()==1,
        "main-window navigation leaves a separate personal-note overlay and its text intact")
    P.noteWindow:Hide();P:ShowNote(name)
    check(P.noteEdit:GetText()=="Личная заметка до перехода","ordinary note close and reopen retains the draft after navigation")
    P.noteWindow:Hide()
    combat=true;event("PLAYER_REGEN_DISABLED")
    local targetBefore=click(1)
    local opens={
        {"journal",function() S.Command("journal") end},
        {"demo",function() S.Command("booktest") end},
        {"dossier",function() B:Open(name) end},
        {"toggle reopen",function() B:Toggle() end},
        {"favorites",function() S.Command("favorites") end},
        {"watchlist",function() S.Command("watchlist") end},
    }
    for _,item in ipairs(opens) do
        P.settings:Show();item[2]()
        check(primaryCount()==1 and B.root:IsShown() and not P.settings:IsShown(),
            "book "..item[1].." hides settings through every opening path during combat")
    end
    S.Command("tags")
    check(primaryCount()==1 and P.settings:IsShown() and not B.root:IsShown(),"direct tags command also replaces the open book")
    S.Command("archive")
    check(primaryCount()==1 and P.logWindow:IsShown() and not P.settings:IsShown(),"technical archive participates in the same main-window policy")
    S.Command("diagnose")
    check(primaryCount()==1 and P.diagnosisWindow:IsShown() and not P.logWindow:IsShown(),"diagnostics replaces the archive without interleaving")
    S.Command("settings")
    check(primaryCount()==1 and P.settings:IsShown() and not P.diagnosisWindow:IsShown(),"settings toggle replaces diagnostics")
    check(not S.Click.failed and targetBefore~=nil and click(1)==targetBefore,"reading-window navigation never mutates the protected roster target")
    P.settings:Hide();B:Hide();combat=false;event("PLAYER_REGEN_ENABLED")
end

-- Minimap commands change presentation without resetting observation or notes.
do
    local negative=S.Settings({minimap=false,minimapAngle=-450,minimapRadius=99})
    check(not negative.minimap and negative.minimapAngle==270 and negative.minimapRadius==40,"minimap settings preserve visibility, wrap angles and bound offset")
    local invalid=S.Settings({minimap="off",minimapAngle=0/0,minimapRadius=math.huge})
    check(invalid.minimap and invalid.minimapAngle==225 and invalid.minimapRadius==10,"invalid minimap values recover to finite defaults")
    local oldBackground,oldEnabled=S.db.background,S.db.enabled
    local note=S.db.notes["Ожидание Окна"]
    S.db.minimap=false;S.Panels.settings:Show()
    S.Command("minimize")
    check(S.db.background and S.db.minimap and not S.Panels.settings:IsShown(),"minimize restores the icon and closes settings into background mode")
    check(S.db.enabled==oldEnabled and S.db.notes["Ожидание Окна"]==note,"minimize preserves observation state and authored notes")
    S.Command("minimap off")
    check(not S.db.minimap and S.db.background and S.db.enabled==oldEnabled,"hiding the icon is independent from observing and background mode")
    S.Command("minimapgap 25")
    check(S.db.minimapRadius==25 and S.Panels.minimapGapControl.committed==25,"icon offset command synchronizes its settings control")
    S.Command("minimapgap nan")
    check(S.db.minimapRadius==25,"invalid offset input leaves the previous setting intact")
    S.db.minimapAngle=310;local x,y=S.db.x,S.db.y
    S.Command("minimap reset")
    check(S.db.minimap and S.db.minimapAngle==225 and S.db.minimapRadius==10 and S.db.x==x and S.db.y==y,"reset icon restores only its own placement and visibility")
    S.Command("background off")
    check(not S.db.background and S.db.enabled==oldEnabled,"returning the roster does not enable disabled observation implicitly")
    S.Command("off");S.Command("minimize")
    check(not S.db.enabled and S.db.background and S.db.minimap,"minimizing while observation is disabled preserves the explicit off choice")
    S.Command(oldEnabled and "on" or "off");S.Command(oldBackground and "background on" or "background off")
end

-- Statistics is a read-only primary panel, including in combat.
do
    local A=S.StatisticsUI
    check(A and not A.root,"statistics stays unbuilt during ordinary observation")
    local memory,relations,notes=S.db.memory,S.db.relations,S.db.notes
    local enabled,background=S.db.enabled,S.db.background
    S.Command("settings");S.Command("stats")
    check(A.root:IsShown() and not S.Panels.settings:IsShown() and not S.Book.root:IsShown(),"stats command replaces settings and journal")
    check(S.db.memory==memory and S.db.relations==relations and S.db.notes==notes and S.db.enabled==enabled and S.db.background==background,"reading statistics preserves saved records and observation settings")
    S.Command("journal")
    check(not A.root:IsShown() and S.Book.root:IsShown(),"journal replaces statistics")
    S.Book.tabStatistics:GetScript("OnClick")(S.Book.tabStatistics)
    check(A.root:IsShown() and not S.Book.root:IsShown(),"journal statistics button opens the shared statistics window")
    combat=true;event("PLAYER_REGEN_DISABLED")
    local failed=S.Click.failed
    S.Command("settings");S.Panels.statisticsButton:GetScript("OnClick")(S.Panels.statisticsButton)
    check(A.root:IsShown() and not S.Panels.settings:IsShown() and S.Click.failed==failed,"statistics can open in combat without touching protected controls")
    S.Command("minimize")
    check(not A.root:IsShown(),"minimize also closes the statistics reading panel")
    S.Command(background and "background on" or "background off")
    combat=false;event("PLAYER_REGEN_ENABLED")
end

-- Real Core/model/runtime/roster sequence: a failed fresh scan cannot leave
-- old data selectable or labelled live while the bounded retry is pending.
do
    assert(loadfile(base.."/Runtime.lua"))("Gankmark",S)
    for unit in pairs(entities) do entities[unit]=nil end
    for unit in pairs(S.Detection.plates) do S.Detection.plates[unit]=nil end
    S.Model.Clear(S.TestHooks.state);S.UI.root.mouseOver=false
    S.db.enabled=true;S.db.background=false;S.db.filter="";S.db.profile="all"
    S.Context.snoozeUntil=nil;S.Context.quiet=false
    entities.nameplate1=enemy("Player-BEFORE-ERROR","До","Ошибки")
    event("NAME_PLATE_UNIT_ADDED","nameplate1")
    check(S.UI.rows[1].record.name=="До Ошибки" and click(1)=="/targetexact До Ошибки","failure fixture starts with a selectable exact observed identity")
    local memory,notes,relations=S.db.memory,S.db.notes,S.db.relations
    local noteName="Заметка При Сбое";S.db.notes[noteName]="Не терять эту запись"
    local alphaRegions={S.UI.rows[1].iconPlate,S.UI.rows[1].classFallback,S.UI.rows[1].bar,S.UI.rows[1].rail}
    for _,region in ipairs(alphaRegions) do region.SetAlpha=function(self,value) self.observedAlpha=value end end
    local modelRefresh,render=S.Model.Refresh,S.UI.Render
    local attempts=0
    S.Model.Refresh=function() attempts=attempts+1;error("injected model failure") end
    combat=true;updateDrivers()
    local messagesBefore=#messages
    S.Refresh()
    check(S.UI.observationUnavailable and S.Runtime.failures.model and attempts==1,"model error enters explicit transient roster degradation")
    check(not S.UI.rows[1].record and not S.UI.rows[1].ready and click(1)==nil,"old observed identity is removed from presentation and existing shield blocks its click")
    check(S.UI.rows[1].range.text=="" and S.UI.rows[1].hpText.text=="" and S.UI.rows[1].percent.text=="","failed scan leaves no old current range or health claim")
    for _,region in ipairs(alphaRegions) do check(region.observedAlpha==0,"failure hides obsolete roster decoration") end
    check(S.UI.collapseBar:IsShown() and S.UI.collapseLabel.text=="Сбой / Меню"
        and S.UI.footer.text=="Повтор автоматически / Меню > Диагностика","collapsed and fallback roster surfaces explain failure and diagnostics")
    check(S.Minimap:Summary().active==0 and not S.UI.threatChoice,"failure removes current certainty from minimap and hidden-threat shortcut")
    for _=1,10 do S.Refresh() end
    check(attempts==1 and #messages==messagesBefore+1 and click(1)==nil,"retry backoff keeps all clicks blocked without repeated probes or chat spam")
    check(S.db.memory==memory and S.db.notes==notes and S.db.relations==relations and S.db.notes[noteName]=="Не терять эту запись","error degradation does not reset saved tables or authored data")
    now=now+6;S.Refresh()
    check(attempts==2 and S.UI.observationUnavailable and not S.Runtime.failures["roster-unavailable"],"bounded retry failure keeps existing combat-safe shielding without a degradation-stage fault")
    S.Model.Refresh=modelRefresh
    entities.nameplate1=enemy("Player-AFTER-ERROR","После","Восстановления")
    S.UI.Render=function(...) render(...);error("injected render failure after rows updated") end
    now=now+6;S.Refresh()
    check(S.Runtime.failures.model.recovered and S.Runtime.failures.roster and S.UI.observationUnavailable and click(1)==nil,"model recovery alone cannot restore certainty when rendering then fails")
    check(S.Minimap:Summary().active==1,"a roster-only failure preserves independent fresh minimap observations")
    S.UI.Render=render;S.Refresh()
    check(S.UI.observationUnavailable and click(1)==nil,"render retry backoff cannot clear the failure status early")
    now=now+6;S.Refresh()
    check(not S.UI.observationUnavailable and S.Runtime.failures.roster.recovered
        and S.UI.rows[1].record.name=="После Восстановления" and click(1)=="/targetexact После Восстановления","fresh successful model plus render restores only the newly observed exact identity")
    check(S.UI.collapseLabel.text~="Сбой / Меню" or not S.UI.collapseBar:IsShown(),"successful recovery removes the transient error strip")
    check(S.UI.rangeHeader:IsShown(),"successful unfiltered recovery restores the range column heading")
    for _,region in ipairs(alphaRegions) do
        local nativeFallback=region==S.UI.rows[1].classFallback and S.UI.rows[1].nativeIcon
        check(nativeFallback and region.observedAlpha==0 or (not nativeFallback and region.observedAlpha and region.observedAlpha>0),
            "successful render restores live roster decoration alpha with native icon fallback policy")
        region.SetAlpha=nil
    end
    check(not S.Click.failed and S.db.notes[noteName]=="Не терять эту запись","recovery preserves protected transport state and authored notes")
    combat=false;event("PLAYER_REGEN_ENABLED")
end

-- Fail closed when a future client rejects the geometry technique.
combat=true;paddingFailure=true
entities.nameplate1=enemy("FAIL","Changed","Name")
event("NAME_PLATE_UNIT_ADDED","nameplate1")
check(S.Click.failed,"client mutation rejection captured")
for i=1,6 do check(click(i)==nil,"failed transport shielded row "..i) end

check(SLASH_GANKMARK1=="/gankmark" and SLASH_GANKMARK2=="/fsentry" and SlashCmdList.GANKMARK==S.Command,"new primary command and old macro alias use the same handler")
local retainedRelations=S.db.relations
S.Command("knownkillers off")
check(S.db.warnKnownKillers==false and S.db.relations==retainedRelations,"command disables only historic-killer warnings without deleting relationship data")
S.Command("knownkillers on")
check(S.db.warnKnownKillers==true and S.db.relations==retainedRelations,"command re-enables historic-killer warnings with the same saved evidence")
-- The client's own location snapshot is optional, public and clean.
do
    local oldReal,oldZone,oldSub=GetRealZoneText,GetZoneText,GetSubZoneText
    GetRealZoneText=function() return "  Азшара  " end
    GetZoneText=function() return "fallback" end
    GetSubZoneText=function() return " Храбростан " end
    local zone,sub=S.LocationSnapshot()
    check(zone=="Азшара" and sub=="Храбростан" and S.LocationText(zone,sub)=="Азшара / Храбростан","capture distinct clean zone and subzone labels")
    GetSubZoneText=function() return "Азшара" end
    zone,sub=S.LocationSnapshot();check(sub==nil and S.LocationText(zone,sub)=="Азшара","duplicate subzone label is omitted")
    GetRealZoneText=function() error("unavailable") end
    GetSubZoneText=function() return secret end
    zone,sub=S.LocationSnapshot();check(zone=="fallback" and sub==nil,"public zone fallback handles throwing and secret APIs")
    GetZoneText=nil;GetSubZoneText=function() return "orphan" end
    zone,sub=S.LocationSnapshot();check(zone==nil and sub==nil,"missing parent zone cannot misattribute orphan subzone")
    GetRealZoneText,GetZoneText,GetSubZoneText=oldReal,oldZone,oldSub
end
print("PASS: "..checks.." assertions; Lua ".._VERSION..". Client security and actual targeting remain untested.")
