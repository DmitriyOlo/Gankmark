# Gankmark 0.25.0 — Player guide

**WoW Forever 1.60.1 / Interface 16001** · Release · English / Русский · [На русском](README_RU.md)

Gankmark shows who has you targeted in the open world. If several opponents target you at once, look for the count on the alert. If the game identifies a past killer, you can also see when and where they last killed this character.

## Replay the last 30 seconds

**Save a moment without opening a window.** During a fight, middle-click the Gankmark minimap icon or type `/gankmark clip` to bookmark the **previous 30 seconds** of sightings and alerts. For a keyboard shortcut, put `/gankmark clip` in a one-line macro and drag it to a bound action bar slot.

**After the fight**, open **Bookmark** in the replay window or type `/gankmark replay clip`. This is useful if the fight lasted longer than 30 seconds. Your bookmark stays put as new sightings arrive. If the last 30 seconds contain no named sightings or alerts, the previous bookmark stays intact.

**Try `/gankmark replay demo` anywhere.** In this fictional encounter, Raven Quietstep first appears 19 seconds before your death. At −12 seconds the rogue targets you and the first alert appears. Move to −7 seconds. Who else now has you targeted? The demo leaves your target, journal and settings untouched.

For your own encounters, choose **30s replay** on **Home** or open it from **Session recap**. You can also type `/gankmark replay`. It opens the last available pre-death clip or, if there isn't one, takes a snapshot of the last 30 seconds.

- **Now** takes a fresh snapshot, even after a fight you survived. The timeline stays still until you play it. Click **Now** again to update the snapshot.
- **Before death** shows the last recorded window before an open-world death this session. The game may confirm the killer later. Until then, the killing blow stays unattributed.
- **Read the tracks.** Teal bars show sightings, red bars show when a player had you targeted, and gold marks show alerts. An alert marker doesn't guarantee a sound played. An empty stretch means no observation was recorded there. It cannot tell you where a player went.
- **Pick a name** and click a time above the tracks to jump to the first sighting, target lock or alert for that player in the clip. Click or drag along the timeline, scroll for half-second steps, jump between events or play at half, normal or double speed.

Times are approximate. Each half-second sample holds up to 12 named opponents, giving priority to those targeting you. The window flags partial recordings in crowds. You may miss very brief sightings between samples. A stealth alert can appear without a visible player in that sample.

Gankmark keeps the rolling 30-second window, one manual bookmark and the latest pre-death clip in memory. All three stay local. Turning off observation, clearing observation history or changing the death memory setting clears them. Switching characters, logging out and reloading the UI also clear them. With death memory off, you can still take a new snapshot or bookmark while observation is on. The journal and alert list have separate limits.

## Session recap

Press **Alt + left-click** on the minimap icon or run `/gankmark session`. A group counts as one alert. The recap can show up to three alerts about a confirmed killer in the minute before death, drawn from the 30 most recent alert entries. **Low health** and **Multiple opponents** each add a private memory to that player's dossier. Choose **Copy summary** and press Ctrl+C to copy totals only. Logging out or reloading the UI resets these totals.

## Three ways to play

Open `/gankmark` or right-click the minimap icon. On **Home**, **Quiet questing** tucks away the roster and keeps important warnings. **Full roster** restores the ordinary list. Both respect **Quiet journal**. You can also choose a profile directly.

- **All alerts** for a busy road. See new opponents as well as familiar names.
- **Important only** for questing. Focus on players targeting you, players you marked and previous killers when enabled.
- **Quiet journal** for uninterrupted play. Alerts stay silent while observation follows your recording settings.

Click the **−** button to minimize. The background roster shows only current risks. Enabled observation and journaling continue. Left-click the minimap icon to restore the roster, or use `/gankmark background off`. If you lose the icon, run `/gankmark minimap reset`.

## See who still has you targeted

Open **Alerts → Guard** or type `/gankmark guard` to preview the strip. It lets clicks pass through and follows the banner’s position and scale. It shows up to three names, with class, estimated distance and changes in distance when available.

- **Targeting you** is the default. A name stays visible after the banner fades for as long as the game reports that player has you targeted.
- **All risks** adds watched opponents and past killers when their warnings are enabled. Players targeting you come first.
- **Disable** hides the strip. You can still set a range warning below the preview.

**The minimap icon** counts distinct players currently targeting you, players you marked and recognized past killers when enabled. Amber means a marked player or past killer is in view. Red means at least one player has you targeted. Hover for the number targeting you and up to three names. Grey roster snapshots never count.

**Range warning** works even with Guard hidden. Choose 10, 20, 30 or 40 yards, or turn it off. At the default **20 yards**, an opponent must first be farther than 20 yards, then within 20 yards on two consecutive readings.

- A stranger who keeps you targeted throughout the crossing can trigger a warning on your very first encounter. This warning uses your targeting sound.
- Watched players and recognized past killers can also trigger a range warning without targeting you.

Seeing someone for the first time at 15 yards or getting an estimate of 10–30 yards cannot establish a crossing. Either player's movement can close the gap. A 30-second cooldown limits repeated warnings of the same kind for the same opponent.

If the strip is missing, check that observation and banners are on. Quiet journal, a snooze and quiet battleground mode suppress the strip and the minimap count.

## Read a warning

**A past kill** is based on a verified open-world death of your current character. Gankmark uses the game's death recap when enough information is available. You can turn off reminders without erasing any records. **Targeting you** reports a current target selection. Neither fact proves a new attack. You control the watch list.

When available, the banner includes class, level and estimated range. If several opponents appear together, the highest-priority warning leads. Gankmark skips recent duplicates when choosing names for a group warning, so another opponent can still trigger the banner. When the dossier button is available, hover over it for context and up to five additional names. Click it to open the named player's saved profile without changing your target.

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
| Middle-click the minimap icon | Bookmark the previous 30 seconds without opening a window |
| Alt + left-click the icon | Session recap |
| Drag the icon with the left mouse button | Save a position around the minimap |

Hovering over a changing roster is more reliable. Selecting a past killer keeps their risk indicator visible in the roster. Health and estimated range update as the game supplies new data. A grey row holds the last observation for 60 seconds by default. You cannot target from a grey row. These rows disappear from the ordinary combat view. Some layout changes wait until combat ends.

**Player actions** lets you mute ordinary sightings for 15 minutes, until a UI reload or indefinitely. Important warnings remain separate. Friendly reminders are opt-in for each exact name. When the game identifies that friendly player in view or in your group, you can see your note. These reminders run in ordinary roster mode with the All alerts profile, respect personal mutes and have a five-minute gap per name. If several arrive together, the alert can list five more names. A player omitted from that list keeps their next reminder.

## Commands

| Command | Result |
| --- | --- |
| `/gankmark` | Settings |
| `/gankmark clip` | Bookmark the previous 30 seconds |
| `/gankmark replay clip` | Open your bookmark |
| `/gankmark replay demo` | Try a fictional encounter |
| `/gankmark replay` | Latest pre-death clip if available, otherwise a fresh snapshot |
| `/gankmark replay live` | Take a snapshot of the last 30 seconds |
| `/gankmark replay death` | Review the last pre-death clip this session |
| `/gankmark guard` | Preview the live strip and choose a range warning |
| `/gankmark rivals` | Confirmed open-world deaths for this character |
| `/gankmark demo` | Sample warning and dossier |
| `/gankmark session` | Session totals and last death recap |
| `/gankmark recent` | Recent warnings from this session |
| `/gankmark snooze 5` / `/gankmark snooze 0` | Pause alerts for five minutes / resume |
| `/gankmark book` / `/gankmark favorites` | Field journal / favorites |
| `/gankmark drafts` | Resume a note, dated memory or storage limit edit from this session |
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

Search your journal by name, class, note, zone or subzone. Add favorite players, relationship tags and dated memories to a dossier. The journal keeps recorded place names in the original language. Turning pages is faster in large journals. If an encounter arrives while you read, the next page starts with the next unread entry. Returning from **Actions** or the journal demo restores the dossier and the route back to your filtered list.

**Interrupted while writing?** When you have unsaved edits, a **Drafts** button appears at the top of settings. Click it or type `/gankmark drafts`. Pick the unfinished note, dated memory or storage changes you want to resume. Save the text or apply the limits before reloading the UI or logging out. Drafts are temporary.

**Rivals** lists the players who killed this character in the open world. The totals show how many different players killed you, how many did so more than once and how often you died. Sort by **Last death** or **Most deaths**. Choose a name to see when and where each recorded death happened and which ability dealt the final blow, if known. Times are local. Open a dossier and return to the same selection. If your detailed records are capped, the total can exceed the number of saved entries. Turning off reminders keeps the history intact. Reviewing the list never marks anyone automatically.

**Map** shows your position at the time of each encounter or confirmed death when coordinates were available. Hover over a row to highlight its pin. Hover over a pin to highlight matching rows on the current page without changing your selection or filters. Browse events without coordinates by their recorded zone and subzone. Crossing a subzone boundary during continuous observation does not add another encounter.

**Statistics** covers today, 7 days, 30 days or the retained archive. See unique names, repeat encounters, classes, levels, locations and activity by local day and hour. Click a location, chart group, day or hour with encounters to see the names. The day and hour lists show how many times you met each player in that time window. You can open a dossier and return to the same group on the map or in statistics.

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

Choose **Apply limits** to save. If automatic history would be removed, review the counts before confirming. Applying two limits together no longer removes extra records. Raising the limit later cannot recover deleted events. Larger archives can increase load, save and analysis times.

Personal notes, favorites, relationships, death evidence and authored memories are protected. A lower personal limit restricts new entries and keeps existing entries readable and editable. Protected profiles can exceed the profile limit. The event and age limits govern the automatic history used in charts.

Gankmark asks for confirmation before you clear the journal or turn off saving observations between sessions. Clearing removes the observation history immediately. If you turn saving off, all observations disappear at the next UI reload or logout unless you turn saving back on first. Personal notes and dated memories are stored separately.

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
