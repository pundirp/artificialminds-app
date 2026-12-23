#!/bin/bash
# Runs this device's list of screen tests, or its lists of planted faults one after the other. Called by gate.yml alone:
#   run_tests.sh se|ipad SIMULATOR TRIES END
# TRIES: 2 for the gate (a pass on the second try is called flaky), 1 for planted faults. END: when all must be over, in
# seconds since 1970. Prints fixed words alone. .gate/<device>.rc holds the worst exit status.
exec 2> /dev/null
short="$1"; id="$2"; tries="$3"; end="$4"; worst=0
plan="$(ls DerivedData/Build/Products/*.xctestrun | head -1)"
again=""; [ "$tries" = 2 ] && again="-retry-tests-on-failure -test-iterations 2"

# The simulator settles first. On a busy Mac the test tool once could not reach a fresh one at all.
xcrun simctl spawn "$id" defaults write com.apple.Preferences DidShowContinuousPathIntroduction -bool true > /dev/null
xcrun simctl spawn "$id" defaults write com.apple.keyboard.preferences DidShowContinuousPathIntroduction -bool true > /dev/null
xcrun simctl launch "$id" com.apple.Preferences > /dev/null; sleep 12
xcrun simctl terminate "$id" com.apple.Preferences > /dev/null; sleep 2

ran=0
for list in .gate/tests-"$short"*.txt; do
  # With an empty list xcodebuild would run every test there is, and old ones ask the live site.
  [ -s "$list" ] || continue
  name="$(basename "$list" .txt)"; name="${name#tests-}"      # se, or se-round2 for the second round of planted faults
  round="${name#"$short"}"; round="${round#-round}"
  left=$(( end - $(date +%s) ))
  [ "$left" -gt 30 ] || { worst=1; break; }
  # shellcheck disable=SC2046,SC2086
  TEST_RUNNER_AM_PLANT_ROUND="$round" perl -e 'alarm shift; exec @ARGV' "$left" \
    xcodebuild test-without-building -xctestrun "$plan" -destination "id=$id" -derivedDataPath "$PWD/.gate/derived-$short" \
    -resultBundlePath "$PWD/.gate/$name.xcresult" $again \
    -test-timeouts-enabled YES -maximum-test-execution-time-allowance 180 -default-test-execution-time-allowance 180 \
    $(cat "$list") > ".gate/$short-$name.log" 2>&1
  rc=$?; ran=1
  [ "$rc" = 0 ] || worst="$rc"
done
[ "$ran" = 1 ] || { echo "GATE no list of tests for $short"; worst=1; }
echo "$worst" > ".gate/$short.rc"
