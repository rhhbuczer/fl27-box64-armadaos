#!/bin/bash
# =====================================================================
#  Shared helpers for the fl27-box64-armadaos scripts.
#  Sourced by the scripts - do not run it directly.
# =====================================================================

# --- Console output ------------------------------------------------------
if [ -t 1 ]; then
    C_BLUE=$'\e[1;34m'; C_GREEN=$'\e[1;32m'; C_YELLOW=$'\e[1;33m'
    C_RED=$'\e[1;31m';  C_BOLD=$'\e[1m';     C_RESET=$'\e[0m'
else
    C_BLUE=""; C_GREEN=""; C_YELLOW=""; C_RED=""; C_BOLD=""; C_RESET=""
fi

banner() {
    echo
    echo "${C_BOLD}=================================================================${C_RESET}"
    echo "${C_BOLD}  $*${C_RESET}"
    echo "${C_BOLD}=================================================================${C_RESET}"
}
step()  { echo; echo "${C_BLUE}==> $*${C_RESET}"; }
info()  { echo "    $*"; }
ok()    { echo "${C_GREEN}    [ OK ]${C_RESET} $*"; }
skip()  { echo "${C_GREEN}    [SKIP]${C_RESET} $*"; }
warn()  { echo "${C_YELLOW}    [WARN]${C_RESET} $*"; }
err()   { echo "${C_RED}    [FAIL]${C_RESET} $*" >&2; }
die()   { err "$*"; echo; exit 1; }

# Yes/No question, default "No". ASSUME_YES=1 answers "yes" automatically.
confirm() {
    [ "${ASSUME_YES:-0}" = "1" ] && return 0
    local reply
    read -r -p "    $* [y/N] " reply
    [[ "$reply" =~ ^[Yy]$ ]]
}

has_cmd() { command -v "$1" >/dev/null 2>&1; }

# download <url> <output-file> [min-bytes] - retries, rejects tiny error pages
download() {
    local url="$1" out="$2" min="${3:-1000}" size
    info "Downloading: $url"
    curl -fL --retry 3 --retry-delay 3 --progress-bar -o "$out.part" "$url" \
        || { rm -f "$out.part"; return 1; }
    size=$(stat -c %s "$out.part" 2>/dev/null || echo 0)
    if [ "$size" -lt "$min" ]; then
        rm -f "$out.part"
        err "Downloaded file is too small ($size bytes) - probably an error page."
        return 1
    fi
    mv "$out.part" "$out"
}

# Ctrl+C stops the whole script (rpm-ostree catches Ctrl+C itself and would
# otherwise look like an ordinary error that the script retries).
trap 'echo; die "Cancelled by user (Ctrl+C)."' INT

# --- Kit location ---------------------------------------------------------
KIT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
. "$KIT_ROOT/lib/versions.sh"
MIN_FREE_GB=5

# Settings that can also be given on the command line, e.g.
#   FL_DIR="/path/to/game" ./2_game.sh
CONFIG_KEYS="FL_DIR FL_NAME FL_OF_DIR FL_ONLINE_DIR FL_DOTNET
FL_LAUNCH FL_EXE FL_START_EXE FL_SWITCHER_EXE FL_SIDER FL_SIDER_DELAY FL_SETTINGS_EXE
BOX64_PRESET INSTALL_DIR PREFIX"

# load_config - reads config.env (command-line values win), fills in
# defaults and sets every derived path.
load_config() {
    local k c
    for k in $CONFIG_KEYS; do
        if [ -n "${!k+x}" ] && [ -n "${!k}" ]; then printf -v "_CLI_$k" '%s' "${!k}"; fi
    done
    CONFIG="$KIT_ROOT/config.env"
    [ -f "$CONFIG" ] || die "config.env not found: $CONFIG"
    # shellcheck source=/dev/null
    . "$CONFIG"
    local cfg_install="${INSTALL_DIR:-}"
    for k in $CONFIG_KEYS; do
        c="_CLI_$k"
        if [ -n "${!c+x}" ]; then printf -v "$k" '%s' "${!c}"; fi
    done

    : "${FL_NAME:=Football Life 27}"
    : "${FL_DOTNET:=yes}"
    : "${FL_LAUNCH:=direct}"
    : "${FL_EXE:=auto}"; : "${FL_START_EXE:=auto}"; : "${FL_SWITCHER_EXE:=auto}"
    : "${FL_SIDER:=auto}"; : "${FL_SIDER_DELAY:=5}"
    : "${FL_OF_DIR:=}"; : "${FL_SETTINGS_EXE:=}"
    : "${BOX64_PRESET:=performance}"
    : "${INSTALL_DIR:=$HOME/.local/share/fl27-box64}"
    : "${PREFIX:=$INSTALL_DIR/prefix}"
    # INSTALL_DIR changed on the command line only: move the default prefix with it
    if [ -n "${_CLI_INSTALL_DIR:-}" ] && [ -z "${_CLI_PREFIX:-}" ] && [ "$PREFIX" = "$cfg_install/prefix" ]; then
        PREFIX="$INSTALL_DIR/prefix"
    fi
    : "${FL_ONLINE_DIR:=}"
    FL_DIR="${FL_DIR%/}"; FL_OF_DIR="${FL_OF_DIR%/}"; FL_ONLINE_DIR="${FL_ONLINE_DIR%/}"

    WINE_DIR="$INSTALL_DIR/wine"
    X64LIB_DIR="$INSTALL_DIR/x64lib"
    BOX64_BACKUP="$INSTALL_DIR/box64-backup/box64"
    BIN_DIR="$INSTALL_DIR/bin"
    CACHE_DIR="$INSTALL_DIR/cache"
    LOG_DIR="$INSTALL_DIR/logs"
    GAME_ENV="$INSTALL_DIR/fl27.env"       # read by the launcher
    WINE_BOX64="$BIN_DIR/wine-box64"
    WINESERVER_BOX64="$BIN_DIR/wineserver-box64"
    WINETRICKS="$BIN_DIR/winetricks"
    LAUNCHER="$BIN_DIR/fl27.sh"
    LAUNCHER_ONLINE="$BIN_DIR/fl27-online.sh"
    export WINEPREFIX="$PREFIX"
    return 0
}

# set_config_value <KEY> <value> - write KEY="value" into config.env
set_config_value() {
    local file="$CONFIG" key="$1" val="$2" esc
    esc="${val//\\/\\\\}"; esc="${esc//\"/\\\"}"; esc="${esc//\$/\\\$}"; esc="${esc//\`/\\\`}"
    if grep -q "^$key=" "$file"; then
        K="$key" V="$esc" awk 'BEGIN{k=ENVIRON["K"]; v=ENVIRON["V"]}
            index($0, k"=")==1 && !done {print k"=\""v"\""; done=1; next} {print}' \
            "$file" > "$file.tmp" && mv "$file.tmp" "$file"
    else
        printf '%s="%s"\n' "$key" "$esc" >> "$file"
    fi
}

# update_game_env <VAR>... - store resolved values in INSTALL_DIR/fl27.env
#   (the launcher reads only this file, so the repo folder may be moved).
update_game_env() {
    local k tmp
    mkdir -p "$INSTALL_DIR"
    touch "$GAME_ENV"
    tmp="$(mktemp)"
    grep -v -E "^($(echo "$@" | tr ' ' '|'))=" "$GAME_ENV" | grep -v '^#' > "$tmp" || true
    {
        echo "# Generated by fl27-box64-armadaos scripts - do not edit."
        echo "# Change config.env in the repository and run the scripts again."
        cat "$tmp"
        for k in "$@"; do printf '%s=%q\n' "$k" "${!k}"; done
    } > "$GAME_ENV"
    rm -f "$tmp"
}

# --- Checks ---------------------------------------------------------------
check_arch() {
    [ "$(uname -m)" = "aarch64" ] \
        || die "This kit is for ARM64 (aarch64) devices such as the AYN Odin 3. Detected: $(uname -m)"
}

check_disk_space() {
    local free_kb free_gb
    free_kb=$(df -Pk "$HOME" | awk 'NR==2 {print $4}')
    free_gb=$(( free_kb / 1024 / 1024 ))
    info "Free disk space: ${free_gb} GB (minimum: ${MIN_FREE_GB} GB)"
    [ "$free_gb" -ge "$MIN_FREE_GB" ] \
        || die "Not enough free disk space. Free some space (check with: df -h ~) and run again."
}

require_base() {
    [ -x "$WINE_BOX64" ] && [ -x "$WINE_DIR/bin/wine" ] \
        || die "Environment not installed. Run ./1_environment.sh first."
}

# --- Box64 ------------------------------------------------------------------
# System package first, then the private backup copy (survives OS updates).
resolve_box64() {
    if has_cmd box64; then BOX64="$(command -v box64)"
    elif [ -x "$BOX64_BACKUP" ]; then BOX64="$BOX64_BACKUP"
    else BOX64=""; fi
}

require_box64() {
    resolve_box64
    [ -n "$BOX64" ] && return 0
    err "Box64 not found (no system package and no backup copy)."
    err "This usually happens after an ArmadaOS image update."
    die "Run ./repair_box64.sh, reboot, then try again."
}

backup_box64() {
    has_cmd box64 || return 0
    local real
    real="$(readlink -f "$(command -v box64)")"
    mkdir -p "$(dirname "$BOX64_BACKUP")"
    if cp -f "$real" "$BOX64_BACKUP" 2>/dev/null; then
        chmod +x "$BOX64_BACKUP"
        ok "Backup copy of Box64: $BOX64_BACKUP"
    else
        warn "Could not back up the Box64 binary (not critical)."
    fi
}

quiet_box64() { export BOX64_LOG=0 BOX64_NOBANNER=1; }

# kill_wine <prefix> - stop every Wine process of one prefix
kill_wine() {
    [ -x "$WINESERVER_BOX64" ] && [ -d "$1" ] || return 0
    WINEPREFIX="$1" BOX64_LOG=0 BOX64_NOBANNER=1 "$WINESERVER_BOX64" -k >/dev/null 2>&1 || true
    return 0
}

# docs_dir <prefix> - the "Documents" folder of the Windows user in a prefix
docs_dir() {
    local users="$1/drive_c/users" u
    if [ -d "$users/${USER:-$(id -un)}" ]; then
        echo "$users/${USER:-$(id -un)}/Documents"; return
    fi
    for u in "$users"/*; do
        [ -d "$u" ] && [ "$(basename "$u")" != "Public" ] && { echo "$u/Documents"; return; }
    done
    echo "$users/${USER:-$(id -un)}/Documents"
}

# --- Steam ------------------------------------------------------------------
find_steam_dir() {
    local d
    for d in "$HOME/.local/share/Steam" "$HOME/.steam/steam" "$HOME/.steam/root"; do
        if [ -d "$d/userdata" ]; then STEAM_DIR="$(readlink -f "$d")"; return 0; fi
    done
    return 1
}

steam_running() { pgrep -x steam >/dev/null 2>&1 || pgrep -f steamwebhelper >/dev/null 2>&1; }

# Steam rewrites shortcuts.vdf when it exits, so it must be closed first.
ensure_steam_closed() {
    steam_running || return 0
    warn "Steam is running. It must be closed, otherwise it overwrites the changes."
    confirm "Close Steam now?" || die "Close Steam yourself and run the script again."
    steam -shutdown >/dev/null 2>&1 || true
    local i
    for i in $(seq 1 30); do
        steam_running || { ok "Steam closed."; return 0; }
        sleep 1
    done
    pkill -x steam >/dev/null 2>&1 || true
    sleep 3
    steam_running && die "Steam is still running. Close it manually and run again."
    ok "Steam closed."
}

# steam_add <name> <launcher> <art-folder>
#   Adds/updates ONE non-Steam shortcut (the game only) with its artwork.
steam_add() {
    local name="$1" exe="$2" art="$3" k f
    has_cmd python3 || die "python3 is required."
    find_steam_dir || die "Steam not found. Install Steam, start it and log in once, then run again."
    ok "Steam folder: $STEAM_DIR"
    # keep a copy of the artwork outside the kit (Steam points to the icon file)
    local cache="$INSTALL_DIR/art/$(basename "$art")"
    mkdir -p "$cache"
    cp -f "$art"/*.* "$cache/" 2>/dev/null || true
    local args=(--steam-dir "$STEAM_DIR" --name "$name" --exe "$exe" --start-dir "$BIN_DIR")
    for k in portrait wide hero logo icon; do
        f="$(ls "$cache/$k".* 2>/dev/null | head -n1 || true)"
        if [ -n "$f" ]; then ok "artwork $k: $(basename "$f")"; args+=(--"$k" "$f"); fi
    done
    ensure_steam_closed
    python3 -I "$KIT_ROOT/lib/steam_shortcut.py" "${args[@]}" \
        || die "Could not write the Steam shortcut '$name'."
}
