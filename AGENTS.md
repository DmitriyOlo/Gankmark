# Gankmark development

This repository contains **Gankmark**, an open-world PvP awareness addon and personal encounter journal. Author: cybersecurity. License: MIT. The current baseline is 0.25.0 Release for WoW Forever 1.60.1 / Interface 16001, with English and Russian in-game interfaces. Read the current README, TOC and changelog before editing; they may advance beyond this baseline.

## Repository map

- `Gankmark/`: the main addon. `Gankmark.toc` defines the runtime load order.
- `Gankmark/tests/`: simulated Lua 5.1 suites.
- `scripts/`: portable validation and deterministic release packaging.
- `docs/CURSEFORGE_DESCRIPTION.md`: editable English/Russian project-page copy; changing it does not automatically update CurseForge.
- `docs/RELEASING_RU.md`: the release process. `.github/workflows/` defines CI and GitHub releases.

## Preserve user data and identity

The only installed addon folder is `Gankmark`, its saved database is `GankmarkDB`, and its primary command is `/gankmark`. `/fsentry` remains a compatibility command alias. Version 0.13.1 removes the ForeverSentry migration helper and legacy import. Do not reintroduce them or read old `ForeverSentryDB` as an initialization source.

Ordinary updates preserve existing `GankmarkDB` records and settings. Version 0.25.0 retains schema 11; language preferences and the read-news marker are account-wide settings. Localization must not rewrite names, authored notes, saved locations or observation history; statistics remain read-only. Treat saved notes, favorites, relationships, dated memories and death evidence as persistent user data. Fresh installs create a new database even if old ForeverSentry saved files exist. The old gameplay addon must be removed during installation; startup must not load or probe it.

Installation instructions must remove the old `Interface/AddOns/ForeverSentry` addon folder and install only `Gankmark/`. Keep an intentional SavedVariables reset separate from normal installation and updates. A reset requires the game to be closed and removes only the named Gankmark and ForeverSentry `.lua` / `.lua.bak` files in the account's `SavedVariables` directory; never recommend deleting all of `WTF` or unrelated addon data.

## Runtime boundaries

- Storage limits are configurable under Journal & data → Storage. Zero means unlimited. Defaults are 3,000 archive profiles and 12,000 mixed events, with no age expiry, location-list cap, authored-memory cap, relationship-contact cap or per-contact death-detail cap. Storage changes require explicit Apply; preview and confirm actual automatic-history removal. Personal notes, favorites, relationships, authored memories and death evidence must not be silently deleted to satisfy a lower limit. Existing records above a personal-data cap remain readable/editable; the cap limits new entries. Raising limits cannot recover already removed history.
- Statistics count retained encounter events only. Distinct names and repeated names are scoped to the selected period; class and level use the latest known eligible event snapshot, never current-profile fallback. Unknowns stay explicit, future dates are excluded, and time charts use local calendar time. Archive limits and pruning mean this is not lifetime history or server population. Do not infer zone danger from encounter frequency. Statistics must not mutate observation history or auto-open during gameplay.
- Use only information exposed by the client. Do not guess hidden player identities, killers, distances or health. Unknown evidence remains unknown.
- A known-killer warning requires a current public observation and verified evidence for the current character's own open-world death. Personal tags, another character's death or a stale snapshot must not become equivalent evidence. A past kill does not establish a current attack.
- Keep factual observations separate from the manual watch list. Do not introduce automatic blacklist membership, automatic target switching or automatic sharing of user records.
- Preserve the existing protected-click mechanism and secure layout behavior unless a focused change is justified and tested. Target payloads use exact undecorated public names. Never describe a simulated protected interaction as proof of client permission.
- The default lost-observation memory is 60 seconds. Inactive snapshots leave the ordinary combat view and must not keep its empty panel expanded. Background mode must continue recording history while showing only qualifying current risks.
- Keep the demo isolated from live delivery, saved data, the selected unit and user preferences. The session recap is local to this login. Link pre-death warnings only to a confirmed matching killer and use an explicit aggregate-only allowlist for the optional manual copy. Never transmit the summary automatically.
- Recent alerts are a session-only view of accepted warnings, capped at 30 entries. Never persist them or record previews, muted alerts or refused duplicates. Group snapshots expose up to five additional public names. The dossier always binds to an exact identity. Keep map, journal and statistics return paths stable.
- The minimap icon is shown by default, has a saved draggable position, and controls background mode without disabling observation. Header minimize must show the icon as a recovery route; icon visibility must not control scanning or saved records. Preserve the user's current observation setting.
- Keep compact positioning, screen-edge placement, scale limits and readable journal text. A hidden panel must not leave invisible mouse interception. Preserve explicit deferred behavior when the client refuses a layout change in combat.
- Main reading panels (settings, journal, statistics, event map, player actions, archive, diagnostics and release news) are mutually exclusive on show; preserve note and dated-memory drafts when changing panels. Transient note/copy overlays are separate. The compact status must fit between the rendered brand and the sound button.
- Keep drafts session-only. Language reloads must offer a return to unfinished notes, dated memories and uncommitted storage edits. Clearing automatic history and disabling persistence require separate, expiring confirmations. Never overwrite a database from a newer schema.
- Run the full manifest integration tests in both locales via scripts/test.sh. Hidden settings counters must not rescan the archive each tick.
- Historical 0.13.1 screenshots show the roster, alerts, settings and journal and exposed overlap defects. New screenshots supplied for the 0.16.1 release show the native Russian journal, dossiers and all four statistics views. Keep this evidence scoped to the states shown; it does not establish full combat, saved-data, death-evidence or English-client correctness. The author explicitly selected the Release channel for 0.16.1; preserve that channel unless later work deliberately changes it.

## Warnings and personal notification preferences

- Guard and the minimap badge use fresh identities only. Guard remains mouse-transparent and releases stale names immediately. Preview rows are separate from live data.
- Range warnings require a prior reading outside the configured boundary and two consecutive readings inside it for the same observed identity. Respect shared delivery limits, and never turn a crossing into a new encounter or an attack.
- Rivals reads verified open-world death history for the current character. Keep per-opponent totals separate from retained individual entries.

- Public `UNIT_SPELLCAST_SUCCEEDED` events may establish Stealth, Prowl or Vanish only for the allowlisted spell IDs with an exact verified player identity. Never infer stealth from a removed nameplate. The short removal-race cache requires the same currently public GUID; recently reassigned unit tokens must not attribute delayed casts to the new player.
- Keep `observeStealth` and `warnStealth` independent. A recorded stealth cast is neither an attack nor continued presence, does not increment encounter counts and never creates a manual danger tag. A fresh cast can produce a brief background alert without making a lost roster snapshot active.
- Advance event/name warning cooldowns only after shared delivery accepts the selected warning; suppressed candidates must not consume these gaps or create a timer replay queue.
- Route automatic alerts through the shared delivery policy: category-specific sound choice, global sound toggle, silent profile, snooze, quiet battleground mode, duplicate limits and priority protection. An important escalation may bypass an ordinary sound interval; it must not bypass an explicit mute. Banner placement is independent from roster placement. Placement previews create no history, target changes or gameplay cooldowns.
- Personal ordinary-notification muting is separate from factual collection and manual danger tags. Preserve timed and permanent preferences across updates; session muting expires at UI reload. Do not silently suppress current targeting, manual-watch or verified past-killer warnings as ordinary sightings.
- Friendly-player reminders require explicit opt-in for an exact name and a current public friendly identity. They run only in ordinary roster mode with the All profile, obey per-name muting, and have a five-minute per-name cooldown. Do not automatically share notes, mark friends as enemies, or infer identities from partial names in context menus. Unsupported player menus keep the dossier/command fallback.
- The minimap tooltip separates current observations from stale snapshots. Its current-risk reasons must come from current valid records; memory counts do not become evidence that someone remains nearby.
- Runtime stage boundaries retain the first useful failure and retry at a bounded rate while independent stages can proceed. A model-stage failure must block old roster target interactions and identify the unavailable state until fresh data renders successfully. Never clear SavedVariables to recover a stage, hide a persistent failure, or claim retries guarantee native recovery.

## Replay and targeting

- Replay samples only current public roster observations at 2 Hz. Keep at most 12 opponents per sample and 180 accepted alert markers. Keep the 30-second buffer, one explicit bookmark and one pre-death clip in session memory only. Do not copy notes, unit tokens or health into them. Marker-only samples cannot supply position or continued visibility. No gameplay action, sharing or real capture comes from the example.
- Keep the death clip isolated across loading screens and resurrection. No killer attribution until matching victim GUID, episode id, time and confirmed source. Do not join name-only samples to identified tracks. A disabled death recap API may leave an unattributed clip, never trigger another read.
- Count distinct fresh players who have the player targeted independently of the warning cohort. A targeting range crossing also requires uninterrupted targeting and compatible range samples. Follow the shared target sound policy and cooldowns, including explicit mutes.

## Location history

- Persist optional `subZone` independently of `zone`; profiles have paired first/last fields. This is the observer's capture-time location, never proof of another player's exact position. Missing, empty or duplicate subzone labels remain absent. Never backfill old events with a new observation's place.
- Crossing a zone/subzone boundary during continuous observation updates last location without creating an encounter. Deferred death evidence uses the snapshot captured on PLAYER_DEAD, not the later recap read location. Editing authored memories preserves their original date/place.
- Statistics group subzones by the complete zone/subzone pair and keep legacy missing subzones explicit. Event subzones obey event retention; profile zone-list limits retain their existing meaning.
- Event-map positions are optional capture-time snapshots of the observer: public map ID and bounded normalized coordinates. Deferred death evidence preserves the death-time snapshot. Never backfill old coordinates, plot a current opponent position from an old event, or present grouped event points as a live radar or zone-danger rating.
- The event map reads retained encounter and confirmed-death records without changing them. Period and map filters must preserve unknown-location records as an explicit readable group. When map imagery is unavailable, retain the event list rather than inventing a background or pin position. Protect current user drafts when moving between map and dossier.
- Map pins must have distinct explicit draw layers for their outline, colored body and count, above all map art. Never rely on same-layer creation order. Use font-safe plain separators in map labels; the native client displayed middle dots as missing glyphs. Optional explored-area textures are guarded, bounded and cropped; unavailable detail must preserve base-map/list access.
- Browse coordinate-free history by recorded zone/subzone labels without assigning map IDs from names. Period totals and selected map/group totals are separate; search filters a read model and does not rewrite or erase history.

## Localization and release text

- Ship Russian and English in one addon. Automatic uses `ruRU` for a Russian client and `enUS` otherwise; an explicit account-wide preference applies after a user-requested reload outside combat. Missing translations fall back to English. Do not force a reload at login or when combat ends.
- Translate generated UI and messages at display time. Keep player identities, authored notes and raw saved location labels unchanged. Locale selection happens after SavedVariables load; avoid freezing a language in module-top display tables.
- `Gankmark/CHANGELOG.md` is the release-text source. `scripts/release_notes.py` generates `Gankmark/ReleaseNotes.lua` and combined / language-specific external notes. Regenerate the Lua data after changing the current release entry; the build rejects drift.
- Write public release notes for players. Keep internal test plans, simulated results and requests for in-game verification out of release notes and project descriptions. Document real user-facing limitations clearly. Share validation details privately with the maintainer.
- Release highlights open only on request. Mark a version read only when its news is opened; never interrupt login or combat with release popups.
- Optional financial support belongs on the project website and distribution pages. Keep the addon free, with no paid features or in-game donation requests. Add real, verified support URLs only; never publish a placeholder funding link.
- Product text describes Gankmark's own behavior without competitor comparisons or names. Preserve existing required third-party attribution and license notices. Earlier native screenshots are historical evidence. The 0.19 map capture shows a loaded base map and two coordinate-bearing events, and exposed marker-layer and glyph defects. It does not validate the 0.19.1 map fixes or the 0.20.0 UX changes and other new controls, sounds and stealth events.

## Validate and release

Run from the repository root:

```sh
sh scripts/test.sh
python3 scripts/build_release.py
```

`test.sh` requires Lua 5.1 and its compiler; `LUA_BIN` and `LUAC_BIN` can specify alternate paths. Add meaningful regression coverage for changed behavior. A passing simulation does not validate native rendering, saved-variable loading, taint, protected clicks, performance or death-recap availability in the game client.

The release builder uses an explicit allowlist. Update it deliberately when adding runtime modules. Keep a single installation root, `Gankmark/`; exclude migration helpers, tests, development documents, repository metadata and personal saved data from the install ZIP. The two source version declarations are `Gankmark/Gankmark.toc` (`## Version`) and `Gankmark/Compat.lua` (`S.VERSION`); keep them aligned with release notes and release tags.

Ordinary pushes run CI. An explicit version tag or manual Actions dispatch creates a GitHub release. CurseForge uploads remain a separate step until a publishing integration is explicitly configured. Avoid duplicate uploads of the already submitted baseline. Never commit credentials, API tokens, personal SavedVariables or unrelated reference code. Keep test and release claims aligned with the checks actually performed.
