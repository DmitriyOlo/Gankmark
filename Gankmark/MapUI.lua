local addonName,S=...
local L=S.L or function(text) return text end
local V={WIDTH=1000,HEIGHT=680,period="7d",kind="all",page=1,ROWS=6,PINS=64,TILES=64}
S.MapUI=V
local C={ink={0.20,0.16,0.11},muted={0.36,0.29,0.21},rust={0.50,0.20,0.12},gold={0.68,0.50,0.24},paper={0.91,0.85,0.72},light={0.96,0.91,0.80},leather={0.16,0.12,0.085},teal={0.18,0.40,0.40},track={0.79,0.71,0.56}}
local periods={{"today","Сегодня"},{"7d","7 дней"},{"30d","30 дней"},{"all","Весь архив"}}
local kinds={{"all","Все события"},{"encounter","Встречи"},{"death","Смерти"}}
local function public(value) if S.Public then return S.Public(value) end;return value end
local function object(value) value=public(value);return type(value)=="table" and value or nil end
local function field(value,key) value=object(value);if value then return public(rawget(value,key)) end end
local function number(value) return S.Number(value) end
local function text(value) return S.Text(value) end
local function shown(widget,on) if on then widget:Show() else widget:Hide() end end
local function rect(parent,x,y,w,h,color,layer)
    local t=parent:CreateTexture(nil,layer or "BACKGROUND");t:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y);t:SetSize(w,h)
    t:SetColorTexture(color[1],color[2],color[3],color[4] or 1);return t
end
local function label(parent,value,x,y,w,h,size,color,wrap)
    local t=parent:CreateFontString(nil,"OVERLAY");S.Font(t,size or 12);t:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y);t:SetSize(w,h)
    t:SetJustifyH("LEFT");if t.SetJustifyV then t:SetJustifyV("TOP") end;t:SetWordWrap(wrap==true)
    color=color or C.ink;t:SetTextColor(color[1],color[2],color[3],1);t:SetText(value or "");return t
end
local function frame(parent,x,y,w,h)
    local f=CreateFrame("Frame",nil,parent);f:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y);f:SetSize(w,h);return f
end
function V:HideTooltip()
    if GameTooltip and self.tooltipOwner and S.Read(GameTooltip.GetOwner,GameTooltip)==self.tooltipOwner then GameTooltip:Hide() end
    self.tooltipOwner=nil
end
function V:Tooltip(owner,title,body)
    if not GameTooltip then return end
    self.tooltipOwner=owner;GameTooltip:SetOwner(owner,"ANCHOR_RIGHT");GameTooltip:SetText(title,1,0.87,0.59)
    if body then GameTooltip:AddLine(body,0.92,0.89,0.82,true) end
    GameTooltip:Show()
end
local function hover(widget,bindPin)
    widget:SetScript("OnEnter",function()
        if bindPin then V:Preview(widget.record and V.pinByRecord and V.pinByRecord[widget.record],widget) end
        if widget.tipTitle then V:Tooltip(widget,widget.tipTitle,widget.tipBody) end
    end)
    widget:SetScript("OnLeave",function()
        if bindPin then V:Preview() end
        if V.tooltipOwner==widget then V:HideTooltip() end
    end)
end
local function button(parent,value,x,y,w,action,dark)
    local b=CreateFrame("Button",nil,parent);b:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y);b:SetSize(w,28);b.dark=dark
    b.bg=rect(b,0,0,w,28,dark and C.leather or C.track);b.rule=rect(b,0,27,w,1,C.gold,"ARTWORK")
    b.label=label(b,value,5,6,w-10,17,12,dark and C.light or C.ink);b.label:SetJustifyH("CENTER")
    b:SetScript("OnClick",action);hover(b);return b
end
local function selectButton(b,on)
    b.selected=on;local c=on and C.rust or C.track;b.bg:SetColorTexture(c[1],c[2],c[3],1)
    c=on and C.light or C.ink;b.label:SetTextColor(c[1],c[2],c[3],1)
end
local function dateText(at)
    return at and text(S.Read(date,"%d.%m.%Y %H:%M",at)) or L("Время не записано")
end
local function place(record)
    return S.LocationText and S.LocationText(record.zone,record.subZone) or record.zone
end
local function eventLabel(record) return record.kind=="death" and L("Подтверждённая смерть") or L("Встреча") end
local function eventDetail(record)
    local result=eventLabel(record).." / "..dateText(record.at).."\n"..(place(record) or L("Локация неизвестна"))
    if record.kind=="death" and record.victimName then result=result.."\n"..L("Твой персонаж: ")..record.victimName end
    if record.mapID and record.mapX and record.mapY then
        result=result.."\n"..L("Твоя позиция при записи: ")..string.format("%.1f, %.1f",record.mapX*100,record.mapY*100)
    else result=result.."\n"..L("Координаты не были записаны.") end
    return result
end

-- The isolated public-API reader validates base tiles and optional explored
-- detail before this module allocates rendering widgets.
function V.MapArt(mapID)
    if S.MapArt and S.MapArt.Build then return S.MapArt.Build(mapID) end
    return nil,"unsupported"
end
function V:Scale()
    if not self.frame then return end
    local w=number(S.Read(UIParent.GetWidth,UIParent)) or 1200;local h=number(S.Read(UIParent.GetHeight,UIParent)) or 900
    self.frame:SetScale(math.max(0.1,math.min(1,(w-24)/self.WIDTH,(h-24)/self.HEIGHT)))
end
local function level(widget,base,offset)
    if widget.SetFrameLevel then widget:SetFrameLevel((number(S.Read(base.GetFrameLevel,base)) or 1)+(offset or 1)) end
end
local function drawLayer(widget,layer,sub)
    if type(widget.SetDrawLayer)=="function" then pcall(widget.SetDrawLayer,widget,layer,sub or 0) end
end
local function fit(widget,value,width,size)
    value=value or "";size=size or 12
    -- Measure in the actual client font without a constrained width. The
    -- hidden measuring label never intercepts input or becomes visible.
    if not V.measure then
        V.measure=V.frame:CreateFontString(nil,"OVERLAY");V.measure:Hide();V.measure:SetWordWrap(false);V.measure:SetWidth(0)
    end
    local measure=V.measure;S.Font(measure,size)
    local function length(s)
        measure:SetText(s)
        local measured=number(S.Read(measure.GetStringWidth,measure))
        if measured then return measured end
        local count=0;for _ in s:gmatch("[^\128-\191][\128-\191]*") do count=count+1 end
        return count*size -- Conservative fallback when measurement is unavailable.
    end
    if length(value)<=width then widget:SetText(value);return end
    local chars={};for c in value:gmatch("[^\128-\191][\128-\191]*") do chars[#chars+1]=c end
    local lo,hi=0,#chars
    while lo<hi do
        local mid=math.ceil((lo+hi)/2)
        if length(table.concat(chars,"",1,mid).."...")<=width then lo=mid else hi=mid-1 end
    end
    widget:SetText(table.concat(chars,"",1,lo).."...")
end
local function mapName(m)
    local name=m.name or (L("Карта ")..m.id);local duplicates=0
    for _,other in ipairs(V.data and V.data.maps or {}) do if other.name==m.name then duplicates=duplicates+1 end end
    return duplicates>1 and (name.." / #"..m.id) or name
end
function V:Build()
    if self.frame then return end
    local root=CreateFrame("Frame",addonName.."HistoryMap",UIParent,"BackdropTemplate");self.frame=root;root:Hide()
    root:SetSize(self.WIDTH,self.HEIGHT);root:SetPoint("CENTER",UIParent,"CENTER",0,0);root:SetFrameStrata("DIALOG")
    root:SetClampedToScreen(true);root:EnableMouse(true);root:SetMovable(true);root.primaryPanel=true;root.panelWidth=self.WIDTH;root.panelHeight=self.HEIGHT
    root:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=2})
    root:SetBackdropColor(unpack(C.leather));root:SetBackdropBorderColor(unpack(C.gold))
    if S.Panels and S.Panels.RegisterPrimaryWindow then S.Panels:RegisterPrimaryWindow(root)
    elseif S.Panels then S.Panels.windows=S.Panels.windows or {};S.Panels.windows[#S.Panels.windows+1]=root end
    if type(UISpecialFrames)=="table" then table.insert(UISpecialFrames,addonName.."HistoryMap") end
    root:SetScript("OnShow",function() if S.Panels and S.Panels.ActivatePrimaryWindow then S.Panels:ActivatePrimaryWindow(root) end end)
    root:SetScript("OnHide",function()
        V.bookOrigin=nil;V.searchRevision=(V.searchRevision or 0)+1;V:HideTooltip();root:StopMovingOrSizing()
        if V.mapPicker then V.mapPicker:Hide() end
        if V.search and V.search.ClearFocus then V.search:ClearFocus() end
    end)
    local grip=frame(root,0,0,680,62);grip:EnableMouse(true);grip:RegisterForDrag("LeftButton")
    grip:SetScript("OnDragStart",function() root:StartMoving() end);grip:SetScript("OnDragStop",function() root:StopMovingOrSizing() end)
    rect(root,8,8,984,1,C.gold,"ARTWORK");rect(root,16,66,968,598,C.paper,"BORDER")
    label(root,"GANKMARK",32,18,202,28,20,C.light);label(root,L("КАРТА ЛИЧНОЙ ИСТОРИИ"),260,25,392,20,13,C.gold)
    self.journal=button(root,L("К журналу"),742,18,126,function()
        if V.bookOrigin then S.Book:ResumeOrigin(V.bookOrigin) elseif S.Book then S.Book:Open(nil,false) end
    end,true)
    self.close=button(root,"x",934,18,34,function() V:Close() end,true)
    self.periodButtons={};self.kindButtons={}
    label(root,L("ПЕРИОД"),32,87,60,16,10,C.muted)
    for i,p in ipairs(periods) do local key=p[1];self.periodButtons[key]=button(root,L(p[2]),98+(i-1)*98,82,90,function() V:SetPeriod(key) end) end
    for i,p in ipairs(kinds) do local key=p[1];self.kindButtons[key]=button(root,L(p[2]),552+(i-1)*140,82,130,function() V:SetKind(key) end) end
    self.mapSelect=button(root,"",32,128,460,function() V:ToggleMapPicker() end)
    self.mapSelect.label:SetJustifyH("LEFT");self.mapTitle=self.mapSelect.label
    self.mapSelect.tipTitle=L("Выбрать карту");self.mapSelect.tipBody=L("Открой список карт с сохранёнными координатами.")
    self.mapPrev=button(root,"<",502,128,28,function() V:CycleMap(-1) end)
    self.mapNext=button(root,">",538,128,28,function() V:CycleMap(1) end)
    self.unknown=button(root,L("Без координат"),580,128,238,function() V:SelectMap(false) end)
    self.refresh=button(root,L("Обновить"),830,128,138,function() V:Refresh() end)
    self.mapCount=label(root,"",32,169,600,18,12,C.ink)
    self.coverage=label(root,"",32,186,600,14,10,C.muted)
    local searchBack=frame(root,654,166,278,28);rect(searchBack,0,0,278,28,C.light)
    self.search=CreateFrame("EditBox",nil,searchBack);self.search:SetPoint("TOPLEFT",searchBack,"TOPLEFT",8,-5);self.search:SetSize(262,20);S.Font(self.search,12)
    if self.search.SetAutoFocus then self.search:SetAutoFocus(false) end
    if self.search.SetMaxLetters then self.search:SetMaxLetters(96) end
    self.search:SetTextColor(unpack(C.ink));self.search:SetText("")
    self.searchHint=label(searchBack,L("Поиск: имя, место"),8,6,262,18,11,C.muted)
    self.search:SetScript("OnTextChanged",function(e)
        local value=S.CleanText(S.Text(S.Read(e.GetText,e)) or "",96)
        if V.query~=value then V.query=value;V.page=1;V:QueueSearch() end
        shown(V.searchHint,value=="")
    end)
    self.search:SetScript("OnEscapePressed",function(e) if e.ClearFocus then e:ClearFocus() end end)
    self.searchClear=button(root,"x",940,166,28,function() V.query="";V.search:SetText("");V.searchHint:Show();V:ApplySearch() end)
    self.searchClear.tipTitle=L("Очистить поиск")
    self.canvas=frame(root,32,218,600,340);rect(self.canvas,0,0,600,340,C.track,"BACKGROUND")
    self.art=frame(self.canvas,0,0,600,340);self.tiles={};self.overlays={};self.pins={};level(self.art,self.canvas,1)
    self.pinLayer=frame(self.art,0,0,600,340);level(self.pinLayer,self.art,8)
    self.fallback=frame(self.canvas,0,0,600,340);rect(self.fallback,0,0,600,340,C.light)
    self.fallbackTitle=label(self.fallback,"",26,54,548,65,20,C.ink,true)
    self.fallbackText=label(self.fallback,"",26,134,548,145,13,C.muted,true)
    self.listTitle=label(root,"",654,204,314,18,12,C.ink)
    self.listTitleHover=frame(root,654,204,314,18);self.listTitleHover:EnableMouse(true);hover(self.listTitleHover)
    self.listRows={}
    for i=1,self.ROWS do
        local b=CreateFrame("Button",nil,root);b:SetSize(314,53)
        b.bg=rect(b,0,0,314,53,C.light,"BACKGROUND");b.stripe=rect(b,0,0,3,53,C.teal,"ARTWORK")
        b.name=label(b,"",12,5,290,17,12,C.ink)
        b.detail=label(b,"",12,23,290,14,10,C.muted);b.place=label(b,"",12,38,290,13,10,C.muted);hover(b,true)
        b:SetScript("OnClick",function() if b.record and S.Book then V:OpenDossier(b.record) end end)
        self.listRows[i]=b
    end
    self.listEmpty=label(root,"",654,238,314,140,14,C.muted,true)
    self.emptyAction=button(root,"",666,396,228,function() V:RunEmptyAction() end);self.emptyAction:Hide()
    self.listPrev=button(root,"<",654,568,28,function() V.page=math.max(1,V.page-1);V:RenderList() end)
    self.listNext=button(root,">",940,568,28,function() V.page=V.page+1;V:RenderList() end)
    self.listPager=label(root,"",690,575,242,20,11,C.muted);self.listPager:SetJustifyH("CENTER")
    self.clearCluster=button(root,L("Снять выбор метки"),654,608,314,function() V.cluster=nil;V.page=1;V:RenderList();V:RefreshPinStates() end)
    self.legend=frame(root,32,570,600,26)
    rect(self.legend,0,5,10,10,C.teal,"ARTWORK");label(self.legend,L("Встречи"),17,3,105,18,10,C.muted)
    rect(self.legend,130,5,10,10,C.rust,"ARTWORK");label(self.legend,L("Смерти"),147,3,83,18,10,C.muted)
    rect(self.legend,237,5,10,10,C.gold,"ARTWORK");label(self.legend,L("Смешанные"),254,3,112,18,10,C.muted)
    self.pinCount=label(self.legend,"",370,3,230,18,10,C.muted);self.pinCount:SetJustifyH("RIGHT")
    self.selectionSummary=label(root,"",32,603,600,33,11,C.ink,true)
    self.footer=label(root,L("Точки — твоё место при записи, а не точные позиции других игроков."),32,643,930,17,10,C.muted)
    -- Without coordinates the full reading area becomes a location browser.
    -- Saved place names are useful; the missing map position is never invented.
    self.groups=frame(root,32,224,244,372);self.groupRows={};self.groupPage=1
    self.allGroups=button(self.groups,L("Все места"),0,0,244,function() V.groupKey=nil;V.page=1;V:RenderGroups();V:RenderList() end)
    for i=1,6 do
        local b=button(self.groups,"",0,40+(i-1)*46,244,function() end);b:SetHeight(42);b.bg:SetHeight(42);b.rule:ClearAllPoints();b.rule:SetPoint("BOTTOMLEFT",b,"BOTTOMLEFT",0,0)
        b.label:SetPoint("TOPLEFT",b,"TOPLEFT",8,-5);b.label:SetWidth(174);b.label:SetJustifyH("LEFT");b.label:SetHeight(17)
        b.sub=label(b,"",8,23,224,14,10,C.muted);b.count=label(b,"",188,5,48,17,12,C.ink);b.count:SetJustifyH("RIGHT")
        b:SetScript("OnClick",function() if b.record then V.groupKey=b.record.key;V.page=1;V:RenderGroups();V:RenderList() end end)
        self.groupRows[i]=b
    end
    self.groupPrev=button(self.groups,"<",0,324,28,function() V.groupPage=math.max(1,V.groupPage-1);V:RenderGroups() end)
    self.groupNext=button(self.groups,">",216,324,28,function() V.groupPage=V.groupPage+1;V:RenderGroups() end)
    self.groupPager=label(self.groups,"",35,330,174,20,11,C.muted);self.groupPager:SetJustifyH("CENTER")
    self.groupsTitle=label(root,L("Места без координат"),32,204,244,17,12,C.ink)
    self.groupHelp=label(root,L("Выбери место слева. Поиск справа ищет имя и сохранённое место."),32,604,600,32,11,C.muted,true)
    self:BuildMapPicker();self:Scale()
end
function V:BuildMapPicker()
    local p=frame(self.frame,32,160,460,304);self.mapPicker=p;level(p,self.frame,40);p:EnableMouse(true);p:Hide()
    rect(p,0,0,460,304,C.leather,"BACKGROUND");rect(p,2,2,456,300,C.light,"BORDER")
    label(p,L("Выбрать карту"),12,12,390,19,14,C.ink)
    button(p,"x",422,7,28,function() p:Hide() end)
    self.mapChoices={};self.mapPickerPage=1
    for i=1,6 do
        local b=button(p,"",12,43+(i-1)*35,436,function() end);b.label:SetJustifyH("LEFT");b.label:SetWidth(330)
        b.count=label(b,"",342,6,82,17,11,C.ink);b.count:SetJustifyH("RIGHT")
        b:SetScript("OnClick",function() if b.record then V:SelectMap(b.record.id) end end);self.mapChoices[i]=b
    end
    self.mapChoiceEmpty=label(p,L("Нет карт с записанными координатами."),18,65,420,85,13,C.muted,true)
    self.mapChoicePrev=button(p,"<",12,266,28,function() V.mapPickerPage=math.max(1,V.mapPickerPage-1);V:RenderMapPicker() end)
    self.mapChoiceNext=button(p,">",420,266,28,function() V.mapPickerPage=V.mapPickerPage+1;V:RenderMapPicker() end)
    self.mapChoicePage=label(p,"",48,272,364,18,11,C.muted);self.mapChoicePage:SetJustifyH("CENTER")
end
function V:RenderMapPicker()
    local maps=self.data and self.data.maps or {};local pages=math.max(1,math.ceil(#maps/6))
    self.mapPickerPage=math.max(1,math.min(self.mapPickerPage or 1,pages))
    for i,b in ipairs(self.mapChoices) do
        local m=maps[(self.mapPickerPage-1)*6+i];b.record=m;shown(b,m~=nil)
        if m then
            fit(b.label,mapName(m),330,12);fit(b.count,tostring(m.count),82,11)
            b.tipTitle=mapName(m);b.tipBody=L("Событий: ")..m.count..L(" / имён: ")..(m.players or 0);selectButton(b,m.id==self.mapID)
            local color=b.selected and C.light or C.ink;b.count:SetTextColor(color[1],color[2],color[3],1)
        end
    end
    shown(self.mapChoiceEmpty,#maps==0);self.mapChoicePage:SetText(self.mapPickerPage.." / "..pages)
    self.mapChoicePrev:SetAlpha(self.mapPickerPage>1 and 1 or 0.4);self.mapChoiceNext:SetAlpha(self.mapPickerPage<pages and 1 or 0.4)
end
function V:QueueSearch()
    self.searchRevision=(self.searchRevision or 0)+1;local revision=self.searchRevision
    local function render()
        if revision==V.searchRevision and V.data and V.frame and V.frame:IsShown() then V:ApplySearch() end
    end
    if C_Timer and type(C_Timer.After)=="function" then
        local ok=pcall(C_Timer.After,0.18,render)
        if ok then return end
    end
    if self.data then self:ApplySearch() end
end
function V:ApplySearch()
    self.searchRevision=(self.searchRevision or 0)+1
    self.cluster=nil;self.page=1
    self:PaintPins();self:RenderList()
end
function V:ToggleMapPicker()
    self:HideTooltip()
    if self.mapPicker:IsShown() then self.mapPicker:Hide()
    else
        -- Reopen at the current map, even after navigating with the arrows.
        self.mapPickerPage=1
        for i,m in ipairs(self.data and self.data.maps or {}) do
            if m.id==self.mapID then self.mapPickerPage=math.floor((i-1)/6)+1;break end
        end
        self:RenderMapPicker();self.mapPicker:Show()
    end
end
function V:RunEmptyAction()
    if self.emptyActionKind=="search" then
        self.query="";self.search:SetText("");self.searchHint:Show();self:ApplySearch()
    elseif self.emptyActionKind=="events" then self:SetKind("all")
    elseif self.emptyActionKind=="period" then self:SetPeriod("all")
    elseif self.emptyActionKind=="map" then self:ToggleMapPicker() end
end
function V:SetPeriod(period)
    if period~="today" and period~="7d" and period~="30d" and period~="all" then return end
    self.period=period;self:Refresh()
end
function V:SetKind(kind)
    if kind~="all" and kind~="encounter" and kind~="death" then return end
    self.kind=kind;self:Refresh()
end
function V:SelectMap(mapID)
    self.mapID=mapID;self.cluster=nil;self.groupKey=nil;self.page=1
    if self.mapPicker then self.mapPicker:Hide() end
    self:Render()
end
function V:CycleMap(delta)
    local maps=self.data and self.data.maps or {};if #maps==0 then return end
    local index=0;for i,m in ipairs(maps) do if m.id==self.mapID then index=i end end
    if index==0 and delta<0 then index=1 end
    self:SelectMap(maps[((index-1+delta)%#maps)+1].id)
end
function V:Refresh(path)
    if not self.frame or not S.MapHistory then return end
    self.data=S.MapHistory.Build({period=self.period,kind=self.kind});self.cluster=nil;self.page=path and path.page or 1
    self.mapScope=nil;self.pinScope=nil
    local exists=self.mapID==false and (self.data.unlocated>0 or #self.data.maps==0)
    for _,m in ipairs(self.data.maps) do if m.id==self.mapID then exists=true end end
    if not exists then self.mapID=self.data.maps[1] and self.data.maps[1].id or false end
    local groupExists=false
    for i,g in ipairs(self.data.unlocatedGroups or {}) do
        if g.key==self.groupKey then
            groupExists=true
            if path then self.groupPage=math.ceil(i/6) end
            break
        end
    end
    if not groupExists then self.groupKey=nil end
    if self.mapPicker then self.mapPicker:Hide() end
    self:Render(path)
end
function V:PaintPin(b,hovering)
    local selected=self.cluster==b.record
    local mixed=b.record and b.record.kind=="mixed"
    local color=hovering and C.light or selected and (mixed and C.light or C.gold) or C.leather
    b.border:SetColorTexture(color[1],color[2],color[3],1)
    local c=b.record and (b.record.kind=="death" and C.rust or mixed and C.gold or C.teal) or C.teal
    b.fill:SetColorTexture(c[1],c[2],c[3],1)
    if mixed then b.label:SetTextColor(0,0,0,1) else b.label:SetTextColor(1,1,1,1) end
    b.selected=selected
end
-- Cross-highlight the six visible records and their badges. A hover never
-- changes the selected cluster, page, or filters, even for mixed markers.
function V:Preview(pin,row)
    if self.previewPin and self.previewPin.record then self:PaintPin(self.previewPin,false) end
    self.previewPin=pin
    if pin then self:PaintPin(pin,true) end
    for _,item in ipairs(self.listRows) do
        local active=item==row or (not row and pin and self.pinByRecord[item.record]==pin)
        local c=active and C.track or C.light
        item.bg:SetColorTexture(c[1],c[2],c[3],1)
    end
end
function V:RefreshPinStates()
    for _,b in ipairs(self.pins) do if b.record then self:PaintPin(b,false) end end
end
function V:PaintArt()
    for _,t in ipairs(self.tiles) do t:Hide() end
    for _,t in ipairs(self.overlays) do t:Hide() end
    for _,pin in ipairs(self.pins) do pin:Hide();pin.record=nil end
    local art,status=V.MapArt(self.mapID);self.artStatus=status;self.artData=art;self.drawnOverlays=0;self.overlayFailures=0;self.overlayStatus=art and art.overlayStatus or nil
    local success=art~=nil
    if art then
        local scale=math.min(600/art.width,340/art.height);local w,h=art.width*scale,art.height*scale
        self.art:ClearAllPoints();self.art:SetPoint("TOPLEFT",self.canvas,"TOPLEFT",(600-w)/2,-(340-h)/2);self.art:SetSize(w,h)
        self.pinLayer:SetSize(w,h)
        local function paint(tile,pool,index,layer)
            local t=pool[index];if not t then t=self.art:CreateTexture(nil,layer);pool[index]=t end
            drawLayer(t,layer,tile.subLevel or 0)
            local ok,accepted=pcall(t.SetTexture,t,tile.id)
            if not ok or accepted==false then return false end
            t:ClearAllPoints();t:SetPoint("TOPLEFT",self.art,"TOPLEFT",tile.x*w,-tile.y*h);t:SetSize(tile.w*w,tile.h*h)
            t:SetTexCoord(tile.u1 or 0,tile.u,tile.v1 or 0,tile.v);t:Show();return true
        end
        for i,tile in ipairs(art.tiles) do if not paint(tile,self.tiles,i,"BACKGROUND") then success=false;self.artStatus="unavailable";break end end
        if success then
            for i,tile in ipairs(art.overlays or {}) do
                if i>256 then break end
                if paint(tile,self.overlays,i,"BORDER") then self.drawnOverlays=self.drawnOverlays+1
                else self.overlayFailures=self.overlayFailures+1;self.overlayStatus="partial" end
            end
        end
    end
    self.artReady=success
    shown(self.art,success);shown(self.fallback,not success)
    self:PaintPins()
    if not success then
        self.clustered=nil;self.pinCount:SetText("")
        if self.data.total==0 then
            self.fallbackTitle:SetText(L("За этот период записей нет"));self.fallbackText:SetText(L("Попробуй другой период, тип событий или «Весь архив». Новые встречи появятся после наблюдения игроков."))
        elseif self.mapID==false and self.data.unlocated==0 then
            self.fallbackTitle:SetText(L("Координаты есть у всех записей"));self.fallbackText:SetText(L("Выбери карту из списка выше, чтобы посмотреть сохранённые места."))
        elseif self.mapID==false then
            self.fallbackTitle:SetText(L("История без координат"));self.fallbackText:SetText(L("Записи сгруппированы по сохранённым зонам и подзонам. Их положение на карте не восстанавливается по догадке."))
        else
            self.fallbackTitle:SetText(L("Изображение карты недоступно"));self.fallbackText:SetText(L("Клиент не предоставил поддерживаемое изображение этой карты. Все выбранные записи доступны справа; нажми имя, чтобы открыть досье."))
        end
    end
end
-- Keep one filtered list for the visible map and one for the active pin.
-- Paging six rows must never rebuild the entire archive selection.
function V:ScopedRecords(pin)
    local key=self.mapID==false and self.groupKey or nil
    local slot=pin and "pinScope" or "mapScope"
    local cached=self[slot]
    if cached and cached.data==self.data and cached.mapID==self.mapID and cached.pin==pin
        and cached.key==key and cached.query==self.query then return cached.selected end
    local selected=S.MapHistory.Select(pin and {records=pin.records} or self.data,
        {mapID=self.mapID,groupKey=key,search=self.query})
    self[slot]={data=self.data,mapID=self.mapID,pin=pin,key=key,query=self.query,selected=selected}
    return selected
end
function V:PaintPins()
    self.pinScope=nil;self.previewPin=nil;self.pinByRecord={}
    for _,pin in ipairs(self.pins) do pin:Hide();pin.record=nil end
    self.clustered=nil;self.pinCount:SetText("")
    if not self.artReady or not self.data or not self.mapID then return end
    local w,h=self.art:GetWidth(),self.art:GetHeight()
    local selected=self:ScopedRecords()
    local clustered=S.MapHistory.Cluster(selected.records,self.mapID,self.PINS,w,h);self.clustered=clustered
    for i,p in ipairs(clustered.pins) do
        if i>self.PINS then break end
        local b=self.pins[i]
        if not b then
            b=CreateFrame("Button",nil,self.pinLayer);b:SetSize(26,26);level(b,self.pinLayer,1)
            b.border=rect(b,0,0,26,26,C.leather,"BACKGROUND");drawLayer(b.border,"BACKGROUND",0)
            b.fill=rect(b,3,3,20,20,C.teal,"ARTWORK");drawLayer(b.fill,"ARTWORK",1)
            b.label=label(b,"",1,6,24,16,11,C.light);b.label:SetJustifyH("CENTER");drawLayer(b.label,"OVERLAY",2)
            b:SetScript("OnEnter",function()
                V:Preview(b)
                if b.tipTitle then V:Tooltip(b,b.tipTitle,b.tipBody.."\n"..(V.cluster==b.record
                    and L("Нажми ещё раз, чтобы снять выбор метки.") or L("Нажми, чтобы посмотреть записи справа."))) end
            end)
            b:SetScript("OnLeave",function() V:Preview();if V.tooltipOwner==b then V:HideTooltip() end end)
            b:SetScript("OnClick",function()
                if b.record then
                    V:HideTooltip()
                    if V.cluster==b.record then V.cluster=nil else V.cluster=b.record end
                    V.page=1;V:RenderList();V:RefreshPinStates()
                end
            end)
            self.pins[i]=b
        end
        b.record=p;b:ClearAllPoints()
        for _,event in ipairs(p.records) do self.pinByRecord[event]=b end
        -- The badge remains fully inside art while its tooltip reports
        -- actual captured coordinates; clamping changes no saved data.
        local x=math.max(13,math.min(w-13,p.x*w));local y=math.max(13,math.min(h-13,p.y*h))
        b:SetPoint("CENTER",self.pinLayer,"TOPLEFT",x,-y);self:PaintPin(b,false)
        b.label:SetText(p.count>99 and "99+" or tostring(p.count))
        b.tipTitle=tostring(p.count)..L(" событий в этой области")
        local lines={}
        if p.count>1 then lines[#lines+1]=L("Соседние записи объединены. Метка стоит на месте одной из них.") end
        for j=1,math.min(4,#p.records) do local r=p.records[j];lines[#lines+1]=r.name.." / "..eventLabel(r).." / "..dateText(r.at) end
        if #p.records>4 then lines[#lines+1]=L("И ещё: ")..(#p.records-4) end
        b.tipBody=table.concat(lines,"\n");b:Show()
    end
    self.pinCount:SetText(tostring(#clustered.pins)..L(" меток / ")..tostring(clustered.total)..L(" событий"))
end
function V:RenderGroups()
    local groups=self.data.unlocatedGroups or {};local pages=math.max(1,math.ceil(#groups/6))
    self.groupPage=math.max(1,math.min(self.groupPage or 1,pages))
    self.allGroups.label:SetText(L("Все места").." / "..self.data.unlocated);selectButton(self.allGroups,self.groupKey==nil)
    for i,b in ipairs(self.groupRows) do
        local g=groups[(self.groupPage-1)*6+i];b.record=g;shown(b,g~=nil)
        if g then
            fit(b.label,g.zone or L("Локация неизвестна"),174,12);fit(b.count,tostring(g.count),48,12)
            fit(b.sub,g.subZone or L("Подзона не записана"),224,10);selectButton(b,g.key==self.groupKey)
            local c=b.selected and C.light or C.muted;b.sub:SetTextColor(c[1],c[2],c[3],1);b.count:SetTextColor(c[1],c[2],c[3],1)
            b.tipTitle=place(g) or L("Локация неизвестна");b.tipBody=L("Событий: ")..g.count..L(" / имён: ")..g.players
        end
    end
    self.groupPager:SetText(self.groupPage.." / "..pages);self.groupPrev:SetAlpha(self.groupPage>1 and 1 or 0.4);self.groupNext:SetAlpha(self.groupPage<pages and 1 or 0.4)
end
function V:RenderList(path)
    if not self.frame or not self.data then return end
    self:HideTooltip()
    self:Preview()
    local selected=self:ScopedRecords(self.cluster)
    local entries=selected.records;self.selection=selected;self.visibleRecords=entries
    if path then
        for i,event in ipairs(entries) do
            if event.id==path.eventID and event.name==path.name then self.page=math.ceil(i/self.ROWS);break end
        end
    end
    local pages=math.max(1,math.ceil(#entries/self.ROWS));self.page=math.max(1,math.min(self.page,pages))
    local archive=self.mapID==false;local left,width=archive and 300 or 654,archive and 668 or 314
    self.listTitle:ClearAllPoints();self.listTitle:SetPoint("TOPLEFT",self.frame,"TOPLEFT",left,-204);self.listTitle:SetWidth(width)
    local title=self.cluster and L("Выбранная метка") or archive and L("История выбранного места") or L("Записи этой карты")
    if archive then
        title=L("Все места")
        if self.groupKey then
            for _,g in ipairs(self.data.unlocatedGroups or {}) do
                if g.key==self.groupKey then title=place(g) or L("Локация неизвестна");break end
            end
        end
    end
    fit(self.listTitle,title.." / "..selected.count,width,12)
    self.listTitleHover:ClearAllPoints();self.listTitleHover:SetPoint("TOPLEFT",self.frame,"TOPLEFT",left,-204);self.listTitleHover:SetSize(width,18)
    self.listTitleHover.tipTitle=title;self.listTitleHover.tipBody=L("Событий: ")..selected.count..L(" / имён: ")..selected.players
    for i,b in ipairs(self.listRows) do
        b:ClearAllPoints();b:SetPoint("TOPLEFT",self.frame,"TOPLEFT",left,-(224+(i-1)*56));b:SetSize(width,53);b.bg:SetWidth(width)
        b.name:SetWidth(width-24);b.detail:SetWidth(width-24);b.place:SetWidth(width-24)
        local r=entries[(self.page-1)*self.ROWS+i];b.record=r;shown(b,r~=nil)
        if r then
            fit(b.name,r.name,width-24,12)
            fit(b.detail,(r.kind=="death" and L("Смерть") or L("Встреча")).." / "..dateText(r.at),width-24,10)
            fit(b.place,place(r) or L("Локация неизвестна"),width-24,10)
            local c=r.kind=="death" and C.rust or C.teal;b.stripe:SetColorTexture(c[1],c[2],c[3],1)
            b.tipTitle=r.name;b.tipBody=eventDetail(r).."\n"..L("Нажми, чтобы открыть досье.")
        end
    end
    self.listEmpty:ClearAllPoints();self.listEmpty:SetPoint("TOPLEFT",self.frame,"TOPLEFT",left+12,-240);self.listEmpty:SetWidth(width-24)
    self.listEmpty:SetText(self.query and self.query~="" and L("Нет совпадений. Очисти поиск или выбери другое место.") or self.data.total==0 and L("Попробуй другой период, тип событий или «Весь архив». Новые встречи появятся после наблюдения игроков.") or L("В этом разделе пока нет записей."))
    shown(self.listEmpty,#entries==0)
    local action,value
    if #entries==0 then
        if self.query and self.query~="" then action,value="search",L("Очистить поиск")
        elseif archive and self.data.unlocated==0 and #self.data.maps>0 then action,value="map",L("Выбрать карту")
        elseif self.kind~="all" then action,value="events",L("Все события")
        elseif self.period~="all" then action,value="period",L("Весь архив") end
    end
    self.emptyActionKind=action;self.emptyAction.label:SetText(value or "")
    self.emptyAction:ClearAllPoints();self.emptyAction:SetPoint("TOPLEFT",self.frame,"TOPLEFT",left+12,-396);shown(self.emptyAction,action~=nil)
    self.listPrev:ClearAllPoints();self.listPrev:SetPoint("TOPLEFT",self.frame,"TOPLEFT",left,-568)
    self.listPager:ClearAllPoints();self.listPager:SetPoint("TOPLEFT",self.frame,"TOPLEFT",left+36,-575);self.listPager:SetWidth(width-72)
    self.listPager:SetText(self.page.." / "..pages.." / "..#entries)
    self.listPrev:SetAlpha(self.page>1 and 1 or 0.4);self.listNext:SetAlpha(self.page<pages and 1 or 0.4)
    shown(self.clearCluster,self.cluster~=nil and not archive)
    if not self.artReady and not archive then
        self.selectionSummary:SetText(L("Событий: ")..selected.count..L(" / имён: ")..selected.players)
    elseif self.cluster then
        self.selectionSummary:SetText(L("Выбрана метка: ")..selected.count..L(" событий / имён: ")..selected.players.."\n"..L("Встречи / смерти: ")..selected.encounters.." / "..selected.deaths)
    elseif self.query and self.query~="" then
        self.selectionSummary:SetText(L("По поиску: ")..selected.count..L(" событий / имён: ")..selected.players.."\n"
            ..(selected.count>0 and L("Нажми метку, затем имя справа.") or L("Очисти поиск, чтобы вернуть записи этой карты.")))
    else self.selectionSummary:SetText(L("Число на метке - количество событий. Нажми метку, затем имя справа.")) end
    if archive then
        self.groupHelp:SetText(L("Без координат: ")..selected.count..L(" событий / имён: ")..selected.players.."\n"..L("Сохранённое место - твоя зона при записи. Точка на карте неизвестна."))
    end
end
function V:Render(path)
    self.searchRevision=(self.searchRevision or 0)+1
    if not self.frame or not self.data then return end
    self:HideTooltip()
    for key,b in pairs(self.periodButtons) do selectButton(b,key==self.period) end
    for key,b in pairs(self.kindButtons) do selectButton(b,key==self.kind) end
    local title=L("Без координат");local map
    for _,m in ipairs(self.data.maps) do if m.id==self.mapID then title=mapName(m);map=m end end
    fit(self.mapTitle,title.."  v",450,12);self.mapSelect.tipTitle=title
    if (not self.data.now or self.data.clockAvailable==false) and self.period~="all" then self.mapCount:SetText(L("Время недоступно: выбери весь архив."))
    elseif map then self.mapCount:SetText(L("На этой карте: ")..map.count..L(" событий / имён: ")..map.players)
    else self.mapCount:SetText(L("Без координат: ")..self.data.unlocated..L(" событий / мест: ")..#(self.data.unlocatedGroups or {})) end
    self.coverage:SetText(L("За период: ")..self.data.total..L(" / с координатами: ")..self.data.located..L(" / без: ")..self.data.unlocated)
    self.unknown.label:SetText(L("Без координат").." / "..self.data.unlocated);selectButton(self.unknown,self.mapID==false)
    local mapsAvailable=#self.data.maps>0;self.mapPrev:SetAlpha(mapsAvailable and 1 or 0.4);self.mapNext:SetAlpha(mapsAvailable and 1 or 0.4)
    local archive=self.mapID==false
    self:PaintArt();shown(self.canvas,not archive);shown(self.groups,archive);shown(self.groupsTitle,archive);shown(self.groupHelp,archive)
    -- Rebuilt pins may be in a different order. Only restore an exact event
    -- from the same map, never a neighbouring pin or a stale record table.
    if path and path.pinned and self.mapID==path.mapID and self.clustered then
        for _,pin in ipairs(self.clustered.pins) do
            for _,event in ipairs(pin.records) do
                if event.id==path.eventID and event.name==path.name then self.cluster=pin;break end
            end
            if self.cluster then break end
        end
        self:RefreshPinStates()
    end
    shown(self.legend,not archive);shown(self.selectionSummary,not archive)
    self:RenderGroups();self:RenderList(path)
end
function V:OpenDossier(event)
    self:HideTooltip()
    S.Book:Open(event.name,false,{
        key="map",book=self.bookOrigin,period=self.period,kind=self.kind,mapID=self.mapID,
        groupKey=self.groupKey,groupPage=self.groupPage,page=self.page,query=self.query or "",
        pinned=self.cluster~=nil,eventID=event.id,name=event.name,
    })
end
function V:Open(path)
    if not S.MapHistory then return false end
    self:Build()
    if path then
        self.bookOrigin=path.book;self.period=path.period;self.kind=path.kind;self.mapID=path.mapID
        self.groupKey=path.groupKey;self.groupPage=path.groupPage;self.query=path.query
        self.search:SetText(self.query);shown(self.searchHint,self.query=="")
    elseif not self.frame:IsShown() then
        self.bookOrigin=S.Book and S.Book.CaptureOrigin and S.Book:CaptureOrigin()
    end
    self.journal.label:SetText(self.bookOrigin and self.bookOrigin.mode=="dossier" and L("К досье") or L("К журналу"))
    self:Scale();self:Refresh(path);self.frame:Show();return true
end
function V:Close() if self.frame then self.frame:Hide() end end
V.Hide=V.Close
function V:Toggle() if self.frame and self.frame:IsShown() then self:Close() else self:Open() end end
function V:Status()
    return {art=self.artStatus or "not_opened",pins=self.clustered and #self.clustered.pins or 0,
        records=self.data and self.data.total or 0,unlocated=self.data and self.data.unlocated or 0,
        overlays=self.drawnOverlays or 0,baseOnly=self.artData and (self.drawnOverlays or 0)==0,
        overlayStatus=self.overlayStatus,overlayFailures=self.overlayFailures or 0,
        overlaySkipped=self.artData and self.artData.overlaySkipped or 0,overlayTruncated=self.artData and self.artData.overlayTruncated or false}
end
