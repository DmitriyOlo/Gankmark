# Changelog

## 0.13.2 — Gankmark — Beta

- **Readable compact header:** the status starts after the rendered Gankmark title and ends before the sound button, instead of using the old fixed title width.
- **One reading panel at a time:** opening settings, the journal, the archive or diagnostics closes the other main reading panels. Their controls no longer interleave when the windows occupy the same area. This also covers direct commands and the journal demo.
- **Drafts retained:** changing the reading panel keeps personal-note and dated-memory drafts for the current session. Transient note and copy overlays remain separate.
- **Ordinary update:** the database name and format are unchanged. Existing Gankmark records and settings stay in place; no SavedVariables reset is needed.

User screenshots of **0.13.1** supplied evidence of native roster, notifications, settings and journal rendering and exposed the defects above. They do not validate **0.13.2**, protected combat actions, saved-data loading or death evidence. The new version remains **Beta** pending in-game checks.

Validation: **1,947 simulated Lua 5.1 assertions across 12 suites; 28 Lua files compiled**. Target: WoW Forever 1.60.1 / Interface 16001. Interface language: Russian.

## 0.13.2 — Gankmark — бета

- **Читаемая свёрнутая панель:** статус начинается после фактической ширины названия Gankmark и заканчивается до кнопки звука. Старый фиксированный отступ больше не используется.
- **Одно основное окно за раз:** настройки, журнал, архив и диагностика закрывают другие основные окна при открытии. Их элементы больше не перемешиваются на одном участке экрана. Правило действует и для прямых команд, и для примера журнала.
- **Черновики сохраняются:** переключение основных окон оставляет черновики личной пометки и воспоминания до конца текущего сеанса. Вспомогательные окна пометки и копирования работают отдельно.
- **Обычное обновление:** имя и формат базы не изменились. Существующие записи и настройки Gankmark сохраняются; сброс SavedVariables не нужен.

Пользовательские скриншоты **0.13.1** показали список, уведомления, настройки и журнал в живом клиенте и помогли найти эти дефекты. Они не подтверждают работу **0.13.2**, защищённых действий в бою, загрузки сохранений или сведений о смерти. До проверки в игре новая версия остаётся **Beta**.

Проверки: **1 947 модельных утверждений Lua 5.1 в 12 наборах; скомпилированы 28 Lua-файлов**. Целевая версия: WoW Forever 1.60.1 / Interface 16001. Интерфейс на русском.

## 0.13.1 — Gankmark — Beta

- **One-folder installation:** the installation ZIP contains only `Gankmark/`. Remove any old `Interface/AddOns/ForeverSentry` folder, including the 0.13.0 helper.
- **Independent initialization:** the legacy-data helper and automatic ForeverSentry import are removed. A fresh Gankmark install starts with a new database; old saved files do not populate it.
- **Existing Gankmark records stay:** ordinary updates preserve `GankmarkDB`, including history, notes and settings. Installing the new addon folder does not require deleting SavedVariables.
- **Clear reset instructions:** English and Russian documentation distinguishes normal updates from an optional, deliberate reset of only the named Gankmark and ForeverSentry saved files while the game is closed.
- **Updated packaging guidance:** release instructions now use one installation root and the two version declarations in `Gankmark.toc` and `Compat.lua`.

Target: **WoW Forever 1.60.1 / Interface 16001**. Interface language: **Russian**. Simulated tests are part of development; **0.13.1 has not yet been validated in a live game client**.

## 0.13.1 — Gankmark — бета

- **Одна папка для установки:** в установочном ZIP только `Gankmark/`. Старую `Interface/AddOns/ForeverSentry`, включая помощник из 0.13.0, нужно удалить.
- **Самостоятельный запуск:** удалены помощник и автоматический импорт ForeverSentry. Новая установка Gankmark начинает с чистой базы; старые сохранения не заполняют её.
- **Существующие записи Gankmark сохраняются:** обычное обновление сохраняет `GankmarkDB`, включая историю, пометки и настройки. Для установки новой папки аддона удалять SavedVariables не нужно.
- **Понятный порядок сброса:** русские и английские инструкции отделяют обычное обновление от добровольного удаления только указанных сохранений Gankmark и ForeverSentry при закрытой игре.
- **Обновлены инструкции выпуска:** один корень в архиве, два объявления версии — в `Gankmark.toc` и `Compat.lua`.

Целевая версия — **WoW Forever 1.60.1 / Interface 16001**, интерфейс — **русский**. При разработке используются модельные проверки; **версия 0.13.1 ещё не проверена в живом клиенте**.

## 0.13.0 — Gankmark — Beta

- **New name and identity:** ForeverSentry becomes Gankmark. The main addon folder, saved database and primary command are now `Gankmark`, `GankmarkDB` and `/gankmark`. `/fsentry` remains a command alias.
- **Recognize a past killer on a new sighting:** a currently observed player with a verified past kill of the current character can trigger a warning and appear in background mode. This option can be disabled separately. A stale sighting, a generic relationship tag or an unverified attack claim is not enough; the feature does not add players to the manual blacklist.
- **Preserve existing journals:** a bundled ForeverSentry compatibility helper loads the legacy SavedVariables. Gankmark copies them only when its own database does not yet exist. Existing Gankmark data is not overwritten, and the old database remains available for backup.
- **Public release materials:** updated branding, MIT attribution to cybersecurity, English and Russian instructions, and installation guidance for the first upgrade.

The 60-second default observation memory, compact combat behavior, field journal, notes, favorites and manual targeting remain. Automatic blacklist collection stays disabled. Detection, range and death evidence still depend on information available from the client.

Target: **WoW Forever 1.60.1 / Interface 16001**. Interface language: **Russian**. Development uses simulated tests; **0.13.0 has not yet been validated in a live game client**.

## 0.13.0 — Gankmark — бета

- **Новое имя:** ForeverSentry переименован в Gankmark. Основная папка — `Gankmark`, база — `GankmarkDB`, команда — `/gankmark`. Старый `/fsentry` остаётся синонимом.
- **Предупреждение при новой встрече:** наблюдаемый сейчас игрок, который подтверждённо убивал текущего персонажа, может вызвать предупреждение и появиться в фоне. Настройка отключается отдельно. Старого снимка, обычной метки отношений или неподтверждённого утверждения об атаке недостаточно; в ЧС игрок автоматически не добавляется.
- **Перенос журнала:** совместимый помощник ForeverSentry загружает прежние SavedVariables. Копирование выполняется только при отсутствии новой базы Gankmark. Существующая новая база не перезаписывается; прежние данные остаются доступными для резервной копии.
- **Материалы публикации:** обновлены название, лицензия MIT с авторством cybersecurity и инструкции на русском и английском, включая порядок первого обновления.

Сохранены память 60 секунд по умолчанию, компактное поведение в бою, журнал, личные записи, избранное и ручной выбор цели. Автоматическое пополнение ЧС не включалось.

Целевая версия — **WoW Forever 1.60.1 / Interface 16001**, интерфейс — **русский**. Используются модельные проверки; **версия 0.13.0 ещё не проверена в живом клиенте**.

Validation: 1,890 simulated Lua 5.1 assertions across 12 suites; 30 Lua files including the migration helper compiled. Combat-click transport and secure layout snippet unchanged; native game client not tested.
