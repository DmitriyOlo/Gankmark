## Gankmark 0.25.0

The English and Russian guides open with an animated preview of `/gankmark replay demo`. Both versions show a fictional encounter rendered from the replay widgets with substitute fonts. The first sighting, target lock and second opponent are at −19, −12 and −7 seconds. A gap after the public stealth alert has no opponent position. Keep the example label visible when sharing.

The CurseForge [English replay](https://media.forgecdn.net/attachments/2389/815/replay-enus-gif.gif) and [Russian replay](https://media.forgecdn.net/attachments/2389/816/replay-ruru-gif.gif) appear in the gallery and in the matching language sections of the project description.

The 0.25.0 listing summary is “See who targets you in WoW Forever, recognize past gankers and bookmark the last 30 seconds to replay sightings and alerts after a fight. Open-world PvP • EN/RU.”

## Gankmark 0.24.0

The [English tour](GALLERY.md) and [Russian tour](GALLERY_RU.md) show the same fictional encounters. Each language includes the alert storyboard and nine additional previews based on Gankmark 0.24.0 Lua widgets. They use substitute fonts and fallback class symbols. The titles, captions and command strips around the panels are part of the guide. Keep preview labels visible on CurseForge and keep the original in-game captures separate.

The 0.24.0 CurseForge summary was “See who targets you while you quest and recognize a past ganker with the time and place of your last death to them. Open-world PvP for WoW Forever. EN/RU.”

## UX update: 0.20.0

Russian and English widget-layout previews cover Home and advanced settings, journal filtering/expansion/dossiers, player actions, map groups/empty states and statistics drilldown. These are simulations, not native game screenshots. Retain the older in-game images as historical evidence only.

Native follow-up: check Home profiles and background recovery, the smallest roster width, compact/Shift hover, notification-pause states, journal filters and Actions, map selection, statistics return controls, and the observation retry status. Check actual fonts, layers, mouse interception and protected clicks in and out of combat. Ordinary updating must keep SavedVariables. No native 0.20.0 evidence is yet available.

## Native map correction check: 0.19.1

The supplied 0.19 map screenshot shows a loaded Stranglethorn base map, 127 period events, 2 positioned records and a grouped marker rendered as a pale square. Middle-dot separators appear as missing glyphs. This is evidence of those states and defects only.

After updating, verify in both languages:

- A group of two displays a readable number over the map; selecting it visibly highlights the group and lists its exact members.
- Explored map details render when the public API supplies them; missing optional imagery preserves the base map and list.
- Records without coordinates open a wide archive grouped by saved zone/subzone, with searchable names and locations.
- The selected map/group totals remain distinct from the period totals. Changing period, kind, location or search clears obsolete selection.
- Long names, places, dates, empty results, list paging and smaller resolutions remain readable; dossier navigation preserves drafts.

Automated checks and synthetic widget renders are not native game screenshots.

# Screenshot gallery / Галерея скриншотов

## Проверка и новые кадры 0.19.0

Для новых функций 0.19.0 игровые кадры и результаты проверки пока не получены. Снимки предыдущих версий ниже остаются историческими: они не подтверждают новые звуки, баннер, скрытность, карту и персональные уведомления. Модельные проверки не выдаются за проверку игрового клиента.

Установи сборку **0.19.0** обычным обновлением при закрытой игре, сохранив SavedVariables. Проверь номер версии в настройках. Для отчёта укажи версию и язык клиента, разрешение, масштаб и фактический результат. Сохраняй оригинальные снимки; для публичной галереи выбирай записи без личных заметок и переписки. Окна снимай по одному, если перекрытие не является предметом ошибки.

| Короткая проверка | Что должно получиться | Полезный кадр |
| --- | --- | --- |
| **Тревоги → Звуки / Баннер** | Прослушай категории, выбери «Без звука» для одной и затем отключи общий звук: отключённый звук не воспроизводится. В предпросмотре разблокируй, передвинь, измени масштаб и снова закрепи баннер. После `/reload` положение и масштаб сохранены; предпросмотр не добавил событий и не сменил цель. | Один кадр расположения баннера; если это пример, подпись «Preview / Предпросмотр». Звук подтверждай текстом или короткой записью экрана со звуком. |
| **Миникарта и фон** | Нажми «–», наведи на значок: текущие игроки и старые снимки указаны раздельно. ЛКМ возвращает обычный список, ПКМ — настройки, Shift + ЛКМ — журнал. Перенос значка и положение баннера не меняют положение друг друга. После исчезновения источника имя не остаётся текущей угрозой. | Подсказка значка с одним реальным наблюдением и, если есть, старым снимком. Пустой список тоже допустим; не дорисовывай данные. |
| **Публичная скрытность** | Если при обычной игре доступно подтверждённое применение скрытности противником, проверь короткую тревогу и отдельное событие в журнале. Выключение только предупреждений сохраняет запись; выключение наблюдения скрытности прекращает новые записи этого типа. Смена цели или исчезновение пластины сами по себе не создают скрытность, нападение или ЧС. | Реальное предупреждение и отдельно его запись. Без подходящего публичного события отметь «не проверено», а не «не работает». |
| **Приглушение одного имени** | Через «Ещё» в досье или Ctrl + ПКМ по активной строке включи паузу обычных уведомлений. Встречи продолжают сохраняться, заметка остаётся. «До перезагрузки UI» прекращается после `/reload`, постоянная настройка сохраняется. Текущий выбор тебя целью и явно сохранённая опасность не превращаются в обычную приглушённую встречу. | Окно действий с выбранным точным полным именем и режимом приглушения. Если меню клиента недоступно, используй `/gankmark player`. |
| **Напоминание о дружественном игроке** | Для знакомого отдельно включи напоминание. В обычном режиме и профиле «Все» оно может появиться при доступной новой встрече или его появлении в группе. В фоне, профиле «Важные»/«Без тревог» и при приглушении имени напоминания нет. Для проверки повторения учитывай интервал пять минут. | Уведомление без частного текста либо отдельно окно настройки. Не отправляй чужому игроку сообщения для этой проверки. |
| **Карта событий** | Открой `/gankmark map`, переключи период, встречи/смерти, карту и «Без координат». Новая точка соответствует твоему месту записи. Нажатие группы точек показывает её события, запись открывает нужное досье. Старые неизвестные координаты не появляются задним числом. При недоступной картинке карты список остаётся читаемым. | Карта с доступными точками и отдельный кадр «Без координат». Если подтверждённых смертей нет, пустой фильтр — корректный результат. |
| **Языки и сохранение данных** | Повтори основные окна на русском и английском после явной смены языка и перезагрузки вне боя. Имена, заметки, прежние встречи и лимиты хранения остаются прежними. Диагностика не содержит повторяющейся ошибки новой подсистемы. | Один RU и один EN кадр новых окон; при дефекте — исходный кадр и текст ошибки. |

Не нужно специально умирать или добиваться подходящего события для отчёта. Проверка фактической смерти и поведения защищённого выбора цели в бою остаётся отдельной: отсутствие таких событий не заменяется предположением. Для краткого результата достаточно `0.19.0 / клиент и язык / сценарий / пройдено, ошибка или не проверено / фактический результат`. Формат имён новых изображений: `gankmark-0.19.0-ruRU-alert-layout.png`, `gankmark-0.19.0-enUS-event-map.png`.

## Игровые снимки серии 0.16 — получены 28.11.2026

Пользователь предоставил восемь новых снимков игрового клиента после публикации 0.16.0 и разрешил готовить Release. На них видны русский журнал, досье, фильтры, сортировка и все четыре раздела статистики. **Номер сборки на самих снимках не отображается.** Для публикации используем подпись «0.16 series / серия 0.16», а связь с 0.16.0 фиксируем по контексту предоставления. Это кадры до подготовки 0.16.1, не доказательство выполнения исправления подписи активности в 0.16.1.

В показанной выборке согласуются 30 уникальных имён и 35 встреч: суммы классов и уровней равны 30, локаций и часовых значений — 35; 5 повторно встреченных имён составляют округлённые 17%. Архив содержит 40 событий; хроника отдельно показывает пять эпизодов с выбором целью. Такой визуальный контроль не подтверждает всю исходную историю или все способы подсчёта.

Снимки подтверждают читаемость показанных русских окон и отсутствие прежнего перемешивания настроек с журналом в этих состояниях. Они не подтверждают английский интерфейс, клики в бою, загрузку SavedVariables при обновлении, сведения о смерти или поведение миникарты. Изображения из `analysis/locale0160`, `analysis/news0160` и `analysis/stats0150` остаются модельными предпросмотрами и не используются как игровые кадры. Историческая галерея 0.13.1 сохранена ниже.

### Оригиналы и отбор

Файлы не изменялись. Все восемь PNG меньше 2 MB, поэтому для текущего ограничения CurseForge конвертация не нужна. Исходники остаются вне исходного кода аддона.

| Оригинал | Содержание | Размер | Байт | SHA-256 |
| --- | --- | --- | --- | --- |
| `image(20261128-031039).png` | Хроника встреч без подсказки | 1563 × 1080 | 204970 | `47268a3c540069274f7462f3fb29aca57807220e47e88720fff46f5b87bc318d` |
| `image(20261128-031112).png` | Досье и раскрытые эпизоды | 1541 × 1073 | 181848 | `ec352197a2eebea5950e862b615ef34e8302a57356f23e7e736e1f49246017e1` |
| `image(20261128-031208).png` | Фильтр выбора целью и его подсказка | 1594 × 1079 | 265407 | `128d8b70d6392f333509c9df77e3ce9eac2bf35a2ce3cda81a1f8cec5ecbff3c` |
| `image(20261128-031222).png` | Сортировка по частоте и её подсказка | 1562 × 1071 | 209141 | `a8fc9b5924b2f8e3da7990cf970c7c4e03df02819e4d436e60b99001cc247101` |
| `image(20261128-031238).png` | Статистика: обзор | 1704 × 1182 | 166802 | `73bb620dea95f72bea49e29e161b03a9a475a0969cdf1f5a0e9679da30caafe1` |
| `image(20261128-031310).png` | Статистика: классы и уровни | 1695 × 1175 | 140106 | `e486a1cb659da9f98c1bb59343c03888e20e52cb6004ab9bbd46cbc12bdaa9c3` |
| `image(20261128-031345).png` | Статистика: локации | 1693 × 1169 | 135550 | `8e9162d3784b8be9c5e8f6d5c9f628e7c367ba833c7d95b95e77fbe160b2b066` |
| `image(20261128-031401).png` | Статистика: активность и часовая подсказка | 1705 × 1178 | 165617 | `7902131ffd55f388db4d2389f327cf7fff175a387db1b920061f35f409a496f6` |

### Пять кадров для публикации

**Загружено и проверено в CurseForge Media 28.11.2026:** все пять исходных PNG, заголовки и двуязычные описания сохранены; после перезагрузки страницы результат подтверждён. Обзор статистики отмечен Feature Media (оранжевая звезда); прежний кадр обнаружения противника также остаётся отмеченным. Всего в галерее 10 изображений. Порядок вручную не менялся: сначала пять исторических кадров 0.13.1, затем новая партия — обзор, классы и уровни, локации, хроника, досье. Новому обзору не назначалось первое место в общем списке. Эти пять кадров не перекрыты подсказками; заголовки укладываются в 128 знаков, описания — в 256.

| Файл | Title / Заголовок | Description / Описание |
| --- | --- | --- |
| `image(20261128-031238).png` | Encounter statistics / Статистика встреч | 0.16 series, Russian UI. In-game overview: unique names, encounters, repeat players and recent activity. / Серия 0.16, русский интерфейс. Обзор: имена, встречи, знакомые игроки и активность. |
| `image(20261128-031310).png` | Classes and levels / Классы и уровни | 0.16 series, Russian UI. Class and level distributions of unique observed names in the selected period. / Серия 0.16. Классы и уровни встреченных игроков за выбранный период; каждое имя учитывается один раз. |
| `image(20261128-031345).png` | Encounter locations / Локации встреч | 0.16 series, Russian UI. Locations ranked by saved encounters, with counts and shares. Frequency is not danger. / Серия 0.16. Локации по сохранённым встречам: количество и доли. Частота не означает опасность. |
| `image(20261128-031039).png` | Encounter journal / Хроника встреч | 0.16 series, Russian UI. A chronological in-game journal with dates, locations, filters and links to dossiers. / Серия 0.16. Игровая хроника: даты, локации, фильтры и переходы в досье. |
| `image(20261128-031112).png` | Player dossier / Досье игрока | 0.16 series, Russian UI. An archived player dossier with encounter episodes, factual observations and note controls. / Серия 0.16. Досье из архива: эпизоды встреч, наблюдения и управление личными пометками. |

Кадры `031208` и `031222` полезны для проверки подсказок и фильтров, но дублируют хронику. Кадр `031401` сохраняем как свидетельство игрового отображения активности: в нём видна форма «1 дней», исправляемая в 0.16.1, а подсказка закрывает часть заголовка. Для основной галереи лучше новый снимок активности после обновления, без подсказки, либо отдельный кадр с подсказкой как предметом демонстрации. Не ретушировать старую подпись в исходном кадре.

## Дополнительная съёмка и проверка 0.16.1

Новые кадры миникарты, живого списка, английского интерфейса и новостей дополнят галерею. Выпуск Release выбран владельцем проекта; приведённые ниже проверки остаются полезным перечнем наблюдений, а не утверждением, что все сценарии уже выполнены.

### Подготовка

1. Установи `Gankmark-0.16.1.zip` при закрытой игре. Сохрани `WTF` и существующую историю; перед проверкой обновления сделай локальную резервную копию `Gankmark.lua` и `Gankmark.lua.bak`, если они есть. Не отправляй эти файлы публично.
2. Запиши версию игры, язык клиента, разрешение экрана и масштаб интерфейса. Проверь номер **0.16.1** в настройках аддона. Для сопоставимых кадров начни с `/gankmark scale 100`, затем верни удобный масштаб.
3. Снимай непосредственно в игре, по одному основному окну. Убери указатель с текста, если подсказка не является предметом кадра. Сохрани оригинал без дорисованных элементов; закрывай личную переписку и не открывай частные заметки для публичной съёмки.
4. Для английского интерфейса: `/gankmark language en`, затем явная перезагрузка вне боя через настройки. Для русского — `/gankmark language ru`. Сначала сохрани незавершённые заметки. Это проверяет языки аддона; проверка автоматического выбора и кириллицы на английском **клиенте игры** остаётся отдельным сценарием.

### Кадры для галереи

Сначала достаточно английского списка, русского досье, статистики и миникарты. Второй язык тех же окон полезен для проверки длинных подписей. Формат имени: `gankmark-0.16.1-enUS-roster.png`; в подписи укажи фактическую версию и язык.

| Кадр | Что сделать и показать | Язык / условие |
| --- | --- | --- |
| Живой список | Наблюдаемый сейчас игрок: читаемые имя, класс, уровень, HP и доступная оценка дальности. Сохрани часть игрового мира вокруг окна. | EN; затем RU для проверки вёрстки |
| Память 60 секунд | Потеряй источник наблюдения естественным образом; покажи серую строку с отметкой устаревших данных. Исчезновение строки после минуты проверь отдельно: запись в журнале должна остаться. | RU или EN; не выдавать старый HP за текущий |
| Журнал и досье | `/gankmark book`: одно раскрытое досье и его встречи, без окна настроек поверх. Выбери запись без личного текста. Допустим встроенный пример, но подпись обязана говорить «Demo / Вымышленные данные». | RU; EN того же окна при возможности |
| Статистика | `/gankmark stats`: обзор с выбранным периодом, классы/уровни и локации. Сними отдельные кадры; для активности полезен график с подсказкой точного значения. | Хотя бы один EN и один RU; только имеющиеся данные |
| Миникарта и фон | Кнопка «–»: видимый значок у миникарты, свободный экран. Дополнительно снимок после возврата списка ЛКМ. | Любой; пара «свёрнуто / возвращено» |
| Предупреждение о прежнем убийце | Только реальная новая встреча с игроком, для которого есть подтверждение собственной смерти текущего персонажа в открытом мире. Сними уведомление и, отдельно, соответствующее основание в досье. | Условный кадр: если такого события нет, пропусти. Обычное «Противник вернулся» и ручная метка не заменяют его |
| Язык и новости | Раздел «Язык и новости» с текущим выбором; отдельный `/gankmark news` с читаемыми изменениями. | RU + EN; не открывать два окна одновременно |

Не исправляй обнаруженный дефект на самом изображении. Для отчёта сохрани проблемный кадр, а в публичную галерею добавляй новый после исправления. Вместо скриншота данных, которые пока не появились, отметь «не проверено / нет подходящего события».

### Короткий игровой прогон

Скриншоты показывают внешний вид. Для поведения нужны действия и результат; полный перечень проверок находится в [RELEASING_RU.md](RELEASING_RU.md).

| Проверка | Ожидаемый результат |
| --- | --- |
| Обновление и повторный вход | Заранее выбранные заметка, избранное, встреча и настройки сохранились после замены папки аддона, `/reload` и выхода/входа. Сброс SavedVariables не выполнялся. Чистую установку проверять отдельно, не стирая рабочую историю. |
| Бой с мобом | При отсутствии активных игроков панель компактна, даже если остались серые снимки. Она не перекрывает игру невидимой областью мыши. |
| Выбор игрока в бою | ЛКМ по текущей активной строке выбирает именно показанного игрока, включая появившегося после начала боя. Нет сообщения о заблокированном действии; цель не переключается сама. Короткая запись экрана полезнее одного кадра. |
| Память и фон | При настройке 60 с старый снимок исчезает из обычного списка после срока, досье остаётся. Сворачивание не выключает включённое наблюдение; не включает ранее выключенное. В фоне обычная встреча сама по себе не становится тревогой. |
| Миникарта и окна | ЛКМ возвращает список, ПКМ открывает настройки, Shift + ЛКМ — журнал. Положение значка сохраняется после `/reload`. Настройки, журнал, статистика и новости не перемешивают свои элементы; положение у края и масштаб не обрезают управление. |
| RU/EN и новости | Ручной выбор каждого языка применяется только по явной перезагрузке вне боя и сохраняется. Имена и авторские записи не изменились, кириллица читается. При входе/в бою новости не всплывают; отметка прочтения сохраняется. |
| Статистика | Периоды, вкладки и переход из группы в досье работают. Для малого известного примера числа совпадают с сохранёнными встречами; повторная встреча не равна новому имени. Просмотр не меняет историю. |
| Подтверждённый убийца | При наличии достаточных данных о собственной смерти новая текущая встреча вызывает подходящее предупреждение. Выключение предупреждений сохраняет историю. Без подтверждения убийца не назначается по догадке. Если проверить не удалось, сценарий остаётся открытым. |

Для результата достаточно строки: `0.16.1 / версия и язык клиента / проверка / пройдено, ошибка или не проверено / шаги и фактический результат`. При ошибке приложи её текст и подходящий кадр; перед отправкой диагностики проверь, нет ли личных данных. Успешная модерация площадки и красивая галерея сами по себе не закрывают эти проверки.

## Дополнительная проверка хранения 0.17.0

Игровые кадры настроек хранения 0.17.0 пока не получены. Старые изображения серии 0.16 показывают прежние значения 300/600 и не подтверждают новые лимиты. Нужен отдельный кадр **«Журнал и данные → Хранение»** на русском и английском и проверка обоих разделов.

Проверь сохранение введённых чисел после применения и `/reload`; режим 0 «без ограничения»; отмену уменьшения лимита; точный предварительный расчёт перед удалением автоматической истории. Для проверки удаления используй резервную копию или отдельную тестовую базу. Личные пометки, избранное, отношения, воспоминания и подтверждения смерти должны оставаться доступны при снижении личных лимитов. В статистике должны отображаться действующие значения или отсутствие ограничения. Записывай фактические результаты отдельно от модельных тестов.

## Историческая галерея 0.13.1

These five images were supplied by the user on 2026-11-28 (Moscow date). They show **Gankmark 0.13.1** in the game with a Russian interface. They are not screenshots of the 0.13.2 fixes. They are publication assets, not a full client validation record.

Publication target: [Gankmark on CurseForge](https://www.curseforge.com/wow/addons/gankmark/preview). **Uploaded and verified in the author Media tab on 2026-11-28.** All five titles and descriptions were saved. Detection is first and featured; remaining order: memory, details, settings, return. Public Gallery navigation remains disabled while the project awaits moderator approval.

The originals remain outside the source repository. The hashes below identify the user-provided PNGs, not any size-limited upload derivatives. Preserve the visible version and gameplay content when preparing uploads. Titles are limited to 128 characters and descriptions to 256 characters in the current author form.

## 1. Opponent detected / Противник обнаружен

- Original: `image(20261127-230446).png`
- Dimensions: 2048 × 1037
- Original SHA-256: `b5c7989ac68e540dde953f2fb5c7c728d1af999c25a61eeb370733a08a1edd3b`

Caption / Подпись:

0.13.1, Russian UI. In-game detection alert and opponent list with active and remembered rows. / Предупреждение об обнаружении в игре и список с активным наблюдением и сохранённым снимком.

## 2. Live player details / Данные наблюдаемого игрока

- Original: `image(20261127-230511).png`
- Dimensions: 1525 × 569
- Original SHA-256: `ec2feb0007223830081e928cb59d866df4f10d14350d0135840dd23af28d6651`

Caption / Подпись:

0.13.1, Russian UI. An active observation with class, level, health, estimated range and encounter count. / Активное наблюдение: класс, уровень, здоровье, оценка дальности и число встреч.

## 3. Opponent returns / Противник вернулся

- Original: `image(20261127-230410).png`
- Dimensions: 2048 × 1143
- Original SHA-256: `7ba654db91689ea30f4d99d9e1cfdb4b11b62a18ddd0c142914a7347c9cf316e`

Caption / Подпись:

0.13.1, Russian UI. A return alert for an observed opponent; this is not evidence of an attack or kill. / Повторное обнаружение противника. Само уведомление не означает, что этот игрок нападал или убивал.

## 4. Observation memory / Память наблюдений

- Original: `image(20261127-230112).png`
- Dimensions: 888 × 664
- Original SHA-256: `b952c5cce3d69b1f2cc777c88a42b8c1ea18744cfb97bc1d9b30c08e7f63aa07`

Caption / Подпись:

0.13.1, Russian UI. Grey rows retain the last observation for 60s by default; journal records remain. / Серые строки хранят последний снимок 60 с по умолчанию; записи журнала сохраняются.

## 5. Observation settings / Настройки наблюдения

- Original: `image(20261127-214549).png`
- Dimensions: 1339 × 1117
- Original SHA-256: `c54a1ee669160d663243ca3477159aced8e24a8b4d466ae38a72f376cb441c6b`

Caption / Подпись:

0.13.1, Russian UI. Observation controls, nameplate range preset, battleground quiet mode and search. / Управление наблюдением, настройка дальности пластин, тихий режим на БГ и поиск.

## Selection notes

- Do not use the compact header shots as showcase images: they expose the title/status spacing defect corrected in 0.13.2.
- Do not use screenshots where settings and the journal interleave. New journal screenshots should show one readable window after verifying the fix.
- Journal demo screenshots contain fictional names and events and must be explicitly labeled as demo data if published later. None of the five images above is a demo journal.
- The return alert is a normal observation notification. It must not be described as a verified killer warning.
- The displayed range is client-dependent and may be estimated; the images do not establish detection at an exact distance or whole-map coverage.
- These screenshots do not establish protected combat targeting, database retention through an update, correct death-recap capture or complete native validation.

## Upload file preparation

CurseForge rejected files larger than 2 MB. Detection and return screenshots were transcoded to JPEG (quality 92, 4:4:4, original resolution) without cropping or changing interface content. The other three were uploaded as original PNGs.

- 01-opponent-detection.jpg: 495323 bytes; SHA-256 `094878d794f6ce8bf3f7680a0830c7de6b268f53bc41423914d476679fef7078`.
- 03-opponent-return.jpg: 569488 bytes; SHA-256 `4a77896b02e80ecd07134ad37ae219da88ba2aac37173e326b1545f29037b5be`.

## Проверка подзон 0.18.0

1. В именованной подзоне запиши новую встречу: проверь «зона / подзона» в журнале и досье.
2. Перейди в другую подзону при непрерывном наблюдении: счётчик встреч не должен увеличиться; последняя локация профиля обновляется.
3. Найди игрока по прежней подзоне, затем проверь «Статистика → Локации → Подзоны». Старые записи без подзоны остаются отдельной группой неизвестных.
4. Выполни /reload: записи, подзоны, заметки и выбранные лимиты должны сохраниться. Повтори отображение на RU/EN.
5. При естественной смерти с доступной сводкой проверь исходное место гибели, даже если сводка появилась после смены места.

Эти сценарии пока не проверены в игровом клиенте; модельные проверки не заменяют нативную валидацию.
