#!/bin/bash
# Step 7c draw: one fresh install. Usage: rep.sh DEVTAG SIM_ID REP SEQ IDLE DEADLINE_EPOCH [launch args...]
# Needs RESULTS and DERIVED in the environment. Never fails the job: every outcome is written to the log.
set -u
DEV="$1"; ID="$2"; REP="$3"; SEQ="$4"; IDLE="$5"; DEADLINE="$6"
shift 6
ARGS="$*"
OUT="$RESULTS/$DEV/$REP"; mkdir -p "$OUT/shots"
echo "S7R $DEV $REP begin $(date -u +%H:%M:%S) seq=$SEQ idle=$IDLE args='$ARGS'"
xcrun simctl shutdown all > /dev/null 2>&1 || true
xcrun simctl erase "$ID" && echo "S7R $DEV $REP erased" || echo "S7R $DEV $REP erase failed"
xcrun simctl boot "$ID" 2> /dev/null || true
xcrun simctl bootstatus "$ID" -b > /dev/null || true
echo "S7R $DEV $REP booted $(date -u +%H:%M:%S)"
# WebKit's own account of visibility, suspension and drawing, from both the app and its web content processes.
PRED='(subsystem == "com.apple.WebKit" AND (category == "ViewState" OR category == "ProcessSuspension" OR category == "ActivityState" OR category == "Process" OR category == "ProcessCapabilities" OR category == "RemoteLayerTree" OR category == "DisplayLink" OR category == "Resize" OR category == "ViewportSizing")) OR (subsystem == "com.apple.runningboard" AND eventMessage CONTAINS[c] "WebContent")'
# F19 runs as ci.yml runs it: no log stream (it loads the simulator's logging), retried once on failure.
RETRY=()
if [ "$SEQ" = F19 ]; then
  : > "$OUT/webkit.log"; LOG=0; RETRY=(-retry-tests-on-failure -test-iterations 2)
else
  xcrun simctl spawn "$ID" log stream --style compact --level info --predicate "$PRED" > "$OUT/webkit.log" 2>&1 &
  LOG=$!
fi
sleep 2
T0=$(date +%s)
LIMIT=$((DEADLINE - T0 - 150))
echo "S7R $DEV $REP watchdog $LIMIT s"
# SEQ "F19": ReaderFlowUITests.testF19EndLinks, the CI test of the end links (task 2), instead of the openings.
ONLY="S7CDrawTests/test_c_draw"
[ "$SEQ" = F19 ] && ONLY="ReaderFlowUITests/testF19EndLinks"
TEST_RUNNER_S7_OUT="$OUT/shots" TEST_RUNNER_S7_SEQ="$SEQ" TEST_RUNNER_S7_IDLE="$IDLE" TEST_RUNNER_S7_WATCH=30 TEST_RUNNER_S7_REP="$REP" TEST_RUNNER_S7_ARGS="$ARGS" \
  xcodebuild test-without-building "${RETRY[@]}" -enableCodeCoverage NO \
  -project ArtificialMinds.xcodeproj -scheme ArtificialMinds -destination "id=$ID" \
  -derivedDataPath "$DERIVED" -resultBundlePath "$OUT/tests.xcresult" "-only-testing:ArtificialMindsUITests/$ONLY" \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 1700 -maximum-test-execution-time-allowance 1800 \
  > "$OUT/test.log" 2>&1 < /dev/null &
XB=$!
while kill -0 $XB 2> /dev/null; do
  if [ $(( $(date +%s) - T0 )) -gt "$LIMIT" ]; then
    echo "S7R $DEV $REP watchdog: xcodebuild ran past $LIMIT s, stopped"
    kill -TERM $XB 2> /dev/null; sleep 10; kill -9 $XB 2> /dev/null; break
  fi
  sleep 5
done
wait $XB 2> /dev/null; RC=$?
echo "S7R $DEV $REP test rc=$RC after $(( $(date +%s) - T0 )) s"
grep -E "S7C\||FLOW\|[a-z]*\|F19\||Test Case .*(passed|failed)|\*\* TEST|error: |exceeded" "$OUT/test.log" | cut -c1-1500 || true
[ "$LOG" != 0 ] && { kill -INT $LOG 2> /dev/null; sleep 1; kill -9 $LOG 2> /dev/null; }
C="$(xcrun simctl get_app_container "$ID" org.artificial-minds.app data 2> /dev/null || true)"
if [ -n "$C" ] && [ -f "$C/Library/Caches/am-trace.txt" ]; then
  cp "$C/Library/Caches/am-trace.txt" "$OUT/am-trace.txt"
  echo "S7R $DEV $REP trace lines $(wc -l < "$OUT/am-trace.txt" | tr -d ' ')"
  grep -E "open reader|draw: (STUCK|UNSTUCK|remedy|reparented|probe stuck \+3)|backstop|the cover stays|drawn after the backstop|painted \(|did not load|gave up|in the window" "$OUT/am-trace.txt" | sed "s/^/S7T $DEV $REP /" | cut -c1-400 || true
else
  echo "S7R $DEV $REP no trace file"
fi
echo "S7R $DEV $REP webkit log lines $(wc -l < "$OUT/webkit.log" | tr -d ' ')"
grep -E "GPUProcess is exiting|GPU process \(.*to launch|createGPUConnectionToWebProcess|removeGPUConnectionToWebProcess" "$OUT/webkit.log" | cut -c1-220 | sed "s/^/S7G $DEV $REP /" || true
gzip -9 "$OUT/webkit.log" 2> /dev/null || true
rm -rf "$OUT/tests.xcresult"
exit 0
