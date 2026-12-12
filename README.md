# Gankmark

**Remember the name. Watch your back.**

Open-world PvP alerts and a personal encounter journal for **WoW Forever 1.60.1**. Release **0.23.0** includes English and Russian.

[Get Gankmark on CurseForge](https://www.curseforge.com/wow/addons/gankmark) · [Русское описание](README_RU.md) · [Player guide](Gankmark/README.md) · [Changelog](Gankmark/CHANGELOG.md)

## Is that rogue still targeting me?

You’re fighting a mob when the rogue who caught you in Stranglethorn last week shows up. **Gankmark** recognizes the name from your current character’s confirmed open-world deaths. The banner shows how many times they killed you and the time and place of the last death.

**Guard** keeps the names of opponents targeting you in view after the banner fades. Click straight through the strip to keep fighting. Each name disappears when the game stops reporting that player has you targeted. The minimap icon counts current risks in amber and turns red when someone targets you.

Open **Alerts → Guard** or type `/gankmark guard` to preview the strip. You can include watched players and past killers, or hide the strip entirely. A separate warning can tell you when the gap to a marked opponent or recognized killer closes to **20 yards**. Choose 10, 20, 30 or 40 yards, or turn the alert off.

## New in 0.23.0

- **Remember the time but forgot the name?** Open `/gankmark stats`. Click a day or an hour with encounters, then a name to read the dossier. On `/gankmark map`, hover over a pin to highlight matching rows on the current page, or hover over a row to find its pin.
- **Pick up where you left off.** Open **Drafts** in settings or type `/gankmark drafts` to resume a note, a dated memory or changes to storage limits. Save your changes before reloading the UI or logging out.
- **Keep your place.** Large journals turn pages faster. New encounters arriving while you read no longer repeat the last row on the next page. You can open **Actions** and return to the same dossier with your journal filters intact.
- **Fewer interruptions.** Group warnings skip duplicate names more reliably. Hovering over a roster row is less likely to trigger an error as the list changes.

## Set it up for your play style

| What you want | What to do |
| --- | --- |
| A clean screen while questing | Click **−** to minimize. The background roster shows players targeting you, players you marked and recognized past killers when enabled. |
| A warning you can see without covering the fight | Open **Alerts → Banner**. Pick a position along the top, adjust the scale or drag the unlocked preview. |
| A different sound when someone targets you | Open **Alerts → Sounds**. Choose and preview each sound separately. |
| A journal without interruptions | Select **Quiet journal** on **Home**. To pause alerts for just five minutes, use `/gankmark snooze 5`. |
| A reminder about a particular player | Shift + right-click their row to add a note. Ctrl + right-click opens notification options. |

If your target and a party member’s target identify the same opponent, they share one row. The roster shows class, level, health and estimated range when available. After contact is lost, the row turns grey for 60 seconds by default. These snapshots disappear from the ordinary combat view. Selecting a past killer keeps their risk indicator visible. A reported Stealth, Prowl or Vanish cast can trigger a brief alert. Detection depends on what the game exposes. Gankmark cannot locate a hidden player, and targeting alone does not establish an attack.

## Retrace an encounter

- **Rivals** — `/gankmark rivals` opens your character’s confirmed open-world death history. Sort opponents by the latest death or total deaths, inspect the saved details and return from a dossier to your place in the list.
- **Recent alerts** — Ctrl + left-click the minimap icon or run `/gankmark recent`. Filter the last 30 entries from this session by importance. If several opponents appear together, hover over the banner’s dossier button for up to five more names.
- **Field journal** — Shift + left-click the minimap icon. Search by name, note, zone or subzone. Keep favorite players, relationship tags and dated memories together.
- **Map** — `/gankmark map` shows where **you** were during encounters and confirmed deaths. Events without coordinates remain readable by location.
- **Statistics** — `/gankmark stats` shows repeat encounters, class and level distributions, places and activity for the selected period. Open a dossier from the map or statistics and return to the same group.

Your history stays local in `GankmarkDB`. **Journal & data → Storage** defaults to 3,000 profiles and 12,000 events, with no age expiry. Set any limit to **0** for unlimited storage. Applying two limits together no longer removes extra records. Gankmark now asks for confirmation before clearing the journal or turning off saving between sessions. Review the [storage options](Gankmark/README.md#storage-you-control) before lowering a limit.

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
