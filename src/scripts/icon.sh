#!/usr/bin/env bash
#
# icon.sh - Generate app icons from a custom PNG/ICO source (optional)
#
# If ICON_PATH is set in .env (local file path or URL), generates
# appicon.ico + appicon_16/32/75/128.png from it. Otherwise this is a no-op
# and package.sh falls back to the template's placeholder icons.
#
# Usage: bash scripts/icon.sh
#
set -euo pipefail

SCRIPTS_DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck disable=SC1091
source "$SCRIPTS_DIR/config.sh"

if [ -z "$ICON_PATH" ]; then
    echo "==> No ICON_PATH set, using default template icons"
    exit 0
fi

if ! command -v convert &>/dev/null; then
    echo "WARNING: ImageMagick ('convert') not found, cannot generate custom icons." >&2
    echo "  Install it with: sudo apt-get install -y imagemagick (or dnf/pacman/apk equivalent)" >&2
    echo "  Falling back to default template icons." >&2
    exit 0
fi

# ── Resolve source (URL or local path) ────────────────────────────────────
case "$ICON_PATH" in
    http://*|https://*)
        ext="${ICON_PATH##*.}"
        ICON_SOURCE="$RESOURCES/icon_source.${ext}"
        echo "==> Downloading icon from: $ICON_PATH"
        curl -L -o "$ICON_SOURCE" "$ICON_PATH"
        ;;
    *)
        if [ ! -f "$ICON_PATH" ]; then
            echo "ERROR: ICON_PATH file not found: $ICON_PATH" >&2
            exit 1
        fi
        ICON_SOURCE="$ICON_PATH"
        ;;
esac

echo "==> Generating app icons from: $ICON_SOURCE"
rm -rf "$ICON_GENERATED_DIR"
mkdir -p "$ICON_GENERATED_DIR"

# .ico sources can embed multiple resolutions (e.g. 16..256px) as separate
# frames. Feeding all frames to `convert` splits each output into one file
# per frame (appicon_16-0.png, appicon_16-1.png, ...) instead of one. Pick a
# single frame to resize from — by convention ICO frames are ordered
# smallest-first, so the last frame is the largest/best quality available.
FRAME_COUNT=$(identify "$ICON_SOURCE" 2>/dev/null | wc -l)
if [ "$FRAME_COUNT" -gt 1 ]; then
    ICON_FRAME="${ICON_SOURCE}[$((FRAME_COUNT - 1))]"
else
    ICON_FRAME="$ICON_SOURCE"
fi

for size in 16 32 75 128; do
    convert "$ICON_FRAME" -background none -resize "${size}x${size}^" \
        -gravity center -extent "${size}x${size}" \
        "$ICON_GENERATED_DIR/appicon_${size}.png"
done

# Build appicon.ico by resizing the single best frame to each target size and
# combining them, rather than using `-define icon:auto-resize` on the
# (possibly multi-frame) source directly: on multi-frame ICO sources that
# define produces corrupt/oversized frames for some sizes (observed: a
# "16x16" frame weighing 160KB, and ImageMagick timing out reading it back),
# which is what caused the blurry/broken icon.
ICO_TMP_DIR="$ICON_GENERATED_DIR/.ico_frames"
mkdir -p "$ICO_TMP_DIR"
for size in 16 32 48 64 128 256; do
    convert "$ICON_FRAME" -background none -resize "${size}x${size}^" \
        -gravity center -extent "${size}x${size}" \
        "$ICO_TMP_DIR/${size}.png"
done
convert "$ICO_TMP_DIR/16.png" "$ICO_TMP_DIR/32.png" "$ICO_TMP_DIR/48.png" \
    "$ICO_TMP_DIR/64.png" "$ICO_TMP_DIR/128.png" "$ICO_TMP_DIR/256.png" \
    "$ICON_GENERATED_DIR/appicon.ico"
rm -rf "$ICO_TMP_DIR"

echo "==> Icons generated in: $ICON_GENERATED_DIR"
