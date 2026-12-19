#!/bin/bash
# =====================================================================
#  Replace the artwork of an EXISTING Steam shortcut
# =====================================================================
#  Keeps the shortcut itself (program, options, play time) - only the
#  images and the icon change. Steam is closed first.
#
#  Usage:   tools/set_steam_art.sh "<shortcut name>" <art folder>
#  Examples:
#     tools/set_steam_art.sh "Football Life 27 (Online)" art/online
#     tools/set_steam_art.sh "Football Life 27" art/offline
#     tools/set_steam_art.sh "My FL27" ~/Pictures/my-fl27-art
#
#  The art folder may contain: portrait.png wide.png hero.png logo.png icon.png
# =====================================================================
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
. "$HERE/lib/common.sh"
load_config

[ $# -eq 2 ] || die "Usage: tools/set_steam_art.sh \"<shortcut name>\" <art folder>"
NAME="$1"; ART="$2"
case "$ART" in /*) ;; *) [ -d "$ART" ] || ART="$KIT_ROOT/$ART" ;; esac
[ -d "$ART" ] || die "Art folder not found: $2"
has_cmd python3 || die "python3 is required."
find_steam_dir || die "Steam not found."

banner "STEAM ARTWORK: $NAME"
# keep a copy outside the repo - Steam points to the icon file
cache="$INSTALL_DIR/art/custom-$(echo "$NAME" | tr -c 'A-Za-z0-9\n' '_')"
mkdir -p "$cache"; cp -f "$ART"/*.* "$cache/" 2>/dev/null || true
args=(--steam-dir "$STEAM_DIR" --name "$NAME" --art-only)
for k in portrait wide hero logo icon; do
    f="$(ls "$cache/$k".* 2>/dev/null | head -n1 || true)"
    if [ -n "$f" ]; then ok "artwork $k: $(basename "$f")"; args+=(--"$k" "$f"); fi
done
ensure_steam_closed
python3 -I "$KIT_ROOT/lib/steam_shortcut.py" "${args[@]}" \
    || die "Shortcut '$NAME' not found in Steam (the name must match exactly)."
info "Start Steam again to see the new images."
