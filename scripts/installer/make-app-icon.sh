#!/bin/zsh
# Regenerates every macOS size of the app icon from icon.swift into the asset catalog.
# Usage: scripts/installer/make-app-icon.sh
set -euo pipefail

SCRIPT_DIR=${0:A:h}
REPO_ROOT=${SCRIPT_DIR:h:h}
ICONSET="$REPO_ROOT/BlueToothPins/Assets.xcassets/AppIcon.appiconset"
WORK=$(mktemp -d -t btp-icon)
trap 'rm -rf "$WORK"' EXIT

swift "$SCRIPT_DIR/icon.swift" "$WORK/icon-1024.png"
mkdir -p "$ICONSET"
for s in 16 32 128 256 512; do
    sips -z $s $s "$WORK/icon-1024.png" --out "$ICONSET/icon_${s}x${s}.png" >/dev/null
    sips -z $((s * 2)) $((s * 2)) "$WORK/icon-1024.png" --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null
done
echo "Updated $ICONSET"
