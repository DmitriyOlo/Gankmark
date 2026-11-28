-- Generated from CHANGELOG.md by scripts/release_notes.py; do not edit.
local _, S = ...
S.ReleaseNotes = {
    version = "0.20.0",
    beta = false,
    enUS = {
        "A useful Home screen: choose all warnings, important warnings or a quiet journal, switch background mode, and reach the journal, map and statistics directly. Existing preferences stay under your control. Sound and banner previews give feedback beside their controls; the minimap tooltip shows the active warning profile and channels.",
        "A clearer journal: totals follow the selected filters; event badges distinguish encounters, targeting, attacks, deaths and stealth observations. Reset filters, collapse expanded episodes and open player Actions with visible controls.",
        "Less hover clutter: roster tooltips lead with current facts and personal warnings. Hold Shift for sources and history. The Journal button has a full label, and narrow headers avoid brand/version overlap.",
        "Readable player preferences: selected notification pauses are highlighted. Friendly reminders explain when your global mode or that player's pause prevents delivery; the actions window can be moved.",
        "Easier map and statistics navigation: contextual actions recover empty results, selected places have clear headings, markers can be deselected, and chart groups lead to names with a labelled return route. Long labels keep complete tooltips and exact dossier identity.",
        "Fixed warning cooldowns: a warning rejected by the shared delivery policy no longer consumes its own event/name interval. Important later observations can warn normally; suppressed events are not replayed.",
        "Honest observation failures: if a model refresh fails, old roster rows become unavailable for targeting and the panel shows a retry status until fresh data recovers. Stored records are preserved.",
    },
    ruRU = {
        "Полезный главный экран: все предупреждения, только важные или тихий журнал; переключение фона и прямой доступ к журналу, карте и статистике. Прежние настройки остаются под твоим контролем. Результат предпросмотра показан рядом со звуком и баннером; подсказка миникарты показывает профиль тревог и состояние каналов.",
        "Понятнее журнал: счётчики учитывают выбранные фильтры; подписи различают встречи, выбор целью, атаки, смерти и наблюдения скрытности. Появились явные кнопки сброса фильтров, сворачивания эпизодов и действий с игроком.",
        "Короткие подсказки списка: сначала текущие сведения и личные предупреждения. Источники и подробная история доступны по Shift. Кнопка «Журнал» подписана полностью; название и версия не наезжают друг на друга в узком окне.",
        "Наглядные настройки игрока: выбранная пауза выделена. Напоминание о дружественном игроке объясняет, когда его приостановил общий режим или пауза этого имени; окно действий можно перемещать.",
        "Удобнее карта и статистика: пустые результаты предлагают подходящее действие, выбранное место подписано, выделение метки снимается повторным нажатием. Из диаграмм понятнее переход к именам и обратно. Длинные подписи сохраняют полный текст в подсказке и точный переход в досье.",
        "Исправлены паузы тревог: предупреждение, отклонённое общими правилами показа, больше не расходует свой интервал повтора. Следующее подходящее наблюдение может предупредить вовремя; подавленные события не воспроизводятся позже.",
        "Явный сбой наблюдения: если обновление модели не удалось, старые строки недоступны для выбора цели, а панель сообщает о повторной попытке до восстановления свежих данных. Сохранённые записи остаются.",
    },
}
