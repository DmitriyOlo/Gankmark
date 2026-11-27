# Gankmark development

This repository contains **Gankmark**, an open-world PvP awareness addon and personal encounter journal. Author: cybersecurity. License: MIT. The current baseline is 0.13.0 Beta for WoW Forever 1.60.1 / Interface 16001, with a Russian in-game interface. Read the current README, TOCs and changelog before editing; they may advance beyond this baseline.

## Repository map

- `Gankmark/`: the main addon. `Gankmark.toc` defines the runtime load order.
- `Gankmark/tests/`: twelve simulated Lua 5.1 suites.
- `compatibility/ForeverSentry/`: the bundled legacy-data migration helper, not a second gameplay addon.
- `scripts/`: portable validation and deterministic release packaging.
- `docs/CURSEFORGE_DESCRIPTION.md`: editable English/Russian project-page copy; changing it does not automatically update CurseForge.
- `docs/RELEASING_RU.md`: the release process. `.github/workflows/` defines CI and GitHub releases.

## Preserve user data and identity

The main folder is `Gankmark`, its saved database is `GankmarkDB`, and its primary command is `/gankmark`. `/fsentry` remains a compatibility alias. Keep intentionally old names in the migration helper: the `ForeverSentry` folder and TOC are needed to select the legacy `ForeverSentryDB` saved file.

The helper must remain free of UI and gameplay behavior. Migration copies legacy data only when the new database does not exist; it must not overwrite an existing Gankmark database or mutate the rollback copy. Preserve the guards against a missing helper on first initialization and against running both old and new gameplay addons. Treat saved notes, favorites, relationships, dated memories and death evidence as persistent user data.

## Runtime boundaries

- Use only information exposed by the client. Do not guess hidden player identities, killers, distances or health. Unknown evidence remains unknown.
- A known-killer warning requires a current public observation and verified evidence for the current character's own open-world death. Personal tags, another character's death or a stale snapshot must not become equivalent evidence. A past kill does not establish a current attack.
- Keep factual observations separate from the manual watch list. Do not introduce automatic blacklist membership, automatic target switching or automatic sharing of user records.
- Preserve the existing protected-click mechanism and secure layout behavior unless a focused change is justified and tested. Target payloads use exact undecorated public names. Never describe a simulated protected interaction as proof of client permission.
- The default lost-observation memory is 60 seconds. Inactive snapshots leave the ordinary combat view and must not keep its empty panel expanded. Background mode must continue recording history while showing only qualifying current risks.
- Keep compact positioning, screen-edge placement, scale limits and readable journal text. A hidden panel must not leave invisible mouse interception. Preserve explicit deferred behavior when the client refuses a layout change in combat.

## Validate and release

Run from the repository root:

```sh
sh scripts/test.sh
python3 scripts/build_release.py
```

`test.sh` requires Lua 5.1 and its compiler; `LUA_BIN` and `LUAC_BIN` can specify alternate paths. Add meaningful regression coverage for changed behavior. A passing simulation does not validate native rendering, saved-variable loading, taint, protected clicks, performance or death-recap availability in the game client.

The release builder uses an explicit allowlist. Update it deliberately when adding runtime modules. Keep the two installation roots, `Gankmark/` and `ForeverSentry/`; exclude tests, development documents, repository metadata and personal saved data from the install ZIP. Version changes must agree across the two TOCs, `Gankmark/Compat.lua`, release notes and release tags.

Ordinary pushes run CI. An explicit version tag creates a GitHub release. CurseForge uploads remain a separate step until a publishing integration is explicitly configured. Avoid duplicate uploads of the already submitted baseline. Never commit credentials, API tokens, personal SavedVariables or unrelated reference code. Keep test and release claims aligned with the checks actually performed.
