#!/bin/bash
# Step 6 tester "content": runs the groups of one device's plan file. Each group starts on a freshly erased simulator
# (brief 4.3, 4.4): erase, boot, mark the keyboard's one-time sheet seen, then test-without-building with the group's
# tests and a hard time limit per test. The evidence lines (prefix S6C) are printed as each group ends.
# Usage: run-plan.sh PLANFILE SIMULATOR_ID DERIVED RESULTS
# Plan lines: GROUP <name> <seconds per test> <seconds for the group> <TestClass/testName> [...]
set -u
PLAN="$1"; ID="$2"; DERIVED="$3"; RESULTS="$4"
mkdir -p "$RESULTS/shots"
while read -r kw name allow limit tests <&3; do
  [ "$kw" = "GROUP" ] || continue
  echo "S6C group $name start $(date -u +%H:%M:%S)"
  xcrun simctl shutdown all >/dev/null 2>&1 || true
  xcrun simctl erase "$ID" >/dev/null 2>&1 || echo "S6C group $name erase failed"
  xcrun simctl boot "$ID" >/dev/null 2>&1 || true
  xcrun simctl bootstatus "$ID" -b >/dev/null 2>&1
  xcrun simctl spawn "$ID" defaults write com.apple.Preferences DidShowContinuousPathIntroduction -bool true || true
  xcrun simctl spawn "$ID" defaults write com.apple.keyboard.preferences DidShowContinuousPathIntroduction -bool true || true
  ONLY=""
  for t in $tests; do ONLY="$ONLY -only-testing:ArtificialMindsUITests/$t"; done
  max=$((allow + 60))
  mkdir -p "$RESULTS/shots/$name"; TEST_RUNNER_S6_OUT="$RESULTS/shots/$name" perl -e 'alarm shift; exec @ARGV' "$limit" xcodebuild test-without-building -enableCodeCoverage NO \
    -project ArtificialMinds.xcodeproj -scheme ArtificialMinds -destination "id=$ID" \
    -derivedDataPath "$DERIVED" -resultBundlePath "$RESULTS/$name.xcresult" $ONLY \
    -test-timeouts-enabled YES -default-test-execution-time-allowance "$allow" -maximum-test-execution-time-allowance "$max" \
    > "$RESULTS/$name.log" 2>&1 < /dev/null
  echo "S6C group $name rc=$? end $(date -u +%H:%M:%S)"
  grep -E "S6C |Test Case .*(passed|failed)|error: -\[|\*\* TEST|exceeded|Restarting after|lost communication" "$RESULTS/$name.log" | grep -v "^S6C group" | cut -c1-3000
done 3< "$PLAN"
