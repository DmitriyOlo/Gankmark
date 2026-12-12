-- History-map frame simulation. No native map rendering or API availability claim.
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
function methods:SetDrawLayer(layer,subLevel) self.drawLayer=layer;self.subLevel=subLevel or 0 end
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
function methods:ClearFocus() self.focused=false end
function methods:SetAutoFocus(value) self.autoFocus=value end
function methods:GetOwner() return self.owner end
function methods:AddLine(text) self.lines[#self.lines+1]=text end
for _,key in ipairs({"SetClampedToScreen","SetMovable","RegisterForDrag"}) do methods[key]=function() end end
UIParent=make("Frame","UIParent");UIParent:SetSize(1400,900)
GameTooltip=make("GameTooltip","GameTooltip",UIParent);UISpecialFrames={};STANDARD_TEXT_FONT="Test"
GetTime=function() return now end
function methods:SetTexture(value) self.texture=value;return value~=999 end
function methods:SetTexCoord(...) self.texCoords={...} end
local S={};assert(loadfile(base.."/Compat.lua"))("Gankmark",S)
assert(loadfile(base.."/Features.lua"))("Gankmark",S)
for _,file in ipairs({"Locale","LocaleCore","LocaleBook","LocalePanels","LocaleStats","LocaleMap"}) do assert(loadfile(base.."/"..file..".lua"))("Gankmark",S) end
S.Locale:Initialize({language="enUS"})
now=1795867200;date=os.date;time=os.time;GetServerTime=function() return now end
local events={}
for i=1,90 do
    events[i]={seq=i,kind="encounter",name="Player "..i,at=now-i,zone="Azshara",mapID=1,mapX=((i-1)%9)/8,mapY=math.floor((i-1)/9)/9}
end
events[91]={seq=91,kind="encounter",name="Old Player",at=now-100,zone="Azshara"}
events[92]={seq=92,kind="encounter",name="Other Map",at=now-20,zone="Barrens",mapID=2,mapX=0.2,mapY=0.3}
S.db={rememberJournal=true,memory={events=events},notes={["Player 1"]="Draft remains"},relations={people={}}}
S.db.relations.people["Player 1"]={deaths={{id="death-1",at=now-1,source="death_recap",victimGUID="Player-1-Mine",victimName="My Character",mapID=1,mapX=0,mapY=0,zone="Azshara"}}}
local settings=make("Frame","Settings",UIParent);settings.primaryPanel=true
local activated,registered,opened=0,0,{}
S.Panels={windows={settings},noteDraft="unfinished",RegisterPrimaryWindow=function(self,f) registered=registered+1;self.windows[#self.windows+1]=f end,
ActivatePrimaryWindow=function(self,active) activated=activated+1;for _,f in ipairs(self.windows) do if f~=active and f.primaryPanel then f:Hide() end end end}
S.Book={Open=function(_,name) opened[#opened+1]=name or "journal";S.Panels:ActivatePrimaryWindow(nil) end}
local layers={{layerWidth=1000,layerHeight=668,tileWidth=256,tileHeight=256}}
local textures={11,12,13,14,15,16,17,18,19,20,21,22}
C_Map={GetMapInfo=function(id) return {name=id==1 and "Azshara" or "Barrens"} end,
GetMapArtLayers=function() return layers end,GetMapArtLayerTextures=function() return textures end}
C_MapExplorationInfo={GetExploredMapTextures=function() return {{textureWidth=256,textureHeight=256,offsetX=0,offsetY=0,fileDataIDs={101}}} end}
assert(loadfile(base.."/Map.lua"))("Gankmark",S)
assert(loadfile(base.."/MapArt.lua"))("Gankmark",S)
assert(loadfile(base.."/MapUI.lua"))("Gankmark",S)
local V=S.MapUI
local function click(widget) assert(widget.scripts.OnClick)(widget) end
check(not V.frame,"module load does not create or show a reading panel")
local art,status=V.MapArt(1)
check(status=="ready" and #art.tiles==12 and art.tiles[4].u==232/256 and art.tiles[9].v==156/256,"map art validates tiled layer and crops partial edge textures")
V:Open()
check(V.frame:IsShown() and not settings:IsShown() and registered==1 and activated==1,"map registers once and participates in mutual exclusion")
check(S.Panels.noteDraft=="unfinished" and S.db.notes["Player 1"]=="Draft remains","opening map preserves session drafts and authored records")
check(V.artStatus=="ready" and V.art:IsShown() and not V.fallback:IsShown(),"supported public map-art layer is displayed")
check(#V.pins<=64 and V.clustered.total==91,"map draws a bounded pool while keeping every selected event in clusters")
check(#V.visibleRecords==91 and V.listRows[1].record.name=="Player 1","map list includes retained encounter and evidence records")
check(V.pinCount.text:find("91 events",1,true),"pin summary reports event count independently of cluster count")
check(V.mapCount.text=="On this map: 91 events / names: 90" and V.coverage.text=="In this period: 93 / with coordinates: 92 / without: 1","map-local event/name counts are separate from period coverage")
check(V.overlays[1]:IsVisible() and V.overlays[1].drawLayer=="BORDER" and V.tiles[1].drawLayer=="BACKGROUND","explored map detail renders above base tiles on an explicit layer")
check(V.pinLayer:GetFrameLevel()>V.art:GetFrameLevel() and V.pins[1]:GetFrameLevel()>V.pinLayer:GetFrameLevel(),"pin canvas and buttons render above map texture frames")
for _,pin in ipairs(V.pins) do
    check(pin.border.drawLayer=="BACKGROUND" and pin.fill.drawLayer=="ARTWORK" and pin.fill.subLevel==1 and pin.label.drawLayer=="OVERLAY" and pin.label.subLevel==2,"pin border cannot cover colored fill or event count glyph")
    check(pin.label:IsVisible() and pin.label.text==tostring(pin.record.count),"every drawn pin has a visible numeric event count, including single events")
    local anchor=pin.points.CENTER
    check(anchor.x>=13 and anchor.x<=V.art:GetWidth()-13 and anchor.y<=-13 and anchor.y>=-(V.art:GetHeight()-13),"edge badges remain fully inside map canvas so their numbers are not clipped")
end
check(V.listRows[1].detail.text:find("Death / ",1,true) and V.listRows[1].place.text=="Azshara" and V.listRows[1].place:IsVisible(),"list rows expose event, date and saved place without requiring tooltip")
local firstRow=V.listRows[1];local marker=V.pinByRecord[firstRow.record]
local border=marker.border.color[1];local background=firstRow.bg.color[1]
check(marker.record.kind=="mixed" and marker.label.textColor[1]==0,"gold mixed markers use a dark number for contrast")
firstRow.scripts.OnEnter()
check(V.previewPin==marker and marker.border.color[1]~=border and not V.cluster,"event hover identifies its marker without selecting or filtering it")
firstRow.scripts.OnLeave()
check(V.previewPin==nil and marker.border.color[1]==border and firstRow.bg.color[1]==background,"leaving row restores marker and row")
marker.scripts.OnEnter()
check(firstRow.bg.color[1]~=background and not V.cluster and V.page==1,"hovering a marker locates corresponding rows without losing the page")
marker.scripts.OnLeave()
check(firstRow.bg.color[1]==background and not V.previewPin,"marker preview clears on leave")
click(V.mapSelect)
check(V.mapPicker:IsVisible() and V.mapChoices[1].count.text=="91" and V.mapChoices[2].count.text=="1","map picker visibly compares each saved map by event count")
click(V.mapChoices[2]);check(V.mapID==2 and not V.mapPicker:IsShown() and V.mapCount.text=="On this map: 1 events / names: 1","choosing a map updates local context rather than displaying global totals")
V:SelectMap(1)
local before=#created
V:Open();check(#created==before and registered==1,"reopening map reuses UI, map tiles, rows and pins")
click(V.pins[1]);check(V.cluster and #V.visibleRecords==#V.pins[1].record.records and V.cluster.kind=="mixed" and V.clearCluster:IsShown(),"cluster click exposes its exact members including mixed event kinds")
V.pins[1].scripts.OnEnter()
check(GameTooltip.lines[#GameTooltip.lines]:find("Click again",1,true),"selected marker explains how to leave its scoped results")
click(V.pins[1]);check(V.cluster==nil and #V.visibleRecords==91 and not V.clearCluster:IsShown() and not GameTooltip:IsShown(),"second marker click clears selection, stale tooltip and restores map results")
click(V.pins[1]);check(V.clearCluster.label.text=="Clear marker selection","selection reset label does not promise to remove search or period filters")
check(V.listRows[1].tipBody:find("Your position",1,true) and V.listRows[1].tipBody:find("Confirmed death",1,true),"record details retain position meaning and verified death label")
click(V.listRows[1]);check(opened[#opened]=="Player 1" and not V.frame:IsShown(),"list click opens exact dossier through normal panel policy")
V:Open();click(V.unknown)
check(V.mapID==false and V.groups:IsVisible() and not V.canvas:IsShown() and V.artStatus=="no_coordinates" and #V.visibleRecords==1,"old records use a full location browser instead of an empty map")
check(V.visibleRecords[1].name=="Old Player","unlocated group does not mix mapped records")
check(V.groupRows[1].record.zone=="Azshara" and V.groupRows[1].count.text=="1" and V.listRows[1]:GetWidth()==668,"legacy places and counts are visible beside wider contextual rows")
click(V.groupRows[1]);check(V.groupKey==V.groupRows[1].record.key and V.selection.count==1,"legacy place can be selected without assigning it map coordinates")
local beforeSearch=V.data;V.search:SetText("Missing");V.search.scripts.OnTextChanged(V.search)
check(V.selection.count==0 and V.listEmpty.text:find("No matches",1,true) and V.data==beforeSearch,"search refines existing projection without rebuilding or replacing period totals")
check(V.emptyAction:IsVisible() and V.emptyActionKind=="search","empty search offers a nearby recovery action")
click(V.emptyAction);check(V.selection.count==1 and V.groupKey~=nil and not V.emptyAction:IsShown(),"empty-state clear preserves selected place and hides action after recovery")
click(V.mapPrev);check(V.mapID==2,"previous map from unknown coordinates selects the last available map")
V:SelectMap(false)
click(V.mapNext);check(V.mapID==1 and V.artStatus=="ready","map navigation recovers from unlocated history")
V:SetKind("death");check(V.data.total==1 and #V.visibleRecords==1 and V.kindButtons.death.selected,"event-kind filter is applied to the data projection")
V:SetKind("all");V:SetPeriod("all");check(V.periodButtons.all.selected,"period controls reflect selected history scope")
V:SelectMap(2);check(#V.visibleRecords==1 and V.visibleRecords[1].name=="Other Map","map IDs never project records onto another map")
local api=C_Map;C_Map=nil;V:Render()
check(V.artStatus=="unsupported" and V.fallback:IsShown() and #V.visibleRecords==1,"missing map API leaves list and dossier access available")
check(not V.art:IsShown(),"failed art does not leave clickable map pins over fallback")
C_Map=api;C_Map.GetMapArtLayers=function() error("denied") end;V:Render()
check(V.artStatus=="unavailable" and V.fallback:IsShown(),"unavailable API fails into readable fallback without throwing")
C_Map.GetMapArtLayers=function() return layers end
local hidden={};issecretvalue=function(v) return v==hidden end
C_Map.GetMapArtLayers=function() return hidden end
check(V.MapArt(1)==nil,"secret layer collections are never inspected")
C_Map.GetMapArtLayers=function() return {{layerWidth=hidden,layerHeight=1,tileWidth=1,tileHeight=1}} end
check(V.MapArt(1)==nil,"secret dimensions are rejected before arithmetic")
C_Map.GetMapArtLayers=function() return {{layerWidth=90000,layerHeight=90000,tileWidth=256,tileHeight=256}} end
check(V.MapArt(1)==nil,"unsupported art dimensions cannot allocate an unbounded texture pool")
C_Map.GetMapArtLayers=function() return layers end;textures[3]=nil
check(V.MapArt(1)==nil,"incomplete texture arrays are not drawn as a misleading partial map")
textures[3]=999;V:Render();check(V.artStatus=="unavailable" and V.fallback:IsShown(),"failed native texture assignment falls back instead of presenting blank art as loaded")
textures[3]=13;V:Render();check(V.artStatus=="ready","explicit refresh recovers when map art becomes available")
V:SelectMap(1);local originalScope=V.selection;click(V.listNext);check(V.selection==originalScope,"paging reuses the filtered map projection");check(V.page==2 and V.listRows[1].record,"history list pages beyond the pin pool without discarding data")
V.listRows[1].scripts.OnEnter();check(GameTooltip:IsShown(),"history rows expose full contextual tooltip")
V:Close();check(not GameTooltip:IsShown() and not V.frame:IsShown(),"closing map hides its owned tooltip and reading surface")
V:Open();check(V:Status().pins<=64 and V:Status().records==93,"diagnostics reports rendering status and retained totals")
GetServerTime=nil;time=nil;V:SetPeriod("7d")
check(V.data.total==0 and V.mapCount.text=="Calendar time unavailable: choose All records.","missing calendar source explains why dated filters cannot select records")
V:SetPeriod("all");check(V.data.total==93,"all-records view remains usable without a clock")
GetServerTime=function() return now end;time=os.time
local dense={};for i=1,180 do dense[i]={seq=i,kind="encounter",name="Dense Player "..i,at=now-i,mapID=1,mapX=0,mapY=0} end
S.db.memory.events=dense;V:Refresh();V:SelectMap(1)
check(#V.pins<=64 and V.pins[1].label.text=="99+" and V.pins[1].tipTitle=="181 events in this area","dense areas retain exact totals in tooltip while bounded badge remains readable")
check(V.pins[1].tipBody:find("Nearby records are grouped",1,true),"cluster explanation does not claim all events share one exact position")
V:SelectMap(false)
check(V.fallbackTitle.text=="Every record has coordinates" and #V.visibleRecords==0 and V.groups:IsVisible() and not V.canvas:IsShown(),"empty unknown-coordinate group does not fabricate old records or blank-map presentation")
check(V.emptyActionKind=="map" and V.emptyAction:IsVisible(),"all-coordinate archive offers map navigation instead of an irrelevant time reset")
click(V.emptyAction);check(V.mapPicker:IsShown(),"empty coordinate-free history opens available maps directly")
V:ToggleMapPicker()
S.db.memory.events={};S.db.relations={people={}};V:Refresh()
check(V.data.total==0 and V.listEmpty:IsVisible(),"genuinely empty filtered archive exposes readable guidance in the active list")
check(V.listEmpty.text:find("another period",1,true) and not V.listEmpty.text:find("Older records",1,true),"empty archive offers useful filter guidance without inventing history")
local legacyHeavy={
    {seq=1,kind="encounter",name="Known Player",at=now,zone="Azshara",mapID=1,mapX=.2,mapY=.3},
    {seq=2,kind="encounter",name="Known Player",at=now-1,zone="Barrens",mapID=2,mapX=.4,mapY=.5},
}
for i=3,127 do legacyHeavy[i]={seq=i,kind="encounter",name="Old Player "..((i-3)%10+1),at=now-i,
    zone=i<=107 and "Azshara" or "Barrens",subZone=(i<=72 or i>107) and "Valormok" or nil} end
S.db.memory.events=legacyHeavy;V:Refresh();V:SelectMap(1)
check(V.mapCount.text=="On this map: 1 events / names: 1" and V.coverage.text=="In this period: 127 / with coordinates: 2 / without: 125","native two-of-127 case separates selected-map context from legacy coverage")
check(V.pins[1].label.text=="1" and V.pins[1].label:IsVisible() and V.pins[1].fill.drawLayer=="ARTWORK","single mapped event is a visible numbered colored badge rather than a white or blank pin")
click(V.unknown)
check(#V.visibleRecords==125 and #V.data.unlocatedGroups==3 and V.groups:IsVisible() and not V.canvas:IsShown(),"125 old records remain useful across three recorded places without a giant empty map")
check(V.groupRows[1].record.count==70 and V.groupRows[1].count.text=="70" and V.groupRows[1].sub.text=="Valormok","legacy location sidebar visibly exposes retained subzone and event count")
click(V.groupRows[1])
check(V.selection.count==70 and V.selection.players==10 and V.groupHelp.text:find("70 events / names: 10",1,true),"selected legacy place presents its own event and distinct-name totals")
check(V.listTitle.text=="Azshara / Valormok / 70" and V.listTitleHover.tipTitle=="Azshara / Valormok","selected location remains explicit above results independently of sidebar paging")
check(V.listRows[1].place.text=="Azshara / Valormok" and V.listRows[1]:GetWidth()==668 and V.listRows[1].detail.text:find("Encounter / ",1,true),"legacy rows show full saved place and event/date context at readable width")
V.search:SetText("PLAYER 1");V.search.scripts.OnTextChanged(V.search)
check(V.selection.count==14 and V.data.total==127 and V.coverage.text:find("127 / with coordinates: 2",1,true),"case-insensitive list search preserves separate period totals")
click(V.searchClear);click(V.listNext)
check(V.page==2 and V.listRows[1].record and V.selection.count==70,"legacy browsing pages all retained events beyond first six rows")
for i=3,127 do check(legacyHeavy[i].mapID==nil and legacyHeavy[i].mapX==nil,"browsing and searching do not fill old saved coordinates") end
-- Search repaints the existing map without refetching art or rebuilding history.
V:SelectMap(1);click(V.pins[1])
local pending={};C_Timer={After=function(delay,fn) check(delay==0.18,"typing is coalesced before updating map selection");pending[#pending+1]=fn end}
local artCalls,oldBuild,oldArt=0,S.MapHistory.Build,V.MapArt
S.MapHistory.Build=function() error("search must not rebuild retained history") end
V.MapArt=function(...) artCalls=artCalls+1;return oldArt(...) end
local projection=V.data
V.search:SetText("Missing");V.search.scripts.OnTextChanged(V.search)
check(V.cluster~=nil and V.selection.count==1,"typing waits for debounce before replacing current selection")
V.search:SetText("Known");V.search.scripts.OnTextChanged(V.search)
pending[1]();check(V.cluster~=nil,"obsolete delayed search cannot repaint a later query")
pending[2]()
check(V.cluster==nil and V.selection.count==1 and V.clustered.total==1 and V.data==projection and artCalls==0,"search resets stale cluster and synchronizes pins and list without art queries")
V.search:SetText("Missing");V.search.scripts.OnTextChanged(V.search);pending[#pending]()
check(V.selection.count==0 and V.clustered.total==0 and not V.pins[1]:IsVisible() and V.listEmpty:IsVisible(),"unmatched search hides old pins and shows empty result guidance")
check(V.selectionSummary.text:find("Clear the search",1,true) and not V.selectionSummary.text:find("Click a marker",1,true),"zero-result map does not instruct the user to click nonexistent pins")
V.search:SetText("Known");V.search.scripts.OnTextChanged(V.search)
local stale=pending[#pending];click(V.searchClear);stale()
check(V.query=="" and V.selection.count==1 and V.clustered.total==1 and V.pins[1]:IsVisible(),"clear restores pins and list and cancels queued search")
V.search:SetText("Known");V.search.scripts.OnTextChanged(V.search)
local queued=pending[#pending];V:SelectMap(2);click(V.pins[1]);queued()
check(V.mapID==2 and V.cluster==V.pins[1].record,"a delayed search from the previous map cannot erase a newly selected pin")
V:SelectMap(1);click(V.searchClear)
V.search:SetText("Missing");V.search.scripts.OnTextChanged(V.search)
local closed=pending[#pending];V:Close();closed()
check(not V.frame:IsShown() and V.selection.count==1,"delayed callback cannot repaint a closed panel")
S.MapHistory.Build=oldBuild;V.MapArt=oldArt;C_Timer=nil;V:Open();click(V.searchClear)
check(V:Status().overlays==1 and V:Status().baseOnly==false,"diagnostic baseOnly remains false when explored detail is drawn")
local explored=C_MapExplorationInfo.GetExploredMapTextures
C_MapExplorationInfo.GetExploredMapTextures=function() return {{textureWidth=256,textureHeight=256,offsetX=0,offsetY=0,fileDataIDs={999}}} end
V:Render()
check(V.art:IsShown() and V:Status().overlays==0 and V:Status().overlayFailures==1 and V:Status().baseOnly==true,"rejected optional texture retains base map and reports actual drawn detail")
C_MapExplorationInfo.GetExploredMapTextures=explored;V:Render()
S.db.memory.events={};S.db.relations={people={}};V:SetPeriod("today");V:SetKind("death")
check(V.emptyActionKind=="events","empty event-type filter offers all event types before changing time scope")
click(V.emptyAction);check(V.kind=="all" and V.period=="today" and V.emptyActionKind=="period","event recovery preserves selected period and offers archive next")
click(V.emptyAction);check(V.period=="all" and not V.emptyAction:IsShown(),"all-empty archive stops suggesting ineffective filter resets")
local manyMaps={};for i=1,15 do manyMaps[i]={seq=i,kind="encounter",name="Map Person "..i,at=now-i,zone="Map zone",mapID=i,mapX=.5,mapY=.5} end
S.db.memory.events=manyMaps;V:Refresh();check(V.mapID~=false,"refresh leaves empty unlocated view once valid maps exist");V:SelectMap(15);V.mapPickerPage=1;V:ToggleMapPicker()
check(V.mapPickerPage==3 and V.mapChoices[3].record.id==15 and V.mapChoices[3].selected,"map picker reopens on selected map page after arrow or programmatic navigation")
V:ToggleMapPicker()
check(#S.Locale.conflicts==0,"new English catalog does not override existing translations")
for _,widget in ipairs(created) do
    for _,key in ipairs({"text","tipTitle","tipBody"}) do
        local value=widget[key]
        if type(value)=="string" then check(not value:find("[\208\209][\128-\191]"),"English map UI contains untranslated text: "..value) end
    end
end
print("PASS map_ui: "..checks.." assertions (simulated Lua 5.1)")
