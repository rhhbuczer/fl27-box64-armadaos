#!/bin/bash
# =====================================================================
#  Pinned, tested versions and fixed values. Not user settings.
# =====================================================================

WINE_VERSION="9.20"
WINE_FLAVOR="staging-amd64-wow64"
WINE_URL="https://github.com/Kron4ek/Wine-Builds/releases/download/${WINE_VERSION}/wine-${WINE_VERSION}-${WINE_FLAVOR}.tar.xz"
WINE_SHA256="95905f4718d76e2dc07835384d2f54f062c192b7a0fd4fe4f1f4972173c52e4f"

# x86_64 runtime libraries Box64 needs to start Wine (libgcc_s, libstdc++)
X64LIB_URL="https://github.com/ptitSeb/box64/raw/main/x64lib"

WINETRICKS_URL="https://raw.githubusercontent.com/Winetricks/winetricks/master/src/winetricks"

# VC++ 2015-2019 x64 redistributable (April 2021): the last build that still
# ships Microsoft's ucrtbase.dll (same file as the "vcrun2019_ge" verb).
VCRUN2019_GE_URL="https://web.archive.org/web/20210414165612/https://download.visualstudio.microsoft.com/download/pr/85d47aa9-69ae-4162-8300-e6b7e4bf3cf3/52B196BBE9016488C735E7B41805B651261FFA5D7AA86EB6A1D0095BE83687B2/VC_redist.x64.exe"
