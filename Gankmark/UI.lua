local addonName, S = ...
local L=S.L or function(text) return text end
local UI={rows={},page=1,preview=false,TOP=64,BOTTOM=32,ROW=52,COMPACT_ROW=42}
S.UI=UI
local white="Interface\\Buttons\\WHITE8X8"
-- A field instrument: dark leather, aged brass and legible class-coloured ink.
-- Materials are drawn locally; no external artwork or client-version texture paths.
UI.palette={ink={0.92,0.87,0.75},muted={0.68,0.63,0.51},brass={0.64,0.49,0.26},leather={0.105,0.077,0.048}}
local badge={WARRIOR="ВО",ROGUE="РЗ",MAGE="МА",WARLOCK="ЧК",PRIEST="ЖР",DRUID="ДР",HUNTER="ОХ",SHAMAN="ША",PALADIN="ПЛ"}
local function text(parent,size,x,y,color)
    local f=parent:CreateFontString(nil,"OVERLAY"); S.Font(f,size)
    f:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y); f:SetJustifyH("LEFT"); f:SetWordWrap(false)
    f:SetTextColor(unpack(color or UI.palette.ink)); return f
end
local function stroke(parent,x,y,width,height,color)
    local t=parent:CreateTexture(nil,"ARTWORK");t:SetSize(width,height)
    t:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y);t:SetColorTexture(unpack(color));return t
end
local function right(parent,size,x,y,width)
    local f=text(parent,size,0,y); f:ClearAllPoints(); f:SetPoint("TOPRIGHT",parent,"TOPRIGHT",x,y)
    f:SetWidth(width); f:SetJustifyH("RIGHT"); return f
end
local function control(parent,caption,x,width,tip,action)
    local b=CreateFrame("Button",nil,parent); b:SetSize(width,24); b:SetPoint("TOPRIGHT",parent,"TOPRIGHT",x,-9)
    local bg=b:CreateTexture(nil,"BACKGROUND"); bg:SetAllPoints(b); bg:SetColorTexture(0.16,0.125,0.078,1)
    local f=text(b,11,0,0); f:ClearAllPoints(); f:SetPoint("CENTER",b,"CENTER",0,0); f:SetText(caption)
    b.surface=bg;b.label=f
    b:SetScript("OnClick",action)
    b:SetScript("OnEnter",function() bg:SetColorTexture(0.25,0.19,0.105,1); GameTooltip:SetOwner(b,"ANCHOR_TOP"); GameTooltip:SetText(tip); GameTooltip:Show() end)
    b:SetScript("OnLeave",function() bg:SetColorTexture(0.16,0.125,0.078,1); if GameTooltip:GetOwner()==b then GameTooltip:Hide() end end)
    return b,f
end
function UI:BlockAll() for _,row in ipairs(self.rows) do row.shield:Show() end end
function UI:DegradeObservation()
    -- Existing unprotected shields prevent clicks without rewriting any
    -- secure attributes or retained model/history records during an error.
    self.observationUnavailable=true
    self:BlockAll();self:HideTooltip()
    self.fullRecords={};self.frozen=nil;self.skipFreeze=true
    self.liveCount,self.staleCount,self.backgroundThreatCount=0,0,0
    self.collapseTotal,self.collapseDemo=0,false
    self.threatChoice=nil;self.hiddenThreatCount=0
    for i,row in ipairs(self.rows) do
        row.record=nil;row.ready=false
        row.name:SetText(i==1 and L("Обновление недоступно") or "")
        row.info:SetText("");row.range:SetText("");row.state:SetText("");row.compactState:SetText("")
        row.hpText:SetText("");row.percent:SetText("");row.bar:SetAlpha(0)
        row.icon:SetAlpha(0);row.iconPlate:SetAlpha(0);row.classFallback:SetAlpha(0);row.rail:SetAlpha(0)
    end
    for _,button in ipairs({self.threat,self.threatFiltered}) do
        button:Hide();button.threatIdentity=nil
        if GameTooltip:GetOwner()==button then GameTooltip:Hide() end
    end
    if self.subtitle then self.subtitle:SetText(L("Обновление недоступно")) end
    if self.rangeHeader then self.rangeHeader:Hide() end
    if self.footer then
        self.footer:SetTextColor(unpack(UI.palette.muted))
        self.footer:SetText(L("Повтор автоматически / Меню > Диагностика"))
    end
end
function UI:PageSize() return S.Combat() and self.driverReady and S.db.combatRows or S.db.rows end
function UI:ViewRecords(records)
    local shown={}
    if S.db.background then
        for _,record in ipairs(records) do if S.Features.IsDanger(record) then shown[#shown+1]=record end end
        return shown
    end
    -- Snapshots stay in the model for the full retention period. During combat
    -- they belong to memory, not the live roster or its expansion decision.
    if S.Combat() then
        for _,record in ipairs(records) do if record.active then shown[#shown+1]=record end end
    else shown=records end
    return S.Features.Filter(shown)
end
-- Resolve explicit navigation against the same fresh scan used to paint it.
-- Scrolling past either end must never release the identity under the pointer.
function UI:Page(delta)
    self:HideTooltip()
    self.navigation={delta=delta}
    S.Refresh()
    self.navigation=nil
end
local function identity(r)
    return {id=r.id,name=r.name,guid=S.Text(r.guid)}
end
local function matches(pin,r)
    if not pin or not r or pin.id~=r.id or pin.name~=r.name then return false end
    local guid=S.Text(r.guid)
    if pin.guid and guid and pin.guid~=guid then return false end
    pin.guid=pin.guid or guid
    return true
end
local function threatPriority(r)
    if not r or not r.active or r.demo or not S.ValidName(r.name) then return 0 end
    return r.targetsMe and 3 or (S.Features.IsKnownKiller and S.Features.IsKnownKiller(r) and 2 or (S.Features.IsWatched(r) and 1 or 0))
end
local function threatReason(priority)
    if priority==3 then return L("Выбрал тебя целью") end
    if priority==2 then return L("Раньше убивал тебя") end
    return L("В чёрном списке")
end
local function threatTint(priority)
    if priority==3 then return 1,0.52,0.38 end
    if priority==2 then return 1,0.73,0.39 end
    return 0.96,0.86,0.57
end
function UI:ThreatTooltip(button)
    if not button or not self.threatChoice then return end
    button.threatIdentity=button.threatIdentity or identity(self.threatChoice)
    local choice=button.threatIdentity
    GameTooltip:SetOwner(button,"ANCHOR_TOP")
    GameTooltip:SetText(L("Вне показанных строк: ")..(self.hiddenThreatCount or 0),1,0.72,0.38)
    local current
    for _,r in ipairs(self.fullRecords or {}) do
        if matches(choice,r) then current=r;break end
    end
    local priority=threatPriority(current)
    if priority>0 then
        GameTooltip:AddLine(L("Показать в списке: ")..choice.name,1,0.9,0.7,true)
        GameTooltip:AddLine(threatReason(priority),1,0.65,0.35,true)
        if priority==2 then GameTooltip:AddLine(L("Это напоминание из истории, не подтверждение новой атаки."),0.8,0.77,0.68,true) end
        GameTooltip:AddLine(L("Переход на страницу игрока. Цель не меняется."),0.8,0.77,0.68,true)
        if not S.db.background and S.db.filter~="" then GameTooltip:AddLine(L("Поиск будет очищен, если он скрывает этого игрока."),0.8,0.77,0.68,true) end
    else
        GameTooltip:AddLine(choice.name,0.8,0.77,0.68,true)
        GameTooltip:AddLine(L("Актуальной угрозы по этому имени больше нет."),0.8,0.77,0.68,true)
        GameTooltip:AddLine(L("Переход недоступен. Уведи курсор, чтобы увидеть следующую угрозу."),0.8,0.77,0.68,true)
    end
    GameTooltip:Show()
end
function UI:JumpToThreat(choice)
    choice=choice or self.threatChoice
    if not choice then return false end
    local request={threat=identity(choice)}
    self.navigation=request
    S.Refresh()
    self.navigation=nil
    return request.shown==true and not self.observationUnavailable
end
local function locateThreat(records,choice)
    for index,r in ipairs(records) do
        if matches(choice,r) and threatPriority(r)>0 then return index end
    end
end
function UI:UpdateThreatControl(records,demo,filtered)
    local displayed={}
    for i=1,self:PageSize() do
        local row=self.rows[i]
        if row and row.record and row.holder:IsShown() then displayed[row.record.id]=true end
    end
    local count,best,priority=0,nil,0
    if not demo and S.db.enabled and not S.Context.quiet then
        for _,r in ipairs(records) do
            local rank=threatPriority(r)
            if rank>0 and not displayed[r.id] then
                count=count+1
                if rank>priority then best=r;priority=rank end
            end
        end
    end
    self.hiddenThreatCount=count;self.threatChoice=best and identity(best) or nil
    local visible=count>0 and (filtered and self.threatFiltered or self.threat) or nil
    for _,button in ipairs({self.threat,self.threatFiltered}) do
        button.label:SetText(L("Угроза: ")..count)
        if button==visible then button:Show()
        else
            button:Hide();button.threatIdentity=nil
            if GameTooltip:GetOwner()==button then GameTooltip:Hide() end
        end
    end
    self.subtitle:SetWidth(S.db.width-(filtered and visible and 194 or 110))
    if filtered or visible then self.rangeHeader:Hide() else self.rangeHeader:Show() end
    if not visible then return end
    if GameTooltip:GetOwner()==visible then self:ThreatTooltip(visible) end
    -- The footer and the shortcut must refer to the same person. A pinned
    -- tooltip can lag behind a priority change or an expired observation.
    local pin=visible.threatIdentity
    if pin and not matches(pin,best) then
        local index=locateThreat(records,pin)
        best=index and records[index] or nil
        priority=threatPriority(best)
    end
    visible.label:SetTextColor(threatTint(priority))
    if best and not displayed[best.id] then return best.name,priority end
end
-- Only the slot under the pointer is pinned. The shield and the secure button
-- share its bounds, even if an observation changes state or tooltips are off.
function UI:HoldRows()
    for i=1,self:PageSize() do
        local row=self.rows[i]
        if row.holder:IsVisible() and (row.hit:IsMouseOver() or row.shield:IsMouseOver()) then
            if not self.frozen or self.frozen.slot~=i then
                local r=row.record
                self.frozen=r and identity(r) or {}
                self.frozen.slot=i
            end
            return
        end
    end
    self.frozen=nil
end
local function pinnedPage(records,offset,capacity,pin)
    -- If the identity expired, reserve an inert hole until the pointer leaves.
    -- A row that sorted onto a different page can still be read in its old slot.
    local page,nextSlot={},1
    local last=math.min(offset+capacity,#records)
    for i,r in ipairs(records) do
        if matches(pin,r) then
            page[pin.slot]=r
        elseif i>offset and i<=last then
            if nextSlot==pin.slot then nextSlot=nextSlot+1 end
            if nextSlot<=capacity then page[nextSlot]=r;nextSlot=nextSlot+1 end
        end
    end
    return page,math.max(pin.slot,nextSlot-1)
end
function UI:HideTooltip(owner)
    local hover=self.hoverTooltip
    if not hover or (owner and owner~=hover.owner) then return end
    self.hoverTooltip=nil
    if GameTooltip:GetOwner()==hover.owner then GameTooltip:Hide() end
end
function UI:PositionTooltip()
    -- Compare screen coordinates in pixels: the window and tooltip may have different scales.
    local root,tip=self.root,GameTooltip
    local rs,ts,ps=root:GetEffectiveScale(),tip:GetEffectiveScale(),UIParent:GetEffectiveScale()
    local left,right,top,bottom=root:GetLeft(),root:GetRight(),root:GetTop(),root:GetBottom()
    tip:ClearAllPoints()
    if not left or not right or not top or not bottom then
        tip:SetPoint("TOPLEFT",root,"TOPRIGHT",8,0); return
    end
    local width,height=tip:GetWidth()*ts,tip:GetHeight()*ts
    local screenWidth,screenHeight=UIParent:GetWidth()*ps,UIParent:GetHeight()*ps
    local roomRight,roomLeft=screenWidth-right*rs,left*rs
    local gap=8*ts
    if roomRight>=width+gap then tip:SetPoint("TOPLEFT",root,"TOPRIGHT",8,0)
    elseif roomLeft>=width+gap then tip:SetPoint("TOPRIGHT",root,"TOPLEFT",-8,0)
    elseif bottom*rs>=height+gap then tip:SetPoint("TOPLEFT",root,"BOTTOMLEFT",0,-8)
    elseif screenHeight-top*rs>=height+gap then tip:SetPoint("BOTTOMLEFT",root,"TOPLEFT",0,8)
    elseif roomRight>=roomLeft then tip:SetPoint("TOPLEFT",root,"TOPRIGHT",8,0)
    else tip:SetPoint("TOPRIGHT",root,"TOPLEFT",-8,0) end
end
function UI:DrawTooltip(row)
    local r=row.record
    local expanded=S.Read(IsShiftKeyDown)==true
    GameTooltip:SetText(r.name or L("Имя недоступно"),1,0.86,0.55)
    GameTooltip:AddLine(((S.ClassName and S.ClassName(r.class,r.className)) or r.className or L("Класс неизвестен")).." / "..(r.level and r.level>0 and r.level or "??")..L(" ур."),1,1,1)
    if expanded and r.guild then GameTooltip:AddLine(r.guild,0.74,0.67,0.49) end
    local source=L(S.Detection.sourceLabels[r.source] or "Демонстрация")
    if expanded then GameTooltip:AddLine((r.active and L("Источник: ") or L("Был источник: "))..source,0.65,0.65,0.60) end
    local distance=S.Range.Text(r)
    if distance=="-" then distance=L("неизвестна")
    elseif not distance:find(L("ярд"),1,true) then distance=distance..L(" ярд") end
    GameTooltip:AddLine((r.active and L("Дистанция: ") or L("Последняя дистанция: "))..distance,0.75,0.72,0.64)
    if not r.active then
        local age=math.max(0,math.floor(S.Now()-(r.lostAt or S.Now())))
        GameTooltip:AddLine(L("Нет данных ")..age..L(" с / удаление через ")..math.ceil(r.remaining or S.defaults.retention)..L(" с"),0.8,0.68,0.45)
        GameTooltip:AddLine(L("HP и расстояние сохранены ранее"),0.65,0.62,0.54)
        GameTooltip:AddLine(L("Игрок может быть ещё на экране"),0.65,0.62,0.54)
    else
        if r.targetsMe then GameTooltip:AddLine(L("Выбрал тебя целью"),1,0.35,0.2) end
        if expanded and (not r.sources or not r.sources.plate) then
            GameTooltip:AddLine(L("Пластина недоступна"),0.85,0.7,0.45)
        end
        GameTooltip:AddLine(row.ready and L("ЛКМ: выбрать целью") or L("Выбор цели пока недоступен"),0.9,0.8,0.5)
    end
    local killer=expanded and S.Features.KnownKillerContext and S.Features.KnownKillerContext(r)
    if killer then GameTooltip:AddLine(killer.text,1,0.70,0.42,true) end
    local watched=S.Features.IsWatched(r)
    if watched then
        -- Classification summaries are optional and must remain public text;
        -- never format an unavailable/secret value into a personal tooltip.
        local reason=S.Blacklist and S.Text(S.Read(S.Blacklist.Summary,r.name))
        reason=reason and S.CleanText(reason,240)
        GameTooltip:AddLine(L("Чёрный список: ")..(reason and reason~="" and reason or L("ручная отметка")),1,0.5,0.3,true)
    end
    local dossier=r.demo and r or (r.name and S.Memory and S.Memory.Get(r.name))
    local relations=not r.demo and S.Features.RelationContext(r.name) or {tags={}}
    if #relations.tags>0 then
        local manual,history={},{}
        for _,tag in ipairs(relations.tags) do
            if tag.source=="manual" then manual[#manual+1]=tag.label
            elseif tag.key~="seen" and tag.key~="familiar" and not (killer and tag.key=="killed") then history[#history+1]=tag.label end
        end
        if #manual>0 then GameTooltip:AddLine(L("Твои метки: ")..table.concat(manual," / "),0.82,0.78,0.65,true) end
        if expanded and #history>0 then GameTooltip:AddLine(L("В истории: ")..table.concat(history," / "),0.82,0.78,0.65,true) end
    end
    if expanded and dossier and (dossier.encounters or 0)>0 then
        GameTooltip:AddLine(L("Записано встреч: ")..dossier.encounters,0.86,0.77,0.55)
    end
    local function excerpt(value,limit)
        local full=S.CleanText(S.Text(value) or "",12000)
        local short=S.CleanText(full,limit)
        return short..(#short<#full and "..." or "")
    end
    local note=r.name and S.db.notes[r.name]
    if note then GameTooltip:AddLine(L("Заметка: ")..excerpt(note,expanded and 240 or 110),0.85,0.81,0.65,true) end
    if expanded and not r.demo and r.name and S.Memory and S.Memory.Recollections then
        local entries=S.Memory.Recollections(r.name)
        local entry=entries and entries[1]
        if entry and entry.text~=note then
            GameTooltip:AddLine(L("Твоя запись / ")..S.Memory.Age(entry.at)..": "..excerpt(entry.text,200),0.82,0.78,0.64,true)
        end
    end
    if expanded and r.active and r.motion then GameTooltip:AddLine(r.motion=="in" and L("Расстояние уменьшается") or L("Расстояние увеличивается"),0.75,0.71,0.59) end
    if not r.demo and expanded then
        GameTooltip:AddLine((watched and L("ПКМ: снять метку") or L("ПКМ: опасный"))..L(" / Shift+ПКМ: заметка"),0.72,0.68,0.57)
        if S.Book then GameTooltip:AddLine(L("Alt+ПКМ: полное досье, записи и основания меток"),0.85,0.77,0.59) end
        if S.People then GameTooltip:AddLine(L("Ctrl+ПКМ: уведомления и действия с игроком"),0.85,0.77,0.59) end
    end
    if not expanded then
        if S.Features.IsKnownKiller and S.Features.IsKnownKiller(r) then
            GameTooltip:AddLine(L("Раньше убивал тебя"),1,0.65,0.35)
            GameTooltip:AddLine(L("Это история, не новая атака."),0.82,0.77,0.66,true)
        end
        if not r.demo then GameTooltip:AddLine(L("Alt+ПКМ: досье / Ctrl+ПКМ: действия"),0.85,0.77,0.59) end
        GameTooltip:AddLine(L("Зажми Shift для подробностей"),0.72,0.68,0.57)
    end
    GameTooltip:Show()
    self:PositionTooltip()
end
function UI:Tooltip(row,owner)
    self:HideTooltip()
    if self.observationUnavailable or not row.record or not S.db.enabled or not S.db.tooltips or S.Context.quiet then return end
    owner=owner or row.hit
    self.hoverTooltip=identity(row.record)
    self.hoverTooltip.row,self.hoverTooltip.owner=row,owner
    GameTooltip:SetOwner(owner,"ANCHOR_NONE"); GameTooltip:SetClampedToScreen(true)
    self:DrawTooltip(row)
end
function UI:RefreshTooltip()
    local hover=self.hoverTooltip; if not hover then return end
    -- A spell/item or another addon may have acquired the shared tooltip since OnEnter.
    if GameTooltip:GetOwner()~=hover.owner then self.hoverTooltip=nil; return end
    local r=hover.row.record
    if not S.db.enabled or not S.db.tooltips or S.Context.quiet or not matches(hover,r) or not hover.owner:IsVisible()
        or not hover.owner:IsMouseOver() or not GameTooltip:IsShown() then
        self:HideTooltip(); return
    end
    self:DrawTooltip(hover.row)
end
function UI:ClassIcon(row,class,active)
    if row.iconClass~=class or not row.iconInitialized then
        row.iconClass=class; row.iconInitialized=true; row.nativeIcon=false
        local atlas=class and "classicon-"..class:lower()
        local info=atlas and C_Texture and S.Read(C_Texture.GetAtlasInfo,atlas)
        if type(info)=="table" and type(row.icon.SetAtlas)=="function" then
            row.icon:SetTexCoord(0,1,0,1)
            row.nativeIcon=pcall(row.icon.SetAtlas,row.icon,atlas,false)
        end
        row.classFallback:SetText(L(badge[class] or "?"))
    end
    row.icon:SetAlpha(row.nativeIcon and (active and 1 or 0.38) or 0)
    row.classFallback:SetAlpha(row.nativeIcon and 0 or (active and 1 or 0.45))
    if row.icon.SetDesaturated then row.icon:SetDesaturated(not active) end
end
-- Reserve every prepared combat slot through the game's secure state driver.
-- Insecure code only auto-fits the window outside combat. Target transport stays unchanged.
UI.CombatLayoutSnippet=[[
    if newstate == "yes" then
        local window=self:GetFrameRef("window")
        window:SetHeight(self:GetAttribute("combatheight"))
        local count=self:GetAttribute("capacity")
        local height=self:GetAttribute("rowheight")
        local top=self:GetAttribute("top")
        for i=1,8 do
            local holder=self:GetFrameRef("holder"..i)
            local hit=self:GetFrameRef("hit"..i)
            if i<=count then
                holder:ClearAllPoints()
                holder:SetPoint("TOPLEFT",window,"TOPLEFT",8,-(top+(i-1)*height))
                holder:SetHeight(height-4)
                holder:Show();hit:Show()
            else holder:Hide();hit:Hide() end
        end
    end
]]
-- The roster owns secure targeting buttons. Resizing/hiding that tree from Lua
-- during combat is forbidden. A private tooltip geometry channel can move the
-- entire tree (including hit regions) beyond the screen, leaving an independent
-- 36px status bar. This is client-dependent, like CombatClick, and is verified
-- by actual frame bounds. Never substitute alpha=0 for removal of hit regions.
function UI:CollapsePadding(value)
    self.collapseMutation=true
    local ok,err=pcall(self.collapseBridge.SetPadding,self.collapseBridge,0,value)
    self.collapseMutation=nil
    return ok and not self.collapseDenied,err
end
function UI:CollapseAnchor()
    local px,py=UIParent:GetCenter()
    local ratio=UIParent:GetEffectiveScale()/self.root:GetEffectiveScale()
    return px*ratio+(self.collapseAnchorX or S.db.x),py*ratio+(self.collapseAnchorY or S.db.y)
end
function UI:ExpansionOffset()
    local _,top=self:CollapseAnchor()
    -- Grow upwards near the bottom. The chosen strip position stays unchanged.
    return math.max(0,(self.collapseDisabled and self.maximumHeight or self.root:GetHeight())-top)
end
function UI:CollapseBounds(parked)
    local root,bar=self.root,self.collapseBar
    local top=S.Number(S.Read(root.GetTop,root))
    local left=S.Number(S.Read(root.GetLeft,root))
    local bottom=S.Number(S.Read(root.GetBottom,root))
    local scale=S.Number(S.Read(root.GetEffectiveScale,root))
    local screen=S.Number(S.Read(UIParent.GetHeight,UIParent))
    local parentScale=S.Number(S.Read(UIParent.GetEffectiveScale,UIParent))
    if not top or not left or not bottom or not scale or not screen or not parentScale then return false end
    if parked then
        return bottom*scale>screen*parentScale+64
    end
    local bl,bt=self:CollapseAnchor()
    return math.abs(top-bt-(self.collapseOffset or 0))<1 and math.abs(left-bl)<1
end
function UI:BuildCollapse()
    local bar=CreateFrame("Frame",addonName.."Collapsed",UIParent,"BackdropTemplate")
    self.collapseBar=bar
    bar:SetFrameStrata("MEDIUM");bar:SetHeight(36);bar:SetClampedToScreen(true);bar:SetMovable(true)
    bar:SetBackdrop({bgFile=white,edgeFile=white,edgeSize=1})
    bar:SetBackdropColor(0.075,0.056,0.033,0.95);bar:SetBackdropBorderColor(0.44,0.34,0.19,1)
    local grip=CreateFrame("Frame",nil,bar);grip:SetPoint("TOPLEFT",bar,"TOPLEFT",0,0);grip:SetPoint("TOPRIGHT",bar,"TOPRIGHT",-205,0);grip:SetHeight(36);grip:EnableMouse(true);grip:RegisterForDrag("LeftButton")
    grip:SetScript("OnDragStart",function()
        if not S.Combat() and not S.db.locked then bar:StartMoving();UI.dragging=true;UI.dragFrame=bar end
    end)
    grip:SetScript("OnDragStop",function() UI:StopDrag() end)
    self.collapseTitle=text(bar,11,12,-12,{0.92,0.82,0.59});self.collapseTitle:SetText("GANKMARK")
    self.collapseLabel=text(bar,10,0,-13,{0.74,0.68,0.55})
    self.collapseSound,self.collapseSoundLabel=control(bar,L("Звук"),-150,45,L("Звук тревог. Наблюдение продолжается."),function() S.Command(S.db.profile=="silent" and "settings" or "sound") end)
    -- Use the rendered brand width, not the old SENTRY character allocation.
    -- Two anchors reserve a gap at both ends as the window width changes.
    self.collapseLabel:ClearAllPoints()
    self.collapseLabel:SetPoint("TOPLEFT",self.collapseTitle,"TOPRIGHT",10,-1)
    self.collapseLabel:SetPoint("TOPRIGHT",self.collapseSound,"TOPLEFT",-10,-4)
    control(bar,L("Журнал"),-90,55,L("Полевой журнал: люди, заметки и встречи"),function() S.Command("journal") end)
    control(bar,L("Меню"),-37,48,L("Настройки наблюдения"),function() S.Command("settings") end)
    self.collapseBackground=control(bar,"–",-10,22,L("Свернуть к миникарте: в фоне остаются опасности. ЛКМ по значку — вернуть список."),function() S.Command("minimize") end)
    bar:Hide()
    local ok=pcall(function()
        local tip=CreateFrame("GameTooltip",addonName.."CollapseBridge",UIParent,"GameTooltipTemplate")
        self.collapseBridge=tip
        tip:SetClampedToScreen(false);tip:SetOwner(UIParent,"ANCHOR_NONE");tip:SetText(".")
        tip:SetPoint("BOTTOMLEFT",UIParent,"CENTER",0,0);tip:Show();tip:SetAlpha(0);tip:EnableMouse(false)
        assert(type(tip.SetPadding)=="function" and self:CollapsePadding(0))
    end)
    self.collapseReady=ok
    self.collapseDisabled=not ok
end
function UI:PlaceFallback()
    if S.Combat() then return end
    self.collapseOffset=self:ExpansionOffset()
    local root=self.root
    root:ClearAllPoints();root:SetPoint("TOPLEFT",UIParent,"CENTER",self.collapseAnchorX,self.collapseAnchorY+self.collapseOffset)
    root:SetClampedToScreen(true)
    self.collapseParked=false;self.collapseRecoveryPending=false
    self.fallbackPlaced=true
end
function UI:LayoutCollapse()
    if not self.collapseBar or S.Combat() then return end
    local db,bar,root=S.db,self.collapseBar,self.root
    -- Offsets are in this frame's UI units; parent scale is already inherited.
    -- Clamp only the visible 36px strip, never reserve imaginary rows below it.
    local ratio=UIParent:GetEffectiveScale()/root:GetEffectiveScale()
    local sw,sh=UIParent:GetWidth()*ratio,UIParent:GetHeight()*ratio
    db.x=math.max(-sw/2,math.min(sw/2-db.width,db.x))
    db.y=math.max(-sh/2+36,math.min(sh/2,db.y))
    self.collapseAnchorX,self.collapseAnchorY=db.x,db.y
    self.fallbackPlaced=false
    self.collapseOffset=0
    bar:SetScale(self.appliedScale);bar:SetWidth(db.width);bar:ClearAllPoints();bar:SetPoint("TOPLEFT",UIParent,"CENTER",db.x,db.y)
    root:ClearAllPoints();root:SetPoint("TOPLEFT",UIParent,"CENTER",db.x,db.y)
    root:SetClampedToScreen(false)
    self.collapseParked=false;self.collapseRecoveryPending=false
    if not self.collapseDisabled then
        local tip=self.collapseBridge
        tip:SetScale(self.appliedScale);tip:ClearAllPoints();tip:SetPoint("BOTTOMLEFT",UIParent,"CENTER",db.x,db.y)
        self.collapseDenied=nil
        local ok=self:CollapsePadding(0)
        local height=S.Number(S.Read(tip.GetHeight,tip))
        if ok and height and height>0 then
            self.collapseBase=height
            self.collapseDistance=math.max(10000,sh+2000)
            root:ClearAllPoints();root:SetPoint("TOPLEFT",tip,"TOPLEFT",0,-height)
            self.collapseReady=self:CollapseBounds(false)
        else self.collapseReady=false end
        if not self.collapseReady then
            self.collapseDisabled=true
        end
    end
    if not self.collapseReady then self:PlaceFallback() end
    self:UpdateCollapse(self.collapseTotal or 0,self.collapseDemo)
end
function UI:UpdateCollapse(total,demo)
    if not self.collapseBar then return end
    self.collapseTotal,self.collapseDemo=total or 0,demo
    local visible=S.db.enabled and not S.Context.quiet
    local present=S.Combat() and (self.liveCount or 0) or (total or 0)
    local empty=present==0 and not demo
    self.backgroundHidden=S.db.background and not demo and (self.backgroundThreatCount or 0)==0 or false
    local park=empty or not visible or self.backgroundHidden
    if self.dragging then return end
    self.collapseOffset=self:ExpansionOffset()
    if self.collapseReady then
        if self.collapseParked~=park or not self:CollapseBounds(park) then
            self:HideTooltip();self.frozen=nil;self:BlockAll()
            local ok,err=self:CollapsePadding(park and self.collapseDistance or self.collapseOffset)
            if ok and self:CollapseBounds(park) then
                self.collapseParked=park
            else
                self.collapseReady=false;self.collapseDisabled=true
                self.collapseFailure=tostring(err or L("клиент не подтвердил положение окна"))
                -- A failed park normally leaves the original visible window.
                -- Only try rollback if it actually moved. No repeated probes.
                if not self:CollapseBounds(false) and not self.collapseDenied then self:CollapsePadding(self.collapseOffset) end
                self.collapseParked=self:CollapseBounds(true)
                self.collapseRecoveryPending=not self:CollapseBounds(false)
                if not self.collapseWarned then
                    self.collapseWarned=true
                    S.Print(L("Автосворачивание недоступно в этом клиенте. Окно восстановится после боя; /gankmark diagnose."))
                end
            end
        end
    end
    if self.collapseDisabled and not self.fallbackPlaced and not S.Combat() then self:PlaceFallback() end
    -- Unsupported clients retain the original visible roster. Hiding it while
    -- empty out of combat would prevent new arrivals from expanding in combat.
    self.collapsed=empty and self.collapseParked or false
    self.visibilityDeferred=visible and S.Combat() and not self.root:IsShown() and not self.backgroundHidden
    if visible and (self.observationUnavailable or self.visibilityDeferred or self.collapseRecoveryPending or (self.collapsed and not self.backgroundHidden)) then
        self.collapseLabel:SetText(self.observationUnavailable and L("Сбой / Меню") or self.visibilityDeferred and L("После боя") or self.collapseRecoveryPending and (L("Игроков: ")..(self.liveCount or 0))
            or (S.Combat() and (self.staleCount or 0)>0 and (L("Память: ")..self.staleCount) or L("Нет игроков")))
        self.collapseSoundLabel:SetText(S.db.sound and S.db.profile~="silent" and not S.Context:Muted() and L("Звук") or L("Тихо"))
        self.collapseBar:Show()
    else self.collapseBar:Hide() end
end

function UI:Build()
    if self.root or S.Combat() then return end
    local root=CreateFrame("Frame",addonName.."Window",UIParent,"BackdropTemplate"); self.root=root
    root:SetFrameStrata("MEDIUM"); root:SetClampedToScreen(true); root:SetMovable(true)
    root:SetBackdrop({bgFile=white,edgeFile=white,edgeSize=1}); root:SetBackdropBorderColor(0.44,0.34,0.19,1)
    self.header=root:CreateTexture(nil,"BACKGROUND");self.header:SetPoint("TOPLEFT",root,"TOPLEFT",1,-1);self.header:SetPoint("TOPRIGHT",root,"TOPRIGHT",-1,-1);self.header:SetHeight(35);self.header:SetColorTexture(0.105,0.077,0.048,1)
    self.headerArea=CreateFrame("Frame",nil,root)
    self.headerArea:SetPoint("TOPLEFT",root,"TOPLEFT",0,0);self.headerArea:SetPoint("TOPRIGHT",root,"TOPRIGHT",0,0);self.headerArea:SetHeight(self.TOP)
    self.headerArea:EnableMouse(false)
    local accent=root:CreateTexture(nil,"ARTWORK"); accent:SetPoint("TOPLEFT",root,"TOPLEFT",1,-1); accent:SetPoint("TOPRIGHT",root,"TOPRIGHT",-1,-1); accent:SetHeight(1); accent:SetColorTexture(0.64,0.49,0.26,1)
    self.accent=accent
    self.headerRule=root:CreateTexture(nil,"ARTWORK");self.headerRule:SetPoint("TOPLEFT",root,"TOPLEFT",10,-36);self.headerRule:SetPoint("TOPRIGHT",root,"TOPRIGHT",-10,-36);self.headerRule:SetHeight(1);self.headerRule:SetColorTexture(0.43,0.33,0.18,0.6)
    self.footerRule=root:CreateTexture(nil,"ARTWORK");self.footerRule:SetPoint("BOTTOMLEFT",root,"BOTTOMLEFT",10,31);self.footerRule:SetPoint("BOTTOMRIGHT",root,"BOTTOMRIGHT",-10,31);self.footerRule:SetHeight(1);self.footerRule:SetColorTexture(0.43,0.33,0.18,0.45)
    self.emblem={stroke(root,20,-10,1,18,{0.76,0.61,0.35,1}),stroke(root,14,-18,13,1,{0.76,0.61,0.35,1}),stroke(root,18,-16,5,5,{0.76,0.61,0.35,1}),stroke(root,19,-17,3,3,{0.12,0.08,0.04,1})}
    local grip=CreateFrame("Frame",nil,root); grip:SetPoint("TOPLEFT",root,"TOPLEFT",0,0); grip:SetPoint("TOPRIGHT",root,"TOPRIGHT",-205,0); grip:SetHeight(34); grip:EnableMouse(true); grip:RegisterForDrag("LeftButton")
    grip:SetScript("OnDragStart",function() if not S.Combat() and not S.db.locked then root:SetClampedToScreen(true);root:StartMoving(); UI.dragging=true; UI.dragFrame=root end end)
    grip:SetScript("OnDragStop",function() UI:StopDrag() end)
    self.title=text(root,13,34,-12,{0.92,0.82,0.59}); self.title:SetText("GANKMARK")
    self.version=text(root,9,112,-16,{0.63,0.53,0.36}); self.version:SetText(S.VERSION);self.version:ClearAllPoints();self.version:SetPoint("LEFT",self.title,"RIGHT",6,-2)
    self.subtitle=text(root,11,12,-44,{0.74,0.68,0.55})
    self.rangeHeader=right(root,10,-16,-44,75); self.rangeHeader:SetText(L("ДИСТАНЦИЯ"))
    -- A list filter must never hide the way back to the complete roster.
    -- Create this unprotected control before combat; it never touches row geometry.
    self.clearFilter=control(root,L("Сбросить"),-10,78,L("Очистить поиск и показать всех доступных противников"),function()
        if GameTooltip:GetOwner()==UI.clearFilter then GameTooltip:Hide() end
        S.Features.SetFilter("")
    end)
    self.clearFilter:ClearAllPoints();self.clearFilter:SetPoint("TOPRIGHT",root,"TOPRIGHT",-10,-39);self.clearFilter:SetSize(78,20)
    self.clearFilter:Hide()
    local function threatControl(x)
        local b
        b=control(root,L("Угроза: 0"),x,78,L("Показать угрозу вне текущих строк"),function() UI:JumpToThreat(b.threatIdentity or UI.threatChoice) end)
        b:ClearAllPoints();b:SetPoint("TOPRIGHT",root,"TOPRIGHT",x,-39);b:SetSize(78,20)
        b:SetScript("OnEnter",function()
            b.surface:SetColorTexture(0.34,0.15,0.07,1);UI:ThreatTooltip(b)
        end)
        b:SetScript("OnLeave",function()
            b.threatIdentity=nil;b.surface:SetColorTexture(0.16,0.125,0.078,1)
            if GameTooltip:GetOwner()==b then GameTooltip:Hide() end
        end)
        b:Hide();return b
    end
    -- Both anchors are prepared out of combat; showing a control does not
    -- move any protected row or change the nearest-first ordering.
    self.threat=threatControl(-10);self.threatFiltered=threatControl(-94)
    self.footer=text(root,10,12,-100,{0.68,0.63,0.51})
    self.sound,self.soundLabel=control(root,L("Звук"),-150,45,L("Звук тревог. В тихом профиле открывает настройки."),function() S.Command(S.db.profile=="silent" and "settings" or "sound") end)
    self.journal=control(root,L("Журнал"),-90,55,L("Полевой журнал: люди, заметки и встречи"),function() S.Command("journal") end)
    self.menu=control(root,L("Меню"),-37,48,L("Настройки, поиск и диагностика"),function() S.Command("settings") end)
    self.backgroundButton=control(root,"–",-10,22,L("Свернуть к миникарте: в фоне остаются опасности. ЛКМ по значку — вернуть список."),function() S.Command("minimize") end)
    local function pager(caption,x,delta)
        local b=CreateFrame("Button",nil,root);b:SetSize(23,22);b:SetPoint("BOTTOMRIGHT",root,"BOTTOMRIGHT",x,5)
        local bg=b:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints(b);bg:SetColorTexture(0.17,0.13,0.075,1)
        local t=text(b,12,0,0);t:ClearAllPoints();t:SetPoint("CENTER",b,"CENTER",0,0);t:SetText(caption)
        b:SetScript("OnClick",function() UI:Page(delta) end)
        return b
    end
    self.pagePrev=pager("<",-36,-1);self.pageNext=pager(">",-9,1)
    for index=1,S.MAX_ROWS do
        local holder=CreateFrame("Frame",nil,root); local row={holder=holder}; self.rows[index]=row
        row.bg=holder:CreateTexture(nil,"BACKGROUND"); row.bg:SetAllPoints(holder)
        row.rule=holder:CreateTexture(nil,"ARTWORK");row.rule:SetPoint("BOTTOMLEFT",holder,"BOTTOMLEFT",0,0);row.rule:SetPoint("BOTTOMRIGHT",holder,"BOTTOMRIGHT",0,0);row.rule:SetHeight(1);row.rule:SetColorTexture(0.42,0.32,0.17,0.35)
        row.rail=holder:CreateTexture(nil,"ARTWORK"); row.rail:SetPoint("TOPLEFT",holder,"TOPLEFT",0,0); row.rail:SetPoint("BOTTOMLEFT",holder,"BOTTOMLEFT",0,0); row.rail:SetWidth(2)
        row.iconPlate=stroke(holder,7,-6,28,28,{0.22,0.17,0.10,1})
        row.icon=holder:CreateTexture(nil,"ARTWORK"); row.icon:SetSize(24,24); row.icon:SetPoint("TOPLEFT",holder,"TOPLEFT",9,-8)
        row.classFallback=text(holder,11,10,-14,{0.87,0.76,0.53})
        row.name=text(holder,13,44,-5); row.range=right(holder,11,-8,-5,95)
        row.info=text(holder,10,44,-21,{0.70,0.65,0.54}); row.state=right(holder,10,-8,-21,130)
        row.bar=CreateFrame("StatusBar",nil,holder); row.bar:SetStatusBarTexture(white); row.bar:SetMinMaxValues(0,100); row.bar:SetValue(0)
        row.bar:SetPoint("BOTTOMLEFT",holder,"BOTTOMLEFT",44,4); row.bar:SetPoint("BOTTOMRIGHT",holder,"BOTTOMRIGHT",-8,4); row.bar:SetHeight(11)
        local track=row.bar:CreateTexture(nil,"BACKGROUND"); track:SetAllPoints(row.bar); track:SetColorTexture(0.025,0.023,0.017,1)
        row.hpTrack=track
        row.hpText=text(row.bar,10,3,0); row.percent=right(row.bar,10,-3,0,40)
        row.compactState=right(row.bar,9,-46,0,76)
        row.hit=CreateFrame("Button",addonName.."Target"..index,holder,"SecureActionButtonTemplate")
        row.hit:SetAllPoints(holder); row.hit:SetFrameLevel(holder:GetFrameLevel()+5); row.hit:RegisterForClicks("AnyUp","AnyDown")
        row.hit:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight","ADD")
        row.hit:SetScript("OnEnter",function() UI:Tooltip(row,row.hit) end)
        row.hit:SetScript("OnLeave",function() UI:HideTooltip(row.hit) end)
        row.hit:HookScript("PostClick",function(_,button,down)
            if button=="RightButton" and not down then UI:RightClick(row); return end
            if button=="LeftButton" and not down and row.record and row.record.active and not UI.preview then
                local click={expected=row.record.name,when=S.Now(),combat=S.Combat()}; S.lastClick=click
                if C_Timer and C_Timer.After then C_Timer.After(0.12,function() click.actual=S.FullName("target") end) end
            end
        end)
        row.shield=CreateFrame("Button",nil,holder); row.shield:SetAllPoints(holder); row.shield:SetFrameLevel(row.hit:GetFrameLevel()+2); row.shield:RegisterForClicks("LeftButtonUp","RightButtonUp")
        row.shield:SetScript("OnClick",function(_,button) if button=="RightButton" then UI:RightClick(row) end end)
        row.shield:SetScript("OnEnter",function() UI:Tooltip(row,row.shield) end); row.shield:SetScript("OnLeave",function() UI:HideTooltip(row.shield) end)
        row.shield:Show()
    end
    if type(RegisterStateDriver)=="function" and type(SecureHandlerSetFrameRef)=="function" then
        self.driver=CreateFrame("Frame",nil,UIParent,"SecureHandlerStateTemplate")
        SecureHandlerSetFrameRef(self.driver,"window",root)
        for i,row in ipairs(self.rows) do SecureHandlerSetFrameRef(self.driver,"holder"..i,row.holder); SecureHandlerSetFrameRef(self.driver,"hit"..i,row.hit) end
        self.driver:SetAttribute("_onstate-sentrycombat",self.CombatLayoutSnippet)
        self.driver:SetAttribute("capacity",S.db.combatRows)
        local ok,result=pcall(RegisterStateDriver,self.driver,"sentrycombat","[combat] yes; no")
        self.driverReady=ok and result~=false
    end
    root:EnableMouseWheel(true)
    root:SetScript("OnMouseWheel",function(_,delta) UI:Page(-delta) end)
    self:BuildCollapse()
    self:Layout()
end
function UI:RightClick(row)
    local r=row.record
    if not r or r.demo or not S.ValidName(r.name) then return end
    if S.Read(IsControlKeyDown)==true and S.People then self:HideTooltip();S.People.Open(r.name)
    elseif S.Read(IsAltKeyDown)==true and S.Book then self:HideTooltip();S.Book:Open(r.name)
    elseif S.Read(IsShiftKeyDown)==true then self:HideTooltip();S.Panels:ShowNote(r.name)
    else S.Features.ToggleWatch(r) end
end
function UI:StopDrag()
    if not self.dragging or not self.root then return end
    local frame=self.dragFrame or self.root
    frame:StopMovingOrSizing();self.dragging=false;self.dragFrame=nil
    local x,y=frame:GetLeft(),frame:GetTop();local px,py=UIParent:GetCenter()
    if x and y and px and py then
        local ratio=UIParent:GetEffectiveScale()/frame:GetEffectiveScale()
        S.db.x,S.db.y=x-px*ratio,y-py*ratio
    end
    if not S.Combat() then self:Layout()
    else
        self.pending=true
        if frame==self.collapseBar then
            -- Only the unprotected strip moved. Keep the working combat anchor
            -- until the saved desired position can be applied after combat.
            frame:ClearAllPoints();frame:SetPoint("TOPLEFT",UIParent,"CENTER",self.collapseAnchorX,self.collapseAnchorY)
        else
            -- StartMoving detached the visible protected root from its bridge.
            -- Leave those working controls visible until out-of-combat layout.
            self.collapseReady=false;self.collapseParked=false
        end
    end
end
function UI:Fit(count,force)
    if not self.root or S.Combat() then return end
    local slots=S.db.rows
    if S.db.autoHeight and self.driverReady then slots=math.max(1,math.min(S.db.rows,count or 0)) end
    if self.visibleSlots==slots and not force then return end
    local height=self.TOP+slots*self.rowHeight+self.BOTTOM
    if not force and S.Read(self.root.IsMouseOver,self.root)==true then
        -- Grow downwards beneath a stable header/row only. Keep footer buttons
        -- fixed and never raise the entire roster under the mouse at screen bottom.
        if self.dragging or not (self.frozen or self.headerArea:IsMouseOver()) then return end
        local _,top=self:CollapseAnchor()
        if (self.collapseOffset or 0)>0 or height>top then return end
    end
    self.visibleSlots=slots
    self.root:SetHeight(height)
    for i,row in ipairs(self.rows) do
        if i<=slots then row.holder:Show(); row.hit:Show()
        else row.holder:Hide(); row.hit:Hide() end
    end
end
function UI:Layout()
    if not self.root or S.Combat() then self.pending=true; return end
    self:HideTooltip()
    local root,db=self.root,S.db
    self.rowHeight=db.compact and self.COMPACT_ROW or self.ROW; self.layoutCompact=db.compact
    self.frozen=nil; self.skipFreeze=true; self.visibleSlots=nil
    local reserve=math.max(self.TOP+db.rows*(db.compact and self.COMPACT_ROW or self.ROW)+self.BOTTOM,
        self.TOP+db.combatRows*(db.combatCompact and self.COMPACT_ROW or self.ROW)+self.BOTTOM)
    self.maximumHeight=reserve
    self.appliedScale=math.min(db.scale,UIParent:GetWidth()/db.width,UIParent:GetHeight()/reserve)
    root:SetScale(self.appliedScale)
    if db.width>=400 then self.version:Show() else self.version:Hide() end
    root:SetWidth(db.width); root:ClearAllPoints(); root:SetPoint("TOPLEFT",UIParent,"CENTER",db.x,db.y)
    self.subtitle:SetWidth(db.width-110)
    self.footer:ClearAllPoints(); self.footer:SetPoint("BOTTOMLEFT",root,"BOTTOMLEFT",12,11); self.footer:SetWidth(db.width-84)
    for index,row in ipairs(self.rows) do
        row.holder:ClearAllPoints(); row.holder:SetPoint("TOPLEFT",root,"TOPLEFT",8,-(self.TOP+(index-1)*self.rowHeight)); row.holder:SetSize(db.width-16,self.rowHeight-4)
        row.info:SetAlpha(db.compact and 0 or 1); row.state:SetAlpha(db.compact and 0 or 1);row.compactState:SetAlpha(db.compact and 1 or 0)
        row.name:SetWidth(db.width-170); row.info:SetWidth(db.width-204); row.hpText:SetWidth(db.width-122)
    end
    if self.driver then
        local height=db.combatCompact and self.COMPACT_ROW or self.ROW
        self.driver:SetAttribute("capacity",db.combatRows);self.driver:SetAttribute("rowheight",height);self.driver:SetAttribute("top",self.TOP)
        self.driver:SetAttribute("combatheight",self.TOP+db.combatRows*height+self.BOTTOM)
    end
    self:Fit(self.lastCount or 0,true)
    self:LayoutCollapse()
    S.Context:ApplyVisibility()
    self.pending=false
end
function UI:DemoRecords()
    return {
        {id="demo1",demo=true,active=true,name=L("Пример Разбойник"),class="ROGUE",className=L("Разбойник"),level=60,hp=3420,maxHP=4600,targetsMe=true,rangeLo=5,rangeHi=10,source="plate",encounters=3,firstZone=L("Нагорье Арати")},
        {id="demo2",demo=true,active=true,name=L("Пример Маг"),class="MAGE",className=L("Маг"),level=59,hp=2790,maxHP=3100,rangeLo=20,rangeHi=25,source="target",encounters=1},
        {id="demo3",demo=true,active=false,name=L("Пример Воин"),class="WARRIOR",className=L("Воин"),level=60,hp=5100,maxHP=5100,remaining=S.defaults.retention,source="target",encounters=2,firstZone=L("Тернистая долина")},
    }
end
local function rowStatus(r,watched,knownKiller)
    if not r.active then return L("НЕТ ДАННЫХ ")..math.ceil(r.remaining or S.defaults.retention)..L("с"),L("СНИМОК") end
    if r.targetsMe then return L("НА ТЕБЯ"),L("НА ТЕБЯ") end
    if knownKiller then return L("УБИВАЛ ТЕБЯ"),L("УБИВАЛ") end
    if watched then return L("ОПАСНЫЙ"),L("МЕТКА") end
    if r.selected then return L("ЦЕЛЬ"),L("ЦЕЛЬ") end
    if r.motion=="in" then return L("БЛИЖЕ"),L("БЛИЖЕ") end
    if r.motion=="out" then return L("ДАЛЬШЕ"),"" end
    return "",""
end
function UI:Render(records)
    if not self.root then return end
    self.layoutCompact=S.Combat() and self.driverReady and S.db.combatCompact or ((not S.Combat() or not self.driverReady) and S.db.compact)
    local capacity=self:PageSize()
    local demo=self.preview and #records==0
    if #records>0 then self.preview=false end
    if demo then records=self:DemoRecords() end
    local alive,stale=0,0
    for _,r in ipairs(records) do if r.active then alive=alive+1 else stale=stale+1 end end
    local total=#records
    self.liveCount,self.staleCount=alive,stale
    local searchTotal=S.Combat() and alive or total
    self.fullRecords=not demo and records or {}
    local background=S.db.background and not demo
    if not demo then records=self:ViewRecords(records) end
    local request=self.navigation
    self.navigation=nil
    local reveal,slot
    if request and request.threat and not demo and S.db.enabled and not S.Context.quiet then
        local at=locateThreat(records,request.threat)
        if not at and not background and S.db.filter~="" and locateThreat(self.fullRecords,request.threat) then
            S.db.filter=""
            records=self:ViewRecords(self.fullRecords)
            at=locateThreat(records,request.threat)
        end
        if at then
            self.page=math.ceil(at/capacity)
            reveal,slot=true,(at-1)%capacity+1
            if GameTooltip:GetOwner()==self.threat or GameTooltip:GetOwner()==self.threatFiltered then GameTooltip:Hide() end
        end
    end
    self.backgroundThreatCount=background and #records or 0
    local pages=math.max(1,math.ceil(#records/capacity))
    self.page=math.min(pages,self.page)
    if request and request.delta then
        local nextPage=math.max(1,math.min(pages,self.page+request.delta))
        reveal=nextPage~=self.page
        self.page=nextPage
    end
    if reveal then self:HideTooltip();self.frozen=nil;self.skipFreeze=true end
    if total>0 and not demo and not self.skipFreeze and S.Read(self.root.IsMouseOver,self.root)==true then self:HoldRows() else self.frozen=nil end
    self.skipFreeze=false
    local offset=(self.page-1)*capacity
    self.lastCount=math.max(0,#records-offset)
    local page,slots
    if self.frozen then page,slots=pinnedPage(records,offset,capacity,self.frozen) end
    -- Passive changes stay pinned near the lower edge. Clicking a page or
    -- threat explicitly requests its rows, even if revealing them grows up.
    self:Fit(slots or self.lastCount,reveal and not self.dragging)
    self:UpdateCollapse(total,demo)
    local filtered=not demo and not background and S.db.filter~=""
    if filtered then
        local cached=0;for _,r in ipairs(records) do if not r.active then cached=cached+1 end end
        self.subtitle:SetText(L("Показано ")..#records..L(" из ")..searchTotal..(cached>0 and (L(" / снимков ")..cached) or ""))
        self.clearFilter:Show();self.rangeHeader:Hide()
    else
        self.clearFilter:Hide();self.rangeHeader:Show()
        self.subtitle:SetText(demo and L("ПРИМЕР / данные вымышлены") or (background and (L("Фон / опасностей ")..#records) or (L("Наблюдаем ")..alive..L(" / память ")..stale))..(S.Combat() and L(" / БОЙ") or ""))
    end
    self.soundLabel:SetText(S.db.sound and S.db.profile~="silent" and not S.Context:Muted() and L("Звук") or L("Тихо"))
    local blocked=0
    for index,row in ipairs(self.rows) do
        local r=index<=capacity and records[offset+index] or nil
        if page then r=page[index] end
        row.shield:Show(); row.record,row.ready=r,false
        local can=S.Click:Assign(index,r and r.active and not demo and S.db.enabled and not S.Context.quiet and r.name or nil)
        row.info:SetAlpha(self.layoutCompact and 0 or 1);row.state:SetAlpha(self.layoutCompact and 0 or 1);row.compactState:SetAlpha(self.layoutCompact and 1 or 0)
        row.hpText:SetWidth(S.db.width-(self.layoutCompact and 200 or 122))
        if r then
            local cr,cg,cb=S.ClassColor(r.class); local live=r.active
            local watched=S.Features.IsWatched(r)
            local knownKiller=live and S.Features.IsKnownKiller and S.Features.IsKnownKiller(r)
            local selected,targetsMe=live and r.selected,live and r.targetsMe
            local dossier=r.name and S.Memory and S.Memory.Get(r.name)
            local meetings=dossier and dossier.encounters or r.encounters
            local relations=not r.demo and S.Features.RelationContext(r.name) or {}
            self:ClassIcon(row,r.class,live)
            row.iconPlate:SetAlpha(live and 0.85 or 0.35);row.rule:SetAlpha(live and 1 or 0.45)
            -- Selection has its own marker so it never replaces the risk label.
            if selected then row.iconPlate:SetColorTexture(1,0.77,0.33,1)
            else row.iconPlate:SetColorTexture(0.22,0.17,0.10,1) end
            local prefix=(selected and "> " or "")..(watched and "! " or "")..(relations.favorite and "* " or "")
            -- A light tint keeps blue/dark class names readable on both the
            -- ordinary leather and red targeting highlight. Bars keep class RGB.
            row.name:SetText(prefix..(r.name or L("Имя скрыто"))); row.name:SetTextColor(live and (cr*0.72+0.28) or 0.60,live and (cg*0.72+0.28) or 0.57,live and (cb*0.72+0.28) or 0.49)
            row.range:SetText(live and S.Range.Text(r) or (self.layoutCompact and (math.ceil(r.remaining or S.defaults.retention)..L("с / память")) or "-"))
            row.range:SetTextColor(live and 0.94 or 0.62,live and 0.87 or 0.57,live and 0.71 or 0.46)
            local level=r.level and r.level>0 and r.level or "??"
            local familiarity=meetings and meetings>1 and (L("встреч: ")..meetings) or (meetings==1 and L("первая встреча") or (r.demo and L("пример") or L("наблюдение")))
            row.info:SetText(level..L(" ур. / ")..(live and (relations.badge or familiarity) or L("HP из памяти")))
            local state,short=rowStatus(r,watched,knownKiller)
            row.state:SetText(state);row.compactState:SetText(short)
            if targetsMe then
                row.state:SetTextColor(1,0.48,0.33);row.compactState:SetTextColor(1,0.70,0.55)
            elseif knownKiller then
                row.state:SetTextColor(1,0.66,0.35);row.compactState:SetTextColor(1,0.8,0.54)
            else
                row.state:SetTextColor(0.83,0.7,0.43);row.compactState:SetTextColor(0.92,0.82,0.58)
            end
            row.bg:SetColorTexture(targetsMe and 0.20 or (selected and 0.16 or 0.070),targetsMe and 0.065 or (selected and 0.13 or 0.065),targetsMe and 0.035 or (selected and 0.075 or 0.052),0.95)
            row.rail:SetAlpha(1);row.rail:SetColorTexture(live and cr or 0.26,live and cg or 0.32,live and cb or 0.36,live and 0.9 or 0.4)
            row.bar:SetAlpha(live and 1 or 0.38); row.bar:SetStatusBarColor(cr*0.42,cg*0.42,cb*0.42,1); S.Health.Draw(row,r)
            if can and live and not demo and not S.Click.failed and not self.collapseRecoveryPending and not self.collapseParked then row.ready=true; row.shield:Hide() elseif live and not demo then blocked=blocked+1 end
        else
            row.icon:SetAlpha(0); row.iconPlate:SetAlpha(0);row.rule:SetAlpha(0.25);row.classFallback:SetAlpha(0); row.name:SetText(index==1 and not self.frozen and (filtered and L("Нет совпадений") or (background and L("Нет опасностей") or L("Нет наблюдений"))) or "")
            row.name:SetTextColor(0.77,0.70,0.54); row.info:SetText(index==1 and not self.frozen and (filtered and L("Нажми «Сбросить» выше") or L("Встречи останутся в журнале")) or ""); row.range:SetText(""); row.state:SetText("");row.compactState:SetText("")
            row.bg:SetColorTexture(0.07,0.06,0.04,0.28); row.rail:SetColorTexture(0,0,0,0); S.Health.Draw(row,nil); row.hpText:SetText(""); row.bar:SetAlpha(0)
        end
    end
    if slot then
        local row=self.rows[slot]
        request.shown=row and row.holder:IsVisible() and not self.collapseParked
            and not self.collapseRecoveryPending and matches(request.threat,row.record)
    end
    local hiddenName,priority=self:UpdateThreatControl(self.fullRecords,demo,filtered)
    self.footer:SetTextColor(unpack(UI.palette.muted))
    if not S.db.enabled then self.footer:SetText(L("Выключено / /gankmark on"))
    elseif S.Context.quiet then self.footer:SetText(L("БГ: без тревог / скрытие после боя"))
    elseif S.Context:Muted() then self.footer:SetText(S.Context:Status())
    elseif S.Click.failed then self.footer:SetText(L("Клики недоступны / Меню > Диагностика"))
    elseif S.platesWarning then self.footer:SetText(L("Пластины выключены / Меню > MAX"))
    elseif S.Click.built<capacity then self.footer:SetText(L("Подготовка кнопок вне боя..."))
    elseif demo then self.footer:SetText(L("Пример / /gankmark test - закрыть"))
    elseif blocked>0 then self.footer:SetText(L("Часть кликов недоступна / /gankmark debug"))
    elseif hiddenName then
        local position=pages>1 and self.page.."/"..pages.."   " or ""
        self.footer:SetText(position..threatReason(priority).." / "..hiddenName)
        self.footer:SetTextColor(threatTint(priority))
    elseif background then self.footer:SetText(L("Только опасности / ")..self.page..L(" из ")..pages..L(" / Меню: вернуть окно"))
    elseif filtered then self.footer:SetText(L("Фильтр: ")..S.db.filter.." / "..#records..L(" из ")..searchTotal.." / "..self.page.."-"..pages)
    elseif self.frozen then
        local held=self.rows[self.frozen.slot].record
        self.footer:SetText((held and L("Строка закреплена / ") or L("Уведи курсор со строки / "))..self.page..L(" из ")..pages)
    elseif pages>1 then self.footer:SetText(L("Страница ")..self.page..L(" из ")..pages..L(" / колесо мыши"))
    elseif S.Combat() and self.lastCount<capacity then self.footer:SetText(L("Новые противники появятся здесь"))
    elseif alive==0 and not demo then self.footer:SetText(L("Журнал: встречи и заметки"))
    else self.footer:SetText(L("ЛКМ: цель / Alt+ПКМ: досье")) end
    self.pagePrev:SetAlpha(self.page>1 and 1 or 0.35);self.pageNext:SetAlpha(self.page<pages and 1 or 0.35)
    self.root:SetBackdropColor(0.035,0.032,0.023,S.db.opacity)
    if not S.Context:Muted() and S.db.profile~="silent" and S.alertUntil and S.Now()<S.alertUntil then self.root:SetBackdropBorderColor(0.8,0.27,0.16,1)
    else self.root:SetBackdropBorderColor(0.44,0.34,0.19,1) end
    self:RefreshTooltip()
end
