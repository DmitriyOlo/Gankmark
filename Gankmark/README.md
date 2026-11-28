# Gankmark 0.20.0 — Release

In **0.20.0**, a new Home screen brings warning profiles, background mode and daily tools together. The journal has clear actions, filter-aware totals and event badges; roster tooltips are shorter, with details on Shift. Map and statistics navigation, player pause states and preview feedback are clearer. Rejected warnings no longer consume their own cooldown; failed observations visibly pause roster targeting until recovery.

**Remember the name. Watch your back.**

Open-world PvP warnings and a personal encounter journal for **WoW Forever 1.60.1 / Interface 16001**, by **cybersecurity**. **English and Russian interfaces are included.**

## Awareness, reminders and event map

Open **Alerts → Rules / Sounds / Banner** to choose signals, listen to them and preview a warning. Warning placement and scale are saved separately from the roster. An important danger, targeting or stealth warning can sound after an ordinary detection without waiting for its cooldown; repeated identical notices are throttled. Global mute, snooze and quiet battleground mode still apply.

Gankmark can record publicly observed **Stealth, Prowl and Vanish casts**. Recording and warnings have separate switches. A disappearing nameplate alone is not evidence of stealth, and the addon cannot reveal an already hidden player. These observations do not add anyone to your blacklist or prove an attack.

Use **More** in a dossier, **Ctrl + right-click** on a roster entry, supported player context menus, or `/gankmark player [Name]` for player actions. Pause ordinary notifications for 15 minutes, until UI reload, or indefinitely while retaining encounters. Current targeting, a manual danger mark and verified past-killer warnings remain distinct from ordinary sightings. Opt in to a reminder for a friendly player to see your saved note when that exact person becomes observable or appears in your group. These reminders run only in the ordinary roster mode with the All alerts profile, respect muting and have a five-minute per-name cooldown. They never send your note to others.

The minimap tooltip now separates current observations from old snapshots and lists the most relevant names. Open **Map** from the journal or `/gankmark map` to explore retained encounters and confirmed deaths by period and map. Map tiles are shown when available, with clustered markers and an event list leading to dossiers. Coordinates mark **your capture-time position**, not the opponent's position. Older events without coordinates remain readable; no coordinates are invented for them.

An isolated window failure no longer stops unrelated refresh stages. Diagnostics retain the first error and a repeat count, while retries are limited. Updating keeps `GankmarkDB`, notes, relationships, storage preferences and schema 11. New UI, sound and client-event behavior still require in-game verification.

## What Gankmark does

- Lists observed opponents with the identity, health, class, level and range information the client makes available.
- Can warn when a currently observed player has a verified past kill of your current character, including in background mode. This warning can be disabled separately; it never adds that player to the manual blacklist.
- Keeps dossiers, encounter history, favorites, relationship tags, personal notes and dated memories. Friendly players can be saved manually.
- Supports a compact empty strip, edge positioning, 60–160% scale within screen limits and optional background mode.
- Provides a draggable minimap icon, shown by default, with a saved position and adjustable distance from the minimap edge.
- Retains clearly marked lost observations for 60 seconds by default. Inactive snapshots leave the ordinary combat view and do not hold its empty panel open.

The background roster shows currently observed players who target you, are on your manual watch list, or have a verified past kill of your current character when that warning is enabled. A newly confirmed stealth cast can also produce a brief warning without keeping a lost player in the roster. Ordinary history, friendship labels and personal notes do not by themselves trigger danger warnings. A past kill does not prove that the player is attacking now.

The minus button minimizes Gankmark to its minimap icon. Left-click the icon to switch between background mode and the ordinary roster; right-click for settings, or Shift + left-click for the journal. Drag the icon with the left mouse button to place it around the minimap. Its position is saved.

## Language and release news

Open `/gankmark` → **Language & news**. Choose **Automatic**, **Русский** or **English**, then use the reload button outside combat. Automatic selects Russian for a Russian game client and English for other client languages. The preference is shared by characters on the same account. Save any unfinished note before reloading: session drafts do not survive `/reload`.

The selected language covers settings, the roster, journal, statistics, alerts, tooltips and diagnostics. Player names, guild names, your own notes and recorded location names keep their original text.

**What's new** shows the current version's highlights in the selected language. A small unread marker stays until you open the window; release news never opens automatically at login or during combat. You can also use `/gankmark news`. The complete history is in `CHANGELOG.md`.

## Installation and ordinary updates

1. Close the game. Download the installation ZIP for this version, not GitHub's source-code archive.
2. Remove `Interface/AddOns/ForeverSentry` if present. This includes the old gameplay addon and the migration helper from 0.13.0; neither is needed.
3. Place the single supplied `Gankmark` folder in `Interface/AddOns`. Its TOC must be at `Interface/AddOns/Gankmark/Gankmark.toc`. For an update, replace the entire existing `Gankmark` addon folder to avoid leaving obsolete code files.
4. **Keep SavedVariables.** Enable **Gankmark**, enter the game and open `/gankmark` or `/gankmark book`.

Since 0.13.1, Gankmark does not import `ForeverSentryDB`. If you have only old ForeverSentry data, Gankmark starts with a new database. An existing `GankmarkDB`, including records and settings, is preserved during an ordinary update. Old ForeverSentry saved files can remain on disk unused; deleting the old addon folder does not delete them.

## Optional reset: deliberately start over

A normal installation or update does **not** require a reset. To erase existing Gankmark history and settings intentionally, close the game and first back up any records you may want to keep. From `WTF/Account/<account>/SavedVariables`, remove only these files, if present:

- `Gankmark.lua`
- `Gankmark.lua.bak`
- `ForeverSentry.lua`
- `ForeverSentry.lua.bak`

Replace `<account>` with your account folder. Do not delete the whole `WTF` directory, the account folder or other addons' saved files. The next launch creates a fresh Gankmark database without importing the old one.

## Commands and controls

| Command or action | Result |
| --- | --- |
| `/gankmark` | Settings |
| `/gankmark book` | Field journal |
| `/gankmark map` | Personal event map: retained encounters and confirmed deaths |
| `/gankmark player [Full Name]` | Player actions; without a name, uses the selected player or open dossier |
| Ctrl + right-click on an active roster row | Open player actions without changing the target |
| `/gankmark stats` | Encounter statistics |
| `/gankmark news` | Current release highlights |
| `/gankmark language auto` / `ru` / `en` | Choose a language; apply with an explicit reload |
| `/gankmark person` | Save the current player target as a contact and open the dossier |
| `/gankmark favorites` | Favorites |
| `/gankmark background on` / `off` | Background mode / ordinary roster |
| `/gankmark minimize` | Show the minimap icon and enter background mode |
| `/gankmark minimap on` / `off` / `reset` | Show / hide the icon / reset its position |
| `/gankmark minimapgap 0` | Extra distance from the minimap edge, from 0 to 40 pixels |
| `/gankmark scale 100` | Requested window scale, from 60 to 160 percent |
| `/gankmark deaths on` / `off` | Conditional collection of verified death records |
| `/gankmark knownkillers on` / `off` | Toggle historical-killer warnings without deleting history |
| `/gankmark diagnose` | Diagnostics |
| Left-click an active row | Manually select the displayed player when permitted by the client |
| Right-click an active row | Toggle the manual watch list |
| Shift + right-click / Alt + right-click on a row | Personal note / dossier |
| Minus button | Show the minimap icon and enter background mode |
| Left-click the minimap icon | Toggle background mode / ordinary roster |
| Right-click / Shift + left-click the minimap icon | Settings / journal |
| Left-button drag on the minimap icon | Move around the minimap; position is saved |

The minimap controls are also in **Window and combat → Minimap**: icon visibility, edge offset, reset position and minimize. Minimizing does not disable observation or journal recording. When those features are enabled, they continue in the background, with only qualifying current risks shown. To restore the ordinary roster, left-click the icon while in background mode or use `/gankmark background off`.

The legacy `/fsentry` command remains an alias. Recording deaths and warning about previously recorded killers are separate settings: disabling warnings does not erase the records.

## Encounter statistics

Open **Statistics** in the journal or settings, or enter `/gankmark stats`. Four views share the same period: **Today, 7 days, 30 days or the entire retained archive**.

- **Overview:** saved encounters, unique names, repeat names, locations and short summaries of the selected records.
- **Classes and levels:** class bars and level distribution, using the latest known encounter snapshot for each name within the chosen period. Unknown values stay visible; a current profile is not substituted for historical data.
- **Locations:** encounter counts and unique names per location. Select a group to inspect its names and open a dossier.
- **Activity:** a 14-day chart and a 24-hour view in the client's local time. Hover for exact counts; an empty bar means no saved records.

A repeat name has at least two saved encounters in the selected period. Continuous observation is not counted on every scan. Only encounter events contribute to these totals: notes, target selections and manual contacts do not become extra encounters. Undated encounters can appear in the entire archive, but not in dated periods or time charts; future dates are excluded.

**Statistics follow the retained archive and your storage settings.** Defaults are 3,000 profiles and 12,000 mixed events, with no expiry by age. Each limit can be changed or disabled. The footer shows the effective limits; clearing or pruning observation history changes the charts. No database reset is needed for this update.

## Zones and subzones

New encounters save your zone and named subzone separately, for example **Azshara / Valormok**. The journal, dossier, dated memories, confirmed death details and search show this context. Search can also find a retained earlier location after a player was seen elsewhere. Under **Statistics → Locations**, switch between **Zones** and **Subzones** and click a group to see its players.

This is **your location when the observation was recorded**, not the other player's exact position. Moving between subzones does not create another encounter. Empty or duplicate subzone labels are omitted; older records keep their known zone without inventing a subzone. Existing records and storage preferences are preserved. The locations-per-player limit governs the profile's zone list; event subzones follow the event-history limits.

## Storage you control

Open `/gankmark` → **Journal & data → Storage**. Choose an exact whole number from **0 to 1,000,000** for each limit; **0 means unlimited**. Settings are shared by characters on the account.

| Setting | Default | What it controls |
| --- | --- | --- |
| Archive profiles | 3,000 | Observed players retained in the encounter archive |
| Archive events | 12,000 | Saved events of all types, not just encounters |
| Observation age, days | 0 — unlimited | Age-based expiry of ordinary observations |
| Locations per player | 0 — unlimited | Distinct location names kept in a player's profile |
| Personal memories | 0 — unlimited | Dated entries you write across the journal |
| Relationship contacts | 0 — unlimited | Players with saved relationship records |
| Death details per contact | 0 — unlimited | Detailed verified death records for each player |

Use **Apply limits** to save storage changes. If existing automatic history would be removed, the preview shows the affected counts and asks for confirmation; discarding changes keeps the current settings and records. Other settings still save immediately.

Personal notes, favorites, relationship records, death evidence and authored memories are preserved. Lowering a personal-data limit does not remove existing entries: it limits new ones while existing writing can still be edited. Protected profiles can remain above the profile limit. Encounter-event history is governed separately by its event and age limits.

Increasing a limit does not restore history already removed by an earlier version. The **60-second lost-observation snapshot** is a separate live-list setting; it does not set the journal's retention period. Larger or unlimited archives use more memory and take longer to load, save and analyze.

## Limits and data

Detection is limited to available client sources; this is not a whole-map radar. Range may be an estimate. A killer is recorded only when a public recap of your own open-world death provides sufficient verified evidence. Unsupported, incomplete or unknown data produces no tag. Target selection is not proof of an attack. The watch list is manual, and Gankmark never changes your target automatically.

Development uses simulated tests. New user-supplied in-game screenshots show the Russian journal, dossiers and all four statistics views. They provide evidence for the shown rendering states, not full verification of combat clicks, saved-data loading, death recaps or the English interface. Unavailable panel recovery may be deferred until combat ends. Compatibility with other WoW versions is not claimed.

Your data is stored locally in `GankmarkDB`. No automatic chat or external-service transmission is performed. Manual copy/export is available. Notes, memories, favorites and relationships are independent of optional observation-history clearing. Draft edits last only until reload or logout.

See `CHANGELOG.md` for release changes and `README_RU.md` for Russian instructions. Gankmark uses the **MIT License**; the original Nedyar / NameplateDistance item-range notice is preserved separately in `THIRD_PARTY_NOTICES.txt`.
