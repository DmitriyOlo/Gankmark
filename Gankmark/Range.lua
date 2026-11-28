local _, S = ...
local L = S.L or function(text) return text end
local Range = { spells = {}, disabled = false }
S.Range = Range
-- Known hostile item ranges: Nedyar/NameplateDistance (MIT).
-- See THIRD_PARTY_NOTICES.txt. Read-only queries; no items are used.
local items = {
    {5,8149},{5,22432},{10,17626},{10,10699},{20,10645},{20,1191},
    {25,13289},{30,835},{30,7734},{35,18904},{40,4945},{40,8348},
}

function Range.Rebuild()
    Range.spells = {}
    if S.Combat() then Range.pending = true; return end
    Range.pending = false
    if C_Item and C_Item.RequestLoadItemDataByID then
        for _, item in ipairs(items) do pcall(C_Item.RequestLoadItemDataByID, item[2]) end
    end
    if not C_SpellBook or not C_Spell or not Enum or not Enum.SpellBookSpellBank then return end
    local bank, seen = Enum.SpellBookSpellBank.Player, {}
    local count = S.Number(S.Read(C_SpellBook.GetNumSpellBookSkillLines)) or 0
    for i = 1, count do
        local line = S.Read(C_SpellBook.GetSpellBookSkillLineInfo, i)
        local offSpec = type(line)=="table" and S.Number(S.Public(line.offSpecID))
        if type(line) == "table" and (offSpec==nil or offSpec==0) and S.Public(line.shouldHide)~=true then
            local offset = S.Number(S.Public(line.itemIndexOffset)) or 0
            local n = S.Number(S.Public(line.numSpellBookItems)) or 0
            for j = offset + 1, offset + n do
                local item = S.Read(C_SpellBook.GetSpellBookItemInfo, j, bank)
                local id = type(item) == "table" and S.Number(S.Public(item.spellID))
                if id and not seen[id] and S.Read(C_Spell.IsSpellHarmful, id) == true and S.Read(C_Spell.IsSpellPassive,id)~=true then
                    local info = S.Read(C_Spell.GetSpellInfo, id)
                    if type(info) == "table" then
                        local high, low = S.Number(S.Public(info.maxRange)), S.Number(S.Public(info.minRange))
                        if high and high > 0 and low == 0 then
                            seen[id] = true; Range.spells[#Range.spells + 1] = { high, id }
                        end
                    end
                end
            end
        end
    end
end

function Range.Get(unit)
    if Range.disabled then return nil,nil,nil,{status="disabled"} end
    local squared, checked = S.Read(UnitDistanceSquared, unit)
    -- The client can synchronously report a blocked action during the call.
    -- Discard even returned values once that capability has been disabled.
    if Range.disabled then return nil,nil,nil,{status="disabled"} end
    squared = S.Number(squared)
    if checked == true and squared and squared >= 0 then
        local exact = math.sqrt(squared)
        return exact,exact,true,{status="exact",detail="UnitDistanceSquared @"..unit}
    end
    -- A non-attackable opposite-faction player is still detectable, but is not
    -- a valid subject for our harmful spell/item probes.
    if S.Read(UnitCanAttack,"player",unit)~=true then return nil,nil,nil,{status="unattackable"} end
    local groups={}
    local function collect(distance,answer,kind,id)
        local inside=answer==true or answer==1
        local outside=answer==false or answer==0
        if not inside and not outside then return end
        local group=groups[distance] or {}; groups[distance]=group
        local proof=kind.." #"..id.." @"..unit
        if inside then group.inside=group.inside or proof
        else group.outside=group.outside or proof end
    end
    if C_Item and C_Item.IsItemInRange then
        for _, item in ipairs(items) do
            collect(item[1],S.Read(C_Item.IsItemInRange,item[2],unit),L("предмет"),item[2])
            if Range.disabled then return nil,nil,nil,{status="disabled"} end
        end
    end
    if C_Spell and C_Spell.IsSpellInRange then
        for _, spell in ipairs(Range.spells) do
            if not (groups[spell[1]] and groups[spell[1]].inside) then
                collect(spell[1],S.Read(C_Spell.IsSpellInRange,spell[2],unit),L("заклинание"),spell[2])
                if Range.disabled then return nil,nil,nil,{status="disabled"} end
            end
        end
    end
    local lo,hi,answered=0,math.huge,false
    local evidence={status="bounds"}
    for distance,group in pairs(groups) do
        -- A positive check proves an upper bound. At the same range, other
        -- probes can be unavailable for this target; retain the positive proof.
        if group.inside then
            if distance<hi then hi=distance; evidence.upper=group.inside end
            answered=true
        elseif group.outside then
            if distance>lo then lo=distance; evidence.lower=group.outside end
            answered=true
        end
    end
    if not answered then return nil,nil,nil,{status="unknown"} end
    if lo>=hi then
        evidence.status="conflict"
        return nil,nil,nil,evidence
    end
    return lo,hi,false,evidence
end

function Range.Explain(evidence)
    if not evidence then return L("Способ оценки не сохранён") end
    if evidence.status=="disabled" then return L("Проверки дистанции отключены клиентом") end
    if evidence.status=="unattackable" then return L("Атакуемость не подтверждена: проверки предметами/заклинаниями пропущены") end
    if evidence.status=="unknown" then return L("Нет применимых открытых ответов о дальности") end
    if evidence.status=="exact" then return L("Прямой замер: ")..(evidence.detail or "?") end
    local parts={}
    if evidence.status=="conflict" then parts[#parts+1]=evidence.detail or L("Противоречивые проверки: расстояние неизвестно") end
    if evidence.lower then parts[#parts+1]=L("нижняя граница: ")..evidence.lower..L(" (вне дальности)") end
    if evidence.upper then parts[#parts+1]=L("верхняя граница: ")..evidence.upper..L(" (в дальности)") end
    return #parts>0 and table.concat(parts,"; ") or L("Диапазон без сохранённых проверок")
end

function Range.Text(record)
    if not record.rangeLo then return "-" end
    if record.rangeExact then return string.format(L("%.0f ярд"), record.rangeLo) end
    if record.rangeHi == math.huge then return string.format(L(">%d ярд"), record.rangeLo) end
    if record.rangeLo == 0 then return string.format(L("<=%d ярд"), record.rangeHi) end
    return string.format("%d-%d", record.rangeLo, record.rangeHi)
end
