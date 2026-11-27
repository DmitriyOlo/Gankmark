local _, S = ...
local Health = {}
S.Health = Health

function Health.Sample(record, unit)
    record.displayHP, record.hasHP = S.DisplayNumber(UnitHealth, unit)
    record.displayMax, record.hasMax = S.DisplayNumber(UnitHealthMax, unit)
    record.hp, record.maxHP = S.Number(record.displayHP), S.Number(record.displayMax)
    record.hasPercent = false
    if type(UnitHealthPercent) == "function" and CurveConstants and CurveConstants.ScaleTo100 then
        record.displayPercent, record.hasPercent = S.DisplayNumber(UnitHealthPercent, unit, true, CurveConstants.ScaleTo100)
    end
    if not record.hasPercent and record.hp and record.maxHP and record.maxHP > 0 then
        record.displayPercent, record.hasPercent = record.hp / record.maxHP * 100, true
    end
end

function Health.Draw(row, r)
    row.hpText:SetText("HP -"); row.percent:SetText("")
    row.bar:SetMinMaxValues(0, 100); row.bar:SetValue(0)
    if not r then return end
    local hp, maximum, percent = r.displayHP, r.displayMax, r.displayPercent
    local hasHP, hasMax, hasPercent = r.hasHP, r.hasMax, r.hasPercent
    if r.demo then
        hp, maximum = r.hp, r.maxHP; percent = hp / maximum * 100
        hasHP, hasMax, hasPercent = true, true, true
    end
    local validMax = hasMax and (not r.maxHP or r.maxHP > 0)
    if hasPercent then
        pcall(row.bar.SetValue, row.bar, percent)
        pcall(row.percent.SetFormattedText, row.percent, "%.0f%%", percent)
    elseif hasHP and validMax then
        local ok = pcall(row.bar.SetMinMaxValues, row.bar, 0, maximum)
        if ok then pcall(row.bar.SetValue, row.bar, hp) end
    end
    if hasHP and validMax then pcall(row.hpText.SetFormattedText, row.hpText, "%.0f / %.0f", hp, maximum)
    elseif hasHP then pcall(row.hpText.SetFormattedText, row.hpText, "HP %.0f", hp) end
end
