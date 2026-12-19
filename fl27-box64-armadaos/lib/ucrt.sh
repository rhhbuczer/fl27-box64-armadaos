#!/bin/bash
# =====================================================================
#  Online desync fix ("vcrun2019_ge"): Microsoft's ucrtbase.dll +
#  api-ms-win-crt-*.dll in the prefix, preferred over Wine's own.
#  Wine's ucrtbase gives slightly different math results than Microsoft's;
#  in online matches (both machines simulate the match) players then start
#  running diagonally on their own and the connection drops.
#  Sources: github.com/GloriousEggroll/protonfixes (verbs/vcrun2019_ge.verb),
#           github.com/ValveSoftware/Proton/issues/3227
#  Sourced - do not run directly.
# =====================================================================

# ucrt_fix_status - prints "applied" or "missing"
ucrt_fix_status() {
    local n
    n=$(grep -ciE '^"(ucrtbase|api-ms-win-crt-[a-z0-9-]+)"="native,builtin"' "$PREFIX/user.reg" 2>/dev/null || true)
    if [ "${n:-0}" -ge 16 ] && [ -f "$PREFIX/drive_c/windows/system32/api-ms-win-crt-math-l1-1-0.dll" ]; then
        echo applied
    else
        echo missing
    fi
}

apply_ucrtbase_fix() {
    step "Desync fix: Microsoft ucrtbase.dll (vcrun2019_ge)"
    require_base
    require_box64
    has_cmd cabextract || die "cabextract missing. Run ./repair_box64.sh (installs it) and reboot."
    quiet_box64
    kill_wine "$PREFIX"

    local work="$CACHE_DIR/vcrun2019_ge"
    local exe="$work/VC_redist.x64.exe"
    mkdir -p "$work"
    if [ ! -s "$exe" ]; then
        download "$VCRUN2019_GE_URL" "$exe" 5000000 || die "Download of VC_redist.x64.exe failed."
    fi
    [ "$(head -c2 "$exe")" = "MZ" ] || { rm -f "$exe"; die "Downloaded file is not a Windows program. Run again."; }
    ok "VC_redist.x64.exe ready ($(du -h "$exe" | cut -f1))"

    info "Extracting (installer -> a10 / a11 cabinets)..."
    rm -rf "$work/x64"; mkdir -p "$work/x64"
    cabextract -q -d "$work/x64" "$exe"         >/dev/null 2>&1 || true
    cabextract -q -d "$work/x64" "$work/x64/a10" >/dev/null 2>&1 || true
    cabextract -q -d "$work/x64" "$work/x64/a11" >/dev/null 2>&1 || true
    [ -f "$work/x64/ucrtbase.dll" ] || die "ucrtbase.dll not found after extraction."
    ok "Extracted."

    local sys32="$PREFIX/drive_c/windows/system32"
    [ -d "$sys32" ] || die "Prefix system32 folder not found: $sys32"

    # Copy DLLs (renaming api_ms_win_crt_x.dll -> api-ms-win-crt-x.dll) and
    # build a .reg file with "native,builtin" overrides for all of them.
    local reg="$work/overrides.reg" n=0 f name
    {
        echo "REGEDIT4"
        echo
        echo "[HKEY_CURRENT_USER\\Software\\Wine\\DllOverrides]"
        echo "\"ucrtbase\"=\"native,builtin\""
    } > "$reg"
    cp -f "$work/x64/ucrtbase.dll" "$sys32/ucrtbase.dll"; n=1
    for f in "$work"/x64/api_ms_win_crt_*.dll; do
        [ -f "$f" ] || continue
        name="$(basename "$f" .dll | tr '_' '-')"
        cp -f "$f" "$sys32/$name.dll"
        echo "\"$name\"=\"native,builtin\"" >> "$reg"
        n=$((n+1))
    done
    ok "$n DLL files copied to the prefix."

    info "Writing DLL overrides to the Wine registry..."
    "$WINE_BOX64" regedit /S "$reg" >/dev/null 2>&1 || true
    "$WINESERVER_BOX64" -w >/dev/null 2>&1 || true

    local count
    count=$(grep -ciE '^"(ucrtbase|api-ms-win-crt-[a-z0-9-]+)"="native,builtin"' "$PREFIX/user.reg" || true)
    if [ "$count" -lt "$n" ]; then
        # Fallback: add the overrides one by one with reg.exe (slower).
        warn "regedit import incomplete ($count/$n) - adding overrides one by one (about a minute)..."
        local line dll
        while IFS= read -r line; do
            dll="$(echo "$line" | sed -n 's/^"\([^"]*\)"=.*/\1/p')"
            [ -n "$dll" ] || continue
            "$WINE_BOX64" reg add 'HKCU\Software\Wine\DllOverrides' /v "$dll" /d native,builtin /f >/dev/null 2>&1 || true
        done < "$reg"
        "$WINESERVER_BOX64" -w >/dev/null 2>&1 || true
        count=$(grep -ciE '^"(ucrtbase|api-ms-win-crt-[a-z0-9-]+)"="native,builtin"' "$PREFIX/user.reg" || true)
    fi
    if [ "$count" -ge "$n" ]; then
        ok "$count overrides active (ucrtbase + api-ms-win-crt-*)."
    else
        die "Only $count of $n overrides found in user.reg - try running the script again."
    fi
}
