# Changelog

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
