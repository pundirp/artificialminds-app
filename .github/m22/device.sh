#!/bin/bash
# Scratch. device.sh NAME SIMULATOR MODE
exec 2> /dev/null
name="$1"; id="$2"; mode="$3"
out="$PWD/m22-out/$name"; mkdir -p "$out"
plan="$(ls DD/Build/Products/*.xctestrun | head -1)"
families="0 1 2"; case "$name" in ipad*|mini) families="0 1 2 3";; esac
play() {  # TEST TAG FAMILY SECONDS
  t0="$(date '+%Y-%m-%d %H:%M:%S')"
  TEST_RUNNER_M22_OUT="$out" TEST_RUNNER_M22_FAMILY="$3" TEST_RUNNER_M22_FAMILIES="$families" TEST_RUNNER_M22_TAG="$2" TEST_RUNNER_M22_MIDNIGHT="$(cat .gate/midnight)" perl -e 'alarm shift; exec @ARGV' "$4" \
    xcodebuild test-without-building -xctestrun "$plan" -destination "id=$id" -derivedDataPath "$PWD/.gate/d-$name" \
    -collect-test-diagnostics never -only-testing:ArtificialMindsUITests/M22WidgetProbe/$1 > ".gate/$name-$2.log" 2>&1
  { echo "M22 $name $2 ended with $?"; grep -hE "^Test Case .*(passed|failed)|: error: |^M22 " ".gate/$name-$2.log" | cut -c1-400; } | python3 -u Tests/gate/scrub.py
  xcrun simctl spawn "$id" log show --start "$t0" --style compact --predicate \
    'eventMessage CONTAINS "M22SAY" OR eventMessage CONTAINS "too large" OR eventMessage CONTAINS "imageTooLarge" OR eventMessage CONTAINS "eload failed" OR eventMessage CONTAINS "memory limit" OR (eventMessage CONTAINS "TodaysPicture" AND eventMessage CONTAINS[c] "error")' > ".gate/$name-$2.sys" 2> /dev/null
  { grep -oE "M22SAY .*|image being too large.{0,90}|TodaysPicture:system[A-Za-z]*:.{0,14}error: WidgetKit[^/]*|TodaysPicture.{0,160}[Ee]rror.{0,160}" ".gate/$name-$2.sys" | sed -E "s/0x[0-9a-f]+//g; s/[0-9]{4}-[0-9-]+T[0-9:-]+//g; s/[0-9A-F-]{36}//g" | sort | uniq -c | cut -c1-300 | sed "s/^/M22 $name $2: /"; } | python3 -u Tests/gate/scrub.py
}
if [ "$mode" = plain ]; then
  play testAll all 0 900
  for n in $families; do xcrun simctl uninstall "$id" org.artificial-minds.app > /dev/null; sleep 2; play testOne "one$n" "$n" 150; done
else
  play testMidnight held 0 1300
fi
for f in "$out"/*.txt; do [ -f "$f" ] && python3 -u Tests/gate/scrub.py "$f" > "$f.clean" && mv "$f.clean" "$f"; done
