#!/bin/bash
# Scratch. Two copies of one build, each installed in its turn, and one film for each.
exec 2> /dev/null
P="$PWD/DD/Build/Products"; dir="$(ls -d "$P"/*-iphonesimulator | head -1)"; A="$dir/ArtificialMinds.app"; plan="$(ls "$P"/*.xctestrun | head -1)"
mkdir -p .gate/v; PB=/usr/libexec/PlistBuddy
for v in today tv; do
  rm -rf ".gate/v/$v"; cp -R "$A" ".gate/v/$v"; I=".gate/v/$v/Info.plist"
  case "$v" in
    today) $PB -c "Add :AMNoArrival bool true" "$I"
           $PB -c "Delete :UILaunchStoryboardName" "$I"
           $PB -c "Add :UILaunchScreen dict" "$I";;
    tv)    $PB -c "Print :UILaunchStoryboardName" "$I";;
  esac
  codesign -f -s - --preserve-metadata=entitlements ".gate/v/$v" > /dev/null || echo "M55 $v not signed"
  $PB -c "Print :UILaunchScreen" "$I" | tr '\n' ' '; $PB -c "Print :UILaunchStoryboardName" "$I"; echo "M55 copy $v"
done
ls "$A" | grep -i "storyboard"; du -sk "$A/Assets.car" | awk '{print "M55 Assets.car " $1 " KB"}'
film() { # DEVICE ID VARIANT DO SECONDS
  local out="m55-out/$1-$3$6"; 
  xcrun simctl uninstall "$2" org.artificial-minds.app > /dev/null
  xcrun simctl install "$2" ".gate/v/$3" > /dev/null && echo "M55 installed $3 on $1" || echo "::error::$3 not installed on $1"; sleep 3
  xcrun simctl io "$2" recordVideo --codec=h264 --force "$out.mp4" > /dev/null 2> "$out.rec" &
  local rec=$!
  for _ in $(seq 50); do grep -q "Recording started" "$out.rec" && break; sleep 0.1; done
  echo "M55 $1 $3 film-began $(perl -MTime::HiRes=time -e 'printf "%.3f", time')" > "$out.txt"
  TEST_RUNNER_M55_TAG="$1-$3" TEST_RUNNER_M55_DO="$4" perl -e 'alarm shift; exec @ARGV' "$5" \
    xcodebuild test-without-building -xctestrun "$plan" -destination "id=$2" -derivedDataPath "$PWD/.gate/d-$1" \
    -collect-test-diagnostics never -only-testing:ArtificialMindsUITests/M55Film/testFilm > ".gate/$1-$3.log" 2>&1
  echo "M55 $1 $3 ended with $?, load $(sysctl -n vm.loadavg)" >> "$out.txt"
  grep -hE "^Test Case .*(passed|failed)|: error: |^M55 " ".gate/$1-$3.log" | cut -c1-300 >> "$out.txt"
  kill -INT "$rec"; wait "$rec"; echo "M55 end $(perl -MTime::HiRes=time -e 'printf "%.3f", time')" >> "$out.txt"; rm -f "$out.rec"
  python3 -u Tests/gate/scrub.py "$out.txt" > "$out.t" && mv "$out.t" "$out.txt"; cat "$out.txt"
}
bash .github/m55/plan.sh > .gate/plan.txt
while read -r short v todo secs; do
  [ "$(date +%s)" -lt "$(( T0 + 25 * 60 ))" ] || { echo "M55 no time for $short $v"; continue; }
  id="$(awk -v s="$short" '$1 == s { print $2 }' .gate/sims.txt)"; [ -n "$id" ] || continue
  film "$short" "$id" "$v" "$todo" "$secs" < /dev/null
done < .gate/plan.txt

for short in se ipad max; do
 swift -suppress-warnings .github/m55/pair.swift "$short" > ".gate/$short.pair" 2>&1
 grep '^PAIR ' ".gate/$short.pair" || { echo "::error::No pair for $short"; grep 'error:' ".gate/$short.pair" | head -8; }
done
