#!/bin/bash
# =====================================================================
#  STEP 2 - Game: Wine prefix + option files
# =====================================================================
#  - checks the game folder (FL_DIR, copied from a PC) and the option
#    files (FL_OF_DIR) BEFORE the long installation
#  - creates the Wine prefix with DXVK, Visual C++ 2022 and .NET 4.8
#  - copies the option files (SPGAME) into the prefix's Documents
#  - saves everything for the launcher, adds a desktop menu entry
#
#  Usage:   ./2_game.sh                  install / update
#           ./2_game.sh --option-files   copy the option files again
#                                        (old ones kept as a backup)
# =====================================================================
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/lib/common.sh"
. "$HERE/lib/system.sh"
. "$HERE/lib/base.sh"
. "$HERE/lib/fl.sh"
load_config

OF_FORCE=""
case "${1:-}" in --option-files) OF_FORCE="force" ;; "") ;; *) die "Unknown option '$1' (use --option-files)" ;; esac

banner "FL27 (Box64) - STEP 2: GAME"

step "Checks"
require_base
require_box64
quiet_box64
check_disk_space
case "$FL_LAUNCH" in direct|start) ;; *) die "FL_LAUNCH must be \"direct\" or \"start\" (is: $FL_LAUNCH)" ;; esac
[ -n "$FL_DIR" ] || die "FL_DIR is empty - set the game folder in $CONFIG"

# --- game folder (copied from the PC) ----------------------------------------
step "Game folder: $FL_DIR"
[ -d "$FL_DIR" ] || die "Folder not found: $FL_DIR
       Copy the FL27 folder from your PC to the device and set FL_DIR in config.env.
       (SD card / external drive: is it mounted?)"
fl_has_game || die "No FL_2027.exe in: $FL_DIR
       FL_DIR must be the folder that contains FL_2027.exe."
fl_resolve_programs
ok "Game:      $GAME_EXE"
if [ -n "$SIDER_EXE" ];    then ok "Sider:     $SIDER_EXE";    else info "Sider:     not used"; fi
if [ -n "$START_EXE" ];    then ok "Starter:   $START_EXE";    else info "Starter:   not found (--start unavailable)"; fi
if [ -n "$SWITCHER_EXE" ]; then ok "Switcher:  $SWITCHER_EXE"; else info "Switcher:  not found (--switcher unavailable)"; fi
if [ -n "$SETTINGS_EXE" ]; then ok "Settings:  $SETTINGS_EXE"; else info "Settings:  not found (--settings unavailable)"; fi
if [ "$FL_LAUNCH" = "start" ] && [ -z "$START_EXE" ]; then
    die "FL_LAUNCH=\"start\" but no starter exe found. Set FL_START_EXE or use FL_LAUNCH=\"direct\"."
fi

# --- option files: check now, copy after the prefix exists -------------------
step "Option files"
OF_IN_PREFIX=0
[ -d "$(docs_dir "$PREFIX")/SPGAME" ] && OF_IN_PREFIX=1
OF="$FL_OF_DIR"
if [ -n "$OF" ]; then
    [ -d "$OF" ] || die "FL_OF_DIR not found: $OF"
    ok "Option files: $OF"
elif [ "$OF_IN_PREFIX" = 1 ] && [ -z "$OF_FORCE" ]; then
    ok "Option files already in the prefix"
else
    # the option file may sit inside the game folder (e.g. OF_1.2/SPGAME)
    found="$(find "$FL_DIR" -mindepth 1 -maxdepth 3 -type d -iname 'SPGAME' 2>/dev/null | sort | tail -n1 || true)"
    if [ -n "$found" ]; then
        info "Option files found in the game folder: $found"
        confirm "Use them?" && { OF="$found"; set_config_value FL_OF_DIR "$found"; }
    fi
    [ -n "$OF" ] || die "No option files. Copy the option file folder (with SPGAME) to the device
       and set FL_OF_DIR in config.env."
fi

# --- prefix ----------------------------------------------------------------
VERBS=(dxvk vcrun2022)
if [ "$FL_DOTNET" = "yes" ]; then
    VERBS+=(dotnet48)
    info ".NET 4.8 is installed for FL27's Settings.exe (~10-15 minutes, only once)."
fi
setup_prefix "$PREFIX" fl27 "${VERBS[@]}"

step "Option files -> prefix"
if [ -n "$OF" ]; then
    fl_copy_option_files "$PREFIX" "$OF" "$OF_FORCE"
else
    skip "Option files already in the prefix"
fi

# --- save for the launcher ------------------------------------------------
step "Launcher settings"
GAME_DIR="$FL_DIR"; FL_TITLE="$FL_NAME"; SIDER_DELAY="$FL_SIDER_DELAY"
update_game_env GAME_DIR PREFIX BOX64_PRESET FL_LAUNCH FL_TITLE GAME_EXE START_EXE \
                SWITCHER_EXE SIDER_EXE SIDER_DELAY SETTINGS_EXE
ok "Saved: $GAME_ENV"

apps="$HOME/.local/share/applications"; mkdir -p "$apps"
cat > "$apps/fl27-box64.desktop" << EOF
[Desktop Entry]
Type=Application
Name=$FL_NAME
Exec="$LAUNCHER"
Terminal=false
Categories=Game;
EOF
ok "Desktop menu entry: $FL_NAME"

banner "GAME READY"
info "Test from a terminal:   $LAUNCHER"
info "Next:                   ./3_settings.sh"
