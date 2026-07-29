#!/usr/bin/env bash
#
# package.sh - Assemble Ring Racers Portable package
#
# Usage: bash src/scripts/package.sh
#
set -euo pipefail

SCRIPTS_DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck disable=SC1091
source "$SCRIPTS_DIR/config.sh"

# ── Derive version from GAME_VERSION (no in-game metadata file to read) ──
GAME_DISPLAY_VERSION="${GAME_VERSION#v}"
# Pad to 4 numeric parts for PA.c's PackageVersion requirement (e.g. 2.4 -> 2.4.0.0)
IFS='.' read -ra _ver_parts <<< "$GAME_DISPLAY_VERSION"
while [ "${#_ver_parts[@]}" -lt 4 ]; do _ver_parts+=(0); done
package_version="${_ver_parts[0]}.${_ver_parts[1]}.${_ver_parts[2]}.${_ver_parts[3]}"

# ── Clean ────────────────────────────────────────────────────────────────
echo "==> Cleaning previous build..."
rm -rf "$BUILD"
mkdir -p "$BUILD"

# ── Launcher executable ─────────────────────────────────────────────────
echo "==> Copying launcher executable..."
cp "$TEMPLATE/AppNamePortable.exe" "$BUILD/RingRacersPortable.exe"

# ── Game files (excluding dev tools) ──────────────────────────────────────
echo "==> Copying game files (excluding kartmaker/ and HVRBuilder)..."
mkdir -p "$BUILD/App/RingRacers"
rsync -a --exclude='kartmaker' --exclude='HVRBuilder*' "$GAME/" "$BUILD/App/RingRacers/"

# ── AppInfo configs ──────────────────────────────────────────────────────
echo "==> Copying AppInfo configs..."
mkdir -p "$BUILD/App/AppInfo/Launcher"
cp "$SRC/App/AppInfo/appinfo.ini"                     "$BUILD/App/AppInfo/appinfo.ini"
cp "$SRC/App/AppInfo/installer.ini"                   "$BUILD/App/AppInfo/installer.ini"
cp "$SRC/App/AppInfo/Launcher/RingRacersPortable.ini" "$BUILD/App/AppInfo/Launcher/RingRacersPortable.ini"

# Patch version from GAME_VERSION
sed -i "s/^PackageVersion=.*/PackageVersion=${package_version}/" "$BUILD/App/AppInfo/appinfo.ini"
sed -i "s/^DisplayVersion=.*/DisplayVersion=${GAME_DISPLAY_VERSION}/" "$BUILD/App/AppInfo/appinfo.ini"

# ── Icons (custom via ICON_PATH, falling back to template placeholders) ──
if [ -f "$ICON_GENERATED_DIR/appicon.ico" ]; then
    echo "==> Copying generated icons..."
    ICON_SRC_DIR="$ICON_GENERATED_DIR"
else
    echo "==> Copying template placeholder icons..."
    ICON_SRC_DIR="$TEMPLATE/App/AppInfo"
fi
cp "$ICON_SRC_DIR/appicon.ico"     "$BUILD/App/AppInfo/appicon.ico"
cp "$ICON_SRC_DIR/appicon_16.png"  "$BUILD/App/AppInfo/appicon_16.png"
cp "$ICON_SRC_DIR/appicon_32.png"  "$BUILD/App/AppInfo/appicon_32.png"
cp "$ICON_SRC_DIR/appicon_75.png"  "$BUILD/App/AppInfo/appicon_75.png"
cp "$ICON_SRC_DIR/appicon_128.png" "$BUILD/App/AppInfo/appicon_128.png"

# ── Template Readme ──────────────────────────────────────────────────────
cp "$TEMPLATE/App/Readme.txt" "$BUILD/App/Readme.txt"

# ── DefaultData skeleton ─────────────────────────────────────────────────
mkdir -p "$BUILD/App/DefaultData"

# ── Help page ────────────────────────────────────────────────────────────
cp "$SRC/help.html" "$BUILD/help.html"

# ── Other/ assets ────────────────────────────────────────────────────────
echo "==> Copying Other/ assets..."
mkdir -p "$BUILD/Other/Help/Images"
mkdir -p "$BUILD/Other/Source"
cp "$TEMPLATE/Other/Help/Images/Donation_Button.png"        "$BUILD/Other/Help/Images/"
cp "$TEMPLATE/Other/Help/Images/Favicon.ico"                "$BUILD/Other/Help/Images/"
cp "$TEMPLATE/Other/Help/Images/Help_Background_Footer.png" "$BUILD/Other/Help/Images/"
cp "$TEMPLATE/Other/Help/Images/Help_Background_Header.png" "$BUILD/Other/Help/Images/"
cp "$TEMPLATE/Other/Help/Images/Help_Logo_Top.png"          "$BUILD/Other/Help/Images/"
cp "$SRC/Other/Source/RingRacersPortable.ini" "$BUILD/Other/Source/RingRacersPortable.ini"
cp "$TEMPLATE/Other/Source/LauncherLicense.txt" "$BUILD/Other/Source/LauncherLicense.txt"
cp "$SRC/Other/Source/Readme.txt" "$BUILD/Other/Source/Readme.txt"

# ── Data directory ───────────────────────────────────────────────────────
# Kept empty for PortableApps.com Format convention. Unlike Sonic 3 A.I.R.,
# Ring Racers needs no ROM and already writes its saves/config
# (ringdata.dat, ringprofiles.prf, ringconfig.cfg) next to its own exe
# inside App/RingRacers/ — no launcher [FilesMove]/[DirectoriesMove] needed.
mkdir -p "$BUILD/Data"

# ── Summary ──────────────────────────────────────────────────────────────
echo ""
echo "========================================="
echo "  Build complete!"
echo "========================================="
echo ""
echo "Output: $BUILD"
echo ""

echo "Versions:"
echo "  Ring Racers        : $GAME_DISPLAY_VERSION (release: $GAME_VERSION)"
echo "  PA.c Template      : $TEMPLATE_VERSION"
built_pkg_ver=$(grep '^PackageVersion=' "$BUILD/App/AppInfo/appinfo.ini" | cut -d= -f2)
built_dis_ver=$(grep '^DisplayVersion=' "$BUILD/App/AppInfo/appinfo.ini" | cut -d= -f2)
echo "  Package (appinfo)  : $built_dis_ver (PackageVersion=$built_pkg_ver)"
echo ""

total_size=$(du -sh "$BUILD" | cut -f1)
echo "Total size: $total_size"
