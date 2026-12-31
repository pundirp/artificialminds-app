#!/bin/bash
# Scratch, never merge. Renders Gloss.icon with Apple's own tools. Prints fixed words only; the caller filters.
exec 2>&1
out="$PWD/m54-out"; w="$PWD/.gate/w"; mkdir -p "$out" "$w"
xcodebuild -version
tool="$(xcode-select -p)/../Applications/Icon Composer.app/Contents/Executables/ictool"
[ -x "$tool" ] || { echo "M54 no ictool"; exit 1; }
"$tool" --version | head -5; 
python3 .github/m54/variants.py "$PWD/Gloss.icon" "$w"
r() {  # ICON OUT STYLE W SCALE more...
  local icon="$1" name="$2" style="$3" n="$4" s="$5"; shift 5
  "$tool" "$icon" --export-image --platform iOS --rendition "$style" --width "$n" --height "$n" --scale "$s" --output-file "$out/$name.png" "$@" > "$w/say" || { echo "M54 failed: $name"; head -3 "$w/say"; }
}
for v in "$w"/*.icon; do
  b="$(basename "$v" .icon)"
  for st in Default ClearLight ClearDark; do r "$v" "$b-$st" "$st" 1024 1; done
  r "$v" "$b-26" Default 1024 1 --design-generation 26
  for p in "60 3" "60 2" "29 2" "20 2"; do set -- $p; r "$v" "$b-Default-$1@$2" Default "$1" "$2"; done
done
for v in b-turned h-scaled j-scaled-more; do
  for st in Dark TintedLight TintedDark; do r "$w/$v.icon" "$v-$st" "$st" 1024 1; done
  for p in "76 2" "83.5 2" "40 3" "40 2" "29 3" "20 3"; do set -- $p; r "$w/$v.icon" "$v-Default-$1@$2" Default "$1" "$2"; done
  for st in Dark ClearLight ClearDark TintedLight TintedDark; do for p in "60 3" "29 2" "20 2"; do set -- $p; r "$w/$v.icon" "$v-$st-$1@$2" "$st" "$1" "$2"; done; done
done
mkdir -p "$w/x"; cp -R "$w/b-turned.icon" "$w/x/Gloss.icon"
mkdir -p "$w/car"
xcrun actool "$w/x/Gloss.icon" --compile "$w/car" --app-icon Gloss --output-partial-info-plist "$w/car/Icon.plist" --platform iphoneos --target-device iphone --target-device ipad --minimum-deployment-target 26.0 --output-format human-readable-text
echo "M54 actool ended with $?"
ls -l "$w/car"; plutil -p "$w/car/Icon.plist"; cp "$w/car"/*.png "$out/" 2> /dev/null
xcrun assetutil --info "$w/car/Assets.car" | python3 -u Tests/gate/scrub.py > "$out/assets.json"
xcrun clang -fobjc-arc -framework Foundation -framework CoreGraphics -framework ImageIO -F /System/Library/PrivateFrameworks -framework CoreUI .github/m54/car.m -o "$w/car.tool" && "$w/car.tool" "$w/car/Assets.car" "$out" Gloss
