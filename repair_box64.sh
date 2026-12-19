#!/bin/bash
# =====================================================================
#  REPAIR AFTER AN ArmadaOS UPDATE
# =====================================================================
#  ArmadaOS updates replace the whole system image. Packages added with
#  rpm-ostree (box64, cabextract) can disappear ("box64: command not
#  found"). The game usually keeps working anyway thanks to the private
#  Box64 backup copy - this script restores the proper system package.
#
#  What it does:
#    1. checks free disk space, stops leftover Wine processes
#    2. reinstalls box64 / cabextract if missing (handles a broken package
#       cache and a failing third-party "terra" repo)
#    3. refreshes the private Box64 backup copy
#
#  Usage:   ./repair_box64.sh
# =====================================================================
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/lib/common.sh"
. "$HERE/lib/system.sh"
load_config

banner "REPAIR AFTER SYSTEM UPDATE (Box64)"

step "Disk space"
mkdir -p "$INSTALL_DIR"
check_disk_space

step "Leftover Wine processes"
kill_wine "$PREFIX"
ok "Stopped."

step "System packages"
if has_cmd box64; then
    ok "box64 is installed: $(box64 --version 2>/dev/null | head -n1)"
else
    warn "box64 is NOT installed (removed by a system update)."
    [ -x "$BOX64_BACKUP" ] && info "The backup copy exists, so the game still starts in the meantime."
fi
state=0
ensure_system_packages || state=$?
if [ "$state" -eq 2 ]; then
    warn "Packages reinstalled - a REBOOT is required to activate them."
    info "After rebooting, start the game as usual."
    if confirm "Reboot now?"; then systemctl reboot; fi
    exit 0
fi
backup_box64

banner "REPAIR FINISHED"
