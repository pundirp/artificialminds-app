#!/bin/bash
# Temporary. device.sh NAME SIMULATOR TAG "FAMILIES"
exec 2> /dev/null
name="$1"; id="$2"; tag="$3"
out="$PWD/h19-out/$name"; mkdir -p "$out"
plan="$(ls "DD-$tag"/Build/Products/*.xctestrun | head -1)"
for n in $4; do
  xcrun simctl uninstall "$id" org.artificial-minds.app > /dev/null; sleep 2
  t0="$(date '+%Y-%m-%d %H:%M:%S')"
  TEST_RUNNER_H19_OUT="$out" TEST_RUNNER_H19_FAMILY="$n" TEST_RUNNER_H19_TAG="$tag" perl -e 'alarm shift; exec @ARGV' 200 \
    xcodebuild test-without-building -xctestrun "$plan" -destination "id=$id" -derivedDataPath "$PWD/.gate/d-$name-$tag" \
    -collect-test-diagnostics never -only-testing:ArtificialMindsUITests/H19WidgetProbe/testPlace > ".gate/$name-$tag-$n.log" 2>&1
  { echo "H19 $name $tag family $n ended with $?"; grep -hE "^Test Case .*(passed|failed)|: error: " ".gate/$name-$tag-$n.log" | cut -c1-300; } | python3 -u Tests/gate/scrub.py
  xcrun simctl spawn "$id" log show --start "$t0" --style compact --predicate \
    'eventMessage CONTAINS "H19SIZE" OR eventMessage CONTAINS "too large" OR eventMessage CONTAINS "imageTooLarge" OR eventMessage CONTAINS "eload failed"' > ".gate/$name-$tag-$n.sys" 2> /dev/null
  { grep -oE "H19SIZE .*|image being too large.{0,90}|TodaysPicture:system[A-Za-z]*:.{0,14}error: WidgetKit[^/]*|\] Reload failed" ".gate/$name-$tag-$n.sys" | sort | uniq -c | cut -c1-260 | sed "s/^/H19 $name $tag $n: /"; } | python3 -u Tests/gate/scrub.py
done
