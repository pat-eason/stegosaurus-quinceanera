#!/bin/zsh
# Makes a Mac app that opens with a double-click, from the Godot that is installed here.
# It needs no export templates, but it's only for trying the game on this Mac. A real
# release still goes through the macOS export preset. It fills the screen and keeps its
# own saves, in ~/Library/Application Support/Stegosaurus Playtest.
set -e
cd "${0:h}/.."
app="build/macos/Stegosaurus Quinceañera.app"
from="$(readlink -f "$(which godot)")"; from="${from%/Contents/MacOS/*}"
mkdir -p build/macos
godot --headless --path . --export-pack "macOS playtest" build/macos/game.pck > build/macos/pack.log 2>&1
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$from/Contents/MacOS/Godot" "$app/Contents/MacOS/Stegosaurus"
[ -d "$from/Contents/Frameworks" ] && cp -R "$from/Contents/Frameworks" "$app/Contents/"
mv build/macos/game.pck "$app/Contents/Resources/Stegosaurus.pck"
cp platform/mac.icns "$app/Contents/Resources/icon.icns"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Stegosaurus Quinceañera</string>
<key>CFBundleDisplayName</key><string>Stegosaurus Quinceañera</string>
<key>CFBundleExecutable</key><string>Stegosaurus</string>
<key>CFBundleIdentifier</key><string>com.example.stegosaurusquinceanera.playtest</string>
<key>CFBundleIconFile</key><string>icon.icns</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.1.0</string>
<key>CFBundleVersion</key><string>1</string>
<key>NSHighResolutionCapable</key><true/>
<key>NSPrincipalClass</key><string>NSApplication</string>
<key>LSMinimumSystemVersion</key><string>11.0</string>
<key>GCSupportsControllerUserInteraction</key><true/>
<key>LSApplicationCategoryType</key><string>public.app-category.games</string>
</dict></plist>
PLIST
codesign --force --deep -s - "$app"
echo "Ready: $app"
