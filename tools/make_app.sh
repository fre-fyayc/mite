#!/bin/bash
# Builds the release binary and assembles a signed "Mite Menu.app" at the given path.
# Usage: tools/make_app.sh "dist/Mite Menu.app"
# install.sh and tools/release.sh both use it, so the installed app and the download are the same build.
set -euo pipefail
cd "$(dirname "$0")/.."

APP="${1:?usage: tools/make_app.sh <path to Mite Menu.app>}"
VERSION="$(tr -d '[:space:]' < VERSION)"

swift build -c release --arch arm64
BIN="$(swift build -c release --arch arm64 --show-bin-path)"

# The icon: Icon/AppIcon.icon -> Resources/Assets.car + AppIcon.icns, rebuilt when it changed.
# The compiled files are in git, so this step needs Xcode only after the icon changes.
CAR="Resources/Assets.car"
if [[ ! -f "$CAR" || -n "$(find Icon/AppIcon.icon -newer "$CAR" | head -1)" ]]; then
  tools/make_icon.sh
fi

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN/MiteMenu" "$APP/Contents/MacOS/Mite Menu"
cp -X "$CAR" Resources/AppIcon.icns "$APP/Contents/Resources/"
cat > "$APP/Contents/Info.plist" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key>
  <string>Mite Menu</string>
  <key>CFBundleIdentifier</key>
  <string>de.mite.menu</string>
  <key>CFBundleName</key>
  <string>Mite Menu</string>
  <key>CFBundleShortVersionString</key>
  <string>${VERSION}</string>
  <key>CFBundleVersion</key>
  <string>${VERSION}</string>
  <key>CFBundleIconFile</key>
  <string>AppIcon</string>
  <key>CFBundleIconName</key>
  <string>AppIcon</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>LSMinimumSystemVersion</key>
  <string>14.0</string>
  <key>LSUIElement</key>
  <true/>
</dict>
</plist>
EOF
# Ad-hoc signature: enough to run on this Mac. A downloaded copy still needs one approval (see README).
codesign --force -s - "$APP"
echo "built $APP ($VERSION)"
