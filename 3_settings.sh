#!/bin/bash
# =====================================================================
#  STEP 3 - Game settings (resolution, display mode, graphics)
# =====================================================================
#  Opens FL27's Settings.exe in the game's prefix. Choose the resolution
#  and display mode, click OK. The settings are saved
#  to Documents/SPGAME/Football Life/settings.dat - used by both the
#  offline game and the PESBUL online version.
#
#  FL27's Settings.exe needs real .NET 4.8 (FL_DOTNET="yes" in step 2).
#  Under Wine Mono it shows its splash and crashes with
#  "System.Exception: Unexpected number of bits: 0".
#
#  Usage:   ./3_settings.sh                 open Settings.exe
#           ./3_settings.sh --show          show the saved resolution
#           ./3_settings.sh --set 1280x720  write a resolution without
#                                           Settings.exe (experimental)
# =====================================================================
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/lib/common.sh"
load_config

banner "FL27 (Box64) - STEP 3: SETTINGS"
[ -f "$GAME_ENV" ] && [ -x "$LAUNCHER" ] || die "Game not installed - run ./1_environment.sh and ./2_game.sh first."

DAT="$(docs_dir "$PREFIX")/SPGAME/Football Life/settings.dat"
show() {
    if [ -f "$DAT" ]; then python3 -I "$KIT_ROOT/lib/pes_settings.py" show "$DAT"
    else info "No settings.dat yet ($DAT)"; fi
}

case "${1:-}" in
    --show) show; exit 0 ;;
    --set)
        [ -n "${2:-}" ] || die "Usage: ./3_settings.sh --set 1280x720"
        [ -f "$DAT" ] || die "No settings.dat yet - open Settings.exe once first (./3_settings.sh)."
        python3 -I "$KIT_ROOT/lib/pes_settings.py" set "$DAT" "$2" || die "Could not change settings.dat"
        ok "Resolution written. Start the game to check it."
        exit 0 ;;
    "") ;;
    *) die "Unknown option '$1' (use --show or --set WxH)" ;;
esac

if ! grep -qx dotnet48 "$PREFIX/winetricks.log" 2>/dev/null; then
    warn ".NET 4.8 is not installed in the prefix - FL27's Settings.exe will probably crash."
    info "Set FL_DOTNET=\"yes\" in config.env and run ./2_game.sh again (~10-15 min)."
fi

step "Opening Settings.exe"
info "Display:    screen mode + resolution"
info "Controller: keep XInput (default)"
info "Then click OK."
"$LAUNCHER" --settings >/dev/null 2>&1
LOG="$LOG_DIR/fl27-settings.log"
if grep -q "Unhandled Exception\|Unexpected number of bits\|Unhandled page fault" "$LOG" 2>/dev/null; then
    warn "Settings.exe crashed. Last lines of $LOG:"
    grep -E "Exception|Unexpected|page fault" "$LOG" | tail -n 5
    info "Most likely .NET 4.8 is missing - see above. Alternative: ./3_settings.sh --set 1280x720"
else
    ok "Settings.exe closed without errors"
fi

step "Saved settings"
show
banner "DONE"
info "To change it later: Desktop mode -> Konsole -> cd to this folder -> ./3_settings.sh"
info "Next (online play):  ./4_online_patch.sh"
info "Or add the offline game to Steam:  ./6_add_to_steam.sh"
