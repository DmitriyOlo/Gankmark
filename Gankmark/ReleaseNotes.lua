-- Generated from CHANGELOG.md by scripts/release_notes.py; do not edit.
local _, S = ...
S.ReleaseNotes = {
    version = "0.17.0",
    beta = false,
    enUS = {
        "Storage you control: open Journal & data → Storage. Set separate limits for profiles, events, observation age, locations, personal memories, relationship contacts and death details. Zero means unlimited.",
        "A larger default archive: 3,000 profiles and 12,000 mixed events, with no age expiry. Location lists and personal-data limits are disabled by default.",
        "Preview before cleanup: use Apply limits to save changes. If automatic history would be removed, review the counts and confirm; discarding changes keeps your current records and limits.",
        "Keep your personal records: lower personal-data limits restrict new entries without deleting existing notes, favorites, relationships, death evidence or authored memories. Protected profiles stay when the profile archive is full.",
        "Accurate storage information: statistics and journal counters use your chosen limits, including unlimited storage. The 60-second lost-observation snapshot remains separate from journal retention.",
        "Update without a reset: keep SavedVariables when replacing the addon folder. Existing records and settings are preserved. Raising limits cannot restore history already removed by an earlier version.",
    },
    ruRU = {
        "Хранение под твоим контролем: открой «Журнал и данные → Хранение». Отдельные лимиты для профилей, событий, давности, локаций, воспоминаний, контактов с отношениями и подробностей смертей. Ноль — без ограничения.",
        "Больше места по умолчанию: 3 000 профилей и 12 000 событий разных типов, без удаления по давности. Локации и личные данные по умолчанию не ограничены.",
        "Предпросмотр очистки: изменения сохраняются кнопкой «Применить лимиты». Перед удалением автоматической истории показываются количества и требуется подтверждение; отмена оставляет прежние записи и лимиты.",
        "Личные записи сохраняются: меньшие лимиты ограничивают новые записи, не удаляя прежние пометки, избранное, отношения, подтверждения смерти и твои воспоминания. Защищённые профили остаются при заполнении архива.",
        "Актуальные сведения о хранении: статистика и счётчики журнала учитывают выбранные лимиты, включая отсутствие ограничения. Память пропавшего снимка 60 секунд остаётся отдельной настройкой.",
        "Обновление без сброса: сохрани SavedVariables при замене папки аддона. Существующие записи и настройки остаются. Увеличение лимитов не вернёт историю, уже удалённую прежней версией.",
    },
}
