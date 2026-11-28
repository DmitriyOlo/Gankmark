-- Generated from CHANGELOG.md by scripts/release_notes.py; do not edit.
local _, S = ...
S.ReleaseNotes = {
    version = "0.19.0",
    beta = false,
    enUS = {
        "Warnings you can distinguish: separate sound choices and listening previews for different events. Important escalation can sound immediately after an ordinary sighting; duplicates are throttled and global quiet settings remain effective.",
        "Your warning layout: move, scale, lock and reset the warning banner independently of the roster. Preview placement without creating journal entries or changing targets.",
        "Public stealth observations: record available Stealth, Prowl and Vanish casts with exact player identity. Recording and warning switches are separate; disappearing nameplates alone never establish stealth or an attack.",
        "Player conveniences: dossier actions, supported player menus and Ctrl + right-click open ordinary-notification muting and optional friendly-player reminders. Muting preserves history; reminders never share your notes.",
        "A useful minimap glance: current and stale counts, targeting and remembered threats, with important names and short reasons.",
        "Personal event map: filter retained encounters and confirmed deaths by period and map, inspect grouped points and open dossiers. Points use your position captured at the event; older unknown positions remain unknown. A readable event list remains available when map imagery is unavailable.",
        "More resilient updates: independent refresh stages retain the first error and retry at a bounded rate. Existing records, storage limits and GankmarkDB schema 11 are preserved.",
    },
    ruRU = {
        "Различимые предупреждения: отдельные звуки и прослушивание для разных событий. Важная тревога может прозвучать сразу после обычной встречи; повторы ограничены, общие настройки тишины соблюдаются.",
        "Своё расположение тревоги: баннер можно перемещать, масштабировать, закреплять и возвращать на место независимо от списка. Предпросмотр не записывается в журнал и не меняет цель.",
        "Наблюдения скрытности: доступные применения незаметности, крадущегося зверя и исчезновения записываются с проверкой личности. Запись и предупреждения отключаются отдельно; одно исчезновение пластины не доказывает скрытность или атаку.",
        "Удобные действия с игроком: меню досье, поддерживаемые меню игроков и Ctrl + ПКМ открывают приглушение обычных уведомлений и добровольные напоминания о знакомых своей фракции. История сохраняется; заметки никому не отправляются.",
        "Сводка у миникарты: текущие и устаревшие наблюдения, выбор тебя целью и прежние угрозы, важные имена с короткими причинами.",
        "Карта личных событий: фильтры периода и карты, встречи и подтверждённые смерти, сгруппированные точки и переход в досье. Точка обозначает твоё место в момент события; неизвестные старые координаты не выдумываются. При недоступном изображении карты остаётся читаемый список событий.",
        "Устойчивое обновление: независимые этапы сохраняют первую ошибку и повторяются с ограничением частоты. Записи, настройки хранения и схема GankmarkDB 11 остаются прежними.",
    },
}
