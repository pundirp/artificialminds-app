#!/bin/bash
# Step 6 stability: runs each pass of a passes file in turn within the job's time, each under its own wall-clock alarm.
# Line format: name|TestClass[/testMethod],...|minutes|setup   (setup: erase, block, erase+block, none)
# After every pass: the test lines (S6S), the pass/fail lines, crash reports and the app's faults since the pass began.
ID="$1"; START="$2"; BUDGET_MIN="${3:-58}"; PASSES="$4"
mkdir -p "$RESULTS/logs"
erase() {
  xcrun simctl shutdown "$ID" >/dev/null 2>&1 || true
  xcrun simctl erase "$ID" || true
  xcrun simctl boot "$ID" || true
  xcrun simctl bootstatus "$ID" -b > /dev/null || true
  xcrun simctl spawn "$ID" defaults write com.apple.Preferences DidShowContinuousPathIntroduction -bool true || true
  xcrun simctl spawn "$ID" defaults write com.apple.keyboard.preferences DidShowContinuousPathIntroduction -bool true || true
  echo "S6SRUN erased and booted $ID"
}
while IFS='|' read -r -u 3 name cls mins setup; do
  [ -z "$name" ] && continue
  now=$(date +%s); left=$(( (START + BUDGET_MIN*60 - now) / 60 ))
  if [ "$left" -lt 4 ]; then echo "S6SRUN skip $name: $left min left"; continue; fi
  t=$mins; [ "$t" -gt $((left-2)) ] && t=$((left-2))
  echo "S6SRUN == pass $name ($cls) for at most $t min, setup $setup"
  case "$setup" in *erase*) erase;; esac
  case "$setup" in *block*) bash "$(dirname "$0")/block.sh" off | sed 's/^/S6SRUN /';; esac
  since="$(date '+%Y-%m-%d %H:%M:%S')"
  date '+%Y-%m-%d %H:%M:%S' > "$S6_CMD_DIR/mark"
  s=$(date +%s)
  # The app's faults, Auto Layout complaints, hangs and web process ends, streamed while the pass runs.
  PRED="$(grep -m1 "^    PRED=" "$(dirname "$0")/diag.sh" | sed "s/^    PRED='//; s/'$//")"
  xcrun simctl spawn "$ID" log stream --style compact --predicate "$PRED" > "$RESULTS/logs/$name-$s-stream.txt" 2>&1 &
  STREAM=$!
  ( end=$(( $(date +%s) + t*60 )); while [ "$(date +%s)" -lt "$end" ]; do sleep 5; done
    echo "S6SRUN watchdog killed $name"; pkill -9 -f "xcodebuild test-without-building"; sleep 10; pkill -9 -f "xcodebuild test-without-building" ) &
  DOG=$!
  TEST_RUNNER_S6_OUT="$RESULTS/shots" TEST_RUNNER_S6_CMD="$S6_CMD_DIR" \
  xcodebuild test-without-building -enableCodeCoverage NO \
    -project ArtificialMinds.xcodeproj -scheme ArtificialMinds -destination "id=$ID" \
    -derivedDataPath "$DERIVED" -resultBundlePath "$RESULTS/xcresult/$name-$s.xcresult" \
    $(for c in ${cls//,/ }; do printf -- '-only-testing:ArtificialMindsUITests/%s ' "$c"; done) \
    -test-timeouts-enabled YES -default-test-execution-time-allowance $((t*60)) -maximum-test-execution-time-allowance $((t*60+60)) \
    > "$RESULTS/logs/$name-$s.log" 2>&1 < /dev/null
  rc=$?
  kill $DOG 2>/dev/null
  case "$setup" in *block*) bash "$(dirname "$0")/block.sh" on | sed 's/^/S6SRUN /';; esac
  echo "S6SRUN $name rc=$rc in $(( ($(date +%s)-s)/60 )) min"
  grep -E "S6S t=" "$RESULTS/logs/$name-$s.log" | cut -c1-400 || true
  grep -E "Test Case .*(passed|failed)|error: -\[|\*\* TEST|crashed|Restarting after unexpected exit|lost connection|hang" "$RESULTS/logs/$name-$s.log" | cut -c1-300 | sed 's/^/S6SXC /' | tail -40
  bash "$(dirname "$0")/diag.sh" crashes "$ID" "$since"
  kill $STREAM 2>/dev/null
  bash "$(dirname "$0")/diag.sh" faults-file "$ID" "$RESULTS/logs/$name-$s-stream.txt"
  echo "S6SRUN == end $name"
done 3< <(grep -v '^#' "$PASSES")
