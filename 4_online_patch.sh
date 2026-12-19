#!/bin/bash
# =====================================================================
#  STEP 4 - PESBUL online patch ("FL27 Online")
# =====================================================================
#  - uses FL_ONLINE_DIR: the folder where you unzipped FL27_Online.zip
#    (must be OUTSIDE the game folder; do not delete it later)
#  - runs "Install FL27 Online.exe" in the game's prefix. In its file
#    window you select FL_2027.exe (the script prints the exact path).
#    The installer creates FL_ONLINE_DIR/runtime with its own game exe
#    (FL_2027_Online.exe), sider and copies of the game's download files.
#    It does NOT change the original game folder.
#  - remembers "FL27 Online.exe" for the launcher (fl27-online.sh)
#
#  The installer's hint "Launch FL27 Online from your desktop" can be
#  ignored - the Steam shortcut is made by 6_add_to_steam.sh.
#
#  Usage:   ./4_online_patch.sh              install (skipped if done)
#           ./4_online_patch.sh --reinstall  run the installer again
#                                            (e.g. new patch version)
#           ./4_online_patch.sh --show-path  only show which file to select
#                                            in the installer (installs nothing)
# =====================================================================
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/lib/common.sh"
load_config

banner "FL27 (Box64) - STEP 4: PESBUL ONLINE PATCH"
REINSTALL=0; SHOW_PATH=0
case "${1:-}" in
    --reinstall) REINSTALL=1 ;; --show-path) SHOW_PATH=1 ;; "") ;;
    *) die "Unknown option '$1' (use --reinstall or --show-path)" ;;
esac

# show_exe_box - prints the Windows path of FL_2027.exe that the online
# installer asks for (Z:\... outside the prefix, C:\... inside it)
show_exe_box() {
    WINPATH="$("$WINE_BOX64" winepath -w "$FL_DIR/$GAME_EXE" 2>/dev/null | tr -d '\r' | tail -n1)"
    [ -n "$WINPATH" ] || WINPATH="Z:$(echo "$FL_DIR/$GAME_EXE" | tr '/' '\\')"
    # "Z:\var\home\x\FL_2027.exe" -> "My Computer > Z: > var > home > x > FL_2027.exe"
    CLICKS="My Computer > $(echo "$WINPATH" | sed 's/\\/ > /g')"
    echo
    echo "  ################################################################"
    echo "  #  THE INSTALLER WILL ASK FOR THE GAME EXE - SELECT THIS FILE:"
    echo "  #"
    echo "  #     $WINPATH"
    echo "  #"
    echo "  #  Click through:  $CLICKS"
    echo "  #  or type the whole path above into the 'File name' box -> Open."
    echo "  #"
    case "$WINPATH" in
        [Cc]:*)
    echo "  #  (The game is inside the Wine prefix, so its path starts with C:)" ;;
        *)
    echo "  #  (Z: is the root '/' of your device - the game is outside the prefix)" ;;
    esac
    echo "  #  Then wait for 'Installation complete' and click OK in both windows."
    echo "  #  ('Launch FL27 Online from your desktop' - ignore it, use the Steam shortcut.)"
    echo "  ################################################################"
    echo
}

step "Checks"
require_base
require_box64
quiet_box64
[ -f "$GAME_ENV" ] || die "Game not installed - run ./2_game.sh first."
# shellcheck source=/dev/null
GAME_EXE="$(. "$GAME_ENV"; echo "$GAME_EXE")"
[ -f "$FL_DIR/$GAME_EXE" ] || die "Game exe not found: $FL_DIR/$GAME_EXE"
if [ "$SHOW_PATH" = 1 ]; then show_exe_box; exit 0; fi
case "$FL_ONLINE_DIR/" in "$FL_DIR/"*) die "FL_ONLINE_DIR must be OUTSIDE the game folder (is: $FL_ONLINE_DIR)" ;; esac

# --- patch folder ----------------------------------------------------------
step "Patch folder: $FL_ONLINE_DIR"
case "${FL_ONLINE_DIR,,}" in
    "") die "FL_ONLINE_DIR is empty. Unzip FL27_Online.zip from PESBUL into its own folder
       (e.g. $HOME/Games/FL27_Online) and set FL_ONLINE_DIR in $CONFIG." ;;
    *.zip) die "FL_ONLINE_DIR points to the zip file. Unzip it first (Dolphin: right click -> Extract)
       and set FL_ONLINE_DIR to the unzipped folder." ;;
esac
[ -d "$FL_ONLINE_DIR" ] || die "Folder not found: $FL_ONLINE_DIR"
INSTALLER="$(find "$FL_ONLINE_DIR" -maxdepth 1 -type f -iname 'Install*Online*.exe' 2>/dev/null | head -n1 || true)"
[ -n "$INSTALLER" ] || die "No 'Install FL27 Online.exe' in $FL_ONLINE_DIR
       FL_ONLINE_DIR must be the folder with the unzipped FL27_Online files."
ok "Installer: $(basename "$INSTALLER")"

# --- run the installer --------------------------------------------------------
RUNTIME_EXE="$(find "$FL_ONLINE_DIR/runtime" -maxdepth 1 -type f -iname '*Online*.exe' 2>/dev/null | head -n1 || true)"
if [ -n "$RUNTIME_EXE" ] && [ "$REINSTALL" = "0" ]; then
    step "Online installation"
    skip "Already installed: $RUNTIME_EXE"
else
    step "Space check"
    # The installer copies the game's download/*.cpk files into runtime/.
    # With the official facepack those are ~40 GB.
    need_kb="$(du -sk "$FL_DIR/download" 2>/dev/null | cut -f1 || true)"
    need_mb=$(( ${need_kb:-0} / 1024 ))
    free_mb=$(( $(df -Pk "$FL_ONLINE_DIR" | awk 'NR==2{print $4}') / 1024 ))
    info "The installer copies the game's 'download' folder: ~${need_mb} MB. Free: ${free_mb} MB."
    if [ "$free_mb" -lt $(( need_mb + 2048 )) ]; then
        warn "Probably NOT enough free space for the copy."
        info "If the official facepack (~40 GB) is installed, see README: install the patch"
        info "without the facepack first and copy the facepack files afterwards."
        confirm "Continue anyway?" || die "Cancelled."
    fi
    [ "$need_mb" -gt 10000 ] && warn "Large copy - on an SD card this can take a long time."

    step "Online installation"
    show_exe_box
    "$WINESERVER_BOX64" -k >/dev/null 2>&1 || true
    ( cd "$FL_ONLINE_DIR" && "$WINE_BOX64" "$(basename "$INSTALLER")" ) > "$LOG_DIR/install-fl27-online.log" 2>&1 || true
    "$WINESERVER_BOX64" -w >/dev/null 2>&1 || true
    RUNTIME_EXE="$(find "$FL_ONLINE_DIR/runtime" -maxdepth 1 -type f -iname '*Online*.exe' 2>/dev/null | head -n1 || true)"
    [ -n "$RUNTIME_EXE" ] || die "runtime/FL_2027_Online.exe not created - installation failed or was cancelled (log: $LOG_DIR/install-fl27-online.log)."
    ok "Installed: $RUNTIME_EXE"
fi

# --- launcher ------------------------------------------------------------------
ONLINE_EXE="$(find "$FL_ONLINE_DIR" -maxdepth 1 -type f -iname '*Online*.exe' ! -iname 'Install*' 2>/dev/null | head -n1 || true)"
[ -n "$ONLINE_EXE" ] || die "'FL27 Online.exe' not found in $FL_ONLINE_DIR"
update_game_env ONLINE_EXE
ok "Online launcher: $ONLINE_EXE"
ok "Start it with:   $LAUNCHER_ONLINE"

if [ -f "$FL_ONLINE_DIR/runtime/sys.ini" ]; then
    info "Online profile settings: $FL_ONLINE_DIR/runtime/sys.ini"
    info "(the launcher gives you your own player ID - no SteamID to set)"
fi

banner "ONLINE PATCH READY"
info "Next:  ./5_online_fix.sh   (fixes desync in online matches)"
