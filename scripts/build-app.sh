#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

swift build -c release
binary_dir=$(swift build -c release --show-bin-path)
app="$PWD/dist/Focus Notch.app"
mkdir -p "$app/Contents/MacOS"
install -m 755 "$binary_dir/FocusNotch" "$app/Contents/MacOS/FocusNotch"

cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleIdentifier</key>
    <string>dev.oitan.focus-notch</string>
    <key>CFBundleExecutable</key>
    <string>FocusNotch</string>
    <key>CFBundleName</key>
    <string>Focus Notch</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
PLIST

codesign --force --sign - "$app"
printf '%s\n' "$app"
