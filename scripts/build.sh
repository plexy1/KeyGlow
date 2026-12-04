#!/bin/zsh
# Builds build/KeyGlow.app (universal: Apple Silicon + Intel), ad-hoc signed.
set -euo pipefail
cd "${0:A:h}/.."

VERSION=${VERSION:-$(cat VERSION)}
APP=build/KeyGlow.app
mkdir -p build
rm -rf $APP
mkdir -p $APP/Contents/MacOS $APP/Contents/Resources

# App icon
clang -fobjc-arc -framework Cocoa scripts/make-icon.m -o build/make-icon
build/make-icon build/icon-1024.png
ICONSET=build/KeyGlow.iconset
rm -rf $ICONSET && mkdir -p $ICONSET
for s in 16 32 128 256 512; do
  sips -z $s $s build/icon-1024.png --out $ICONSET/icon_${s}x${s}.png >/dev/null
  sips -z $((s*2)) $((s*2)) build/icon-1024.png --out $ICONSET/icon_${s}x${s}@2x.png >/dev/null
done
iconutil -c icns $ICONSET -o $APP/Contents/Resources/KeyGlow.icns

# Binary
clang -fobjc-arc -O2 -Wall -mmacosx-version-min=13.0 -arch arm64 -arch x86_64 \
  -framework Cocoa -framework ServiceManagement \
  src/main.m -o $APP/Contents/MacOS/KeyGlow

cat > $APP/Contents/Info.plist <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>KeyGlow</string>
  <key>CFBundleDisplayName</key><string>KeyGlow</string>
  <key>CFBundleIdentifier</key><string>io.github.plexy1.keyglow</string>
  <key>CFBundleExecutable</key><string>KeyGlow</string>
  <key>CFBundleIconFile</key><string>KeyGlow</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
  <key>LSUIElement</key><true/>
  <key>NSHumanReadableCopyright</key><string>Keeps your keyboard backlight at its dimmest lit level.</string>
</dict></plist>
PLIST

codesign --force --sign - $APP
echo "Built $PWD/$APP ($VERSION)"
