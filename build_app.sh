#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="TrackpadMod"
BUILD_DIR="$PROJECT_DIR/build"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
CONTENTS="$APP_BUNDLE/Contents"
MACOS="$CONTENTS/MacOS"
RESOURCES="$CONTENTS/Resources"

echo "Building $APP_NAME (release)..."
cd "$PROJECT_DIR"
mkdir -p /tmp/swiftpm-cache /tmp/swiftpm-config /tmp/swiftpm-security
swift build -c release --disable-sandbox \
    --cache-path /tmp/swiftpm-cache \
    --config-path /tmp/swiftpm-config \
    --security-path /tmp/swiftpm-security \
    --scratch-path /tmp/trackpadmod-build

BIN_PATH="/tmp/trackpadmod-build/release/$APP_NAME"
if [[ ! -f "$BIN_PATH" ]]; then
    BIN_PATH="$(find /tmp/trackpadmod-build -type f -name "$APP_NAME" -path "*/Release/*" | head -n 1)"
fi
if [[ ! -f "$BIN_PATH" ]]; then
    echo "Error: compiled binary not found under /tmp/trackpadmod-build"
    exit 1
fi

rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS" "$RESOURCES"

cp "$BIN_PATH" "$MACOS/$APP_NAME"
chmod +x "$MACOS/$APP_NAME"
cp "$PROJECT_DIR/Resources/Info.plist" "$CONTENTS/Info.plist"

ICONSET_SRC="$PROJECT_DIR/AppIcon.xcassets/AppIcon.appiconset"
if [[ -d "$ICONSET_SRC" ]]; then
    SRC_IMG="$(ls -S "$ICONSET_SRC"/*.{jpg,jpeg,png} 2>/dev/null | head -n 1 || true)"
    if [[ -n "$SRC_IMG" ]]; then
        TMP_ICONSET="/tmp/TrackpadMod.iconset"
        rm -rf "$TMP_ICONSET"
        mkdir -p "$TMP_ICONSET"
        for size in 16 32 64 128 256 512 1024; do
            sips -s format png -z "$size" "$size" "$SRC_IMG" --out "$TMP_ICONSET/${size}.png" >/dev/null
        done
        python3 - "$TMP_ICONSET" "$RESOURCES/AppIcon.icns" << 'PYEOF'
import os, struct, sys
src_dir, out_path = sys.argv[1], sys.argv[2]
mapping = [
    (b"icp4", "16.png"),
    (b"icp5", "32.png"),
    (b"ic11", "32.png"),
    (b"ic12", "64.png"),
    (b"ic07", "128.png"),
    (b"ic08", "256.png"),
    (b"ic13", "256.png"),
    (b"ic09", "512.png"),
    (b"ic14", "512.png"),
    (b"ic10", "1024.png"),
]
chunks = bytearray()
for ostype, filename in mapping:
    with open(os.path.join(src_dir, filename), "rb") as f:
        data = f.read()
    chunks += struct.pack(">4sI", ostype, len(data) + 8) + data
with open(out_path, "wb") as f:
    f.write(struct.pack(">4sI", b"icns", len(chunks) + 8) + chunks)
PYEOF
        rm -rf "$TMP_ICONSET"
        echo "Embedded AppIcon.icns from $(basename "$SRC_IMG")"
    fi
fi

echo "Ad-hoc signing $APP_BUNDLE..."
codesign --force --deep --sign - "$APP_BUNDLE"

echo "Done! App bundle ready at: $APP_BUNDLE"
