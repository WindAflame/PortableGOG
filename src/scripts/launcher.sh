#!/usr/bin/env bash
#
# launcher.sh - Locate (or download) the PortableApps.com Launcher Generator
#               and print manual instructions to embed the custom icon into
#               the launcher exe itself.
#
# Only runs when ICON_PATH is set — otherwise the plain template launcher
# exe (copied by package.sh) is used as-is.
#
# The Generator has no silent/CLI mode (it's a Windows wizard), so this
# script can't drive it — it just finds/downloads the tool and tells you
# what to do with it.
#
# Requires the PortableApps.com Launcher Generator tool (Windows-only exe).
# Detection order:
#   1. PA_LAUNCHER_PATH in .env  (explicit path, highest priority)
#   2. Common Windows installation paths (auto-detect)
#   3. resources/PortableApps.comLauncher/ (local cache from a previous download)
#   4. Download from PortableApps.com + extract with 7-Zip (fallback)
#
# Usage: bash src/scripts/launcher.sh
#
set -euo pipefail

SCRIPTS_DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck disable=SC1091
source "$SCRIPTS_DIR/config.sh"

if [ -z "$ICON_PATH" ]; then
    echo "==> No ICON_PATH set, keeping the template launcher exe as-is"
    exit 0
fi

# ── OS check ─────────────────────────────────────────────────────────────────
_is_windows() {
    case "$OSTYPE" in
        msys*|cygwin*) return 0 ;;
        linux*)
            # WSL: Windows interop lets us run .exe directly
            grep -qi microsoft /proc/version 2>/dev/null && return 0
            ;;
    esac
    return 1
}

if ! _is_windows; then
    echo "WARNING: launcher.sh requires Windows (Git Bash, MSYS2, or WSL)." >&2
    echo "  Skipping launcher recompilation — the exe's file icon won't be updated." >&2
    exit 0
fi

# ── Build check ───────────────────────────────────────────────────────────────
if [ ! -d "$BUILD" ]; then
    echo "ERROR: Build output not found at $BUILD" >&2
    echo "       Run package.sh before launcher.sh." >&2
    exit 1
fi

# ── Path helpers ─────────────────────────────────────────────────────────────

# Convert a Windows path (C:\...) to the native shell path (/mnt/c/... or /c/...)
_to_native_path() {
    local p="$1"
    [[ "$p" =~ ^[A-Za-z]:[/\\] ]] || { echo "$p"; return; }
    if command -v wslpath &>/dev/null; then
        wslpath -u "$p"
    elif command -v cygpath &>/dev/null; then
        cygpath -u "$p"
    else
        local drive rest
        drive="${p:0:1}"
        rest="${p:2}"
        rest="${rest//\\//}"
        echo "/mnt/${drive,,}${rest}"
    fi
}

_to_win_path() {
    if command -v cygpath &>/dev/null; then
        cygpath -w "$1"
    elif command -v wslpath &>/dev/null; then
        wslpath -w "$1"
    else
        echo "$1"
    fi
}

# ── Locate PortableApps.comLauncherGenerator.exe ──────────────────────────────
_find_tool() {
    if [ -n "$PA_LAUNCHER_PATH" ]; then
        local native
        native="$(_to_native_path "$PA_LAUNCHER_PATH")"
        if [ -f "$native" ]; then
            echo "$native"
            return 0
        fi
        echo "WARNING: PA_LAUNCHER_PATH is set but file not found: $PA_LAUNCHER_PATH" >&2
    fi

    local win_home="/mnt/c/Users/$USER"
    if [ -n "${USERPROFILE:-}" ]; then
        win_home="$(_to_native_path "$USERPROFILE")"
    fi

    local common_paths=(
        "$win_home/AppData/Local/PortableApps.com/PortableApps.comLauncher/PortableApps.comLauncherGenerator.exe"
        "/mnt/c/PortableApps/PortableApps.comLauncher/PortableApps.comLauncherGenerator.exe"
        "/mnt/d/PortableApps/PortableApps.comLauncher/PortableApps.comLauncherGenerator.exe"
        "/mnt/c/Program Files/PortableApps.com/PortableApps.comLauncher/PortableApps.comLauncherGenerator.exe"
        "/mnt/c/Program Files (x86)/PortableApps.com/PortableApps.comLauncher/PortableApps.comLauncherGenerator.exe"
        "/c/PortableApps/PortableApps.comLauncher/PortableApps.comLauncherGenerator.exe"
        "/c/Program Files/PortableApps.com/PortableApps.comLauncher/PortableApps.comLauncherGenerator.exe"
        "/c/Program Files (x86)/PortableApps.com/PortableApps.comLauncher/PortableApps.comLauncherGenerator.exe"
    )
    for p in "${common_paths[@]}"; do
        if [ -f "$p" ]; then
            echo "$p"
            return 0
        fi
    done

    if [ -f "$PA_LAUNCHER_CACHE_EXE" ]; then
        echo "$PA_LAUNCHER_CACHE_EXE"
        return 0
    fi

    return 1
}

# ── Download + extract fallback ───────────────────────────────────────────────
_download_tool() {
    local seven_z=""
    for candidate in 7z 7za "/c/Program Files/7-Zip/7z.exe" "/c/Program Files (x86)/7-Zip/7z.exe"; do
        if command -v "$candidate" &>/dev/null || [ -f "$candidate" ]; then
            seven_z="$candidate"
            break
        fi
    done

    if [ -z "$seven_z" ]; then
        echo "ERROR: 7-Zip not found. Cannot extract the PortableApps.com Launcher Generator." >&2
        echo "  Either:" >&2
        echo "    - On WSL: sudo apt-get install p7zip-full" >&2
        echo "    - On Windows: install 7-Zip from https://7-zip.org and add it to PATH" >&2
        echo "    - Or set PA_LAUNCHER_PATH in .env to point to an existing PortableApps.comLauncherGenerator.exe" >&2
        exit 1
    fi

    if [ ! -f "$PA_LAUNCHER_PAF" ]; then
        echo "==> Downloading PortableApps.com Launcher ${PA_LAUNCHER_VERSION}..." >&2
        curl -L -o "$PA_LAUNCHER_PAF" "$PA_LAUNCHER_URL"
    fi

    echo "==> Extracting PortableApps.com Launcher Generator..." >&2
    mkdir -p "$PA_LAUNCHER_CACHE_DIR"
    "$seven_z" x "$PA_LAUNCHER_PAF" -o"$PA_LAUNCHER_CACHE_DIR" -y -bso0 -bsp0

    local found
    found=$(find "$PA_LAUNCHER_CACHE_DIR" -iname "PortableApps.comLauncherGenerator.exe" | head -1)
    if [ -z "$found" ]; then
        echo "ERROR: PortableApps.comLauncherGenerator.exe not found after extraction." >&2
        echo "  The downloaded archive may have a different structure for version ${PA_LAUNCHER_VERSION}." >&2
        echo "  Try setting PA_LAUNCHER_PATH manually in .env." >&2
        exit 1
    fi

    if [ "$found" != "$PA_LAUNCHER_CACHE_EXE" ]; then
        mv "$found" "$PA_LAUNCHER_CACHE_EXE"
    fi

    echo "$PA_LAUNCHER_CACHE_EXE"
}

# ── Resolve the tool ──────────────────────────────────────────────────────────
GEN_EXE=""
if GEN_EXE="$(_find_tool)"; then
    echo "==> Launcher Generator: $GEN_EXE"
else
    echo "==> PortableApps.com Launcher Generator not found locally — downloading..."
    GEN_EXE="$(_download_tool)"
    echo "==> Launcher Generator: $GEN_EXE"
fi

# ── Manual step ────────────────────────────────────────────────────────────
# The Generator is a Windows wizard (no silent/CLI mode) — it can't be driven
# from this script. It reads App/AppInfo/Launcher/*.ini + App/AppInfo/appicon.ico
# from the app directory and (re)compiles the launcher exe, embedding the icon
# as the exe's own file icon (what Explorer shows). Without this manual step,
# RingRacersPortable.exe keeps the template's plain icon even with ICON_PATH set —
# only App/AppInfo/appicon* (help page, PA.c Platform listing, .paf.exe) get
# the custom icon automatically.
GEN_EXE_WIN="$(_to_win_path "$GEN_EXE")"
BUILD_WIN="$(_to_win_path "$BUILD")"
echo ""
echo "==> MANUAL STEP required to embed the icon in RingRacersPortable.exe:"
echo "      Drag this folder:"
echo "        $BUILD_WIN"
echo "      onto this exe:"
echo "        $GEN_EXE_WIN"
echo "      and follow the wizard, then re-run 'bash src/scripts/zip.sh' / 'paf.sh' if needed."
echo ""
