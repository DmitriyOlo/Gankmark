# Remember the name. Watch your back.

Getting ganked is frustrating. Meeting the same player again without recognizing their name makes it worse.

**Gankmark helps you remember the people you meet and recognize familiar threats.** Open-world PvP alerts, a live opponent list and a personal encounter journal — together in one addon.

**WoW Forever 1.60.1 · English / Russian interface · 0.20.0 Release**

In **0.20.0**, a new Home screen brings warning profiles, background mode and daily tools together. The journal has clear actions, filter-aware totals and event badges; roster tooltips are shorter, with details on Shift. Map and statistics navigation, player pause states and preview feedback are clearer. Rejected warnings no longer consume their own cooldown; failed observations visibly pause roster targeting until recovery.

*Русское описание — ниже.*

## Awareness, reminders and event map

Open **Alerts → Rules / Sounds / Banner** to choose signals, listen to them and preview a warning. Warning placement and scale are saved separately from the roster. An important danger, targeting or stealth warning can sound after an ordinary detection without waiting for its cooldown; repeated identical notices are throttled. Global mute, snooze and quiet battleground mode still apply.

Gankmark can record publicly observed **Stealth, Prowl and Vanish casts**. Recording and warnings have separate switches. A disappearing nameplate alone is not evidence of stealth, and the addon cannot reveal an already hidden player. These observations do not add anyone to your blacklist or prove an attack.

Use **More** in a dossier, **Ctrl + right-click** on a roster entry, supported player context menus, or `/gankmark player [Name]` for player actions. Pause ordinary notifications for 15 minutes, until UI reload, or indefinitely while retaining encounters. Current targeting, a manual danger mark and verified past-killer warnings remain distinct from ordinary sightings. Opt in to a reminder for a friendly player to see your saved note when that exact person becomes observable or appears in your group. These reminders run only in the ordinary roster mode with the All alerts profile, respect muting and have a five-minute per-name cooldown. They never send your note to others.

The minimap tooltip now separates current observations from old snapshots and lists the most relevant names. Open **Map** from the journal or `/gankmark map` to explore retained encounters and confirmed deaths by period and map. Map tiles are shown when available, with clustered markers and an event list leading to dossiers. Coordinates mark **your capture-time position**, not the opponent's position. Older events without coordinates remain readable; no coordinates are invented for them.

An isolated window failure no longer stops unrelated refresh stages. Diagnostics retain the first error and a repeat count, while retries are limited. Updating keeps `GankmarkDB`, notes, relationships, storage preferences and schema 11. New UI, sound and client-event behavior still require in-game verification.

## What you get

- **Recognize a past killer.** Get a warning when Gankmark currently observes someone with a verified record of killing your current character, including in background mode. These reminders can be disabled separately.
- **Explore your encounters.** A statistics window charts classes, levels, locations and activity. Compare periods, inspect repeated names, and click a group to browse its players and open dossiers.
- **Put a story to a name.** Keep encounters, personal notes, favorites, relationship tags and dated memories in a player's dossier. Save helpful players and familiar rivals, too.
- **See who is around.** View available names, classes, levels, health and estimated range in a live opponent list. Lost observations remain as clearly marked snapshots for **60 seconds by default**.
- **Keep the screen clear.** Use the compact empty panel, screen-edge positioning and **60–160% scale**, within screen limits. Inactive snapshots do not keep the ordinary combat window expanded.
- **Minimize to the minimap.** The icon is shown by default. Drag it around the minimap; its position is saved. Left-click switches between background mode and the ordinary roster, right-click opens settings, and Shift + left-click opens the journal. Minimizing keeps enabled observation and journal recording running.
- **Choose what deserves attention.** The background roster shows currently observed players who target you, are on your manual watch list, or have a verified past kill when that warning is enabled. A newly confirmed stealth cast can also produce a brief warning. Ordinary meetings and friendly tags do not trigger danger warnings on their own.

## Zones and subzones

New encounters save your zone and named subzone separately, for example **Azshara / Valormok**. The journal, dossier, dated memories, confirmed death details and search show this context. Search can also find a retained earlier location after a player was seen elsewhere. Under **Statistics → Locations**, switch between **Zones** and **Subzones** and click a group to see its players.

This is **your location when the observation was recorded**, not the other player's exact position. Moving between subzones does not create another encounter. Empty or duplicate subzone labels are omitted; older records keep their known zone without inventing a subzone. Existing records and storage preferences are preserved. The locations-per-player limit governs the profile's zone list; event subzones follow the event-history limits.

## Choose how much to keep

Open `/gankmark` → **Journal & data → Storage**. Set separate limits for archive profiles, events, observation age, locations per player, personal memories, relationship contacts and death details per contact. **0 means unlimited.** Defaults are 3,000 profiles and 12,000 mixed events; the other limits are disabled.

Use **Apply limits** to save changes. A preview asks for confirmation before removing existing automatic history. Personal notes, favorites, relationship records, death evidence and authored memories are preserved; lower personal-data limits restrict new entries. Increasing a limit cannot restore history that an earlier version already removed. The 60-second live snapshot remains a separate setting.

## Language and release news

Open `/gankmark` → **Language & news**. Choose **Automatic**, **Русский** or **English**, then use the reload button outside combat. Automatic selects Russian for a Russian game client and English for other client languages. The preference is shared by characters on the same account. Save any unfinished note before reloading: session drafts do not survive `/reload`.

The selected language covers settings, the roster, journal, statistics, alerts, tooltips and diagnostics. Player names, guild names, your own notes and recorded location names keep their original text.

**What's new** shows the current version's highlights in the selected language. A small unread marker stays until you open the window; release news never opens automatically at login or during combat. You can also use `/gankmark news`. The complete release history is included in `CHANGELOG.md`.

## Installation and ordinary updates

With the game closed, place the single supplied **Gankmark** folder in `Interface/AddOns`. Its TOC must be directly inside that folder. For an update, replace the existing addon folder and keep SavedVariables. Enable **Gankmark** and enter `/gankmark`.

Remove `Interface/AddOns/ForeverSentry` if present, including the migration helper from 0.13.0. Since 0.13.1, Gankmark needs no helper and does not import old ForeverSentry data. **Existing Gankmark records and settings are preserved during an ordinary update.** Old ForeverSentry saved files can remain unused on disk.

### Optional: start over

Only to intentionally erase history and settings: close the game, back up any records you want to keep, then remove only `Gankmark.lua`, `Gankmark.lua.bak`, `ForeverSentry.lua` and `ForeverSentry.lua.bak` from `WTF/Account/<account>/SavedVariables`. Never delete the whole `WTF` directory or other addons' data. **This reset is not required for installation or updates.**

## Commands and controls

| Command | Action |
| --- | --- |
| `/gankmark` | Open settings |
| `/gankmark book` | Open the journal |
| `/gankmark map` | Personal event map: retained encounters and confirmed deaths |
| `/gankmark player [Full Name]` | Player actions; without a name, uses the selected player or open dossier |
| Ctrl + right-click on an active roster row | Open player actions without changing the target |
| `/gankmark stats` | Encounter statistics |
| `/gankmark news` | Current release highlights |
| `/gankmark language auto` / `ru` / `en` | Choose a language; apply with an explicit reload |
| `/gankmark person` | Save the targeted player and open their dossier |
| `/gankmark favorites` | Open favorites |
| `/gankmark background on` / `off` | Background mode / ordinary list |
| `/gankmark minimize` | Show the minimap icon and enter background mode |
| `/gankmark minimap on` / `off` / `reset` | Show / hide the icon / reset its position |
| `/gankmark minimapgap 0` | Extra distance from the minimap edge: 0–40 pixels |
| `/gankmark scale 100` | Set panel scale; 60–160% supported |
| `/gankmark knownkillers on` / `off` | Toggle past-killer reminders without deleting history |

The **minus button** shows the minimap icon and enters background mode. Restore the ordinary list with a left-click on the icon or `/gankmark background off`. Icon visibility, edge offset, reset position and minimize are available in **Window and combat → Minimap**.

Left-click an active row to select its player when the client permits it. **Alt + right-click:** dossier. **Shift + right-click:** note. **Right-click:** toggle the manual watch list. The old `/fsentry` command still works.

## Your encounters in charts

Open **Statistics** from the journal, settings or `/gankmark stats`. Explore **Overview, Classes and levels, Locations, and Activity**, with **Today / 7 days / 30 days / Entire archive** shared across the views. Daily bars and hourly intensity cells show the rhythm of saved encounters in the client's local time. Click a class, level range or location to inspect its names and open dossiers.

Counts come from retained encounter events. Unique names are counted once per period; a repeated name has at least two saved encounters. Class and level use each name's latest known encounter snapshot within that period, with unknowns shown separately. Storage is configurable: defaults are 3,000 profiles and 12,000 mixed events, with no age expiry. Any limit can be set to zero for unlimited storage. These charts describe your saved observations, not the whole server or a location's danger.

## Questions you may have

**Will it detect everyone or prevent every gank?** Detection depends on information the client makes available. Gankmark cannot see the whole map, and range may be an estimate.

**How does it know who killed me?** Only sufficient verified evidence from your own open-world death recap creates a killer record. Missing or incomplete evidence stays unknown. Targeting you is not proof of an attack; a past kill is not proof of a current attack.

**Does it automatically blacklist players or share my notes?** No. The watch list is manual; records stay local. Gankmark does not automatically switch your target or send your records to chat or an external service.

**Which languages and game versions are supported?** English and Russian are included in one package. This build targets Forever 1.60.1; compatibility with other WoW versions is not claimed.

## Release and feedback

**0.20.0 retains the Release channel.** The gallery contains in-game captures from earlier versions: the Russian journal, dossiers and statistics, plus roster and alert screenshots. Those images do not validate the new 0.19.0 controls, sounds, map or stealth events. Development also uses automated regression checks. Detection and protected combat actions remain subject to the game client; an unavailable combat layout change may wait until combat ends.

Bug reports and feature ideas are welcome in the project comments, in English or Russian. Include the addon and game versions, steps to reproduce, expected and actual results, and any error text or relevant screenshot. `/gankmark diagnose` opens the diagnostic output.

---

# Запомни имя. Прикрой спину.

Тебя ганкнули. Ты вернулся к своим делам. А при следующей встрече ник обидчика снова ничего тебе не сказал.

**Gankmark помогает запоминать встреченных игроков и узнавать знакомую угрозу.** В одном аддоне — предупреждения для открытого мира, живой список противников и личный журнал встреч.

**WoW Forever 1.60.1 · Русский / English · 0.20.0 Release**

В **0.20.0** новый главный экран объединяет профили тревог, фоновый режим и основные инструменты. В журнале появились понятные действия, счётчики по фильтрам и подписи событий; подсказки списка стали короче, подробности доступны по Shift. Улучшены переходы в карте и статистике, отображение пауз игрока и обратная связь предпросмотра. Отклонённые тревоги больше не расходуют свой интервал; при сбое наблюдения список явно приостанавливает выбор цели до восстановления.

## Тревоги, напоминания и карта событий

В разделе **Тревоги → Правила / Звуки / Баннер** можно выбрать сигналы, прослушать их и открыть пример предупреждения. Положение и масштаб тревоги сохраняются отдельно от основного списка. Важная тревога об опасном игроке, выборе тебя целью или скрытности может прозвучать сразу после обычного обнаружения; одинаковые повторы ограничиваются. Общее отключение звука, пауза и тихий режим на БГ продолжают действовать.

Gankmark записывает доступные клиенту **применения незаметности, крадущегося зверя и исчезновения**. Запись и предупреждения отключаются отдельно. Одно исчезновение пластины не подтверждает скрытность; уже скрытого игрока аддон не раскрывает. Такое наблюдение не добавляет человека в ЧС и не доказывает нападение.

Открой **«Ещё»** в досье, нажми **Ctrl + ПКМ** по строке игрока, используй поддерживаемое контекстное меню или `/gankmark player [Имя]`. Обычные уведомления можно приглушить на 15 минут, до перезагрузки интерфейса или постоянно, продолжая сохранять встречи. Текущий выбор тебя целью, личная опасная метка и подтверждённый прежний убийца остаются отдельными основаниями тревоги. Для дружественного игрока можно отдельно включить напоминание: при доступном наблюдении именно этого человека или его появлении в группе оно покажет твою заметку. Напоминания работают в обычном режиме списка с профилем «Все», соблюдают приглушение и повторяются не чаще раза в пять минут для одного имени. Записи никому не отправляются.

Подсказка миникарты разделяет текущие наблюдения и устаревшие снимки и показывает важные имена. Кнопка **«Карта»** в журнале или `/gankmark map` открывает сохранённые встречи и подтверждённые смерти с выбором периода и карты. Если клиент предоставляет изображение карты, на нём отображаются сгруппированные точки; список событий ведёт в досье. Координаты обозначают **твоё место в момент записи**, а не положение противника. Старые записи без координат остаются читаемыми, неизвестные координаты не дописываются.

Ошибка отдельного окна не останавливает независимые этапы обновления. Диагностика сохраняет первую ошибку и число повторов, частые повторные попытки ограничены. При обновлении сохраняются `GankmarkDB`, заметки, отношения, настройки хранения и схема 11. Новые окна, звуки и события клиента ещё требуют проверки в игре.

## Что умеет Gankmark

- **Узнать прежнего убийцу.** Если аддон наблюдает игрока с подтверждённой записью об убийстве твоего текущего персонажа, он сможет предупредить о новой встрече — даже в фоне. Эти напоминания отключаются отдельно.
- **Посмотреть на встречи в цифрах.** Окно статистики показывает классы, уровни, локации и активность. Выбирай период, находи повторные имена и открывай досье из групп на графиках.
- **Сохранить историю за именем.** В досье собраны встречи, личные пометки, избранное, отношения и отдельные воспоминания. Запоминай не только соперников, но и тех, кто помог тебе.
- **Показать, кто рядом.** Доступные имя, класс, уровень, здоровье и оценка расстояния — в одном списке. Снимок пропавшего игрока хранится **60 секунд по умолчанию** и явно помечается как устаревший.
- **Оставить место для игры.** Пустая панель сворачивается; её можно поставить у края экрана и масштабировать в пределах **60–160%** с учётом размера экрана. Старые снимки не удерживают обычное боевое окно раскрытым.
- **Свернуть к миникарте.** Значок включён по умолчанию. Перетаскивай его вокруг миникарты: положение сохраняется. ЛКМ переключает фон и обычный список, ПКМ открывает настройки, Shift + ЛКМ — журнал. Сворачивание не отключает включённые наблюдение и запись встреч.
- **Показывать важное в фоне.** В списке появляются наблюдаемые сейчас игроки, выбравшие тебя целью, отмеченные для ручного наблюдения или подтверждённо убивавшие тебя, если предупреждение включено. Новое подтверждённое применение скрытности тоже может вызвать короткое предупреждение. Обычные встречи и дружеские метки сами по себе тревогу не вызывают.

## Зоны и подзоны

Новые встречи отдельно сохраняют зону и именованную подзону, например **Азшара / Храбростан**. Место видно в журнале, досье, датированных воспоминаниях, подтверждениях смерти и поиске. Поиск находит и прежнюю сохранённую локацию, даже если позже игрок встретился в другом месте. В **«Статистика → Локации»** переключай **«Зоны / Подзоны»** и нажимай группу, чтобы увидеть игроков.

Это **твоё местоположение в момент записи наблюдения**, а не точные координаты другого игрока. Переход между подзонами не создаёт ещё одну встречу. Пустые и повторяющие зону названия подзон пропускаются; у старых записей остаётся известная зона без выдуманных уточнений. Записи и настройки хранения сохраняются. Лимит локаций на игрока относится к списку зон в профиле; подзоны событий хранятся вместе с историей событий по её лимитам.

## Выбери, сколько хранить

Открой `/gankmark` → **«Журнал и данные» → «Хранение»**. Отдельно настраиваются профили, события, давность наблюдений, локации на игрока, личные воспоминания, контакты с отношениями и подробности смертей на контакт. **0 означает «без ограничения».** По умолчанию — 3 000 профилей и 12 000 событий разных типов; остальные лимиты отключены.

Сохрани изменения кнопкой **«Применить лимиты»**. Перед удалением существующей автоматической истории показывается предварительный расчёт и требуется подтверждение. Личные пометки, избранное, отношения, подтверждения смерти и твои воспоминания сохраняются; меньшие лимиты личных данных ограничивают новые записи. Увеличение лимита не вернёт историю, уже удалённую прежней версией. Память живого снимка 60 секунд остаётся отдельной настройкой.

## Язык и новости версии

Открой `/gankmark` → **«Язык и новости»**. Выбери **«Автоматически»**, **«Русский»** или **English**, затем нажми кнопку перезагрузки вне боя. Автоматический режим выбирает русский для русского клиента игры и английский для остальных языков. Выбор общий для персонажей одной учётной записи. Перед перезагрузкой сохрани незавершённую заметку: черновики текущего сеанса не переживают `/reload`.

Язык меняется в настройках, списке, журнале, статистике, тревогах, подсказках и диагностике. Имена игроков и гильдий, твои заметки и записанные названия локаций остаются в исходном виде.

**«Что нового»** показывает главные изменения текущей версии на выбранном языке. Небольшая отметка остаётся, пока ты не откроешь окно; при входе или в бою новости сами не всплывают. Открыть их можно и командой `/gankmark news`. Полная история находится в `CHANGELOG.md`.

## Установка и обычное обновление

При закрытой игре помести единственную папку **Gankmark** из архива в `Interface/AddOns`. TOC должен лежать непосредственно в этой папке. При обновлении замени прежнюю папку аддона и сохрани SavedVariables. Включи **Gankmark** и введи `/gankmark`.

Если есть `Interface/AddOns/ForeverSentry`, удали эту папку аддона, включая помощник переноса из 0.13.0. Начиная с 0.13.1, Gankmark не требует помощника и не импортирует старые данные ForeverSentry. **При обычном обновлении существующие записи и настройки Gankmark сохраняются.** Старые сохранения ForeverSentry можно оставить на диске: они не используются.

### Необязательно: начать с нуля

Только для намеренного удаления истории и настроек: закрой игру, сохрани резервную копию нужных записей и удали только `Gankmark.lua`, `Gankmark.lua.bak`, `ForeverSentry.lua` и `ForeverSentry.lua.bak` из `WTF/Account/<account>/SavedVariables`. Не удаляй весь `WTF` или данные других аддонов. **При обычной установке и обновлении этот сброс не нужен.**

## Команды и управление

| Команда | Действие |
| --- | --- |
| `/gankmark` | Настройки |
| `/gankmark book` | Журнал |
| `/gankmark map` | Карта сохранённых встреч и подтверждённых смертей |
| `/gankmark player [Полное имя]` | Действия с игроком; без имени — выбранный игрок или открытое досье |
| Ctrl + ПКМ по активной строке списка | Действия с игроком без смены цели |
| `/gankmark stats` | Статистика встреч |
| `/gankmark news` | Изменения текущей версии |
| `/gankmark language auto` / `ru` / `en` | Выбор языка; применяется после явной перезагрузки |
| `/gankmark person` | Сохранить выбранного игрока и открыть досье |
| `/gankmark favorites` | Избранное |
| `/gankmark background on` / `off` | Фон / обычный список |
| `/gankmark minimize` | Показать значок у миникарты и перейти в фон |
| `/gankmark minimap on` / `off` / `reset` | Показать / скрыть значок / сбросить его положение |
| `/gankmark minimapgap 0` | Дополнительный отступ от края миникарты: 0–40 пикселей |
| `/gankmark scale 100` | Масштаб панели; доступно 60–160% |
| `/gankmark knownkillers on` / `off` | Напоминания о прежних убийцах; история сохраняется |

Кнопка **«–»** показывает значок у миникарты и включает фон. Вернуть обычный список можно ЛКМ по значку или командой `/gankmark background off`. Показ значка, отступ от края, сброс положения и сворачивание доступны в **Окно и бой → Миникарта**.

ЛКМ по активной строке выбирает игрока, когда это разрешает клиент. **Alt + ПКМ:** досье. **Shift + ПКМ:** пометка. **ПКМ:** переключение ручного наблюдения. Привычная команда `/fsentry` тоже работает.

## Встречи на графиках

Открой **«Статистика»** из журнала, настроек или командой `/gankmark stats`. Вкладки **«Обзор», «Классы и уровни», «Локации» и «Активность»** используют общий период: **сегодня / 7 дней / 30 дней / весь архив**. Дневные столбцы и распределение по часам показывают ритм сохранённых встреч по местному времени клиента. Нажми на класс, диапазон уровней или локацию, чтобы посмотреть имена и открыть досье.

Числа берутся из сохранившихся событий встречи. Каждое имя учитывается один раз за период; повторное — с двумя и более сохранёнными встречами. Класс и уровень — последние известные сведения из встреч выбранного периода, неизвестные значения показаны отдельно. Хранение настраивается: по умолчанию — 3 000 профилей и 12 000 событий разных типов, без удаления по давности. Любой лимит можно отключить значением 0. Это статистика твоих наблюдений, а не населения сервера или опасности локаций.

## Частые вопросы

**Аддон увидит всех и спасёт от любого ганка?** Обнаружение зависит от доступных данных клиента. Аддон не видит всю карту, а дистанция может быть оценкой.

**Откуда известно, кто меня убил?** Запись создаётся только при достаточном подтверждении из сводки собственной смерти в открытом мире. При неполных данных убийца остаётся неизвестным. Выбор тебя целью не доказывает нападение, а прошлая смерть — новую атаку.

**Игроки автоматически попадают в ЧС? Мои записи кому-то отправляются?** Нет. Список наблюдения ручной, записи локальные. Аддон не переключает цель сам и не отправляет записи автоматически в чат или на внешний сервис.

**Какие версии игры и языки поддерживаются?** Русский и английский интерфейсы входят в один архив. Эта сборка рассчитана на Forever 1.60.1; совместимость с другими версиями WoW не заявлена.

## Релиз и обратная связь

**Версия 0.20.0 сохраняет канал Release.** В галерее — игровые кадры предыдущих версий: русский журнал, досье, статистика, список игроков и уведомления. Эти изображения не подтверждают работу новых настроек, звуков, карты или событий скрытности 0.19.0. При разработке используются и автоматические проверки. Обнаружение и защищённые действия в бою зависят от клиента игры; недоступное изменение окна может ждать окончания боя.

Об ошибках и пожеланиях пиши в комментариях проекта на русском или английском. Для ошибки укажи версии аддона и игры, шаги воспроизведения, ожидаемый и фактический результат, приложи текст ошибки или подходящий скриншот. `/gankmark diagnose` выводит диагностическую информацию.

---

**Created by / Автор: cybersecurity · MIT License.**

Item-range lookup includes material from **Nedyar / NameplateDistance**; the original MIT notice is preserved in `THIRD_PARTY_NOTICES.txt`. Таблица дистанций использует материал Nedyar / NameplateDistance с сохранённым уведомлением об авторстве.

## News & support / Новости и поддержка

Follow public development updates in English and Russian on [Boosty](https://boosty.to/cybersecurityolo). Gankmark is free; all features and updates remain available regardless of donations.

Открытые новости разработки на русском и английском — на [Boosty](https://boosty.to/cybersecurityolo). Gankmark бесплатный: все функции и обновления доступны независимо от донатов.
