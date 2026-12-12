-- Standalone Lua 5.1 fieldbook interaction test. No WoW client required.
-- Usage: lua tests/book.lua /path/to/Gankmark
local base=arg and arg[1] or "."
local checks,now,created=0,100,{}
local function check(ok,name) assert(ok,name);checks=checks+1 end
local methods={}
local function make(kind,name,parent,template)
    assert(not template or not template:find("Secure"),"history must never create secure controls")
    local f=setmetatable({kind=kind,name=name,parent=parent,scripts={},points={},shown=true},{__index=methods})
    created[#created+1]=f;return f
end
CreateFrame=make
function methods:CreateTexture(name,layer,template,sublevel)
    local texture=make("Texture",name,self,template);texture.drawLayer=layer or "ARTWORK";texture.sublevel=sublevel or 0;return texture
end
function methods:CreateFontString() return make("FontString",nil,self) end
function methods:SetDrawLayer(layer,sublevel) self.drawLayer=layer;self.sublevel=sublevel or 0 end
function methods:SetColorTexture(r,g,b,a) self.color={r,g,b,a or 1} end
function methods:SetTextColor(r,g,b,a) self.textColor={r,g,b,a or 1} end
function methods:SetBackdrop(value) self.backdrop=value end
function methods:SetBackdropColor(r,g,b,a) self.backdropColor={r,g,b,a or 1} end
function methods:SetFont(path,size,flags) self.fontSize=size end
function methods:SetAlpha(value) self.alpha=value end
function methods:SetPoint(point,relative,relativePoint,x,y) self.points[point]={relative=relative,point=relativePoint,x=x,y=y} end
function methods:ClearAllPoints() self.points={} end
function methods:SetSize(w,h) self.w,self.h=w,h end
function methods:SetWidth(w) self.w=w end
function methods:SetHeight(h) self.h=h end
function methods:GetWidth() return self.w end
function methods:GetHeight() return self.h end
function methods:SetText(v) self.text=v or "";if self.kind=="GameTooltip" then self.lines={self.text} end end
function methods:AddLine(value) self.lines=self.lines or {};self.lines[#self.lines+1]=value end
function methods:GetText() return self.text or "" end
function methods:SetScript(key,fn) self.scripts[key]=fn end
function methods:GetScript(key) return self.scripts[key] end
function methods:SetScale(v) self.scale=v end
function methods:SetFrameStrata(v) self.strata=v end
function methods:EnableMouse(v) self.mouse=v end
function methods:ClearFocus() self.focused=false end
function methods:Show() self.shown=true end
function methods:Hide() self.shown=false;if self.scripts.OnHide then self.scripts.OnHide(self) end end
function methods:IsShown() return self.shown end
function methods:IsMouseOver() return self.mouseOver==true end
function methods:SetOwner(v) self.owner=v end
function methods:GetOwner() return self.owner end
function methods:SetVerticalScroll(value) self.scroll=value end
function methods:GetVerticalScroll() return self.scroll or 0 end
function methods:StartMoving() self.moving=true end
function methods:StopMovingOrSizing() self.moving=false end
for _,n in ipairs({"SetMultiLine","SetScrollChild","SetAutoFocus","SetMaxLetters","SetClampedToScreen","SetJustifyH","SetMovable","SetBackdropBorderColor","RegisterForDrag","SetWordWrap","EnableMouseWheel"}) do methods[n]=function() end end
UIParent=make("Frame","UIParent");UIParent:SetSize(1200,900)
GameTooltip=make("GameTooltip","GameTooltip",UIParent);UISpecialFrames={}
GetTime=function() return now end;GetLocale=function() return "ruRU" end;STANDARD_TEXT_FONT="Test"
date=os.date
local S={}
assert(loadfile(base.."/Compat.lua"))("Gankmark",S)
S.db={notes={},watchlist={}}
local calls,edits,toggles,copies=0,{},{},{}
local wall=1700000100;local presence={}
local people={};local events={}
for i=1,17 do
    local name="Scout "..i;people[i]={name=name,className=i%2==0 and "Mage" or "Rogue",level=60,lastSeen=wall-i,encounters=i}
    if i%2==0 then S.db.watchlist[name]=true end
end
for i=1,14 do events[i]={name=people[(i%3)+1].name,kind="encounter",at=1700000000-i*1800,stamp="14.11.2023 12:00",zone="Hillsbrad"} end
S.Features={Fold=string.lower,ToggleWatch=function(r) toggles[#toggles+1]=r.name;S.db.watchlist[r.name]=not S.db.watchlist[r.name];S.Memory.revision=S.Memory.revision+1 end}
S.Panels={ShowNote=function(_,name) edits[#edits+1]=name end,ShowCopy=function(_,title,value) copies[#copies+1]={title=title,value=value} end}
S.Memory={revision=1,liveRevision=1,WallNow=function() return wall end,Presence=function(name) return presence[name] or {state="archive"} end,Export=function(name) return "Досье "..name end,
    People=function(query,only)
        calls=calls+1;local out={};for _,p in ipairs(people) do if (not only or S.db.watchlist[p.name]) and (query=="" or (p.name.." "..p.className):lower():find(query:lower(),1,true)) then out[#out+1]=p end end;return out
    end,
    Get=function(name) for _,p in ipairs(people) do if p.name==name then return p end end end,
    Timeline=function(name) local out={};for _,e in ipairs(events) do if not name or e.name==name then out[#out+1]=e end end;return out end,
    Summary=function(name) return name.." has been encountered along the northern road." end,
    Age=function() return "2 часа назад" end,
    DescribeEvent=function() return "Повторная встреча." end}
assert(loadfile(base.."/Book.lua"))("Gankmark",S)
local B=S.Book
local function click(widget) assert(widget.scripts.OnClick)(widget) end
B:Open(nil,false)
do
    local reads=calls;B:StepEvents(1);B:Wheel(-1,true)
    check(B.eventPage==2 and B.page==2 and calls==reads,"turning either page reuses the visible journal snapshot")
    S.Memory.revision=S.Memory.revision+1;B:StepEvents(-1)
    check(calls>reads,"new archive revision invalidates the snapshot even before next tick")
    B:Wheel(1,true)
end
check(B.root:IsShown() and B.root.mouse and B.root.strata=="DIALOG","book absorbs input above live controls")
-- BackdropTemplate owns a BACKGROUND texture. A same-layer paper rectangle is
-- not a reliable surface above that cover; creation order alone hid this bug.
local layerRank={BACKGROUND=0,BORDER=1,ARTWORK=2,OVERLAY=3,HIGHLIGHT=4}
local function luminance(color)
    local weights={0.2126,0.7152,0.0722};local value=0
    for i=1,3 do local c=color[i];value=value+weights[i]*(c<=0.04045 and c/12.92 or ((c+0.055)/1.055)^2.4) end
    return value
end
local function paperAt(x,y)
    local cover=B.root.backdropColor;local color={cover[1],cover[2],cover[3]};local candidates={}
    for index,region in ipairs(created) do
        local point=region.points.TOPLEFT
        if region.kind=="Texture" and region.parent==B.root and region.color and point and point.relative==B.root and point.point=="TOPLEFT"
            and x>=(point.x or 0) and x<(point.x or 0)+(region.w or 0) and y>=-(point.y or 0) and y<-(point.y or 0)+(region.h or 0)
            and (layerRank[region.drawLayer] or 0)>layerRank.BACKGROUND then
            candidates[#candidates+1]={region=region,index=index}
        end
    end
    table.sort(candidates,function(a,b)
        local ar,br=layerRank[a.region.drawLayer],layerRank[b.region.drawLayer]
        if ar~=br then return ar<br end
        if a.region.sublevel~=b.region.sublevel then return a.region.sublevel<b.region.sublevel end
        return a.index<b.index
    end)
    local paper=false
    for _,item in ipairs(candidates) do
        local region=item.region;local alpha=region.color[4]*(region.alpha or 1)
        if alpha>=0.999 and luminance(region.color)>0.4 then paper=true end
        for i=1,3 do color[i]=region.color[i]*alpha+color[i]*(1-alpha) end
    end
    return color,paper
end
local function contrast(a,b)
    local x,y=luminance(a),luminance(b);return (math.max(x,y)+0.05)/(math.min(x,y)+0.05)
end
for _,point in ipairs({{80,110},{80,520},{400,110},{800,520}}) do
    local surface,paper=paperAt(point[1],point[2])
    check(paper and luminance(surface)>0.4,"opaque light paper remains above the leather backdrop at reading point "..point[1]..","..point[2])
end
local leftPaper=paperAt(80,110);local rightPaper=paperAt(400,110)
check(B.rows[1].name.fontSize>=11 and B.rows[1].meta.fontSize>=11 and contrast(B.rows[1].name.textColor,leftPaper)>=4.5 and contrast(B.rows[1].meta.textColor,leftPaper)>=4.5,"people names and secondary metadata have readable size and contrast on the actual left page surface")
check(B.story.fontSize>=11 and B.meta.fontSize>=11 and contrast(B.story.textColor,rightPaper)>=4.5 and contrast(B.meta.textColor,rightPaper)>=4.5,"dossier prose and secondary text contrast with the actual right page surface")
check(#UISpecialFrames==1 and UISpecialFrames[1]=="GankmarkFieldbook","Escape registration")
check(B.mode=="journal" and B.eventsPage.text=="1-6 / 14","global timeline includes all people")
check(B.rows[7].record~=nil and #B.rows==7,"seven readable index rows leave room for relation filters")
click(B.eventsNext);check(B.eventPage==2 and B.eventRows[1].event==events[7],"event pagination")
local wanted=B.eventRows[1].event.name;click(B.eventRows[1]);check(B.mode=="dossier" and B.selected==wanted,"journal opens dossier without targeting")
click(B.editNote);check(edits[1]==wanted,"note action passes exact historic name")
click(B.danger);check(toggles[1]==wanted,"watch action passes exact historic name")
B:Open(nil,true)
check(B.mode=="dossier" and B.watchedOnly and S.db.watchlist[B.selected],"watchlist command opens watched dossier catalog")
B:Open("Unknown Traveler")
check(B.selected=="Unknown Traveler" and B.identity.text=="Unknown Traveler","unknown requested dossier never substitutes another person")
B:Open("Scout 3",false);B.search:SetText("Mage");B.search.scripts.OnTextChanged(B.search,true)
check(B.query=="Mage" and B.selected=="Scout 3" and B.outsideFilter and B.reveal:IsShown(),"search preserves chosen dossier and explicitly marks filter mismatch")
local longStory=string.rep("Очень длинное название местности и обстоятельства встречи. ",12)
B:SetStory(longStory)
local _,breaks=B.story.text:gsub("\n","")
check(breaks<=2 and B.story.text:find("...",1,true) and B.fullStory==longStory,"long story is compact with full text retained")
B.storyHit.scripts.OnEnter()
check(GameTooltip.owner==B.storyHit and GameTooltip:IsShown(),"full summary is available on hover")
B.storyHit.scripts.OnLeave()
local frameCount=#created
now=now+2;S.Memory.revision=S.Memory.revision+1;B:Tick()
check(B.query=="Mage" and B.search.text=="Mage" and B.selected=="Scout 3","live updates preserve search and selection")
check(#created==frameCount,"refresh reuses every widget")
B.storyHit.scripts.OnEnter();now=now+2;S.Memory.revision=S.Memory.revision+1;B:Tick()
check(B.tooltipOwner==B.storyHit and GameTooltip:IsShown(),"refresh preserves hovered story tooltip")
B:Open("Scout 4",false)
check(B.tooltipOwner==nil,"navigation dismisses previous dossier tooltip")
B:Hide();local prior=calls;now=now+2;S.Memory.revision=S.Memory.revision+1;B:Tick();check(calls==prior,"hidden book does not rebuild data")
B:Open(nil,false);B.query="";B.search:SetText("");B:Render();click(B.peopleNext)
check(B.page==2 and B.rows[1].record.name=="Scout 8","people pagination")
-- Incoming encounters must not change the identity underneath a pending click.
B:Open(nil,false)
local hovered=B.rows[2];local pendingName=hovered.record.name
hovered.scripts.OnEnter()
table.insert(people,1,{name="Fresh Arrival",className="Mage",lastSeen=wall+1,encounters=1})
now=now+2;S.Memory.revision=S.Memory.revision+1;B:Tick()
check(hovered.record.name==pendingName,"incoming person preserves hovered row identity")
click(hovered)
check(B.selected==pendingName,"pending person click opens the name that was hovered")
hovered.scripts.OnLeave();table.remove(people,1);S.Memory.revision=S.Memory.revision+1;B:Open(nil,false)
hovered=B.rows[2];pendingName=hovered.record.name;hovered.scripts.OnEnter()
table.insert(people,1,{name="Fresh Arrival",className="Mage",lastSeen=wall+1,encounters=1})
now=now+2;S.Memory.revision=S.Memory.revision+1;B:Tick();hovered.scripts.OnLeave();B:Tick()
check(hovered.record.name~=pendingName,"deferred person update applies after pointer leaves")
table.remove(people,1);S.Memory.revision=S.Memory.revision+1;B:Open(nil,false)
local eventRow=B.eventRows[2];local pendingEvent=eventRow.event
eventRow.scripts.OnEnter()
table.insert(events,1,{name="Scout 1",kind="encounter",at=1700000100,zone="Arathi"})
now=now+2;S.Memory.revision=S.Memory.revision+1;B:Tick()
check(eventRow.event==pendingEvent,"incoming event preserves hovered timeline identity")
click(eventRow);check(B.selected==pendingEvent.name,"pending timeline click opens original dossier")
eventRow.scripts.OnLeave();table.remove(events,1);S.Memory.revision=S.Memory.revision+1
B:Open(nil,true);B.search:SetText("Mage");B.search.scripts.OnTextChanged(B.search,true)
B:Open("Scout 17")
check(B.query=="" and B.search.text=="" and not B.watchedOnly,"explicit dossier clears incompatible search and watch filters")
check(B.page==3 and B.rows[3].record.name=="Scout 17","explicit dossier jumps to requested name page")
B:Open(nil,false)
local savedEvents=#events;local savedPeople=#people;local oldEdits=#edits;local oldToggles=#toggles
B:Demo();click(B.editNote);click(B.danger);click(B.noteFrame)
check(B.demo and B.subtitle.text:find("ВЫМЫШЛЕНЫ",1,true),"demo is visibly fictional")
check(#events==savedEvents and #people==savedPeople and #edits==oldEdits and #toggles==oldToggles,"demo cannot change live notes watchlist or archive")
click(B.demoExit);check(not B.demo and B.rows[1].record==people[1],"demo returns to real archive")
-- Reading context survives both closing and a round trip through a dossier.
B:Open(nil,false);B.query="Scout";B.search:SetText("Scout");B.eventPage=2;B.page=2;B.period="today";B.eventKind="encounter";B:Render()
local saved=B:SnapshotView();B:Toggle();B:Toggle()
check(B.mode==saved.mode and B.page==saved.page and B.eventPage==saved.eventPage and B.query==saved.query and B.period==saved.period and B.eventKind==saved.eventKind,"reopening remembers complete reading context")
click(B.eventRows[1]);check(B.back:IsShown(),"timeline-to-dossier exposes return navigation")
do
    local dossier=B.selected;B:Demo();click(B.demoExit)
    check(B.back:IsShown() and B.returnView and B.selected==dossier,"demo exit preserves the dossier's return route to the filtered journal")
    local origin;S.People={Open=function(_,v) origin=v end}
    click(B.playerActions);B:Hide()
    check(origin and origin.returnView and origin.selected==dossier,"player actions keep a route to the dossier and its journal")
    B:ResumeOrigin(origin);S.People=nil
end
B.search:SetText("Mage");B.search.scripts.OnTextChanged(B.search,true)
click(B.back)
check(B.mode=="journal" and B.query=="Scout" and B.search.text=="Scout" and B.eventPage==saved.eventPage and B.page==saved.page and B.period=="today" and B.eventKind=="encounter","back restores timeline filters query and independent pages")
click(B.searchClear);check(B.query=="" and B.search.text=="" and B.page==1,"clear search restores index without command entry")
-- Mouse wheel belongs to the page under the cursor.
B:Open(nil,false);B.period="all";B.eventKind="all";B:Render();B:Wheel(-1,true)
check(B.page==2 and B.eventPage==1,"left wheel pages the people index only")
B:Wheel(-1,false);check(B.page==2 and B.eventPage==2,"right wheel pages chronology only")
B.peopleArea.mouseOver=true;B.root.scripts.OnMouseWheel(B.root,1);B.peopleArea.mouseOver=false
check(B.page==1 and B.eventPage==2,"root wheel recognizes empty space in left page")
-- Today excludes unknown dates; kind filters combine with the period.
local savedFeed=events
events={{name="Scout 1",kind="encounter",at=wall,zone="Arathi"},{name="Scout 1",kind="note",at=wall-10},{name="Scout 2",kind="watch",at=wall-20},{name="Scout 2",kind="unwatch",at=wall-30},{name="Scout 1",kind="target",at=wall-40},{name="Scout 1",kind="note",at=wall-86400},{name="Scout 1",kind="note"}}
B:Open(nil,false);click(B.periodToday);click(B.kindButtons.notes)
check(B.eventRows[1].event==events[2] and B.eventRows[3].event==events[4] and not B.eventRows[4]:IsShown(),"today plus personal marks filter matches note watch unwatch only")
click(B.kindButtons.target);check(B.eventRows[1].event==events[5] and not B.eventRows[2]:IsShown(),"target filter shows explicit target observations")
click(B.periodAll);click(B.kindButtons.notes)
check(B.eventRows[5].event==events[7],"all time retains undated valid events")
wall=nil;click(B.periodToday);check(not B.eventRows[1]:IsShown() and B.timelineHelp.text~="","today without reliable absolute clock has honest empty result")
wall=1700000100;events=savedFeed;B.period="all";B.eventKind="all"
-- Live state is independent from archived narrative and never reorders hovered rows.
B:Open("Scout 3");presence["Scout 3"]={state="live",targetsMe=true};S.Memory.liveRevision=2;now=now+1;B:Tick()
check(B.presence.text:find("Есть свежие данные",1,true) and B.presence.text:find("выбрал тебя целью",1,true),"dossier distinguishes available live data and explicit target state")
local row=B.rows[1];row.scripts.OnEnter();local held=row.record.name
presence["Scout 3"]={state="stale",age=12,remaining=28};S.Memory.liveRevision=3;now=now+1;B:Tick()
check(B.presence.text:find("12 с без данных",1,true) and row.record.name==held,"stale presence countdown updates while hovered identity stays stable")
row.scripts.OnLeave();presence["Scout 3"]={state="archive"};S.Memory.liveRevision=4;now=now+1;B:Tick()
check(B.presence.text:find("Архив",1,true),"archive never claims current visibility")
click(B.copy);check(copies[#copies].title=="Досье: Scout 3" and copies[#copies].value=="Досье Scout 3","copy opens exact dossier snapshot without sending or targeting")
local copyCount=#copies;B:Demo();click(B.copy);check(#copies==copyCount,"demo cannot export fictional content as a real dossier")
click(B.demoExit);check(B.selected=="Scout 3" and B.mode=="dossier","leaving demo restores real reading context")
S.db.notes["Scout 3"]=string.rep("Длинная заметка. ",40);B:Render()
local _,noteLines=B.noteText.text:gsub("\n","")
check(noteLines<=1 and B.noteText.text:find("...",1,true),"long note preview remains in two rows")
B.noteFrame.scripts.OnEnter();check(B:GetNote(B.selected)==S.db.notes["Scout 3"] and GameTooltip.owner==B.noteFrame,"full long note remains available on hover")
B.noteFrame.scripts.OnLeave()
-- 0.8 index filters and ordering never change the meaning of the selected dossier.
B:Open("Scout 3");B.search:SetText("no such person");B.search.scripts.OnTextChanged(B.search,true)
check(B.selected=="Scout 3" and B.outsideFilter and B.presence.text:find("Досье вне фильтра",1,true) and not B.rows[1]:IsShown(),"empty search keeps chosen identity with explicit mismatch state")
click(B.reveal);check(B.query=="" and not B.watchedOnly and not B.liveOnly and B.selected=="Scout 3" and not B.outsideFilter,"show in list clears restrictions without changing dossier")
local savedPeopleList=people
people={{name="Beta",className="Mage",lastSeen=10,encounters=5},{name="Alpha",className="Mage",lastSeen=10,encounters=5},{name="Gamma",className="Mage",lastSeen=20,encounters=2}}
B:Open(nil,false);B:SetSort("recent")
check(B.rows[1].record.name=="Gamma" and B.rows[2].record.name=="Alpha" and B.rows[3].record.name=="Beta","recent order uses observation date then deterministic name tie")
B:SetSort("frequent");check(B.rows[1].record.name=="Alpha" and B.rows[2].record.name=="Beta" and B.rows[3].record.name=="Gamma","frequent order uses encounters then date and deterministic name tie")
B:SetSort("alpha");check(B.rows[1].record.name=="Alpha" and B.rows[3].record.name=="Gamma","alphabetical order does not inherit lastSeen ordering")
click(B.sortControl);check(B.sortMode=="recent","sort control cycles back to recent order")
B:SetSort("frequent");local heldRow=B.rows[1];local heldName=heldRow.record.name;heldRow.scripts.OnEnter()
table.insert(people,1,{name="Frequent Newcomer",className="Rogue",encounters=99,lastSeen=30});S.Memory.revision=S.Memory.revision+1;now=now+2;B:Tick()
check(heldRow.record.name==heldName,"frequent sort cannot replace a hovered dossier on incoming records")
heldRow.scripts.OnLeave();B:Tick();check(B.rows[1].record.name=="Frequent Newcomer","pending frequent order updates after pointer leaves")
people=savedPeopleList;B:SetSort("recent");B:Open("Scout 3");presence={['Scout 1']={state="live"},['Scout 2']={state="stale",age=1,remaining=39}}
S.Memory.liveRevision=S.Memory.liveRevision+1;click(B.filterLive)
check(B.liveOnly and not B.watchedOnly and B.rows[1].record.name=="Scout 1" and not B.rows[2]:IsShown(),"now filter admits fresh observed profiles only")
check(B.selected=="Scout 3" and B.outsideFilter,"now filter marks archived selected dossier rather than silently replacing it")
B.mode="journal";B:Render();for _,row in ipairs(B.eventRows) do if row:IsShown() then check(row.event.name=="Scout 1","now index filter also scopes chronology") end end
local activeRow=B.rows[1];activeRow.scripts.OnEnter();presence['Scout 1']={state="stale",age=2,remaining=38};S.Memory.liveRevision=S.Memory.liveRevision+1;now=now+2;B:Tick()
check(activeRow.record.name=="Scout 1","live filter exit is deferred while its row is hovered")
activeRow.scripts.OnLeave();B:Tick();check(not B.rows[1]:IsShown() and B.emptyPeople.text:find("свежими данными",1,true),"live filter removes stale member after pointer leaves")
B:SetSort("frequent");local oldSort=B.sortMode;B:Demo();click(B.demoExit)
check(B.liveOnly and B.sortMode==oldSort,"demo return restores live filter and sort mode")
B:Open("Scout 17");check(not B.liveOnly and not B.watchedOnly and B.query=="" and not B.outsideFilter,"direct dossier link clears current-only restriction")
local matching=false;for _,row in ipairs(B.rows) do if row.record and row.record.name=="Scout 17" then matching=true end end
check(matching,"direct dossier link locates selected name under chosen sort")
B:SetSort("recent");B:Open(nil,false)
-- New chronology records cannot shift a page the reader has already reached.
local archiveEvents=events;events={}
for i=1,24 do events[i]={seq=100-i,name="Scout 1",kind="encounter",at=wall-i,zone="Arathi"} end
B:Open(nil,false);B:StepEvents(1);local anchor=B.eventRows[1].event;local nextUnread=B.eventRows[6].event.seq-1
check(B.eventOffset==7 and anchor==events[7],"older chronology page establishes first visible event anchor")
table.insert(events,1,{seq=101,name="Scout 2",kind="encounter",at=wall+1});table.insert(events,1,{seq=102,name="Scout 2",kind="encounter",at=wall+2})
S.Memory.revision=S.Memory.revision+1;now=now+2;B:Tick()
check(B.eventRows[1].event==anchor and B.eventOffset==9 and B.eventsPage.text=="9-14 / 26","new events preserve older page and show exact retained range")
B:StepEvents(1);check(B.eventRows[1].event.seq==nextUnread,"next chronology range neither repeats nor skips after incoming events")
B:StepEvents(-1);check(B.eventRows[1].event==anchor,"previous range returns to anchored reading position")
click(B.eventRows[2]);local returnAnchor=B.returnView.eventAnchor
table.insert(events,1,{seq=103,name="Scout 3",kind="encounter",at=wall+3});click(B.back)
check(B.eventRows[1].event==returnAnchor,"back finds prior chronology anchor after more incoming events")
B:Hide();table.insert(events,1,{seq=104,name="Scout 3",kind="encounter",at=wall+4});B:Toggle()
check(B.eventRows[1].event==returnAnchor,"reopening preserves anchored older chronology")
local retainedSeq=B.eventRows[1].event.seq
local cloned={};for _,e in ipairs(events) do local c={};for k,v in pairs(e) do c[k]=v end;cloned[#cloned+1]=c end;events=cloned
S.Memory.revision=S.Memory.revision+1;now=now+2;B:Tick()
check(B.eventRows[1].event.seq==retainedSeq,"chronology anchors survive rebuilt event tables with same sequence IDs")
do
    local nextRow=B.eventRows[6].event.seq-1
    table.insert(events,1,{seq=105,name="Scout 3",kind="encounter",at=wall+5})
    S.Memory.revision=S.Memory.revision+1
    B:StepEvents(1)
    check(B.eventRows[1].event.seq==nextRow,"a pending arrival between render and click must not repeat the last row")
end
click(B.periodToday);check(B.eventOffset==1,"explicit period change restarts at newest matching event")
do
    local savedWall=wall
    wall=wall+86400;B:Wheel(-1,true)
    check(B.eventTotal==0,"today pages invalidate at local midnight even without an archive revision")
    wall=savedWall;B:Hide()
    check(not B.pageData,"hidden journal does not retain its page cache")
    B:Toggle()
end
events=archiveEvents;B.period="all";B.eventKind="all";B:SetPeopleFilter("all");B:SetSort("recent")
-- 0.9 blacklist separates confirmed attacks from target observations and manual choices.
local oldSummary=S.Memory.Summary;local automatic={}
S.Blacklist={revision=1,Summary=function(name) return automatic[name] end}
S.db.watchlist["Scout 3"]=true
B:Open(nil,true)
check(B.peopleTitle.text=="ЧЁРНЫЙ СПИСОК" and B.filterWatch.label.text=="Чёрный список","watch catalog has explicit blacklist identity")
B:Open("Scout 3");check(B.reason.text:find("вручную",1,true) and B.danger.label.text=="Убрать из чёрного списка","manual record explanation is visible without inventing an attack")
automatic["Scout 3"]="Атака по тебе: Ледяная стрела. Предгорья Хилсбрада / 26.11.2026 05:40."
S.Blacklist.revision=2;now=now+2;B:Tick()
check(B.fullReason==automatic["Scout 3"] and B.fullStory:find(oldSummary("Scout 3"),1,true),"automatic reason and complete encounter history remain accessible together")
check(B.reason.text:find("Атака по тебе",1,true) and not B.reason.text:find("первым",1,true),"automatic record shows supported incoming action without first-attacker claim")
B.reasonHit.scripts.OnEnter();check(GameTooltip.owner==B.reasonHit and B.fullReason==automatic["Scout 3"],"blacklist reason has full hover detail")
B.reasonHit.scripts.OnLeave();S.db.watchlist["Scout 3"]=nil;S.Blacklist.revision=3;now=now+2;B:Tick()
check(B.fullStory==oldSummary("Scout 3") and B.danger.label.text=="В чёрный список","removed blacklist entry stops displaying its prior reason")
local previousEvents=events
events={{seq=501,name="Scout 1",kind="attack",at=wall,zone="Arathi"},{seq=500,name="Scout 1",kind="target",at=wall-1,zone="Arathi"},{seq=499,name="Scout 1",kind="encounter",at=wall-2,zone="Arathi"}}
B:Open(nil,false);click(B.kindButtons.attack)
check(B.eventRows[1].event==events[1] and not B.eventRows[2]:IsShown(),"attack chronology filter excludes mere target selection and encounter")
click(B.kindButtons.target);check(B.eventRows[1].event==events[2] and not B.eventRows[2]:IsShown(),"target chronology filter remains separate from confirmed attacks")
B.kindButtons.attack.scripts.OnEnter();now=now+2;B:Tick()
check(GameTooltip.owner==B.kindButtons.attack and B.tooltipOwner==B.kindButtons.attack,"attack filter explanation survives live refresh")
B.kindButtons.attack.scripts.OnLeave();events=previousEvents;B.eventKind="all";S.Blacklist=nil
-- 0.10 derived episodes retain their boundaries before filtering or unfolding.
local episodeFeed={}
local encounter={seq=901,name="Scout 1",kind="encounter",at=wall-86400,zone="Arathi"}
local target={seq=902,name="Scout 1",kind="target",at=wall,zone="Arathi"}
episodeFeed[1]={kind="episode",id="Scout 1:901",seq=902,name="Scout 1",at=wall,startedAt=wall-86400,zone="Arathi",title="Снова встретились",summary="Встреча и наблюдение цели",count=2,events={target,encounter},provenance="Наблюдения клиента"}
episodeFeed[2]={kind="episode",id="Scout 2:900",seq=900,name="Scout 2",at=wall-5,title="Атака по тебе",summary="Подтверждённое действие",count=1,events={{seq=900,name="Scout 2",kind="attack",at=wall-5}}}
S.Memory.Episodes=function(name)
    local result={};for _,ep in ipairs(episodeFeed) do if not name or ep.name==name then result[#result+1]=ep end end;return result
end
S.Memory.Summary=function(name)
    local lines={"Четыре встречи в двух местах.","Последнее наблюдение — у переправы."}
    if S.db.notes[name] then table.insert(lines,1,"Твоя заметка: "..S.db.notes[name]) end
    return {headline="Ваши пути пересекались не раз.",lines=lines,provenance="По сохранённым наблюдениям"}
end
B:Open("Scout 1")
check(B.story.text:find("Ваши пути",1,true) and B.fullStory:find("По сохранённым",1,true),"structured summary shows meaningful headline and retains its provenance")
check(B.eventRows[1].item==episodeFeed[1] and not B.eventRows[2]:IsShown(),"dossier begins with one complete episode rather than two raw events")
click(B.eventRows[1])
check(B.eventRows[2].item.kind=="raw" and B.eventRows[2].event==target and B.eventRows[3].event==encounter,"expanding episode reveals its original events newest first")
click(B.eventRows[1]);check(not B.eventRows[2]:IsShown(),"collapsing leaves the original episode boundary intact")
B:Open(nil,false);click(B.periodToday);click(B.kindButtons.target)
check(B.eventRows[1].item.id=="Scout 1:901" and B.eventRows[1].item.count==2 and not B.eventRows[2]:IsShown(),"period and kind match members without splitting the episode")
click(B.eventRows[1]);check(B.eventRows[3].event==encounter,"expanded matching episode retains older context excluded by the filter")
local viewBefore=B:SnapshotView();click(B.eventRows[1].openPerson)
check(B.selected=="Scout 1" and B.mode=="dossier","separate dossier link preserves exact episode identity")
click(B.back)
check(B.mode=="journal" and B.eventKind=="target" and B.period=="today" and B.expanded[viewBefore.eventAnchor.id],"back restores filters and unfolded episode")
B:Open(nil,false);B.period="all";B.eventKind="all";B:Render()
local heldEpisode=B.eventRows[1].item;B.eventRows[1].scripts.OnEnter()
table.insert(episodeFeed,1,{kind="episode",id="new",name="Scout 3",at=wall+1,title="Новая встреча",summary="",events={{name="Scout 3",kind="encounter",at=wall+1}},count=1})
S.Memory.revision=S.Memory.revision+1;now=now+2;B:Tick()
check(B.eventRows[1].item==heldEpisode,"incoming episodes cannot replace a hovered expandable header")
B.eventRows[1].scripts.OnLeave();B:Tick();check(B.eventRows[1].item.id=="new","episode order updates after pointer leaves")
episodeFeed={}
for i=1,18 do episodeFeed[i]={kind="episode",id="episode:"..i,seq=1000-i,name="Scout 1",at=wall-i,title="Встреча "..i,summary="У дороги",count=1,events={{seq=1000-i,name="Scout 1",kind="encounter",at=wall-i}}} end
B:Open(nil,false);B:StepEvents(1);local anchoredID=B.eventRows[1].item.id
local changed={};for _,ep in ipairs(episodeFeed) do local clone={};for k,v in pairs(ep) do clone[k]=v end;clone.seq=clone.seq+2000;changed[#changed+1]=clone end
table.insert(changed,1,{kind="episode",id="added",seq=9999,name="Scout 2",at=wall+10,title="Новая встреча",summary="",count=1,events={{seq=9999,name="Scout 2",kind="encounter",at=wall+10}}});episodeFeed=changed
S.Memory.revision=S.Memory.revision+1;now=now+2;B:Tick()
check(B.eventRows[1].item.id==anchoredID and B.eventOffset==8,"older episode anchor uses stable ID despite changed latest sequence and rebuilt tables")
B:StepEvents(1);check(B.eventRows[1].item.id=="episode:13","next page of episodes neither duplicates nor skips after insertion")
B:Open("Scout 1");check(B:PageSize()==4 and B.eventRows[4]:IsShown() and not B.eventRows[5]:IsShown(),"dossier uses four readable rows with separate summary reason and author controls")
check(-B.eventRows[4].points.TOPLEFT.y+B.eventRows[4].h+84<548,"last dossier row clears the fixed pager")
B:StepEvents(1);check(B.eventRows[1].item.id=="episode:5","dossier pagination uses its actual four-row budget")
-- Dated memories have an independent editor and never replace the quick note.
local recollections,saves,deletes={}, {}, {};local rejectSave=false;local serial=0
S.Memory.Recollections=function(name) local out={};for _,r in ipairs(recollections) do if not name or r.name==name then out[#out+1]=r end end;return out end
S.Memory.RecollectionStats=function() return {count=#recollections,max=200} end
S.Memory.SaveRecollection=function(name,value,id)
    saves[#saves+1]={name=name,text=value,id=id}
    if rejectSave then return nil,"Журнал воспоминаний полон. Черновик сохранён." end
    if value:match("^%s*$") then return nil,"Напиши несколько слов." end
    local entry
    if id then for _,r in ipairs(recollections) do if r.id==id then entry=r end end;if not entry then return nil,"Запись уже удалена." end
    else serial=serial+1;entry={id=serial,name=name,at=wall,zone="Arathi"};table.insert(recollections,1,entry) end
    entry.text=value;S.Memory.revision=S.Memory.revision+1;return entry
end
S.Memory.DeleteRecollection=function(id)
    deletes[#deletes+1]=id
    for i,r in ipairs(recollections) do if r.id==id then table.remove(recollections,i);S.Memory.revision=S.Memory.revision+1;return true end end
    return false
end
local quickNote="Постоянная короткая пометка";S.db.notes["Scout 1"]=quickNote
B:Open("Scout 1")
check(not B.story.text:find(quickNote,1,true) and B.fullStory:find(quickNote,1,true) and B.noteText.text:find(quickNote,1,true),"visible summary does not repeat the quick note while the complete narrative retains it")
click(B.recollectionsTab)
check(B.section=="recollections" and B.timelineHelp.text:find("воспоминаний",1,true),"empty author page teaches dated writing rather than claiming no encounters")
click(B.addRecollection)
check(B.memoryEditor:IsShown() and B.memoryEditor.mouse and B.memoryEditor.w==860 and B.memoryEditor.h==592,"memory editor has a full-book input shield")
local priorPage=B.page;B.memoryEditor.scripts.OnMouseWheel(B.memoryEditor,-1);check(B.page==priorPage,"editor wheel cannot page the archive underneath")
B.memoryEdit:SetText("Перешли реку вместе.");B.memoryEdit.scripts.OnTextChanged(B.memoryEdit)
S.Memory.revision=S.Memory.revision+1;now=now+2;B:Tick()
check(B.memoryEdit:GetText()=="Перешли реку вместе.","automatic archive refresh preserves unsaved author text")
B.memoryEdit.scripts.OnEscapePressed();click(B.addRecollection)
check(B.memoryEdit:GetText()=="Перешли реку вместе.","Escape keeps the per-person draft")
B.selected="Scout 2";click(B.memorySave)
check(saves[#saves].name=="Scout 1" and B.selected=="Scout 1" and recollections[1].name=="Scout 1","save is bound to editor identity even when background selection changes")
check(B.section=="recollections" and B.eventRows[1].item.kind=="recollection" and S.db.notes["Scout 1"]==quickNote,"dated memory has its own list and does not change quick note")
local createdAt=recollections[1].at;local savedID=recollections[1].id
click(B.eventRows[1]);B.memoryEdit:SetText("Перешли реку вместе. Вернулись северной дорогой.");B.memoryEdit.scripts.OnTextChanged(B.memoryEdit);click(B.memorySave)
check(saves[#saves].id==savedID and #recollections==1 and recollections[1].at==createdAt,"edit passes the original memory ID and retains original date")
click(B.addRecollection);B.memoryEdit:SetText(string.rep("я",401));B.memoryEdit.scripts.OnTextChanged(B.memoryEdit);local beforeSave=#saves;click(B.memorySave)
check(#saves==beforeSave and B.memoryCount.text=="401 / 400" and B.memoryEditor:IsShown(),"Unicode limit rejects overflow without submitting or losing draft")
B.memoryEdit:SetText(string.rep("я",400));B.memoryEdit.scripts.OnTextChanged(B.memoryEdit);rejectSave=true;click(B.memorySave)
check(B.memoryEditor:IsShown() and B.memoryEdit:GetText()==string.rep("я",400) and B.memoryStatus.text:find("полон",1,true),"storage rejection displays precise error and keeps all author text")
rejectSave=false;click(B.memorySave);check(#recollections==2 and not B.memoryEditor:IsShown(),"400 Cyrillic characters are accepted as 400 characters")
click(B.eventRows[1]);local beforeDelete=#deletes;click(B.memoryDelete)
check(#deletes==beforeDelete and B.memoryEditor:IsShown() and B.memoryDeletePending,"first delete click requests confirmation without changing stored words")
click(B.memoryCancel);check(#recollections==2,"cancel pending deletion keeps the dated memory")
click(B.eventRows[1]);click(B.memoryDelete);click(B.memoryDelete)
check(#recollections==1 and #deletes==beforeDelete+1 and S.db.notes["Scout 1"]==quickNote,"confirmed deletion removes only the selected dated memory")
click(B.addRecollection);B.memoryEdit:SetText("Черновик перед закрытием");B.memoryEdit.scripts.OnTextChanged(B.memoryEdit);B:Hide();B:Toggle();click(B.addRecollection)
check(B.memoryEdit:GetText()=="Черновик перед закрытием","closing the book also preserves the bound author draft")
click(B.memoryCancel);click(B.addRecollection);check(B.memoryEdit:GetText()=="","explicit discard removes only that draft");click(B.memoryClose)
B:EditRecollection({id=savedID,name="Scout 1",text="Недатированное воспоминание"})
check(B.memoryDate.text:find("Дата записи не сохранена",1,true),"editing an undated memory never invents the current date")
B.memoryEdit:SetText(string.rep("Строка\n",40));B.memoryEdit.scripts.OnTextChanged(B.memoryEdit)
check(B.memoryEdit.h>178,"multiline author text grows the scroll child instead of clipping its later paragraphs")
B.memoryEdit.scripts.OnCursorChanged(B.memoryEdit,0,-650,0,18)
check(B.memoryScroll.scroll==490,"caret near the bottom scrolls the growing author sheet into view")
click(B.memoryCancel)
B:SetSection("recollections");local authorView=B:SnapshotView();local beforeDemoSaves=#saves;local beforeDemoDeletes=#deletes
B:Demo();click(B.recollectionsTab);click(B.addRecollection);click(B.eventRows[1]);click(B.memorySave);click(B.memoryDelete)
check(#saves==beforeDemoSaves and #deletes==beforeDemoDeletes and not B.memoryEditor:IsShown(),"fictional memories never open a writable editor or call storage APIs")
click(B.demoExit);check(B.section==authorView.section and B.selected==authorView.selected,"leaving demo restores the author's reading section")
click(B.tabJournal);check(B.mode=="journal" and not B.footer.text:find("Твоих записей",1,true),"chronicle footer describes episodes after leaving the author section")
-- 0.11 relation tags: personal intent is distinct from observed evidence.
local personalTags,autoTags,relationWrites,relationForgets={},{},{},{}
local relationFailure=false
local tagNames={favorite="Избранное",friend="Приятель",helpful="Помогал",rival="Соперник"}
for i=1,17,2 do personalTags["Scout "..i]={favorite=true} end
personalTags["Scout 1"].friend=true;personalTags["Scout 2"]={helpful=true};personalTags["Scout 3"].rival=true
autoTags["Scout 3"]={{key="familiar",label="Знакомое лицо",source="observation",detail="Три отдельные встречи."},{key="targeted",label="Выбирал тебя целью",source="observation",detail="Выбор цели не подтверждает атаку."}}
autoTags["Scout 4"]={{key="killed",label="Убивал твоего персонажа",source="confirmed",detail="Подтверждённая смерть персонажа Твой Альт.",at=wall}}
autoTags["Scout 5"]={{key="saved",label="Сохранён вручную",source="manual",detail="Контакт без наблюдений."}}
S.Relations={revision=1,
    Tags=function(name)
        local result={}
        for _,key in ipairs({"favorite","friend","helpful","rival"}) do if personalTags[name] and personalTags[name][key] then result[#result+1]={key=key,label=tagNames[key],source="manual",detail="Личная метка пользователя."} end end
        for _,tag in ipairs(autoTags[name] or {}) do result[#result+1]=tag end;return result
    end,
    Has=function(name,key)
        if personalTags[name] and personalTags[name][key] then return true end
        for _,tag in ipairs(autoTags[name] or {}) do if tag.key==key or (key=="seen" and tag.key=="familiar") then return true end end;return false
    end,
    Toggle=function(name,key)
        relationWrites[#relationWrites+1]={name=name,key=key}
        if relationFailure then return false,"Нет места для новой метки. Сбрось ненужные сохранённые отношения." end
        personalTags[name]=personalTags[name] or {};personalTags[name][key]=not personalTags[name][key] or nil
        S.Relations.revision=S.Relations.revision+1;S.Memory.revision=S.Memory.revision+1;return true
    end,
    Forget=function(name)
        relationForgets[#relationForgets+1]=name;personalTags[name]=nil
        local kept={};for _,tag in ipairs(autoTags[name] or {}) do if tag.key~="saved" and tag.key~="killed" then kept[#kept+1]=tag end end;autoTags[name]=kept
        S.Relations.revision=S.Relations.revision+1;S.Memory.revision=S.Memory.revision+1;return true
    end}
-- Index hover is a compact identity aid; detailed provenance belongs in Tags.
do
    local name="Длинноимённый Путешественник"
    local detailed="ПОЛНОЕ ОСНОВАНИЕ: "..string.rep("Сохранённое наблюдение с местом и исходными обстоятельствами. ",24).."КОНЕЦ ОСНОВАНИЯ"
    local reason="ПОЛНАЯ ПРИЧИНА ЧС: "..string.rep("Подробности подтверждённой записи. ",20)
    people[#people+1]={name=name,className="Разбойник",level=60,lastSeen=wall-300,lastZone="Предгорья Хилсбрада",encounters=7}
    personalTags[name]={favorite=true,friend=true}
    autoTags[name]={{key="familiar",label="Знакомое лицо",source="observation",detail="Семь отдельных встреч."},
        {key="targeted",label="Выбирал тебя целью",source="observation",detail=detailed},
        {key="killed",label="Убивал твоего персонажа",source="confirmed",detail="Подтверждённая смерть персонажа Твой Альт.",at=wall}}
    S.db.watchlist[name]=true;S.db.notes[name]="Твой текст · остаётся как есть";S.Blacklist={Summary=function(wanted) if wanted==name then return reason end end}
    B:Open(name)
    local person
    for _,row in ipairs(B.rows) do if row.record and row.record.name==name then person=row;break end end
    person.scripts.OnEnter()
    local body=table.concat(GameTooltip.lines or {},"\n",2)
    local _,breaks=body:gsub("\n","")
    check(GameTooltip.lines[1]==name and body:find("Разбойник",1,true) and body:find("2 часа назад",1,true),"compact index tooltip retains the exact full identity class and last observation age")
    check(breaks+1<=8 and S.NoteLength(body)<=550 and not body:find("ПОЛНОЕ ОСНОВАНИЕ",1,true) and not body:find("ПОЛНАЯ ПРИЧИНА ЧС",1,true),"long evidence and blacklist explanations cannot turn an index hover into a full dossier")
    check(body:find("Избранное",1,true) and body:find("Выбирал тебя целью",1,true) and body:find("Убивал твоего персонажа",1,true) and not body:find("Знакомое лицо",1,true),"compact hover retains useful personal and factual history labels without repeating the encounter-derived label")
    check(not person.meta.text:find("·",1,true) and not B.relationManual.text:find("·",1,true) and B:GetNote(name)=="Твой текст · остаётся как есть" and B.noteText.text:find("·",1,true),"generated metadata uses font-safe separators without rewriting punctuation in the user's own note")
    now=now+2;S.Memory.revision=S.Memory.revision+1;B:Tick()
    check(GameTooltip.lines[1]==name and person.record.name==name and S.NoteLength(table.concat(GameTooltip.lines or {},"\n",2))<=550,"refresh preserves the hovered exact name and compact tooltip budget")
    person.scripts.OnLeave();B:OpenTags(name)
    local evidenceRow
    for _,row in ipairs(B.autoTagRows) do if row.tooltipHeading=="Выбирал тебя целью" then evidenceRow=row;break end end
    evidenceRow.scripts.OnEnter()
    check(B.tagsDrawer:IsShown() and B.tagsName.text==name and B:RelationsDetail(name):find(detailed,1,true) and table.concat(GameTooltip.lines or {},"\n"):find(detailed,1,true),"full unabridged relation evidence remains accessible from the exact person's Tags sheet")
    local previousTitle=evidenceRow.tooltipHeading
    table.insert(autoTags[name],1,{key="attacked",label="Атаковал твоего персонажа",source="confirmed",detail="Новое подтверждение"})
    S.Relations.revision=S.Relations.revision+1;now=now+2;B:Tick()
    check(evidenceRow.tooltipHeading==previousTitle,"incoming evidence cannot replace the observation row currently being read or clicked")
    local previousCopies=#copies;click(evidenceRow)
    check(#copies==previousCopies+1 and copies[#copies].title==previousTitle and copies[#copies].value==name.."\n\n"..evidenceRow.tooltipBody and copies[#copies].value:find(detailed,1,true),"clicking a long observation opens its complete text and exact player in the scrollable reader")
    evidenceRow.scripts.OnLeave();B:CloseTags()
    table.remove(people);personalTags[name]=nil;autoTags[name]=nil;S.db.watchlist[name]=nil;S.db.notes[name]=nil;S.Blacklist=nil
end
local contactCalls=0;local currentContact="Scout 2"
S.OpenCurrentPerson=function() contactCalls=contactCalls+1;B:Open(currentContact) end
B:Open("Scout 3")
check(B.relationManual.text:find("Соперник",1,true) and B.relationAuto.text:find("Знакомое лицо",1,true),"dossier visibly separates personal relations from automatic observations")
check(not B.relationAuto.text:find("Убивал",1,true) and not S.db.watchlist["Scout 3"],"rival neither invents a confirmed death nor adds a blacklist entry")
click(B.editTags)
check(B.tagsDrawer:IsShown() and B.tagsName.text=="Scout 3" and not B.tagButtons.killed,"tag drawer offers only the four editable personal relations")
local evidenceWrites=#relationWrites;click(B.autoTagRows[1])
check(B.autoTagRows[1]:IsShown() and #relationWrites==evidenceWrites,"reading an automatic observation never toggles or writes its factual label")
local drawerFrames=#created;B.selected="Scout 2";click(B.tagButtons.helpful)
check(relationWrites[#relationWrites].name=="Scout 3" and S.Relations.Has("Scout 3","helpful"),"tag toggle is bound to drawer identity despite a changed background selection")
check(#created==drawerFrames and B.tagsName.text=="Scout 3","changing a personal relation reuses widgets and keeps its editor identity")
click(B.tagsClose);B:Open("Scout 4");click(B.editTags)
check(B.autoTagRows[1].name.text=="Убивал твоего персонажа" and B.autoTagRows[1].tooltipBody:find("Твой Альт",1,true),"confirmed death label and victim provenance are preserved rather than rewritten as current-player evidence")
click(B.tagsClose);B:Open("Scout 5");click(B.editTags)
evidenceWrites=#relationWrites;click(B.autoTagRows[1])
check(B.autoTagRows[1].name.text=="Сохранён вручную" and #relationWrites==evidenceWrites,"manually remembered contact is explained without becoming an editable observation")
click(B.tagsClose)
episodeFeed={{kind="episode",id="far-favorite",name="Scout 17",at=wall,title="Встреча на дальней дороге",summary="",events={{seq=600,name="Scout 17",at=wall,kind="encounter"}},count=1},{kind="episode",id="other",name="Scout 2",at=wall-1,title="Другая встреча",summary="",events={{seq=599,name="Scout 2",at=wall-1,kind="encounter"}},count=1}}
B:Open(nil,false);click(B.filterFavorite)
check(B.relationFilter=="favorite" and not B.watchedOnly and B.peopleTitle.text=="ИЗБРАННОЕ" and B.page==1,"favorite catalog has its own meaning independent of the blacklist")
check(B.rows[1].name.text:find("* ",1,true) and not B.rows[1].name.text:find("★",1,true) and not B.rows[1].meta.text:find("Избранное",1,true),"favorite marker uses a font-safe character beside the name and leaves metadata readable")
check(B.eventRows[1].item.name=="Scout 17" and not B.eventRows[2]:IsShown(),"favorite chronology includes matching identities beyond the seven visible index rows")
check(B.overview.total==17 and B.overview.favorite==9 and B.summaryHit.tooltipBody:find("избранное: 9",1,true),"overview keeps whole-journal context separately from the matching episode totals")
local savedTagView=B:SnapshotView();click(B.eventRows[1].openPerson);click(B.back)
check(B.mode=="journal" and B.relationFilter==savedTagView.relationFilter and B.eventRows[1].item.id=="far-favorite","back restores relationship filtering and its episode context")
B:Toggle();B:Toggle();check(B.relationFilter=="favorite","reopening preserves the favorite selection")
B.query="Mage";B.search:SetText("Mage");B.period="today";B.eventKind="target";B:Render();click(B.clearFilters)
check(B.query=="" and not B.relationFilter and not B.watchedOnly and not B.liveOnly and B.period=="all" and B.eventKind=="all","one reset clears all visible search and chronology restrictions")
presence={["Scout 2"]={state="live"},["Scout 4"]={state="live"}}
click(B.filterLive);B:OpenTags(nil,true);local beforeFilterWrites=#relationWrites;click(B.tagFilterButtons.helpful)
check(B.liveOnly and B.relationFilter=="helpful" and B.rows[1].record.name=="Scout 2" and not B.rows[2]:IsShown(),"a personal tag combines with fresh-data filtering")
check(#relationWrites==beforeFilterWrites and not B.tagsDrawer:IsShown(),"choosing a filter never edits anyone's relationship")
B:SetRelationFilter("all");check(B.liveOnly and not B.relationFilter and B.rows[2]:IsShown(),"clearing just the tag retains the independent current-data restriction")
B:ClearFilters();B:SetRelationFilter("seen");check(B.rows[1].record.name=="Scout 3","seen filter uses Has semantics when familiar replaces the lower-level visible tag")
B:OpenTags(nil,true);click(B.tagFilterButtons.killed)
check(B.rows[1].record.name=="Scout 4" and not B.rows[2]:IsShown(),"confirmed-death filter excludes personally marked rivals")
local originalEpisodeFeed=episodeFeed
episodeFeed={{kind="episode",id="death:41",name="Scout 4",at=wall,title="Подтверждённая смерть твоего персонажа",summary="Твой Альт",events={{name="Scout 4",kind="death",at=wall,victimName="Твой Альт"}},count=1},{kind="episode",id="death:40",name="Scout 4",title="Подтверждение без даты",summary="",events={{name="Scout 4",kind="death",victimName="Твой Альт"}},count=1},originalEpisodeFeed[1]}
B:Open(nil,false);click(B.kindButtons.death)
check(B.eventRows[1].item.id=="death:41" and B.eventRows[2].item.id=="death:40" and not B.eventRows[3]:IsShown(),"death chronology exposes confirmed episode records without mixing encounters")
click(B.periodToday);check(B.eventRows[1].item.id=="death:41" and not B.eventRows[2]:IsShown(),"undated death evidence stays available in all time without being assigned to today")
episodeFeed=originalEpisodeFeed;B:ClearFilters()
B:Open("Scout 17");check(not B.relationFilter and not B.liveOnly and not B.outsideFilter and B.rows[3].record.name=="Scout 17","explicit dossier navigation clears relation restrictions and locates the exact identity")
B:SetPeopleFilter("favorite");click(B.favorite)
check(B.selected=="Scout 17" and B.outsideFilter and B.reveal:IsShown() and not S.Relations.Has("Scout 17","favorite"),"removing the current favorite keeps its named dossier with an honest filter mismatch")
click(B.reveal);check(not B.relationFilter and not B.outsideFilter,"show in index clears the relation filter without changing identity")
B:SetPeopleFilter("favorite");local pinned=B.rows[1];local pinnedName=pinned.record.name;pinned.scripts.OnEnter()
S.Relations.Toggle(pinnedName,"favorite");now=now+2;B:Tick()
check(pinned.record.name==pinnedName,"external relation update cannot replace a hovered favorite row")
pinned.scripts.OnLeave();B:Tick();check(B.rows[1].record.name~=pinnedName,"favorite membership refreshes after the pointer leaves")
B:Open("Scout 2");relationFailure=true;click(B.favorite)
check(B.tagsDrawer:IsShown() and B.tagsHelp.text:find("Нет места",1,true) and not S.Relations.Has("Scout 2","favorite"),"failed favorite toggle explains the storage error without faking success")
relationFailure=false;click(B.tagsClose)
B:Open("Scout 4");click(B.editTags);local forgetBefore=#relationForgets;local notesBefore=S.db.notes["Scout 1"];local memoirsBefore=#recollections
click(B.forgetRelations)
check(#relationForgets==forgetBefore and B.tagsHelp.text:find("записи смертей",1,true),"first relation reset names the data it would remove and makes no write")
click(B.tagsClose);check(S.Relations.Has("Scout 4","killed"),"closing the reset confirmation retains verified evidence")
click(B.editTags);B.selected="Scout 2";click(B.forgetRelations);click(B.forgetRelations)
check(relationForgets[#relationForgets]=="Scout 4" and not S.Relations.Has("Scout 4","killed") and S.db.notes["Scout 1"]==notesBefore and #recollections==memoirsBefore,"confirmed reset uses drawer identity and leaves quick notes and memories untouched")
click(B.tagsClose);B:Open("Scout 1");click(B.addRecollection);B.memoryEdit:SetText("Черновик рядом с метками");B.memoryEdit.scripts.OnTextChanged(B.memoryEdit);B:OpenTags("Scout 1")
check(not B.memoryEditor:IsShown() and B.tagsDrawer:IsShown(),"tag drawer replaces rather than stacks on top of the author editor")
click(B.tagsClose);click(B.addRecollection);check(B.memoryEdit:GetText()=="Черновик рядом с метками","opening tag controls preserves the unfinished author draft");click(B.memoryCancel)
check(contactCalls==0,"reading and filtering never captures the current target implicitly")
click(B.currentPerson);check(contactCalls==1 and B.selected=="Scout 2","current-target shortcut delegates one explicit contact action")
currentContact="Scout 6";click(B.currentPerson);check(contactCalls==2 and B.selected=="Scout 6","current-target shortcut resolves the current identity on each click")
B:SetRelationFilter("rival");local relationView=B:SnapshotView();local demoWrites=#relationWrites;local demoForgets=#relationForgets;local demoContacts=contactCalls
B:Demo();click(B.favorite);click(B.editTags);click(B.tagButtons.friend);click(B.forgetRelations);click(B.forgetRelations);click(B.danger);click(B.tagsClose);click(B.currentPerson)
check(#relationWrites==demoWrites and #relationForgets==demoForgets and contactCalls==demoContacts,"demo tags blacklist reset and target shortcut cannot mutate the real world or saved relations")
click(B.demoExit);check(B.relationFilter==relationView.relationFilter and B.selected==relationView.selected,"leaving demo restores the selected relationship filter")
B:ClearFilters()
-- Drawer restrictions compose; the explicit blacklist entry point starts a
-- useful catalog rather than inheriting an unrelated zero-result search.
do
    local oldWatch,oldPresence=S.db.watchlist,presence
    S.db.watchlist={["Scout 1"]=true,["Scout 2"]=true}
    presence={["Scout 1"]={state="live"},["Scout 2"]={state="archive"}}
    B:Open("Scout 1");click(B.filterLive);B:OpenTags(nil,true);click(B.tagFilterButtons.watch)
    check(B.liveOnly and B.watchedOnly and B.rows[1].record.name=="Scout 1" and not B.rows[2]:IsShown(),"blacklist drawer filter composes with Now instead of silently including archived contacts")
    B:OpenTags(nil,true);click(B.tagFilterButtons.all)
    check(B.liveOnly and not B.watchedOnly,"clearing the blacklist tag restriction keeps the independent Now filter")
    B.search:SetText("no matching remembered person");B.search.scripts.OnTextChanged(B.search,true)
    B:Open(nil,true)
    check(B.watchedOnly and not B.liveOnly and B.query=="" and B.search:GetText()=="" and B.rows[1]:IsShown() and B.rows[2]:IsShown() and not B.rows[3]:IsShown(),"direct blacklist entry clears an unrelated prior search and shows its complete named catalog")
    S.db.watchlist=oldWatch;presence=oldPresence;B:Open(nil,false);B:ClearFilters()
end
-- Three-line journal rows must own their text regions, without crossing the
-- separator or the following date. All six rows still clear the pager.
do
    for i,row in ipairs(B.eventRows) do
        local titleTop=-row.title.points.TOPLEFT.y;local bodyTop=-row.body.points.TOPLEFT.y
        check(titleTop+row.title.h<=bodyTop and bodyTop+row.body.h<=row.h,"journal row "..i.." contains its title and body without overlap")
        if i>1 then
            local previous=B.eventRows[i-1]
            check(-previous.points.TOPLEFT.y+previous.h<-row.points.TOPLEFT.y,"journal reading regions have a gap before the next date")
        end
    end
    local last=B.eventRows[#B.eventRows]
    check(-B.detail.points.TOPLEFT.y-last.points.TOPLEFT.y+last.h<-B.eventsNext.points.TOPLEFT.y,"six complete journal rows remain above the pager")
    check(B.memoryInput.parent==B.memoryPaper and layerRank[B.memoryInput.drawLayer]>layerRank.BACKGROUND,"recollection input surface is explicitly above its native paper backdrop")
end
-- Statistics navigation has its own header space, outside the drag grip.
do
    local controls={B.back,B.tabDossier,B.tabJournal,B.tabStatistics,B.close}
    check(B.grip.w<B.back.points.TOPLEFT.x,"header grip does not cover navigation")
    for i=2,#controls do
        local before,after=controls[i-1],controls[i]
        check(before.points.TOPLEFT.x+before.w<after.points.TOPLEFT.x,"book header controls do not overlap "..i)
    end
    local previous,command=S.Command,nil
    S.Command=function(value) command=value end
    click(B.tabStatistics);check(command=="stats","book statistics shortcut requests actual archive statistics")
    S.Command=previous
end
-- Zone/subzone pairs stay attached to the original observation at every
-- reading surface. Long names are compact on paper and complete on hover.
do
    local oldFeed=episodeFeed
    local place,sub="Azshara","Haldarr Encampment"
    local ev={seq=8201,name="Scout 1",kind="target",at=wall,zone=place,subZone=sub}
    episodeFeed={{kind="episode",id="subzone:1",seq=8201,name="Scout 1",at=wall,zone=place,subZone=sub,title="A local encounter",summary="Observed here",count=1,events={ev}}}
    B:Open(nil,false);B:ClearFilters()
    check(B.eventRows[1].stamp.text:find(place.." / "..sub,1,true),"journal date header includes the recorded zone and subzone")
    B.eventRows[1].scripts.OnEnter()
    check(table.concat(GameTooltip.lines,"\n"):find(place.." / "..sub,1,true),"episode hover preserves its complete recorded location")
    B.eventRows[1].scripts.OnLeave()
    click(B.eventRows[1])
    check(B.eventRows[2].item.subZone==sub and B.eventRows[2].body.text==place.." / "..sub,"expanded raw row retains and displays its own subzone")
    check(B:EventDetail(ev):find(place.." / "..sub,1,true) and B:EventDetail(ev):find("твоего наблюдения",1,true),"raw event detail identifies the observer location")
    check(not B:EventDetail({name="Scout 1",kind="target",at=wall,zone=place}):find(sub,1,true),"legacy zone-only event never borrows another event's subzone")
    B:Open("Scout 1")
    local person=B:Person("Scout 1");local oldZone,oldSub=person.lastZone,person.lastSubZone
    person.lastZone=place;person.lastSubZone=sub;B:Render();B:PersonTooltip(B.rows[1])
    check(table.concat(GameTooltip.lines,"\n"):find(place.." / "..sub,1,true),"person hover shows last observed zone and subzone together")
    person.lastZone=oldZone;person.lastSubZone=oldSub;B:HideTooltip()
    local record={id=9001,name="Scout 1",at=wall,zone=place,subZone="Long "..string.rep("Valley",15),text="Saved here"}
    B:EditRecollection(record)
    local _,lineBreaks=B.memoryDate.text:gsub("\n","")
    check(lineBreaks<2 and B.memoryDate.text:find("...",1,true),"long recollection locations fit the editor's two-line metadata area")
    B.memoryDateHit.scripts.OnEnter()
    check(table.concat(GameTooltip.lines,"\n"):find(record.subZone,1,true),"recollection metadata hover retains the complete long subzone")
    B.memoryDateHit.scripts.OnLeave();B:CloseRecollection(true)
    B:FeedTooltip({item={kind="recollection",record={name="Scout 1",at=wall,zone=place,subZone=sub,text="Saved here"}},IsShown=function() return true end})
    check(table.concat(GameTooltip.lines,"\n"):find(place.." / "..sub,1,true),"authored-memory hover retains its captured subzone")
    B:HideTooltip();B.search.scripts.OnEnter()
    check(table.concat(GameTooltip.lines,"\n"):find("подзоне",1,true),"search explains the newly available zone and subzone matching")
    B.search.scripts.OnLeave();episodeFeed=oldFeed;B:Open(nil,false)
end
UIParent:SetSize(800,600);B:Open(nil,false);check(B.root.scale<1 and 860*B.root.scale<=768 and 592*B.root.scale<=568,"small viewport fits all controls")
B.grip.scripts.OnDragStart();check(B.root.moving,"cover drag begins");B.grip.scripts.OnDragStop();check(not B.root.moving,"cover drag ends")
-- The new dossier action must not leak into chronology rows. Fictional demo
-- identities can illustrate the control but must never reach player settings.
do
    local previous,opened=S.People,{}
    S.People={Open=function(name) opened[#opened+1]=name end}
    B:Open("Scout 1")
    check(B.playerActions:IsShown() and B.playerActions.alpha==1,"More is visible and active in a normal selected dossier")
    click(B.playerActions)
    check(#opened==1 and opened[1]=="Scout 1","More opens actions for the exact selected dossier identity")
    B:Open(nil,false)
    check(B.mode=="journal" and not B.playerActions:IsShown(),"More stays hidden in the journal even when a dossier selection is retained")
    B:Demo();click(B.playerActions)
    check(#opened==1 and B.playerActions.alpha<1,"demo More is visibly inactive and cannot open fictional player settings")
    B:Open("Scout 2");click(B.playerActions)
    check(#opened==2 and opened[2]=="Scout 2" and B.playerActions:IsShown(),"returning from demo restores actionable More for the newly selected real name")
    S.People=previous
end
-- Clear hierarchy and actions are tied to the currently displayed read model.
do
    local savedEpisodes=episodeFeed
    local raw={}
    for i=1,8 do raw[i]={seq=800+i,name="Scout 1",kind=i==1 and "target" or "encounter",at=wall-i,zone="Arathi"} end
    episodeFeed={{kind="episode",id="ux:first",name="Scout 1",at=wall,title="Встреча",summary="Наблюдение цели",count=#raw,events=raw},
        {kind="episode",id="ux:death",name="Scout 2",at=wall-30,title="Подтверждённая смерть",count=1,events={{kind="death",name="Scout 2",at=wall-30}}}}
    B:ClearFilters();B:Open(nil,false)
    check(B.feedSummary.episodes==2 and B.feedSummary.players==2 and B.meta.text:find("Эпизодов: 2",1,true),"journal heading counts matching episodes and distinct players instead of unrelated archive profiles")
    check(B.eventRows[1].kindBadge.text=="Выбор цели" and B.eventRows[2].kindBadge.text=="Смерть","episode badges describe saved evidence without calling targeting an attack")
    check(B.eventRows[1].stamp.w<B.eventRows[1].kindBadge.points.TOPLEFT.x,"date and location have their own space beside the factual event badge")
    local selected=B.selected;local draft="Не потерять черновик";B.drafts["ux:keep"]=draft
    click(B.eventRows[1])
    check(B.feedSummary.episodes==2 and B.feedSummary.players==2 and B.collapseEpisodes:IsShown() and not B.eventRows[2].kindBadge:IsShown(),"expanding source records leaves summary totals stable and distinguishes raw rows")
    B:StepEvents(1);check(B.eventRows[1].item.kind=="raw","expanded history can place the reading anchor inside an episode")
    click(B.collapseEpisodes)
    check(not next(B.expanded) and B.eventRows[1].item.id=="ux:first" and not B.collapseEpisodes:IsShown(),"collapse episodes keeps the parent of the currently read source row visible")
    click(B.kindButtons.death)
    check(B.feedSummary.episodes==1 and B.feedSummary.players==1 and B.summaryHit.tooltipBody:find("Тип: Смерть",1,true),"filtered totals and their explanation describe the visible death result")
    B.search:SetText("no matching profile");B.search.scripts.OnTextChanged(B.search,true)
    check(B.emptyAction:IsShown() and B.emptyRecovery=="filters" and B.emptyAction.label.text=="Сбросить фильтры","empty filtered history offers a direct named recovery action")
    check(B.emptyPeople.text:find("нажми Сброс",1,true) and not B.emptyPeople.text:find("кнопкой x",1,true),"empty index guidance names the visible Reset control")
    click(B.emptyAction)
    check(B.query=="" and B.eventKind=="all" and B.feedSummary.episodes==2 and B.selected==selected and B.drafts["ux:keep"]==draft,"empty-state recovery clears restrictions without replacing selection or authored draft")
    B:Open("Scout 1")
    check(B.playerActions.label.text=="Действия" and B.playerActions.tooltipBody:find("Приглушить",1,true) and not B.summaryHit:IsShown(),"dossier action label exposes notification controls without leaving a hidden summary hit region")
    local controls={B.favorite,B.editTags,B.editNote,B.copy,B.playerActions}
    for i=2,#controls do check(controls[i-1].points.TOPLEFT.x+controls[i-1].w<controls[i].points.TOPLEFT.x,"dossier action buttons retain distinct readable hit areas") end
    check(B.clearFilters.label.text=="Сброс" and B.tagFilterControl.points.TOPLEFT.x+B.tagFilterControl.w<B.clearFilters.points.TOPLEFT.x,"filter recovery uses a word instead of an ambiguous close icon")
    episodeFeed=savedEpisodes;B.drafts["ux:keep"]=nil;B:ClearFilters()
end
-- Exercise real OnHide / OnShow ordering across the three reading panels.
-- Mix chart and map paths so a one-way link or stale return cannot pass.
do
    function methods:Show()
        local changed=not self.shown;self.shown=true
        if changed and self.scripts.OnShow then self.scripts.OnShow(self) end
    end
    function methods:Hide()
        local changed=self.shown;self.shown=false
        if changed and self.scripts.OnHide then self.scripts.OnHide(self) end
    end
    function methods:GetFrameLevel() return self.frameLevel or 1 end
    function methods:SetFrameLevel(level) self.frameLevel=level end
    function methods:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
    function methods:SetTexture(id) return true end
    function methods:SetTexCoord() end
    GetServerTime=function() return wall end
    C_Map={GetMapInfo=function() return {name="Azshara"} end,
        GetMapArtLayers=function() return {{layerWidth=256,layerHeight=256,tileWidth=256,tileHeight=256}} end,
        GetMapArtLayerTextures=function() return {11} end}
    for _,file in ipairs({"Panels","Map","MapArt","MapUI","Statistics","StatisticsUI"}) do
        assert(loadfile(base.."/"..file..".lua"))("Gankmark",S)
    end
    local V,T=S.MapUI,S.StatisticsUI
    S.Command=function(command) if command=="map" then V:Open() elseif command=="stats" then T:Open() end end
    local records={}
    for i=1,16 do
        records[i]={name="Scout "..i,at=wall-30-i,seq=i,kind="encounter",class="MAGE",level=55,
            zone="Azshara",subZone="Camp",mapID=1,mapX=0.1,mapY=0.3}
    end
    records[17]={name="Scout 1",at=wall-100,seq=17,kind="encounter",zone="South",subZone="Bridge"}
    S.Memory.db={events=records}
    B:Open(nil,false);B:ClearFilters();B:SetSort("alpha")
    B.search:SetText("Scout");B.search.scripts.OnTextChanged(B.search,true)
    B.page=2;B:Render();click(B.eventRows[1]);local episode=B.eventRows[1].item.id
    check(B.expanded[episode] and B.page==2,"navigation starts on a filtered, expanded journal")
    click(B.tabMap)
    check(V.frame:IsShown() and not B.root:IsShown() and V.bookOrigin.mode=="journal","map retains only the original reading context")
    V:SetPeriod("30d");V:SetKind("encounter");V.search:SetText("Scout");V.search.scripts.OnTextChanged(V.search)
    click(V.pins[1]);click(V.listNext)
    local picked=V.listRows[6].record
    click(V.listRows[6])
    check(B.selected==picked.name and B.back:IsShown() and B.back.label.text=="< К карте" and not V.frame:IsShown(),"map row exposes an exact dossier and return destination")
    B.search:SetText("missing");B.search.scripts.OnTextChanged(B.search,true)
    check(B.back:IsShown() and B.reveal:IsShown() and B.reveal.points.TOPLEFT.relative==B.detail,"filtered-out dossier has separate reveal and return actions")
    click(B.reveal);B:EditRecollection();B.memoryEdit:SetText("draft for the chosen map player")
    local draftKey=B.memoryKey
    table.insert(records,1,{name="Scout 16",at=wall-2,seq=18,kind="encounter",zone="Azshara",subZone="Camp",mapID=1,mapX=0.1,mapY=0.3})
    S.Memory.revision=S.Memory.revision+1
    click(B.back)
    check(V.frame:IsShown() and not B.root:IsShown() and not B.memoryEditor:IsShown() and B.drafts[draftKey]=="draft for the chosen map player","return closes editor without dropping the bound session draft")
    check(V.period=="30d" and V.kind=="encounter" and V.query=="Scout" and V.search.text=="Scout" and V.cluster and V.pins[1].selected and V.page==3 and V.listRows[1].record.id==picked.id,"return rebinds the selected marker and follows the exact event to its new page")
    click(V.journal)
    check(B.root:IsShown() and B.mode=="journal" and B.query=="Scout" and B.page==2 and B.sortMode=="alpha" and B.expanded[episode] and not B.panelReturn,"map restores the original journal and its expansion")
    click(B.tabMap);click(V.unknown);click(V.groupRows[1]);local group=V.groupKey
    click(V.listRows[1]);click(B.tabMap)
    check(V.mapID==false and V.groupKey==group and V.listRows[1].record.name=="Scout 1","map tab returns to the selected coordinate-free place")
    click(V.listRows[1]);click(B.tabJournal)
    check(B.mode=="journal" and not B.panelReturn and B.expanded[episode],"Encounters skips the explorer and resumes the original journal")
    B:GoDossier("Scout 2");B:SetSection("recollections");click(B.tabStatistics)
    check(T.back.label.text=="К досье" and T.root:IsShown() and not B.root:IsShown(),"statistics identifies the source dossier")
    T:SelectPage("locations");T:SetLocationMode("subzones");T:SetPeriod("all");click(T.zoneRows[1]);click(T.drawerNext)
    local groupKey,chosen=T.group.key,T.drawerRows[1].personName
    click(T.drawerRows[1])
    check(B.selected==chosen and B.back.label.text=="< К статистике" and not T.root:IsShown(),"statistics names open their dossier with a distinct return")
    click(B.back)
    check(T.page=="locations" and T.locationMode=="subzones" and T.period=="all" and T.drawer:IsShown() and T.group.key==groupKey and T.drawerPage==2 and T.drawerRows[1].personName==chosen,"statistics restores the same location group, period and people page")
    click(T.drawerClose);click(T.back)
    check(B.selected=="Scout 2" and B.section=="recollections" and B.back.label.text=="< К встречам","return restores the dossier section and the earlier journal route")
    click(B.back);check(B.mode=="journal" and B.expanded[episode],"nested dossier returns to the original expanded journal")
    click(B.tabStatistics);T:SelectPage("overview");click(T.repeatRows[1])
    check(B.selected=="Scout 1" or B.selected=="Scout 16","repeat row opens its original named dossier")
    click(B.tabStatistics)
    check(T.page=="overview" and not T.drawer:IsShown(),"statistics tab restores the overview without a stale group")
    T:SelectPage("locations");click(T.zoneRows[1]);click(T.drawerRows[1])
    for i=1,#records do records[i].subZone="Different place" end
    S.Memory.revision=S.Memory.revision+1;click(B.back)
    check(not T.group and not T.drawer:IsShown() and T.page=="locations","removed group cannot silently turn into another place at the same row")
    click(T.back);click(B.tabMap);V:SelectMap(1);click(V.pins[1]);click(V.listRows[1])
    table.remove(records,1);S.Memory.revision=S.Memory.revision+1;click(B.back)
    check(not V.cluster and not V.pins[1].selected and #V.visibleRecords==16,"removed event cannot reselect another record or stale marker")
    click(V.listRows[1]);click(B.tabStatistics);click(T.repeatRows[1]);click(B.back);click(T.back)
    check(B.mode=="journal" and B.expanded[episode] and not B.panelReturn,"crossing explorers retains a bounded route to the initial journal")
    click(B.tabStatistics);T:SelectPage("overview");click(T.repeatRows[1]);click(B.close)
    B:Toggle();check(not B.panelReturn and not B.back:IsShown(),"explicit close clears transient explorer routes")
    B:Open(nil,false);B:ClearFilters();B.selected=nil
end
do
    local returnPath={key="rivals",selected="Scout 1",sort="count",page=2}
    local captured
    S.Rivals={Open=function(_,path) captured=path end}
    B:Open("Scout 1",nil,returnPath)
    check(B.back.label.text=="< Счёты" and B.back:IsShown(),"rival dossier shows its distinct return route")
    click(B.back);check(captured==returnPath,"returns to the same rival selection and order")
    captured=nil;click(B.tabRivals);check(captured==returnPath,"rivals tab preserves the active return path too")
end
people={};events={};episodeFeed={};B.selected=nil;B:Open(nil,false)
check(B.emptyPeople.text~="" and B.timelineHelp.text~="" and not B.eventRows[1]:IsShown(),"empty archive has helpful states")
check(B.emptyAction:IsShown() and B.emptyRecovery=="target","a fresh journal offers the explicit current-target contact action")
B.mode="dossier";B:Render()
check(not B.playerActions:IsShown() and B.selected==nil,"an empty dossier has no invisible or misleading More action")
click(B.close);check(not B.root:IsShown(),"close control hides folio")
print("Book: "..checks.." checks passed")
