-- Journal localization is display-only and is selected after module loading.
-- This focused harness isolates Book/Memory from the shared locale controller.
local base=arg and arg[1] or "."
local checks=0
local function check(value,label) assert(value,label);checks=checks+1 end
local current="ruRU"
local S={}
local catalog={}
S.RegisterLocale=function(entries) for key,value in pairs(entries) do catalog[key]=value end end
S.L=function(value) return current=="enUS" and (catalog[value] or value) or value end
S.LocaleCode=function() return current end
S.ClassName=function(token,fallback)
    if token=="MAGE" then return current=="enUS" and "Mage" or "Маг" end
    if token=="ROGUE" then return current=="enUS" and "Rogue" or "Разбойник" end
    if token=="WARRIOR" then return current=="enUS" and "Warrior" or "Воин" end
    return fallback or S.L("Класс неизвестен")
end
GetTime=function() return 100 end
GetServerTime=function() return 1800000000 end
date=os.date
GetRealZoneText=function() return "Сумеречный лес" end
GetSubZoneText=function() return "Темнолесье" end
GetLocale=function() return "ruRU" end
STANDARD_TEXT_FONT="Test"
assert(loadfile(base.."/Compat.lua"))("Gankmark",S)
assert(loadfile(base.."/LocaleBook.lua"))("Gankmark",S)
assert(loadfile(base.."/LocaleRuntime.lua"))("Gankmark",S)
assert(loadfile(base.."/LocaleStealth.lua"))("Gankmark",S)
S.Features={Fold=string.lower}
assert(loadfile(base.."/Memory.lua"))("Gankmark",S)
local methods={}
local function make(kind,name,parent)
    return setmetatable({kind=kind,name=name,parent=parent,scripts={},shown=true,points={}}, {__index=methods})
end
CreateFrame=make
function methods:CreateTexture() return make("Texture",nil,self) end
function methods:CreateFontString() return make("FontString",nil,self) end
function methods:SetText(value) self.text=value or "" end
function methods:GetText() return self.text or "" end
function methods:SetSize(w,h) self.w,self.h=w,h end
function methods:SetWidth(w) self.w=w end
function methods:SetHeight(h) self.h=h end
function methods:GetWidth() return self.w end
function methods:GetHeight() return self.h end
function methods:SetPoint(point,relative,relativePoint,x,y) self.points[point]={x=x,y=y} end
function methods:SetScript(key,fn) self.scripts[key]=fn end
function methods:IsShown() return self.shown end
function methods:Show() self.shown=true end
function methods:Hide() self.shown=false;if self.scripts.OnHide then self.scripts.OnHide(self) end end
function methods:GetOwner() return self.owner end
function methods:SetOwner(owner) self.owner=owner end
function methods:AddLine(value) self.lines=self.lines or {};self.lines[#self.lines+1]=value end
for _,name in ipairs({"SetColorTexture","SetTextColor","SetBackdrop","SetBackdropColor","SetFont","SetAlpha","ClearAllPoints","SetScale","SetFrameStrata","EnableMouse","ClearFocus","SetMultiLine","SetScrollChild","SetAutoFocus","SetMaxLetters","SetClampedToScreen","SetJustifyH","SetJustifyV","SetMovable","SetBackdropBorderColor","RegisterForDrag","SetWordWrap","EnableMouseWheel"}) do methods[name]=function() end end
UIParent=make("Frame","UIParent");UIParent:SetSize(1200,900)
GameTooltip=make("GameTooltip","GameTooltip",UIParent);UISpecialFrames={}
S.Panels={}
assert(loadfile(base.."/Book.lua"))("Gankmark",S)
-- The selected language arrives after both modules have evaluated.
current="enUS"
S.db=S.Settings({notes={["Игрок Тест"]="Моя собственная заметка"}})
S.Memory.Initialize()
S.Memory.Update({{name="Игрок Тест",active=true,class="MAGE",className="Маг",level=42,guild="Моя гильдия"}})
local memory=S.Memory.SaveRecollection("Игрок Тест","Моя история встречи")
check(memory and memory.provenance=="Written by you","authored-memory provenance is translated")
local function copy(value)
    if type(value)~="table" then return value end
    local out={};for key,item in pairs(value) do out[key]=copy(item) end;return out
end
local function equal(a,b)
    if type(a)~=type(b) then return false end
    if type(a)~="table" then return a==b end
    for key,value in pairs(a) do if not equal(value,b[key]) then return false end end
    for key in pairs(b) do if a[key]==nil then return false end end
    return true
end
local before=copy(S.db)
local B=S.Book
B:Open("Игрок Тест",false)
check(B.subtitle:GetText()=="FIELD JOURNAL","book heading uses post-load English selection")
check(B.searchHint:GetText()=="Name, place, your words","search placeholder advertises location in English")
B.search.scripts.OnEnter()
check(GameTooltip.lines[#GameTooltip.lines]:find("zone or subzone",1,true) and GameTooltip.lines[#GameTooltip.lines]:find("where you were",1,true),"English search guidance explains subzones and observer context")
B.search.scripts.OnLeave()
B:PersonTooltip(B.rows[1])
check(GameTooltip.lines[#GameTooltip.lines]:find("Сумеречный лес / Темнолесье",1,true),"English person tooltip preserves native location labels")
B:HideTooltip()
B:EditRecollection(memory)
check(B.fullMemoryDate:find("Сумеречный лес / Темнолесье",1,true),"English memory editor shows captured zone and subzone unchanged")
B:CloseRecollection(true)
check(B.tabDossier.label:GetText()=="Dossier","dossier tab translated")
check(B.tabJournal.label:GetText()=="Encounters","encounter tab translated")
check(B.tabStatistics.label:GetText()=="Statistics","statistics tab translated")
check(B.reveal.label:GetText()=="Show in list" and S.L("К досье")=="Dossier","filtered dossier and origin links translated")
B:Open("Игрок Тест",false,{key="map"})
check(B.back.label:GetText()=="< Map" and B.back:IsShown(),"map return label uses the selected language")
B:Open("Игрок Тест",false,{key="stats"})
check(B.back.label:GetText()=="< Statistics" and B.back:IsShown(),"atlas return label uses the selected language")
B:Open("Игрок Тест",false)
check(not B.back:IsShown(),"a fresh direct dossier link has no stale explorer route")
check(B.playerActions.label:GetText()=="Actions" and B.clearFilters.label:GetText()=="Reset","dossier and filter actions have explicit English labels")
check(B.playerActions.tooltipBody:find("Mute ordinary notifications",1,true),"English action guidance explains notification preferences")
check(B.identity:GetText()=="Игрок Тест","real player name is not translated")
check(B.meta:GetText():find("Mage",1,true)~=nil,"class displayed by token in selected language")
check(B.meta:GetText():find("Моя гильдия",1,true)~=nil,"guild remains client text")
check(B.noteText:GetText():find("Моя собственная заметка",1,true)~=nil,"authored note remains unchanged")
check(B.peopleCount:GetText()=="1 name","English singular count")
B:OpenTags("Игрок Тест")
check(B.tagButtons.favorite.label:GetText()=="+ Favorites","module-top manual tags translate at display time")
check(B.tagButtons.friend.tooltipHeading=="Friend","tag tooltip is English")
B:CloseTags()
local exported=S.Memory.Export("Игрок Тест")
check(exported:find("GANKMARK / DOSSIER",1,true)==1,"export heading translated")
check(exported:find("Mage / 42 lvl",1,true)~=nil,"export class and level translated")
check(exported:find("Моя собственная заметка",1,true)~=nil,"export preserves authored note")
check(exported:find("Моя история встречи",1,true)~=nil,"export preserves dated memory")
check(exported:find("Сумеречный лес",1,true)~=nil,"export preserves recorded zone name")
check(S.Memory.People("Mage")[1].name=="Игрок Тест","class search works in selected language")
check(S.Memory.People("Маг")[1].name=="Игрок Тест","class search still recognizes retained client label")
check(S.Memory.DescribeEvent({kind="encounter",zone="Сумеречный лес"})=="Encounter: Сумеречный лес","event description translates only its generated label")
check(S.Memory.Age(nil)=="time not recorded","unknown date is translated")
check(S.Memory.SaveRecollection("","")==nil,"invalid memory is still rejected")
local _,err=S.Memory.SaveRecollection("Игрок Тест","")
check(err=="Write a memory before saving.","validation error is translated")
check(equal(S.db,before),"rendering searching exports and rejected writes never translate stored records")
-- English does not use Russian's 21/31 singular rule.
for i=1,20 do S.db.notes["Saved "..i]="Personal" end
B:Render();check(B.peopleCount:GetText()=="21 names","English 21 uses plural")
B:Demo()
check(B.selected=="Raven Quietstep","fictional demo name has an English version")
check(B.demoNotes["Raven Quietstep"]:find("crossing",1,true)~=nil,"fictional example note translated")
B.mode="journal";B.period="today";B:Render()
check(B.eventTotal==2,"translated demo dates preserve Today filtering")
check(B.meta:GetText()=="Episodes: 2 / players: 2 / Today","English journal summary describes the matching result")
check(B.eventRows[1].kindBadge:GetText()=="Encounter" and B.summaryHit.tooltipBody:find("Expanded source records",1,true),"English badges and summary guidance explain the reading hierarchy")
B:ToggleEpisode(B.eventRows[1].item)
check(B.collapseEpisodes:IsShown() and B.collapseEpisodes.label:GetText()=="Collapse episodes" and B.feedSummary.episodes==2,"English collapse action preserves the episode denominator")
B.eventKind="death";B:ResetEvents();B:Render()
check(B.emptyRecovery=="filters" and B.emptyAction.label:GetText()=="Clear filters","English empty results offer a localized recovery action")
B.query="missing player";B:Render()
check(B.emptyPeople:GetText():find("click Reset",1,true) and not B.emptyPeople:GetText():find("x beside",1,true),"English empty index guidance matches the visible Reset label")
current="ruRU"
check(S.Memory.DescribeEvent({kind="target"})=="Выбрал тебя целью","Russian source remains available")
check(S.Memory.Age(nil)=="время не записано","Russian unknown date preserved")
print("Journal localization: "..checks.." checks passed")
