#!/bin/bash
# =====================================================================
#  Football Life helpers: find the mod's programs and copy the option
#  files (SPGAME) into the prefix. Sourced - do not run directly.
# =====================================================================

# fl_find <pattern> - first file in FL_DIR (top level) matching a name pattern,
# ignoring helper programs. Prints the full path.
fl_find() {
    find "$FL_DIR" -mindepth 1 -maxdepth 1 -type f -iname "$1" \
        ! -iname '*unins*' 2>/dev/null | sort | head -n1
}

# fl_path <value> - "auto"/""/"off" stay as they are, a relative name is
# taken from FL_DIR, an absolute path is kept.
fl_path() {
    case "$1" in
        ""|auto|off) echo "$1" ;;
        /*)          echo "$1" ;;
        *)           echo "$FL_DIR/$1" ;;
    esac
}

# Resolve every program of the mod. Sets:
#   GAME_EXE      file name of the game, e.g. FL_2027.exe   (required)
#   START_EXE     full path of the starter, or ""
#   SWITCHER_EXE  full path of the switcher, or ""
#   SIDER_EXE     full path of sider.exe, or ""
#   SETTINGS_EXE  full path of the settings program, or ""
fl_resolve_programs() {
    local p f

    # --- game exe ---
    p="$(fl_path "$FL_EXE")"
    if [ "$p" = "auto" ]; then
        for pat in 'FL_*.exe' 'FL[0-9]*.exe' 'PES2021.exe'; do
            f="$(find "$FL_DIR" -mindepth 1 -maxdepth 1 -type f -iname "$pat" \
                    ! -iname '*start*' ! -iname '*switch*' ! -iname '*setting*' \
                    ! -iname '*sider*' ! -iname '*unins*' 2>/dev/null | sort | head -n1)"
            [ -n "$f" ] && break
        done
        [ -n "$f" ] || die "Game exe not found in '$FL_DIR'. Set FL_EXE in $CONFIG (e.g. FL_EXE=\"FL_2027.exe\")."
    else
        [ -f "$p" ] || die "FL_EXE not found: $p"
        f="$p"
    fi
    [ "$(dirname "$f")" = "$FL_DIR" ] || die "FL_EXE must be inside FL_DIR ($FL_DIR)."
    GAME_EXE="$(basename "$f")"

    # --- starter / switcher ---
    p="$(fl_path "$FL_START_EXE")"
    case "$p" in auto) START_EXE="$(fl_find '*start*.exe')" ;; off|"") START_EXE="" ;; *) START_EXE="$p" ;; esac
    p="$(fl_path "$FL_SWITCHER_EXE")"
    case "$p" in auto) SWITCHER_EXE="$(fl_find '*switch*.exe')" ;; off|"") SWITCHER_EXE="" ;; *) SWITCHER_EXE="$p" ;; esac

    # --- sider (may sit in a subfolder) ---
    p="$(fl_path "$FL_SIDER")"
    case "$p" in
        auto)   SIDER_EXE="$(find "$FL_DIR" -maxdepth 2 -type f -iname 'sider.exe' 2>/dev/null | sort | head -n1)" ;;
        off|"") SIDER_EXE="" ;;
        *)      SIDER_EXE="$p" ;;
    esac

    # --- settings: FL_SETTINGS_EXE or Settings.exe of the mod ---
    if [ -n "$FL_SETTINGS_EXE" ]; then SETTINGS_EXE="$(fl_path "$FL_SETTINGS_EXE")"
    else SETTINGS_EXE="$(fl_find 'Settings.exe')"; fi

    local name val
    for name in START_EXE SWITCHER_EXE SIDER_EXE SETTINGS_EXE; do
        val="${!name}"
        if [ -n "$val" ] && [ ! -f "$val" ]; then
            warn "$name not found: $val"; printf -v "$name" '%s' ""
        fi
    done
    return 0
}

# fl_copy_option_files <prefix> <source> [force]
#   Copies the option files (SPGAME) into the prefix's Documents:
#     <Documents>/SPGAME/Football Life/  (2027, WEPES, settings.dat, ...)
#   <source> may be: the folder containing SPGAME, SPGAME itself, or the
#   "Football Life" folder. Option files already in the prefix are kept,
#   unless "force" is given; then the old folder is first renamed to
#   SPGAME.backup-<date> (saves and settings.dat included - nothing is lost).
fl_copy_option_files() {
    local prefix="$1" src="${2%/}" force="${3:-}" spgame="" flonly="" docs dest bak=""
    [ -d "$src" ] || die "Option files folder not found: $src"

    local sub
    sub="$(find "$src" -mindepth 1 -maxdepth 1 -type d -iname 'SPGAME' 2>/dev/null | head -n1)"
    if [ "$(basename "$src" | tr 'a-z' 'A-Z')" = "SPGAME" ]; then spgame="$src"
    elif [ -n "$sub" ]; then spgame="$sub"
    elif [ -d "$src/Football Life" ]; then spgame="$src"
    elif [ -d "$src/WEPES" ] || [ -f "$src/settings.dat" ]; then flonly="$src"
    else die "No SPGAME / 'Football Life' / WEPES folder found in: $src"; fi

    docs="$(docs_dir "$prefix")"
    [ -L "$docs" ] && warn "Documents in this prefix is a link to $(readlink -f "$docs") - option files go there."
    dest="$docs/SPGAME"
    info "From: ${spgame:-$flonly}"
    info "To:   $dest${flonly:+/Football Life}"

    if [ -d "$dest" ] && [ -n "$(ls -A "$dest" 2>/dev/null)" ]; then
        if [ "$force" != "force" ]; then
            skip "Option files already in the prefix (to replace them: ./2_game.sh --option-files)"
            return 0
        fi
        local n=1
        bak="$dest.backup-$(date +%Y%m%d-%H%M%S)"
        while [ -e "$bak" ]; do bak="$dest.backup-$(date +%Y%m%d-%H%M%S)-$n"; n=$((n+1)); done
        mv "$dest" "$bak"
        ok "Backup of the current option files: $bak"
    fi

    mkdir -p "$dest"
    if [ -n "$spgame" ]; then
        cp -a "$spgame/." "$dest/"
    else
        mkdir -p "$dest/Football Life"
        cp -a "$flonly/." "$dest/Football Life/"
    fi
    ok "Option files copied ($(find "$dest" -type f | wc -l) files)"

    # Keep saves and settings.dat from the previous folder: everything in
    # "Football Life" except WEPES that the new option files do not bring.
    if [ -n "${bak:-}" ] && [ -d "$bak/Football Life" ]; then
        local item kept=0
        for item in "$bak/Football Life"/*; do
            [ -e "$item" ] || continue
            [ "$(basename "$item" | tr 'a-z' 'A-Z')" = "WEPES" ] && continue
            [ -e "$dest/Football Life/$(basename "$item")" ] && continue
            mkdir -p "$dest/Football Life"
            cp -a "$item" "$dest/Football Life/"; kept=$((kept+1))
        done
        [ "$kept" -gt 0 ] && ok "Kept from before: saves / settings.dat ($kept item(s))"
    fi
    return 0
}

# ---------------------------------------------------------------------
#  Game folder check
# ---------------------------------------------------------------------

# fl_has_game - true if FL_DIR already contains the FL27 game exe
fl_has_game() {
    [ -d "$FL_DIR" ] || return 1
    [ -n "$(find "$FL_DIR" -mindepth 1 -maxdepth 1 -type f \( -iname 'FL_*.exe' -o -iname 'FL[0-9]*.exe' \) \
            ! -iname '*start*' ! -iname '*switch*' ! -iname '*setting*' ! -iname '*unins*' 2>/dev/null | head -n1)" ]
}
