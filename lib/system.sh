#!/bin/bash
# =====================================================================
#  System package helpers (rpm-ostree), used by 1_environment.sh and
#  repair_box64.sh. Sourced - do not run directly.
# =====================================================================

# Layer packages onto the immutable ArmadaOS image with rpm-ostree.
# Handles the two problems we hit in practice:
#   * a half-downloaded repo cache ("repodata ... was not complete")
#     -> fixed with "rpm-ostree cleanup -m"
#   * a broken third-party repo (e.g. "terra") that still fails
#     -> retried once with that repo temporarily disabled
#   layer_packages box64 cabextract
layer_packages() {
    has_cmd rpm-ostree || die "rpm-ostree not found - this kit expects ArmadaOS (Fedora Atomic based)."

    info "Installing system packages: $*"
    info "You may be asked for your password (\"[sudo] password for $USER:\" or a window)."
    info "Typing is invisible - type it and press Enter. Default ArmadaOS password: armada"
    if rpm-ostree install --idempotent --allow-inactive "$@"; then
        return 0
    fi

    warn "rpm-ostree failed. Clearing the package metadata cache and retrying..."
    sudo rpm-ostree cleanup -m || true
    if rpm-ostree install --idempotent --allow-inactive "$@"; then
        return 0
    fi

    # Last resort: disable the "terra" repo for one attempt.
    local repo
    for repo in /etc/yum.repos.d/terra*.repo; do
        [ -f "$repo" ] || continue
        warn "Retrying with repository $(basename "$repo") temporarily disabled..."
        sudo cp "$repo" "$repo.fl27-backup"
        sudo sed -i 's/^enabled=1/enabled=0/' "$repo"
        local rc=0
        rpm-ostree install --idempotent --allow-inactive "$@" || rc=$?
        sudo mv -f "$repo.fl27-backup" "$repo"
        [ "$rc" -eq 0 ] && return 0
    done
    return 1
}

# After layering, packages normally appear only after a reboot. Try to apply
# them to the running system right away ("apply-live"), so the installation
# can continue without rebooting. Returns 0 if box64 is now usable.
try_apply_live() {
    has_cmd box64 && return 0
    info "Trying to activate the new packages without a reboot (rpm-ostree apply-live)..."
    if sudo rpm-ostree apply-live >/dev/null 2>&1; then
        hash -r
        has_cmd box64 && { ok "Packages are active now - no reboot needed yet."; return 0; }
    fi
    return 1
}

# Make sure box64 (+ cabextract, needed by winetricks) are installed.
# Returns: 0 = ready, 2 = installed but a reboot is required first.
ensure_system_packages() {
    local missing=()
    has_cmd box64      || missing+=(box64)
    has_cmd cabextract || missing+=(cabextract)

    if [ "${#missing[@]}" -eq 0 ]; then
        ok "box64 and cabextract are installed."
        return 0
    fi

    warn "Missing system packages: ${missing[*]}"
    layer_packages box64 cabextract \
        || die "Could not install system packages. Copy the error above and check your internet connection."
    ok "Packages staged for installation."

    try_apply_live && has_cmd cabextract && return 0
    return 2
}
