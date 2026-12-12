-- Recent alerts through the real delivery policy and the Settings subtab.
local base=arg and arg[1] or "."
local checks,now=0,120
local function check(value,label) assert(value,label);checks=checks+1 end
local function contains(text,part) return text and text:find(part,1,true)~=nil end
local methods={}
function CreateFrame(kind,name,parent,template)
    assert(not template or not template:find("Secure"),"history has no secure action")
    return setmetatable({kind=kind,parent=parent,scripts={},shown=true},{__index=methods})
end
function methods:CreateTexture() return CreateFrame("Texture",nil,self) end
function methods:CreateFontString() return CreateFrame("FontString",nil,self) end
function methods:SetScript(key,value) self.scripts[key]=value end
function methods:SetText(text) self.text=text end
function methods:GetText() return self.text or "" end
function methods:SetAlpha(a) self.alpha=a end
function methods:SetAtlas(a) self.atlas=a end
function methods:GetWidth() return 1440 end
function methods:GetHeight() return 900 end
function methods:IsShown() return self.shown end
function methods:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function methods:Show() local old=self.shown;self.shown=true;if not old and self.scripts.OnShow then self.scripts.OnShow(self) end end
function methods:Hide() local old=self.shown;self.shown=false;if old and self.scripts.OnHide then self.scripts.OnHide(self) end end
for _,name in ipairs({"SetPoint","ClearAllPoints","SetSize","SetFont","SetJustifyH","SetWidth","SetHeight","SetWordWrap","SetTextColor",
    "SetColorTexture","SetTexCoord","SetAllPoints","SetBackdrop","SetBackdropColor","SetBackdropBorderColor","SetFrameStrata",
    "SetScale","SetClampedToScreen","EnableMouse","SetMovable","RegisterForDrag","SetOrientation","SetMinMaxValues","SetValueStep",
    "SetThumbTexture","SetAutoFocus","SetMaxLetters","SetTextInsets","SetValue"}) do methods[name]=function() end end
UIParent=CreateFrame("Frame")
GameTooltip={GetOwner=function(self) return self.owner end,SetOwner=function(self,owner) self.owner=owner end,
    SetText=function(self,text) self.title=text;self.lines={} end,AddLine=function(self,text) table.insert(self.lines,text) end,
    Hide=function(self) self.owner=nil end,Show=function() end}
C_Texture={GetAtlasInfo=function(atlas) if atlas=="classicon-mage" then return {} end end}
GetTime=function() return now end
date=function(format) assert(format=="%H:%M:%S");return "06:03:41" end
GetLocale=function() return "ruRU" end
local secret={}
issecretvalue=function(value) return value==secret end
local S={}
for _,file in ipairs({"Compat","Locale","LocaleCore","LocalePanels","LocaleBook","LocaleStats","LocaleRoster","LocaleAlerts",
        "LocaleRuntime","LocalePeople","LocaleMap","LocaleStealth","Context","Alerts","UI","Panels","AlertHistory"}) do
    assert(loadfile(base.."/"..file..".lua"))("Gankmark",S)
end
local A,H,P=S.Alerts,S.AlertHistory,S.Panels
S.db=S.Settings({language="enUS",banners=false,sound=false})
S.LayoutValue=function(key) return S.db[key] end
local opened,unavailable,lookups=nil,nil,0
S.Memory={Get=function(name) lookups=lookups+1;if name~=unavailable then return {name=name} end end}
S.Book={Open=function(_,name) opened=name end}
S.Locale:Initialize(S.db)
check(#S.Locale.conflicts==0,"history phrases are consistent with the English catalog")
local function click(control) control.scripts.OnClick(control) end
P:ShowRecentAlerts()
check(P.settings:IsVisible() and P.activeTab=="alerts" and P.activeAlertSection=="history","direct shortcut opens the recent-alert section")
check(H.emptyTitle:IsVisible() and H.emptyTitle.text=="No alerts this session","empty state uses the saved locale")
check(not H.rows[1]:IsVisible() and not H.next:IsVisible() and not H.prev:IsVisible(),"empty view has no active row or pager")
local second={name="Same Two",level=55,classFile="ROGUE",kind="new",knownKiller={count=3},rangeText="20 yd",note="private"}
local first={name="Same One",kind="target",rangeText="10-30",classFile="MAGE",targetsMe=true,level=59,note="private",id="guid",others={
    {name=second.name,kind=second.kind,context=second},
    {name="Same One",context={name="Same One"}},
    {name="Malformed",context={name="Different"}},
    {name="Same Three",context={name="Same Three",kind="return"}},
    {name=secret,context={name=secret}},
    {name="Sixth",context={name="Sixth"}},
}}
check(A:Deliver(false,"target","Combined",5,nil,first) and #H.entries==3,"accepted group snapshots unique matching public identities only")
check(H.entries[1].name=="Same One" and H.entries[2].name=="Same Two" and H.entries[3].name=="Same Three","primary then ranked companions")
check(not H.entries[1].note and not H.entries[1].id and not H.entries[1].others and not H.entries[2].note,"entries have no private payloads")
check(not H.entries[3].important and H.entries[2].important and H.entries[1].important,"each companion retains its own priority")
first.level=10;second.name="Mutated";second.knownKiller.count=888
check(H.entries[1].level==59 and H.entries[2].deaths==3 and H.entries[2].name=="Same Two","immutable scalar snapshots")
check(not A:Deliver(false,"target","Combined",5,nil,first) and H.serial==3,"duplicates stay out of history")
A:Deliver(true,"test","Demo",1,nil,{name="Demo"})
S.Context.quiet=true;A:Deliver(false,"other","Hidden",1,nil,{name="Hidden"});S.Context.quiet=false
S.db.profile="silent";A:Deliver(false,"quiet","Hidden",1,nil,{name="Hidden"});S.db.profile="all"
check(H.serial==3 and not S.db.alertHistory,"no preview, muted alert or persistent alert history")
P:SyncAlerts()
check(H.refresh.caption=="Refresh +3" and H.emptyTitle:IsVisible(),"new entries do not move the page under the pointer")
click(H.refresh)
check(H.rows[1].title.text=="Same One" and H.rows[1].clock.text=="06:03" and H.rows[1].icon.atlas=="classicon-mage","localized list includes local clock and class atlas")
check(H.rows[2].classFallback.alpha==1 and contains(H.rows[2].info.text,"Killed you before (3)") and contains(H.rows[2].info.text,"Rogue 55"),"class fallback, level and killer fact")
check(contains(H.rows[1].info.text,"10-30 yd") and not contains(H.rows[2].info.text,"yd yd"),"bounded intervals include a localized unit exactly once")
check(H.rows[3].info.text=="Repeat encounter","ordinary companion is not marked dangerous")
local before=lookups
for i=1,20 do P:SyncAlerts() end
check(lookups==before,"no archive lookups per idle tick")
click(H.importantButton);check(#H.important==2 and H.rows[2]:IsVisible() and not H.rows[3]:IsVisible(),"risk filter hides ordinary rows completely")
local row=H.rows[2]
row.scripts.OnEnter(row)
check(GameTooltip.title=="Same Two" and contains(table.concat(GameTooltip.lines),"same alert"),"hover shows the exact group companion")
for i=1,41 do H:Record({name="Player "..i,kind="new"},"new",now) end
P:SyncAlerts()
check(#H.entries==30 and H.entries[1].name=="Player 41" and H.entries[30].name=="Player 12","bounded newest-first session")
check(H.refresh.caption=="Refresh +30" and row.item.name=="Same Two","new notices cannot silently redirect a click")
click(row);check(opened=="Same Two" and not GameTooltip.owner,"opens exact secondary dossier after the underlying ring rolled over")
opened=nil;click(H.refresh)
check(H.emptyTitle:IsVisible() and H.emptyTitle.text=="No important alerts yet","refresh preserves explicit filter")
click(H.allButton);check(H.position.text=="1 / 6" and H.next:IsVisible(),"all six pages are available")
click(H.next);check(H.rows[1].item.name=="Player 36" and H.prev:IsVisible(),"next page identities")
H:Record({name="New Threat",kind="stealth"},"stealth",now)
H:Refresh()
check(H.page==2 and H.rows[1].item.name=="Player 36","new activity keeps the current page")
click(H.prev);check(H.rows[1].item.name=="Player 41","manual paging follows the reading snapshot")
unavailable=H.rows[1].item.name;click(H.rows[1])
check(not opened and H.rows[1].action.text=="No dossier","archived player pruned after rendering cannot lead to another dossier")
date=nil
check(H:Record({name="Secret",demo=true})==0 and H:Record({name=secret})==0 and H:Record({name="Bad|Name"})==0,"invalid and demo identities excluded")
check(H:Record({name="Marked",watched=true,level=0/0,classFile=secret,rangeText=secret})==1 and H.entries[1].clock=="--:--" and not H.entries[1].level,"missing client clock and hidden details stay unknown")
H:Record({name="Ally",kind="friendly"},"friendly")
P:SelectAlertSection("rules");check(not H.rows[1]:IsVisible() and not H.rows[1].item and not H.all,"hidden section releases reading snapshot")
S.Locale:Initialize({language="ruRU"})
P:SelectAlertSection("history")
check(H.rows[1].info.text=="Знакомый союзник" and not H.rows[1].item.important,"friendly reminder is not danger")
click(H.importantButton)
check(#H.important==2 and H.rows[1].info.text=="Был в твоём чёрном списке" and H.rows[2].info.text=="Замечена скрытность","Russian labels distinguish manual mark and stealth")
local route
S.Book.Open=function(_,name,_,path) opened=name;route=path end
click(H.rows[2])
check(route.key=="recent" and route.importantOnly and route.page==1,"dossier carries the active recent-alert filter")
P.settings:Hide()
for i=1,5 do H:Record({kind="target",name="Next "..i},"target") end
H:ReturnToList(route)
check(H.importantOnly and H.page==2 and H.rows[2].item==route.anchor,"return follows the same alert across a page boundary")
assert(loadfile(base.."/AlertHistory.lua"))("Gankmark",S)
check(#S.AlertHistory.entries==0,"reload starts with an empty transient list")
print("PASS alert history: "..checks.." checks")
