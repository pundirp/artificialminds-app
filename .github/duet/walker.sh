#!/bin/bash
exec 2> /dev/null
# walker.sh KEY UDID PORT ROUND [ZONE]: starts the walker of one simulator at a round. With a ZONE the simulator starts anew in that
# time zone first (zone.py), as a phone that was switched off. The Mac's own clock and zone are not touched.
key="$1"; id="$2"; PORT="$3"; N="$4"; Z="$5"; W="$PWD/.duet/$key"
if [ -f "$W/pid" ]; then
  touch "$W/in/end"; for i in $(seq 1 25); do kill -0 "$(cat "$W/pid")" || break; sleep 1; done
  kill "$(cat "$W/pid")"; rm -f "$W/in/end" "$W/READY"
fi
if [ -n "$Z" ]; then
  xcrun simctl shutdown "$id" > /dev/null < /dev/null
  ZONE="$(python3 -I .github/duet/zone.py "$Z" "$W")"
  SIMCTL_CHILD_TZ="$ZONE" SIMCTL_CHILD_DUET_SITE_PORT="$PORT" xcrun simctl boot "$id" > /dev/null < /dev/null
  perl -e 'alarm shift; exec @ARGV' 150 xcrun simctl bootstatus "$id" > /dev/null < /dev/null
  perl -e 'alarm shift; exec @ARGV' 40 xcrun simctl status_bar "$id" override --time '9:41' --batteryState charged --batteryLevel 100 --wifiBars 3 --cellularBars 4 > /dev/null < /dev/null
  echo "DUET $key began anew in $ZONE, midnight in $(( $(cat "$W/midnight") - $(date +%s) )) s"
fi
MIN=$(( (JOB_T0 + BUDGET * 60 - $(date +%s)) / 60 )); [ "$MIN" -lt 1 ] && MIN=1
TEST_RUNNER_DUET_DIR="$W" TEST_RUNNER_DUET_KEY="$key" TEST_RUNNER_DUET_SITE_PORT="$PORT" TEST_RUNNER_DUET_MINUTES="$MIN" TEST_RUNNER_DUET_FROM="$N" \
  nohup perl -e 'alarm shift; exec @ARGV' $(( MIN * 60 + 60 )) xcodebuild test-without-building \
  -project ArtificialMinds.xcodeproj -scheme ArtificialMinds -destination "id=$id" -derivedDataPath "$PWD/DerivedData" \
  -resultBundlePath "$PWD/.duet/results/$key-$N.xcresult" -only-testing:ArtificialMindsUITests/DuetWalkTests/testWalk \
  > "$W/test-raw.log" 2>&1 < /dev/null &
echo $! > "$W/pid"
for i in $(seq 1 200); do [ -f "$W/READY" ] && break; sleep 1; done
if [ -f "$W/READY" ]; then echo "DUET $key ready at round $N, $(( $(date +%s) - JOB_T0 )) s into the job"; else echo "DUET $key NOT ready"; { grep -E "error|Failed|failed" "$W/test-raw.log" || true; } | head -12 | python3 -I -u .github/duet/scrub.py; fi
