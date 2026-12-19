#!/bin/bash
# =====================================================================
#  STEP 1 - Environment: Box64 + Wine
# =====================================================================
#  - checks the device (ARM64) and free disk space
#  - installs the system packages box64 + cabextract (rpm-ostree) if
#    missing (may need ONE reboot - then run this script again)
#  - downloads Wine 9.20 (x86_64, WOW64, SHA-256 checked), the x86_64
#    libraries Box64 needs, and winetricks
#  - creates the wrappers that force Wine to run through Box64, a private
#    backup copy of Box64, and the FL27 launchers
#
#  Safe to run again: everything already installed is skipped.
#  Usage:   ./1_environment.sh
# =====================================================================
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/lib/common.sh"
. "$HERE/lib/system.sh"
. "$HERE/lib/base.sh"
load_config

banner "FL27 (Box64) - STEP 1: ENVIRONMENT"

step "Checks"
check_arch
ok "ARM64 device"
mkdir -p "$INSTALL_DIR"
check_disk_space
info "Install folder: $INSTALL_DIR"

install_base

step "Launchers"
printf '#!/bin/sh\n# Football Life 27 (offline) - options: --direct --start --settings --switcher --online\nexec "$(dirname "$(readlink -f "$0")")/fl27-launcher.sh" "$@"\n' > "$LAUNCHER"
printf '#!/bin/sh\n# Football Life 27 - PESBUL online\nexec "$(dirname "$(readlink -f "$0")")/fl27-launcher.sh" --online "$@"\n' > "$LAUNCHER_ONLINE"
chmod +x "$LAUNCHER" "$LAUNCHER_ONLINE"
ok "$LAUNCHER"
ok "$LAUNCHER_ONLINE"

banner "ENVIRONMENT READY"
info "Next:  ./2_game.sh"
