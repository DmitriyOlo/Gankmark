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
function methods:GetOwner() return self.owner end
function methods:AddLine(text) self.lines[#self.lines+1]=text end
for _,key in ipairs({"SetClampedToScreen","SetMovable","RegisterForDrag"}) do methods[key]=function() end end
UIParent=make("Frame","UIParent");UIParent:SetSize(1400,900)
GameTooltip=make("GameTooltip","GameTooltip",UIParent);UISpecialFrames={};STANDARD_TEXT_FONT="Test"
GetTime=function() return now end
function methods:SetTexture(value) self.texture=value;return value~=999 end
function methods:SetTexCoord(...) self.texCoords={...} end
local S={};assert(loadfile(base.."/Compat.lua"))("Gankmark",S)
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
assert(loadfile(base.."/Map.lua"))("Gankmark",S)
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
local before=#created
V:Open();check(#created==before and registered==1,"reopening map reuses UI, map tiles, rows and pins")
click(V.pins[1]);check(V.cluster and #V.visibleRecords==#V.pins[1].record.records and V.cluster.kind=="mixed" and V.clearCluster:IsShown(),"cluster click exposes its exact members including mixed event kinds")
check(V.listRows[1].tipBody:find("Your position",1,true) and V.listRows[1].tipBody:find("Confirmed death",1,true),"record details retain position meaning and verified death label")
click(V.listRows[1]);check(opened[#opened]=="Player 1" and not V.frame:IsShown(),"list click opens exact dossier through normal panel policy")
V:Open();click(V.unknown)
check(V.mapID==false and V.fallback:IsShown() and V.artStatus=="no_coordinates" and #V.visibleRecords==1,"old records without coordinates remain readable and produce no invented pin")
check(V.visibleRecords[1].name=="Old Player","unlocated group does not mix mapped records")
check(V.fallbackTitle.text=="History without coordinates","actual legacy history receives missing-coordinates explanation")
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
V:SelectMap(1);click(V.listNext);check(V.page==2 and V.listRows[1].record,"history list pages beyond the pin pool without discarding data")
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
check(V.fallbackTitle.text=="Every record has coordinates" and #V.visibleRecords==0,"empty unknown-coordinate group does not claim older records exist")
S.db.memory.events={};S.db.relations={people={}};V:Refresh()
check(V.data.total==0 and V.fallbackTitle.text=="No records in this period","genuinely empty filtered archive has its own state")
check(V.fallbackText.text:find("another period",1,true) and not V.fallbackText.text:find("Older records",1,true),"empty archive offers useful filter guidance without inventing history")
check(#S.Locale.conflicts==0,"new English catalog does not override existing translations")
for _,widget in ipairs(created) do
    for _,key in ipairs({"text","tipTitle","tipBody"}) do
        local value=widget[key]
        if type(value)=="string" then check(not value:find("[\208\209][\128-\191]"),"English map UI contains untranslated text: "..value) end
    end
end
print("PASS map_ui: "..checks.." assertions (simulated Lua 5.1)")
