#!/bin/bash
# Step 7 firstrun: one repetition of Part A on a freshly erased simulator, filmed.
# Usage: rep.sh DEVTAG SIM_ID REP PHOTOS CAP_TOTAL CAP_WINDOW LIMIT_SECONDS [fresh|erase] [DEADLINE_EPOCH]
# "fresh": the simulator was erased before the build and has booted since; nothing else touched it.
# Needs RESULTS, DERIVED and CUT (the compiled cut-frames tool) in the environment.
set -u
DEV="$1"; ID="$2"; REP="$3"; PHOTOS="$4"; CAPT="$5"; CAPW="$6"; LIMIT="$7"; FIRST="${8:-erase}"; DEADLINE="${9:-0}"
OUT="$RESULTS/$DEV/$REP"; mkdir -p "$OUT/shots" "$OUT/frames"
echo "S7R $DEV $REP begin $(date -u +%H:%M:%S) photos=$PHOTOS"
if [ "$FIRST" != fresh ]; then
  xcrun simctl shutdown all > /dev/null 2>&1 || true
  xcrun simctl erase "$ID" && echo "S7R $DEV $REP erased" || echo "S7R $DEV $REP erase failed"
fi
xcrun simctl boot "$ID" 2> /dev/null || true
xcrun simctl bootstatus "$ID" -b > /dev/null
echo "S7R $DEV $REP booted $(date -u +%H:%M:%S) ($FIRST)"
# The keyboard's one-time "Speed up your typing" sheet (a simulator's first run; ci.yml does the same).
# Time-boxed: on a just-erased simulator these writes once hung for seven minutes (step 6, run 4).
for dom in com.apple.Preferences com.apple.keyboard.preferences; do
  perl -e 'alarm 10; exec @ARGV' xcrun simctl spawn "$ID" defaults write "$dom" DidShowContinuousPathIntroduction -bool true || echo "S7R defaults write $dom did not finish"
done
echo "S7R $DEV $REP ready $(date -u +%H:%M:%S)"
sleep 8
xcrun simctl io "$ID" recordVideo --codec=h264 --force "$OUT/screen.mp4" > "$OUT/rec.log" 2>&1 &
REC=$!
for i in $(seq 1 150); do grep -qi "recording started" "$OUT/rec.log" && break; sleep 0.1; done
START="$(python3 -c 'import time; print("%.3f" % time.time())')"
echo "S7R $DEV $REP video start $START rec: $(tr '\n' ' ' < "$OUT/rec.log" | cut -c1-200)"
T0=$(date +%s)
if [ "$DEADLINE" -gt 0 ]; then
  room=$((DEADLINE - T0 - 180))
  [ "$room" -lt "$LIMIT" ] && { LIMIT=$room; echo "S7R $DEV $REP watchdog set to $LIMIT s by the job's deadline"; }
fi
TEST_RUNNER_S7_OUT="$OUT/shots" TEST_RUNNER_S7_PHOTOS="$PHOTOS" TEST_RUNNER_S7_BURST="${BURST:-0}" \
  xcodebuild test-without-building -enableCodeCoverage NO \
  -project ArtificialMinds.xcodeproj -scheme ArtificialMinds -destination "id=$ID" \
  -derivedDataPath "$DERIVED" -resultBundlePath "$OUT/journey.xcresult" \
  -only-testing:ArtificialMindsUITests/${S7_CLASS:-S7FJourneyTests} \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 300 -maximum-test-execution-time-allowance 960 \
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
grep -E "S7F t=|Test Case .*(passed|failed)|\*\* TEST|error: |Restarting after|timed out|exceeded" "$OUT/test.log" | grep -v "^\s*$" | cut -c1-420
kill -INT $REC 2> /dev/null; sleep 6; kill -9 $REC 2> /dev/null
ls -la "$OUT/screen.mp4" 2> /dev/null | sed 's/^/S7R video /'
if [ -s "$OUT/screen.mp4" ] && [ -x "$CUT" ] && [ -f "$OUT/shots/marks.tsv" ]; then
  "$CUT" "$OUT/screen.mp4" "$OUT/shots/marks.tsv" "$START" "$OUT/frames" "v" 900 "$CAPW" > "$OUT/cut.log" 2>&1
  grep -E "^S7V (win|seg|decoded|marks|reader|no )" "$OUT/cut.log" | cut -c1-900
  python3 -I "$(dirname "$0")/prune.py" "$OUT/frames" "$CAPT"
else
  echo "S7R $DEV $REP no frames cut (video, tool or marks missing)"
fi
ls "$OUT/frames" | wc -l | sed "s/^/S7R $DEV $REP frames saved /"
# Crash reports of the app, if any.
ls -t ~/Library/Logs/DiagnosticReports 2> /dev/null | grep -i "ArtificialMinds" | head -5 | sed "s/^/S7R crash report /"
rm -f "$OUT/screen.mp4"
exit 0
