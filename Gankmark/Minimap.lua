local addonName,S=...
local L=S.L or function(text) return text end
if S.RegisterLocale then
    S.RegisterLocale({
        ["Важные имена: %d  /  Целятся в тебя: %d"]="Important: %d  /  Targeting you: %d",
    })
end
local M={}
S.Minimap=M
local white="Interface\\Buttons\\WHITE8X8"
local pi=math.pi
-- Rounded quadrants: bottom-right, bottom-left, top-right, top-left.
local rounded={
    ROUND={true,true,true,true},SQUARE={false,false,false,false},
    ["CORNER-TOPLEFT"]={false,false,false,true},["CORNER-TOPRIGHT"]={false,false,true,false},
    ["CORNER-BOTTOMLEFT"]={false,true,false,false},["CORNER-BOTTOMRIGHT"]={true,false,false,false},
    ["SIDE-LEFT"]={false,true,false,true},["SIDE-RIGHT"]={true,false,true,false},
    ["SIDE-TOP"]={false,false,true,true},["SIDE-BOTTOM"]={true,true,false,false},
    ["TRICORNER-TOPLEFT"]={false,true,true,true},["TRICORNER-TOPRIGHT"]={true,false,true,true},
    ["TRICORNER-BOTTOMLEFT"]={true,true,false,true},["TRICORNER-BOTTOMRIGHT"]={true,true,true,false},
}

local function numberMethod(frame,key)
    return frame and S.Number(S.Read(frame[key],frame))
end
local function mapVisible(map)
    if not map then return false end
    local method=map.IsVisible or map.IsShown
    return S.Read(method,map)==true
end
local function angleOf(x,y)
    -- atan(y,x) is not portable to every Lua 5.1 client.
    if x>0 then return math.atan(y/x)*180/pi end
    if x<0 then return (math.atan(y/x)*180/pi+180)%360 end
    if y>0 then return 90 elseif y<0 then return 270 end
end
local function geometry(map)
    local width,height=numberMethod(map,"GetWidth"),numberMethod(map,"GetHeight")
    if not width or not height or width<=0 or height<=0 then return end
    local gap=math.max(0,math.min(40,S.Number(S.db.minimapRadius) or 10))
    return width/2+gap,height/2+gap
end
local function restrictionStatus()
    local context=S.Context
    if not context or not S.db.enabled then return end
    local snoozeUntil=S.Number(context.snoozeUntil)
    if context.quiet or (snoozeUntil and S.Now()<snoozeUntil) then
        return S.Text(S.Read(context.Status,context))
    end
end

local function quiet()
    return not S.db.enabled or S.db.profile=="silent"
        or (S.db.sound==false and S.db.banners==false)
        or (S.Context and S.Context.Muted and S.Context:Muted()) or false
end

function M:HideTooltip()
    if GameTooltip and S.Read(GameTooltip.GetOwner,GameTooltip)==self.button then GameTooltip:Hide() end
end
function M:Observe(records)
    records=S.Public(records)
    self.observedRecords=type(records)=="table" and records or {}
end
-- Only the hovered tooltip needs names. Count distinct public players and
-- retain the strongest live evidence if two sources report the same name.
local reasons={"Твоя опасная метка","Подтверждённый убийца из истории","Сейчас выбрал тебя целью"}
local function ahead(a,b)
    if a.priority~=b.priority then return a.priority>b.priority end
    return a.name<b.name
end
function M:Summary(countOnly)
    local result={active=0,stale=0,important=0,targeting=0,names={}}
    if not S.db or not S.db.enabled then return result end
    local unique,now={},S.Now()
    -- Current detection remains authoritative even when roster rendering is
    -- temporarily unavailable. An explicit empty observation clears certainty.
    for _,raw in ipairs(self.observedRecords or (S.UI and S.UI.fullRecords) or {}) do
        local r=S.Public(raw)
        if type(r)=="table" and S.Public(r.demo)~=true and S.Public(r.removed)~=true then
            local name=S.Text(r.name)
            if S.ValidName(name) then
                local previous=unique[name] or -1
                local active=S.Public(r.active)
                if active==true and previous<3 and (not S.Features or not S.Features.IsFresh or S.Features.IsFresh(r,now)) then
                    local priority=0
                    if S.Public(r.targetsMe)==true then priority=3
                    elseif S.Features and S.Features.IsKnownKiller and S.Features.IsKnownKiller(r) then priority=2
                    elseif S.Features and S.Features.IsWatched and S.Features.IsWatched(r) then priority=1 end
                    unique[name]=math.max(previous,priority)
                elseif active==false and previous<0 then unique[name]=-1 end
            end
        end
    end
    for name,priority in pairs(unique) do
        if priority<0 then result.stale=result.stale+1
        else
            result.active=result.active+1
            if priority>0 then
                result.important=result.important+1
                if priority==3 then result.targeting=result.targeting+1 end
                if not countOnly then
                    result.names[#result.names+1]={name=name,priority=priority,reason=reasons[priority]}
                    table.sort(result.names,ahead)
                    if #result.names>3 then table.remove(result.names) end
                end
            end
        end
    end
    return result
end
function M:Tooltip(summary)
    if not self.button or not GameTooltip or not S.db then return end
    local tip=GameTooltip
    tip:SetOwner(self.button,"ANCHOR_LEFT");tip:SetText("Gankmark",0.94,0.80,0.52)
    local status=not S.db.enabled and L("Наблюдение выключено") or S.db.background and L("В фоне: только опасности") or L("Обычный список игроков")
    tip:AddLine(status,0.92,0.87,0.75,true)
    local restriction=restrictionStatus()
    if restriction then tip:AddLine(restriction,0.96,0.67,0.34,true) end
    if S.db.background and S.db.enabled then
        tip:AddLine(L("Наблюдение и журнал продолжают работать."),0.75,0.71,0.62,true)
    end
    if S.db.enabled then
        local profile=S.db.profile=="silent" and L("Тревоги выключены / журнал работает")
            or (S.db.background or S.db.profile=="danger") and L("Тревоги: только важное") or L("Тревоги: все встречи")
        tip:AddLine(profile,0.92,0.80,0.57,true)
        if S.db.profile~="silent" then
            tip:AddLine((S.db.sound and L("Звук включён") or L("Звук выключен")).." / "..(S.db.banners and L("баннеры включены") or L("баннеры выключены")),0.75,0.71,0.62,true)
        end
        summary=summary or self:Summary()
        tip:AddLine(L("Сейчас наблюдаем: ")..summary.active..L(" / старых снимков: ")..summary.stale,0.92,0.87,0.75,true)
        if not quiet() and summary.important>0 then
            tip:AddLine(string.format(L("Важные имена: %d  /  Целятся в тебя: %d"),summary.important,summary.targeting),
                1,summary.targeting>0 and 0.54 or 0.76,0.44,true)
            for _,entry in ipairs(summary.names) do tip:AddLine(entry.name.." / "..L(entry.reason),1,0.82,0.58,true) end
            if summary.important>#summary.names then tip:AddLine(L("Ещё важных имён: ")..(summary.important-#summary.names),0.85,0.78,0.62,true) end
        end
        if summary.stale>0 then tip:AddLine(L("Снимки — прошлые данные, а не присутствие рядом."),0.75,0.71,0.62,true) end
    end
    tip:AddLine(S.db.background and L("ЛКМ: вернуть обычный список") or L("ЛКМ: свернуть в фон"),1,0.87,0.60,true)
    tip:AddLine(L("ПКМ: настройки / Shift+ЛКМ: журнал"),0.92,0.87,0.75,true)
    tip:AddLine(L("Ctrl+ЛКМ: недавние тревоги"),0.92,0.87,0.75,true)
    if S.Session then tip:AddLine(L("Alt+ЛКМ: итоги вылазки"),0.92,0.87,0.75,true) end
    if S.Replay then tip:AddLine(L("Нажатие колёсика — сохранить последние 30 с"),1,0.87,0.6,true) end
    tip:AddLine(L("Перетащи ЛКМ: место вокруг миникарты"),0.75,0.71,0.62,true)
    if not S.db.enabled then tip:AddLine(L("Включить наблюдение можно в настройках."),0.85,0.65,0.42,true) end
    tip:Show()
end
function M:StopDrag()
    self.dragging=false
    if self.button then self.button:SetScript("OnUpdate",nil) end
end
function M:Place()
    local button,map=self.button,self.map
    if not button or not S.db then return false end
    local rx,ry=geometry(map)
    if not rx then return false end
    local angle=(S.Number(S.db.minimapAngle) or 225)%360
    local shape=S.Text(S.Read(GetMinimapShape)) or "ROUND"
    if self.lastMap==map and self.lastRX==rx and self.lastRY==ry and self.lastAngle==angle and self.lastShape==shape then return true end
    local cos,sin=math.cos(angle*pi/180),math.sin(angle*pi/180)
    local x,y=cos*rx,sin*ry
    local quadrant=1+(cos<0 and 1 or 0)+(sin>0 and 2 or 0)
    if not (rounded[shape] or rounded.ROUND)[quadrant] then
        local scale=math.min(math.abs(cos)>0.000001 and rx/math.abs(cos) or math.huge,
            math.abs(sin)>0.000001 and ry/math.abs(sin) or math.huge)
        x,y=cos*scale,sin*scale
    end
    button:ClearAllPoints();button:SetPoint("CENTER",map,"CENTER",x,y)
    self.lastMap,self.lastRX,self.lastRY,self.lastAngle,self.lastShape=map,rx,ry,angle,shape
    return true
end
function M:Drag()
    if not self.dragging or not self.map or not S.db then return end
    if S.db.minimap==false or not mapVisible(self.map) then self:StopDrag();return end
    local scale=numberMethod(self.map,"GetEffectiveScale")
    local cx,cy=S.Read(self.map.GetCenter,self.map)
    local x,y=S.Read(GetCursorPosition)
    cx,cy,x,y=S.Number(cx),S.Number(cy),S.Number(x),S.Number(y)
    if not scale or scale<=0 or not cx or not cy or not x or not y then return end
    local angle=angleOf(x/scale-cx,y/scale-cy)
    if not angle then return end
    S.db.minimapAngle=angle%360
    self:Place()
end
function M:Build()
    if not S.db or S.db.minimap==false then return self.button end
    local map=Minimap
    if not map or type(map.GetWidth)~="function" or type(map.GetHeight)~="function" then return end
    if self.button then
        if self.map~=map then
            self:StopDrag();self:HideTooltip();self.button:SetParent(map);self.map=map
        end
        return self.button
    end
    local b=CreateFrame("Button",addonName.."MinimapButton",map)
    self.button,self.map=b,map
    b:Hide();b:SetSize(32,32);b:EnableMouse(true);b:RegisterForClicks("LeftButtonUp","RightButtonUp","MiddleButtonUp");b:RegisterForDrag("LeftButton")
    b:SetFrameStrata("MEDIUM")
    local level=numberMethod(map,"GetFrameLevel")
    if level then b:SetFrameLevel(level+5) end
    -- The mark uses simple texture strokes, not a font glyph or bundled library.
    local bg=b:CreateTexture(nil,"BACKGROUND");bg:SetSize(24,24);bg:SetPoint("CENTER",b,"CENTER",0,0)
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background");bg:SetVertexColor(0.18,0.14,0.09)
    local function stroke(w,h,x,y,r,g,blue,layer)
        local t=b:CreateTexture(nil,layer or "ARTWORK");t:SetTexture(white);t:SetSize(w,h);t:SetPoint("CENTER",b,"CENTER",x,y);t:SetVertexColor(r,g,blue);return t
    end
    -- Tinting a black minimap texture can leave it black. An inset seal on
    -- its own layer gives the number a high-contrast field on either skin.
    self.seal={stroke(22,12,0,0,1,1,1,"BORDER"),stroke(18,18,0,0,1,1,1,"BORDER"),stroke(12,22,0,0,1,1,1,"BORDER")}
    for _,band in ipairs(self.seal) do band:Hide() end
    self.reticle={stroke(16,2,0,0,0.84,0.65,0.31),stroke(2,16,0,0,0.84,0.65,0.31)}
    self.dot=stroke(6,6,0,0,0.88,0.73,0.45)
    local border=b:CreateTexture(nil,"OVERLAY");border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder");border:SetSize(54,54);border:SetPoint("TOPLEFT",b,"TOPLEFT",0,0)
    self.border=border
    -- Replace the central reticle with the count, never extend the click
    -- area over the minimap or another icon. Two ticks distinguish a current
    -- target lock from a historical/manual reason even without color.
    self.ticks={stroke(6,2,0,9,1,0.82,0.65),stroke(6,2,0,-9,1,0.82,0.65)}
    for _,tick in ipairs(self.ticks) do tick:Hide() end
    local count=b:CreateFontString(nil,"OVERLAY")
    count:SetSize(23,18);count:SetPoint("CENTER",b,"CENTER",0,0)
    count:SetJustifyH("CENTER");count:SetWordWrap(false)
    count:Hide()
    self.count=count
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    b:SetPushedTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    b:SetScript("OnEnter",function() if not M.dragging then M:Tooltip() end end)
    b:SetScript("OnLeave",function() M:HideTooltip() end)
    b:SetScript("OnHide",function() M:StopDrag();M:HideTooltip() end)
    b:SetScript("OnMouseDown",function() if not M.dragging then M.suppressClick=false end end)
    b:SetScript("OnDragStart",function()
        M.dragging=true;M.suppressClick=true;M:HideTooltip()
        b:SetScript("OnUpdate",function() M:Drag() end);M:Drag()
    end)
    b:SetScript("OnDragStop",function() M:Drag();M:StopDrag() end)
    b:SetScript("OnClick",function(_,mouse)
        if M.dragging or M.suppressClick then return end
        if mouse=="MiddleButton" and S.Replay then M:HideTooltip();S.Command("clip");return
        elseif mouse=="RightButton" then S.Command("settings")
        elseif mouse=="LeftButton" then
            if S.Read(IsShiftKeyDown)==true then S.Command("journal")
            elseif S.Read(IsControlKeyDown)==true then S.Command("recent")
            elseif S.Session and S.Read(IsAltKeyDown)==true then M:HideTooltip();S.Command("session");return
            else S.Command(S.db.background and "background off" or "minimize") end
        end
        if S.Read(GameTooltip and GameTooltip.GetOwner,GameTooltip)==b then M:Tooltip() end
    end)
    return b
end
-- Repaint only when the visible state changes. No animation timer and no
-- pending threat: the first empty or muted scan restores the compass.
function M:Paint(mode,muted,summary)
    local n=not muted and summary.important or 0
    local state=n>0 and (summary.targeting>0 and "target" or "watch")
        or muted and "quiet" or mode
    if state==self.indicator and n==self.indicatorCount then return end
    if state~=self.indicator then
        local target=state=="target"
        if target then
            self.count:SetTextColor(1,0.95,0.91)
            self.border:SetVertexColor(1,0.33,0.22)
        elseif state=="watch" then
            self.count:SetTextColor(1,0.84,0.41)
            self.border:SetVertexColor(1,0.82,0.32)
        else
            if muted then
                self.border:SetVertexColor(0.68,0.68,0.68);self.dot:SetVertexColor(0.49,0.47,0.44)
            else
                self.border:SetVertexColor(1,1,1)
                if state=="background" then self.dot:SetVertexColor(0.25,0.77,0.71)
                else self.dot:SetVertexColor(0.98,0.82,0.48) end
            end
        end
        for _,band in ipairs(self.seal) do
            if n>0 then
                if target then band:SetVertexColor(0.54,0.07,0.04) else band:SetVertexColor(0.31,0.15,0.03) end
                band:Show()
            else band:Hide() end
        end
        for _,tick in ipairs(self.ticks) do if target then tick:Show() else tick:Hide() end end
        for _,line in ipairs(self.reticle) do if n>0 then line:Hide() else line:Show() end end
        if n>0 then self.dot:Hide() else self.dot:Show();self.count:Hide() end
    end
    if n>0 then
        local size=n<10 and 15 or n<100 and 13 or 10
        if self.countSize~=size then S.Font(self.count,size);self.countSize=size end
        self.count:SetText(tostring(n));self.count:Show()
    end
    self.indicator,self.indicatorCount=state,n
end
function M:Update()
    if not S.db then return end
    local b=self:Build()
    if not b then
        if self.button then self.button:Hide() end
        return
    end
    if S.db.minimap==false or self.map~=Minimap or not mapVisible(self.map) or not self:Place() then b:Hide();return end
    local level=numberMethod(self.map,"GetFrameLevel")
    if level and self.level~=level then b:SetFrameLevel(level+5);self.level=level end
    if not b:IsShown() then b:Show() end
    local mode=not S.db.enabled and "off" or S.db.background and "background" or "list"
    local muted=quiet()
    local hovering=not self.dragging and S.Read(GameTooltip and GameTooltip.GetOwner,GameTooltip)==b
    local summary=(hovering or not muted) and self:Summary(not hovering or muted)
    self:Paint(mode,muted,summary)
    self.mode=mode
    if not hovering then self.summarySignature=nil;return end
    local restriction=restrictionStatus()
    local parts={mode,tostring(summary.active),tostring(summary.stale),
        tostring(S.db.profile),tostring(S.db.sound),tostring(S.db.banners),tostring(muted)}
    if not muted then
        parts[#parts+1]=tostring(summary.important)
        parts[#parts+1]=tostring(summary.targeting)
        for _,entry in ipairs(summary.names) do parts[#parts+1]=entry.name..":"..entry.priority end
    end
    local signature=table.concat(parts,"|")
    if restriction~=self.restriction or signature~=self.summarySignature then
        self.restriction,self.summarySignature=restriction,signature
        self:Tooltip(summary)
    end
end
