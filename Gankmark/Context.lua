local _,S=...
local L = S.L or function(text) return text end
local C={inBG=false}; S.Context=C

function C:Update()
    local inside,kind=S.Read(IsInInstance)
    if inside~=nil and kind~=nil then self.inBG=inside==true and kind=="pvp" end
    self.quiet=S.db.quietBG and self.inBG or false
end

function C:Muted()
    return not S.db.enabled or self.quiet or (self.snoozeUntil and S.Now()<self.snoozeUntil) or false
end

function C:Status()
    if not S.db.enabled then return L("Наблюдение выключено") end
    if self.quiet then return L("Не мешать на БГ") end
    if self.snoozeUntil and S.Now()<self.snoozeUntil then
        local seconds=math.ceil(self.snoozeUntil-S.Now())
        return string.format(L("Тревоги на паузе %d:%02d"),math.floor(seconds/60),seconds%60)
    end
    return S.Combat() and L("Боевой вид") or L("Наблюдение включено")
end

function C:Snooze(minutes)
    self.snoozeUntil=minutes>0 and S.Now()+minutes*60 or nil
    S.alertUntil=nil
    if S.Panels.banner then S.Panels.banner:Hide() end
end

function C:ApplyVisibility()
    if not S.UI.root then return end
    S.UI:UpdateCollapse(S.UI.collapseTotal or 0,S.UI.collapseDemo)
    local show=S.db.enabled and not self.quiet
    if S.Combat() then
        local parked=S.UI.collapseReady and S.UI.collapseParked and S.UI:CollapseBounds(true)
        self.visibilityPending=show and not S.UI.root:IsShown() and not S.UI.backgroundHidden
            or not show and S.UI.root:IsShown() and not parked or false
        if not show then S.UI:HideTooltip(); S.UI:BlockAll() end
        if self.visibilityPending and show and not self.deferredNotice then
            self.deferredNotice=true
            S.Print(L("Наблюдение включено. Окно появится после боя: клиент не разрешает показать скрытую защищённую панель сейчас."))
        end
        return
    end
    self.visibilityPending=false;self.deferredNotice=nil
    -- A verified parked tree has no on-screen click regions. Keep it shown
    -- while inactive so a later combat enable can restore it via the bridge;
    -- a protected frame hidden here cannot be shown by ordinary combat Lua.
    if show or (S.UI.collapseReady and S.UI.collapseParked and S.UI:CollapseBounds(true)) then
        S.UI.root:Show()
    else S.UI:HideTooltip(); S.UI.root:Hide() end
end
