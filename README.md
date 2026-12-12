# Gankmark

**Remember the name. Watch your back.**

Open-world PvP alerts and a personal encounter journal for **WoW Forever 1.60.1**. Release **0.21.0** includes English and Russian.

[Get Gankmark on CurseForge](https://www.curseforge.com/wow/addons/gankmark) · [Русское описание](README_RU.md) · [Player guide](Gankmark/README.md) · [Changelog](Gankmark/CHANGELOG.md)

## Was that the rogue from Stranglethorn?

If a death recap confirmed that rogue killed your current character in the open world, Gankmark can warn you the next time the game reveals their name. You’ll see how many times it happened, when you last died to them and where you were. You decide whether to mark that player, add a note or carry on.

**Missed the banner during a pull?** Ctrl + left-click the minimap icon or run `/gankmark recent`. The last 30 entries stay available until you reload the UI or log out. Choose **Important** to narrow the list, then open a saved dossier. When several opponents appear together, the banner prioritizes the most urgent warning. Hover over the dossier button for up to five more names.

## Set it up for your play style

| What you want | What to do |
| --- | --- |
| A clean screen while questing | Click **−** to minimize. The background roster shows players targeting you, players you marked and recognized past killers when enabled. |
| A warning you can see without covering the fight | Open **Alerts → Banner**. Pick a position along the top, adjust the scale or drag the unlocked preview. |
| A different sound when someone targets you | Open **Alerts → Sounds**. Choose and preview each sound separately. |
| A journal without interruptions | Select **Quiet journal** on **Home**. To pause alerts for just five minutes, use `/gankmark snooze 5`. |
| A reminder about a particular player | Shift + right-click their row to add a note. Ctrl + right-click opens notification options. |

The roster shows class, level, health and estimated range when available. After contact is lost, the row turns grey for 60 seconds by default. These snapshots disappear from the ordinary combat view. Selecting a past killer keeps their risk indicator visible. A reported Stealth, Prowl or Vanish cast can trigger a brief alert. Detection depends on what the game exposes. Gankmark cannot locate a hidden player, and targeting alone does not establish an attack.

## Retrace an encounter

- **Field journal** — Shift + left-click the minimap icon. Search by name, note, zone or subzone. Keep favorite players, relationship tags and dated memories together.
- **Map** — `/gankmark map` shows where **you** were during encounters and confirmed deaths. Events without coordinates remain readable by location.
- **Statistics** — `/gankmark stats` shows repeat encounters, class and level distributions, places and activity for the selected period. Open a dossier from the map or statistics and return to the same group.

Your history stays local in `GankmarkDB`. **Journal & data → Storage** defaults to 3,000 profiles and 12,000 events, with no age expiry. Set any limit to **0** for unlimited storage. Review the [storage options](Gankmark/README.md#storage-you-control) before lowering a limit.

## Install or update

Use the CurseForge app or download the installation ZIP from [Releases](https://github.com/DmitriyOlo/Gankmark/releases/latest). For a manual install, close the game and replace the `Gankmark` folder in `Interface/AddOns` with the one from the ZIP. Remove `Interface/AddOns/ForeverSentry` if present. Legacy data is not imported. **Keep SavedVariables** to preserve your existing Gankmark records and settings. See the [complete installation guide](Gankmark/README.md#installation-and-ordinary-updates).

Right-click the minimap icon or enter `/gankmark` for settings. **Language & news** follows the client language by default, with Russian for ruRU and English elsewhere. Save drafts before reloading outside combat to apply a language override. Use `/gankmark news` for release highlights.

## Development

Run these commands from the repository root with Python 3, Lua 5.1 and its compiler installed.

```sh
sh scripts/test.sh
python3 scripts/test_release_notes.py
python3 scripts/build_release.py
```

Set `LUA_BIN` and `LUAC_BIN` to use custom binaries. The runner compiles the Lua files and runs the simulated suites. The builder checks versions and packages only allowlisted files under a single `Gankmark/` folder. Fixed archive metadata enables reproducible builds with the same Python/zlib toolchain.

The build writes `Gankmark-X.Y.Z.zip`, `manifest.json` and `SHA256SUMS` to `dist/`. The [changelog](Gankmark/CHANGELOG.md) drives in-game highlights and three files in the same directory as the ZIP — `RELEASE_NOTES.md`, `RELEASE_NOTES.enUS.md` and `RELEASE_NOTES.ruRU.md`.

CI checks changes and builds an artifact. A version tag or manual Actions run creates a GitHub release. The CurseForge upload is separate. See the [release guide](docs/RELEASING_RU.md), [CurseForge page copy](docs/CURSEFORGE_DESCRIPTION.md) and [screenshot guide](docs/SCREENSHOT_GALLERY.md).

## Feedback and support

[Report an issue](https://github.com/DmitriyOlo/Gankmark/issues) with your game and addon versions, steps, expected result and any error text. Remove private notes and names before sharing an example.

Follow [development updates on Boosty](https://boosty.to/cybersecurityolo). Gankmark and all its features are free.

Created by **cybersecurity** under the [MIT License](LICENSE). The item-range lookup includes material from Nedyar / NameplateDistance under its [original MIT notice](Gankmark/THIRD_PARTY_NOTICES.txt).
