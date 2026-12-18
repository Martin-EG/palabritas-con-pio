#!/bin/sh
# Renders the app icon PNGs from the SVGs in this folder, then resizes them
# into the iOS and Android icon folders with sips (built into macOS).
#   icon.svg     full icon (iOS, legacy Android)
#   icon_bg.svg  Android adaptive background (sky + hills)
#   icon_fg.svg  Android adaptive foreground (Pío, inside the safe zone)
# Run from the project root: sh tool/icon/render.sh
set -e
cd "$(dirname "$0")"
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
for n in icon icon_bg icon_fg; do
  printf '<html><body style="margin:0;background:transparent"><img src="%s.svg" width="1024" height="1024" style="display:block"></body></html>' "$n" > "$n.html"
  "$CHROME" --headless --hide-scrollbars --allow-file-access-from-files \
    --default-background-color=00000000 --window-size=1024,1024 \
    --screenshot="$PWD/$n.png" "file://$PWD/$n.html" 2>/dev/null
  rm "$n.html"
done
cd ../..

# iOS: every size listed in AppIcon.appiconset (no alpha)
IOS=ios/Runner/Assets.xcassets/AppIcon.appiconset
for f in "$IOS"/Icon-App-*.png; do
  base=$(basename "$f" .png)                 # Icon-App-83.5x83.5@2x
  pt=${base#Icon-App-}; pt=${pt%%x*}         # 83.5
  scale=${base##*@}; scale=${scale%x}        # 2
  px=$(echo "$pt * $scale / 1" | bc)
  sips -s format png -z "$px" "$px" tool/icon/icon.png --out "$f" >/dev/null
done

# Android: legacy icon (48dp) and adaptive layers (108dp)
RES=android/app/src/main/res
for d in mdpi:1 hdpi:1.5 xhdpi:2 xxhdpi:3 xxxhdpi:4; do
  name=${d%%:*}; k=${d##*:}
  legacy=$(echo "48 * $k / 1" | bc); layer=$(echo "108 * $k / 1" | bc)
  sips -s format png -z "$legacy" "$legacy" tool/icon/icon.png --out "$RES/mipmap-$name/ic_launcher.png" >/dev/null
  sips -s format png -z "$layer" "$layer" tool/icon/icon_fg.png --out "$RES/mipmap-$name/ic_launcher_foreground.png" >/dev/null
  sips -s format png -z "$layer" "$layer" tool/icon/icon_bg.png --out "$RES/mipmap-$name/ic_launcher_background.png" >/dev/null
done
mkdir -p "$RES/mipmap-anydpi-v26"
cat > "$RES/mipmap-anydpi-v26/ic_launcher.xml" <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
</adaptive-icon>
XML
echo "Icons updated."
