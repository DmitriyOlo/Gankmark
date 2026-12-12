local addonName,S=...
local L=S.L or function(value) return value end
local B={mode="dossier",section="episodes",expanded={},drafts={},page=1,eventPage=1,query="",watchedOnly=false,liveOnly=false,sortMode="recent",eventKind="all",period="all",rows={},eventRows={},PAGE=7,EVENTS=6}
S.Book=B
local white="Interface\\Buttons\\WHITE8X8"
local C={ink={0.20,0.16,0.11},muted={0.30,0.25,0.18},rust={0.48,0.19,0.12},gold={0.69,0.52,0.27},paper={0.88,0.82,0.68},light={0.94,0.89,0.77},leather={0.16,0.12,0.085}}
local function rect(parent,x,y,w,h,color,layer,sublevel)
    local t=parent:CreateTexture(nil,layer or "BACKGROUND",nil,sublevel or 0);t:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y);t:SetSize(w,h)
    t:SetColorTexture(color[1],color[2],color[3],color[4] or 1);return t
end
local function label(parent,value,x,y,w,h,size,color,wrap)
    local t=parent:CreateFontString(nil,"OVERLAY");S.Font(t,size or 12)
    t:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y);t:SetSize(w,h);t:SetJustifyH("LEFT");t:SetWordWrap(wrap==true)
    if t.SetJustifyV then t:SetJustifyV("TOP") end
    local c=color or C.ink;t:SetTextColor(c[1],c[2],c[3],1);t:SetText(value or "");return t
end
local function button(parent,value,x,y,w,action,dark)
    local b=CreateFrame("Button",nil,parent);b:SetSize(w,26);b:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    b.dark=dark
    b.line=rect(b,0,25,w,1,dark and C.gold or {0.58,0.44,0.26,0.5},"ARTWORK")
    b.bg=rect(b,0,0,w,25,dark and {0.22,0.17,0.11,1} or {0.69,0.57,0.37,0.12})
    b.label=label(b,value,8,5,w-16,17,12,dark and C.light or C.ink)
    b.label:SetJustifyH("CENTER")
    b:SetScript("OnClick",action)
    b:SetScript("OnEnter",function()
        if dark then b.bg:SetColorTexture(0.35,0.25,0.14,1) else b.bg:SetColorTexture(0.62,0.43,0.20,0.22) end
    end)
    b:SetScript("OnLeave",function()
        if b.selected then b.bg:SetColorTexture(0.52,0.28,0.14,0.25)
        elseif dark then b.bg:SetColorTexture(0.22,0.17,0.11,1) else b.bg:SetColorTexture(0.69,0.57,0.37,0.12) end
    end)
    return b
end
local function text(value) return type(value)=="string" and value or "" end
local function fold(value) return S.Features.Fold(value or "") end
local function note(name) return S.db.notes and S.db.notes[name] or "" end
local function watched(name) return S.db.watchlist and S.db.watchlist[name]==true end
local manualTags={{"favorite","Избранное"},{"friend","Приятель"},{"helpful","Помогал"},{"rival","Соперник"}}
local relationLabels={favorite="Избранное",friend="Приятель",helpful="Помогал",rival="Соперник",seen="Встречались",familiar="Знакомое лицо",targeted="Выбирал тебя целью",killed="Подтверждённая смерть",attacked="Сохранённая атака",saved="Сохранён вручную"}
local eventLabels={encounter="Встреча",target="Выбор цели",attack="Атака",death="Смерть",stealth="Скрытность",notes="Отметка"}
local eventPriority={encounter=1,notes=2,stealth=3,target=4,attack=5,death=6}
local eventColors={encounter=C.muted,notes={0.34,0.30,0.45},stealth={0.35,0.27,0.47},target={0.48,0.26,0.10},attack=C.rust,death={0.48,0.15,0.12}}
function B:EpisodeKind(item)
    local best,rank=nil,0
    local function consider(kind)
        if kind=="note" or kind=="watch" or kind=="unwatch" then kind="notes" end
        if (eventPriority[kind] or 0)>rank then best,rank=kind,eventPriority[kind] end
    end
    if item.kind=="episode" then
        for _,event in ipairs(item.events or {}) do consider(event.kind) end
        if not best then consider(item.origin) end
    else consider(item.kind) end
    return best
end
function B:FilterSummary()
    local parts={}
    if self.query~="" then parts[#parts+1]=L("Поиск: ")..self.query end
    if self.watchedOnly then parts[#parts+1]=L("Чёрный список") end
    if self.liveOnly then parts[#parts+1]=L("Сейчас") end
    if self.relationFilter then parts[#parts+1]=L("Метка: ")..L(relationLabels[self.relationFilter]) end
    if self.period=="today" then parts[#parts+1]=L("Сегодня") end
    if self.eventKind~="all" then parts[#parts+1]=L("Тип: ")..L(eventLabels[self.eventKind] or self.eventKind) end
    local scope=#parts>0 and table.concat(parts," / ") or L("Весь сохранённый журнал")
    return scope.."\n"..L("Счётчик учитывает эпизоды по выбранным условиям. Раскрытые исходные записи не считаются повторно.")
end
function B:Tooltip(owner,heading,body)
    if not GameTooltip then return end
    self.tooltipOwner=owner;self.tooltipSelected=self.selected;self.tooltipMode=self.mode;self.tooltipEvent=owner.event;self.tooltipPerson=owner.record and owner.record.name;GameTooltip:SetOwner(owner,"ANCHOR_RIGHT");GameTooltip:SetText(heading,1,0.87,0.59)
    if body and body~="" then GameTooltip:AddLine(body,0.9,0.9,0.84,true) end
    GameTooltip:Show()
end
function B:HideTooltip()
    if self.tooltipOwner and GameTooltip and GameTooltip:GetOwner()==self.tooltipOwner then GameTooltip:Hide() end
    self.tooltipOwner=nil;self.tooltipEvent=nil;self.tooltipPerson=nil
end
function B:RefreshTooltip()
    local owner=self.tooltipOwner
    if not owner then return end
    if not GameTooltip or GameTooltip:GetOwner()~=owner then self.tooltipOwner=nil;return end
    if self.tooltipSelected~=self.selected or self.tooltipMode~=self.mode or not owner:IsShown() then self:HideTooltip();return end
    if owner==self.noteFrame then
        local body=self:GetNote(self.selected)
        if body~="" then self:Tooltip(owner,L("Личная пометка"),body) else self:HideTooltip() end
    elseif owner==self.storyHit then self:Tooltip(owner,self.storyHeading or L("Наблюдения"),self.fullStory)
    elseif owner==self.memoryDateHit then self:Tooltip(owner,L("Дата и место записи"),self.fullMemoryDate)
    elseif owner==self.reasonHit then self:Tooltip(owner,L("Основание чёрного списка"),self.drawerReason or self.fullReason)
    elseif owner==self.relationsHit then self:Tooltip(owner,L("Метки и наблюдения"),self:RelationsDetail(self.selected))
    elseif owner.item then self:FeedTooltip(owner)
    elseif owner.tooltipHeading then self:Tooltip(owner,owner.tooltipHeading,owner.tooltipBody)
    elseif owner==self.sortControl then return
    elseif owner.record and owner.record.name==self.tooltipPerson then self:PersonTooltip(owner)
    elseif owner.event and owner.event==self.tooltipEvent then self:Tooltip(owner,owner.event.name,self:EventDetail(owner.event))
    else self:HideTooltip() end
end
function B:Scale()
    local w=S.Number(S.Read(UIParent.GetWidth,UIParent)) or 1024
    local h=S.Number(S.Read(UIParent.GetHeight,UIParent)) or 768
    -- The book is independent of the protected live window. Small viewports can
    -- shrink further than the preferred 80% to keep the close control reachable.
    self.root:SetScale(math.max(0.5,math.min(1,(w-32)/860,(h-32)/592)))
end
function B:Build()
    if self.root then return end
    local root=CreateFrame("Frame",addonName.."Fieldbook",UIParent,"BackdropTemplate");self.root=root
    root:SetSize(860,592);root:SetPoint("CENTER",UIParent,"CENTER",0,0);root:SetFrameStrata("DIALOG")
    root:SetClampedToScreen(true);root:EnableMouse(true);root:SetMovable(true)
    root:SetBackdrop({bgFile=white,edgeFile=white,edgeSize=2});root:SetBackdropColor(unpack(C.leather));root:SetBackdropBorderColor(unpack(C.gold))
    if type(UISpecialFrames)=="table" then table.insert(UISpecialFrames,addonName.."Fieldbook") end
    root:SetScript("OnShow",function() if S.Panels and S.Panels.ActivatePrimaryWindow then S.Panels:ActivatePrimaryWindow(root) end end)
    root:SetScript("OnHide",function()
        B:HideTooltip();B.hoveredPerson=nil;B.hoveredEvent=nil;B.panelReturn=nil;B.pageData=nil
        if root.StopMovingOrSizing then root:StopMovingOrSizing() end
        if B.search then B.search:ClearFocus() end
        if B.memoryEditor then B:CloseRecollection() end
        B:CloseTags()
    end)
    local grip=CreateFrame("Frame",nil,root);self.grip=grip
    grip:SetSize(210,56);grip:SetPoint("TOPLEFT",root,"TOPLEFT",0,0);grip:EnableMouse(true);grip:RegisterForDrag("LeftButton")
    grip:SetScript("OnDragStart",function() root:StartMoving() end)
    grip:SetScript("OnDragStop",function() root:StopMovingOrSizing() end)
    -- A restrained field folio: inset cover tooling, stacked page edges,
    -- binding shadows and uneven stitch positions. No raster art dependency.
    rect(root,7,7,846,1,{0.50,0.37,0.20,0.7},"ARTWORK")
    rect(root,7,584,846,1,{0.50,0.37,0.20,0.7},"ARTWORK")
    -- Native Backdrop Center uses BACKGROUND/0 on this same frame. Paper
    -- must have a higher layer, independent of equal-layer texture ordering.
    -- Keep it below ARTWORK binding and OVERLAY text, without a child frame
    -- whose frame level could cover the existing root labels and controls.
    for i=0,2 do rect(root,16+i,68+i,828-i*2,509-i*2,{0.57+i*0.06,0.48+i*0.06,0.34+i*0.06},"BORDER",i-3) end
    self.pageBase=rect(root,18,64,824,508,C.paper,"BORDER",0)
    self.peoplePaper=rect(root,18,64,246,508,{0.83,0.76,0.60},"BORDER",1)
    self.detailPaper=rect(root,278,64,564,508,C.light,"BORDER",1)
    for i=0,6 do rect(root,264+i*2,64,2,508,{0.28+i*0.067,0.22+i*0.067,0.14+i*0.066,0.54-i*0.045},"ARTWORK") end
    for i=1,9 do rect(root,268,82+i*47+(i%3),6,2,{0.74,0.61,0.39,0.7},"ARTWORK") end
    rect(root,804,60,13,30,C.rust,"ARTWORK");rect(root,807,60,1,27,{0.77,0.44,0.25},"ARTWORK")
    -- Compass mark is ornament, not a claim about a player's coordinates.
    rect(root,29,21,21,1,C.gold,"ARTWORK");rect(root,39,11,1,21,C.gold,"ARTWORK")
    rect(root,34,16,11,11,{0.60,0.44,0.21,0.18},"ARTWORK")
    self.brand=label(root,"GANKMARK",61,14,151,20,17,C.light)
    self.subtitle=label(root,L("ПОЛЕВОЙ ЖУРНАЛ"),61,37,151,15,11,C.gold)
    self.back=button(root,L("< К встречам"),216,20,116,function() B:Back() end,true)
    self.reveal=button(root,L("Найти в списке"),216,20,116,function() B:RevealSelected() end,true)
    S.Font(self.back.label,11);S.Font(self.reveal.label,11)
    self.tabDossier=button(root,L("Досье"),338,20,74,function() B:GoDossier(B.selected) end,true)
    self.tabJournal=button(root,L("Встречи"),418,20,82,function() B:GoJournal() end,true)
    self.tabStatistics=button(root,L("Статистика"),506,20,104,function() B:GoPanel("stats") end,true)
    self.tabMap=button(root,L("Карта"),616,20,72,function() B:GoPanel("map") end,true)
    self.tabRivals=button(root,L("Счёты"),694,20,82,function() B:GoPanel("rivals") end,true)
    self.close=button(root,"x",790,17,42,function() B:Hide() end,true)
    self.peopleArea=CreateFrame("Frame",nil,root);self.peopleArea:SetSize(246,508);self.peopleArea:SetPoint("TOPLEFT",root,"TOPLEFT",18,-64)
    self.peopleArea:EnableMouseWheel(true);self.peopleArea:SetScript("OnMouseWheel",function(_,delta) B:Wheel(delta,true) end)
    self.peopleTitle=label(root,L("ЛИЦА И ИМЕНА"),34,80,210,19,13,C.rust)
    self.peopleCount=label(root,"",34,107,64,15,11,C.muted)
    self.sortControl=button(root,"",104,100,142,function() B:SetSort(B.sortMode=="recent" and "frequent" or B.sortMode=="frequent" and "alpha" or "recent") end)
    self.sortControl:SetScript("OnEnter",function() B:Tooltip(B.sortControl,L("Порядок имён"),L("Нажми, чтобы сменить: недавние встречи, частые встречи, алфавит. Хроника остаётся по времени.")) end)
    self.sortControl:SetScript("OnLeave",function() B:HideTooltip() end)
    local searchBack=CreateFrame("Frame",nil,root,"BackdropTemplate");self.searchBack=searchBack
    searchBack:SetSize(212,27);searchBack:SetPoint("TOPLEFT",root,"TOPLEFT",34,-128)
    searchBack:SetBackdrop({bgFile=white,edgeFile=white,edgeSize=1});searchBack:SetBackdropColor(0.94,0.87,0.71,1);searchBack:SetBackdropBorderColor(0.62,0.51,0.34,0.8)
    local e=CreateFrame("EditBox",nil,searchBack);self.search=e
    e:SetSize(164,22);e:SetPoint("TOPLEFT",searchBack,"TOPLEFT",8,-3);e:SetAutoFocus(false);e:SetMaxLetters(48);S.Font(e,12);e:SetTextColor(unpack(C.ink))
    self.searchHint=label(searchBack,L("Имя, место, твои слова"),8,6,164,16,11,C.muted)
    e.tooltipHeading=L("Поиск в журнале");e.tooltipBody=L("Ищи по имени, классу, заметке, зоне или подзоне. Место наблюдения — где находился ты; оно не определяет точное положение другого игрока. В старых записях подзона может отсутствовать.")
    e:SetScript("OnEnter",function() B:Tooltip(e,e.tooltipHeading,e.tooltipBody) end)
    e:SetScript("OnLeave",function() B:HideTooltip() end)
    self.searchClear=button(searchBack,"x",180,0,30,function() B.query="";B.page=1;B:ResetEvents();B.search:SetText("");B.searchHint:Show();B:Render() end)
    e:EnableMouseWheel(true);e:SetScript("OnMouseWheel",function(_,delta) B:Wheel(delta,true) end)
    e:SetScript("OnTextChanged",function(box,user)
        if box:GetText()=="" then B.searchHint:Show() else B.searchHint:Hide() end
        if user then B.query=S.CleanText(box:GetText(),96);B.page=1;B:ResetEvents();B:Render() end
    end)
    e:SetScript("OnEscapePressed",function(box) box:ClearFocus() end)
    e:SetScript("OnEnterPressed",function(box) box:ClearFocus() end)
    self.filterAll=button(root,L("Все"),34,162,58,function() B:SetPeopleFilter("all") end)
    self.filterFavorite=button(root,L("Избранное"),98,162,80,function() B:SetPeopleFilter("favorite") end);S.Font(self.filterFavorite.label,11)
    self.filterLive=button(root,L("Сейчас"),184,162,62,function() B:SetPeopleFilter("live") end)
    self.tagFilterControl=button(root,L("Метка: любая"),34,198,138,function() B:OpenTags(nil,true) end)
    self.clearFilters=button(root,L("Сброс"),180,198,66,function() B:ClearFilters() end)
    self.clearFilters.tooltipHeading=L("Сбросить фильтры");self.clearFilters.tooltipBody=L("Убрать поиск и ограничения по меткам, свежим данным, периоду и событиям.")
    self.clearFilters:SetScript("OnEnter",function() B:Tooltip(B.clearFilters,B.clearFilters.tooltipHeading,B.clearFilters.tooltipBody) end)
    self.clearFilters:SetScript("OnLeave",function() B:HideTooltip() end)
    for i=1,self.PAGE do
        local b=CreateFrame("Button",nil,root);self.rows[i]=b;b:SetSize(220,40);b:SetPoint("TOPLEFT",root,"TOPLEFT",30,-(234+(i-1)*42))
        b.bg=rect(b,0,0,220,39,{0.56,0.40,0.20,0});b.mark=rect(b,0,2,3,34,{0.47,0.19,0.11,0})
        b.name=label(b,"",10,4,184,17,13,C.ink);b.meta=label(b,"",10,23,198,14,11,C.muted)
        rect(b,10,39,198,1,{0.52,0.40,0.24,0.16},"ARTWORK")
        b.liveDot=rect(b,205,10,5,5,{0.3,0.5,0.3,0},"ARTWORK")
        b:EnableMouseWheel(true);b:SetScript("OnMouseWheel",function(_,delta) B:Wheel(delta,true) end)
        b:SetScript("OnClick",function() if b.record then B:GoDossier(b.record.name) end end)
        b:SetScript("OnEnter",function()
            if b.record then B.hoveredPerson=b;b.bg:SetColorTexture(0.56,0.40,0.20,0.15);B:PersonTooltip(b) end
        end)
        b:SetScript("OnLeave",function() if B.hoveredPerson==b then B.hoveredPerson=nil end;B:PaintPerson(b);B:HideTooltip() end)
    end
    self.emptyPeople=label(root,"",42,252,194,164,13,C.muted,true)
    self.peoplePrev=button(root,"<",34,539,34,function() B.page=math.max(1,B.page-1);B:Render(true) end)
    self.peoplePage=label(root,"",76,546,54,17,11,C.muted);self.peoplePage:SetJustifyH("CENTER")
    self.currentPerson=button(root,L("Цель >"),138,539,66,function() if not B.demo and S.OpenCurrentPerson then S.OpenCurrentPerson() end end)
    self.currentPerson.tooltipHeading=L("Открыть текущую цель");self.currentPerson.tooltipBody=L("Сохранить выбранного игрока как личный контакт и открыть его страницу. Это не добавляет встречу или метку Избранное.")
    self.currentPerson:SetScript("OnEnter",function() B:Tooltip(B.currentPerson,B.currentPerson.tooltipHeading,B.currentPerson.tooltipBody) end)
    self.currentPerson:SetScript("OnLeave",function() B:HideTooltip() end)
    self.peopleNext=button(root,">",212,539,34,function() B.page=B.page+1;B:Render(true) end)
    self.detail=CreateFrame("Frame",nil,root);self.detail:SetSize(532,486);self.detail:SetPoint("TOPLEFT",root,"TOPLEFT",294,-84)
    local d=self.detail
    self.identity=label(d,"",0,1,508,29,19,C.ink)
    self.meta=label(d,"",0,34,508,18,12,C.muted)
    self.summaryHit=CreateFrame("Button",nil,d);self.summaryHit:SetSize(508,18);self.summaryHit:SetPoint("TOPLEFT",d,"TOPLEFT",0,-34)
    self.summaryHit:SetScript("OnEnter",function() B:Tooltip(B.summaryHit,B.summaryHit.tooltipHeading,B.summaryHit.tooltipBody) end)
    self.summaryHit:SetScript("OnLeave",function() B:HideTooltip() end)
    self.presence=label(d,"",0,57,508,17,11,C.muted)
    self.storyHit=CreateFrame("Button",nil,d);self.storyHit:SetSize(508,45);self.storyHit:SetPoint("TOPLEFT",d,"TOPLEFT",0,-78)
    self.story=label(self.storyHit,"",0,0,508,45,12,C.ink,true)
    self.storyMeasure=d:CreateFontString(nil,"OVERLAY");S.Font(self.storyMeasure,13);self.storyMeasure:SetWordWrap(false);self.storyMeasure:Hide()
    self.storyHit:SetScript("OnEnter",function() if B.fullStory and B.fullStory~="" then B:Tooltip(B.storyHit,B.storyHeading or L("Наблюдения"),B.fullStory) end end)
    self.storyHit:SetScript("OnLeave",function() B:HideTooltip() end)
    self.relationsHit=CreateFrame("Button",nil,d);self.relationsHit:SetSize(508,32);self.relationsHit:SetPoint("TOPLEFT",d,"TOPLEFT",0,-129)
    self.relationManual=label(self.relationsHit,"",0,0,508,16,12,C.ink)
    self.relationAuto=label(self.relationsHit,"",0,18,508,14,11,C.muted)
    self.relationsHit:SetScript("OnClick",function() B:OpenTags(B.selected) end)
    self.relationsHit:SetScript("OnEnter",function() B:Tooltip(B.relationsHit,L("Метки и наблюдения"),B:RelationsDetail(B.selected)) end)
    self.relationsHit:SetScript("OnLeave",function() B:HideTooltip() end)
    self.noteFrame=CreateFrame("Button",nil,d);self.noteFrame:SetSize(508,38);self.noteFrame:SetPoint("TOPLEFT",d,"TOPLEFT",0,-168)
    rect(self.noteFrame,0,0,508,38,{0.73,0.60,0.36,0.13})
    rect(self.noteFrame,0,0,3,38,{0.57,0.32,0.15,0.45},"ARTWORK")
    self.noteText=label(self.noteFrame,"",12,4,483,31,12,C.muted,true)
    self.noteFrame:SetScript("OnClick",function() B:EditNote() end)
    self.noteFrame:SetScript("OnEnter",function()
        local body=B:GetNote(B.selected)
        if body~="" then B:Tooltip(B.noteFrame,L("Личная пометка"),body) end
    end)
    self.noteFrame:SetScript("OnLeave",function() B:HideTooltip() end)
    self.favorite=button(d,L("В избранное"),0,212,100,function() B:ToggleRelation("favorite",B.selected) end)
    self.editTags=button(d,L("Метки"),108,212,62,function() B:OpenTags(B.selected) end)
    self.editNote=button(d,L("Пометка"),178,212,126,function() B:EditNote() end)
    self.copy=button(d,L("Копировать"),312,212,94,function()
        if B.demo or not B.selected or not S.Memory.Export or not S.Panels.ShowCopy then return end
        local content=S.Memory.Export(B.selected)
        if content then S.Panels:ShowCopy(L("Досье: ")..B.selected,content) end
    end)
    self.playerActions=button(d,L("Действия"),414,212,94,function()
        if not B.demo and B.selected and S.People then S.People.Open(B.selected,B:CaptureReading()) end
    end)
    self.playerActions.tooltipHeading=L("Действия с игроком");self.playerActions.tooltipBody=L("Приглушить обычные уведомления или настроить напоминание об этом игроке. Заметки и история сохраняются.")
    self.playerActions:SetScript("OnEnter",function() B:Tooltip(B.playerActions,B.playerActions.tooltipHeading,B.playerActions.tooltipBody) end)
    self.playerActions:SetScript("OnLeave",function() B:HideTooltip() end)
    self.periodAll=button(d,L("Всё время"),0,64,120,function() B.period="all";B:ResetEvents();B:Render() end)
    self.periodToday=button(d,L("Сегодня"),128,64,112,function() B.period="today";B:ResetEvents();B:Render() end)
    self.collapseEpisodes=button(d,L("Свернуть эпизоды"),312,64,196,function() B:CollapseEpisodes() end)
    self.kindButtons={}
    local kindWidths={40,86,72,56,61,65,98}
    local kindX=0
    for i,item in ipairs({{"all",L("Все")},{"encounter",L("Встречи")},{"notes",L("Пометки")},{"target",L("Цель")},{"attack",L("Атаки")},{"death",L("Смерти")},{"stealth",L("Скрытность")}}) do
        local key=item[1]
        local b=button(d,item[2],kindX,98,kindWidths[i],function() B.eventKind=key;B:ResetEvents();B:Render() end)
        kindX=kindX+kindWidths[i]+5
        self.kindButtons[key]=b
        if key=="stealth" then
            b:SetScript("OnEnter",function() B:Tooltip(b,L("Наблюдения скрытности"),L("Публично замеченные применения скрытности. Исчезновение игрока само по себе не создаёт запись.")) end)
            b:SetScript("OnLeave",function() B:HideTooltip() end)
        end
        if key=="target" or key=="attack" then
            b.tooltipHeading=key=="attack" and L("Сохранённая атака") or L("Выбрал тебя целью")
            b.tooltipBody=key=="attack" and L("Сохранённые вредоносные действия. Для старых записей имя твоего персонажа может быть неизвестно.") or L("Наблюдения выбора тебя целью. Сам по себе выбор цели не подтверждает атаку.")
            b:SetScript("OnEnter",function() B:Tooltip(b,b.tooltipHeading,b.tooltipBody) end)
            b:SetScript("OnLeave",function() B:HideTooltip() end)
        end
        if key=="death" then
            b.tooltipHeading=L("Подтверждённые смерти");b.tooltipBody=L("Сохранённые подтверждения того, что этот игрок убивал тебя или твоего персонажа. Личная метка Соперник не создаёт такую запись.")
            b:SetScript("OnEnter",function() B:Tooltip(b,b.tooltipHeading,b.tooltipBody) end);b:SetScript("OnLeave",function() B:HideTooltip() end)
        end
    end
    self.timelineTitle=label(d,"",0,244,508,1,11,C.rust)
    self.timelineRule=rect(d,0,242,508,1,{0.58,0.36,0.18,0.45},"ARTWORK")
    self.episodesTab=button(d,L("Эпизоды"),0,250,146,function() B:SetSection("episodes") end)
    self.recollectionsTab=button(d,L("Мои записи"),154,250,154,function() B:SetSection("recollections") end)
    self.addRecollection=button(d,L("+ Воспоминание"),316,250,192,function() B:EditRecollection() end)
    self.timelineHelp=label(d,"",0,260,498,122,13,C.muted,true)
    self.emptyAction=button(d,"",0,422,224,function() B:RecoverEmptyFeed() end)
    for i=1,self.EVENTS do
        local row=CreateFrame("Button",nil,d);self.eventRows[i]=row
        row:SetSize(508,38)
        row.bg=rect(row,0,0,508,38,{0.59,0.39,0.18,0})
        row.rule=rect(row,0,37,508,1,{0.56,0.42,0.25,0.14},"ARTWORK")
        row.stamp=label(row,"",0,3,91,16,11,C.muted)
        row.dot=rect(row,95,8,3,3,C.rust,"ARTWORK")
        row.title=label(row,"",110,1,398,18,12,C.ink)
        row.body=label(row,"",110,20,398,16,11,C.muted)
        row.kindBadge=label(row,"",392,1,116,16,11,C.muted);row.kindBadge:SetJustifyH("RIGHT")
        row.openPerson=button(row,L("Досье >"),430,15,78,function() if row.item then B:GoDossier(row.item.name) end end)
        row.openPerson:SetScript("OnEnter",function() B.hoveredEvent=row end)
        row.openPerson:SetScript("OnLeave",function() if B.hoveredEvent==row then B.hoveredEvent=nil end end)
        row:EnableMouseWheel(true);row:SetScript("OnMouseWheel",function(_,delta) B:Wheel(delta,false) end)
        row:SetScript("OnClick",function()
            if not row.item then return end
            if row.item.kind=="recollection" then B:EditRecollection(row.item.record)
            elseif row.item.kind=="episode" then B:ToggleEpisode(row.item)
            elseif B.mode=="journal" and row.event then B:GoDossier(row.event.name) end
        end)
        row:SetScript("OnEnter",function()
            if not row.item then return end
            B.hoveredEvent=row
            row.bg:SetColorTexture(0.57,0.34,0.14,0.10);B:FeedTooltip(row)
        end)
        row:SetScript("OnLeave",function() if B.hoveredEvent==row then B.hoveredEvent=nil end;row.bg:SetColorTexture(0.59,0.39,0.18,0);B:HideTooltip() end)
    end
    self.eventsPrev=button(root,"<",644,548,34,function() B:StepEvents(-1) end)
    self.eventsPage=label(root,"",686,555,96,17,11,C.muted);self.eventsPage:SetJustifyH("CENTER")
    self.eventsNext=button(root,">",790,548,34,function() B:StepEvents(1) end)
    self.footer=label(root,"",294,555,342,17,11,C.muted)
    self.demoExit=button(root,L("К моим записям"),34,548,212,function() B:ResumeOrigin(B.realView) end)
    self.demoExit:Hide()
    root:EnableMouseWheel(true)
    root:SetScript("OnMouseWheel",function(_,delta) B:Wheel(delta) end)
    self:BuildRelationsDrawer();self:BuildRecollectionEditor();self:Scale();root:Hide()
end
-- Keep the story inside its two-line space even when both zone names are
-- unusually long. Measure with the same font; the complete text is on hover.
function B:CompactText(value,maxLines,availableWidth)
    value=text(value)
    availableWidth=availableWidth or 506
    local function width(v)
        self.storyMeasure:SetText(v)
        local actual=S.Number(S.Read(self.storyMeasure.GetStringWidth,self.storyMeasure))
        if actual then return actual end
        local _,glyphs=v:gsub("[^\128-\191]","")
        return glyphs*7.2
    end
    local function shorten(v)
        while v~="" and width(v.."...")>availableWidth do
            local n=#v
            while n>1 and v:byte(n)>=128 and v:byte(n)<192 do n=n-1 end
            v=v:sub(1,n-1)
        end
        return v.."..."
    end
    local lines,current={},""
    for word in value:gmatch("%S+") do
        local trial=current=="" and word or current.." "..word
        if #lines==maxLines-1 then current=trial
        elseif width(trial)<=availableWidth then current=trial
        else
            if current~="" then lines[#lines+1]=width(current)>availableWidth and shorten(current) or current;current=word
            else lines[#lines+1]=shorten(word);current="" end
        end
    end
    if current~="" then lines[#lines+1]=width(current)>availableWidth and shorten(current) or current end
    return table.concat(lines,"\n")
end
function B:SetStory(value)
    self.fullStory=text(value);self.storyHeading=L("Наблюдения");self.story:SetTextColor(unpack(C.ink));self.story:SetText(self:CompactText(value,2,506))
end
function B:RelationTags(name)
    if self.demo then return (self.demoTags and self.demoTags[name]) or {} end
    return S.Relations and S.Relations.Tags(name) or {}
end
function B:HasRelation(name,key)
    if not key then return true end
    if self.demo then for _,tag in ipairs(self:RelationTags(name)) do if tag.key==key then return true end end;return false end
    return S.Relations and S.Relations.Has(name,key)==true or false
end
function B:RelationsDetail(name)
    local lines={}
    for _,tag in ipairs(self:RelationTags(name)) do
        local source=tag.source=="manual" and L("Твоя метка") or tag.source=="confirmed" and L("Подтверждено") or L("Наблюдение")
        lines[#lines+1]=source..": "..tag.label..(tag.detail and tag.detail~="" and ("\n"..tag.detail) or "")
    end
    return #lines>0 and table.concat(lines,"\n\n") or L("Личных меток и сохранённых наблюдений пока нет. Добавь то, что важно помнить об этом человеке.")
end
function B:RefreshRelations()
    local manual,automatic={},{}
    for _,tag in ipairs(self:RelationTags(self.selected)) do
        local list=tag.source=="manual" and manual or automatic;list[#list+1]=tag.label
    end
    self.relationManual:SetText(self:CompactText(#manual>0 and (L("Твои метки: ")..table.concat(manual," / ")) or L("Твои метки: пока нет / нажми, чтобы добавить"),1,506))
    self.relationAuto:SetText(self:CompactText(#automatic>0 and (L("Наблюдения: ")..table.concat(automatic," / ")) or L("Сохранённых наблюдений пока нет"),1,506))
    self.favorite.selected=self:HasRelation(self.selected,"favorite")
    self.favorite.label:SetText(self.favorite.selected and L("В избранном") or L("+ В избранное"))
    self.favorite.bg:SetColorTexture(0.52,0.28,0.14,self.favorite.selected and 0.25 or 0.06)
    self.favorite:SetAlpha(self.demo and 0.45 or 1)
    self:RefreshTagsDrawer()
end
function B:ToggleRelation(key,name)
    if self.demo or not name or not S.Relations then return end
    local allowed=false;for _,item in ipairs(manualTags) do if item[1]==key then allowed=true;break end end
    if not allowed then return end
    local ok,err=S.Relations.Toggle(name,key)
    self.tagError=not ok and (err or L("Не удалось сохранить метку.")) or nil;self.forgetPending=false
    if not ok and not self.tagsDrawer:IsShown() then self:OpenTags(name);self.tagError=err or L("Не удалось сохранить метку.") end
    self:Render()
end
function B:BuildRelationsDrawer()
    local shield=CreateFrame("Frame",nil,self.root);self.tagsDrawer=shield
    shield:SetSize(860,592);shield:SetPoint("TOPLEFT",self.root,"TOPLEFT",0,0);shield:EnableMouse(true);shield:EnableMouseWheel(true);shield:SetScript("OnMouseWheel",function() end)
    if shield.SetFrameLevel and self.root.GetFrameLevel then shield:SetFrameLevel(self.root:GetFrameLevel()+20) end
    rect(shield,0,0,860,592,{0.10,0.08,0.05,0.72})
    local paper=CreateFrame("Frame",nil,shield,"BackdropTemplate");self.tagsPaper=paper
    paper:SetSize(620,472);paper:SetPoint("TOPLEFT",shield,"TOPLEFT",120,-60)
    paper:SetBackdrop({bgFile=white,edgeFile=white,edgeSize=2});paper:SetBackdropColor(unpack(C.light));paper:SetBackdropBorderColor(unpack(C.gold))
    self.tagsTitle=label(paper,L("МЕТКИ И НАБЛЮДЕНИЯ"),20,18,548,21,15,C.rust)
    self.tagsName=label(paper,"",20,49,580,23,15,C.ink)
    self.tagsHelp=label(paper,"",20,78,580,27,11,C.muted,true)
    self.tagsClose=button(paper,L("Готово"),444,430,156,function() B:CloseTags() end)
    self.tagsX=button(paper,"x",568,12,32,function() B:CloseTags() end)
    self.tagButtons={}
    for i,item in ipairs(manualTags) do
        local key=item[1];local b=button(paper,L(item[2]),20+((i-1)%2)*296,110+math.floor((i-1)/2)*34,284,function() B:ToggleRelation(key,B.tagTarget) end)
        b.tooltipHeading=L(item[2]);b.tooltipBody=L("Твоя личная метка. Нажми, чтобы поставить или снять. Она не подтверждает поступки игрока и не меняет чёрный список.")
        b:SetScript("OnEnter",function() B:Tooltip(b,b.tooltipHeading,b.tooltipBody) end);b:SetScript("OnLeave",function() B:HideTooltip() end)
        self.tagButtons[key]=b
    end
    self.autoTagsTitle=label(paper,L("ПОЧЕМУ ЗНАКОМО ИМЯ / НАЖМИ, ЧТОБЫ ПРОЧИТАТЬ ПОЛНОСТЬЮ"),20,184,580,17,11,C.muted)
    self.autoTagRows={}
    for i=1,6 do
        local row=CreateFrame("Button",nil,paper);row:SetSize(580,25);row:SetPoint("TOPLEFT",paper,"TOPLEFT",20,-(207+(i-1)*27))
        row.name=label(row,"",0,1,204,18,12,C.ink);row.detail=label(row,"",212,3,368,17,11,C.muted)
        row:SetScript("OnEnter",function() if row.tooltipHeading then B.hoveredTag=row;B:Tooltip(row,row.tooltipHeading,row.tooltipBody) end end)
        row:SetScript("OnLeave",function() if B.hoveredTag==row then B.hoveredTag=nil end;B:HideTooltip() end)
        row:SetScript("OnClick",function()
            if not row.tooltipHeading or not B.tagTarget or B.tagMode~="edit" or not B.tagsDrawer:IsShown() or not S.Panels.ShowCopy then return end
            B:HideTooltip();B.hoveredTag=nil
            S.Panels:ShowCopy(row.tooltipHeading,B.tagTarget.."\n\n"..row.tooltipBody)
        end);self.autoTagRows[i]=row
    end
    self.autoTagsEmpty=label(paper,"",20,209,580,48,12,C.muted,true)
    self.reasonHit=CreateFrame("Button",nil,paper);self.reasonHit:SetSize(580,33);self.reasonHit:SetPoint("TOPLEFT",paper,"TOPLEFT",20,-382)
    self.reason=label(self.reasonHit,"",0,0,580,33,11,C.muted,true)
    self.reasonHit:SetScript("OnEnter",function() local reason=B.drawerReason or B.fullReason;if reason and reason~="" then B:Tooltip(B.reasonHit,L("Основание чёрного списка"),reason) end end)
    self.reasonHit:SetScript("OnLeave",function() B:HideTooltip() end)
    self.danger=button(paper,L("В чёрный список"),20,430,204,function()
        local name=B.tagsDrawer:IsShown() and B.tagTarget or B.selected
        if B.demo or not name then return end
        S.Features.ToggleWatch({name=name});B:Render()
    end)
    self.forgetRelations=button(paper,L("Сбросить отношения"),232,430,204,function()
        if B.demo or not B.tagTarget or not S.Relations or not S.Relations.Forget then return end
        if not B.forgetPending then B.forgetPending=true;B:RefreshTagsDrawer();return end
        S.Relations.Forget(B.tagTarget);B.forgetPending=false;B:Render()
    end)
    self.tagFilterButtons={}
    local filters={{"all",L("Любая метка")},{"favorite",L("Избранное")},{"friend",L("Приятель")},{"helpful",L("Помогал")},{"rival",L("Соперник")},{"seen",L("Встречались")},{"familiar",L("Знакомое лицо")},{"targeted",L("Выбирал тебя целью")},{"killed",L("Подтверждённая смерть")},{"attacked",L("Сохранённая атака")},{"saved",L("Сохранён вручную")},{"watch",L("Чёрный список")}}
    for i,item in ipairs(filters) do
        local key=item[1];local b=button(paper,L(item[2]),20+((i-1)%2)*296,110+math.floor((i-1)/2)*42,284,function() B:SetRelationFilter(key);B:CloseTags() end)
        self.tagFilterButtons[key]=b
    end
    self.filterWatch=self.tagFilterButtons.watch
    self.resetAllFilters=button(paper,L("Сбросить все фильтры"),20,430,284,function() B:ClearFilters();B:CloseTags() end)
    shield:SetScript("OnHide",function() B:HideTooltip();B.hoveredTag=nil;B.forgetPending=false end);shield:Hide()
end
function B:OpenTags(name,filter)
    if not filter and not name then return end
    self:CloseRecollection();self:HideTooltip();self.tagMode=filter and "filter" or "edit";self.tagTarget=name;self.tagError=nil;self.forgetPending=false
    self.tagsDrawer:Show();self:RefreshTagsDrawer()
end
function B:CloseTags() if self.tagsDrawer then self.tagsDrawer:Hide() end end
function B:RefreshTagsDrawer()
    if not self.tagsDrawer or not self.tagsDrawer:IsShown() then return end
    local filter=self.tagMode=="filter"
    self.tagsTitle:SetText(filter and L("НАЙТИ НУЖНЫЕ ЛИЦА") or L("МЕТКИ И НАБЛЮДЕНИЯ"))
    self.tagsName:SetText(filter and L("Одна метка — нужный круг людей") or (self.tagTarget or ""))
    self.tagsHelp:SetText(filter and L("Работает вместе с поиском и фильтром Сейчас. Личные метки — твои оценки; наблюдения — сохранённые факты.") or self.tagError or (self.forgetPending and L("Повторное нажатие удалит личные метки, сохранённый контакт и записи смертей. История встреч, пометка и воспоминания останутся.") or L("Личные метки сохраняются сразу. Наблюдения ниже нельзя поставить вручную.")))
    for key,b in pairs(self.tagButtons) do
        if filter then b:Hide() else
            b:Show();b.selected=self:HasRelation(self.tagTarget,key);b.label:SetText((b.selected and "- " or "+ ")..L(relationLabels[key]));b.bg:SetColorTexture(0.52,0.28,0.14,b.selected and 0.25 or 0.06);b:SetAlpha(self.demo and 0.45 or 1)
        end
    end
    for key,b in pairs(self.tagFilterButtons) do
        if filter then b:Show();b.selected=key=="watch" and self.watchedOnly or key=="all" and not self.relationFilter and not self.watchedOnly or self.relationFilter==key;b.bg:SetColorTexture(0.52,0.28,0.14,b.selected and 0.25 or 0.06) else b:Hide() end
    end
    for _,control in ipairs({self.autoTagsTitle,self.reasonHit,self.danger,self.forgetRelations}) do if filter then control:Hide() else control:Show() end end
    if filter then self.resetAllFilters:Show() else self.resetAllFilters:Hide() end
    local automatic={};if not filter then for _,tag in ipairs(self:RelationTags(self.tagTarget)) do if tag.source~="manual" or tag.key=="saved" then automatic[#automatic+1]=tag end end end
    for i,row in ipairs(self.autoTagRows) do
        local tag=automatic[i]
        if tag then
            row.name:SetText(tag.label);row.detail:SetText(self:CompactText(tag.detail or (tag.source=="confirmed" and L("Подтверждено") or L("Наблюдение клиента")),1,366))
            row.tooltipHeading=tag.label;row.tooltipBody=(tag.source=="confirmed" and L("Подтверждено\n") or tag.source=="manual" and L("Сохранено тобой\n") or L("Наблюдение\n"))..text(tag.detail)..(tag.at and ("\n"..(S.Read(date,"%d.%m.%Y %H:%M",tag.at) or L("Дата не записана"))) or "");row:Show()
        else row:Hide();row.tooltipHeading=nil end
    end
    self.autoTagsEmpty:SetText(not filter and #automatic==0 and L("Подтверждённых наблюдений пока нет. Метка Соперник сама по себе не подтверждает нападение или убийство.") or "")
    if filter then self.autoTagsEmpty:Hide() else self.autoTagsEmpty:Show() end
    if not filter then
        self.drawerReason=self:BlacklistReason(self.tagTarget) or ""
        self.reason:SetText(self.drawerReason~="" and self:CompactText(L("Чёрный список / ")..self.drawerReason,2,578) or L("Не в чёрном списке. Личные метки не добавляют игрока в него."))
        self.danger.label:SetText((self.demo and L("Пример чёрного списка")) or (watched(self.tagTarget) and L("Убрать из чёрного списка") or L("В чёрный список")))
        self.danger:SetAlpha(self.demo and 0.4 or 1);self.forgetRelations:SetAlpha(self.demo and 0.4 or 1)
        self.forgetRelations.label:SetText(self.forgetPending and L("Подтвердить сброс?") or L("Сбросить отношения"))
    end
end
function B:BlacklistReason(name)
    if not name then return nil end
    if self.demo then
        local p=self:Person(name)
        return p and p.watched and L("Пример ручной записи в чёрном списке.") or nil
    end
    if not watched(name) then return nil end
    local automatic=S.Blacklist and S.Text(S.Read(S.Blacklist.Summary,name))
    return automatic or L("Добавлен тобой в чёрный список вручную.")
end
function B:SetDossierStory(p)
    local history=self.demo and p.story or S.Memory.Summary(p.name)
    local lines,visible={},{}
    if type(history)=="table" then
        lines[1]=text(history.headline);visible[1]=lines[1]
        local notePrefix=L("Твоя заметка: ")
        for _,line in ipairs(history.lines or {}) do
            if line~="" then
                lines[#lines+1]=line
                if line:sub(1,#notePrefix)~=notePrefix then visible[#visible+1]=line end
            end
        end
    else lines[1]=text(history);visible[1]=lines[1] end
    self:SetStory(table.concat(lines,"\n"));self.story:SetText(self:CompactText(table.concat(visible," "),3,506))
    if type(history)=="table" and history.provenance then self.fullStory=self.fullStory.."\n\n"..history.provenance end
    local reason=self:BlacklistReason(p.name) or (type(history)=="table" and history.reason)
    self.fullReason=reason or ""
    self.reason:SetText(reason and self:CompactText(L("Чёрный список / ")..reason,2,506) or L("Не в чёрном списке"))
    self.reason:SetTextColor(unpack(reason and C.rust or C.muted))
end
local viewKeys={"mode","section","selected","page","eventPage","eventOffset","eventAnchor","eventContext","query","watchedOnly","liveOnly","relationFilter","sortMode","period","eventKind"}
function B:SnapshotView()
    local view={expanded={}};for _,key in ipairs(viewKeys) do view[key]=self[key] end
    for key,value in pairs(self.expanded) do view.expanded[key]=value end;return view
end
function B:RestoreView(view)
    view=view or {mode="journal",page=1,eventPage=1,query="",watchedOnly=false,liveOnly=false,sortMode="recent",period="all",eventKind="all"}
    for _,key in ipairs(viewKeys) do self[key]=view[key] end
    self.liveOnly=self.liveOnly==true;self.sortMode=self.sortMode or "recent";self.section=self.section or "episodes";self.expanded=view.expanded or {};self.renderedEventPage=self.eventPage
    self.search:SetText(self.query or "");self.returnView=nil;self.seekSelection=nil
    if self.query=="" then self.searchHint:Show() else self.searchHint:Hide() end
end
-- Keep a single route back to the original book, even when crossing from
-- one explorer to another through a dossier. No roster or widget snapshots.
function B:CaptureOrigin()
    if not self.root or not self.root:IsShown() then return end
    if self.panelReturn then return self.panelReturn.book end
    return self:CaptureReading()
end
-- A temporary action panel or demonstration returns to this exact dossier.
function B:CaptureReading()
    local view=self:SnapshotView()
    view.panelReturn=self.panelReturn
    view.returnView=self.returnView;view.demo=self.demo;view.realView=self.realView
    return view
end
function B:ResumeOrigin(view)
    if not view then self:Open(nil,false);return end
    self:Build();self:CloseTags();self:CloseRecollection();self:HideTooltip()
    self.panelReturn=view.panelReturn;self.demo=view.demo==true;self.realView=view.realView
    self:RestoreView(view);self.returnView=view.returnView
    self:Scale();self:Render();self.root:Show()
end
function B:GoJournal()
    if self.returnView then self:Back();return end
    local origin=self.panelReturn and self.panelReturn.book
    if origin and origin.mode=="journal" then self:ResumeOrigin(origin);return end
    if origin and origin.returnView then
        local journal=origin.returnView
        journal.demo=origin.demo;journal.realView=origin.realView
        self:ResumeOrigin(journal);return
    end
    self.panelReturn=nil;self.mode="journal";self:ResetEvents();self:Render()
end
function B:GoPanel(key)
    local path=self.panelReturn
    if not path or path.key~=key then S.Command(key);return end
    self:CloseTags();self:CloseRecollection();self:HideTooltip()
    if key=="map" then S.MapUI:Open(path)
    elseif key=="rivals" then S.Rivals:Open(path)
    elseif key=="recent" then S.AlertHistory:ReturnToList(path)
    else S.StatisticsUI:Open(nil,path) end
end
function B:GoDossier(name)
    if self.mode=="journal" then self.returnView=self:SnapshotView() end
    self.selected=name;self.mode="dossier";self.section="episodes";self:ResetEvents();self:Render()
end
function B:Back()
    if self.returnView then
        self:CloseTags();self:CloseRecollection();self:RestoreView(self.returnView);self:Render()
    elseif self.panelReturn then self:GoPanel(self.panelReturn.key) end
end
function B:Wheel(delta,left)
    self:HideTooltip()
    if left==nil then left=self.hoveredPerson~=nil or S.Read(self.peopleArea.IsMouseOver,self.peopleArea)==true end
    if left then self.page=math.max(1,self.page-delta);self:Render(true) else self:StepEvents(-delta) end
end
function B:ResetEvents()
    self.eventPage=1;self.eventOffset=1;self.eventAnchor=nil;self.eventContext=nil
end
function B:StepEvents(delta)
    local size=self:PageSize();local start=self.eventOffset or ((self.eventPage-1)*size+1)
    if delta>0 and start+size>(self.eventTotal or 0) then return end
    self.eventOffset=math.max(1,start+delta*size);self.eventPage=math.ceil(self.eventOffset/size)
    -- Rows may have arrived after the last paint while the pointer held
    -- refresh. Follow the intended next record, not its old numeric offset.
    self.eventAnchor=self.pageData and self.pageData.items[self.eventOffset]
    self.renderedEventPage=self.eventPage;self:Render(true)
end
function B:PageSize() return self.mode=="journal" and self.EVENTS or 4 end
function B:SetSection(section)
    self.section=section=="recollections" and "recollections" or "episodes";self:ResetEvents();self:Render()
end
function B:ToggleEpisode(item)
    self.expanded[item.id]=not self.expanded[item.id] or nil;self:Render()
end
function B:CollapseEpisodes()
    if not next(self.expanded) then return end
    -- If the current page starts inside an episode, keep its parent as the
    -- reading anchor when its source rows disappear.
    if self.eventAnchor and self.eventAnchor.kind=="raw" then self.eventAnchor=self.eventAnchor.episode end
    self.expanded={};self:Render()
end
function B:RecoverEmptyFeed()
    if self.emptyRecovery=="filters" then self:ClearFilters()
    elseif self.emptyRecovery=="memory" then self:EditRecollection()
    elseif self.emptyRecovery=="dossier" then self:GoDossier(self.selected)
    elseif self.emptyRecovery=="target" and not self.demo and S.OpenCurrentPerson then S.OpenCurrentPerson() end
end
function B:SetPeopleFilter(kind)
    self.watchedOnly=kind=="watch";self.liveOnly=kind=="live";self.relationFilter=kind=="favorite" and "favorite" or nil;self.page=1;self:ResetEvents();self:Render()
end
function B:SetRelationFilter(key)
    -- Drawer filters compose with Now; selecting a blacklist restriction must
    -- not silently replace the independent live-data restriction.
    self.relationFilter=relationLabels[key] and key or nil;self.watchedOnly=key=="watch";self.page=1;self:ResetEvents();self:Render()
end
function B:ClearFilters()
    self.query="";self.watchedOnly=false;self.liveOnly=false;self.relationFilter=nil;self.period="all";self.eventKind="all";self.page=1
    self.search:SetText("");self.searchHint:Show();self:ResetEvents();self:Render()
end
function B:RevealSelected()
    self.query="";self.watchedOnly=false;self.liveOnly=false;self.relationFilter=nil;self.search:SetText("");self.searchHint:Show();self.page=1;self.seekSelection=true;self:Render()
end
function B:SetSort(kind)
    self.sortMode=kind=="frequent" and "frequent" or kind=="alpha" and "alpha" or "recent"
    self.page=1;self:Render()
end
function B:Presence(name)
    if self.demo then return {state="archive"} end
    return S.Memory.Presence and S.Memory.Presence(name) or {state="archive"}
end
function B:PresenceText(name)
    local p=self:Presence(name)
    if p.state=="live" then return L("Есть свежие данные")..(p.targetsMe and L(" / выбрал тебя целью") or ""),p.state end
    if p.state=="stale" then return L("Снимок / ")..math.floor(p.age or 0)..L(" с без данных"),p.state end
    return L("Архив / свежих данных нет"),p.state
end
function B:PersonTooltip(row)
    if not row.record then return end
    local p=row.record
    local lines={(S.ClassName and S.ClassName(p.class,p.className) or p.className or L("Класс неизвестен"))..L(" / встреч: ")..(p.encounters or 0),
        L("Последняя: ")..(p.lastSeen and S.Memory.Age(p.lastSeen) or L("без даты")).." / "..(S.LocationText(p.lastZone,p.lastSubZone) or L("место не записано")),
        (self:PresenceText(p.name))}
    -- Hover is an overview. Full provenance and authored text stay available
    -- in the dossier and Tags drawer; never duplicate those paragraphs here.
    local manual,history={},{}
    for _,tag in ipairs(self:RelationTags(p.name)) do
        if tag.source=="manual" then manual[#manual+1]=tag.label
        elseif tag.key~="seen" and tag.key~="familiar" then history[#history+1]=tag.label end
    end
    if #manual>0 then lines[#lines+1]=L("Твои метки: ")..table.concat(manual," / ") end
    if #history>0 then lines[#lines+1]=L("В истории: ")..table.concat(history," / ") end
    if self:BlacklistReason(p.name) then lines[#lines+1]=L("В твоём чёрном списке") end
    lines[#lines+1]=L("Нажми: досье / подробности в Метках")
    self:Tooltip(row,p.name,table.concat(lines,"\n"))
end
function B:RefreshPresence()
    if self.mode=="dossier" and self.selected then
        local value,state=self:PresenceText(self.selected);self.presence:SetText(self.demo and L("Пример досье / вымышленные данные") or ((self.outsideFilter and L("Досье вне фильтра / ") or "")..value))
        local c=self.outsideFilter and C.rust or state=="live" and {0.27,0.43,0.22} or (state=="stale" and C.rust or C.muted);self.presence:SetTextColor(unpack(c))
    end
    for _,row in ipairs(self.rows) do
        local p=row.record and self:Presence(row.record.name)
        if p and p.state=="live" then row.liveDot:SetColorTexture(0.27,0.43,0.22,1)
        elseif p and p.state=="stale" then row.liveDot:SetColorTexture(0.58,0.37,0.16,0.8)
        else row.liveDot:SetColorTexture(0.27,0.43,0.22,0) end
    end
    self.renderedLiveRevision=S.Memory.liveRevision;self.lastPresence=S.Now()
end
local function journalDay()
    local wall=S.Memory.WallNow and S.Memory.WallNow()
    return wall and S.Read(date,"%Y%m%d",wall)
end
function B:EventMatches(e,today)
    if self.period=="today" then
        if self.demo then if e.day~=L("Сегодня") then return false end
        else
            if today==nil then today=journalDay() end
            if not today or not e.at or S.Read(date,"%Y%m%d",e.at)~=today then return false end
        end
    end
    if self.eventKind=="notes" then return e.kind=="note" or e.kind=="watch" or e.kind=="unwatch" end
    return self.eventKind=="all" or e.kind==self.eventKind
end
function B:GetNote(name)
    if not name then return "" end
    if self.demo then return self.demoNotes[name] or "" end
    return note(name)
end
function B:EditNote()
    if self.demo or not self.selected then return end
    self:HideTooltip();S.Panels:ShowNote(self.selected)
end
function B:People()
    local list={};local q=fold(self.query)
    local source=self.demo and self.demoPeople or S.Memory.People(self.query,self.watchedOnly)
    for _,p in ipairs(source) do
        local marked=not self.demo or not self.watchedOnly or p.watched
        local matches=not self.demo or q=="" or fold(p.name.." "..(p.className or "")):find(q,1,true)
        if marked and matches and (not self.liveOnly or self:Presence(p.name).state=="live") and (not self.relationFilter or self:HasRelation(p.name,self.relationFilter)) then list[#list+1]=p end
    end
    -- Fold Cyrillic names once per sort, including ties on lastSeen.
    local folded={}
    local function key(name)
        if not folded[name] then folded[name]=fold(name) end
        return folded[name]
    end
    table.sort(list,function(a,b)
        if self.sortMode=="frequent" and (a.encounters or 0)~=(b.encounters or 0) then return (a.encounters or 0)>(b.encounters or 0) end
        if self.sortMode~="alpha" and (a.lastSeen or 0)~=(b.lastSeen or 0) then return (a.lastSeen or 0)>(b.lastSeen or 0) end
        local an,bn=key(a.name),key(b.name)
        if an~=bn then return an<bn end
        return a.name<b.name
    end)
    return list
end
function B:Overview(unfiltered)
    local all=unfiltered or self.demo and self.demoPeople or S.Memory.People("",false)
    local result={total=#all,favorite=0,today=0}
    local now=not self.demo and S.Memory.WallNow and S.Memory.WallNow()
    local today=now and S.Read(date,"%Y%m%d",now)
    for _,person in ipairs(all) do
        if self:HasRelation(person.name,"favorite") then result.favorite=result.favorite+1 end
        if self.demo then if person.today then result.today=result.today+1 end
        elseif today and person.lastSeen and S.Read(date,"%Y%m%d",person.lastSeen)==today then result.today=result.today+1 end
    end
    if not self.demo and not today then result.today=nil end
    return result
end
function B:Person(name)
    if self.demo then for _,p in ipairs(self.demoPeople) do if p.name==name then return p end end;return end
    return S.Memory.Get(name)
end
function B:Timeline(name)
    if not self.demo then return S.Memory.Timeline(name) end
    local result={};for _,e in ipairs(self.demoEvents) do if not name or e.name==name then result[#result+1]=e end end;return result
end
-- Episodes are derived before any view filter. A matching member keeps its
-- episode intact; opening it shows the evidence, including adjacent context.
function B:Feed(name,people)
    local out,names={},{}
    local journal=self.mode=="journal"
    local restricted=journal and (self.query~="" or self.watchedOnly or self.liveOnly or self.relationFilter)
    if restricted then for _,p in ipairs(people or {}) do names[p.name]=true end end
    local today=journal and not self.demo and self.period=="today" and journalDay() or false
    if not journal and self.section=="recollections" then
        local entries=self.demo and (self.demoRecollections or {}) or (S.Memory.Recollections and S.Memory.Recollections(name) or {})
        for _,r in ipairs(entries) do
            if r.name==name then out[#out+1]={kind="recollection",id="memory:"..r.id,name=r.name,at=r.at,day=r.day,zone=r.zone,subZone=r.subZone,record=r} end
        end
        return out
    end
    local episodes
    if self.demo then
        episodes={}
        for i,e in ipairs(self:Timeline(name)) do
            episodes[#episodes+1]={kind="episode",id="demo:"..i..":"..e.name,name=e.name,at=e.at,day=e.day,zone=e.zone,subZone=e.subZone,title=self:Describe(e),summary=L("Пример сохранённого эпизода"),events={e},count=1}
        end
    elseif S.Memory.Episodes then episodes=S.Memory.Episodes(name) end
    if episodes then
        for _,ep in ipairs(episodes) do
            local matches=not journal
            if journal then for _,e in ipairs(ep.events or {}) do if self:EventMatches(e,today) then matches=true;break end end end
            if matches and (not restricted or names[ep.name]) then
                out[#out+1]=ep
                if self.expanded[ep.id] then
                    for i,e in ipairs(ep.events or {}) do
                        out[#out+1]={kind="raw",id="raw:"..ep.id..":"..tostring(e.seq or i),name=ep.name,at=e.at,zone=e.zone,subZone=e.subZone,event=e,episode=ep}
                    end
                end
            end
        end
    else
        -- Compatibility for an isolated UI harness or an older data provider.
        for _,e in ipairs(self:Timeline(name)) do
            if (not journal or self:EventMatches(e,today)) and (not restricted or names[e.name]) then out[#out+1]=e end
        end
    end
    return out
end
function B:FeedTooltip(row)
    local item=row.item;if not item then return end
    if item.kind=="recollection" then
        local r=item.record
        local stamp=r.at and S.Read(date,"%d.%m.%Y %H:%M",r.at)
        self:Tooltip(row,r.name,(stamp and (L("Дата записи: ")..stamp) or L("Дата записи не сохранена"))..L(" / Записано тобой\n")..text(S.LocationText(r.zone,r.subZone)).."\n\n"..r.text..(r.editedAt and L("\n\nЗапись отредактирована; дата записи сохранена.") or "")..L("\nНажми, чтобы изменить воспоминание."))
    elseif item.kind=="episode" then
        local first=item.events and item.events[1]
        local body=text(item.title).."\n"..text(item.summary).."\n"..text(S.LocationText(item.zone,item.subZone))
        if item.startedAt then body=body.."\n"..(S.Read(date,"%d.%m.%Y %H:%M",item.startedAt) or "") end
        if item.provenance then body=body.."\n"..item.provenance end
        body=body.."\n"..(self.expanded[item.id] and L("Нажми, чтобы свернуть подробности.") or L("Нажми, чтобы раскрыть исходные записи (")..(item.count or #(item.events or {}))..").")
        self:Tooltip(row,item.name,body)
    else
        local e=item.event or item;self:Tooltip(row,e.name,self:EventDetail(e))
    end
end
local function anchorKey(item)
    if not item then return nil end
    if item.id then return item.kind..":"..tostring(item.id) end
    if S.Number(item.seq) and item.seq>0 then return "event:"..item.seq end
    return item
end
function B:BuildRecollectionEditor()
    local shield=CreateFrame("Frame",nil,self.root);self.memoryEditor=shield
    shield:SetSize(860,592);shield:SetPoint("TOPLEFT",self.root,"TOPLEFT",0,0);shield:EnableMouse(true);shield:EnableMouseWheel(true)
    shield:SetScript("OnMouseWheel",function() end)
    if shield.SetFrameLevel and self.root.GetFrameLevel then shield:SetFrameLevel(self.root:GetFrameLevel()+30) end
    rect(shield,0,0,860,592,{0.10,0.08,0.05,0.72},"BACKGROUND")
    local paper=CreateFrame("Frame",nil,shield,"BackdropTemplate");self.memoryPaper=paper
    paper:SetSize(572,410);paper:SetPoint("TOPLEFT",shield,"TOPLEFT",144,-91)
    paper:SetBackdrop({bgFile=white,edgeFile=white,edgeSize=2});paper:SetBackdropColor(unpack(C.light));paper:SetBackdropBorderColor(unpack(C.gold))
    label(paper,L("МОЁ ВОСПОМИНАНИЕ"),20,18,492,20,15,C.rust)
    self.memoryClose=button(paper,"x",520,12,32,function() B:CloseRecollection() end)
    self.memoryName=label(paper,"",20,48,532,22,15,C.ink)
    self.memoryDate=label(paper,"",20,76,532,30,11,C.muted,true)
    local dateHit=CreateFrame("Frame",nil,paper);self.memoryDateHit=dateHit
    dateHit:SetSize(532,30);dateHit:SetPoint("TOPLEFT",paper,"TOPLEFT",20,-76);dateHit:EnableMouse(true)
    dateHit:SetScript("OnEnter",function() B:Tooltip(dateHit,L("Дата и место записи"),B.fullMemoryDate) end)
    dateHit:SetScript("OnLeave",function() B:HideTooltip() end)
    self.memoryInput=rect(paper,20,114,532,194,{0.86,0.79,0.64,0.55},"BORDER")
    local scroll=CreateFrame("ScrollFrame",nil,paper,"UIPanelScrollFrameTemplate");self.memoryScroll=scroll
    scroll:SetSize(500,178);scroll:SetPoint("TOPLEFT",paper,"TOPLEFT",28,-122)
    local e=CreateFrame("EditBox",nil,scroll);self.memoryEdit=e
    e:SetSize(494,178);e:SetAutoFocus(false);e:SetMultiLine(true);e:SetMaxLetters(1600);S.Font(e,13);e:SetTextColor(unpack(C.ink));scroll:SetScrollChild(e)
    e:SetScript("OnTextChanged",function() if not B.memoryLoading then B.memoryDeletePending=false;B:CaptureRecollectionDraft();B:UpdateRecollectionStatus() end end)
    e:SetScript("OnEscapePressed",function() B:CloseRecollection() end)
    e:SetScript("OnEnterPressed",function() if S.Read(IsControlKeyDown)==true then B:SaveRecollection() end end)
    e:SetScript("OnCursorChanged",function(_,_,y,_,height)
        y=S.Number(y);height=S.Number(height) or 16
        if not y or not scroll.SetVerticalScroll then return end
        local top=-y;local offset=S.Number(S.Read(scroll.GetVerticalScroll,scroll)) or 0
        if top<offset then scroll:SetVerticalScroll(math.max(0,top))
        elseif top+height>offset+178 then scroll:SetVerticalScroll(math.max(0,top+height-178)) end
    end)
    self.memoryStatus=label(paper,"",20,316,444,34,11,C.muted,true)
    self.memoryCount=label(paper,"",470,316,82,17,11,C.muted);self.memoryCount:SetJustifyH("RIGHT")
    self.memorySave=button(paper,L("Сохранить"),20,366,152,function() B:SaveRecollection() end)
    self.memoryCancel=button(paper,L("Отменить правки"),182,366,176,function() B:CloseRecollection(true) end)
    self.memoryDelete=button(paper,L("Удалить запись"),368,366,184,function() B:DeleteRecollection() end)
    shield:SetScript("OnHide",function() B:CaptureRecollectionDraft();e:ClearFocus() end)
    shield:Hide()
end
function B:CaptureRecollectionDraft()
    if self.memoryKey and self.memoryEdit and not self.memoryLoading then
        local value=self.memoryEdit:GetText();self.drafts[self.memoryKey]=value~=self.memoryBaseText and value or nil
    end
end
function B:UpdateRecollectionStatus(message)
    local value=self.memoryEdit:GetText();local n=S.NoteLength and S.NoteLength(value) or #value
    local _,lines=value:gsub("\n","")
    local height=S.Number(S.Read(self.memoryEdit.GetStringHeight,self.memoryEdit))
    self.memoryEdit:SetHeight(math.max(178,height and height+8 or (lines+math.ceil(n/52)+1)*18))
    if self.memoryScroll.UpdateScrollChildRect then self.memoryScroll:UpdateScrollChildRect() end
    self.memoryCount:SetText(n.." / 400");self.memoryCount:SetTextColor(unpack(n>400 and C.rust or C.muted))
    self.memoryStatus:SetText(message or (n>400 and L("Сократи запись до 400 символов. Текст пока в черновике.") or L("Твои слова, отдельно от наблюдений. Закрытие сохранит черновик до выхода из игры.")))
    self.memorySave:SetAlpha(n>0 and n<=400 and 1 or 0.4)
    self.memoryDelete.label:SetText(self.memoryDeletePending and L("Удалить навсегда?") or L("Удалить запись"))
end
function B:EditRecollection(record)
    if self.demo or not self.selected or not S.Memory.SaveRecollection then return end
    self:CloseTags();self:HideTooltip();self:CaptureRecollectionDraft()
    self.memoryTarget=record and record.name or self.selected;self.memoryID=record and record.id
    self.memoryKey=self.memoryTarget.."\031"..tostring(self.memoryID or "new")
    self.memoryDeletePending=false;self.memoryName:SetText(self.memoryTarget)
    local at;if record then at=record.at else at=S.Memory.WallNow and S.Memory.WallNow() end
    local stamp=at and S.Read(date,"%d.%m.%Y %H:%M",at)
    local location=record and S.LocationText(record.zone,record.subZone)
    self.fullMemoryDate=(stamp and (L("Дата записи: ")..stamp) or (record and L("Дата записи не сохранена") or L("Дата записи появится при сохранении")))..(location and " / "..location or "")..(record and L("\nРедактирование сохраняет исходную дату записи.") or L("\nНовая датированная запись о встрече."))
    self.memoryDate:SetText(self:CompactText(self.fullMemoryDate,2,532))
    self.memoryBaseText=(record and record.text) or ""
    self.memoryLoading=true;self.memoryEdit:SetText(self.drafts[self.memoryKey] or self.memoryBaseText);self.memoryLoading=false
    if self.memoryScroll.SetVerticalScroll then self.memoryScroll:SetVerticalScroll(0) end
    if self.memoryID then self.memoryDelete:Show() else self.memoryDelete:Hide() end
    self:UpdateRecollectionStatus();self.memoryEditor:Show()
end
function B:CloseRecollection(discard)
    -- Parent visibility can change before the child gets its OnHide callback.
    if not discard and self.memoryEditor:IsShown() then self:CaptureRecollectionDraft() end
    if discard and self.memoryKey then self.drafts[self.memoryKey]=nil;self.memoryKey=nil end
    self.memoryEditor:Hide();self.memoryDeletePending=false
end
function B:SaveRecollection()
    if self.demo or not self.memoryKey or not self.memoryEditor:IsShown() or not self.memoryTarget or not S.Memory.SaveRecollection then return end
    local value=self.memoryEdit:GetText();local n=S.NoteLength and S.NoteLength(value) or #value
    if n>400 then self:UpdateRecollectionStatus(L("Сократи запись до 400 символов. Черновик не потерян."));return end
    local saved,err=S.Memory.SaveRecollection(self.memoryTarget,value,self.memoryID)
    if not saved then self:UpdateRecollectionStatus(err or L("Не удалось сохранить запись. Черновик не потерян."));return end
    self.drafts[self.memoryKey]=nil;self.memoryKey=nil;self.memoryEditor:Hide()
    self.selected=saved.name;self.mode="dossier";self.section="recollections";self:ResetEvents();self:Render()
end
function B:DeleteRecollection()
    if self.demo or not self.memoryKey or not self.memoryEditor:IsShown() or not self.memoryID or not S.Memory.DeleteRecollection then return end
    if not self.memoryDeletePending then self.memoryDeletePending=true;self:UpdateRecollectionStatus(L("Повторное нажатие удалит только это воспоминание. Пометка и история встреч останутся."));return end
    if not S.Memory.DeleteRecollection(self.memoryID) then self:UpdateRecollectionStatus(L("Запись уже удалена. Закрой редактор, чтобы обновить страницу."));return end
    self.drafts[self.memoryKey]=nil;self.memoryKey=nil;self.memoryEditor:Hide();self.memoryDeletePending=false;self:Render()
end
function B:Describe(e)
    if self.demo then return e.text end
    return S.Memory.DescribeEvent(e)
end
function B:EventDetail(e)
    local when=self.demo and (e.day or L("Пример")) or (e.at and S.Read(date,"%d.%m.%Y %H:%M:%S",e.at) or L("Время не записано"))
    local place=S.LocationText(e.zone,e.subZone)
    return (when or L("Время не записано")).."\n"..self:Describe(e).."\n"..(place or L("Место не записано"))..(place and L("\nМесто твоего наблюдения; не точная позиция игрока.") or "")
end
function B:PaintPerson(b)
    local selected=b.record and b.record.name==self.selected and self.mode=="dossier"
    b.bg:SetColorTexture(0.54,0.34,0.16,selected and 0.19 or 0)
    b.mark:SetColorTexture(0.48,0.19,0.12,selected and 0.85 or 0)
end
function B:RenderFeed(p,people,journal,cached)
    local name;if not journal and p then name=p.name end
    local context=table.concat({self.demo and "demo" or "real",self.mode,journal and "episodes" or self.section,journal and "" or (self.selected or ""),journal and self.query or "",journal and self.watchedOnly and "watch" or "all",journal and self.liveOnly and "live" or "all",journal and self.period or "all",journal and self.eventKind or "all",journal and (self.relationFilter or "all") or "all"},"\031")
    if cached and cached.context~=context then cached=nil end
    local items=cached and cached.items or (journal or p) and self:Feed(name,people) or {}
    local size=self:PageSize();local pages=math.max(1,math.ceil(#items/size))
    local start=(self.eventPage-1)*size+1
    if self.eventContext==context and self.renderedEventPage==self.eventPage then
        start=self.eventOffset or start
        if not cached and self.eventAnchor and start>1 then
            local key=anchorKey(self.eventAnchor)
            for i,item in ipairs(items) do if anchorKey(item)==key then start=i;break end end
        end
    end
    if start>#items then start=math.max(1,(pages-1)*size+1) end
    start=math.max(1,start)
    self.eventOffset=start;self.eventAnchor=items[start];self.eventContext=context;self.eventTotal=#items
    self.eventPage=math.ceil(start/size);self.renderedEventPage=self.eventPage
    self.eventsPage:SetText(#items==0 and "0 / 0" or (start.."-"..math.min(#items,start+size-1).." / "..#items))
    if not cached then
        local episodeCount,playerCount,expandedCount=0,0,0;local matchingNames={}
        for _,item in ipairs(items) do
            if item.kind~="raw" then
                episodeCount=episodeCount+1
                if item.name and not matchingNames[item.name] then matchingNames[item.name]=true;playerCount=playerCount+1 end
                if item.kind=="episode" and self.expanded[item.id] then expandedCount=expandedCount+1 end
            end
        end
        self.feedSummary={episodes=episodeCount,players=playerCount,expanded=expandedCount}
    end
    local episodeCount,playerCount,expandedCount=self.feedSummary.episodes,self.feedSummary.players,self.feedSummary.expanded
    if journal then
        local overview=self.overview or {total=#people,favorite=0}
        self.meta:SetText(L("Эпизодов: ")..episodeCount..L(" / игроков: ")..playerCount.." / "..(self.period=="today" and L("Сегодня") or L("Всё время")))
        self.summaryHit.tooltipHeading=L("Что показано в хронике")
        self.summaryHit.tooltipBody=self:FilterSummary().."\n\n"..L("Весь журнал: ")..overview.total..L(" имён / сегодня: ")..(overview.today or L("нет даты"))..L(" / избранное: ")..overview.favorite
        self.summaryHit:Show()
    else self.summaryHit:Hide() end
    if journal and expandedCount>0 then self.collapseEpisodes:Show() else self.collapseEpisodes:Hide() end
    local previousDay
    for i,row in ipairs(self.eventRows) do
        local item=i<=size and items[start+i-1] or nil;row.item=item
        local e=item and (item.event or (item.events and item.events[1]) or item)
        row.event=e;row.openPerson:Hide();row.kindBadge:Hide()
        local rowHeight=journal and 52 or 39
        row:ClearAllPoints();row:SetPoint("TOPLEFT",self.detail,"TOPLEFT",0,-((journal and 140 or 284)+(i-1)*(journal and 53 or 40)))
        row:SetHeight(rowHeight);row.bg:SetHeight(rowHeight);row.title:SetHeight(journal and 17 or 18)
        row.rule:ClearAllPoints();row.rule:SetPoint("TOPLEFT",row,"TOPLEFT",0,-(rowHeight-1))
        row.title:SetTextColor(unpack(item and item.kind=="raw" and C.muted or C.ink))
        if item then
            local day=self.demo and (item.day or e.day or L("Пример")) or (item.at and (S.Read(date,"%d.%m.%Y",item.at) or S.Memory.Age(item.at)) or L("Без даты"))
            local title,body
            if item.kind=="episode" then
                local marker=self.expanded[item.id] and "- " or "+ "
                title=marker..(journal and item.name or text(item.title))
                body=journal and text(item.title) or text(item.summary)
                if body=="" then body=(item.count or #(item.events or {}))..L(" исходных записей / нажми, чтобы раскрыть") end
            elseif item.kind=="recollection" then
                local preview=self:CompactText(item.record.text,2,394)
                title,body=preview:match("^([^\n]*)\n?(.*)$")
                if not body or body=="" then
                    local place=S.LocationText(item.zone,item.subZone)
                    body=L("Записано тобой")..(place and " / "..place or "")
                end
            else
                title=journal and ((item.kind=="raw" and "  " or "")..self:Describe(e)) or self:Describe(e)
                body=S.LocationText(e.zone,e.subZone) or L("Место не записано")
                if journal and item.kind~="raw" then title=e.name;body=self:Describe(e) end
            end
            if journal then
                local kind=item.kind~="raw" and self:EpisodeKind(item)
                local stampWidth=kind and 378 or 508
                row.stamp:ClearAllPoints();row.stamp:SetPoint("TOPLEFT",row,"TOPLEFT",0,-1);row.stamp:SetWidth(stampWidth)
                if kind then
                    row.kindBadge:SetText(L(eventLabels[kind]));row.kindBadge:SetTextColor(unpack(eventColors[kind]));row.kindBadge:Show()
                end
                row.title:ClearAllPoints();row.title:SetPoint("TOPLEFT",row,"TOPLEFT",12,-19);row.title:SetWidth(item.kind=="episode" and 410 or 496)
                row.body:ClearAllPoints();row.body:SetPoint("TOPLEFT",row,"TOPLEFT",12,-36);row.body:SetWidth(item.kind=="episode" and 410 or 496)
                row.dot:ClearAllPoints();row.dot:SetPoint("TOPLEFT",row,"TOPLEFT",1,-25)
                local place=S.LocationText(item.zone,item.subZone)
                local heading=day..(place and (" / "..place) or "")
                if item.kind=="raw" then heading=L("Исходная запись / ")..(item.at and S.Read(date,"%H:%M:%S",item.at) or day) end
                row.stamp:SetText(heading~=previousDay and self:CompactText(heading,1,stampWidth) or "");previousDay=heading
                if item.kind=="episode" then row.openPerson:Show() end
            else
                row.stamp:ClearAllPoints();row.stamp:SetPoint("TOPLEFT",row,"TOPLEFT",0,-3);row.stamp:SetWidth(91)
                row.title:ClearAllPoints();row.title:SetPoint("TOPLEFT",row,"TOPLEFT",110,-1);row.title:SetWidth(398)
                row.body:ClearAllPoints();row.body:SetPoint("TOPLEFT",row,"TOPLEFT",110,-20);row.body:SetWidth(398)
                row.dot:ClearAllPoints();row.dot:SetPoint("TOPLEFT",row,"TOPLEFT",95,-8)
                row.stamp:SetText(item.kind=="recollection" and day or (self.demo and (item.day or e.day) or (item.at and S.Memory.Age(item.at) or L("Без даты"))))
            end
            row.title:SetText(title or "");row.body:SetText(self:CompactText(body or "",1,journal and (item.kind=="episode" and 410 or 496) or 398));row:Show()
        else row:Hide() end
    end
    self.timelineHelp:ClearAllPoints();self.timelineHelp:SetPoint("TOPLEFT",self.detail,"TOPLEFT",0,-(journal and 154 or 291))
    local empty
    if not journal and self.section=="recollections" then empty=L("Пока нет твоих воспоминаний об этом игроке. Запиши, что произошло и чем запомнилась встреча. Дата сохранится вместе с твоими словами.")
    elseif journal and (self.period=="today" or self.eventKind~="all" or self.query~="" or self.watchedOnly or self.liveOnly or self.relationFilter) then empty=L("По этим условиям эпизодов нет. Измени период, тип событий или поиск.")
    elseif p and not journal then empty=L("Наблюдений пока нет. Личная пометка и твои воспоминания сохраняются отдельно; история начнётся при встрече.")
    else empty=L("Здесь будут эпизоды встреч: кто был рядом, где пересеклись пути и какие события удалось подтвердить. Твои слова можно сохранить в досье.") end
    self.timelineHelp:SetText(#items==0 and empty or "")
    self.emptyRecovery=nil
    if #items==0 then
        local filtered=journal and (self.period~="all" or self.eventKind~="all" or self.query~="" or self.watchedOnly or self.liveOnly or self.relationFilter)
        if filtered then self.emptyRecovery="filters";self.emptyAction.label:SetText(L("Сбросить фильтры"))
        elseif not self.demo then
            if not journal and p then self.emptyRecovery="memory";self.emptyAction.label:SetText(L("+ Воспоминание"))
            elseif self.selected then self.emptyRecovery="dossier";self.emptyAction.label:SetText(L("Открыть досье"))
            else self.emptyRecovery="target";self.emptyAction.label:SetText(L("Открыть текущую цель")) end
        end
    end
    if self.emptyRecovery then
        self.emptyAction:ClearAllPoints();self.emptyAction:SetPoint("TOPLEFT",self.detail,"TOPLEFT",0,-(journal and 292 or 422));self.emptyAction:Show()
    else self.emptyAction:Hide() end
    local stats=not journal and not self.demo and self.section=="recollections" and S.Memory.RecollectionStats and S.Memory.RecollectionStats()
    self.footer:SetText(self.demo and L("Пример оформления / ничего не записывается") or (stats and (L("Твоих записей: ")..stats.count.." / "..(stats.max==0 and L("без ограничения") or stats.max)..L(" во всём журнале")) or journal and L("Эпизод раскрывает исходные записи") or self.section=="recollections" and L("Твои слова / нажми запись, чтобы изменить") or L("Смысл встречи / нажми эпизод для подробностей")))
    self.eventsPrev:SetAlpha(start>1 and 1 or 0.35);self.eventsNext:SetAlpha(start+size<=#items and 1 or 0.35)
    return items
end
function B:NeedsRefresh()
    local elapsed=S.Now()-(self.lastRender or 0)
    return elapsed<0 or elapsed>=30 or self.renderedRevision~=S.Memory.revision
        or self.renderedRelationsRevision~=(S.Relations and S.Relations.revision)
        or self.renderedBlacklistRevision~=(S.Blacklist and S.Blacklist.revision)
        or (self.liveOnly and self.renderedPeopleLiveRevision~=S.Memory.liveRevision)
        or self.renderedNote~=(self.selected and note(self.selected))
        or self.renderedWatch~=(self.selected and watched(self.selected))
        or (self.period=="today" and self.pageData and self.pageData.day~=journalDay())
end
function B:Render(paging)
    if not self.root then return end
    -- Explicit navigation is allowed to replace rows. Automatic refreshes wait
    -- in Tick until the pointer leaves them, so a pending click keeps its name.
    self.hoveredPerson=nil;self.hoveredEvent=nil
    -- Only page buttons and wheel events may reuse this snapshot. Filter,
    -- editor and navigation actions always rebuild it. OnHide releases it.
    local cached=paging and self.pageData and self.root:IsShown() and not self:NeedsRefresh() and self.pageData
    local people=cached and cached.people or self:People()
    if not cached then
        local all=self.query=="" and not self.watchedOnly and not self.liveOnly and not self.relationFilter
        self.overview=self:Overview(all and people)
    end
    local pages=math.max(1,math.ceil(#people/self.PAGE));self.page=math.max(1,math.min(self.page,pages))
    if self.seekSelection then
        for i,p in ipairs(people) do if p.name==self.selected then self.page=math.ceil(i/self.PAGE);break end end
        self.seekSelection=nil
    end
    local restricted=self.query~="" or self.watchedOnly or self.liveOnly or self.relationFilter
    self.outsideFilter=false
    if restricted and self.selected then
        local found=false;for _,person in ipairs(people) do if person.name==self.selected then found=true;break end end
        self.outsideFilter=not found
    end
    if not self.selected and people[1] then self.selected=people[1].name end
    local p=self.selected and self:Person(self.selected)
    if self.selected and not p and not self.demo then p={name=self.selected,encounters=0} end
    if not p and people[1] then self.selected=people[1].name;p=people[1] end
    local count=#people;local tail=count%100;local noun=(tail>=11 and tail<=14) and L("имён") or count%10==1 and L("имя") or (count%10>=2 and count%10<=4) and L("имени") or L("имён")
    if S.LocaleCode and S.LocaleCode()=="enUS" then noun=count==1 and "name" or "names" end
    self.peopleTitle:SetText(self.watchedOnly and L("ЧЁРНЫЙ СПИСОК") or self.relationFilter=="favorite" and L("ИЗБРАННОЕ") or L("ЛИЦА И ИМЕНА"))
    self.peopleCount:SetText(count==self.overview.total and (count.." "..noun) or (count..L(" из ")..self.overview.total))
    self.sortControl.label:SetText(self.sortMode=="frequent" and L("Частые встречи >") or self.sortMode=="alpha" and L("По алфавиту >") or L("Недавние >"))
    self.peoplePage:SetText(self.page.." / "..pages)
    self.searchClear:SetAlpha(self.query~="" and 1 or 0.4)
    self.tagFilterControl.label:SetText(self:CompactText(self.watchedOnly and L("Чёрный список") or (L("Метка: ")..(self.relationFilter and L(relationLabels[self.relationFilter]) or L("любая"))),1,120))
    self.clearFilters:SetAlpha((restricted or self.period~="all" or self.eventKind~="all") and 1 or 0.35)
    local path=self.panelReturn
    local back=self.mode=="dossier" and (self.returnView or path)
    local reveal=self.outsideFilter and self.mode=="dossier"
    if back then
        self.back.label:SetText(self.returnView and L("< К встречам") or path.key=="map" and L("< К карте")
            or path.key=="rivals" and L("< Счёты") or path.key=="recent" and L("< К тревогам") or L("< К статистике"))
        self.back:Show()
    else self.back:Hide() end
    -- A filtered-out dossier still needs both the return route and Reveal.
    self.identity:SetWidth(reveal and back and 384 or 508)
    if reveal then
        self.reveal:ClearAllPoints()
        if back then self.reveal:SetPoint("TOPLEFT",self.detail,"TOPLEFT",392,-1)
        else self.reveal:SetPoint("TOPLEFT",self.root,"TOPLEFT",216,-20) end
        self.reveal:Show()
    else self.reveal:Hide() end
    self.filterAll.selected=not self.watchedOnly and not self.liveOnly and not self.relationFilter;self.filterFavorite.selected=self.relationFilter=="favorite";self.filterLive.selected=self.liveOnly
    for _,b in ipairs({self.filterAll,self.filterFavorite,self.filterLive}) do b.bg:SetColorTexture(0.52,0.28,0.14,b.selected and 0.25 or 0.06) end
    self.tabDossier.selected=self.mode=="dossier";self.tabJournal.selected=self.mode=="journal"
    self.tabDossier.line:SetAlpha(self.mode=="dossier" and 1 or 0.3);self.tabJournal.line:SetAlpha(self.mode=="journal" and 1 or 0.3)
    for i,b in ipairs(self.rows) do
        b.record=people[(self.page-1)*self.PAGE+i]
        if b.record then
            local r=b.record;local isWatched=self.demo and r.watched or (not self.demo and watched(r.name))
            b.name:SetText((isWatched and "! " or "")..(self:HasRelation(r.name,"favorite") and "* " or "")..r.name)
            local detail=self.sortMode=="frequent" and (L("встреч: ")..(r.encounters or 0)) or self.sortMode=="recent" and (r.lastSeen and S.Memory.Age(r.lastSeen) or L("без даты")) or (L("встреч: ")..(r.encounters or 0))
            b.meta:SetText((S.ClassName and S.ClassName(r.class,r.className) or r.className or L("Класс неизвестен")).." / "..detail)
            b:Show();self:PaintPerson(b)
        else b:Hide() end
    end
    self.emptyPeople:SetText(#people==0 and (self.query~="" and L("По этому поиску и фильтрам никого нет. Измени слова или нажми Сброс.") or self.relationFilter=="favorite" and L("В избранном пока никого нет. Открой любое досье и нажми В избранное. Контакт текущей цели можно открыть кнопкой Цель >.") or self.relationFilter and (L("С меткой «")..L(relationLabels[self.relationFilter])..L("» подходящих имён нет. Попробуй другую метку или сбрось фильтры.")) or (self.liveOnly and L("Среди досье пока нет игроков со свежими данными. Архивные записи доступны во вкладке Все.") or self.watchedOnly and L("Чёрный список пока пуст. Личные метки вроде Соперник не добавляют игрока в него.") or L("Твой круг знакомых начнётся здесь. Выбери игрока и нажми Цель >, чтобы сохранить контакт; встречи добавятся при наблюдении."))) or "")
    if self.demo then self.demoExit:Show();self.peoplePrev:Hide();self.peopleNext:Hide();self.peoplePage:Hide();self.currentPerson:Hide()
    else self.demoExit:Hide();self.peoplePrev:Show();self.peopleNext:Show();self.peoplePage:Show();self.currentPerson:Show() end
    self.subtitle:SetText(self.demo and L("ДАННЫЕ ВЫМЫШЛЕНЫ") or L("ПОЛЕВОЙ ЖУРНАЛ"))
    local journal=self.mode=="journal"
    if journal then
        self.identity:SetText(L("Хроника встреч"))
        self.meta:SetText(L("Эпизоды встреч и подтверждённые события"))
        self.storyHit:Hide();self.relationsHit:Hide();self.favorite:Hide();self.editTags:Hide();self.reasonHit:Hide();self.presence:Hide();self.copy:Hide();self.playerActions:Hide()
        self.noteFrame:Hide();self.editNote:Hide();self.danger:Hide();self.timelineTitle:Hide();self.timelineRule:Hide()
    elseif p then
        self.storyHit:Show();self.relationsHit:Show();self.favorite:Show();self.editTags:Show();self.presence:Show();self.copy:Show();self.copy:SetAlpha(self.demo and 0.4 or 1)
        self.playerActions:Show();self.playerActions:SetAlpha(self.demo and 0.4 or 1)
        self.identity:SetText(p.name)
        local details={S.ClassName and S.ClassName(p.class,p.className) or p.className or L("Класс пока неизвестен")}
        if p.level and p.level>0 then details[#details+1]=p.level..L(" ур.") end
        if p.guild and p.guild~="" then details[#details+1]=p.guild end
        self.meta:SetText(table.concat(details," / "))
        self:SetDossierStory(p)
        local personal=self:GetNote(p.name)
        self.noteText:SetTextColor(unpack(personal~="" and C.ink or C.muted))
        self.noteText:SetText(self:CompactText(personal~="" and personal or L("Оставь личную пометку: где запомнился этот игрок и чего от него ждать."),2,480))
        self.editNote.label:SetText(self.demo and L("Пример пометки") or (personal~="" and L("Править пометку") or L("Личная пометка")))
        self.danger.label:SetText(self.demo and L("Пример чёрного списка") or (watched(p.name) and L("Убрать из чёрного списка") or L("В чёрный список")))
        self.editNote:SetAlpha(self.demo and 0.65 or 1);self.danger:SetAlpha(self.demo and 0.65 or 1)
        self.noteFrame:Show();self.editNote:Show();self.danger:Show();self.timelineTitle:Show();self.timelineRule:Show()
    else
        self.storyHit:Show();self.relationsHit:Hide();self.favorite:Hide();self.editTags:Hide();self.reasonHit:Hide();self.presence:Hide();self.copy:Hide();self.playerActions:Hide()
        self.identity:SetText(restricted and L("Нет подходящих досье") or L("Первые следы впереди"))
        self.meta:SetText(L("Личный архив людей и встреч"))
        self:SetStory(restricted and L("Измени поиск или выбери Все. Личные заметки остаются на своих страницах.") or L("Продолжай путешествие. Журнал запомнит встречи, а твои заметки помогут узнать знакомое имя в следующий раз."))
        self.noteFrame:Hide();self.editNote:Hide();self.danger:Hide();self.timelineTitle:Hide();self.timelineRule:Hide()
    end
    for _,control in ipairs({self.episodesTab,self.recollectionsTab,self.addRecollection}) do if not journal and p then control:Show() else control:Hide() end end
    self.episodesTab.selected=self.section~="recollections";self.recollectionsTab.selected=self.section=="recollections"
    for _,control in ipairs({self.episodesTab,self.recollectionsTab}) do control.bg:SetColorTexture(0.52,0.28,0.14,control.selected and 0.25 or 0.06) end
    self.addRecollection:SetAlpha(self.demo and 0.4 or 1)
    local controls={self.periodAll,self.periodToday};for _,b in pairs(self.kindButtons) do controls[#controls+1]=b end
    for _,b in ipairs(controls) do if journal then b:Show() else b:Hide() end end
    for _,item in ipairs({{self.periodAll,self.period=="all"},{self.periodToday,self.period=="today"}}) do item[1].selected=item[2];item[1].bg:SetColorTexture(0.52,0.28,0.14,item[2] and 0.25 or 0.06) end
    for key,b in pairs(self.kindButtons) do b.selected=self.eventKind==key;b.bg:SetColorTexture(0.52,0.28,0.14,b.selected and 0.25 or 0.06) end
    local items=self:RenderFeed(p,people,journal,cached)
    self.pageData={people=people,items=items,context=self.eventContext,day=self.period=="today" and journalDay()}
    self.peoplePrev:SetAlpha(self.page>1 and 1 or 0.35);self.peopleNext:SetAlpha(self.page<pages and 1 or 0.35)
    self.renderedBlacklistRevision=S.Blacklist and S.Blacklist.revision;self.renderedRelationsRevision=S.Relations and S.Relations.revision
    self.renderedPeopleLiveRevision=S.Memory.liveRevision
    self.renderedRevision=S.Memory.revision;self.renderedNote=self.selected and note(self.selected);self.renderedWatch=self.selected and watched(self.selected)
    if not cached then self.lastRender=S.Now() end
    self:RefreshPresence();self:RefreshRelations();self:RefreshTooltip()
end
function B:Open(name,watchedOnly,panelReturn)
    self:Build();self:CloseTags();self:CloseRecollection();self:HideTooltip()
    self.demo=false;self.realView=nil;self.returnView=nil;self.panelReturn=nil;self.relationFilter=nil;self.section="episodes";self.expanded={};self:ResetEvents()
    if watchedOnly~=nil then
        self.watchedOnly=watchedOnly;self.liveOnly=false;self.page=1
        if watchedOnly then
            self.selected=nil;self.query="";self.search:SetText("");self.searchHint:Show()
        end
    end
    if name and S.ValidName(name) then
        self.panelReturn=panelReturn
        self.selected=name;self.mode="dossier";self.eventPage=1;self.page=1;self.seekSelection=true
        self.query="";self.watchedOnly=false;self.liveOnly=false;self.search:SetText("");self.searchHint:Show()
    elseif not name then self.mode=watchedOnly and "dossier" or "journal";self.eventPage=1 end
    self:Scale();self:Render();self.root:Show()
end
function B:Toggle()
    if self.root and self.root:IsShown() then self:Hide()
    elseif self.root then self:Scale();self:Render();self.root:Show()
    else self:Open(nil,false) end
end
function B:Hide() if self.root then self:HideTooltip();self.root:Hide() end end
function B:IsRowHovered()
    for _,row in ipairs(self.rows) do
        if row:IsShown() and (self.hoveredPerson==row or S.Read(row.IsMouseOver,row)==true) then return true end
    end
    for _,row in ipairs(self.eventRows) do
        if row:IsShown() and (self.hoveredEvent==row or S.Read(row.IsMouseOver,row)==true) then return true end
    end
    if self.tagsDrawer and self.tagsDrawer:IsShown() then
        for _,row in ipairs(self.autoTagRows) do
            if row:IsShown() and (self.hoveredTag==row or S.Read(row.IsMouseOver,row)==true) then return true end
        end
    end
    return false
end
function B:Tick()
    if not self.root or not self.root:IsShown() or self.demo then return end
    if self.renderedLiveRevision~=S.Memory.liveRevision or S.Now()-(self.lastPresence or 0)>=1 then self:RefreshPresence();self:RefreshTooltip() end
    if S.Now()-(self.lastRender or 0)<0.5 or self:IsRowHovered() then return end
    if self:NeedsRefresh() then self:Render() end
end
function B:Demo()
    self:Build();self:CloseTags();self:CloseRecollection()
    if not self.demo then self.realView=self:CaptureReading() end
    self.panelReturn=nil;self.returnView=nil;self.relationFilter=nil;self.section="episodes";self.expanded={};self:ResetEvents();self.liveOnly=false;self.sortMode="recent";self.period="all";self.eventKind="all";self.demo=true;self.mode="dossier";self.page=1;self.eventPage=1;self.query="";self.search:SetText("");self.searchHint:Show();self.watchedOnly=false
    self.demoPeople={
        {name=L("Ворон Тихий"),class="ROGUE",className=L("Разбойник"),level=60,guild=L("Сумеречный дозор"),lastSeen=3,encounters=4,watched=true,story=L("Ваши пути впервые пересеклись в Предгорьях Хилсбрада. С тех пор записаны четыре встречи. Последняя - у дороги в Альтерак.")},
        {name=L("Эйра Северная"),class="MAGE",className=L("Маг"),level=59,lastSeen=2,encounters=2,story=L("Впервые замечена в Нагорье Арати. Две встречи на одной дороге; личных пометок пока нет.")},
        {name=L("Бран Железный"),class="WARRIOR",className=L("Воин"),level=60,lastSeen=1,encounters=1,story=L("Первая встреча в Сумеречном лесу. На этих страницах ещё появятся новые наблюдения.")}}
    self.demoNotes={[L("Ворон Тихий")]=L("Держится у переправы. Проверять берег перед переходом.")}
    self.demoTags={
        [L("Ворон Тихий")]={{key="favorite",label=L("Избранное"),source="manual",detail=L("Пример личной метки.")},{key="familiar",label=L("Знакомое лицо"),source="observation",detail=L("В примере записаны четыре отдельные встречи.")},{key="targeted",label=L("Выбирал тебя целью"),source="observation",detail=L("Наблюдение цели не подтверждает атаку.")}},
        [L("Эйра Северная")]={{key="friend",label=L("Приятель"),source="manual",detail=L("Пример личной метки.")},{key="helpful",label=L("Помогал"),source="manual",detail=L("Твоя оценка, а не автоматический вывод.")},{key="seen",label=L("Встречались"),source="observation",detail=L("Две встречи в вымышленном примере.")}},
        [L("Бран Железный")]={{key="seen",label=L("Встречались"),source="observation",detail=L("Одно наблюдение в вымышленном примере.")}}}
    self.demoPeople[1].today=true;self.demoPeople[2].today=true
    self.demoRecollections={{id=1,name=L("Ворон Тихий"),day=L("Вчера"),text=L("У переправы пришлось свернуть на север. В следующий раз сначала проверю дальний берег."),zone=L("Предгорья Хилсбрада"),provenance=L("Записано тобой")}}
    self.demoEvents={
        {name=L("Ворон Тихий"),kind="encounter",day=L("Сегодня"),zone=L("Альтерак"),text=L("Ваши пути пересеклись снова.")},
        {name=L("Эйра Северная"),kind="encounter",day=L("Сегодня"),zone=L("Нагорье Арати"),text=L("Снова замечена на дороге.")},
        {name=L("Ворон Тихий"),kind="note",day=L("Вчера"),zone=L("Предгорья Хилсбрада"),text=L("Ты оставил пометку о переправе.")},
        {name=L("Ворон Тихий"),kind="watch",day=L("Вчера"),zone=L("Предгорья Хилсбрада"),text=L("Ты добавил игрока в чёрный список.")},
        {name=L("Ворон Тихий"),kind="encounter",day=L("3 дня назад"),zone=L("Предгорья Хилсбрада"),text=L("Первое наблюдение в полевом журнале.")}}
    self.selected=self.demoPeople[1].name;self:Scale();self:Render();self.root:Show()
end
