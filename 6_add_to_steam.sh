#!/bin/bash
# =====================================================================
#  STEP 6 - Steam / Game Mode shortcuts with artwork
# =====================================================================
#  Shortcuts (added or updated - never duplicated):
#     "<FL_NAME>"           offline game   art/offline
#     "<FL_NAME> (Online)"  PESBUL online  art/online  (only after step 4)
#  Asks which ones to add. Steam is closed first.
#
#  Usage:   ./6_add_to_steam.sh            asks: both / offline / online
#           ./6_add_to_steam.sh --both
#           ./6_add_to_steam.sh --offline
#           ./6_add_to_steam.sh --online
# =====================================================================
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/lib/common.sh"
load_config

banner "FL27 (Box64) - STEP 6: STEAM SHORTCUTS"
[ -f "$GAME_ENV" ] && [ -x "$LAUNCHER" ] || die "Game not installed - run ./1_environment.sh and ./2_game.sh first."

NAME_OFF="$FL_NAME"
NAME_ON="$FL_NAME (Online)"
ONLINE_EXE="$(. "$GAME_ENV"; echo "${ONLINE_EXE:-}")"

CHOICE=""
case "${1:-}" in
    --both) CHOICE=both ;; --offline) CHOICE=offline ;; --online) CHOICE=online ;;
    "") ;; *) die "Unknown option '$1' (use --both, --offline or --online)" ;;
esac

if [ -z "$ONLINE_EXE" ]; then
    [ "$CHOICE" = "online" ] && die "Online patch not installed - run ./4_online_patch.sh first."
    [ "$CHOICE" = "both" ] && warn "Online patch not installed - adding the offline shortcut only."
    CHOICE=offline
elif [ -z "$CHOICE" ]; then
    if [ "${ASSUME_YES:-0}" = "1" ] || [ ! -t 0 ]; then
        CHOICE=both
    else
        echo
        echo "  Which shortcuts should be added to Steam?"
        echo "    1) both     - \"$NAME_OFF\" and \"$NAME_ON\"   (default)"
        echo "    2) offline  - \"$NAME_OFF\""
        echo "    3) online   - \"$NAME_ON\""
        read -r -p "  Choice [1]: " ans
        case "${ans:-1}" in
            1|b*) CHOICE=both ;; 2|of*) CHOICE=offline ;; 3|on*) CHOICE=online ;;
            *) die "Unknown choice '$ans'" ;;
        esac
    fi
fi

if [ "$CHOICE" != "online" ]; then
    step "Offline: $NAME_OFF"
    steam_add "$NAME_OFF" "$LAUNCHER" "$KIT_ROOT/art/offline"
fi
if [ "$CHOICE" != "offline" ]; then
    step "Online: $NAME_ON"
    steam_add "$NAME_ON" "$LAUNCHER_ONLINE" "$KIT_ROOT/art/online"
fi

banner "DONE"
info "Start Steam / Game Mode: the shortcuts are in the library under 'Non-Steam'."
info "Do NOT force a Proton / compatibility tool for them."
