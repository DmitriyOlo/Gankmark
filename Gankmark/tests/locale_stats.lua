-- Locale regression coverage; frame API simulation, not native rendering proof.
local base=arg and arg[1] or "."
local checks,now,created=0,100,{}
local function check(value,message) assert(value,message);checks=checks+1 end
local methods={}
local function make(kind,name,parent,template)
    assert(not template or not template:find("Secure"),"statistics never creates secure widgets")
    local f=setmetatable({kind=kind,name=name,parent=parent,template=template,scripts={},points={},shown=true,alpha=1,frameLevel=parent and ((parent.frameLevel or 0)+1) or 0},{__index=methods})
    created[#created+1]=f;return f
end
CreateFrame=make
function methods:CreateTexture(name,layer) local t=make("Texture",name,self);t.drawLayer=layer or "ARTWORK";return t end
function methods:CreateFontString(name,layer) local t=make("FontString",name,self);t.drawLayer=layer or "OVERLAY";return t end
function methods:SetColorTexture(...) self.color={...} end
function methods:SetTextColor(...) self.textColor={...} end
function methods:SetBackdrop(value) self.backdrop=value end
function methods:SetBackdropColor(...) self.backdropColor={...} end
function methods:SetBackdropBorderColor(...) self.borderColor={...} end
function methods:SetFont(path,size,flags) self.fontSize=size;self.fontPath=path end
function methods:SetPoint(point,relative,relativePoint,x,y) self.points[point]={relative=relative,point=relativePoint,x=x,y=y} end
function methods:ClearAllPoints() self.points={} end
function methods:SetSize(w,h) self.w,self.h=w,h end
function methods:SetWidth(w) self.w=w end
function methods:SetHeight(h) self.h=h end
function methods:GetWidth() return self.w end
function methods:GetHeight() return self.h end
function methods:SetText(value) self.text=value or "";if self.kind=="GameTooltip" then self.lines={} end end
function methods:GetText() return self.text end
function methods:GetStringWidth()
    local width=0
    for char in (self.text or ""):gmatch("[^\128-\191][\128-\191]*") do width=width+(char=="W" and 0.95 or 0.55)*(self.fontSize or 12) end
    return width
end
function methods:SetJustifyH(value) self.justifyH=value end
function methods:SetJustifyV(value) self.justifyV=value end
function methods:SetWordWrap(value) self.wrap=value end
function methods:SetScript(key,callback) self.scripts[key]=callback end
function methods:Show() local changed=not self.shown;self.shown=true;if changed and self.scripts.OnShow then self.scripts.OnShow(self) end end
function methods:Hide() local changed=self.shown;self.shown=false;if changed and self.scripts.OnHide then self.scripts.OnHide(self) end end
function methods:IsShown() return self.shown end
function methods:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function methods:SetAlpha(value) self.alpha=value end
function methods:SetScale(value) self.scale=value end
function methods:SetFrameLevel(value) self.frameLevel=value end
function methods:GetFrameLevel() return self.frameLevel end
function methods:SetFrameStrata(value) self.strata=value end
function methods:EnableMouse(value) self.mouse=value end
function methods:StartMoving() self.moving=true end
function methods:StopMovingOrSizing() self.moving=false end
function methods:SetOwner(owner,anchor) self.owner=owner;self.anchor=anchor end
function methods:GetOwner() return self.owner end
function methods:AddLine(text) self.lines[#self.lines+1]=text end
for _,key in ipairs({"SetClampedToScreen","SetMovable","RegisterForDrag"}) do methods[key]=function() end end
UIParent=make("Frame","UIParent");UIParent:SetSize(1400,900)
GameTooltip=make("GameTooltip","GameTooltip",UIParent);UISpecialFrames={};STANDARD_TEXT_FONT="Test"
GetTime=function() return now end
local S={};assert(loadfile(base.."/Compat.lua"))("Gankmark",S)
local translations={};S.Locale={active="ruRU"}
function S.RegisterLocale(values) for k,v in pairs(values) do translations[k]=v end end
function S.L(value)
    if S.Locale.active=="ruRU" then return value end
    assert(translations[value],"Missing English phrase: "..tostring(value))
    return translations[value]
end
assert(loadfile(base.."/LocaleStats.lua"))("Gankmark",S)
local wall=1795867200;date=os.date;time=function() return wall end
UnitGUID=function() return "Player-1-1" end
IsInInstance=function() return false,"none" end
GetRealZoneText=function() return "Хилсбрад" end
S.ClassName=function(token,fallback) return token=="MAGE" and (S.Locale.active=="ruRU" and "Маг" or "Mage") or fallback end
local observed={encounters=4,targets=2}
S.db={rememberJournal=true,warnKnownKillers=true,enabled=true,watchlist={},notes={},journal={},profile="all",blacklist={}}
S.Memory={MAX_EVENTS=600,MAX_PEOPLE=300,revision=1,WallNow=function() return wall end,Get=function() return observed end,
    Timeline=function() return {} end,Mark=function() end,Recollections=function() return {} end}
S.Blacklist={revision=0}
S.Panels={windows={},ActivatePrimaryWindow=function(self,active) for _,f in ipairs(self.windows) do if f~=active and f.primaryPanel then f:Hide() end end end}
S.Book={Open=function() end}
S.Context={Muted=function() return false end}
for _,file in ipairs({"Statistics","Relations","Features","StatisticsUI"}) do assert(loadfile(base.."/"..file..".lua"))("Gankmark",S) end
-- Runtime language is selected AFTER static module tables were constructed.
S.Locale.active="enUS"
local events={}
for i=1,14 do
    events[#events+1]={kind="encounter",name="Player "..i,at=wall-(i-1)*86400,class=i<13 and "MAGE" or nil,level=i<13 and 50+i or nil,zone=i<13 and (i==1 and "Хилсбрад" or "Zone "..i) or nil,seq=i}
    if i<8 then events[#events+1]={kind="encounter",name="Player "..i,at=wall,class="MAGE",level=60,zone="Хилсбрад",seq=i+20} end
end
events[1].subZone="Camp"
S.Memory.db={events=events,people={}}
local A=S.Statistics
local data=A.Get("all")
check(data.periodLabel=="All records","period labels resolve after locale selection")
check(data.classes[1].label=="Mage" and data.classes[1].key=="MAGE","class labels change without changing class identity")
check(data.zones[1].label=="Хилсбрад" and data.zones[1].key=="zone:Хилсбрад","raw saved locations and grouping identity are preserved")
check(data.levels[#data.levels].label=="Unknown level","unknown level is translated")
check(data.subzones[1].label=="Хилсбрад / Camp","subzone preserves original saved labels in English interface")
local foundUnknownSubzone=false
for _,row in ipairs(data.subzones) do if row.zone=="Хилсбрад" and row.unknown then foundUnknownSubzone=row.label=="Хилсбрад / Subzone not recorded" end end
check(foundUnknownSubzone,"missing subzone label is translated without rewriting the parent zone")

S.Locale.active="ruRU";local russian=A.Get("all")
check(russian~=data and russian.periodLabel=="Весь архив","statistics cache does not retain the previous language")
S.Locale.active="enUS"
S.Relations.Initialize()
check(S.Relations.Set("Player One","favorite",true),"manual tag can be saved")
check(S.Relations.Set("Player One","friend",true),"friend tag can be saved")
check(S.Relations.Remember("Player One",{class="MAGE",className="Маг"}),"raw client metadata can be saved")
local victim={id="death-1",at=wall-60,source="death_recap",name="Player One",sourceGUID="Player-1-2",victimGUID="Player-1-1",victimName="My Character",zone="Хилсбрад"}
check(S.Relations.RecordDeath(victim),"verified death is accepted")
local tags=S.Relations.Tags("Player One")
check(tags[1].label=="Favorites" and tags[2].label=="Friend","manual tags are translated at read time")
local deathText=S.Relations.DeathText("Player One")
check(deathText:find("Verified death recap",1,true) and deathText:find("Хилсбрад",1,true),"death source translated but raw location retained")
S.Locale.active="ruRU";check(S.Relations.Tags("Player One")[1].label=="Избранное","relation cache responds to selected locale")
S.Locale.active="enUS"
S.Features.Initialize()
local record={name="Player One",id="name:Player One",active=true,class="MAGE",className="Маг",level=60,targetsMe=true}
local context=S.Features.KnownKillerContext(record)
check(context.sourceLabel=="Verified death recap" and context.text:find("Killed you previously:",1,true),"known-killer explanation is translated")
check(context.text:find("Хилсбрад",1,true),"known-killer context preserves raw location")
S.db.notes[record.name]="Моя личная заметка"
local detail,alertContext=S.Features.AlertContext(record,"target")
check(alertContext.note=="Моя личная заметка" and detail:find("Моя личная заметка",1,true),"authored note stays unchanged")
S.Features.Log("target",record)
check(S.Features.journal[1].kind=="target" and S.Features.journal[1].classToken=="MAGE","journal preserves neutral event and class tokens")
local journal=S.Features.JournalText(false)
check(journal:find("Targeted you",1,true) and journal:find("Mage",1,true),"journal renders kind and class in the selected language")
check(journal:find("Хилсбрад",1,true),"legacy journal keeps recorded zone")
S.db.filter="mage";check(#S.Features.Filter({record})==1,"search finds the translated class on a Russian client")
S.db.filter="Маг";check(#S.Features.Filter({record})==1,"search still finds the original client class")
local payload;S.Alert=function(_,heading,name,priority,text,context) payload={heading=heading,name=name,text=text,context=context} end
S.Features.Consume({{kind="target",record=record}},{})
check(payload.heading=="TARGETING YOU" and payload.name=="Player One","alert heading translated without changing identity")
local T=S.StatisticsUI
T:SetPeriod("all");T:Open();T:SetPeriod("all")
check(T.tabs.population.label.text=="Classes and levels" and T.periodButtons.today.label.text=="Today","static navigation resolves selected language at build time")
check(T.cards[1].tipTitle=="Distinct names","card tooltip translated")
check(T.populationHint.text=="Click a class or level bar to browse names." and T.drawerBack.label.text=="< Charts","new drilldown guidance and return action use the selected language")
for _,page in ipairs({"overview","population","locations","activity"}) do T:SelectPage(page) end
T:SelectPage("locations");T:SetLocationMode("subzones")
check(T.locationModes.zones.label.text=="Zones" and T.locationModes.subzones.label.text=="Subzones","location detail selector is translated")
check(T.zoneRows[1].name.text=="Camp" and T.zoneRows[1].place.text=="Хилсбрад","subzone row preserves saved text in English mode")
check(T.zoneRows[1].tipBody:find("Your subzone",1,true),"observer context is translated")
T:OpenGroup("subzones",T.data.subzones[1]);T.drawerTitleHover.scripts.OnEnter()
check(GameTooltip.text=="Locations" and GameTooltip.lines[1]:find("Хилсбрад / Camp",1,true),"English drawer hover preserves the full saved place in wrapped text")
T.drawerTitleHover.scripts.OnLeave()


T:OpenGroup("classes",T.data.classes[1]);check(T.drawer:IsShown() and T.drawerInfo.text:find("Click a name",1,true),"translated drilldown is available")
local function english(value,label)
    if type(value)~="string" then return end
    value=value:gsub("Хилсбрад","")
    check(not value:find("[\208\209][\128-\191]"),label..": "..value)
end
for _,widget in ipairs(created) do
    english(widget.text,"widget text")
    english(widget.tipTitle,"tooltip title")
    english(widget.tipBody,"tooltip body")
end
-- Exercise empty/archive-off explanations without adding phantom records.
S.Memory.db={events={},people={}};S.Memory.revision=S.Memory.revision+1;S.db.rememberJournal=false
T:Render();check(T.empty:IsShown() and T.storageNote.text:find("saving is off",1,true),"empty/archive-off text translated")
check(T.emptyAll.label.text=="Show all records" and T.emptyTitle.text=="Your encounter history will appear here","new empty-state action and title are translated")
check(S.db.notes[record.name]=="Моя личная заметка" and S.db.relations.people[record.name].className=="Маг","language reads do not rewrite saved notes or client metadata")
print("PASS locale_stats: "..checks.." assertions (simulated Lua 5.1)")
