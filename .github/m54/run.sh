#!/bin/bash
# Scratch. Builds the app and the empty apps, and plays the look on each simulator.
exec 2> /dev/null
root="$PWD"; read -r _ FIRST < .gate/sims.txt
xcrun simctl help | grep -iE "fold|postur|hinge"; xcrun devicectl help | grep -iE "fold|postur|hinge"
bash .github/m54/stubs.sh "$root/.gate/stubs"
mkdir -p .gate/wrong; xcrun actool "$PWD/Gloss.icon" --compile .gate/wrong --app-icon AppIcon --output-partial-info-plist .gate/wrong/Icon.plist --platform iphoneos --target-device iphone --target-device ipad --minimum-deployment-target 26.0 > .gate/wrong/say 2>&1
echo "M54 with a wrong name actool ended with $? and wrote: $(plutil -convert json -o - .gate/wrong/Icon.plist)"; grep -iE "error|warning" .gate/wrong/say | head -5
BIN="$(sh tools/install-xcodegen.sh)"
"$BIN/xcodegen" generate --spec project.yml > .gate/gen.log || { echo "M54 no project"; tail -5 .gate/gen.log; exit 1; }
echo "M54 Gloss.icon in the project: $(grep -c 'Gloss.icon in Resources' ArtificialMinds.xcodeproj/project.pbxproj) lines"
xcodebuild build-for-testing -project ArtificialMinds.xcodeproj -scheme ArtificialMinds -destination "id=$FIRST" \
  -derivedDataPath "$root/DD" -enableCodeCoverage NO COMPILER_INDEX_STORE_ENABLE=NO CODE_SIGNING_ALLOWED=NO > .gate/build.log 2>&1
echo "M54 build ended with $?"; grep -E "error:|warning: .*[Ii]con" .gate/build.log | sort -u | head -20
app="$(ls -d DD/Build/Products/Debug-iphonesimulator/ArtificialMinds.app)"
python3 Tests/gate/release_build.py --app "$app" | grep -i icon
ls -l "$app" | awk '{print "M54 " $5 " " $9}' | grep -E "Gloss|Assets|AppIcon"
echo "M54 icons in the app's catalog: $(xcrun assetutil --info "$app/Assets.car" | grep -E '"Name" : "(Gloss|AppIcon)"' | sort | uniq -c | tr '\n' ' ')"
plan="$(ls DD/Build/Products/*.xctestrun | head -1)"
while read -r short id; do
  for _ in $(seq 180); do [ ! -f ".gate/$short.up" ] || break; sleep 1; done
  (
    out="$root/m54-out/$short"; mkdir -p "$out"
    for s in .gate/stubs/*.app; do xcrun simctl install "$id" "$s" || echo "M54 $short did not take $(basename "$s")"; done
    play() {  # TAG TEST STYLES SECONDS
      TEST_RUNNER_M54_OUT="$out" TEST_RUNNER_M54_TAG="$1" TEST_RUNNER_M54_STYLES="$3" perl -e 'alarm shift; exec @ARGV' "$4" \
        xcodebuild test-without-building -xctestrun "$plan" -destination "id=$id" -derivedDataPath "$root/.gate/d-$short" \
        -collect-test-diagnostics never "-only-testing:ArtificialMindsUITests/M54IconProbe/$2" > ".gate/$short-$1-$2.log" 2>&1
      echo "M54 $short $1 $2 ended with $?"
      grep -hE "^Test Case .*(passed|failed)|: error: |^M54 " ".gate/$short-$1-$2.log" | cut -c1-300
    }
    xcrun simctl ui "$id" appearance light; play light testHome "Dark Clear Tinted" 420
    xcrun simctl ui "$id" appearance dark; sleep 3; play dark testHome "Clear Tinted" 300
    xcrun simctl ui "$id" appearance light; play light testElsewhere "" 300
    for f in "$out"/*.txt; do [ -f "$f" ] && python3 Tests/gate/scrub.py "$f" > "$f.c" && mv "$f.c" "$f"; done
  ) < /dev/null &
done < .gate/sims.txt
wait
