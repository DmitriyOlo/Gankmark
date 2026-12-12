# Gankmark 0.21.0 — Player guide

**WoW Forever 1.60.1 / Interface 16001** · Release · English / Русский · [На русском](README_RU.md)

Gankmark remembers your open-world encounters. If the game identifies a player who killed your current character before, a warning can show the count and the time and place of the last confirmed death.

## Three ways to play

Open `/gankmark` or right-click the minimap icon. Choose a profile on **Home**.

- **All alerts** for a busy road. See new opponents as well as familiar names.
- **Important only** for questing. Focus on players targeting you, players you marked and previous killers when enabled.
- **Quiet journal** for uninterrupted play. Alerts stay silent while observation follows your recording settings.

Click the **−** button to minimize. The background roster shows only current risks. Enabled observation and journaling continue. Left-click the minimap icon to restore the roster, or use `/gankmark background off`. If you lose the icon, run `/gankmark minimap reset`.

## Read a warning

**A past kill** is based on a verified open-world death of your current character. Gankmark uses the game's death recap when enough information is available. You can turn off reminders without erasing any records. **Targeting you** reports a current target selection. Neither fact proves a new attack. You control the watch list.

When available, the banner includes class, level and estimated range. If several opponents appear together, the highest-priority warning leads. A duplicate warning no longer silences another opponent in the same group. When the dossier button is available, hover over it for context and up to five additional names. Click it to open the named player's saved profile without changing your target.

**Missed the banner?** Ctrl + left-click the minimap icon, run `/gankmark recent` or open **Alerts → Recent**. Review up to 30 individual warning entries from this session. Names in a group can occupy separate entries. Use **Important** to filter the list. New arrivals are counted on the **Refresh** button so rows stay put as you read. Each entry describes the moment of the alert. Reloading the UI or logging out clears this list. Your saved journal has its own retention settings.

Under **Alerts** you can also customize the following.

- **Rules** controls past-killer warnings, stealth observations, stealth warnings and alert snoozing. A publicly reported Stealth, Prowl or Vanish cast can trigger a brief warning. A missing nameplate alone never triggers one. Gankmark cannot locate a hidden player.
- **Sounds** lets you preview each category and silence individual signals. An urgent alert can sound soon after an ordinary one. Repeated warnings are throttled. Explicit mutes, snooze and quiet battleground mode take precedence.
- **Banner** offers left, center and right positions at the top. Unlock the preview to drag it. Scale and placement are independent of the roster. A preview leaves your history untouched.

## Controls

| Action | Result |
| --- | --- |
| Left-click an active row | Select the named player when the client allows it |
| Right-click a row | Toggle the manual watch mark |
| Shift + right-click / Alt + right-click | Edit a personal note / open the dossier |
| Ctrl + right-click | Player actions and notification settings |
| Hold Shift over a row | More detail in the tooltip |
| Left-click / right-click the minimap icon | Toggle background mode / open settings |
| Shift + left-click / Ctrl + left-click the icon | Field journal / recent alerts |
| Drag the icon with the left mouse button | Save a position around the minimap |

Selecting a past killer keeps their risk indicator visible in the roster. Health and estimated range update as the game supplies new data. A grey row holds the last observation for 60 seconds by default. You cannot target from a grey row. These rows disappear from the ordinary combat view. Some layout changes wait until combat ends.

**Player actions** lets you mute ordinary sightings for 15 minutes, until a UI reload or indefinitely. Important warnings remain separate. Friendly reminders are opt-in for each exact name. When the game identifies that friendly player in view or in your group, you can see your note. These reminders run in ordinary roster mode with the All alerts profile, respect personal mutes and have a five-minute gap per name.

## Commands

| Command | Result |
| --- | --- |
| `/gankmark` | Settings |
| `/gankmark recent` | Recent warnings from this session |
| `/gankmark snooze 5` / `/gankmark snooze 0` | Pause alerts for five minutes / resume |
| `/gankmark book` / `/gankmark favorites` | Field journal / favorites |
| `/gankmark player [Full Name]` | Player actions for a name, selected player or open dossier |
| `/gankmark person` | Save the selected player and open their dossier |
| `/gankmark map` / `/gankmark stats` | Event map / encounter statistics |
| `/gankmark background on` / `off` | Background mode / ordinary roster |
| `/gankmark minimize` | Show the minimap icon and enter background mode |
| `/gankmark minimap on` / `off` / `reset` | Show, hide or reposition the icon |
| `/gankmark minimapgap 10` | Icon offset from the minimap edge, 0–40 pixels |
| `/gankmark scale 100` | Roster scale, 60–160% within screen limits |
| `/gankmark retention 60` | Keep lost observations in the roster for 5–120 seconds |
| `/gankmark deaths on` / `off` | Record verified deaths when evidence is available |
| `/gankmark knownkillers on` / `off` | Warn about previously recorded killers |
| `/gankmark language auto` / `ru` / `en` | Choose the interface language |
| `/gankmark news` / `/gankmark diagnose` | Release highlights / diagnostics |

The legacy `/fsentry` command still works as an alias.

## Journal, map and statistics

Search your journal by name, class, note, zone or subzone. Add favorite players, relationship tags and dated memories to a dossier. The journal keeps recorded place names in the original language.

**Map** shows your position at the time of each encounter or confirmed death when coordinates were available. Browse events without coordinates by their recorded zone and subzone. Crossing a subzone boundary during continuous observation does not add another encounter.

**Statistics** covers today, 7 days, 30 days or the retained archive. See unique names, repeat encounters, classes, levels, locations and activity by local day and hour. Select a location or chart group to explore names. You can open a dossier and return to the same group on the map or in statistics.

Counts come from your retained encounters. Two or more encounters in the selected period count as a repeat name. Class and level use the latest known encounter data for that period. Unknowns stay visible. Notes, target selections and manual contacts add no encounters.

## Storage you control

Open **Journal & data → Storage**. Each limit accepts a whole number from 0 to 1,000,000. **0 means unlimited.**

| Limit | Default |
| --- | --- |
| Archive profiles | 3,000 |
| Archive events of all types | 12,000 |
| Age of ordinary observations in days | 0 |
| Distinct zones per player profile | 0 |
| Dated personal memories | 0 |
| Relationship contacts | 0 |
| Detailed death records per contact | 0 |

Choose **Apply limits** to save. If automatic history would be removed, review the counts before confirming. Raising the limit later cannot recover deleted events. Larger archives can increase load, save and analysis times.

Personal notes, favorites, relationships, death evidence and authored memories are protected. A lower personal limit restricts new entries and keeps existing entries readable and editable. Protected profiles can exceed the profile limit. The event and age limits govern the automatic history used in charts.

Your records stay local in `GankmarkDB`. Sharing requires a manual copy or export.

## Language and news

Under **Language & news**, Automatic selects Russian on ruRU and English on other clients. A manual preference applies across the account. Save unfinished notes and reload the UI outside combat to apply it. Names, notes and saved locations retain their original text. Open **What's new** at your convenience or see the [full changelog](CHANGELOG.md).

## Installation and ordinary updates

1. Close the game. Install through CurseForge or download the **Gankmark installation ZIP** from the release assets.
2. Remove `Interface/AddOns/ForeverSentry` if present, including any old migration helper. Legacy records are no longer imported.
3. For a manual update, replace the entire existing addon folder with the single `Gankmark` folder from the ZIP. Check for `Interface/AddOns/Gankmark/Gankmark.toc`.
4. **Keep SavedVariables** to preserve your records and preferences. Enable Gankmark and enter `/gankmark`.

### Optional full reset

Only use this if you deliberately want to erase history and preferences. Close the game and back up your records. In `WTF/Account/<account>/SavedVariables`, remove only `Gankmark.lua` and `Gankmark.lua.bak`. If you also want to discard unused legacy data, remove `ForeverSentry.lua` and `ForeverSentry.lua.bak` there. Leave the rest of `WTF` intact.

## Credits

Created by **cybersecurity** under the [MIT License](LICENSE). The item-range lookup includes material from Nedyar / NameplateDistance under its [original MIT notice](THIRD_PARTY_NOTICES.txt).
