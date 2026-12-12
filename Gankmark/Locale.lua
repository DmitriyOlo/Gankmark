local _, S = ...
-- A single account-wide preference. Source keys are Russian for compatibility
-- with the original UI; every shipped key has an English fallback catalog entry.
local Locale = { active = "enUS", english = {}, conflicts = {} }
S.Locale = Locale
local valid = {auto=true, ruRU=true, enUS=true}
function S.RegisterLocale(entries)
    for key, value in pairs(entries) do
        if Locale.english[key] and Locale.english[key] ~= value then
            Locale.conflicts[#Locale.conflicts+1] = key
        else Locale.english[key] = value end
    end
end
function S.LocaleCode() return Locale.active end
function S.L(text)
    if Locale.active == "ruRU" then return text end
    return Locale.english[text] or text
end
function Locale:Resolve(preference)
    if preference == "ruRU" or preference == "enUS" then return preference end
    return S.Read(GetLocale) == "ruRU" and "ruRU" or "enUS"
end
function Locale:Initialize(input)
    local preference = type(input)=="table" and input.language or "auto"
    self.active = self:Resolve(valid[preference] and preference or "auto")
end
function Locale:Preference()
    local value = S.db and S.db.language
    return valid[value] and value or "auto"
end
function Locale:SetPreference(value)
    if not valid[value] or not S.db then return false end
    S.db.language = value
    return true
end
function Locale:Pending() return self:Resolve(self:Preference()) ~= self.active end
function Locale:Reload()
    if S.Combat() then
        S.Print(S.L("Язык сохранён. Нажми «Применить и перезагрузить» после боя."))
        return false
    end
    if S.Panels and S.Panels.DraftCount and S.Panels:DraftCount()>0 then
        S.Print(S.L("Сначала сохрани или отмени правки. Язык применится после перезагрузки."))
        S.Panels:ShowDrafts()
        return false
    end
    if type(ReloadUI) ~= "function" then
        S.Print(S.L("Перезагрузка недоступна. Выйди из игры и зайди снова, чтобы применить язык."))
        return false
    end
    ReloadUI()
    return true
end
local classes = {
    WARRIOR={"Воин","Warrior"}, PALADIN={"Паладин","Paladin"}, HUNTER={"Охотник","Hunter"},
    ROGUE={"Разбойник","Rogue"}, PRIEST={"Жрец","Priest"}, DEATHKNIGHT={"Рыцарь смерти","Death Knight"},
    SHAMAN={"Шаман","Shaman"}, MAGE={"Маг","Mage"}, WARLOCK={"Чернокнижник","Warlock"},
    MONK={"Монах","Monk"}, DRUID={"Друид","Druid"}, DEMONHUNTER={"Охотник на демонов","Demon Hunter"},
    EVOKER={"Пробудитель","Evoker"},
}
-- Old journal rows predate class tokens. Resolve only exact known class
-- labels for display; never rewrite their saved client text.
local legacyClasses = {}
for token, pair in pairs(classes) do
    legacyClasses[pair[1]]=token;legacyClasses[pair[2]]=token
end
for name, token in pairs({["Воительница"]="WARRIOR",["Охотница"]="HUNTER",["Разбойница"]="ROGUE",
    ["Жрица"]="PRIEST",["Шаманка"]="SHAMAN",["Чернокнижница"]="WARLOCK",["Друидка"]="DRUID",
    ["Монахиня"]="MONK",["Охотница на демонов"]="DEMONHUNTER"}) do legacyClasses[name]=token end
function S.ClassName(token, fallback)
    local pair = classes[S.Text(token) or legacyClasses[S.Text(fallback) or ""] or ""]
    if pair then return pair[Locale.active=="ruRU" and 1 or 2] end
    return S.Text(fallback) or S.L("Класс неизвестен")
end
S.RegisterLocale({
    ["Язык сохранён. Нажми «Применить и перезагрузить» после боя."]="Language saved. Click Apply and reload after combat.",
    ["Перезагрузка недоступна. Выйди из игры и зайди снова, чтобы применить язык."]="Reload unavailable. Log out and back in to apply the language.",
    ["Класс неизвестен"]="Unknown class",
    ["Язык сохранён. Применить: /gankmark language apply или кнопка в настройках."]="Language saved. Apply with /gankmark language apply or the settings button.",
    ["/gankmark language auto|ru|en — язык; language apply — применить вне боя."]="/gankmark language auto|ru|en - language; language apply - apply outside combat.",
    ["news — что нового; language auto|ru|en — язык интерфейса"]="news - what's new; language auto|ru|en - interface language",
})
Locale:Initialize()
