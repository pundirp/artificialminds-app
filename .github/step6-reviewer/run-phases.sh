#!/bin/bash
# Step 6 reviewer: runs the phases of one device in order. Each line of PHASES is
#   name|erase|net|setting|tests
# erase: yes (fresh simulator, so a fresh install) or no; net: on or off (net.sh); setting: - or reducemotion;
# tests: test classes or Class/testMethod, space separated. A phase that would end after DEADLINE (epoch seconds) is
# skipped and said so. Screenshots go to $RESULTS/shots/<name>.
# Usage: run-phases.sh SIM_ID SCHEME CONFIG PHASES_FILE DEADLINE
ID="$1"; SCHEME="$2"; CONFIG="$3"; FILE="$4"; DEADLINE="$5"
here="$(cd "$(dirname "$0")" && pwd)"
fresh() {
  xcrun simctl shutdown all >/dev/null 2>&1 || true
  xcrun simctl erase "$ID"; xcrun simctl boot "$ID"; xcrun simctl bootstatus "$ID" -b > /dev/null
  xcrun simctl spawn "$ID" defaults write com.apple.Preferences DidShowContinuousPathIntroduction -bool true || true
  xcrun simctl spawn "$ID" defaults write com.apple.keyboard.preferences DidShowContinuousPathIntroduction -bool true || true
}
while IFS='|' read -r name erase net setting tests <&3; do
  now=$(date +%s)
  if [ $((DEADLINE - now)) -lt 240 ]; then echo "S6R phase $name SKIPPED: $(( (DEADLINE - now) / 60 )) min left"; continue; fi
  echo "S6R phase $name start erase=$erase net=$net setting=$setting tests=$tests"
  [ "$erase" = yes ] && fresh
  xcrun simctl bootstatus "$ID" -b > /dev/null
  if [ "$setting" = reducemotion ]; then
    xcrun simctl spawn "$ID" defaults write com.apple.Accessibility ReduceMotionEnabled -bool true
    echo "S6R phase $name reduce motion: $(xcrun simctl spawn "$ID" defaults read com.apple.Accessibility ReduceMotionEnabled 2>&1)"
  fi
  if [ "$net" = off ]; then bash "$here/net.sh" off; else bash "$here/net.sh" on; fi
  bash "$here/net.sh" check
  ONLY=""; for t in $tests; do ONLY="$ONLY -only-testing:ArtificialMindsUITests/$t"; done
  left=$(( DEADLINE - $(date +%s) - 60 ))
  cap=$(( left < 1500 ? left : 1500 ))
  ( TEST_RUNNER_S6_OUT="$RESULTS/shots/$name" xcodebuild test-without-building -enableCodeCoverage NO \
      -project ArtificialMinds.xcodeproj -scheme "$SCHEME" -configuration "$CONFIG" \
      -destination "id=$ID" -derivedDataPath "$DERIVED" -resultBundlePath "$RESULTS/$name.xcresult" $ONLY \
      -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 900 \
      > "$RESULTS/$name.log" 2>&1 < /dev/null ) &
  pid=$!
  ( sleep "$cap"; kill "$pid" 2>/dev/null && echo "S6R phase $name STOPPED by the alarm after $cap s" ) &
  alarm=$!
  wait "$pid"; rc=$?
  kill "$alarm" 2>/dev/null
  echo "S6R phase $name end rc=$rc"
  grep -E "S6R t=|Test Case .*(passed|failed)|\*\* TEST|error:|Restarting after unexpected exit|crash|Failed to|timed out" "$RESULTS/$name.log" | cut -c1-500
  if [ "$setting" = reducemotion ]; then xcrun simctl spawn "$ID" defaults write com.apple.Accessibility ReduceMotionEnabled -bool false; fi
  bash "$here/net.sh" on
done 3< <(grep -v '^#' "$FILE" | grep -v '^ *$')
