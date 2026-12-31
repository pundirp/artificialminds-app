#!/bin/bash
# Scratch: one empty app for each icon that is compared, for a simulator. stubs.sh OUT
out="$1"; w="$PWD/.gate/w"; mkdir -p "$out" "$w"
[ -d "$w/b-turned.icon" ] || python3 .github/m54/variants.py "$PWD/.github/m54/Came.icon" "$w"
xcrun -sdk iphonesimulator swiftc -parse-as-library -target "$(uname -m)-apple-ios26.0-simulator" .github/m54/stub.swift -o "$w/Stub" || { echo "M54 no stub"; exit 1; }
one() {  # NAME LABEL SOURCE ICON
  local d="$out/$1.app"; mkdir -p "$d"; cp "$w/Stub" "$d/Stub"
  xcrun actool "$3" --compile "$d" --app-icon "$4" --output-partial-info-plist "$w/$1.plist" --platform iphonesimulator --target-device iphone --target-device ipad --minimum-deployment-target 26.0 > "$w/say" || { echo "M54 no icon $1"; }
  python3 - "$w/$1.plist" "$d/Info.plist" "$1" "$2" <<'PY'
import plistlib, sys
p = plistlib.load(open(sys.argv[1], "rb"))
p.update(CFBundleIdentifier="org.example.m54." + sys.argv[3], CFBundleName=sys.argv[4], CFBundleDisplayName=sys.argv[4], CFBundleExecutable="Stub", CFBundlePackageType="APPL",
         CFBundleShortVersionString="1.0", CFBundleVersion="1", MinimumOSVersion="26.0", UILaunchScreen={}, UIDeviceFamily=[1, 2], LSRequiresIPhoneOS=True, CFBundleSupportedPlatforms=["iPhoneSimulator"],
         UISupportedInterfaceOrientations=["UIInterfaceOrientationPortrait", "UIInterfaceOrientationLandscapeLeft", "UIInterfaceOrientationLandscapeRight", "UIInterfaceOrientationPortraitUpsideDown"])
plistlib.dump(p, open(sys.argv[2], "wb"))
PY
  codesign -f -s - "$d" > /dev/null 2>&1; echo "M54 stub $1: $(du -sk "$d/Assets.car" | cut -f1) KB"
}
one old Old .github/m54/Old.xcassets AppIcon
while read -r variant name label; do
  mkdir -p "$w/i-$name"; cp -R "$w/$variant.icon" "$w/i-$name/Gloss.icon"; one "$name" "$label" "$w/i-$name/Gloss.icon" Gloss
done < .github/m54/stubs.txt
