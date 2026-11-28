# Gankmark development

This repository contains **Gankmark**, an open-world PvP awareness addon and personal encounter journal. Author: cybersecurity. License: MIT. The current baseline is 0.15.0 Beta for WoW Forever 1.60.1 / Interface 16001, with a Russian in-game interface. Read the current README, TOC and changelog before editing; they may advance beyond this baseline.

## Repository map

- `Gankmark/`: the main addon. `Gankmark.toc` defines the runtime load order.
- `Gankmark/tests/`: simulated Lua 5.1 suites.
- `scripts/`: portable validation and deterministic release packaging.
- `docs/CURSEFORGE_DESCRIPTION.md`: editable English/Russian project-page copy; changing it does not automatically update CurseForge.
- `docs/RELEASING_RU.md`: the release process. `.github/workflows/` defines CI and GitHub releases.

## Preserve user data and identity

The only installed addon folder is `Gankmark`, its saved database is `GankmarkDB`, and its primary command is `/gankmark`. `/fsentry` remains a compatibility command alias. Version 0.13.1 removes the ForeverSentry migration helper and legacy import. Do not reintroduce them or read old `ForeverSentryDB` as an initialization source.

Ordinary updates preserve existing `GankmarkDB` records and settings. Version 0.15.0 retains schema 11; statistics read existing encounter data without adding capture or changing stored history. Treat saved notes, favorites, relationships, dated memories and death evidence as persistent user data. Fresh installs create a new database even if old ForeverSentry saved files exist. The old gameplay addon must be removed during installation; startup must not load or probe it.

Installation instructions must remove the old `Interface/AddOns/ForeverSentry` addon folder and install only `Gankmark/`. Keep an intentional SavedVariables reset separate from normal installation and updates. A reset requires the game to be closed and removes only the named Gankmark and ForeverSentry `.lua` / `.lua.bak` files in the account's `SavedVariables` directory; never recommend deleting all of `WTF` or unrelated addon data.

## Runtime boundaries

- Statistics count retained encounter events only. Distinct names and repeated names are scoped to the selected period; class and level use the latest known eligible event snapshot, never current-profile fallback. Unknowns stay explicit, future dates are excluded, and time charts use local calendar time. Archive limits and pruning mean this is not lifetime history or server population. Do not infer zone danger from encounter frequency. Statistics must not mutate observation history or auto-open during gameplay.
- Use only information exposed by the client. Do not guess hidden player identities, killers, distances or health. Unknown evidence remains unknown.
- A known-killer warning requires a current public observation and verified evidence for the current character's own open-world death. Personal tags, another character's death or a stale snapshot must not become equivalent evidence. A past kill does not establish a current attack.
- Keep factual observations separate from the manual watch list. Do not introduce automatic blacklist membership, automatic target switching or automatic sharing of user records.
- Preserve the existing protected-click mechanism and secure layout behavior unless a focused change is justified and tested. Target payloads use exact undecorated public names. Never describe a simulated protected interaction as proof of client permission.
- The default lost-observation memory is 60 seconds. Inactive snapshots leave the ordinary combat view and must not keep its empty panel expanded. Background mode must continue recording history while showing only qualifying current risks.
- The minimap icon is shown by default, has a saved draggable position, and controls background mode without disabling observation. Header minimize must show the icon as a recovery route; icon visibility must not control scanning or saved records. Preserve the user's current observation setting.
- Keep compact positioning, screen-edge placement, scale limits and readable journal text. A hidden panel must not leave invisible mouse interception. Preserve explicit deferred behavior when the client refuses a layout change in combat.
- Main reading panels (settings, journal, statistics, archive and diagnostics) are mutually exclusive on show; preserve note and dated-memory drafts when changing panels. Transient note/copy overlays are separate. The compact status must fit between the rendered brand and the sound button.
- User screenshots of 0.13.1 provide limited evidence of native roster, alert, settings and journal rendering, and exposed overlap defects. They do not validate 0.15.0 or establish full combat, saved-data or death-evidence correctness.

## Validate and release

Run from the repository root:

```sh
sh scripts/test.sh
python3 scripts/build_release.py
```

`test.sh` requires Lua 5.1 and its compiler; `LUA_BIN` and `LUAC_BIN` can specify alternate paths. Add meaningful regression coverage for changed behavior. A passing simulation does not validate native rendering, saved-variable loading, taint, protected clicks, performance or death-recap availability in the game client.

The release builder uses an explicit allowlist. Update it deliberately when adding runtime modules. Keep a single installation root, `Gankmark/`; exclude migration helpers, tests, development documents, repository metadata and personal saved data from the install ZIP. The two source version declarations are `Gankmark/Gankmark.toc` (`## Version`) and `Gankmark/Compat.lua` (`S.VERSION`); keep them aligned with release notes and release tags.

Ordinary pushes run CI. An explicit version tag creates a GitHub release. CurseForge uploads remain a separate step until a publishing integration is explicitly configured. Avoid duplicate uploads of the already submitted baseline. Never commit credentials, API tokens, personal SavedVariables or unrelated reference code. Keep test and release claims aligned with the checks actually performed.
