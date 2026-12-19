#!/bin/bash
# =====================================================================
#  FL27 launcher - installed as <INSTALL_DIR>/bin/fl27-launcher.sh
#  Steam starts it through two small scripts:
#      fl27.sh          offline game
#      fl27-online.sh   PESBUL online ("FL27 Online.exe")
#
#  Options (from a terminal):
#      fl27.sh                  offline game (as FL_LAUNCH in config.env)
#      fl27.sh --direct         sider.exe, then FL_2027.exe
#      fl27.sh --start          the mod's starter "FL 2027 start.exe"
#      fl27.sh --online         PESBUL online launcher "FL27 Online.exe"
#      fl27.sh --settings       Settings.exe (resolution, graphics)
#      fl27.sh --switcher       "FL27 Switcher.exe"
#
#  Reads <INSTALL_DIR>/fl27.env (written by the repository scripts), so
#  the repository folder can be moved or deleted after installation.
#  Log of every start: <INSTALL_DIR>/logs/fl27-<mode>.log
# =====================================================================

BIN="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
INSTALL_DIR="$(cd "$BIN/.." && pwd)"
ENV_FILE="$INSTALL_DIR/fl27.env"
[ -f "$ENV_FILE" ] || { echo "Not installed ($ENV_FILE missing). Run 2_game.sh." >&2; exit 1; }
# shellcheck source=/dev/null
. "$ENV_FILE"
export WINEPREFIX="$PREFIX"

MODE="${FL_LAUNCH:-direct}"
for a in "$@"; do
    case "$a" in
        --direct)   MODE="direct" ;;
        --start)    MODE="start" ;;
        --online)   MODE="online" ;;
        --settings) MODE="settings" ;;
        --switcher) MODE="switcher" ;;
        *) echo "Unknown option '$a' (use --direct, --start, --online, --settings, --switcher)" >&2; exit 1 ;;
    esac
done

# --- Logging: to the console (if any) AND to a file -------------------
mkdir -p "$INSTALL_DIR/logs"
LOG="$INSTALL_DIR/logs/fl27-$MODE.log"
[ -f "$LOG" ] && mv -f "$LOG" "$LOG.previous"
if [ -t 1 ]; then exec > >(tee "$LOG") 2>&1; else exec > "$LOG" 2>&1; fi

echo "=== ${FL_TITLE:-Football Life 27} ($MODE) - $(date) ==="
echo "Game folder : $GAME_DIR"
echo "Prefix      : $WINEPREFIX"
echo "Box64 preset: ${BOX64_PRESET:-performance}"

[ -d "$GAME_DIR" ] || { echo "ERROR: game folder not found: $GAME_DIR (external drive not connected?)"; exit 1; }

# Stop leftover Wine processes of this prefix (a crash debugger left behind
# makes the next start hang silently).
"$BIN/wineserver-box64" -k >/dev/null 2>&1

# --- Box64 dynarec preset ----------------------------------------------
case "${BOX64_PRESET:-performance}" in
    performance)   # same values as Winlator's "Performance" preset
        export BOX64_DYNAREC_SAFEFLAGS=1 BOX64_DYNAREC_FASTNAN=1 BOX64_DYNAREC_FASTROUND=1
        export BOX64_DYNAREC_X87DOUBLE=1 BOX64_DYNAREC_BIGBLOCK=3 BOX64_DYNAREC_STRONGMEM=0
        export BOX64_DYNAREC_FORWARD=512 BOX64_DYNAREC_CALLRET=1 BOX64_DYNAREC_WAIT=1 ;;
    stability)     # exact x86 floating point, slower
        export BOX64_DYNAREC_SAFEFLAGS=2 BOX64_DYNAREC_FASTNAN=0 BOX64_DYNAREC_FASTROUND=0
        export BOX64_DYNAREC_X87DOUBLE=0 BOX64_DYNAREC_BIGBLOCK=1 BOX64_DYNAREC_STRONGMEM=1
        export BOX64_DYNAREC_CALLRET=0 BOX64_SYNC_ROUNDING=1 ;;
    *) : ;;
esac

# run <full-path-to-exe> - start a Windows program from its own folder and
# wait until it AND everything it started has finished (so Steam shows the
# game as running until the end).
run() {
    [ -n "$1" ] && [ -f "$1" ] || { echo "ERROR: program not found: ${1:-<not set>}"; exit 1; }
    echo "Starting: $1"
    ( cd "$(dirname "$1")" && "$BIN/wine-box64" "$(basename "$1")" )
    local rc=$?
    "$BIN/wineserver-box64" -w >/dev/null 2>&1
    echo "Finished (code $rc)."
    return $rc
}

docs_dir() {
    local users="$WINEPREFIX/drive_c/users" u
    [ -d "$users/${USER:-$(id -un)}" ] && { echo "$users/${USER:-$(id -un)}/Documents"; return; }
    for u in "$users"/*; do
        [ -d "$u" ] && [ "$(basename "$u")" != "Public" ] && { echo "$u/Documents"; return; }
    done
}

case "$MODE" in
    online)
        [ -n "${ONLINE_EXE:-}" ] || { echo "ERROR: online patch not installed - run 4_online_patch.sh"; exit 1; }
        run "$ONLINE_EXE"; exit $? ;;
    settings)
        MARK="$(mktemp)"
        run "$SETTINGS_EXE"; RC=$?
        # A PES 2021 Settings.exe saves to the KONAMI folder, FL27 reads
        # SPGAME - move a freshly saved settings.dat over.
        DOCS="$(docs_dir)"
        SRC="$DOCS/KONAMI/eFootball PES 2021 SEASON UPDATE/settings.dat"
        DST="$DOCS/SPGAME/Football Life/settings.dat"
        if [ -f "$SRC" ] && [ "$SRC" -nt "$MARK" ]; then
            mkdir -p "$(dirname "$DST")"
            [ -f "$DST" ] && cp -f "$DST" "$DST.bak"
            cp -f "$SRC" "$DST"
            echo "settings.dat copied to: $DST"
        fi
        rm -f "$MARK"; exit $RC ;;
    switcher)
        run "$SWITCHER_EXE"; exit $? ;;
    start)
        run "$START_EXE"; exit $? ;;
    direct)
        EXE_PATH="$GAME_DIR/$GAME_EXE"
        [ -f "$EXE_PATH" ] || { echo "ERROR: game exe not found: $EXE_PATH"; exit 1; }
        if [ -n "${SIDER_EXE:-}" ] && [ -f "$SIDER_EXE" ]; then
            # sider must run BEFORE the game: it loads the mods into it
            echo "Starting sider: $SIDER_EXE"
            ( cd "$(dirname "$SIDER_EXE")" && exec "$BIN/wine-box64" "$(basename "$SIDER_EXE")" ) &
            SIDER_PID=$!
            sleep "${SIDER_DELAY:-5}"
            echo "Starting: $EXE_PATH"
            ( cd "$GAME_DIR" && "$BIN/wine-box64" "$GAME_EXE" ); RC=$?
            echo "Game exited (code $RC) - closing sider."
            kill "$SIDER_PID" >/dev/null 2>&1
            "$BIN/wineserver-box64" -k >/dev/null 2>&1
            exit $RC
        fi
        run "$EXE_PATH"; exit $? ;;
    *) echo "ERROR: unknown FL_LAUNCH '$MODE' (use direct or start)"; exit 1 ;;
esac
