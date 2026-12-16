#!/bin/bash
# Step 6 visual: run the given UI tests on one simulator (booted alone, erased before), print the S6V lines, push the
# pictures, shut the simulator down. Usage: run-device.sh "DEVICE NAME" FOLDER "TESTS" [ALLOWANCE_SECONDS] [EXTRA]
# TESTS: space-separated -only-testing names (ArtificialMindsUITests/Class or Class/test).
set -u
NAME="$1"; FOLDER="$2"; TESTS="$3"; ALLOW="${4:-900}"; RUNF="run-${GITHUB_RUN_NUMBER}-${GITHUB_RUN_ID}"
OUT="$RESULTS/$FOLDER"; mkdir -p "$OUT/shots"
ID="$(python3 .github/step6-visual/pick.py "$NAME" 2>"$OUT/pick.txt")"; cat "$OUT/pick.txt"
if [ -z "$ID" ]; then echo "S6V device $FOLDER: no simulator for $NAME"; exit 0; fi
xcrun simctl shutdown all >/dev/null 2>&1 || true
xcrun simctl erase "$ID" >/dev/null 2>&1 || true
xcrun simctl boot "$ID" || true
xcrun simctl bootstatus "$ID" -b >/dev/null
xcrun simctl spawn "$ID" defaults write com.apple.Preferences DidShowContinuousPathIntroduction -bool true || true
xcrun simctl spawn "$ID" defaults write com.apple.keyboard.preferences DidShowContinuousPathIntroduction -bool true || true
# Light appearance, as a new device has it (said explicitly so the pictures never depend on the image's default).
xcrun simctl ui "$ID" appearance light || true
xcrun simctl status_bar "$ID" override --time "9:41" --batteryState charged --batteryLevel 100 --wifiBars 3 --cellularBars 4 >/dev/null 2>&1 || true
ONLY=""; for t in $TESTS; do ONLY="$ONLY -only-testing:ArtificialMindsUITests/$t"; done
echo "S6V device $FOLDER $NAME id $ID start $(date -u +%H:%M:%S)"
TEST_RUNNER_S6_OUT="$OUT/shots" TEST_RUNNER_S6_DEVICE="$FOLDER" xcodebuild test-without-building -enableCodeCoverage NO \
  -project ArtificialMinds.xcodeproj -scheme ArtificialMinds -destination "id=$ID" \
  -derivedDataPath "$DERIVED" -resultBundlePath "$OUT/r.xcresult" $ONLY \
  -test-timeouts-enabled YES -default-test-execution-time-allowance "$ALLOW" -maximum-test-execution-time-allowance "$ALLOW" \
  > "$OUT/test.log" 2>&1 < /dev/null
echo "S6V device $FOLDER rc=$? end $(date -u +%H:%M:%S)"
grep -E "S6V |Test Case .*(passed|failed)|\*\* TEST|error:|Restarting after|crash" "$OUT/test.log" | cut -c1-400
bash .github/step6-visual/publish-shots.sh visual "$OUT/shots" "$RUNF" "$FOLDER" default
xcrun simctl shutdown "$ID" >/dev/null 2>&1 || true
exit 0
