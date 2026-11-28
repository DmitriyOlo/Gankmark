local addonName,S=...
local L=S.L or function(text) return text end
local V={WIDTH=1000,HEIGHT=680,period="7d",kind="all",page=1,ROWS=8,PINS=64,TILES=64}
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
local function hover(widget)
    widget:SetScript("OnEnter",function() if widget.tipTitle then V:Tooltip(widget,widget.tipTitle,widget.tipBody) end end)
    widget:SetScript("OnLeave",function() if V.tooltipOwner==widget then V:HideTooltip() end end)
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

-- Only the public map-art layer API is used. No world-map mutation, secure
-- mixin inheritance or foreign data provider is needed for this reading panel.
-- The array is row-major; edge tiles are cropped to the recorded layer size.
function V.MapArt(mapID)
    mapID=number(mapID)
    if not mapID or mapID<=0 or mapID~=math.floor(mapID) then return nil,"no_coordinates" end
    local api=object(C_Map);local getLayers,getTextures=field(api,"GetMapArtLayers"),field(api,"GetMapArtLayerTextures")
    if type(getLayers)~="function" or type(getTextures)~="function" then return nil,"unsupported" end
    local layers=object(S.Read(getLayers,mapID));local layer=layers and object(field(layers,1))
    if not layer then return nil,"unavailable" end
    local w,h,tw,th=number(field(layer,"layerWidth")),number(field(layer,"layerHeight")),number(field(layer,"tileWidth")),number(field(layer,"tileHeight"))
    if not w or not h or not tw or not th or w<=0 or h<=0 or tw<=0 or th<=0 or w>65536 or h>65536 then return nil,"invalid_art" end
    local cols,rows=math.ceil(w/tw),math.ceil(h/th)
    if cols<1 or rows<1 or cols*rows>V.TILES then return nil,"invalid_art" end
    local ids=object(S.Read(getTextures,mapID,1))
    if not ids then return nil,"unavailable" end
    local tiles={}
    for row=1,rows do for col=1,cols do
        local id=number(field(ids,(row-1)*cols+col))
        if not id or id<=0 or id~=math.floor(id) then return nil,"invalid_art" end
        local x,y=(col-1)*tw,(row-1)*th;local width,height=math.min(tw,w-x),math.min(th,h-y)
        tiles[#tiles+1]={id=id,x=x/w,y=y/h,w=width/w,h=height/h,u=width/tw,v=height/th}
    end end
    return {width=w,height=h,tiles=tiles},"ready"
end
function V:Scale()
    if not self.frame then return end
    local w=number(S.Read(UIParent.GetWidth,UIParent)) or 1200;local h=number(S.Read(UIParent.GetHeight,UIParent)) or 900
    self.frame:SetScale(math.max(0.1,math.min(1,(w-24)/self.WIDTH,(h-24)/self.HEIGHT)))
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
    root:SetScript("OnHide",function() V:HideTooltip();root:StopMovingOrSizing() end)
    local grip=frame(root,0,0,680,62);grip:EnableMouse(true);grip:RegisterForDrag("LeftButton")
    grip:SetScript("OnDragStart",function() root:StartMoving() end);grip:SetScript("OnDragStop",function() root:StopMovingOrSizing() end)
    rect(root,8,8,984,1,C.gold,"ARTWORK");rect(root,16,66,968,598,C.paper,"BORDER")
    label(root,"GANKMARK",32,18,202,28,20,C.light);label(root,L("КАРТА ЛИЧНОЙ ИСТОРИИ"),260,25,392,20,13,C.gold)
    self.journal=button(root,L("К журналу"),742,18,126,function() if S.Book then S.Book:Open(nil,false) end end,true)
    self.close=button(root,"x",934,18,34,function() V:Close() end,true)
    self.periodButtons={};self.kindButtons={}
    label(root,L("ПЕРИОД"),32,91,60,16,10,C.muted)
    for i,p in ipairs(periods) do local key=p[1];self.periodButtons[key]=button(root,L(p[2]),98+(i-1)*98,90,90,function() V:SetPeriod(key) end) end
    for i,p in ipairs(kinds) do local key=p[1];self.kindButtons[key]=button(root,L(p[2]),552+(i-1)*140,90,130,function() V:SetKind(key) end) end
    self.mapPrev=button(root,"<",32,138,28,function() V:CycleMap(-1) end)
    self.mapTitle=label(root,"",73,141,536,28,20,C.ink)
    self.mapNext=button(root,">",640,138,28,function() V:CycleMap(1) end)
    self.unknown=button(root,L("Без координат"),702,138,164,function() V:SelectMap(false) end)
    self.refresh=button(root,L("Обновить"),876,138,92,function() V:Refresh() end)
    self.mapCount=label(root,"",32,173,636,18,11,C.muted)
    self.canvas=frame(root,32,201,636,378);rect(self.canvas,0,0,636,378,C.track)
    self.art=frame(self.canvas,0,0,636,378);self.tiles={};self.pins={}
    self.fallback=frame(self.canvas,0,0,636,378);rect(self.fallback,0,0,636,378,C.light)
    rect(self.fallback,291,70,54,2,C.gold,"ARTWORK");rect(self.fallback,317,44,2,54,C.gold,"ARTWORK")
    self.fallbackTitle=label(self.fallback,"",38,127,560,65,23,C.ink,true);self.fallbackTitle:SetJustifyH("CENTER")
    self.fallbackText=label(self.fallback,"",66,210,504,110,13,C.muted,true);self.fallbackText:SetJustifyH("CENTER")
    self.listTitle=label(root,"",702,180,266,30,14,C.ink)
    self.listRows={}
    for i=1,self.ROWS do
        local b=CreateFrame("Button",nil,root);b:SetPoint("TOPLEFT",root,"TOPLEFT",702,-(216+(i-1)*43));b:SetSize(266,40)
        b.bg=rect(b,0,0,266,40,C.light);b.stripe=rect(b,0,0,3,40,C.teal,"ARTWORK")
        b.name=label(b,"",11,4,246,17,12,C.ink);b.detail=label(b,"",11,23,246,14,10,C.muted);hover(b)
        b:SetScript("OnClick",function() if b.record and S.Book then V:HideTooltip();S.Book:Open(b.record.name,false) end end)
        self.listRows[i]=b
    end
    self.listEmpty=label(root,L("В этом разделе пока нет записей."),708,228,248,90,14,C.muted,true)
    self.listPrev=button(root,"<",702,565,28,function() V.page=math.max(1,V.page-1);V:RenderList() end)
    self.listNext=button(root,">",940,565,28,function() V.page=V.page+1;V:RenderList() end)
    self.listPager=label(root,"",740,572,188,20,11,C.muted);self.listPager:SetJustifyH("CENTER")
    self.clearCluster=button(root,L("Все точки карты"),702,603,266,function() V.cluster=nil;V.page=1;V:RenderList() end)
    rect(root,32,601,8,8,C.teal,"ARTWORK");label(root,L("Встречи"),46,598,121,18,11,C.muted)
    rect(root,177,601,8,8,C.rust,"ARTWORK");label(root,L("Подтверждённые смерти"),191,598,220,18,11,C.muted)
    self.pinCount=label(root,"",418,598,250,18,10,C.muted);self.pinCount:SetJustifyH("RIGHT")
    self.footer=label(root,L("Точки — твоё место при записи, а не точные позиции других игроков."),32,637,930,17,11,C.muted)
    self:Scale()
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
    self.mapID=mapID;self.cluster=nil;self.page=1;self:Render()
end
function V:CycleMap(delta)
    local maps=self.data and self.data.maps or {};if #maps==0 then return end
    local index=0;for i,m in ipairs(maps) do if m.id==self.mapID then index=i end end
    if index==0 and delta<0 then index=1 end
    self:SelectMap(maps[((index-1+delta)%#maps)+1].id)
end
function V:Refresh()
    if not self.frame or not S.MapHistory then return end
    self.data=S.MapHistory.Build({period=self.period,kind=self.kind});self.cluster=nil;self.page=1
    local exists=self.mapID==false
    for _,m in ipairs(self.data.maps) do if m.id==self.mapID then exists=true end end
    if not exists then self.mapID=self.data.maps[1] and self.data.maps[1].id or false end
    self:Render()
end
function V:PaintArt()
    for _,t in ipairs(self.tiles) do t:Hide() end
    for _,pin in ipairs(self.pins) do pin:Hide();pin.record=nil end
    local art,status=V.MapArt(self.mapID);self.artStatus=status
    local success=art~=nil
    if art then
        local scale=math.min(636/art.width,378/art.height);local w,h=art.width*scale,art.height*scale
        self.art:ClearAllPoints();self.art:SetPoint("TOPLEFT",self.canvas,"TOPLEFT",(636-w)/2,-(378-h)/2);self.art:SetSize(w,h)
        for i,tile in ipairs(art.tiles) do
            local t=self.tiles[i];if not t then t=self.art:CreateTexture(nil,"BACKGROUND");self.tiles[i]=t end
            local ok,accepted=pcall(t.SetTexture,t,tile.id)
            if not ok or accepted==false then success=false;self.artStatus="unavailable";break end
            t:ClearAllPoints();t:SetPoint("TOPLEFT",self.art,"TOPLEFT",tile.x*w,-tile.y*h);t:SetSize(tile.w*w,tile.h*h)
            t:SetTexCoord(0,tile.u,0,tile.v);t:Show()
        end
        if success then
            local clustered=S.MapHistory.Cluster(self.data.records,self.mapID,self.PINS);self.clustered=clustered
            for i,p in ipairs(clustered.pins) do
                if i>self.PINS then break end
                local b=self.pins[i]
                if not b then
                    b=CreateFrame("Button",nil,self.art);b:SetSize(23,23)
                    b.border=rect(b,0,0,23,23,C.light,"ARTWORK");b.fill=rect(b,2,2,19,19,C.teal,"ARTWORK")
                    b.label=label(b,"",1,4,21,16,10,C.light);b.label:SetJustifyH("CENTER");hover(b)
                    b:SetScript("OnClick",function() if b.record then V.cluster=b.record;V.page=1;V:RenderList() end end)
                    self.pins[i]=b
                end
                b.record=p;b:ClearAllPoints();b:SetPoint("CENTER",self.art,"TOPLEFT",p.x*w,-p.y*h)
                local c=p.kind=="death" and C.rust or p.kind=="mixed" and C.gold or C.teal;b.fill:SetColorTexture(c[1],c[2],c[3],1)
                b.label:SetText(p.count>99 and "99+" or p.count>1 and tostring(p.count) or p.kind=="death" and "!" or "+")
                b.tipTitle=tostring(p.count)..L(" событий в этой области")
                local lines={L("Нажми, чтобы посмотреть записи справа.")}
                if p.count>1 then lines[#lines+1]=L("Соседние записи объединены. Метка стоит на месте одной из них.") end
                for j=1,math.min(4,#p.records) do local r=p.records[j];lines[#lines+1]=r.name.." / "..eventLabel(r).." / "..dateText(r.at) end
                if #p.records>4 then lines[#lines+1]=L("И ещё: ")..(#p.records-4) end
                b.tipBody=table.concat(lines,"\n");b:Show()
            end
            self.pinCount:SetText(tostring(#clustered.pins)..L(" меток / ")..tostring(clustered.total)..L(" событий"))
        end
    end
    shown(self.art,success);shown(self.fallback,not success)
    if not success then
        self.clustered=nil;self.pinCount:SetText("")
        if self.data.total==0 then
            self.fallbackTitle:SetText(L("За этот период записей нет"));self.fallbackText:SetText(L("Попробуй другой период, тип событий или «Весь архив». Новые встречи появятся после наблюдения игроков."))
        elseif self.mapID==false and self.data.unlocated==0 then
            self.fallbackTitle:SetText(L("Координаты есть у всех записей"));self.fallbackText:SetText(L("Выбери карту стрелками над этой областью, чтобы увидеть сохранённые места и открыть досье."))
        elseif self.mapID==false then
            self.fallbackTitle:SetText(L("История без координат"));self.fallbackText:SetText(L("Старые записи остаются в списке справа. Их место на карте не восстанавливается по догадке. Новые точки появятся, когда клиент предоставит твою позицию."))
        else
            self.fallbackTitle:SetText(L("Изображение карты недоступно"));self.fallbackText:SetText(L("Клиент не предоставил поддерживаемое изображение этой карты. Все выбранные записи доступны справа; нажми имя, чтобы открыть досье."))
        end
    end
end
function V:RenderList()
    if not self.frame then return end
    local entries={}
    if self.cluster then entries=self.cluster.records
    else
        for _,r in ipairs(self.data.records) do
            if self.mapID==false and not S.MapHistory.Position(r) or self.mapID~=false and r.mapID==self.mapID then entries[#entries+1]=r end
        end
    end
    self.visibleRecords=entries
    local pages=math.max(1,math.ceil(#entries/self.ROWS));self.page=math.max(1,math.min(self.page,pages))
    self.listTitle:SetText(self.cluster and L("Выбранная область") or L("Записи этой карты"))
    if self.mapID==false then self.listTitle:SetText(L("Без координат")) end
    for i,b in ipairs(self.listRows) do
        local r=entries[(self.page-1)*self.ROWS+i];b.record=r;shown(b,r~=nil)
        if r then
            b.name:SetText(r.name);b.detail:SetText((r.kind=="death" and "! " or "+ ")..dateText(r.at))
            local c=r.kind=="death" and C.rust or C.teal;b.stripe:SetColorTexture(c[1],c[2],c[3],1)
            b.tipTitle=r.name;b.tipBody=eventDetail(r).."\n"..L("Нажми, чтобы открыть досье.")
        end
    end
    shown(self.listEmpty,#entries==0);self.listPager:SetText(self.page.." / "..pages.." · "..#entries)
    self.listPrev:SetAlpha(self.page>1 and 1 or 0.4);self.listNext:SetAlpha(self.page<pages and 1 or 0.4)
    shown(self.clearCluster,self.cluster~=nil)
end
function V:Render()
    if not self.frame or not self.data then return end
    self:HideTooltip()
    for key,b in pairs(self.periodButtons) do selectButton(b,key==self.period) end
    for key,b in pairs(self.kindButtons) do selectButton(b,key==self.kind) end
    local title=L("Без координат")
    for _,m in ipairs(self.data.maps) do if m.id==self.mapID then title=m.name or (L("Карта ")..m.id) end end
    self.mapTitle:SetText(title)
    if not self.data.now and self.period~="all" then self.mapCount:SetText(L("Время недоступно: выбери весь архив."))
    else self.mapCount:SetText(L("В периоде: ")..self.data.total..L(" событий · с координатами: ")..self.data.located) end
    self.unknown.label:SetText(L("Без координат").." · "..self.data.unlocated);selectButton(self.unknown,self.mapID==false)
    local mapsAvailable=#self.data.maps>0;self.mapPrev:SetAlpha(mapsAvailable and 1 or 0.4);self.mapNext:SetAlpha(mapsAvailable and 1 or 0.4)
    self:PaintArt();self:RenderList()
end
function V:Open()
    if not S.MapHistory then return false end
    self:Build();self:Scale();self:Refresh();self.frame:Show();return true
end
function V:Close() if self.frame then self.frame:Hide() end end
V.Hide=V.Close
function V:Toggle() if self.frame and self.frame:IsShown() then self:Close() else self:Open() end end
function V:Status()
    return {art=self.artStatus or "not_opened",pins=self.clustered and #self.clustered.pins or 0,
        records=self.data and self.data.total or 0,unlocated=self.data and self.data.unlocated or 0}
end
