# Gankmark 0.20.0 usability audit

Scope: current 0.19.1 source, the supplied historical review, and previously supplied native screenshots. Historical observations are not treated as proof of correctness in the new build.

## Findings addressed

| Finding | Change | Regression coverage |
| --- | --- | --- |
| Everyday profiles and tools required browsing several settings pages. | Home exposes the existing profiles, background mode and observation status; journal/map/statistics have direct routes. | locale_panels, notes |
| A filtered journal could show whole-archive totals; unnamed reset and More actions obscured recovery and player controls. | Matching episode/player totals, named Reset and Actions, event-type badges, empty-result recovery, collapse with reading anchor. | book, locale_book |
| Roster hover mixed immediate facts with long historical/source detail. | Compact default, Shift details, retained current targeting/manual notes/verified own-killer history. Full Journal label and width-aware version. | run, alerts, locale_roster |
| Selected player pauses were hard to distinguish and reminders could appear enabled while delivery was paused. | Highlight exact pause choice; show global-mode and per-name pause explanations; draggable actions window. | people |
| Map filtering could leave an unhelpful empty list or ambiguous selection. | Contextual recovery, actual selected place heading, toggle pin selection, current-map chooser paging. | map_ui, independent map navigation scenarios |
| Statistics drilldown/return actions were hard to discover and long saved names could overrun labels. | Clear actions and return label, measured UTF-8-safe truncation with full tooltips and unchanged identity. | statistics_ui, locale_stats |
| Preview actions relied on chat feedback; minimap did not expose the effective warning profile/channels. | Local sound/banner preview status and explicit minimap profile/sound/banner state. | locale_panels, alert_delivery, locale_roster |
| Rejected alerts could consume the event/name cooldown. | Advance these cooldowns only when delivery accepts the warning. No delayed replay queue. | alerts, knownkillers |
| Failed model refresh could leave the previous roster looking actionable. | Transient unavailable state blocks stale targeting and reports retry; successful fresh rendering restores usability. | run runtime-failure/recovery scenarios |
| Decorative star glyph could appear as a missing-character square. | Use font-safe plain markers. | book, locale_book |

## Data and control boundaries

No SavedVariables migration, reset or automatic cleanup was introduced. GankmarkDB remains schema 11. Authored notes, exact names, retained dates/places, preferences and user-selected storage limits remain intact. Existing protected-click implementation is preserved; transient observation failure uses the existing unprotected interaction-blocking route. No automatic target changes or record sharing were added.

## Validation and remaining evidence

Validation passed: 68 Lua files compiled, 7,213 assertions across 29 Lua 5.1 simulation suites, 15 release-note generation tests and 21 additional map-navigation checks. The install ZIP contains 45 allowlisted files under one Gankmark directory and no tests or saved user data. Packaging is deterministic; RU/EN layout previews are derived from actual widget trees. The layout previews cover settings, journal, player actions, map and statistics; they approximate fonts and do not execute the game renderer.

Native client validation remains outstanding for fonts/layers, audio, minimap placement, actual combat click permission/taint, failure recovery under a client error and performance on a large user archive. Earlier in-game screenshots remain scoped to their pictured versions/states. No claim of native certification is made.
