local _, S = ...
local L=S.L or function(text) return text end
local P={}; S.Panels=P
local white="Interface\\Buttons\\WHITE8X8"
local function label(parent,text,x,y,size,width)
    local f=parent:CreateFontString(nil,"OVERLAY")
    S.Font(f,math.max(11,size or 12))
    f:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y); f:SetJustifyH("LEFT")
    f:SetTextColor(0.25,0.19,0.12); f:SetText(text)
    if width then f:SetWidth(width); f:SetWordWrap(true) end
    return f
end
local function button(parent,caption,x,y,width,callback)
    local b=CreateFrame("Button",nil,parent); b:SetSize(width,28); b:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
    local bg=b:CreateTexture(nil,"BACKGROUND"); bg:SetAllPoints(b); bg:SetColorTexture(0.79,0.72,0.57,1)
    local t=label(b,caption,0,0,11); t:ClearAllPoints(); t:SetPoint("CENTER",b,"CENTER",0,0)
    b.label=t; b.bg=bg; b:SetScript("OnClick",callback)
    t:SetWidth(width-14);t:SetHeight(18);t:SetWordWrap(false);t:SetJustifyH("CENTER")
    local line=b:CreateTexture(nil,"ARTWORK");b.selectionLine=line;line:SetHeight(2)
    line:SetPoint("BOTTOMLEFT",b,"BOTTOMLEFT",0,0);line:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",0,0)
    line:SetColorTexture(0.64,0.45,0.20,0.4)
    function b:SetCaption(value) if self.caption~=value then self.caption=value;t:SetText(value) end end
    b.caption=caption
    b.SetActive=function(self,on)
        self.selected=on
        if on then bg:SetColorTexture(0.35,0.25,0.14,1);t:SetTextColor(1,0.91,0.72);line:SetColorTexture(0.81,0.59,0.27,1)
        else bg:SetColorTexture(0.79,0.72,0.57,1);t:SetTextColor(0.25,0.19,0.12);line:SetColorTexture(0.64,0.45,0.20,0.4) end
    end
    b:SetScript("OnEnter",function()
        if not b.selected then bg:SetColorTexture(0.90,0.82,0.65,1) end
        if b.helpBody and GameTooltip then
            GameTooltip:SetOwner(b,"ANCHOR_RIGHT");GameTooltip:SetText(b.helpTitle or b.caption or "Gankmark")
            GameTooltip:AddLine(b.helpBody,0.92,0.87,0.75,true);GameTooltip:Show()
        end
    end)
    local function hideHelp() if GameTooltip and S.Read(GameTooltip.GetOwner,GameTooltip)==b then GameTooltip:Hide() end end
    b:SetScript("OnLeave",function() b:SetActive(b.selected);hideHelp() end)
    b:SetScript("OnHide",hideHelp)
    return b
end
local function checkbox(parent,caption,x,y,width,callback)
    local b=CreateFrame("Button",nil,parent);b:SetSize(width,24);b:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
    local box=b:CreateTexture(nil,"BACKGROUND");box:SetSize(18,18);box:SetPoint("LEFT",b,"LEFT",0,0);box:SetColorTexture(0.44,0.33,0.20,1)
    local paper=b:CreateTexture(nil,"ARTWORK");paper:SetSize(14,14);paper:SetPoint("LEFT",b,"LEFT",2,0);paper:SetColorTexture(0.97,0.93,0.81,1)
    local mark=label(b,"x",4,-4,12,12);b.mark=mark
    b.label=label(b,caption,26,-5,11,width-26)
    function b:SetChecked(on) self.checked=on==true;if self.checked then mark:Show() else mark:Hide() end end
    function b:GetChecked() return self.checked==true end
    b:SetScript("OnClick",callback)
    return b
end
local function slider(parent,caption,x,y,width,minimum,maximum,command,suffix)
    local c=CreateFrame("Frame",nil,parent);c:SetSize(width,40);c:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
    c.caption=label(c,caption,0,0,11,width-66)
    c.value=label(c,"",0,0,12,64);c.value:ClearAllPoints();c.value:SetPoint("TOPRIGHT",c,"TOPRIGHT",0,0);c.value:SetJustifyH("RIGHT")
    local bar=CreateFrame("Slider",nil,c);c.slider=bar
    bar:SetOrientation("HORIZONTAL");bar:SetSize(width-12,18);bar:SetPoint("TOPLEFT",c,"TOPLEFT",6,-21)
    bar:SetMinMaxValues(minimum,maximum);bar:SetValueStep(1)
    if bar.SetObeyStepOnDrag then bar:SetObeyStepOnDrag(true) end
    local track=bar:CreateTexture(nil,"BACKGROUND");track:SetPoint("LEFT",bar,"LEFT",0,0);track:SetPoint("RIGHT",bar,"RIGHT",0,0);track:SetHeight(4);track:SetColorTexture(0.62,0.53,0.38,0.65)
    local fill=bar:CreateTexture(nil,"ARTWORK");fill:SetPoint("LEFT",bar,"LEFT",0,0);fill:SetHeight(4);fill:SetColorTexture(0.48,0.33,0.16,1);c.fill=fill
    local thumb=bar:CreateTexture(nil,"OVERLAY");thumb:SetSize(10,16);thumb:SetColorTexture(0.35,0.25,0.14,1);bar:SetThumbTexture(thumb);c.thumb=thumb
    local function rounded(value) return math.max(minimum,math.min(maximum,math.floor((value or minimum)+0.5))) end
    local function paint(value)
        value=rounded(value);c.value:SetText(value..(suffix or ""));fill:SetWidth(math.max(1,(width-12)*(value-minimum)/(maximum-minimum)))
    end
    function c:Sync(value)
        -- A periodic panel refresh must not steal the thumb during a drag.
        if self.dragging then return end
        self.committed=rounded(value);self.syncing=true;bar:SetValue(self.committed);paint(self.committed);self.syncing=false
    end
    function c:Commit()
        local value=rounded(bar:GetValue());self.dragging=false
        self.syncing=true;bar:SetValue(value);paint(value);self.syncing=false
        if value~=self.committed then
            self.committed=value
            if type(command)=="function" then command(value) else S.Command(command.." "..value) end
        end
    end
    -- Value changes only preview the number. One release produces one command,
    -- including in combat, where LayoutValue exposes the deferred selection.
    bar:SetScript("OnValueChanged",function(_,value) paint(value) end)
    bar:SetScript("OnMouseDown",function(_,mouseButton) if mouseButton=="LeftButton" then c.dragging=true end end)
    bar:SetScript("OnMouseUp",function(_,mouseButton) if mouseButton=="LeftButton" and c.dragging and not c.syncing then c:Commit() end end)
    bar:SetScript("OnHide",function() c.dragging=false;if c.committed then c:Sync(c.committed) end end)
    bar:SetScript("OnEnter",function() thumb:SetColorTexture(0.62,0.42,0.18,1) end)
    bar:SetScript("OnLeave",function() thumb:SetColorTexture(0.35,0.25,0.14,1) end)
    return c
end
function P:ScaleWindows()
    local w=S.Number(S.Read(UIParent.GetWidth,UIParent)) or 1200
    local h=S.Number(S.Read(UIParent.GetHeight,UIParent)) or 900
    for _,f in ipairs(self.windows or {}) do
        f:SetScale(math.max(0.1,math.min(1,(w-24)/f.panelWidth,(h-24)/f.panelHeight)))
    end
    if self.banner then
        if S.Alerts then S.Alerts:LayoutBanner(self.banner)
        else self.banner:SetScale(math.max(0.1,math.min(1,(w-24)/420))) end
    end
end
function P:RegisterPrimaryWindow(frame)
    if not frame then return end
    self.primaryWindows=self.primaryWindows or setmetatable({},{__mode="k"})
    self.primaryWindows[frame]=true
end
function P:ActivatePrimaryWindow(active)
    if self.historyPrompt then self.historyPrompt:Hide() end
    -- Same-strata sibling windows do not form indivisible layer groups: their
    -- descendants can draw through one another. Keep one main reading surface.
    -- Note/copy overlays are deliberately excluded; their drafts stay intact.
    for _,other in ipairs(self.windows or {}) do
        if other~=active and other.primaryPanel then other:Hide() end
    end
    for other in pairs(self.primaryWindows or {}) do if other~=active then other:Hide() end end
    if S.Book and S.Book.root and S.Book.root~=active then S.Book:Hide() end
    if S.WhatsNew and S.WhatsNew.frame and S.WhatsNew.frame~=active then S.WhatsNew.frame:Hide() end
end
function P:SelectAlertSection(key)
    self.activeAlertSection=key
    if self.alertHeading then self.alertHeading:SetText(key=="guard" and L("Дозор и дистанция") or key=="history" and L("Недавние тревоги") or L("Только нужные предупреждения")) end
    for id,section in pairs(self.alertSections or {}) do
        if id==key then section:Show() else section:Hide() end
        self.alertSectionButtons[id]:SetActive(id==key)
    end
    if key=="history" and S.AlertHistory then S.AlertHistory:Refresh(true) end
    if key=="guard" then self:SyncGuard() end
end
function P:ShowGuard()
    self:BuildSettings()
    self:SelectTab("alerts")
    self:SelectAlertSection("guard")
    self.settings:Show()
    self:Sync()
end

function P:BuildGuard(section)
    local modeButtons,radiusButtons={},{}
    self.guardModes,self.guardRadii=modeButtons,radiusButtons
    for i,entry in ipairs({{"off","Отключить"},{"smart","Целятся в тебя"},{"risks","Все угрозы"}}) do
        local mode=entry[1]
        modeButtons[mode]=button(section,L(entry[2]),(i-1)*138,0,128,function()
            S.db.liveWatch=mode
            P:SyncGuard();S.RequestRefresh()
        end)
    end
    label(section,L("ПРИМЕР  /  ВЫМЫШЛЕННЫЕ ИМЕНА"),0,-43,11,404)
    local panel=CreateFrame("Frame",nil,section)
    panel:SetSize(404,84);panel:SetPoint("TOPLEFT",section,"TOPLEFT",0,-64)
    local ground=panel:CreateTexture(nil,"BACKGROUND")
    ground:SetAllPoints(panel);ground:SetColorTexture(0.13,0.10,0.07,1)
    self.guardOff=label(panel,L("Останутся только обычные баннеры"),0,-34,12,404)
    self.guardOff:SetJustifyH("CENTER");self.guardOff:SetTextColor(0.90,0.80,0.63)
    self.guardPreviewBox=panel
    self.guardHint=label(section,"",0,-159,11,404)
    label(section,L("Сигнал при сближении"),0,-209,14,404)
    for i,radius in ipairs({0,10,20,30,40}) do
        local yards=radius
        local caption=yards==0 and L("Выкл.") or string.format(L("%d ярд."),yards)
        radiusButtons[yards]=button(section,caption,(i-1)*82,-235,76,function()
            if S.db.watchRadius~=yards then
                S.db.watchRadius=yards
                if S.Perimeter then S.Perimeter:Reset() end
                P:SyncGuard();S.RequestRefresh()
            end
        end)
    end
    label(section,L("Сигнал при пересечении порога. Для тех, кто держит тебя в цели, отмеченных противников и прежних убийц."),0,-277,11,404)
end
function P:SyncGuard()
    if not self.guardModes then return end
    local mode=S.db.liveWatch
    local muted=not S.db.enabled or S.db.profile=="silent" or (S.Context and S.Context.Muted and S.Context:Muted()) or false
    if self.lastMode==mode and self.lastRadius==S.db.watchRadius and self.guardMuted==muted and self.guardBanners==S.db.banners then return end
    for option,b in pairs(self.guardModes) do b:SetActive(option==mode) end
    for yards,b in pairs(self.guardRadii) do b:SetActive(yards==S.db.watchRadius) end
    if S.LiveWatch then
        if not self.guardExample then
            local f=S.LiveWatch:CreateExample(self.guardPreviewBox)
            f:SetScale(396/420);f:SetPoint("CENTER",self.guardPreviewBox,"CENTER",0,0)
            self.guardExample=f
        end
        S.LiveWatch:PaintExample(self.guardExample,mode)
    end
    if mode=="off" then self.guardOff:Show() else self.guardOff:Hide() end
    self.guardHint:SetText(muted and L("Тревоги заглушены. Настройки дозора сохранятся.")
        or mode=="off" and L("Полоска отключена. Предупреждение о дистанции настраивается отдельно.")
        or not S.db.banners and L("Для полоски включи баннеры. Настройки дозора сохранятся.")
        or mode=="risks" and L("Добавить игроков с опасной меткой и прежних убийц, если включены предупреждения о них.")
        or L("Показывать до трёх имён, пока противники держат тебя в цели."))
    self.lastMode,self.lastRadius,self.guardMuted,self.guardBanners=mode,S.db.watchRadius,muted,S.db.banners
end
function P:ShowRecentAlerts()
    self:BuildSettings()
    self:SelectTab("alerts")
    self:SelectAlertSection("history")
    self.settings:Show()
    self:Sync()
end
function P:SyncAlerts()
    if not self.alertScaleControl then return end
    if self.activeTab=="alerts" and self.activeAlertSection=="guard" then self:SyncGuard() end
    if self.activeTab=="alerts" and self.activeAlertSection=="history" and S.AlertHistory then
        S.AlertHistory:Refresh(false)
    end
    for key,control in pairs(self.alertDocks or {}) do control:SetActive(S.db.alertDock==key) end
    self.alertScaleControl:Sync((S.Number(S.db.alertScale) or 1)*100)
    self.alertLock:SetCaption(S.db.alertLocked~=false and L("Баннер закреплён") or L("Баннер можно двигать"))
    self.alertLock:SetActive(S.db.alertLocked~=false)
    for category,control in pairs(self.categorySounds or {}) do
        control:SetCaption((S.Alerts and S.Alerts:SoundLabel(category) or L("Короткий")).." >")
    end
    if self.bannerFeedback then self.bannerFeedback:SetText(self:GetPreviewFeedback("banner") or L("Пример скрывается через 30 секунд. Настоящее предупреждение заменит его.")) end
end
local function window(title,width,height,overlay)
    P.windowSerial=(P.windowSerial or 0)+1
    local name="GankmarkPanel"..P.windowSerial
    local f=CreateFrame("Frame",name,UIParent,"BackdropTemplate")
    -- Start hidden so the first Show takes the same path as every later open.
    f:Hide();f.primaryPanel=not overlay
    f:SetScript("OnShow",function() if f.primaryPanel then P:ActivatePrimaryWindow(f) end end)
    if type(UISpecialFrames)=="table" then table.insert(UISpecialFrames,name) end
    P.windows=P.windows or {};P.windows[#P.windows+1]=f;f.panelWidth=width;f.panelHeight=height
    f:SetSize(width,height); f:SetPoint("CENTER",UIParent,"CENTER",70,20); f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true); f:EnableMouse(true); f:SetMovable(true); f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function() f:StartMoving() end); f:SetScript("OnDragStop",function() f:StopMovingOrSizing() end)
    f:SetBackdrop({bgFile=white,edgeFile=white,edgeSize=2}); f:SetBackdropColor(0.89,0.84,0.71,1); f:SetBackdropBorderColor(0.37,0.25,0.12,1)
    local rule=f:CreateTexture(nil,"ARTWORK");rule:SetPoint("TOPLEFT",f,"TOPLEFT",18,-69);rule:SetPoint("TOPRIGHT",f,"TOPRIGHT",-18,-69);rule:SetHeight(1);rule:SetColorTexture(0.49,0.34,0.18,0.45)
    local widthAvailable=S.Number(S.Read(UIParent.GetWidth,UIParent)) or 1200
    local heightAvailable=S.Number(S.Read(UIParent.GetHeight,UIParent)) or 900
    f:SetScale(math.min(1,(widthAvailable-24)/width,(heightAvailable-24)/height))
    f.panelTitle=label(f,title,18,-18,14)
    f.panelClose=button(f,"x",width-44,-10,30,function() f:Hide() end)
    return f
end
-- Two controls with different positions. A double-click on the original
-- setting, an old chat command or a closed prompt cannot clear the archive.
function P:AskHistory(kind)
    if not self.historyPrompt then
        local w=window(L("История наблюдений"),514,246,true)
        self.historyPrompt=w
        w:SetFrameStrata("FULLSCREEN_DIALOG")
        self.historySummary=label(w,"",18,-44,11,454)
        self.historyWarning=label(w,"",22,-87,13,467)
        self.historyWarning:SetTextColor(0.47,0.13,0.06)
        label(w,L("Заметки, воспоминания, избранное и история смертей сохранятся."),22,-155,11,464)
        self.historyCancel=button(w,L("Оставить как есть"),22,-198,222,function() w:Hide() end)
        self.historyCancel:SetActive(true)
        self.historyApply=button(w,"",266,-198,224,function()
            if P.historyAction=="forget" then S.Command("remember confirm")
            elseif P:ConsumeHistoryPrompt("clear") then
                S.Features.ClearJournal()
                P.journalPaused=false;P.journalDirty=true;P:RefreshJournal()
            end
        end)
        w:SetScript("OnHide",function() P.historyAction=nil;P.historyUntil=nil end)
    end
    local stats=S.Memory and S.Read(S.Memory.StorageStats)
    self.historySummary:SetText(stats and string.format(L("Имена   %d   /   События   %d"),stats.people,stats.events) or "")
    self.historyAction=kind;self.historyUntil=S.Now()+30
    self.historyWarning:SetText(kind=="forget"
        and L("После выхода из игры или перезагрузки интерфейса пропадёт вся история наблюдений. До выхода сохранение можно включить снова.")
        or L("Очистить все наблюдения, включая карту встреч и статистику? Отменить удаление нельзя."))
    self.historyApply:SetCaption(kind=="forget" and L("Отключить сохранение") or L("Удалить наблюдения"))
    self.historyPrompt:Show()
    if self.historyPrompt.Raise then self.historyPrompt:Raise() end
end
function P:ConsumeHistoryPrompt(kind)
    if not self.historyPrompt or not self.historyPrompt:IsShown() or self.historyAction~=kind then return false end
    local valid=S.Now()<self.historyUntil
    self.historyPrompt:Hide()
    return valid
end
-- Session drafts are never written to the journal or SavedVariables.
-- A blank edited note still matters: the player might be deleting old text.
function P:DraftCount()
    local n=self.storageDirty and 1 or 0
    for _ in pairs(self.noteDrafts or {}) do n=n+1 end
    for _ in pairs(S.Book and S.Book.drafts or {}) do n=n+1 end
    return n
end
local function listDrafts()
    local list={}
    for name,d in pairs(P.noteDrafts or {}) do
        list[#list+1]={name=name,kind="note",preview=d.text}
    end
    for key,text in pairs(S.Book and S.Book.drafts or {}) do
        local name,id=key:match("^(.-)\031(.+)$")
        if S.ValidName(name) then
            list[#list+1]={name=name,kind="memory",key=key,id=tonumber(id),preview=text}
        end
    end
    table.sort(list,function(a,b)
        if a.name~=b.name then return a.name<b.name end
        if a.kind~=b.kind then return a.kind=="note" end
        return (a.id or math.huge)>(b.id or math.huge)
    end)
    if P.storageDirty then
        table.insert(list,1,{kind="limits",name=L("Лимиты хранения"),preview=L("Проверь значения и примени или отмени правки.")})
    end
    return list
end
function P:ResumeDraft(d)
    if not d then return end
    if d.kind=="limits" then self:ShowStorage();return end
    if d.kind=="note" then
        if not self.noteDrafts[d.name] then self:ShowDrafts();return end
        self.draftWindow:Hide();self:ShowNote(d.name);return
    end
    if not S.Book.drafts[d.key] then self:ShowDrafts();return end
    local record
    if d.id then
        for _,entry in ipairs(S.Memory.Recollections(d.name)) do
            if entry.id==d.id and entry.name==d.name then record=entry;break end
        end
        -- A removed entry must never silently become a new dated memory.
        if not record then
            self:ShowCopy(L("Текст черновика"),S.Book.drafts[d.key])
            return
        end
    end
    S.Book:Open(d.name)
    if S.Book.selected~=d.name then
        self:ShowCopy(L("Текст черновика"),S.Book.drafts[d.key])
        return
    end
    S.Book:EditRecollection(record)
end
local DRAFT_ROWS=6
function P:ShowDrafts(page)
    if self.noteWindow and self.noteWindow:IsShown() then self.noteWindow:Hide() end
    if S.Book and S.Book.memoryKey and S.Book.CaptureRecollectionDraft then S.Book:CaptureRecollectionDraft() end
    if not self.draftWindow then
        local w=window(L("Черновики"),566,484)
        self.draftWindow=w
        self.draftRows={}
        label(w,L("Открой и сохрани нужные правки до выхода из игры или перезагрузки."),18,-45,11,530)
        self.draftEmpty=label(w,L("Несохранённых правок нет."),20,-110,14,500)
        for i=1,DRAFT_ROWS do
            local row=button(w,"",18,-84-(i-1)*57,530,function(b) P:ResumeDraft(b.draft) end)
            row:SetHeight(51)
            row.personLabel=label(row,"",12,-7,13,342)
            row.personLabel:SetHeight(17);row.personLabel:SetWordWrap(false)
            row.typeLabel=label(row,"",361,-8,11,156)
            row.typeLabel:SetJustifyH("RIGHT");row.typeLabel:SetTextColor(0.44,0.17,0.08)
            row.preview=label(row,"",12,-28,11,506)
            row.preview:SetHeight(16);row.preview:SetWordWrap(false)
            self.draftRows[i]=row
        end
        self.draftBack=button(w,L("К настройкам"),18,-436,150,function()
            P:BuildSettings();P.settings:Show();P:Sync()
        end)
        self.draftPrev=button(w,"<",348,-436,44,function() P:ShowDrafts(P.draftPage-1) end)
        self.draftNext=button(w,">",504,-436,44,function() P:ShowDrafts(P.draftPage+1) end)
        self.draftPosition=label(w,"",396,-443,12,104)
        self.draftPosition:SetJustifyH("CENTER")
    end
    local list=listDrafts()
    local pages=math.max(1,math.ceil(#list/DRAFT_ROWS))
    self.draftPage=math.min(pages,math.max(1,page or 1))
    -- Keep the controls stationary while paging. Short lists fit their content.
    local h=484-(DRAFT_ROWS-math.min(DRAFT_ROWS,math.max(1,#list)))*57
    local w=self.draftWindow
    if w.panelHeight~=h then
        w.panelHeight=h;w:SetHeight(h);self:ScaleWindows()
        local function place(widget,x,y)
            widget:ClearAllPoints();widget:SetPoint("TOPLEFT",w,"TOPLEFT",x,y-h)
        end
        place(self.draftBack,18,48);place(self.draftPrev,348,48)
        place(self.draftNext,504,48);place(self.draftPosition,396,41)
    end
    if #list==0 then self.draftEmpty:Show() else self.draftEmpty:Hide() end
    for i,row in ipairs(self.draftRows) do
        local d=list[(self.draftPage-1)*DRAFT_ROWS+i];row.draft=d
        if d then
            row.personLabel:SetText(d.name)
            row.typeLabel:SetText(d.kind=="note" and L("Личная пометка") or d.kind=="memory" and L("Воспоминание") or L("Настройки"))
            local text=S.CleanText(d.preview,180)
            row.preview:SetText(text~="" and text or L("Правки без текста"))
            row:Show()
        else row:Hide() end
    end
    self.draftPosition:SetText(self.draftPage.." / "..pages)
    if self.draftPage>1 then self.draftPrev:Show() else self.draftPrev:Hide() end
    if self.draftPage<pages then self.draftNext:Show() else self.draftNext:Hide() end
    self.draftWindow:Show()
end
function P:SelectTab(key)
    if self.activeTab~=key and self.historyPrompt then self.historyPrompt:Hide() end
    self.activeTab=key
    if key=="data" then self:UpdateArchiveStatus()
    elseif key=="language" then self:SyncLanguage()
    elseif key=="blacklist" then self:UpdateSocialStatus()
    elseif key=="alerts" then self:SyncAlerts() end
    for id,tab in pairs(self.tabs) do
        if id==key then tab:Show() else tab:Hide() end
        local b=self.tabButtons[id]
        b:SetActive(id==key)
    end
end
function P:SelectWindowSection(key)
    self.activeWindowSection=key
    for id,section in pairs(self.windowSections or {}) do
        if id==key then section:Show() else section:Hide() end
        self.windowSectionButtons[id]:SetActive(id==key)
    end
end
local storageFields={
    {key="people",title="Имена в архиве",column=0,row=0},
    {key="events",title="События в журнале",column=0,row=1},
    {key="days",title="Срок наблюдений, дней",column=0,row=2},
    {key="zones",title="Локации на игрока",column=0,row=3},
    {key="recollections",title="Личные воспоминания",column=1,row=0},
    {key="contacts",title="Контакты и отношения",column=1,row=1},
    {key="deaths",title="Записи смертей на игрока",column=1,row=2},
}
local function storageLimit(value)
    return value==0 and L("без ограничения") or tostring(value or 0)
end
function P:ResetStorageDraft()
    if not self.storageInputs then return end
    local limits=S.GetStorageLimits(S.db)
    self.storageSyncing=true
    for key,box in pairs(self.storageInputs) do box:SetText(tostring(limits[key]));box:ClearFocus() end
    self.storageSyncing=false;self.storageDirty=false;self.storageConfirmation=nil
    self.storageApply:SetCaption(L("Применить лимиты"))
    self.storageMessage:SetText(L("Изменения вступят в силу только после нажатия «Применить лимиты»."))
    self:SyncStorage()
end
function P:SyncStorage()
    if not self.storageInputs then return end
    local limits=S.GetStorageLimits(S.db)
    local stats=S.Memory and S.Read(S.Memory.StorageStats) or {}
    stats=type(stats)=="table" and stats or {}
    for _,definition in ipairs(storageFields) do
        local key=definition.key
        -- Refresh counts without writing into edit boxes: timer refreshes must
        -- preserve unfinished numbers, including an intentionally blank field.
        local current=L("Лимит: ")..storageLimit(limits[key])
        if key~="days" then current=(key=="zones" or key=="deaths") and L("Сохранено всего: ")..tostring(stats[key] or 0).." / "..current or L("Сохранено: ")..tostring(stats[key] or 0).." / "..current end
        self.storageCounts[key]:SetText(current)
    end
end
function P:ReadStorageDraft()
    local values={}
    for _,definition in ipairs(storageFields) do
        local text=self.storageInputs[definition.key]:GetText() or ""
        local value=text:match("^%s*%d+%s*$") and tonumber(text)
        if not value or value<0 or value>1000000 or value~=math.floor(value) then
            return nil,L("Введи целые числа от 0 до 1000000. Ноль означает отсутствие лимита.")
        end
        values[definition.key]=value
    end
    return values
end
local function sameStoragePreview(before,after)
    return before and before.peopleRemoved==after.peopleRemoved and before.eventsRemoved==after.eventsRemoved
        and before.zonesRemoved==after.zonesRemoved
end
function P:ApplyStorageDraft()
    local values,problem=self:ReadStorageDraft()
    if not values then self.storageMessage:SetText(problem);return end
    local memory=S.Memory
    if not memory or not memory.PreviewStorageLimits or not memory.ApplyStorageLimits then
        self.storageMessage:SetText(L("Хранилище ещё не готово. Попробуй снова после входа в мир."));return
    end
    local preview=memory.PreviewStorageLimits(values)
    if type(preview)~="table" or preview.invalid then
        self.storageMessage:SetText(type(preview)=="table" and preview.message and L(preview.message) or L("Не удалось проверить лимиты. Данные не изменены."));return
    end
    local pending=self.storageConfirmation
    local same=pending and sameStoragePreview(pending.preview,preview)
    for key,value in pairs(values) do if not pending or pending.values[key]~=value then same=false end end
    if preview.requiresConfirmation and not same then
        self.storageConfirmation={values=values,preview=preview}
        self.storageMessage:SetText(string.format(L("Будут удалены старые наблюдения: имён — %d, событий — %d, локаций — %d. Это необратимо. Подтверди или отмени правки."),preview.peopleRemoved or 0,preview.eventsRemoved or 0,preview.zonesRemoved or 0))
        self.storageApply:SetCaption(L("Подтвердить удаление"));return
    end
    local ok,message=memory.ApplyStorageLimits(values,preview.requiresConfirmation==true)
    if not ok then
        self.storageConfirmation=nil;self.storageApply:SetCaption(L("Применить лимиты"))
        self.storageMessage:SetText(message and L(message) or L("Не удалось применить лимиты. Данные не изменены."));return
    end
    self:ResetStorageDraft()
    self.storageMessage:SetText(L("Лимиты сохранены. Уже сохранённые личные записи остаются."))
    self:UpdateArchiveStatus()
end
function P:BuildStorage()
    if self.storage then return end
    local w=window(L("GANKMARK / ХРАНЕНИЕ"),780,598);self.storage=w
    button(w,L("К настройкам"),570,-18,150,function()
        w:Hide();P:BuildSettings();P:SelectTab("data");P.settings:Show();P:Sync()
    end)
    label(w,L("Выбери, сколько хранить. 0 — без лимита; любое целое число до 1000000."),24,-49,11,720)
    label(w,L("Архив наблюдений"),24,-91,15,340)
    label(w,L("Старые наблюдения удаляются по выбранным ограничениям. Это влияет на историю и статистику."),24,-121,11,340)
    label(w,L("Личные данные"),414,-91,15,340)
    label(w,L("Лимиты для новых записей. Уже сохранённое не удаляется; полный раздел можно увеличить."),414,-121,11,340)
    self.storageInputs={};self.storageCounts={}
    for _,definition in ipairs(storageFields) do
        local key=definition.key;local x=24+definition.column*390;local y=-184-definition.row*57
        label(w,L(definition.title),x,y,12,250)
        self.storageCounts[key]=label(w,"",x,y-21,11,250)
        local e=CreateFrame("EditBox",nil,w,"BackdropTemplate")
        e:SetBackdrop({bgFile=white,edgeFile=white,edgeSize=1});e:SetBackdropColor(0.97,0.93,0.81,1);e:SetBackdropBorderColor(0.5,0.38,0.22,0.5)
        S.Font(e,12);e:SetTextColor(0.25,0.19,0.12);e:SetTextInsets(6,6,0,0)
        e:SetSize(86,28);e:SetPoint("TOPLEFT",w,"TOPLEFT",x+254,y-3);e:SetAutoFocus(false);e:SetMaxLetters(7)
        e:SetScript("OnEscapePressed",function(box) box:ClearFocus() end)
        e:SetScript("OnEnterPressed",function(box) box:ClearFocus() end)
        e:SetScript("OnTextChanged",function(_,user)
            if user and not P.storageSyncing then
                P.storageDirty=false;P.storageConfirmation=nil
                local limits=S.GetStorageLimits(S.db)
                for field,input in pairs(P.storageInputs) do
                    if input:GetText()~=tostring(limits[field]) then P.storageDirty=true;break end
                end
                P.storageApply:SetCaption(L("Применить лимиты"))
                P.storageMessage:SetText(P.storageDirty and L("Есть несохранённые лимиты. Нажми «Применить лимиты» или отмени правки.") or L("Изменения вступят в силу только после нажатия «Применить лимиты»."))
            end
        end)
        self.storageInputs[key]=e
    end
    label(w,L("Смерти: лимит подробных записей на игрока. Счётчик и последний случай обновляются и при заполнении."),414,-357,11,340)
    local rule=w:CreateTexture(nil,"ARTWORK");rule:SetPoint("TOPLEFT",w,"TOPLEFT",24,-416);rule:SetSize(730,1);rule:SetColorTexture(0.49,0.34,0.18,0.3)
    label(w,L("Личные заметки, метки, избранное, воспоминания и подтверждённые смерти автоматически не удаляются. Уменьшение архива сначала покажет, сколько наблюдений будет удалено."),24,-433,11,730)
    self.storageMessage=label(w,"",24,-478,12,730)
    self.storageCancel=button(w,L("Отменить правки"),24,-550,230,function() P:ResetStorageDraft() end)
    self.storageApply=button(w,L("Применить лимиты"),484,-550,270,function() P:ApplyStorageDraft() end)
    self:ResetStorageDraft();w:Hide()
end
function P:ShowStorage()
    self:BuildStorage()
    -- Reopening needs a fresh preview before any destructive confirmation.
    self.storageConfirmation=nil;self.storageApply:SetCaption(L("Применить лимиты"))
    if self.storageDirty then self.storageMessage:SetText(L("Есть несохранённые лимиты. Нажми «Применить лимиты» или отмени правки.")) end
    self:SyncStorage();self:ActivatePrimaryWindow(self.storage);self.storage:Show()
end

-- A separate, non-targetable example. Even if a real player has the example
-- name, neither the live delivery path nor that player's dossier is touched.
function P:ShowDemo()
    if not self.demoWindow then
        local w=window(L("GANKMARK  /  ПРИМЕР ТРЕВОГИ"),458,348)
        self.demoWindow=w
        label(w,L("Вымышленная встреча. В журнале ничего не изменится."),18,-43,11,418)
        local function page(title)
            local f=CreateFrame("Frame",nil,w)
            f:SetSize(420,204);f:SetPoint("TOPLEFT",w,"TOPLEFT",19,-85)
            label(f,title,0,0,14,420):SetTextColor(0.47,0.17,0.08)
            return f
        end
        local alert=page(L("1 / 2     Тебя выбрали целью"))
        local dossier=page(L("2 / 2     Досье противника"))
        local name=L("Ворон Тихий")
        local back=button(w,L("< К тревоге"),19,-302,119,function()
            P:ShowDemo()
        end)
        local replay=button(w,L("Пример повтора"),146,-302,154,function() S.Command("replay demo") end)
        local home=button(w,L("К настройкам"),308,-302,131,function()
            P:BuildSettings();P:SelectTab("home");P.settings:Show();P:Sync()
        end)
        local b=CreateFrame("Frame",nil,alert,"BackdropTemplate")
        b:SetSize(420,96);b:SetPoint("TOPLEFT",alert,"TOPLEFT",0,-32)
        b:SetBackdrop({bgFile=white,edgeFile=white,edgeSize=1})
        b:SetBackdropColor(0.09,0.07,0.045,1);b:SetBackdropBorderColor(0.68,0.48,0.22,1)
        local demo={banner=b,bannerContext={groupNames={}},alert=alert,dossier=dossier,
            name=name,home=home,back=back,replay=replay}
        self.demoView=demo
        S.AlertCard.Build(demo,b,label)
        demo.open=button(b,L("Досье >"),324,-27,84,function()
            alert:Hide();dossier:Show();back:Show()
        end)
        demo.open:SetActive(true)
        label(alert,L("Нажми «Досье», чтобы увидеть прошлые встречи. Твоя текущая цель останется прежней."),0,-158,12,415)
        demo.dossierName=label(dossier,name,0,-31,17,404)
        local function entry(y,when,what,current)
            local bar=dossier:CreateTexture(nil,"ARTWORK")
            bar:SetSize(3,19);bar:SetPoint("TOPLEFT",dossier,"TOPLEFT",0,-y)
            if current then bar:SetColorTexture(0.17,0.43,0.42,1)
            else bar:SetColorTexture(0.65,0.24,0.12,1) end
            label(dossier,when,12,-y-2,11,103)
            label(dossier,what,118,-y-2,12,302)
        end
        entry(63,L("Сейчас"),L("Выбрал тебя целью"),true)
        entry(92,L("8 дней назад"),L("Убил тебя в Тернистой долине"))
        entry(121,L("12 дней назад"),L("Убил тебя в Танарисе"))
        label(dossier,L("Игра подтвердила две прошлые смерти. Сейчас известно только то, что противник выбрал тебя целью."),0,-158,12,418)
    end
    local demo=self.demoView
    local now=S.Memory and S.Memory.WallNow and S.Memory.WallNow()
    S.AlertCard.Paint(demo,L("ЦЕЛЯТСЯ В ТЕБЯ"),demo.name,5,nil,{
        name=demo.name,kind="target",targetsMe=true,level=57,classFile="ROGUE",rangeText="10-20",motion="in",
        knownKiller={count=2,lastAt=now and now-8*86400,zone=L("Тернистая долина")},
    })
    demo.dossier:Hide();demo.back:Hide();demo.alert:Show()
    self.demoWindow:Show()
end

-- Combine roster and warning policy before the command's single refresh.
-- An explicit silent profile always wins, even when restoring the full roster.
local function questing(useBackground)
    if S.db.profile~="silent" then S.db.profile=useBackground and "danger" or "all" end
    S.Command(useBackground and "background on" or "background off")
end
function P:SyncHome()
    if not self.homeProfiles or not S.db then return end
    self.homeQuesting:SetActive(S.db.background and S.db.profile~="all")
    self.homeFull:SetActive(not S.db.background and S.db.profile~="danger")
    for profile,b in pairs(self.homeProfiles) do
        local selected=S.db.profile==profile;b:SetActive(selected)
        b.description:SetTextColor(selected and 0.96 or 0.36,selected and 0.88 or 0.29,selected and 0.72 or 0.21)
    end
    self.homeBackground:SetCaption(S.db.background and L("В фоне: только важное / вернуть список") or L("Обычный список / перейти в фон"))
    self.homeBackground:SetActive(S.db.background)
    self.homeBackgroundHelp:SetText(not S.db.enabled and L("Наблюдение выключено. Профиль и вид окна сохранятся, но новые встречи сейчас не записываются.")
        or S.db.background and L("Обычные встречи скрыты с экрана. Важные игроки остаются в списке; тревоги зависят от выбранного профиля.")
        or L("Список показывает доступных игроков. Фон оставляет на экране только важное и не прерывает наблюдение."))
    self.homeObservation:SetCaption(S.db.enabled and L("Наблюдение: вкл") or L("Наблюдение: выкл"));self.homeObservation:SetActive(S.db.enabled)
end
function P:SetPreviewFeedback(kind,value)
    self.previewFeedback=self.previewFeedback or {};self.previewFeedback[kind]={text=value,untilAt=S.Now()+6}
    if kind=="sound" and self.soundStatus then self.soundStatus:SetText(value)
    elseif kind=="banner" and self.bannerFeedback then self.bannerFeedback:SetText(value) end
end
function P:GetPreviewFeedback(kind)
    local entry=self.previewFeedback and self.previewFeedback[kind]
    if entry and S.Now()<entry.untilAt then return entry.text end
end
function P:PreviewAlertCard()
    if not S.Alerts then return end
    local ok=S.Alerts:PreviewBanner()
    self:SetPreviewFeedback("banner",ok and L("Пример показан. Сними закрепление, чтобы переместить его.") or L("Пример недоступен во время паузы или действующего предупреждения."))
end
function P:PreviewCategorySound(category)
    local ok,reason
    if S.Alerts then ok,reason=S.Alerts:PreviewSound(category) end
    local message
    if ok then message=L("Прослушивание: ")..(S.Alerts:CategoryLabel(category))
    elseif reason=="off" then message=L("Для этого события выбран режим «Без звука».")
    elseif not S.db.sound then message=L("Общий звук выключен. Включи его кнопкой выше.")
    elseif S.Context and S.Context:Muted() then message=L("Прослушивание на паузе: ")..S.Context:Status()
    else message=L("Звук недоступен. Проверь выбранный канал и громкость игры.") end
    self:SetPreviewFeedback("sound",message)
end
function P:BuildSettings()
    if self.settings then return end
    local w=window("GANKMARK  /  "..S.VERSION,604,552);self.settings=w
    -- Keep the book's dark cover across the header. The opaque paper and
    -- binding use explicit layers above the backdrop and below the labels.
    local function inlay(x,y,width,height,r,g,b)
        local texture=w:CreateTexture(nil,"BORDER")
        texture:SetPoint("TOPLEFT",w,"TOPLEFT",x,-y);texture:SetSize(width,height)
        texture:SetColorTexture(r,g,b,1)
        return texture
    end
    w:SetBackdropColor(0.94,0.89,0.77,1)
    w:SetBackdropBorderColor(0.60,0.42,0.19,1)
    inlay(2,2,600,67,0.16,0.12,0.08)
    inlay(2,69,163,443,0.84,0.76,0.60)
    inlay(165,69,2,443,0.72,0.61,0.43)
    inlay(2,512,600,1,0.70,0.57,0.37)
    w.panelTitle:SetTextColor(1,0.91,0.74);S.Font(w.panelTitle,16)
    w.panelClose:ClearAllPoints();w.panelClose:SetPoint("TOPLEFT",w,"TOPLEFT",556,-18)
    w.panelClose:SetActive(true)
    w:SetScript("OnHide",function() if P.historyAction=="forget" then P.historyPrompt:Hide() end end)
    self.settingsStatus=label(w,"",18,-42,11,368)
    self.settingsStatus:SetTextColor(0.93,0.80,0.56)
    self.draftsShortcut=button(w,"",245,-12,142,function() P:ShowDrafts() end)
    self.draftsShortcut:SetActive(true);self.draftsShortcut:Hide()
    self.pauseQuick=button(w,"",397,-12,148,function()
        local paused=S.Context.snoozeUntil and S.Context.snoozeUntil>S.Now()
        S.Command(paused and "snooze 0" or "snooze 5")
    end)
    self.pauseQuick:SetActive(true)
    self.tabs,self.tabButtons={},{}
    local definitions={{"home",L("Главное")},{"observe",L("Наблюдение")},{"window",L("Окно и бой")},{"alerts",L("Тревоги")},{"blacklist",L("Люди и метки")},{"data",L("Журнал и данные")},{"language",L("Язык и новости")}}
    for i,def in ipairs(definitions) do
        local key=def[1]
        local tab=CreateFrame("Frame",nil,w);tab:SetSize(410,418);tab:SetPoint("TOPLEFT",w,"TOPLEFT",174,-84)
        self.tabs[key]=tab
        self.tabButtons[key]=button(w,def[2],18,-84-(i-1)*33,138,function() P:SelectTab(key) end)
    end
    self.controlsHelp=button(w,L("Управление списком"),18,-320,138,function()
        if GameTooltip then GameTooltip:SetOwner(P.controlsHelp,"ANCHOR_RIGHT");GameTooltip:SetText(L("Управление списком"));GameTooltip:AddLine(P.controlsHelp.helpBody,0.92,0.87,0.75,true);GameTooltip:Show() end
    end)
    self.controlsHelp.helpBody=L("ЛКМ: выбрать цель\nПКМ: опасная метка\nShift+ПКМ: личная пометка\nAlt+ПКМ: досье\nCtrl+ПКМ: действия и уведомления\nКолесо: страницы списка")
    self.journalShortcut=button(w,L("Полевой журнал"),18,-357,138,function() S.Command("journal") end)
    self.mapShortcut=button(w,L("Карта встреч"),18,-395,138,function() S.Command("map") end)
    self.statisticsButton=button(w,L("Статистика"),18,-433,138,function() S.Command("stats") end)
    self.diagnoseShortcut=button(w,L("Диагностика"),18,-471,138,function() S.Command("diagnose") end)
    label(w,L("Настройки сохраняются сразу. Размеры в бою изменятся после его окончания."),18,-526,10,566)
    local t=self.tabs.home
    self.homeReplay=button(t,L("Повтор за 30 с"),0,0,196,function() S.Command("replay") end)
    self.homeReplay.helpBody=L("Кто был в поле зрения и когда тебя взяли в цель. Открой повтор и нажми «Пример», чтобы попробовать.")
    self.homeReplay:SetActive(true)
    self.homeDemo=button(t,L("Пример тревоги >"),208,0,196,function() P:ShowDemo() end)
    self.homeDemo:SetActive(false)
    self.homeQuesting=button(t,L("Спокойная прокачка"),0,-37,196,function() questing(true) end)
    self.homeQuesting.helpBody=L("Перейти в фон и оставить только важные тревоги. Если выбран тихий журнал, тревоги останутся выключены.")
    self.homeFull=button(t,L("Полный список"),208,-37,196,function() questing(false) end)
    self.homeFull.helpBody=L("Вернуть обычный список и все тревоги. Если выбран тихий журнал, тревоги останутся выключены.")
    self.homeGuard=button(t,L("Дозор"),0,-74,76,function() P:ShowGuard() end)
    self.homeRivals=button(t,L("Личные счёты"),82,-74,106,function() S.Command("rivals") end)
    self.homeRecent=button(t,L("Недавние"),194,-74,86,function() P:ShowRecentAlerts() end)
    self.homeSession=button(t,L("Итоги вылазки"),286,-74,118,function() S.Command("session") end)
    self.homeProfiles={}
    for i,definition in ipairs({
        {"all","Все предупреждения","Новые встречи, возвраты и важные события."},
        {"danger","Только важное","Те, кто целится в тебя, опасные метки и важные события."},
        {"silent","Тихий журнал","Без звука и баннеров. Запись работает по твоим настройкам."},
    }) do
        local profile=definition[1]
        local b=button(t,L(definition[2]),0,-114-(i-1)*61,404,function() S.Command("profile "..profile);P:SyncHome() end)
        b:SetHeight(55);b.label:ClearAllPoints();b.label:SetPoint("TOPLEFT",b,"TOPLEFT",12,-5);b.label:SetWidth(380);b.label:SetJustifyH("LEFT");S.Font(b.label,13)
        b.description=label(b,L(definition[3]),12,-24,11,380);b.description:SetHeight(28)
        local stripe=b:CreateTexture(nil,"ARTWORK")
        stripe:SetPoint("TOPLEFT",b,"TOPLEFT",0,0);stripe:SetSize(4,53)
        if profile=="all" then stripe:SetColorTexture(0.17,0.43,0.42,1)
        elseif profile=="danger" then stripe:SetColorTexture(0.65,0.24,0.12,1)
        else stripe:SetColorTexture(0.44,0.38,0.29,1) end
        self.homeProfiles[profile]=b
    end
    self.homeBackground=button(t,"",0,-301,404,function() S.Command("background");P:SyncHome() end)
    self.homeBackgroundHelp=label(t,"",0,-337,11,404)
    self.homeObservation=button(t,"",0,-385,196,function() S.Command(S.db.enabled and "off" or "on");P:SyncHome() end)
    self.homeAlertSettings=button(t,L("Настроить тревоги >"),208,-385,196,function() P:SelectTab("alerts") end)
    t=self.tabs.observe
    label(t,L("Доступные противники"),0,0,15)
    self.observation=button(t,"",248,4,156,function() S.Command(S.db.enabled and "off" or "on") end)
    label(t,L("Ближайшие сверху. Потерявшие данные остаются серыми внизу списка. Ничего не удаляется из-за неизвестной дальности."),0,-30,11,404)
    self.plateMode=label(t,"",0,-69,12,404)
    button(t,L("Применить MAX"),0,-91,196,function() S.Command("range max") end)
    button(t,L("Вернуть пластины"),208,-91,196,function() S.Command("plates restore") end)
    self.rangeStatus=label(t,L("Дальность ограничивает клиент. Если видна только модель, а данных об игроке нет, он не появится в списке."),0,-133,11,404)
    self.quietBG=button(t,"",0,-195,404,function() S.Command("bg") end)
    self.quietBGHelp=label(t,"",0,-233,11,404)
    label(t,L("Поиск: имя, класс, заметка, метка"),0,-295,12)
    local e=CreateFrame("EditBox",nil,t,"BackdropTemplate");self.search=e
    e:SetBackdrop({bgFile=white,edgeFile=white,edgeSize=1});e:SetBackdropColor(0.97,0.93,0.81,1);e:SetBackdropBorderColor(0.5,0.38,0.22,0.5);S.Font(e,12);e:SetTextColor(0.25,0.19,0.12);e:SetTextInsets(6,6,0,0)
    e:SetSize(294,26);e:SetPoint("TOPLEFT",t,"TOPLEFT",6,-326);e:SetAutoFocus(false);e:SetMaxLetters(48)
    e:SetScript("OnEscapePressed",function(box) box:ClearFocus() end)
    e:SetScript("OnEnterPressed",function(box) box:ClearFocus() end)
    e:SetScript("OnTextChanged",function(box,user) if user then S.Features.SetFilter(box:GetText()) end end)
    button(t,L("Очистить"),312,-326,92,function() P.search:SetText("");S.Features.SetFilter("");P:Sync() end)
    label(t,L("Поиск меняет обычный список. В фоновом режиме он не скрывает опасности; текст поиска сохраняется."),0,-368,10,404)
    t=self.tabs.window
    label(t,L("Масштаб, режим и бой"),0,0,15)
    self.windowSections,self.windowSectionButtons={},{}
    for i,definition in ipairs({{"size",L("Размер и фон")},{"layout",L("Строки и бой")},{"minimap",L("Миникарта")}}) do
        local key=definition[1]
        local section=CreateFrame("Frame",nil,t);section:SetSize(404,314);section:SetPoint("TOPLEFT",t,"TOPLEFT",0,-78)
        self.windowSections[key]=section
        self.windowSectionButtons[key]=button(t,definition[2],(i-1)*138,-30,128,function() P:SelectWindowSection(key) end)
    end
    self.layoutStatus=label(t,"",0,-404,11,404)
    local section=self.windowSections.size
    self.scaleControl=slider(section,L("Масштаб окна"),0,0,404,60,160,"scale"," %")
    self.scale75=button(section,"75%",0,-46,128,function() S.Command("scale 75") end)
    self.scale100=button(section,"100%",138,-46,128,function() S.Command("scale 100") end)
    self.scale125=button(section,"125%",276,-46,128,function() S.Command("scale 125") end)
    label(section,L("Меньше — компактнее на экране; больше — легче читать. Ползунок даёт точный размер от 60 до 160%."),0,-86,11,404)
    self.backgroundMode=button(section,"",0,-130,404,function() S.Command("background") end)
    self.backgroundHelp=label(section,L("В фоне видны игроки с опасной меткой и те, кто выбрал тебя целью. Обычные встречи сохраняются в журнале."),0,-168,11,404)
    self.opacityControl=slider(section,L("Плотность фона"),0,-224,404,40,100,"opacity"," %")
    self.lock=button(section,"",0,-278,196,function() S.Command("lock") end)
    self.tooltips=button(section,"",208,-278,196,function() S.Command("tooltips") end)
    section=self.windowSections.layout
    self.presetBalanced=button(section,L("Баланс"),0,0,128,function() S.Command("preset balanced") end)
    self.presetMinimal=button(section,L("Минимум"),138,0,128,function() S.Command("preset minimal") end)
    self.presetLarge=button(section,L("Обзор"),276,0,128,function() S.Command("preset large") end)
    self.rowsControl=slider(section,L("Строки вне боя"),0,-44,196,3,S.MAX_ROWS,"rows")
    self.widthControl=slider(section,L("Ширина окна"),208,-44,196,340,520,"width"," px")
    self.compact=button(section,"",0,-92,196,function() S.Command("compact") end)
    self.autoHeight=button(section,"",208,-92,196,function() S.Command("autoheight") end)
    local combatRule=section:CreateTexture(nil,"ARTWORK");combatRule:SetPoint("TOPLEFT",section,"TOPLEFT",0,-135);combatRule:SetSize(404,1);combatRule:SetColorTexture(0.49,0.34,0.18,0.3)
    label(section,L("При входе в бой"),0,-148,12,196)
    self.combatRowsControl=slider(section,L("Строки в бою"),208,-148,196,3,S.MAX_ROWS,"combatrows")
    self.combatCompact=button(section,"",0,-170,196,function() S.Command("combatcompact") end)
    self.combatStatus=label(section,"",0,-214,11,404)
    button(section,L("Вернуть положение и размер"),0,-278,404,function() S.Command("reset") end)
    section=self.windowSections.minimap
    self.minimapToggle=button(section,"",0,0,404,function() S.Command("minimap") end)
    label(section,L("ЛКМ: свернуть или вернуть список\nПКМ: настройки / Shift+ЛКМ: журнал\nПеретаскивание ЛКМ: место вокруг миникарты"),0,-39,11,404)
    label(section,L("Ctrl+ЛКМ: недавние тревоги"),0,-86,11,404)
    self.minimapGapControl=slider(section,L("Отступ от миникарты"),0,-112,404,0,40,"minimapgap"," px")
    button(section,L("Вернуть положение значка"),0,-166,404,function() S.Command("minimap reset") end)
    button(section,L("Свернуть к миникарте"),0,-210,404,function() S.Command("minimize") end)
    label(section,L("В фоне наблюдение продолжается, а в списке остаются только актуальные угрозы. Настройки звука и тревог сохраняются."),0,-254,11,404)
    self:SelectWindowSection("size")
    t=self.tabs.alerts
    self.alertHeading=label(t,L("Только нужные предупреждения"),0,0,15)
    self.alertSections={};self.alertSectionButtons={}
    for i,definition in ipairs({{"rules",L("Правила")},{"guard",L("Дозор")},{"sounds",L("Звуки")},{"banner",L("Баннер")},{"history",L("Недавние")}}) do
        local key=definition[1]
        self.alertSectionButtons[key]=button(t,definition[2],(i-1)*82,-34,76,function() P:SelectAlertSection(key) end)
        local page=CreateFrame("Frame",nil,t);page:SetSize(404,346);page:SetPoint("TOPLEFT",t,"TOPLEFT",0,-80)
        self.alertSections[key]=page
    end
    if S.AlertHistory then S.AlertHistory:Build(self.alertSections.history,label,button) end
    self:BuildGuard(self.alertSections.guard)
    section=self.alertSections.rules
    self.profileAll=button(section,L("Все"),0,0,128,function() S.Command("profile all") end)
    self.profileDanger=button(section,L("Важные"),138,0,128,function() S.Command("profile danger") end)
    self.profileSilent=button(section,L("Без тревог"),276,0,128,function() S.Command("profile silent") end)
    self.profileStatus=label(section,"",0,-39,11,404)
    label(section,L("Сначала выбор тебя целью; затем ручные метки и прежние убийцы. Краткие потери данных не тревожат."),0,-66,11,404)
    self.warnKnownKillers=checkbox(section,L("Предупреждать о прежних убийцах"),0,-126,404,function()
        S.db.warnKnownKillers=not S.db.warnKnownKillers
        S.Refresh();P:Sync()
    end)
    self.observeStealth=checkbox(section,L("Наблюдать публичные события скрытности"),0,-160,404,function()
        S.db.observeStealth=not (S.db.observeStealth~=false);S.Refresh();P:Sync()
    end)
    self.warnStealth=checkbox(section,L("Предупреждать о замеченной скрытности"),0,-194,404,function()
        S.db.warnStealth=not (S.db.warnStealth~=false);S.Refresh();P:Sync()
    end)
    self.snooze=button(section,L("Пауза на 5 минут"),0,-242,196,function() S.Command("snooze 5") end)
    self.resumeAlerts=button(section,L("Продолжить тревоги"),208,-242,196,function() S.Command("snooze 0") end)
    label(section,L("Пауза глушит звук, баннеры и мигание. Список работает; тихий БГ имеет приоритет."),0,-286,11,404)
    section=self.alertSections.sounds
    self.sound=button(section,"",0,0,196,function() S.Command("sound") end)
    self.channel=button(section,"",208,0,196,function() S.Command("channel "..(S.db.soundChannel=="Master" and "SFX" or "Master")) end)
    self.categorySounds={}
    for i,definition in ipairs({{"new","Новый противник"},{"return","Повторная встреча"},{"watch","Метка или прежний убийца"},{"target","Выбрал тебя целью"},{"stealth","Замечена скрытность"},{"friendly","Знакомый союзник"}}) do
        local category=definition[1];local y=-40-(i-1)*36
        label(section,L(definition[2]),0,y-6,11,172)
        self.categorySounds[category]=button(section,"",180,y,134,function()
            if S.Alerts then S.Alerts:CycleSound(category);P:SyncAlerts() end
        end)
        self.categorySounds[category].helpBody=L("Нажимай для смены: короткий, предупреждение, тревожный или без звука. Кнопка «Слушать» проверяет выбранный сигнал.")
        self.soundPreviews=self.soundPreviews or {}
        self.soundPreviews[category]=button(section,L("Слушать"),324,y,80,function() P:PreviewCategorySound(category) end)
    end
    self.soundStatus=label(section,"",0,-258,11,404)
    button(section,L("Интервал -"),0,-291,196,function() S.Command("soundgap "..(S.db.soundGap-1)) end)
    button(section,L("Интервал +"),208,-291,196,function() S.Command("soundgap "..(S.db.soundGap+1)) end)
    label(section,L("Отдельный звук для каждого события. «Без звука» сохраняет баннер."),0,-325,11,404)
    section=self.alertSections.banner
    self.banners=button(section,"",0,0,196,function() S.Command("banners") end)
    self.alertLock=button(section,"",208,0,196,function()
        S.db.alertLocked=not (S.db.alertLocked~=false)
        if S.Alerts then S.Alerts:LayoutBanner(P.banner) end
        P:SyncAlerts()
    end)
    self.alertPreview=button(section,L("Показать пример"),0,-46,196,function() P:PreviewAlertCard() end)
    self.alertReset=button(section,L("Сбросить баннер"),208,-46,196,function()
        if S.Alerts then S.Alerts:ResetPlacement();P:SyncAlerts() end
    end)
    self.alertScaleControl=slider(section,L("Масштаб баннера"),0,-101,404,60,160,function(value)
        if S.Alerts then S.Alerts:SetScale(value/100) end
    end,"%")
    label(section,L("Положение у верхнего края"),0,-157,12,404)
    self.alertDocks={}
    for i,definition in ipairs({{"left",L("Слева")},{"center",L("По центру")},{"right",L("Справа")}}) do
        local side=definition[1]
        self.alertDocks[side]=button(section,definition[2],(i-1)*138,-181,128,function()
            if not S.Alerts then return end
            S.Alerts:Dock(side)
            if not P.banner or not P.banner:IsShown() then P:PreviewAlertCard() end
            P:SyncAlerts()
        end)
    end
    label(section,L("Сними закрепление и перетащи пример за свободное место. Кнопка досье сохраняет своё действие."),0,-228,11,404)
    self.bannerFeedback=label(section,L("Пример скрывается через 30 секунд. Настоящее предупреждение заменит его."),0,-288,11,404)
    self:SelectAlertSection("rules")
    t=self.tabs.blacklist
    label(t,L("Люди, которых ты запомнил"),0,0,15)
    label(t,L("Виделись, часто встречаетесь, выбирал тебя целью — метки из истории. Приятель, помогал и соперник — твои отметки в досье."),0,-30,11,404)
    self.openFavorites=button(t,L("Избранное"),0,-88,196,function() S.Command("favorites") end)
    self.currentPerson=button(t,L("Досье текущей цели"),208,-88,196,function() S.OpenCurrentPerson() end)
    button(t,L("Все знакомые"),0,-128,196,function() S.Book:Open() end)
    button(t,L("Заметка о цели"),208,-128,196,function() S.Command("note") end)
    self.rememberDeaths=button(t,"",0,-180,404,function() S.Command("deaths");P:Sync() end)
    self.socialStatus=label(t,"",0,-222,12,404)
    self.socialDetail=label(t,"",0,-249,11,404)
    self.openBlacklist=button(t,L("Ручной чёрный список"),0,-330,196,function() S.Book:Open(nil,true) end)
    self.openPeople=button(t,L("Уведомления об игроке"),208,-330,196,function() if S.People then S.People.Open() end end)
    label(t,L("История смерти может напомнить о прежнем убийце. Это не новая атака и не ЧС. Настройка — в разделе «Тревоги»."),0,-372,10,404)
    t=self.tabs.data
    label(t,L("Встречи и личные заметки"),0,0,15)
    button(t,L("Журнал встреч"),0,-40,196,function() S.Book:Open() end)
    self.openStorage=button(t,L("Хранение >"),208,-40,196,function() P:ShowStorage() end)
    self.remember=button(t,"",0,-82,404,function() S.Command("remember") end)
    label(t,L("Наблюдения можно не сохранять. Личные записи, отношения, избранное и ручные метки сохраняются отдельно."),0,-125,11,404)
    self.archiveStatus=label(t,"",0,-166,12,404)
    self.archiveDetail=label(t,"",0,-186,11,404)
    self.bookExample=button(t,L("Пример журнала"),0,-224,196,function() S.Command("booktest") end)
    self.openMap=button(t,L("Карта встреч"),208,-224,196,function() if S.MapUI then S.MapUI:Open() end end)
    self.recollectionStatus=label(t,"",0,-260,11,404)
    self.retentionControl=slider(t,L("Память снимка"),0,-294,264,5,120,"retention",L(" с"))
    self.retentionStatus=self.retentionControl.value
    self.retentionMinute=button(t,L("1 минута"),276,-306,128,function() S.Command("retention 60") end)
    label(t,L("Серая строка — последний снимок без свежих данных. Выбор цели отключён. Этот срок не удаляет досье из архива."),0,-350,11,404)
    t=self.tabs.language
    label(t,L("Язык интерфейса"),0,0,15)
    label(t,L("Автоматически: русский для клиента ruRU, английский для остальных. Выбор сохраняется для всех персонажей аккаунта."),0,-34,11,404)
    self.languageButtons={}
    for i,definition in ipairs({{"auto",L("Автоматически")},{"ruRU","Русский"},{"enUS","English"}}) do
        local preference=definition[1]
        self.languageButtons[preference]=button(t,definition[2],(i-1)*138,-93,128,function()
            if S.Locale then S.Locale:SetPreference(preference);P:SyncLanguage() end
        end)
    end
    self.languageStatus=label(t,"",0,-139,11,404)
    self.languageReload=button(t,L("Применить и перезагрузить UI"),0,-187,404,function()
        if S.Locale and S.Locale:Pending() then S.Locale:Reload();P:SyncLanguage() end
    end)
    label(t,L("Имена, гильдии, твои записи и названия мест в сохранённой истории не переводятся и не меняются."),0,-232,11,404)
    local newsRule=t:CreateTexture(nil,"ARTWORK");newsRule:SetPoint("TOPLEFT",t,"TOPLEFT",0,-286);newsRule:SetSize(404,1);newsRule:SetColorTexture(0.49,0.34,0.18,0.3)
    self.whatsNew=button(t,L("Что нового"),0,-307,404,function()
        if S.WhatsNew then S.WhatsNew:Show();P:SyncLanguage() end
    end)
    label(t,L("Краткие изменения текущей версии. Новости открываются только по твоему нажатию."),0,-350,11,404)
    self:SelectTab("home");self:SyncHome();w:Hide()
end
function P:SyncLanguage()
    if not self.languageButtons then return end
    local preference=S.Locale and S.Locale:Preference() or "auto"
    for key,b in pairs(self.languageButtons) do b:SetActive(key==preference) end
    local pending=S.Locale and S.Locale:Pending()
    local active=S.Locale and S.Locale.active or "ruRU"
    if pending then
        self.languageStatus:SetText(S.Combat() and L("Язык выбран. Применить его можно после боя кнопкой ниже.") or L("Язык выбран. Нажми кнопку ниже, чтобы перезагрузить интерфейс и применить его."))
    else
        self.languageStatus:SetText(L("Сейчас: ")..(active=="ruRU" and "Русский" or "English"))
    end
    self.languageReload:SetCaption(pending and (S.Combat() and L("Применение доступно после боя") or L("Применить и перезагрузить UI")) or L("Выбранный язык уже применён"))
    if pending and not S.Combat() and self:DraftCount()>0 then
        self.languageStatus:SetText(L("Сначала сохрани или отмени правки. Язык применится после перезагрузки."))
        self.languageReload:SetCaption(L("Открыть черновики"))
    end
    self.languageReload:SetActive(pending and not S.Combat())
    local unread=S.WhatsNew and S.WhatsNew:Unread()
    self.whatsNew:SetCaption(unread and L("Что нового / новая версия") or L("Что нового"))
    self.tabButtons.language:SetCaption(unread and L("Язык и новости *") or L("Язык и новости"))
end
local function counted(n,one,few,many)
    if S.Locale and S.Locale.active=="enUS" then return n.." "..(n==1 and one or many) end
    local last=n%100
    if last>=11 and last<=14 then return n.." "..many end
    last=n%10
    return n.." "..(last==1 and one or (last>=2 and last<=4 and few or many))
end
function P:UpdateArchiveStatus()
    if not self.archiveStatus then return end
    local stats=S.Memory and S.Read(S.Memory.StorageStats)
    if type(stats)~="table" then
        self.archiveStatus:SetText(L("Архив готовится к наблюдению"))
        self.archiveDetail:SetText("");return
    end
    local people=math.max(0,math.floor(S.Number(stats.people) or 0))
    local events=math.max(0,math.floor(S.Number(stats.events) or 0))
    local unsaved=math.max(0,math.floor(S.Number(stats.unsavedActive) or 0))
    self.archiveStatus:SetText(L("Архив: ")..counted(people,L("имя"),L("имени"),L("имён")).." / "..counted(events,L("запись"),L("записи"),L("записей")))
    if unsaved>0 then
        self.archiveDetail:SetText(L("Сейчас не помещаются в архив: ")..unsaved..L(". Живой список показывает всех."))
        self.archiveDetail:SetTextColor(0.52,0.25,0.12)
    else
        local limits=S.GetStorageLimits(S.db)
        self.archiveDetail:SetText(L("Лимиты: имена — ")..storageLimit(limits.people)..L(" / события — ")..storageLimit(limits.events))
        self.archiveDetail:SetTextColor(0.42,0.35,0.25)
    end
end
function P:UpdateSocialStatus()
    if not self.rememberDeaths then return end
    local enabled=S.db.rememberDeaths~=false
    self.rememberDeaths:SetCaption(L("Запоминать, кто убивал тебя: ")..(enabled and L("вкл") or L("выкл")))
    self.rememberDeaths:SetActive(enabled)
    local status,detail
    if S.SocialCapture then status,detail=S.Read(S.SocialCapture.Status) end
    self.socialStatus:SetText(S.Text(status) or L("Память о PvP недоступна"))
    self.socialDetail:SetText(S.Text(detail) or L("Метки встреч и личные отношения доступны. Для отметки смерти нужны подтверждённые данные клиента."))
end
function P:SyncHeader()
    local count=self:DraftCount()
    if count~=self.headerDraftCount then
        self.headerDraftCount=count
        if count>0 then
            self.draftsShortcut:SetCaption(string.format(L("Черновики (%d)"),count))
            self.draftsShortcut:Show()
        else self.draftsShortcut:Hide() end
    end
    local paused=S.Context.snoozeUntil and S.Context.snoozeUntil>S.Now()
    self.pauseQuick:SetCaption(paused and L("Продолжить тревоги") or L("Пауза на 5 минут"))
    if paused or (S.db.enabled and S.db.profile~="silent" and not S.Context.quiet) then self.pauseQuick:Show()
    else self.pauseQuick:Hide() end
    local status=S.Context:Status()..(S.Context.visibilityPending and L(" / видимость изменится после боя") or "")
    if status~=self.headerStatus then self.headerStatus=status;self.settingsStatus:SetText(status) end
end
function P:Sync()
    if not self.settings then return end
    self:SyncLanguage()
    self:SyncHome()
    self:SyncHeader()
    if self.storage and self.storage:IsShown() then self:SyncStorage() end
    self:SyncAlerts()
    local mode=S.db.rangeMode=="max" and "MAX" or tostring(S.db.range)
    self.observation:SetCaption(S.db.enabled and L("Наблюдение: вкл") or L("Наблюдение: выкл"))
    self.observation:SetActive(S.db.enabled)
    local plateMode=S.db.managePlates and L("Пластины настраивает Gankmark / запрос дальности ")..mode
        or L("Пластины настраиваешь ты")
    if S.Detection and S.Detection.disabled then plateMode=L("Клиент заблокировал настройку пластин")
    elseif S.Detection and S.Detection.pending then
        plateMode=S.db.managePlates and L("После боя Gankmark настроит пластины")
            or L("После боя вернутся твои настройки пластин")
    end
    self.plateMode:SetText(plateMode)
    local profile=S.db.profile
    self.profileAll:SetCaption(L("Все"))
    self.profileDanger:SetCaption(L("Важные"))
    self.profileSilent:SetCaption(L("Без тревог"))
    self.profileAll:SetActive(profile=="all");self.profileDanger:SetActive(profile=="danger");self.profileSilent:SetActive(profile=="silent")
    self.profileStatus:SetText(profile=="silent" and L("Активно: тихое наблюдение") or S.db.background and L("Фон: только важные предупреждения") or profile=="all" and L("Активно: все предупреждения") or (S.db.warnKnownKillers and L("Активно: цели, ручные метки и прежние убийцы") or L("Активно: чёрный список и те, кто целится в тебя")))
    self.backgroundMode:SetCaption(S.db.background and L("Фоновый режим: вкл / только угрозы") or L("Фоновый режим: выкл / обычный список"))
    self.backgroundMode:SetActive(S.db.background)
    self.minimapToggle:SetCaption(S.db.minimap and L("Значок у миникарты: вкл") or L("Значок у миникарты: выкл"))
    self.minimapToggle:SetActive(S.db.minimap)
    self.minimapGapControl:Sync(S.db.minimapRadius)
    self.backgroundHelp:SetText(S.db.warnKnownKillers and L("В фоне видны ручные метки, те, кто выбрал тебя целью, и замеченные снова прежние убийцы. История не означает новую атаку.") or L("В фоне видны игроки с опасной меткой и те, кто выбрал тебя целью. Обычные встречи сохраняются в журнале."))
    self.snooze:SetActive(S.Context.snoozeUntil and S.Now()<S.Context.snoozeUntil or false)
    self.warnKnownKillers:SetChecked(S.db.warnKnownKillers==true)
    self.observeStealth:SetChecked(S.db.observeStealth~=false)
    self.warnStealth:SetChecked(S.db.warnStealth~=false)
    self.sound:SetCaption(S.db.sound and L("Звук: вкл") or L("Звук: выкл"));self.sound:SetActive(S.db.sound==true)
    self.compact:SetCaption(S.LayoutValue("compact") and L("Вид: компактный") or L("Вид: полный"));self.compact:SetActive(S.LayoutValue("compact"))
    self.lock:SetCaption(S.db.locked and L("Окно закреплено") or L("Окно подвижно"));self.lock:SetActive(S.db.locked)
    self.autoHeight:SetCaption(S.LayoutValue("autoHeight") and L("Автовысота: вкл") or L("Автовысота: выкл"));self.autoHeight:SetActive(S.LayoutValue("autoHeight"))
    self.quietBG:SetCaption(L("Не мешать на БГ: ")..(S.db.quietBG and L("вкл") or L("выкл")))
    self.quietBG:SetActive(S.db.quietBG)
    self.quietBGHelp:SetText(S.db.quietBG and L("На поле боя окно и тревоги скрыты. Встречи записываются, если наблюдение включено. После выхода вернётся обычный режим.")
        or L("На поле боя действуют обычные настройки списка и тревог. Включи режим выше, чтобы аддон не отвлекал на БГ."))
    self.banners:SetCaption(L("Баннеры: ")..(S.db.banners and L("вкл") or L("выкл")));self.banners:SetActive(S.db.banners)
    self.tooltips:SetCaption(L("Подсказки: ")..(S.db.tooltips and L("вкл") or L("выкл")));self.tooltips:SetActive(S.db.tooltips)
    self.channel:SetCaption(L("Канал: ")..(S.db.soundChannel=="Master" and L("общий") or L("эффекты")))
    local feedback=self:GetPreviewFeedback("sound")
    self.soundStatus:SetText(feedback or (L("Пауза между звуками: ")..S.db.soundGap..L(" с. Защита от частых повторений.")))
    self.remember:SetCaption(L("Сохранять наблюдения после выхода: ")..(S.db.rememberJournal and L("да") or L("нет")));self.remember:SetActive(S.db.rememberJournal)
    local recollections=S.db.recollections and S.db.recollections.entries or {}
    self.recollectionStatus:SetText(L("Твоих записей: ")..#recollections..L(". Добавить: досье / Мои записи."))
    self.retentionControl:Sync(S.db.retention or 60)
    self.retentionMinute:SetActive(S.db.retention==60)
    if self.activeTab=="data" then self:UpdateArchiveStatus() end
    self:UpdateSocialStatus()
    self.combatCompact:SetCaption(S.LayoutValue("combatCompact") and L("Бой: компактный") or L("Бой: полный"));self.combatCompact:SetActive(S.LayoutValue("combatCompact"))
    self.combatStatus:SetText(L("В бою показано строк: ")..S.LayoutValue("combatRows")..L(". Остальные игроки доступны на следующих страницах."))
    -- Preserve a trailing space while typing a full name. The model uses a
    -- trimmed query; writing it back every tick would join the two names.
    if S.CleanText(self.search:GetText(),96)~=S.db.filter then self.search:SetText(S.db.filter) end
    self.rowsControl:Sync(S.LayoutValue("rows"));self.widthControl:Sync(S.LayoutValue("width"))
    self.scaleControl:Sync(S.LayoutValue("scale")*100);self.opacityControl:Sync(S.db.opacity*100)
    local scale=S.LayoutValue("scale")
    self.scale75:SetActive(math.abs(scale-0.75)<0.001);self.scale100:SetActive(math.abs(scale-1)<0.001);self.scale125:SetActive(math.abs(scale-1.25)<0.001)
    self.combatRowsControl:Sync(S.LayoutValue("combatRows"))
    local function preset(rows,width,compact,combatRows,combatCompact)
        return S.LayoutValue("rows")==rows and S.LayoutValue("width")==width and S.LayoutValue("compact")==compact
            and S.LayoutValue("combatRows")==combatRows and S.LayoutValue("combatCompact")==combatCompact and S.LayoutValue("autoHeight")
    end
    self.presetBalanced:SetActive(preset(6,380,false,3,true));self.presetMinimal:SetActive(preset(3,340,true,3,true));self.presetLarge:SetActive(preset(8,460,false,6,false))
    self.layoutStatus:SetText(S.UI.pending and L("Выбранный вид сохранён и применится после боя.")
        or (S.UI.appliedScale and S.UI.appliedScale<S.db.scale-0.005 and (L("Под размер экрана: ")..math.floor(S.UI.appliedScale*100+0.5)..L("% (выбрано ")..math.floor(S.db.scale*100+0.5).."%).") or ""))
end
local function noteLength(value)
    if S.NoteLength then return S.NoteLength(value) end
    local _,n=(value or ""):gsub("[^\128-\191]","");return n
end
function P:CaptureNoteDraft()
    if not self.noteTarget or not self.noteDraft or not self.noteEdit then return end
    self.noteDraft.text=self.noteEdit:GetText() or ""
    self.noteDraft.cursor=S.Number(S.Read(self.noteEdit.GetCursorPosition,self.noteEdit))
    self.noteDrafts=self.noteDrafts or {}
    local d=self.noteDraft
    if d.text~=d.baseText or d.watched~=d.baseWatched or d.watchTouched then self.noteDrafts[self.noteTarget]=d
    else self.noteDrafts[self.noteTarget]=nil end
end
function P:UpdateNoteStatus()
    if not self.noteDraft then return end
    self:CaptureNoteDraft()
    local count=noteLength(self.noteEdit:GetText());local limit=S.NOTE_LIMIT or 400
    local _,lines=(self.noteEdit:GetText() or ""):gsub("\n","")
    local height=S.Number(S.Read(self.noteEdit.GetStringHeight,self.noteEdit))
    self.noteEdit:SetHeight(math.max(130,height and height+8 or (lines+math.ceil(count/42)+1)*18))
    self.noteCount:SetText(count.." / "..limit)
    self.noteCount:SetTextColor(count>limit and 0.72 or 0.42,count>limit and 0.16 or 0.35,count>limit and 0.10 or 0.25)
    local changed=self.noteDraft.text~=self.noteDraft.baseText or self.noteDraft.watched~=self.noteDraft.baseWatched or self.noteDraft.watchTouched
    self.noteStatus:SetText(count>limit and (L("Сократи на ")..(count-limit)..L(" знаков перед сохранением.")) or (changed and L("Есть несохранённые правки. Закрытие сохранит черновик до выхода из игры.") or L("Все правки сохранены. Enter — новая строка; Ctrl+Enter — сохранить.")))
    self:RefreshNoteMark()
end
function P:SaveNote()
    if not self.noteDraft or not self.noteTarget then return end
    self:CaptureNoteDraft()
    if noteLength(self.noteDraft.text)>(S.NOTE_LIMIT or 400) then self:UpdateNoteStatus();return end
    local name,d=self.noteTarget,self.noteDraft
    -- Only fields edited here are applied. An unrelated live update or direct
    -- mark change must not be reverted by saving an untouched editor.
    if d.text~=d.baseText then S.Features.SetNote(name,d.text) end
    if (d.watchTouched or d.watched~=d.baseWatched) and d.watched~=(S.db.watchlist[name]==true) then
        -- Suppress the current automatic episode before ToggleWatch can refresh
        -- the roster. Forget may also remove membership on some integrations.
        if not d.watched and S.db.watchlist[name]==true and S.Blacklist and type(S.Blacklist.Forget)=="function" then S.Blacklist.Forget(name) end
        if d.watched~=(S.db.watchlist[name]==true) then S.Features.ToggleWatch({name=name}) end
    end
    d.text=S.db.notes[name] or "";d.baseText=d.text;d.watched=S.db.watchlist[name]==true;d.baseWatched=d.watched;d.watchTouched=nil
    self.noteDrafts[name]=nil;self.noteLoading=true;self.noteEdit:SetText(d.text);self.noteLoading=false
    self.noteEdit:ClearFocus();self.noteWindow:Hide();if S.Refresh then S.Refresh() end
end
function P:DiscardNoteDraft()
    if not self.noteTarget then return end
    local name=self.noteTarget
    self.noteDrafts[name]=nil
    self.noteDraft={text=S.db.notes[name] or "",baseText=S.db.notes[name] or "",watched=S.db.watchlist[name]==true,baseWatched=S.db.watchlist[name]==true}
    self.noteLoading=true;self.noteEdit:SetText(self.noteDraft.text);self.noteLoading=false
    self:UpdateNoteStatus();self.noteEdit:ClearFocus();self.noteWindow:Hide()
end
function P:ShowNote(name)
    if not S.ValidName(name) then return end
    self.noteDrafts=self.noteDrafts or {}
    self:CaptureNoteDraft()
    if self.noteWindow and self.noteWindow:IsShown() and self.noteTarget==name then self:UpdateNoteStatus();if self.noteWindow.Raise then self.noteWindow:Raise() end;return end
    if not self.noteWindow then
        local w=window(L("GANKMARK / ЛИЧНАЯ ЗАМЕТКА"),480,386,true);self.noteWindow=w
        w:SetFrameStrata("FULLSCREEN_DIALOG")
        self.noteName=label(w,"",18,-48,14,432)
        label(w,L("Что важно помнить об этом игроке"),18,-83,12,432)
        local paper=CreateFrame("Frame",nil,w,"BackdropTemplate");self.notePaper=paper
        paper:SetSize(432,148);paper:SetPoint("TOPLEFT",w,"TOPLEFT",24,-108)
        paper:SetBackdrop({bgFile=white,edgeFile=white,edgeSize=1});paper:SetBackdropColor(0.97,0.93,0.81,1);paper:SetBackdropBorderColor(0.5,0.38,0.22,0.5)
        local scroll=CreateFrame("ScrollFrame",nil,paper,"UIPanelScrollFrameTemplate");self.noteScroll=scroll
        scroll:SetSize(396,130);scroll:SetPoint("TOPLEFT",paper,"TOPLEFT",9,-9)
        local e=CreateFrame("EditBox",nil,scroll);self.noteEdit=e
        e:SetSize(390,130);e:SetAutoFocus(false);e:SetMultiLine(true);e:SetMaxLetters((S.NOTE_LIMIT or 400)*4)
        S.Font(e,13);e:SetTextColor(0.25,0.19,0.12);e:SetTextInsets(2,2,2,2)
        scroll:SetScrollChild(e)
        e:SetScript("OnTextChanged",function(box)
            if P.noteLoading then return end
            P:UpdateNoteStatus()
        end)
        e:SetScript("OnCursorChanged",function(_,_,y,_,height)
            if not scroll.GetVerticalScroll or not scroll.SetVerticalScroll then return end
            y=S.Number(y);height=S.Number(height) or 16;if not y then return end
            local top=-y;local viewTop=S.Number(S.Read(scroll.GetVerticalScroll,scroll)) or 0
            local viewBottom=viewTop+scroll:GetHeight()
            if top<viewTop then scroll:SetVerticalScroll(math.max(0,top))
            elseif top+height>viewBottom then scroll:SetVerticalScroll(math.max(0,top+height-scroll:GetHeight())) end
        end)
        e:SetScript("OnEscapePressed",function() w:Hide() end)
        e:SetScript("OnEnterPressed",function() if S.Read(IsControlKeyDown)==true then P:SaveNote() end end)
        w:SetScript("OnHide",function() P:CaptureNoteDraft();e:ClearFocus() end)
        self.noteCount=label(w,"",368,-264,11,88);self.noteCount:SetJustifyH("RIGHT")
        self.noteStatus=label(w,"",24,-300,11,432)
        self.noteWatch=button(w,"",24,-260,332,function()
            P:RefreshNoteMark()
            P.noteDraft.watchTouched=true;P.noteDraft.watched=not P.noteDraft.watched;P:UpdateNoteStatus()
        end)
        self.noteSave=button(w,L("Сохранить"),24,-348,206,function() P:SaveNote() end)
        self.noteCancel=button(w,L("Отменить правки"),240,-348,216,function() P:DiscardNoteDraft() end)
    end
    local d=self.noteDrafts[name]
    if not d then
        d={text=S.db.notes[name] or "",baseText=S.db.notes[name] or "",watched=S.db.watchlist[name]==true,baseWatched=S.db.watchlist[name]==true}
    end
    self.noteTarget=name;self.noteDraft=d;self.noteName:SetText(name)
    self.noteLoading=true;self.noteEdit:SetText(d.text);self.noteLoading=false
    if self.noteScroll.SetVerticalScroll then self.noteScroll:SetVerticalScroll(0) end
    if d.cursor and self.noteEdit.SetCursorPosition then self.noteEdit:SetCursorPosition(d.cursor) end
    self:UpdateNoteStatus();self.noteWindow:Show()
end
function P:RefreshNoteMark()
    if not self.noteWatch or not self.noteDraft then return end
    -- An untouched field follows changes made directly in the roster. Once
    -- staged here, its explicit choice survives unrelated outside updates.
    local draft=self.noteDraft
    if self.noteTarget and not draft.watchTouched and draft.watched==draft.baseWatched then
        draft.watched=S.db.watchlist[self.noteTarget]==true
        draft.baseWatched=draft.watched
    end
    self.noteWatch:SetCaption(self.noteDraft.watched and L("После сохранения: в чёрном списке") or L("После сохранения: вне чёрного списка"))
    self.noteWatch:SetActive(self.noteDraft.watched)
end
function P:FitCopyText()
    if not self.copyText or not self.copyMeasure then return end
    self.copyMeasure:SetText(self.copySnapshot or "")
    local height=S.Number(S.Read(self.copyMeasure.GetStringHeight,self.copyMeasure))
    if not height or height<=0 then
        -- A missing font metric must still leave wrapped paragraphs reachable.
        -- Estimate each explicit line separately instead of counting only '\n'.
        local lines=0
        for line in ((self.copySnapshot or "").."\n"):gmatch("([^\n]*)\n") do
            lines=lines+math.max(1,math.ceil(noteLength(line)/32))
        end
        height=lines*18
    end
    self.copyText:SetHeight(math.max(258,height+24))
end
function P:ShowCopy(title,content)
    if not self.copyWindow then
        local w=window(L("GANKMARK / КОПИЯ ДОСЬЕ"),580,440,true);self.copyWindow=w;w:SetFrameStrata("FULLSCREEN_DIALOG")
        self.copyTitle=label(w,"",18,-48,13,538)
        label(w,L("Снимок для копирования. Ctrl+C — скопировать выделенный текст."),18,-82,11,538)
        local scroll=CreateFrame("ScrollFrame",nil,w,"UIPanelScrollFrameTemplate");self.copyScroll=scroll
        scroll:SetPoint("TOPLEFT",w,"TOPLEFT",24,-116);scroll:SetSize(510,258)
        local e=CreateFrame("EditBox",nil,scroll);self.copyText=e
        e:SetSize(502,258);e:SetMultiLine(true);e:SetAutoFocus(false);S.Font(e,12);e:SetTextColor(0.25,0.19,0.12);scroll:SetScrollChild(e)
        -- EditBox does not expose FontString:GetStringHeight. Measure the same
        -- width/font with a transparent font region, then size the scroll child.
        local measure=w:CreateFontString(nil,"OVERLAY");self.copyMeasure=measure
        S.Font(measure,12);measure:SetPoint("TOPLEFT",w,"TOPLEFT",24,-116);measure:SetWidth(502);measure:SetWordWrap(true);measure:SetAlpha(0)
        e:SetScript("OnTextChanged",function(box,user)
            if user and box:GetText()~=P.copySnapshot then box:SetText(P.copySnapshot) end
            P:FitCopyText()
        end)
        e:SetScript("OnEscapePressed",function() w:Hide() end)
        w:SetScript("OnHide",function() e:ClearFocus() end)
        self.copySelect=button(w,L("Выделить всё"),24,-394,252,function()
            if e.SetFocus then e:SetFocus() end;if e.HighlightText then e:HighlightText() end
        end)
        button(w,L("Закрыть"),288,-394,268,function() w:Hide() end)
    end
    self.copySnapshot=type(content)=="string" and content or ""
    self.copyTitle:SetText(title or L("Досье"))
    self.copyText:SetText(self.copySnapshot)
    if self.copyScroll.SetVerticalScroll then self.copyScroll:SetVerticalScroll(0) end
    self.copyWindow:Show()
    self:FitCopyText()
    if self.copyText.SetFocus then self.copyText:SetFocus() end
    if self.copyText.HighlightText then self.copyText:HighlightText() end
end
function P:ToggleSettings()
    self:BuildSettings(); self:Sync()
    if self.settings:IsShown() then self.settings:Hide() else self.settings:Show() end
end
function P:ShowJournal(watchedOnly)
    if not self.logWindow then
        local w=window(L("GANKMARK  /  ЖУРНАЛ"),620,430); self.logWindow=w
        self.logInfo=label(w,"",18,-55,11,584)
        local scroll=CreateFrame("ScrollFrame",nil,w,"UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT",w,"TOPLEFT",20,-86); scroll:SetSize(556,270)
        local edit=CreateFrame("EditBox",nil,scroll)
        edit:SetMultiLine(true); edit:SetAutoFocus(false); edit:SetSize(552,270)
        S.Font(edit,11); edit:SetTextColor(0.25,0.19,0.12)
        edit:SetScript("OnEscapePressed",function(box) box:ClearFocus() end)
        edit:SetScript("OnEditFocusGained",function()
            P.journalPaused=true
            P.logInfo:SetText(L("Обновление приостановлено для копирования. Кнопка Обновить вернёт свежий журнал."))
        end)
        scroll:SetScrollChild(edit); self.logText=edit
        button(w,L("Встречи"),18,-382,110,function() P:ShowJournal(false) end)
        button(w,L("Чёрный список"),140,-382,110,function() P:ShowJournal(true) end)
        self.clearJournal=button(w,L("Очистить журнал"),262,-382,160,function() P:AskHistory("clear") end)
        w:SetScript("OnHide",function() if P.historyAction=="clear" then P.historyPrompt:Hide() end end)
        button(w,L("Обновить"),434,-382,168,function()
            P.journalPaused=false;P.logText:ClearFocus();P.journalDirty=true;P:RefreshJournal()
        end)
    end
    self.journalPaused=false;self.watchedOnly=watchedOnly; self.logWindow:Show(); self.journalDirty=true; self:RefreshJournal()
end
function P:RefreshJournal()
    if self.journalPaused or not self.journalDirty or not self.logWindow or not self.logWindow:IsShown() then return end
    self.logInfo:SetText(self.watchedOnly and L("Метки сохраняются после перезапуска. /gankmark watch Имя Фамилия - переключить.") or L("Последние события сверху. Сохранение между запусками настраивается в разделе Данные."))
    local content=S.Features.JournalText(self.watchedOnly)
    local _, lines=content:gsub("\n", "")
    -- Long names can wrap. Grow the scroll child, otherwise only its first
    -- fixed-height page would be reachable in the standard scroll template.
    self.logText:SetHeight(math.max(270,(lines+1)*30+24))
    self.logText:SetText(content); self.journalDirty=false
end
function P:BannerActionName()
    local data=self.bannerContext
    if not data or not S.ValidName(data.name) or not S.Book then return nil end
    if not S.Memory or not S.Memory.Get(data.name) then return nil end
    return data.name
end
function P:RefreshBannerAction()
    if not self.bannerOpen then return end
    local name=self:BannerActionName()
    if name then
        self.bannerOpen:Show()
        local shifted=self.bannerPinnedName and self.bannerPinnedName~=name
        self.bannerOpen:SetCaption(shifted and L("Обновлено") or L("Досье >"))
        self.bannerOpen:SetActive(not shifted)
    else
        self.bannerPinnedName=nil;self.bannerOpen:Hide()
        if GameTooltip:GetOwner()==self.bannerOpen then GameTooltip:Hide() end
    end
end
function P:BannerTooltip()
    local data=self.bannerContext
    if not data or not self.bannerOpen then return end
    GameTooltip:SetOwner(self.bannerOpen,"ANCHOR_BOTTOM")
    if self.bannerPinnedName and self.bannerPinnedName~=data.name then
        GameTooltip:SetText(L("Предупреждение сменилось"))
        GameTooltip:AddLine(L("Уведи курсор и наведи снова, чтобы открыть досье нового игрока."),0.85,0.8,0.68,true)
    else
        GameTooltip:SetText(data.name or L("Досье игрока"),1,0.86,0.55)
        GameTooltip:AddLine(L("Контекст в момент предупреждения"),0.72,0.67,0.56,true)
        local added={}
        local function line(value)
            value=S.Text(value)
            if value and not added[value] then GameTooltip:AddLine(value,0.9,0.85,0.72,true);added[value]=true end
        end
        line(data.reason)
        line(data.knownKillerText)
        line(data.observationText)
        if data.groupLines[1] then
            GameTooltip:AddLine(L("В той же тревоге"),1,0.77,0.44,true)
            for _,other in ipairs(data.groupLines) do line(other) end
            line(L("Ctrl+ЛКМ по значку у миникарты откроет недавние тревоги."))
        end
        line(data.relationText)
        if data.note then line(L("Твоя заметка: ")..data.note) end
        if data.recollectionText then line(L("Твоя запись: ")..data.recollectionText) end
        line(data.previousEncounterText)
        if (data.cohortCount or 1)>1 then line(L("В предупреждении несколько игроков; кнопка откроет только ")..data.name..".") end
        line(L("ЛКМ: открыть личную историю. Текущая цель не изменится."))
    end
    GameTooltip:Show()
end
function P:OpenBannerDossier()
    if not self.banner or not self.banner:IsShown() or S.Context:Muted() then return false end
    local name=self:BannerActionName()
    if not name or (self.bannerPinnedName and self.bannerPinnedName~=name) then return false end
    self.banner:Hide()
    S.Book:Open(name)
    return true
end
function P:Banner(heading,name,priority,detail,context)
    -- A dismissed/suppressed banner must not keep blocking lower priorities.
    if self.banner and self.banner:IsShown() and self.bannerUntil and S.Now()<self.bannerUntil and priority<(self.bannerPriority or 0) then return false end
    if not self.banner then
        local b=CreateFrame("Frame",nil,UIParent,"BackdropTemplate"); self.banner=b
        b:SetSize(420,98); b:SetPoint("TOP",UIParent,"TOP",0,-140); b:SetFrameStrata("HIGH"); b:EnableMouse(false);b:SetClampedToScreen(true)
        b:SetMovable(true);b:RegisterForDrag("LeftButton")
        b:SetScript("OnDragStart",function()
            if S.db.alertLocked==false and not S.Context:Muted() then b.alertDragging=true;b:StartMoving() end
        end)
        b:SetScript("OnDragStop",function()
            if not b.alertDragging then return end
            b:StopMovingOrSizing();b.alertDragging=nil
            if S.Alerts then S.Alerts:SaveBannerPosition(b);S.Alerts:LayoutBanner(b) end
        end)
        b:SetBackdrop({bgFile=white,edgeFile=white,edgeSize=1}); b:SetBackdropColor(0.09,0.07,0.045,0.96); b:SetBackdropBorderColor(0.68,0.48,0.22,1)
        S.AlertCard.Build(self,b,label)
        self.bannerOpen=button(b,L("Досье >"),324,-27,84,function() P:OpenBannerDossier() end)
        self.bannerOpen:SetScript("OnEnter",function()
            P.bannerPinnedName=P:BannerActionName();P:RefreshBannerAction();P:BannerTooltip()
        end)
        self.bannerOpen:SetScript("OnLeave",function()
            P.bannerPinnedName=nil
            if GameTooltip:GetOwner()==P.bannerOpen then GameTooltip:Hide() end
            P:RefreshBannerAction()
        end)
        b:SetScript("OnHide",function()
            if b.alertDragging then
                b:StopMovingOrSizing();b.alertDragging=nil
                if S.Alerts then S.Alerts:SaveBannerPosition(b) end
            end
            P.bannerPinnedName=nil;P.bannerPriority=nil;P.bannerContext=nil;P.bannerPreview=nil
            if GameTooltip:GetOwner()==P.bannerOpen then GameTooltip:Hide() end
        end)
    end
    local data
    context=S.Public(context)
    if type(context)~="table" then context=nil end
    if context and S.ValidName(context.name) then
        data={name=context.name,cohortCount=S.Number(context.cohortCount) or 1}
        local kind=S.Text(context.kind)
        data.leadGUID=S.Text(context.leadGUID)
        data.tracking=kind=="new" or kind=="return" or kind=="target" or kind=="near" or kind=="closing"
        data.targeted=kind=="target" or S.Public(context.targetsMe)==true
        data.radius=(kind=="near" or kind=="closing") and S.db.watchRadius or nil
        data.closing=kind=="closing"
        data.classFile,data.level,data.lastRange=S.Text(context.classFile),S.Number(context.level),S.Text(context.rangeText)
        data.groupNames,data.groupLines=S.AlertCard.Group(context)
        for _,key in ipairs({"reason","note","previousEncounterText","recollectionText","relationText","knownKillerText","observationText"}) do
            local value=S.Text(context[key]);if value then data[key]=S.CleanText(value,1800,true) end
        end
        local recollection=S.Public(context.recollection)
        if type(recollection)=="table" then
            local value=S.Text(recollection.text)
            if value and not data.recollectionText then data.recollectionText=S.CleanText(value,1600,true) end
        end
    end
    self.bannerContext=data
    self.bannerPriority=priority;self.bannerStarted=S.Now(); self.bannerUntil=self.bannerStarted+6
    S.AlertCard.Paint(self,heading,name,priority,detail,context)
    self:RefreshBannerAction()
    if S.Alerts then S.Alerts:LayoutBanner(self.banner)
    else
        local width=S.Number(S.Read(UIParent.GetWidth,UIParent)) or 1200
        self.banner:SetScale(math.max(0.1,math.min(1,(width-24)/420)))
    end
    self.banner:Show()
    if GameTooltip:GetOwner()==self.bannerOpen and self.bannerPinnedName then self:BannerTooltip() end
    return true
end
function P:Tick()
    if self.historyUntil and S.Now()>=self.historyUntil then self.historyPrompt:Hide() end
    if self.banner and self.banner:IsShown() then
        S.AlertCard.Progress(self,S.Now())
        local reading=self.bannerPinnedName and self.bannerOpen:IsMouseOver() and S.Now()<(self.bannerStarted or 0)+12
        if S.Context:Muted() or (not self.bannerPreview and (not S.db.banners or S.db.profile=="silent")) or (not reading and not self.banner.alertDragging and S.Now()>=(self.bannerUntil or 0)) then self.banner:Hide() end
    end
    -- Commands synchronise controls immediately. Only refresh live values
    -- here, and never walk a large archive for a hidden counter.
    local now=S.Now()
    if self.settings and self.settings:IsShown() then
        self:SyncHeader()
        local tab=self.activeTab
        if tab=="alerts" then
            if self.activeAlertSection=="guard" then self:SyncGuard()
            elseif self.activeAlertSection=="history" and S.AlertHistory then S.AlertHistory:Refresh(false) end
        end
        if now>=(self.dynamicAt or 0) then
            self.dynamicAt=now+1
            if tab=="data" then self:UpdateArchiveStatus()
            elseif tab=="blacklist" then self:UpdateSocialStatus()
            elseif tab=="language" then self:SyncLanguage()
            elseif tab=="alerts" then
                self:SyncAlerts()
                self.snooze:SetActive(S.Context.snoozeUntil and now<S.Context.snoozeUntil or false)
                self.soundStatus:SetText(self:GetPreviewFeedback("sound") or (L("Пауза между звуками: ")..S.db.soundGap..L(" с. Защита от частых повторений.")))
            end
        end
    elseif self.storage and self.storage:IsShown() and now>=(self.storageAt or 0) then
        self.storageAt=now+1;self:SyncStorage()
    end
    self:RefreshJournal()
    self:UpdateDiagnosis(false)
end

function P:ShowDiagnosis(state)
    self.diagnosisState=state or self.diagnosisState
    if not self.diagnosisWindow then
        local w=window(L("GANKMARK / ДИАГНОСТИКА"),640,470); self.diagnosisWindow=w
        self.diagnosisInfo=label(w,"",18,-52,11,602)
        local scroll=CreateFrame("ScrollFrame",nil,w,"UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT",w,"TOPLEFT",20,-88); scroll:SetSize(578,306)
        local e=CreateFrame("EditBox",nil,scroll); self.diagnosisText=e
        e:SetSize(570,306); e:SetMultiLine(true); e:SetAutoFocus(false); S.Font(e,11)
        e:SetTextColor(0.25,0.19,0.12)
        e:SetScript("OnEscapePressed",function(box) box:ClearFocus() end)
        e:SetScript("OnEditFocusGained",function() P.diagnosisPaused=true; P:DiagnosisStatus() end)
        scroll:SetScrollChild(e)
        button(w,L("Обновить"),18,-420,130,function() P:ShowDiagnosis() end)
        self.diagnosisPause=button(w,L("Пауза"),160,-420,130,function()
            P.diagnosisPaused=not P.diagnosisPaused
            if not P.diagnosisPaused then P.diagnosisText:ClearFocus(); P:ShowDiagnosis() end
            P:DiagnosisStatus()
        end)
        button(w,L("Применить MAX"),302,-420,160,function() S.Command("range max"); P:ShowDiagnosis() end)
    end
    self.diagnosisWindow:Show()
    -- Refresh discovery and model before taking a manual snapshot. The automatic
    -- path below only reads the model, so it cannot recurse into S.Refresh.
    S.Detection.Discover()
    S.Refresh()
    self:UpdateDiagnosis(true)
end

function P:DiagnosisStatus()
    if not self.diagnosisInfo then return end
    local age=math.max(0,S.Now()-(self.diagnosisAt or S.Now()))
    self.diagnosisInfo:SetText((self.diagnosisPaused and L("ПАУЗА") or L("АВТО: каждые 0,5 с"))..L(" / снимку ")..string.format("%.1f",age)..L(" с.\nНажмите на текст, чтобы остановить обновление и скопировать."))
    self.diagnosisPause:SetCaption(self.diagnosisPaused and L("Продолжить") or L("Пауза"))
end

function P:UpdateDiagnosis(force)
    if not self.diagnosisWindow or not self.diagnosisWindow:IsShown() then return end
    self:DiagnosisStatus()
    local now=S.Now()
    if not force and (self.diagnosisPaused or (self.diagnosisAt and now-self.diagnosisAt<0.5)) then return end
    self.diagnosisAt=now
    local stamp=S.Text(S.Read(date,"%H:%M:%S")) or string.format(L("%.1f с с запуска клиента"),now)
    local lines={"Gankmark "..S.VERSION,L("Клиент: ")..(S.clientVersion or "?")..L(" / сборка ")..(S.clientBuild or "?"),
        L("Режим: ")..S.db.rangeMode..L(" / память: ")..S.db.retention..L(" с / автовысота: ")..tostring(S.db.autoHeight),
        L("Защищённый резерв строк: ")..tostring(S.UI.driverReady or false)..L(" / бой: ")..S.db.combatRows,
        L("Контекст: ")..S.Context:Status()..L(" / скрытие отложено: ")..tostring(S.Context.visibilityPending or false),
        L("Фоновый режим: ")..tostring(S.db.background)..L(" / масштаб: ")..math.floor(S.db.scale*100+0.5).."%"}
    if S.Runtime and S.Runtime.Report then
        local report=S.Text(S.Read(S.Runtime.Report))
        if report then lines[#lines+1]=report end
    end
    lines[#lines+1]=L("Автосворачивание: ")..(S.UI.collapseReady and (S.UI.collapsed and L("свёрнуто") or L("готово")) or L("обычное окно"))
    if S.UI.collapseFailure then lines[#lines+1]=L("Причина: ")..S.UI.collapseFailure end
    lines[#lines+1]=L("Фон: ")..tostring(S.db.background)..L(" / опасностей: ")..tostring(S.UI.backgroundThreatCount or 0)
    lines[#lines+1]=L("Масштаб: ")..math.floor(S.db.scale*100+0.5)..L("% / на экране: ")..math.floor((S.UI.appliedScale or S.db.scale)*100+0.5).."%"
    lines[#lines+1]=L("Снимок: ")..stamp..L(" / модель: ")..string.format("%.1f",self.diagnosisState and self.diagnosisState.refreshedAt or now)
    if S.SocialCapture then
        local status,detail=S.Read(S.SocialCapture.Status)
        lines[#lines+1]=L("Память PvP: ")..(S.Text(status) or L("данные недоступны"))
        if S.Text(detail) then lines[#lines+1]=detail end
    end
    if S.Blacklist then
        local status,detail=S.Read(S.Blacklist.Status)
        lines[#lines+1]=L("Старый адаптер ЧС: ")..(S.Text(status) or L("данные недоступны"))
        if S.Text(detail) then lines[#lines+1]=detail end
    end
    lines[#lines+1]=L("Последние блокировки Blizzard: ")..#(S.blockedActions or {})
    for _,r in ipairs(S.blockedActions or {}) do
        local at=r.at and S.Text(S.Read(date,"%d.%m %H:%M:%S",r.at)) or L("время неизвестно")
        lines[#lines+1]=at.." / "..r.event.." / "..r.operation
        lines[#lines+1]="  "..L(r.phase)..L(" / сборка ")..r.build
    end
    for _,name in ipairs({"nameplateShowEnemies","nameplateShowAll","nameplateMaxDistance","nameplatePlayerMaxDistance","nameplateCheckDistanceForTarget"}) do
        lines[#lines+1]=name.." = "..tostring(S.Detection.CVar(name))
    end
    local count=0; for token in pairs(S.Detection.plates) do if S.Read(UnitExists,token)==true then count=count+1 end end
    lines[#lines+1]=L("Доступные токены пластин (включая NPC): ")..count
    lines[#lines+1]=""
    for _,token in ipairs({"target","focus","mouseover"}) do
        lines[#lines+1]=token..": "..(S.FullName(token) or L("нет имени"))..L(" / игрок=")..tostring(S.Read(UnitIsPlayer,token))..L(" / доступен=")..tostring(S.Read(UnitIsVisible,token))
    end
    lines[#lines+1]=""
    for _,r in ipairs(self.diagnosisState and self.diagnosisState.list or {}) do
        local sources={}; for key in pairs(r.sources or {}) do sources[#sources+1]=L(S.Detection.sourceLabels[key] or key) end; table.sort(sources)
        lines[#lines+1]=(r.name or "?").." / "..(r.active and L("есть данные") or L("память ")..math.ceil(r.remaining or 0)..L("с")).." / "..table.concat(sources,", ").." / "..S.Range.Text(r)
        lines[#lines+1]=(r.active and L("  Токены: ") or L("  Последние токены: "))..table.concat(r.tokens or {},", ").." / "..S.Range.Explain(r.rangeEvidence)
    end
    lines[#lines+1]=""
    lines[#lines+1]=L("Если модель видна, но токена нет: аддон не может прочитать игрока.")
    lines[#lines+1]=L("Для проверки наведите курсор на модель без выбора цели.")
    lines[#lines+1]=L("Сохранённая дальность CVar не является измерением реального радиуса.")
    local wrapped=0
    for _,line in ipairs(lines) do wrapped=wrapped+math.max(1,math.ceil(#line/45)) end
    self.diagnosisText:SetHeight(math.max(306,wrapped*16+24)); self.diagnosisText:SetText(table.concat(lines,"\n")); self:DiagnosisStatus()
end
