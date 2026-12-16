#!/bin/bash
# Step 6 tester "content": runs the groups of one device's plan file, each as one test-without-building with a hard
# time limit per test and per group. A line "ERASE <name> ..." first shuts down, erases and boots the simulator (a
# fresh install: brief 4.3, 4.4); a line "GROUP <name> ..." runs on the simulator as it is (the tests start the app on
# an empty data folder themselves). The evidence lines (prefix S6C) are printed live, so a group that is cut short
# still leaves its lines in the job log.
# Usage: run-plan.sh PLANFILE SIMULATOR_ID DERIVED RESULTS
# Plan lines: GROUP|ERASE <name> <seconds per test> <seconds for the group> <TestClass/testName> [...]
set -u
PLAN="$1"; ID="$2"; DERIVED="$3"; RESULTS="$4"
mkdir -p "$RESULTS/shots"
ts() { date -u +%H:%M:%S; }
while read -r kw name allow limit tests <&3; do
  [ "$kw" = "GROUP" ] || [ "$kw" = "ERASE" ] || continue
  echo "S6C group $name start $(ts)"
  if [ "$kw" = "ERASE" ]; then
    xcrun simctl shutdown all >/dev/null 2>&1 < /dev/null || true
    xcrun simctl erase "$ID" >/dev/null 2>&1 < /dev/null || echo "S6C group $name erase failed"
    echo "S6C group $name erased $(ts)"
  fi
  xcrun simctl boot "$ID" >/dev/null 2>&1 < /dev/null || true
  xcrun simctl bootstatus "$ID" -b >/dev/null 2>&1 < /dev/null
  xcrun simctl spawn "$ID" defaults write com.apple.Preferences DidShowContinuousPathIntroduction -bool true < /dev/null || true
  xcrun simctl spawn "$ID" defaults write com.apple.keyboard.preferences DidShowContinuousPathIntroduction -bool true < /dev/null || true
  echo "S6C group $name booted $(ts)"
  ONLY=""
  for t in $tests; do ONLY="$ONLY -only-testing:ArtificialMindsUITests/$t"; done
  max=$((allow + 60))
  mkdir -p "$RESULTS/shots/$name"
  TEST_RUNNER_S6_OUT="$RESULTS/shots/$name" perl -e 'alarm shift; exec @ARGV' "$limit" xcodebuild test-without-building -enableCodeCoverage NO \
    -project ArtificialMinds.xcodeproj -scheme ArtificialMinds -destination "id=$ID" \
    -derivedDataPath "$DERIVED" -resultBundlePath "$RESULTS/$name.xcresult" $ONLY \
    -test-timeouts-enabled YES -default-test-execution-time-allowance "$allow" -maximum-test-execution-time-allowance "$max" \
    < /dev/null 2>&1 | tee "$RESULTS/$name.log" \
    | grep --line-buffered -E "S6C |Test Case .*(passed|failed)|error: -\[|\*\* TEST|exceeded|Restarting after|lost communication|Testing started" \
    | awk '{print substr($0, 1, 3000); fflush()}'
  echo "S6C group $name rc=${PIPESTATUS[0]} end $(ts)"
done 3< "$PLAN"
