#!/bin/zsh
# Makes a Mac app that opens with a double-click, from the Godot that is installed here.
# It needs no export templates, but it's only for trying the game on this Mac. A real
# release still goes through the macOS export preset. It fills the screen and keeps its
# own saves, in ~/Library/Application Support/Stegosaurus Playtest.
set -e
cd "${0:h}/.."
final="build/macos/Stegosaurus Quinceañera.app"
app="build/macos/next/Stegosaurus Quinceañera.app" # Made to one side: the old one stays until this one has started.
from="$(readlink -f "$(which godot)")"; from="${from%/Contents/MacOS/*}"
mkdir -p build/macos/next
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
"$app/Contents/MacOS/Stegosaurus" --headless --quit-after 120 -- --no-save > build/macos/start.log 2>&1
if grep -qE "SCRIPT ERROR|Parse Error|Cannot open|Can't load" build/macos/start.log; then
	echo "It didn't start properly, so the old app stays. See build/macos/start.log"; exit 1
fi
if pgrep -f "$final/Contents/MacOS" > /dev/null; then
	echo "The old app is open, so it stays. The new one is ready: $app"; exit 0
fi
rm -rf build/macos/old; mkdir -p build/macos/old
[ -d "$final" ] && mv "$final" build/macos/old/
mv "$app" "$final"
echo "Ready: $final. The one before it is in build/macos/old"
