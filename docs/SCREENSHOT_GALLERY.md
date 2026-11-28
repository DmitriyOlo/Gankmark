# Screenshot gallery / Галерея скриншотов

## Следующая съёмка: 0.16.0 Beta

**Подтверждённых игровых кадров 0.16.0 пока нет.** Изображения настроек и новостей из `analysis/locale0160` и `analysis/news0160`, а также статистики из `analysis/stats0150` — модельные предпросмотры, не снимки игрового клиента. Их нельзя подставлять в галерею как доказательство работы новой версии. Пять опубликованных кадров 0.13.1 описаны ниже отдельно.

### Подготовка

1. Установи `Gankmark-0.16.0.zip` при закрытой игре. Сохрани `WTF` и существующую историю; перед проверкой обновления сделай локальную резервную копию `Gankmark.lua` и `Gankmark.lua.bak`, если они есть. Не отправляй эти файлы публично.
2. Запиши версию игры, язык клиента, разрешение экрана и масштаб интерфейса. Проверь номер **0.16.0** в настройках аддона. Для сопоставимых кадров начни с `/gankmark scale 100`, затем верни удобный масштаб.
3. Снимай непосредственно в игре, по одному основному окну. Убери указатель с текста, если подсказка не является предметом кадра. Сохрани оригинал без дорисованных элементов; закрывай личную переписку и не открывай частные заметки для публичной съёмки.
4. Для английского интерфейса: `/gankmark language en`, затем явная перезагрузка вне боя через настройки. Для русского — `/gankmark language ru`. Сначала сохрани незавершённые заметки. Это проверяет языки аддона; проверка автоматического выбора и кириллицы на английском **клиенте игры** остаётся отдельным сценарием.

### Кадры для галереи

Сначала достаточно английского списка, русского досье, статистики и миникарты. Второй язык тех же окон полезен для проверки длинных подписей. Формат имени: `gankmark-0.16.0-enUS-roster.png`; в подписи укажи фактическую версию и язык.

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

Скриншоты показывают внешний вид. Для поведения нужны действия и результат; полный перечень выхода из Beta находится в [RELEASING_RU.md](RELEASING_RU.md#проверка-в-игре-и-выход-из-beta).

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

Для результата достаточно строки: `0.16.0 / версия и язык клиента / проверка / пройдено, ошибка или не проверено / шаги и фактический результат`. При ошибке приложи её текст и подходящий кадр; перед отправкой диагностики проверь, нет ли личных данных. Успешная модерация площадки и красивая галерея сами по себе не закрывают эти проверки.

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
