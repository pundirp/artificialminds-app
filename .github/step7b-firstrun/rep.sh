#!/bin/bash
# Step 7b firstrun: one repetition, filmed. Usage:
# rep.sh DEVTAG SIM_ID REP MODE FILTER PHOTOS K CAP_TOTAL CAP_WINDOW LIMIT_SECONDS DEADLINE_EPOCH [launch args...]
# MODE: fresh (the simulator was erased before the build and booted since), erase (erase now: a fresh install),
# keep (the simulator as the last repetition left it). FILTER: test class or class/method, several joined by "+".
# Needs RESULTS, DERIVED and CUT (the compiled cut-frames tool) in the environment.
set -u
DEV="$1"; ID="$2"; REP="$3"; MODE="$4"; FILTER="$5"; PHOTOS="$6"; K="$7"; CAPT="$8"; CAPW="$9"; LIMIT="${10}"; DEADLINE="${11}"
shift 11
ARGS="$*"
OUT="$RESULTS/$DEV/$REP"; mkdir -p "$OUT/shots" "$OUT/frames"
echo "S7R $DEV $REP begin $(date -u +%H:%M:%S) mode=$MODE filter=$FILTER k=$K args='$ARGS'"
if [ "$MODE" = erase ]; then
  xcrun simctl shutdown "$ID" > /dev/null 2>&1 || true
  xcrun simctl erase "$ID" && echo "S7R $DEV $REP erased" || echo "S7R $DEV $REP erase failed"
fi
xcrun simctl boot "$ID" 2> /dev/null || true
xcrun simctl bootstatus "$ID" -b > /dev/null
echo "S7R $DEV $REP booted $(date -u +%H:%M:%S)"
if [ "$MODE" != keep ]; then
  # The keyboard's one-time "Speed up your typing" sheet (a simulator's first run; ci.yml does the same). Time-boxed.
  for dom in com.apple.Preferences com.apple.keyboard.preferences; do
    perl -e 'alarm 10; exec @ARGV' xcrun simctl spawn "$ID" defaults write "$dom" DidShowContinuousPathIntroduction -bool true || echo "S7R defaults write $dom did not finish"
  done
fi
echo "S7R $DEV $REP ready $(date -u +%H:%M:%S)"
sleep 4
xcrun simctl io "$ID" recordVideo --codec=h264 --force "$OUT/screen.mp4" > "$OUT/rec.log" 2>&1 &
REC=$!
for i in $(seq 1 150); do grep -qi "recording started" "$OUT/rec.log" && break; sleep 0.1; done
START="$(python3 -c 'import time; print("%.3f" % time.time())')"
echo "S7R $DEV $REP video start $START at $(date -u +%H:%M:%S)"
T0=$(date +%s)
room=$((DEADLINE - T0 - 240))
[ "$room" -lt "$LIMIT" ] && { LIMIT=$room; echo "S7R $DEV $REP watchdog set to $LIMIT s by the job's deadline"; }
# The icon test: the Home Screen in the appearance named by the launch-argument field (light or dark).
case "$FILTER" in *test_b05_Icon*) xcrun simctl ui "$ID" appearance "${ARGS:-light}" && echo "S7R $DEV $REP appearance ${ARGS:-light}" ;; esac
ONLY=()
IFS='+' read -ra PARTS <<< "$FILTER"
for p in "${PARTS[@]}"; do ONLY+=("-only-testing:ArtificialMindsUITests/$p"); done
TEST_RUNNER_S7_OUT="$OUT/shots" TEST_RUNNER_S7_PHOTOS="$PHOTOS" TEST_RUNNER_S7_BURST=0 TEST_RUNNER_S7_K="$K" TEST_RUNNER_S7_ARGS="$ARGS" TEST_RUNNER_S7_IDLE="${IDLE:-0}" \
  xcodebuild test-without-building -enableCodeCoverage NO \
  -project ArtificialMinds.xcodeproj -scheme ArtificialMinds -destination "id=$ID" \
  -derivedDataPath "$DERIVED" -resultBundlePath "$OUT/tests.xcresult" "${ONLY[@]}" \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 3600 \
  > "$OUT/test.log" 2>&1 < /dev/null &
XB=$!
while kill -0 $XB 2> /dev/null; do
  if [ $(( $(date +%s) - T0 )) -gt "$LIMIT" ]; then
    echo "S7R $DEV $REP watchdog: xcodebuild ran past $LIMIT s, stopped"
    kill -TERM $XB 2> /dev/null; sleep 15; kill -9 $XB 2> /dev/null; break
  fi
  sleep 5
done
wait $XB 2> /dev/null; RC=$?
echo "S7R $DEV $REP test rc=$RC after $(( $(date +%s) - T0 )) s"
grep -E "S7B\||S7SHELL\||S7ESTART\||S7F t=.*(PAGES|home first|launch returned|spinner|Back's tap|after Back|alert|app state|Safari)|Test Case .*(passed|failed)|\*\* TEST|error: |Restarting after|timed out|exceeded" "$OUT/test.log" | cut -c1-900 || true
kill -INT $REC 2> /dev/null; sleep 6; kill -9 $REC 2> /dev/null
# The app's trace (traced launches only), copied out before the next erase.
C="$(xcrun simctl get_app_container "$ID" org.artificial-minds.app data 2> /dev/null || true)"
if [ -n "$C" ] && [ -f "$C/Library/Caches/am-trace.txt" ]; then
  cp "$C/Library/Caches/am-trace.txt" "$OUT/am-trace.txt"
  echo "S7R $DEV $REP trace lines $(wc -l < "$OUT/am-trace.txt" | tr -d ' ')"
  grep -E "not drawn|backstop|did not load|gave up|load not started|no blank page|has not answered|STALL main thread [0-9]{5,}" "$OUT/am-trace.txt" | sed "s/^/S7T $DEV $REP /" | cut -c1-300 || true
  echo "S7R $DEV $REP trace counts: asked-again $(grep -c "load not started.*asked again" "$OUT/am-trace.txt") second-view $(grep -c "load not started.*a second web view" "$OUT/am-trace.txt") limit $(grep -c "load not started.*the limit ends" "$OUT/am-trace.txt") no-blank-page $(grep -c "no blank page" "$OUT/am-trace.txt") closing-takes-place $(grep -c "the closing view takes its place" "$OUT/am-trace.txt") cover-stays $(grep -c "the cover stays" "$OUT/am-trace.txt") gave-up $(grep -c "gave up" "$OUT/am-trace.txt") new-web-view $(grep -c 'not drawn 4 s after the load' "$OUT/am-trace.txt") backstop $(grep -c 'cover lifted by the backstop' "$OUT/am-trace.txt") painted $(grep -c 'painted' "$OUT/am-trace.txt") cover-lifted $(grep -c 'cover lifted' "$OUT/am-trace.txt")"
  # A copy that does not grow with the next repetition of this simulator.
  : > "$C/Library/Caches/am-trace.txt" 2> /dev/null || true
else
  echo "S7R $DEV $REP no trace file"
fi
if [ -s "$OUT/screen.mp4" ] && [ -x "$CUT" ] && [ -f "$OUT/shots/marks.tsv" ]; then
  "$CUT" "$OUT/screen.mp4" "$OUT/shots/marks.tsv" "$START" "$OUT/frames" "v" 900 "$CAPW" > "$OUT/cut.log" 2>&1
  grep -E "^S7V (win|decoded|marks|reader|no )" "$OUT/cut.log" | cut -c1-600 || true
  python3 -I "$(dirname "$0")/prune.py" "$OUT/frames" "$CAPT" | tail -1
else
  echo "S7R $DEV $REP no frames cut (video, tool or marks missing)"
fi
ls "$OUT/frames" | wc -l | sed "s/^/S7R $DEV $REP frames saved /"
rm -f "$OUT/screen.mp4"
rm -rf "$OUT/tests.xcresult"
exit 0
