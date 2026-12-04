#!/bin/zsh
# Packages build/KeyGlow.app into build/KeyGlow-<version>.dmg, a drag-to-Applications installer.
set -euo pipefail
cd "${0:A:h}/.."

VERSION=${VERSION:-$(cat VERSION)}
[[ -d build/KeyGlow.app ]] || scripts/build.sh
DMG=build/KeyGlow-$VERSION.dmg
STAGE=build/dmg
RW=build/KeyGlow-rw.dmg
VOL="KeyGlow"

rm -rf $STAGE $RW $DMG
mkdir -p $STAGE/.background
cp -R build/KeyGlow.app $STAGE/
ln -s /Applications $STAGE/Applications
clang -fobjc-arc -framework Cocoa scripts/make-dmg-background.m -o build/make-dmg-background
build/make-dmg-background $STAGE/.background/background.png

# Detach any leftover mount of the same name.
[[ -d /Volumes/$VOL ]] && hdiutil detach /Volumes/$VOL -force >/dev/null || true
hdiutil create -volname $VOL -srcfolder $STAGE -fs HFS+ -format UDRW -ov $RW >/dev/null
DEV=$(hdiutil attach -readwrite -noverify -noautoopen $RW | awk '/Apple_HFS/ {print $1}')

# Lay out the Finder window. Needs permission for Terminal/Claude to control Finder;
# without it the DMG still works, just with the default layout.
osascript <<OSA || echo "warning: Finder layout skipped"
tell application "Finder"
  tell disk "$VOL"
    open
    set current view of container window to icon view
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    set the bounds of container window to {200, 120, 860, 548}
    set opts to the icon view options of container window
    set arrangement of opts to not arranged
    set icon size of opts to 112
    set text size of opts to 13
    set background picture of opts to file ".background:background.png"
    set position of item "KeyGlow.app" of container window to {170, 200}
    set position of item "Applications" of container window to {490, 200}
    update without registering applications
    delay 2
    close
    open
    delay 1
    set b to bounds of container window
    close
    return b
  end tell
end tell
OSA

# Use the app icon as the volume icon.
cp build/KeyGlow.app/Contents/Resources/KeyGlow.icns /Volumes/$VOL/.VolumeIcon.icns
SetFile -a C /Volumes/$VOL 2>/dev/null || true
sync
hdiutil detach $DEV >/dev/null
hdiutil convert $RW -format UDZO -imagekey zlib-level=9 -o $DMG >/dev/null
rm -f $RW
echo "Built $PWD/$DMG"
