#!/usr/bin/env bash
#
# fetch.sh - Download and prepare all dependencies
#
# Usage: bash scripts/fetch.sh
#
set -euo pipefail

SCRIPTS_DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck disable=SC1091
source "$SCRIPTS_DIR/config.sh"

mkdir -p "$RESOURCES"

# ── PortableApps.com template ────────────────────────────────────────────
if [ ! -d "$TEMPLATE" ]; then
    if [ ! -f "$TEMPLATE_ZIP" ]; then
        echo "==> Downloading PortableApps.com Application Template ${TEMPLATE_VERSION}..."
        curl -L -o "$TEMPLATE_ZIP" "$TEMPLATE_URL"
    fi
    echo "==> Extracting template..."
    mkdir -p "$TEMPLATE_DIR"
    unzip -qo "$TEMPLATE_ZIP" -d "$TEMPLATE_DIR"
else
    echo "==> Template already present"
fi

# ── Ring Racers ──────────────────────────────────────────────────────────
if [ ! -d "$GAME" ]; then
    if [ ! -f "$GAME_INSTALLER" ]; then
        echo "==> Downloading Ring Racers (${GAME_VERSION})..."
        curl -L -o "$GAME_INSTALLER" "$GAME_URL"
    fi
    # The installer is a self-extracting WinRAR (RAR5) archive, not a ZIP.
    # `unzip`/`7z` mangle most of its files (large .pk3 entries come out as
    # 0-byte "Unsupported Method" — 7z's Linux build has incomplete RAR5
    # codec support). `unrar` reads it correctly.
    echo "==> Extracting Ring Racers (RAR5 self-extracting archive)..."
    mkdir -p "$GAME"
    unrar x -y "$GAME_INSTALLER" "$GAME/" >/dev/null
else
    echo "==> Game already present"
fi

# ── Validate ─────────────────────────────────────────────────────────────
for path in "$TEMPLATE" "$GAME" "$SRC"; do
    if [ ! -d "$path" ]; then
        echo "ERROR: Required directory not found: $path" >&2
        exit 1
    fi
done

if [ ! -f "$GAME/ringracers.exe" ]; then
    echo "ERROR: ringracers.exe not found in extracted game folder: $GAME" >&2
    exit 1
fi

echo "==> All prerequisites ready"
