#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
app="builds/Moosterpiece.app"
mkdir -p "$app/Contents/MacOS"
touch builds/.gdignore
cat > "$app/Contents/Info.plist" <<'XML'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Moosterpiece</string>
<key>CFBundleIdentifier</key><string>local.moosterpiece.farm</string>
<key>CFBundleName</key><string>Moosterpiece</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
XML
clang -O2 tools/launch.c -o "$app/Contents/MacOS/Moosterpiece"
codesign --force -s - "$app"
codesign --verify "$app"
