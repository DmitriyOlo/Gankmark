# Gankmark

In **0.20.0**, a new Home screen brings warning profiles, background mode and daily tools together. The journal has clear actions, filter-aware totals and event badges; roster tooltips are shorter, with details on Shift. Map and statistics navigation, player pause states and preview feedback are clearer. Rejected warnings no longer consume their own cooldown; failed observations visibly pause roster targeting until recovery.

**Remember the name. Watch your back.**

Open-world PvP alerts, a live opponent list and a personal encounter journal for **WoW Forever 1.60.1**. Gankmark helps you recognize a currently observed player with a verified record of killing your character, and remember other players through notes, favorites and encounter history.

**Current version: 0.20.0 Release. English and Russian interfaces are included.**

[Русское описание](README_RU.md) · [CurseForge project](https://www.curseforge.com/wow/addons/gankmark) · [Installation and controls](Gankmark/README.md) · [Changelog](Gankmark/CHANGELOG.md)

## Awareness, reminders and event map

Open **Alerts → Rules / Sounds / Banner** to choose signals, listen to them and preview a warning. Warning placement and scale are saved separately from the roster. An important danger, targeting or stealth warning can sound after an ordinary detection without waiting for its cooldown; repeated identical notices are throttled. Global mute, snooze and quiet battleground mode still apply.

Gankmark can record publicly observed **Stealth, Prowl and Vanish casts**. Recording and warnings have separate switches. A disappearing nameplate alone is not evidence of stealth, and the addon cannot reveal an already hidden player. These observations do not add anyone to your blacklist or prove an attack.

Use **More** in a dossier, **Ctrl + right-click** on a roster entry, supported player context menus, or `/gankmark player [Name]` for player actions. Pause ordinary notifications for 15 minutes, until UI reload, or indefinitely while retaining encounters. Current targeting, a manual danger mark and verified past-killer warnings remain distinct from ordinary sightings. Opt in to a reminder for a friendly player to see your saved note when that exact person becomes observable or appears in your group. These reminders run only in the ordinary roster mode with the All alerts profile, respect muting and have a five-minute per-name cooldown. They never send your note to others.

The minimap tooltip now separates current observations from old snapshots and lists the most relevant names. Open **Map** from the journal or `/gankmark map` to explore retained encounters and confirmed deaths by period and map. Map tiles are shown when available, with clustered markers and an event list leading to dossiers. Coordinates mark **your capture-time position**, not the opponent's position. Older events without coordinates remain readable; no coordinates are invented for them.

An isolated window failure no longer stops unrelated refresh stages. Diagnostics retain the first error and a repeat count, while retries are limited. Updating keeps `GankmarkDB`, notes, relationships, storage preferences and schema 11. New UI, sound and client-event behavior still require in-game verification.

## Features

- Configurable storage: profiles, events, age, locations and personal data; zero means unlimited.
- Encounter statistics: class and level distributions, locations, repeat names and activity charts.
- A live opponent list with the identity, health, class, level and estimated range the client provides.
- Warnings on a new sighting of a verified past killer of the current character, including in background mode.
- Player dossiers, personal notes, favorites, relationship tags and dated memories.
- A 60-second default memory of lost observations; stale snapshots do not keep the ordinary combat panel expanded.
- Compact empty state, screen-edge positioning and adjustable 60–160% scale within screen limits.
- A draggable minimap icon, shown by default, for background mode, settings and the journal.
- Local records, manual watch-list choices and manual target selection.

Detection and death evidence depend on the client. Gankmark is not a whole-map radar and cannot guarantee advance warning of every attack. A target selection is not proof of an attack; a past kill is not proof of a current attack.

The minus button minimizes Gankmark to its minimap icon. Left-click the icon to switch between background mode and the ordinary roster; right-click for settings, or Shift + left-click for the journal. Drag the icon with the left mouse button to place it around the minimap. Its position is saved. Minimizing keeps enabled observation and journal recording running; the background roster shows only qualifying current risks.

Open **Statistics** from the journal, settings or `/gankmark stats`. Explore saved encounters by class, level, location and time, with a shared period filter and clickable groups that lead to player dossiers. The charts describe your retained encounter records, not the whole server or a probability of being ganked.

## Zones and subzones

New encounters save your zone and named subzone separately, for example **Azshara / Valormok**. The journal, dossier, dated memories, confirmed death details and search show this context. Search can also find a retained earlier location after a player was seen elsewhere. Under **Statistics → Locations**, switch between **Zones** and **Subzones** and click a group to see its players.

This is **your location when the observation was recorded**, not the other player's exact position. Moving between subzones does not create another encounter. Empty or duplicate subzone labels are omitted; older records keep their known zone without inventing a subzone. Existing records and storage preferences are preserved. The locations-per-player limit governs the profile's zone list; event subzones follow the event-history limits.

## Storage

Open `/gankmark` → **Journal & data → Storage**. The default archive is **3,000 profiles and 12,000 mixed events**, with no age expiry. Set any limit to **0 for unlimited**; location lists, personal memories, relationship contacts and death details are unlimited by default. Storage changes require **Apply limits**, with a deletion preview if existing automatic history would be removed. Lower personal-data limits never erase existing entries. See [the storage settings table](Gankmark/README.md#storage-you-control). Increasing limits cannot restore history already removed by an earlier version.

## Language & news

Open `/gankmark` → **Language & news** to select **Automatic / Русский / English**. Automatic uses Russian on a `ruRU` client and English otherwise. The account-wide preference applies after an explicit reload outside combat; save unfinished notes first. Names, authored notes and stored location names retain their original text.

**What's new**, also available through `/gankmark news`, shows concise highlights in the selected language. A small unread marker announces a new version without opening a window automatically. Read the full history in [CHANGELOG.md](Gankmark/CHANGELOG.md).

## Install or update

Use the **Gankmark installation ZIP**, not GitHub's automatic source-code archive. With the game closed, place its single `Gankmark/` folder in `Interface/AddOns`. For an update, replace the existing addon folder; keep SavedVariables. Enable **Gankmark** and enter `/gankmark`.

Remove `Interface/AddOns/ForeverSentry` if it is present, including any migration helper from 0.13.0. Since 0.13.1, Gankmark does not import ForeverSentry data or require a helper. Existing `GankmarkDB` records and settings survive an ordinary update. Old ForeverSentry saved files may remain on disk unused.

### Optional: start over

Only if you intentionally want to erase history and settings, close the game, back up any records you want to keep, then remove only `Gankmark.lua`, `Gankmark.lua.bak`, `ForeverSentry.lua` and `ForeverSentry.lua.bak` from `WTF/Account/<account>/SavedVariables`. Do not delete the whole `WTF` directory or other addons' data. **This reset is not part of a normal installation or update.** See [full installation instructions](Gankmark/README.md).

## Development

Requirements: Python 3 and **Lua 5.1**, including its `luac` compiler. Run from the repository root:

```sh
sh scripts/test.sh
python3 scripts/build_release.py
```

For custom binary paths, set `LUA_BIN` and `LUAC_BIN`. The test runner checks the Lua version, compiles source and test files, and runs all simulated suites.

The builder writes `dist/Gankmark-X.Y.Z.zip`, `dist/manifest.json` and `dist/SHA256SUMS`. It also creates combined and language-specific release notes in `dist/`: `RELEASE_NOTES.md`, `RELEASE_NOTES.enUS.md` and `RELEASE_NOTES.ruRU.md`. All come from `Gankmark/CHANGELOG.md`, the shared source for GitHub Releases, the CurseForge changelog and the in-game highlights. It uses an explicit file allowlist, verifies versions, includes only the single `Gankmark/` installation folder and fixes archive metadata for reproducible builds. Tests and development files are excluded from the installation ZIP. Reproducibility assumes the same Python/zlib toolchain.

CI checks changes and builds an artifact. An explicit version tag or manual Actions dispatch creates a GitHub release; CurseForge uploads remain a separate manual step until that integration is configured. See [release instructions](docs/RELEASING_RU.md). The editable CurseForge page text is in [docs/CURSEFORGE_DESCRIPTION.md](docs/CURSEFORGE_DESCRIPTION.md).

## Validation and feedback

The repository includes simulated Lua 5.1 test suites. Historical in-game screenshots from the 0.16 series show the Russian journal, dossiers and all four statistics views with 30 names and 35 encounters. These provide native rendering evidence for the shown states; combat interaction, saved-data loading, death recap behavior and the English interface are separate client checks. The capture guide and validation scenarios are recorded in [SCREENSHOT_GALLERY.md](docs/SCREENSHOT_GALLERY.md).

The new awareness, reminders and map features in 0.19.0 need a native client check; earlier screenshots do not demonstrate them.

Report bugs in this repository's Issues or the CurseForge comments. Include addon and game versions, steps to reproduce, expected and actual behavior, and relevant error text. Do not attach your entire SavedVariables database when a small, non-personal example is sufficient.

## License and credits

Created by **cybersecurity**, under the [MIT License](LICENSE). The item-range lookup includes material from **Nedyar / NameplateDistance**; its original MIT notice is preserved in [THIRD_PARTY_NOTICES.txt](Gankmark/THIRD_PARTY_NOTICES.txt).

## News & support

Follow public development updates on [Boosty](https://boosty.to/cybersecurityolo). Gankmark is free: all features and updates are available regardless of donations.
