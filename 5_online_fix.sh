#!/bin/bash
# =====================================================================
#  STEP 5 - Online desync fix (ucrtbase.dll)
# =====================================================================
#  Without it, online matches start fine but after a few seconds the
#  players run diagonally on their own and the connection drops.
#  Installs Microsoft's ucrtbase.dll + api-ms-win-crt-*.dll (from the
#  VC++ 2019 redistributable, April 2021) into the game's prefix and makes
#  Wine prefer them ("native,builtin"). Same fix as "vcrun2019_ge".
#  Affects the offline game too - harmless, these are the libraries the
#  game also uses on Windows.
#
#  Usage:   ./5_online_fix.sh            apply (skipped if already applied)
#           ./5_online_fix.sh --status   only show whether it is applied
#           ./5_online_fix.sh --force    apply again
# =====================================================================
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/lib/common.sh"
. "$HERE/lib/ucrt.sh"
load_config

banner "FL27 (Box64) - STEP 5: ONLINE DESYNC FIX"
[ -f "$PREFIX/system.reg" ] || die "Prefix not found ($PREFIX) - run ./2_game.sh first."

case "${1:-}" in
    --status)
        if [ "$(ucrt_fix_status)" = "applied" ]; then ok "ucrtbase fix: APPLIED"; else warn "ucrtbase fix: NOT applied"; fi
        exit 0 ;;
    --force) apply_ucrtbase_fix ;;
    "")
        if [ "$(ucrt_fix_status)" = "applied" ]; then
            skip "ucrtbase fix already applied (use --force to apply again)"
        else
            apply_ucrtbase_fix
        fi ;;
    *) die "Unknown option '$1' (use --status or --force)" ;;
esac

banner "DONE"
info "Next:  ./6_add_to_steam.sh"
info "Online still desyncing? Try BOX64_PRESET=\"stability\" in config.env, run ./2_game.sh"
info "(updates the launcher settings) and test again."
