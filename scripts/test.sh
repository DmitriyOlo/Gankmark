#!/usr/bin/env sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$repo_root"
lua_bin=${LUA_BIN:-lua5.1}
luac_bin=${LUAC_BIN:-luac5.1}

command -v "$lua_bin" >/dev/null 2>&1 || { printf '%s\n' "Lua 5.1 is required (LUA_BIN=$lua_bin)." >&2; exit 1; }
command -v "$luac_bin" >/dev/null 2>&1 || { printf '%s\n' "Lua 5.1 compiler is required (LUAC_BIN=$luac_bin)." >&2; exit 1; }
"$lua_bin" -e 'assert(_VERSION == "Lua 5.1", "Tests require Lua 5.1, found " .. tostring(_VERSION))'
case "$("$luac_bin" -v 2>&1)" in
  "Lua 5.1"*) ;;
  *) printf '%s\n' 'The compiler must also be Lua 5.1.' >&2; exit 1 ;;
esac

for path in Gankmark/*.lua Gankmark/tests/*.lua; do
  "$luac_bin" -p "$path"
done
suites=0
for suite in run memory chronicle book notes alerts blacklist relations social_capture detection startup knownkillers minimap statistics statistics_ui locale locale_book locale_integration locale_panels locale_roster locale_stats whatsnew alert_delivery stealth people map map_art map_ui awareness_integration group_alerts alert_history live_watch rivals scan_precision archive_perf perimeter welcome session unified_alerts focus replay replay_view replay_ui package; do
  suites=$((suites+1))
  printf '\nRunning %s\n' "$suite"
  "$lua_bin" "Gankmark/tests/$suite.lua" Gankmark
done
printf '\nAll %d simulated Lua 5.1 suites passed. Live-client validation is separate.\n' "$suites"
