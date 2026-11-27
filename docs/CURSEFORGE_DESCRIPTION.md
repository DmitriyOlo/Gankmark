# Remember the name. Watch your back.

Getting ganked is frustrating. Meeting the same player again without recognizing their name makes it worse.

**Gankmark helps you remember the people you meet and recognize familiar threats.** Open-world PvP alerts, a live opponent list and a personal encounter journal — together in one addon.

**WoW Forever 1.60.1 · Russian in-game interface · 0.13.0 Beta**

*Русское описание — ниже.*

## What you get

- **Recognize a past killer.** Get a warning when Gankmark currently observes someone with a verified record of killing your current character, including in background mode. These reminders can be disabled separately.
- **Put a story to a name.** Keep encounters, personal notes, favorites, relationship tags and dated memories in a player's dossier. Save helpful players and familiar rivals, too.
- **See who is around.** View available names, classes, levels, health and estimated range in a live opponent list. Lost observations remain as clearly marked snapshots for **60 seconds by default**.
- **Keep the screen clear.** Use the compact empty panel, screen-edge positioning and **60–160% scale**, within screen limits. Inactive snapshots do not keep the ordinary combat window expanded.
- **Choose what deserves attention.** Background mode shows currently observed players who target you, are on your manual watch list, or have a verified past kill when that warning is enabled. Ordinary meetings and friendly tags do not trigger danger warnings on their own.

## Installation

With the game closed, place **both supplied folders** — `Gankmark` and `ForeverSentry` — into `Interface/AddOns`. Enable **Gankmark** and **Gankmark - data migration** for the first launch, then enter `/gankmark`. The small second addon is a legacy-data helper; no separate dependency download is required.

**Upgrading from ForeverSentry:** back up SavedVariables, then replace the entire old `ForeverSentry` addon folder with the supplied helper; do not merge it with old runtime files. Install `Gankmark` alongside it. Check your journal, use `/reload`, and check again after another login. Existing Gankmark data is never overwritten by automatic import. Detailed migration instructions are included in the README.

## Commands and controls

| Command | Action |
| --- | --- |
| `/gankmark` | Open settings |
| `/gankmark book` | Open the journal |
| `/gankmark person` | Save the targeted player and open their dossier |
| `/gankmark favorites` | Open favorites |
| `/gankmark background on` / `off` | Background mode / ordinary list |
| `/gankmark scale 100` | Set panel scale; 60–160% supported |
| `/gankmark knownkillers on` / `off` | Toggle past-killer reminders without deleting history |

Left-click an active row to select its player when the client permits it. **Alt + right-click:** dossier. **Shift + right-click:** note. **Right-click:** toggle the manual watch list. The old `/fsentry` command still works.

## Questions you may have

**Will it detect everyone or prevent every gank?** Detection depends on information the client makes available. Gankmark cannot see the whole map, and range may be an estimate.

**How does it know who killed me?** Only sufficient verified evidence from your own open-world death recap creates a killer record. Missing or incomplete evidence stays unknown. Targeting you is not proof of an attack; a past kill is not proof of a current attack.

**Does it automatically blacklist players or share my notes?** No. The watch list is manual; records stay local. Gankmark does not automatically switch your target or send your records to chat or an external service.

**Does the English description mean an English interface?** The current in-game interface is Russian. This build targets Forever 1.60.1; compatibility with other WoW versions is not claimed.

## Beta and feedback

**0.13.0 has simulated test coverage but has not yet been validated in a live game client.** Combat selection and layout changes depend on the client; an unavailable layout change may wait until combat ends.

Bug reports and feature ideas are welcome in the project comments, in English or Russian. Include the addon and game versions, steps to reproduce, expected and actual results, and any error text or relevant screenshot. `/gankmark diagnose` opens the diagnostic output.

---

# Запомни имя. Прикрой спину.

Тебя ганкнули. Ты вернулся к своим делам. А при следующей встрече ник обидчика снова ничего тебе не сказал.

**Gankmark помогает запоминать встреченных игроков и узнавать знакомую угрозу.** В одном аддоне — предупреждения для открытого мира, живой список противников и личный журнал встреч.

**WoW Forever 1.60.1 · Интерфейс на русском · 0.13.0 Beta**

## Что умеет Gankmark

- **Узнать прежнего убийцу.** Если аддон наблюдает игрока с подтверждённой записью об убийстве твоего текущего персонажа, он сможет предупредить о новой встрече — даже в фоне. Эти напоминания отключаются отдельно.
- **Сохранить историю за именем.** В досье собраны встречи, личные пометки, избранное, отношения и отдельные воспоминания. Запоминай не только соперников, но и тех, кто помог тебе.
- **Показать, кто рядом.** Доступные имя, класс, уровень, здоровье и оценка расстояния — в одном списке. Снимок пропавшего игрока хранится **60 секунд по умолчанию** и явно помечается как устаревший.
- **Оставить место для игры.** Пустая панель сворачивается; её можно поставить у края экрана и масштабировать в пределах **60–160%** с учётом размера экрана. Старые снимки не удерживают обычное боевое окно раскрытым.
- **Показывать важное в фоне.** В этом режиме появляются наблюдаемые сейчас игроки, выбравшие тебя целью, отмеченные для ручного наблюдения или подтверждённо убивавшие тебя, если предупреждение включено. Обычные встречи и дружеские метки сами по себе тревогу не вызывают.

## Установка

При закрытой игре помести **обе папки из архива** — `Gankmark` и `ForeverSentry` — в `Interface/AddOns`. При первом входе включи **Gankmark** и **Gankmark - перенос старых данных**, затем введи `/gankmark`. Второй аддон — маленький помощник переноса; отдельно скачивать зависимости не нужно.

**Обновляешься с ForeverSentry?** Сохрани копию SavedVariables, затем целиком замени старую папку аддона `ForeverSentry` помощником из архива. Не смешивай его со старыми игровыми модулями. Рядом установи `Gankmark`. Проверь журнал, выполни `/reload` и проверь записи после повторного входа. Существующая база Gankmark при автоматическом переносе не перезаписывается. Подробная инструкция есть в README.

## Команды и управление

| Команда | Действие |
| --- | --- |
| `/gankmark` | Настройки |
| `/gankmark book` | Журнал |
| `/gankmark person` | Сохранить выбранного игрока и открыть досье |
| `/gankmark favorites` | Избранное |
| `/gankmark background on` / `off` | Фон / обычный список |
| `/gankmark scale 100` | Масштаб панели; доступно 60–160% |
| `/gankmark knownkillers on` / `off` | Напоминания о прежних убийцах; история сохраняется |

ЛКМ по активной строке выбирает игрока, когда это разрешает клиент. **Alt + ПКМ:** досье. **Shift + ПКМ:** пометка. **ПКМ:** переключение ручного наблюдения. Привычная команда `/fsentry` тоже работает.

## Частые вопросы

**Аддон увидит всех и спасёт от любого ганка?** Обнаружение зависит от доступных данных клиента. Аддон не видит всю карту, а дистанция может быть оценкой.

**Откуда известно, кто меня убил?** Запись создаётся только при достаточном подтверждении из сводки собственной смерти в открытом мире. При неполных данных убийца остаётся неизвестным. Выбор тебя целью не доказывает нападение, а прошлая смерть — новую атаку.

**Игроки автоматически попадают в ЧС? Мои записи кому-то отправляются?** Нет. Список наблюдения ручной, записи локальные. Аддон не переключает цель сам и не отправляет записи автоматически в чат или на внешний сервис.

**Какие версии игры и языки поддерживаются?** Эта сборка рассчитана на Forever 1.60.1, игровой интерфейс на русском. Совместимость с другими версиями WoW не заявлена.

## Бета и обратная связь

**Версия 0.13.0 прошла модельные проверки, но ещё не проверена в живом игровом клиенте.** Боевой клик и изменение окна в бою зависят от клиента; недоступное изменение может ждать окончания боя.

Об ошибках и пожеланиях пиши в комментариях проекта на русском или английском. Для ошибки укажи версии аддона и игры, шаги воспроизведения, ожидаемый и фактический результат, приложи текст ошибки или подходящий скриншот. `/gankmark diagnose` выводит диагностическую информацию.

---

**Created by / Автор: cybersecurity · MIT License.**

Item-range lookup includes material from **Nedyar / NameplateDistance**; the original MIT notice is preserved in `THIRD_PARTY_NOTICES.txt`. Таблица дистанций использует материал Nedyar / NameplateDistance с сохранённым уведомлением об авторстве.
