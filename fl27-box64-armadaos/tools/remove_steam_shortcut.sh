#!/bin/bash
# =====================================================================
#  Remove a non-Steam shortcut (and its images) from Steam
# =====================================================================
#  Usage:   tools/remove_steam_shortcut.sh "<shortcut name>" ["<name 2>" ...]
#  Example: tools/remove_steam_shortcut.sh "Football Life 27" "Football Life 27 (Online)"
#  Steam is closed first. The name is not case-sensitive.
# =====================================================================
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
. "$HERE/lib/common.sh"
load_config

[ $# -ge 1 ] || die "Usage: tools/remove_steam_shortcut.sh \"<shortcut name>\" [...]"
has_cmd python3 || die "python3 is required."
find_steam_dir || die "Steam not found."
ensure_steam_closed
rc=0
for NAME in "$@"; do
    python3 -I "$KIT_ROOT/lib/steam_shortcut.py" --steam-dir "$STEAM_DIR" --name "$NAME" --remove \
        || { warn "Shortcut '$NAME' not found."; rc=1; }
done
exit $rc
