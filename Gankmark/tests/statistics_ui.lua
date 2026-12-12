-- Native frame API simulation for the statistics atlas. Not a WoW rendering test.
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
S.db={rememberJournal=true};local calls,activated,opened=0,0,{}
local data={periodLabel="Последние 7 дней",clockAvailable=true,summary={encounters=32,players=16,repeatPlayers=8,repeatEncounters=16,repeatPercent=50,zones=9,activeDays=5,knownLevels=12,averageLevel=57.1,minLevel=50,maxLevel=60,undated=1},coverage={archivePeople=16,archiveEvents=50,maxPeople=300,maxEvents=600,ttlDays=30,unknownClass=4,unknownLevel=4,unknownZone=1,undated=1,rememberJournal=true},classes={},levels={},zones={},days={},hours={},people={}}
local classKeys={"WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","SHAMAN","MAGE","WARLOCK","DRUID","UNKNOWN"}
local classNames={"Воин","Паладин","Охотник","Разбойник","Жрец","Шаман","Маг","Чернокнижник","Друид","Класс неизвестен"}
for i,key in ipairs(classKeys) do
    local count=key=="WARRIOR" and 7 or key=="MAGE" and 5 or key=="UNKNOWN" and 4 or 0
    data.classes[i]={key=key,label=classNames[i],count=count,percent=count/16*100,names={}}
end
local levelKeys={"1-9","10-19","20-29","30-39","40-49","50-59","60","61+","UNKNOWN"}
for i,key in ipairs(levelKeys) do local count=i==6 and 5 or i==7 and 7 or i==9 and 4 or 0;data.levels[i]={key=key,label=key=="UNKNOWN" and "Уровень неизвестен" or key,count=count,percent=count/16*100,names={}} end
for i=1,16 do
    local name=string.format("Игрок %02d",i);local count=i<=8 and 3 or 1
    local classIndex=i<=7 and 1 or i<=12 and 7 or 10;local levelIndex=i<=5 and 6 or i<=12 and 7 or 9
    local p={name=name,count=count,class=data.classes[classIndex].key,level=i<=5 and 50 or i<=12 and 60 or nil}
    data.people[i]=p;table.insert(data.classes[classIndex].names,name);table.insert(data.levels[levelIndex].names,name)
end
for i=1,10 do local count=({10,8,5,3,1,1,1,1,1,1})[i];local names={};for n=1,math.min(count,16) do names[n]=data.people[n].name end;data.zones[i]={key=i==10 and "UNKNOWN" or "zone"..i,unknown=i==10,label=i==1 and "Предгорья Хилсбрада" or i==10 and "Локация неизвестна" or "Локация "..i,count=count,players=#names,percent=count/32*100,names=names} end
for i=1,14 do data.days[i]={key="2026-11-"..(14+i),label=tostring(14+i),count=i>7 and i%4*2 or 0,players=i>7 and i%4 or 0} end
for i=1,24 do data.hours[i]={key=i-1,label=string.format("%02d",i-1),count=i%3==0 and i%5+1 or 0} end
local empty={periodLabel="Сегодня",clockAvailable=true,summary={encounters=0,players=0,repeatPlayers=0,repeatEncounters=0,repeatPercent=0,zones=0,activeDays=0,knownLevels=0,undated=0},coverage={archivePeople=0,archiveEvents=0,maxPeople=300,maxEvents=600,unknownZone=0,rememberJournal=true},classes={},levels={},zones={},days={},hours={},people={}}
data.zones[1].encountersByName={["Игрок 01"]=1}
data.subzones={
    {key="sub1",zone="Предгорья Хилсбрада",subZone="Переправа",label="Предгорья Хилсбрада / Переправа",count=2,players=2,percent=6.25,names={"Игрок 01","Игрок 02"},encountersByName={["Игрок 01"]=1,["Игрок 02"]=1}},
    {key="sub2",zone="Альтерак",subZone="Переправа",label="Альтерак / Переправа",count=1,players=1,percent=3.125,names={"Игрок 03"},encountersByName={["Игрок 03"]=1}},
    {key="sub3",zone="Предгорья Хилсбрада",label="Предгорья Хилсбрада / Подзона не записана",unknown=true,count=29,players=16,percent=90.625,names={"Игрок 04"},encountersByName={["Игрок 04"]=1}},
}
data.coverage.unknownSubZone=29

local current=data
S.Statistics={Get=function(period) calls=calls+1;return current end}
local settings=make("Frame","Settings",UIParent);settings.primaryPanel=true
S.Panels={windows={settings},ActivatePrimaryWindow=function(self,active) activated=activated+1;for _,f in ipairs(self.windows) do if f~=active and f.primaryPanel then f:Hide() end end end}
S.Book={Open=function(_,name) opened[#opened+1]=name or "journal";S.Panels:ActivatePrimaryWindow(nil) end}
assert(loadfile(base.."/StatisticsUI.lua"))("Gankmark",S)
local T=S.StatisticsUI
local function click(widget) assert(widget.scripts.OnClick)(widget) end
T:Tick();check(calls==0 and not T.root,"background tick does not construct a statistics window or query data")
T:Open();check(T.root:IsShown() and not settings:IsShown() and activated==1,"opening atlas participates in exclusive main windows")
check(T.root.primaryPanel and T.root.panelWidth==940 and T.root.panelHeight==650 and #S.Panels.windows==2,"atlas registers once for normal panel scaling")
check(T.cards[1].value.text=="16" and T.cards[2].value.text=="32" and T.cards[3].value.text=="50%","cards keep unique names, encounters and repeat share distinct")
check(T.pages.overview:IsVisible() and not T.pages.population:IsShown(),"only the selected content page is shown")
check(T.insights[1].value.text=="Воин" and T.insights[2].value.text=="Предгорья Хилсбрада" and T.insights[3].value.text=="57.1","overview insights use actual grouped data and known-level mean")
check(T.repeatRows[1].person.name=="Игрок 01" and T.repeatRows[5].person.count==3,"repeat list contains repeated names only")
check(T.overviewDays.bars[1].inPeriod==false and T.overviewDays.bars[8].inPeriod==true and T.overviewDays.bars[1].tipBody:find("не ноль",1,true),"calendar dates outside seven-day period are distinguished from zero observations")
local createdOnce=#created;T:Build();check(#created==createdOnce and #S.Panels.windows==2,"repeated build does not duplicate frames or panel registration")
local before=calls;now=100.5;T:Tick();check(calls==before,"visible polling is throttled")
now=102;T:Tick();check(calls==before+1 and #created==createdOnce,"cached unchanged data does not allocate new widgets")
T.repeatRows[1].scripts.OnEnter();local hoveredCalls=calls;now=104;T:Tick();check(calls==hoveredCalls and GameTooltip:IsShown(),"hovered identity and tooltip stay stable during refresh")
T.repeatRows[1].scripts.OnLeave();check(not GameTooltip:IsShown(),"leaving hovered row closes owned tooltip")
click(T.tabs.population);check(T.pages.population:IsShown() and not T.pages.overview:IsShown(),"population tab replaces overview")
check(T.classRows[1].value.text=="7 / 44%" and T.classRows[10].record.key=="UNKNOWN","class percentages retain unknown category in denominator")
check(T.populationHint:IsVisible() and T.populationHint.text:find("Нажми класс",1,true),"class and level drilldown is visible before hovering")
check(T.classRows[2].tipBody:find("нет записанных имён",1,true) and not T.classRows[2].tipBody:find("Нажми",1,true),"empty class group does not promise a nonexistent drilldown")
check(T.levelBars[9].caption.text=="Нет\nданных" and T.levelBars[9].record.count==4,"unknown levels stay explicit")
click(T.classRows[1]);check(T.drawer:IsShown() and T.group.kind=="classes" and T.drawerRows[1].personName=="Игрок 01","class bar opens its exact names")
check(T.drawerBack.label.text=="< К диаграммам" and T.drawerBack:IsVisible(),"names drawer offers a clearly labelled return action")
local drawerPeriod,drawerTab=T.period,T.page;click(T.drawerBack)
check(not T.drawer:IsShown() and T.period==drawerPeriod and T.page==drawerTab and T.cards[1].value.text=="16","return from names preserves selected chart, period and totals")
click(T.classRows[1])
check(T.drawer.frameLevel>T.root.frameLevel+1 and T.drawer.mouse,"names drawer has opaque higher-level mouse surface")
click(T.drawerRows[1]);check(opened[#opened]=="Игрок 01" and not T.root:IsShown(),"drilldown opens exact dossier and closes atlas through panel policy")
T:Open("locations");check(T.pages.locations:IsShown() and not T.drawer:IsShown(),"reopening atlas clears transient drawer")
check(T.zoneLead.text=="Предгорья Хилсбрада" and T.zoneLeadCount.text=="10 встреч","zone lead is encounter count and excludes unknown location")
click(T.zoneRows[1]);check(#T.group.kind>0 and T.drawerRows[8].personName=="Игрок 08","zone drawer supports more than one column")
check(T.drawerRows[1].meta.text:find("1 встреч здесь",1,true),"zone drawer uses per-zone count instead of total player encounters")
click(T.drawerNext);check(T.drawerPage==2 and T.drawerRows[1].personName=="Игрок 09" and not T.drawerRows[3]:IsShown(),"group pagination lists remaining names without stale rows")
click(T.drawerNext);check(T.drawerPage==2,"drawer next page is bounded")
click(T.drawerClose);click(T.zoneNext);check(T.zonePage==2 and T.zoneRows[1].record.key=="zone9" and not T.zoneRows[3]:IsShown(),"zone pagination includes tail and hides unused rows")
click(T.zoneNext);check(T.zonePage==2,"zone next page is bounded")
click(T.locationModes.subzones)
check(T.locationMode=="subzones" and T.locationModes.subzones.selected and T.zonePage==1,"subzone mode resets pagination and selects its button")
check(T.zoneRows[1].name.text=="Переправа" and T.zoneRows[1].place.text=="Предгорья Хилсбрада" and T.zoneRows[1].place:IsShown(),"subzone row separates parent zone on a second line")
check(T.zoneRows[2].name.text=="Переправа" and T.zoneRows[2].place.text=="Альтерак","identical subzone names remain visibly distinguishable")
check(T.zoneRows[1].tipTitle=="Предгорья Хилсбрада / Переправа" and T.zoneRows[1].tipBody:find("2 сохранённых встреч",1,true),"hover exposes full location and encounter denominator")
check(T.zoneRows[1].tipBody:find("Твоя подзона",1,true),"subzone tooltip describes observer location")
check(T.zoneRows[3].name.text=="Подзона не записана" and T.zoneRows[3].place.text=="Предгорья Хилсбрада","legacy records show their parent zone and missing subzone")
check(T.zoneLead.text=="Предгорья Хилсбрада / Переправа" and T.zoneLeadCount.text=="2 встреч","subzone insight excludes missing bucket even when it is larger")
check(T.cards[4].value.text=="9","switching location detail does not change the zone summary")
click(T.zoneRows[1]);check(T.group.kind=="subzones" and T.drawerRows[1].personName=="Игрок 01","subzone group opens its exact names")
check(T.drawerRows[1].meta.text:find("1 встреч здесь",1,true),"subzone drawer counts local observations instead of player period total")
local shortPlace=data.subzones[1].label
local longPlace=string.rep("Длинное название зоны ",5).." / "..string.rep("Длинное название подзоны ",5)
data.subzones[1].label=longPlace;T:RenderDrawer();T.drawerTitleHover.scripts.OnEnter()
check(GameTooltip.text=="Локации" and GameTooltip.lines[1]:find(longPlace,1,true),"long drawer location remains fully available in wrapped tooltip body")
check(T.drawerTitleHover.points.TOPLEFT.x+T.drawerTitleHover.w<T.drawerClose.points.TOPLEFT.x,"title hover does not cover the drawer close button")
T.drawerTitleHover.scripts.OnLeave();check(not GameTooltip:IsShown(),"leaving drawer title closes its complete-location tooltip")
data.subzones[1].label=shortPlace;T:RenderDrawer()

T:SetLocationMode("invalid");check(T.locationMode=="subzones","invalid view mode cannot change grouping")
click(T.periodButtons.today);check(T.locationMode=="subzones" and not T.drawer:IsShown(),"period change retains grouping choice and closes old scoped names")
click(T.locationModes.zones);check(T.locationMode=="zones" and not T.zoneRows[1].place:IsShown() and T.zoneLead.text=="Предгорья Хилсбрада","zone mode restores original labels and layout")
click(T.periodButtons.today);check(T.period=="today" and T.zonePage==1 and not T.drawer:IsShown(),"period change resets local pagination and group scope")
check(not T.overviewDays.bars[13].inPeriod and T.overviewDays.bars[14].inPeriod,"today calendar excludes earlier dates")
click(T.tabs.activity);check(T.pages.activity:IsVisible() and T.hourCells[1].value.text=="-" and T.hourCells[3].value.text=="4","activity hourly cells distinguish count and no recorded events")
check(T.hourCells[3].tipBody:find("не оценка онлайна",1,true) and T.activityFoot.text:find("Без даты: 1",1,true),"activity explains local observations and undated exclusions")
data.days[14].names={"Игрок 01"};data.days[14].encountersByName={["Игрок 01"]=1}
click(T.activityDays.bars[14])
check(T.group.kind=="days" and T.drawerRows[1].meta.text:find("1 за этот день",1,true),"calendar opens scoped names and local counts")
check(T.drawerTitle.text==data.days[14].key,"calendar uses the complete date as drawer title")
click(T.drawerClose);click(T.activityDays.bars[13]);check(not T.group,"excluded day does not open a stale list")
data.hours[3].names={"Игрок 01"};data.hours[3].encountersByName={["Игрок 01"]=2}
click(T.hourCells[3]);check(T.drawerTitle.text=="02:00–02:59" and T.drawerRows[1].meta.text:find("2 за этот час",1,true),"hour opens a scoped group with the correct hour and count")
click(T.drawerClose);click(T.hourCells[1]);check(not T.group,"empty hour never opens a stale drawer")
local oldWidth,oldHeight=UIParent.w,UIParent.h;UIParent:SetSize(640,480);T:Scale();check(T.root.scale*940<=616 and T.root.scale*650<=456,"small viewport keeps whole atlas and close control inside bounds")
UIParent:SetSize(oldWidth,oldHeight);T:Scale()
local changed={};for k,v in pairs(data) do changed[k]=v end;changed.summary={};for k,v in pairs(data.summary) do changed.summary[k]=v end;changed.summary.players=17;changed.summary.repeatPercent=0.3;current=changed;now=106;T:Tick();check(T.cards[1].value.text=="17" and T.data==changed,"new cached snapshot refreshes visible statistics")
check(T.cards[3].value.text=="0.3%","small nonzero proportions do not round to a misleading zero")
changed.summary.repeatPercent=0.01;T:Render();check(T.cards[3].value.text=="<0.1%","very small shares never show zero")
changed.summary.repeatPercent=99.99;T:Render();check(T.cards[3].value.text==">99.9%","large incomplete shares never show one hundred")
T:Hide();before=calls;now=110;T:Tick();check(calls==before,"hidden atlas performs no data query")
current=empty;T:Open();check(T.empty:IsShown() and not T.pages.activity:IsShown() and T.cards[1].value.text=="0","empty period hides charts rather than displaying fake sample data")
check(T.emptyText.text:find("Наблюдай игроков",1,true),"fresh empty archive explains how observations are collected")
check(not T.emptyAll:IsShown(),"fresh empty archive does not offer a pointless period reset")
empty.coverage.archiveEvents=10;T:Render();check(T.emptyText.text:find("выбранном периоде",1,true),"empty filtered period is distinct from an empty archive")
check(T.emptyAll:IsShown() and T.emptyTitle.text=="За выбранный период встреч нет","filtered empty state exposes a direct all-records action")
local emptyPage=T.page;current=data;click(T.emptyAll)
check(T.period=="all" and T.page==emptyPage and not T.empty:IsShown() and T.cards[2].value.text=="32","all-records action retains page and restores real archived totals")
current=empty;T:SetPeriod("today")
empty.clockAvailable=false;T:Render();check(T.emptyText.text:find("Клиент не предоставил",1,true),"missing calendar clock explains unavailable period filtering")
check(T.emptyAll:IsShown() and T.emptyTitle.text=="Календарное время недоступно","clock absence presents the applicable recovery action")
click(T.emptyAll);check(not T.emptyAll:IsShown() and T.emptyText.text:find("нет событий встреч",1,true),"all-records empty state explains non-encounter history without looping the action")
empty.coverage.rememberJournal=false;T:Render();check(T.storageNote.text:find("текущего сеанса",1,true),"session-only observation mode is clearly labelled")
current=data;T:SetPeriod("all");T:SelectPage("overview");check(T.overviewDays.bars[1].inPeriod and T.overviewDays.bars[14].inPeriod,"all-archive calendar does not exclude any of the fourteen shown days")
T.footerHelp.scripts.OnEnter();check(GameTooltip.lines[1]:find("600 событий разных типов",1,true) and GameTooltip.lines[1]:find("30 дней",1,true),"method tooltip states mixed-event capacity and normal retention horizon")
data.coverage.maxPeople=0;data.coverage.maxEvents=0;data.coverage.ttlDays=0;T:Render()
check(T.footer.text:find("без ограничения",1,true) and not T.footer.text:find("/0",1,true),"unlimited storage has a readable footer instead of zero capacity")
check(T.footerHelp.tipBody:find("Без удаления по возрасту",1,true) and not T.footerHelp.tipBody:find("30 дней",1,true),"help follows actual retention settings instead of fixed age limits")
check(not T.storageNote.text:find("ограничен",1,true),"unlimited archive does not claim an active capacity restriction")
local other=make("Button","Other",UIParent);GameTooltip:SetOwner(other);GameTooltip:Show();T:HideTooltip();check(GameTooltip:IsShown(),"closing stats tooltip never hides another owner's tooltip")
local restoreCalls=0;S.Book.Toggle=function() restoreCalls=restoreCalls+1;S.Panels:ActivatePrimaryWindow(nil) end;click(T.back);check(restoreCalls==1 and not T.root:IsShown(),"return to journal restores previous book view via toggle")
T:Hide();T:Open();check(#created==createdOnce+1,"open and close cycles reuse every statistics widget")
local nameBefore=data.people[1].name;local namesBefore=data.classes[1].names[1]
local longName=string.rep("W",62);data.people[1].name=longName;data.classes[1].names[1]=longName
T:SelectPage("overview")
check(T.repeatRows[1].label.text:sub(-3)=="..." and T.repeatRows[1].label:GetStringWidth()<=228 and T.repeatRows[1].tipTitle==longName,"long repeated identity fits its column while tooltip preserves the full name")
T:SelectPage("population");click(T.classRows[1])
check(T.drawerRows[1].label.text:sub(-3)=="..." and T.drawerRows[1].label:GetStringWidth()<=350 and T.drawerRows[1].personName==longName,"drawer truncates display only and preserves exact action identity")
click(T.drawerRows[1]);check(opened[#opened]==longName,"dossier navigation uses full identity rather than the visible ellipsis")
data.people[1].name=nameBefore;data.classes[1].names[1]=namesBefore
T:Open("locations");T:SetLocationMode("subzones");local originalLabel=data.subzones[1].label
data.subzones[1].label=string.rep("W",150);click(T.zoneRows[1]);T:RenderDrawer()
check(T.drawerTitle.text:sub(-3)=="..." and T.drawerTitle:GetStringWidth()<=642 and T.drawerTitleHover.tipBody:find(data.subzones[1].label,1,true),"long group heading fits beside navigation and retains complete saved place on hover")
data.subzones[1].label=originalLabel;T:Open("overview")
if STATISTICS_UI_CAPTURE then STATISTICS_UI_CAPTURE(T,created,data,S) end
print("PASS statistics_ui: "..checks.." assertions (simulated Lua 5.1; native visuals untested)")
