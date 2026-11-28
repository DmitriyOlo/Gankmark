local addonName, S = ...
local L = S.L or function(text) return text end
local Click = { rows = {}, failed = false, built = 0, CHANNELS = 16 }
S.Click = Click

-- EXPERIMENTAL. The client normally prevents new combat target assignments.
-- This transport uses tooltip padding -> protected geometry -> a secure click.
-- It is a client-dependent UI behavior, not a supported targeting guarantee.
-- No target command runs until the user physically clicks a row.
-- The design was independently implemented after investigating the public
-- Forever Simple Spy 0.22 changelog and the tooltip geometry technique.

-- Secure code cannot read arbitrary Lua tables. Each protected meter supplies
-- four name bytes through two 16-bit dimensions. A separate channel holds length
-- and a weighted checksum. Clear the old macro BEFORE decoding a new payload.
S.ClickSnippet = [[
    self:SetAttribute("macrotext1", "")
    local meta = self:GetFrameRef("meta")
    local mw, mh = self:GetAttribute("mw"), self:GetAttribute("mh")
    if not meta or not mw or not mh then return end
    local rawLength = meta:GetWidth() - mw
    local rawCheck = meta:GetHeight() - mh
    if not rawLength or not rawCheck then return end
    local length, expected = floor(rawLength + 0.5), floor(rawCheck + 0.5)
    if abs(rawLength - length) > 0.1 or abs(rawCheck - expected) > 0.1 then return end
    if length < 1 or length > 64 or expected < 0 or expected > 65520 then return end
    local name, checksum, position = "", 0, 0
    for i = 1, 16 do
        if position >= length then break end
        local meter = self:GetFrameRef("data" .. i)
        local bw, bh = self:GetAttribute("w" .. i), self:GetAttribute("h" .. i)
        if not meter or not bw or not bh then return end
        local rw, rh = meter:GetWidth() - bw, meter:GetHeight() - bh
        local w, h = floor(rw + 0.5), floor(rh + 0.5)
        if abs(rw - w) > 0.1 or abs(rh - h) > 0.1 then return end
        if w < 0 or w > 65535 or h < 0 or h > 65535 then return end
        for j = 1, 4 do
            if position >= length then break end
            local byte
            if j == 1 then byte = floor(w / 256)
            elseif j == 2 then byte = w % 256
            elseif j == 3 then byte = floor(h / 256)
            else byte = h % 256 end
            if byte < 32 or byte == 127 or byte == 124 or byte == 47 or byte == 92 then return end
            position = position + 1
            checksum = (checksum + byte * position) % 65521
            name = name .. strchar(byte)
        end
    end
    if position == length and checksum == expected then
        self:SetAttribute("macrotext1", "/targetexact " .. name)
    end
]]

function Click.Encode(name)
    if not S.ValidName(name) then return nil end
    local data, checksum = {}, 0
    for i = 1, #name do checksum = (checksum + name:byte(i) * i) % 65521 end
    for i = 1, 16 do
        local at = (i - 1) * 4
        local a, b, c, d = name:byte(at + 1, at + 4)
        data[i] = { (a or 0) * 256 + (b or 0), (c or 0) * 256 + (d or 0) }
    end
    return { length = #name, checksum = checksum, data = data }
end

function Click:Fail(reason)
    if self.failed then return end
    self.failed, self.reason = true, tostring(reason)
    -- Insecure shields swallow clicks even if a client refuses to clear a payload.
    if S.UI then S.UI:BlockAll() end
    S.Print(L("Клики отключены: ") .. self.reason .. L(". /gankmark debug; после боя /reload."))
end

local function setPadding(channel, x, y)
    if channel.x == x and channel.y == y then return true end
    local ok, err = pcall(channel.tip.SetPadding, channel.tip, x, y)
    if not ok then return false, tostring(err) end
    channel.x, channel.y = x, y
    return true
end

local function channelAt(anchor, name)
    local tip = CreateFrame("GameTooltip", name, UIParent, "GameTooltipTemplate")
    tip:SetClampedToScreen(false)
    tip:SetOwner(UIParent, "ANCHOR_NONE")
    tip:SetText(".")
    tip:SetPoint("BOTTOMLEFT", anchor, "TOPLEFT", 0, 0)
    tip:Show()
    tip:SetAlpha(0)
    tip:EnableMouse(false)
    local channel = { tip = tip }
    if type(tip.SetPadding) ~= "function" then error(L("GameTooltip:SetPadding недоступен")) end
    assert(setPadding(channel, 0, 0))
    local meter = CreateFrame("Frame", nil, UIParent, "SecureFrameTemplate")
    meter:SetPoint("BOTTOMLEFT", anchor, "TOPLEFT", 0, 0)
    meter:SetPoint("TOPRIGHT", tip, "TOPRIGHT", 0, 0)
    channel.meter = meter
    tip:HookScript("OnShow", function(self)
        self:SetAlpha(0)
        local x, y = channel.x or 0, channel.y or 0
        channel.x, channel.y = nil, nil
        local ok, err = setPadding(channel, x, y)
        if not ok then Click:Fail(err) end
    end)
    return channel
end

function Click:BuildRow(index, button)
    if S.Combat() or self.failed or self.rows[index] then return end
    if type(SecureHandlerWrapScript) ~= "function" or type(SecureHandlerSetFrameRef) ~= "function" then
        self:Fail(L("защищённые обработчики недоступны"))
        return
    end
    if not self.header then
        self.header = CreateFrame("Frame", nil, UIParent, "SecureHandlerBaseTemplate")
        self.anchor = CreateFrame("Frame", nil, UIParent, "SecureFrameTemplate")
        self.anchor:SetSize(1, 1)
        self.anchor:SetPoint("BOTTOMLEFT", UIParent, "TOPLEFT", 0, 10000)
    end
    local row = { button = button, data = {} }
    row.meta = channelAt(self.anchor, addonName .. "Meta" .. index)
    SecureHandlerSetFrameRef(button, "meta", row.meta.meter)
    for i = 1, self.CHANNELS do
        row.data[i] = channelAt(self.anchor, addonName .. "Data" .. index .. "_" .. i)
        SecureHandlerSetFrameRef(button, "data" .. i, row.data[i].meter)
    end
    button:SetAttribute("type1", "macro")
    button:SetAttribute("macrotext1", "")
    button:SetAttribute("type2", nil)
    -- Modified clicks are intentionally inert too.
    for _, modifier in ipairs({ "shift-", "ctrl-", "alt-", "ctrl-shift-", "alt-shift-", "alt-ctrl-", "alt-ctrl-shift-" }) do
        button:SetAttribute(modifier .. "type1", "")
    end
    SecureHandlerWrapScript(button, "OnClick", self.header, S.ClickSnippet)
    self.rows[index], self.built = row, self.built + 1
    self:Calibrate(index)
end

local function baseSize(channel)
    local w = S.Number(S.Read(channel.meter.GetWidth, channel.meter))
    local h = S.Number(S.Read(channel.meter.GetHeight, channel.meter))
    local tw = S.Number(S.Read(channel.tip.GetWidth, channel.tip))
    local th = S.Number(S.Read(channel.tip.GetHeight, channel.tip))
    if not w or not h or not tw or not th or w <= 0 or h <= 0 then return nil end
    if math.abs(w - tw) > 0.1 or math.abs(h - th) > 0.1 then return nil end
    local scale1 = S.Number(S.Read(channel.meter.GetEffectiveScale, channel.meter))
    local scale2 = S.Number(S.Read(channel.tip.GetEffectiveScale, channel.tip))
    if not scale1 or not scale2 or math.abs(scale1 - scale2) > 0.0001 then return nil end
    return w - (channel.x or 0), h - (channel.y or 0)
end

function Click:Calibrate(index)
    local row = self.rows[index]
    if not row or S.Combat() or self.failed then return end
    row.calibrated = false
    local w, h = baseSize(row.meta)
    if not w then return end
    row.meta.w, row.meta.h = w, h
    row.button:SetAttribute("mw", w)
    row.button:SetAttribute("mh", h)
    for i, channel in ipairs(row.data) do
        w, h = baseSize(channel)
        if not w then return end
        channel.w, channel.h = w, h
        row.button:SetAttribute("w" .. i, w)
        row.button:SetAttribute("h" .. i, h)
    end
    row.calibrated = true
end

local function agrees(channel, x, y)
    if not channel.w or not channel.h then return false end
    local w = S.Number(S.Read(channel.meter.GetWidth, channel.meter))
    local h = S.Number(S.Read(channel.meter.GetHeight, channel.meter))
    return w and h and math.abs(w - channel.w - x) < 0.1 and math.abs(h - channel.h - y) < 0.1
end

local function retryPayload(row)
    row.written = false
    row.meta.x, row.meta.y = nil, nil
    for _, channel in ipairs(row.data) do channel.x, channel.y = nil, nil end
    return false
end

function Click:Assign(index, name)
    local row = self.rows[index]
    if not row or not row.calibrated or self.failed then return false end
    local payload = self.Encode(name)
    if row.name ~= name or not row.written then
        row.written = false
        local ok, err = setPadding(row.meta, 0, 0)
        if not ok then self:Fail(err); return false end
        if payload then
            for i, channel in ipairs(row.data) do
                ok, err = setPadding(channel, payload.data[i][1], payload.data[i][2])
                if not ok then self:Fail(err); return false end
            end
            ok, err = setPadding(row.meta, payload.length, payload.checksum)
            if not ok then self:Fail(err); return false end
        end
        row.name, row.written = name, true
    end
    if not payload then return false end
    if not agrees(row.meta, payload.length, payload.checksum) then return retryPayload(row) end
    for i, channel in ipairs(row.data) do
        if not agrees(channel, payload.data[i][1], payload.data[i][2]) then return retryPayload(row) end
    end
    return true
end

function Click:RefreshCalibration()
    if S.Combat() then return end
    for index in pairs(self.rows) do self:Calibrate(index) end
end
