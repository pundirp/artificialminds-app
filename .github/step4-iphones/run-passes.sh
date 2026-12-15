#!/bin/bash
# Step 4 tester iphones (copied from blind/a): runs each pass in passes.txt within the job's time, each under its own alarm.
ID="$1"; START="$2"; BUDGET_MIN="${3:-55}"; PASSES="$4"
mkdir -p "$RESULTS/logs" "$RESULTS/video"
while IFS='|' read -r -u 3 name size anim setup cls mins; do
  [ -z "$name" ] && continue
  now=$(date +%s); left=$(( (START + BUDGET_MIN*60 - now) / 60 ))
  if [ "$left" -lt 5 ]; then echo "skip $name: $left min left"; echo "$name skipped ($left min left)" >> "$RESULTS/logs/passes.txt"; continue; fi
  t=$mins; [ "$t" -gt $((left-2)) ] && t=$((left-2))
  echo "== pass $name ($cls) for at most $t min"
  if [ "$setup" = "a11y" ]; then
    xcrun simctl ui "$ID" appearance dark || true
    xcrun simctl ui "$ID" increase_contrast enabled || true
    xcrun simctl spawn "$ID" defaults write com.apple.Accessibility EnhancedTextLegibilityEnabled -bool YES || true
    xcrun simctl spawn "$ID" defaults write com.apple.Accessibility ReduceMotionEnabled -bool YES || true
    xcrun simctl spawn "$ID" defaults write com.apple.Accessibility DarkenSystemColors -bool YES || true
    xcrun simctl shutdown "$ID" || true; xcrun simctl boot "$ID" || true; xcrun simctl bootstatus "$ID" -b >/dev/null || true
    xcrun simctl ui "$ID" appearance >> "$RESULTS/logs/passes.txt" 2>&1 || true
    xcrun simctl ui "$ID" increase_contrast >> "$RESULTS/logs/passes.txt" 2>&1 || true
  fi
  REC=""
  if [ "$setup" = "video" ]; then
    xcrun simctl io "$ID" recordVideo --codec=h264 --force "$RESULTS/video/$name-$(date +%s).mp4" > /dev/null 2>&1 < /dev/null &
    REC=$!
  fi
  s=$(date +%s)
  # The alarm reads the wall clock every 5 s (in run 3 a single long sleep fired 18 minutes late).
  ( end=$(( $(date +%s) + t*60 )); while [ "$(date +%s)" -lt "$end" ]; do sleep 5; done
    echo "watchdog killed $name"; pkill -9 -f "xcodebuild test-without-building"; sleep 10; pkill -9 -f "xcodebuild test-without-building" ) &
  DOG=$!
  TEST_RUNNER_S4_OUT="$RESULTS/shots" TEST_RUNNER_S4_CMD="${S4_CMD_DIR:-}" TEST_RUNNER_S4_PASS="$name" TEST_RUNNER_S4_SIZE="$size" TEST_RUNNER_S4_ANIM="$anim" TEST_RUNNER_AM_DEVICE=iphone \
  xcodebuild test-without-building -enableCodeCoverage NO \
    -project ArtificialMinds.xcodeproj -scheme ArtificialMinds -destination "id=$ID" \
    -derivedDataPath "$DERIVED" -resultBundlePath "$RESULTS/xcresult/$name-$s.xcresult" \
    $(for c in ${cls//,/ }; do printf -- '-only-testing:ArtificialMindsUITests/%s ' "$c"; done) \
    -test-timeouts-enabled YES -default-test-execution-time-allowance $((t*60)) -maximum-test-execution-time-allowance $((t*60+60)) \
    > "$RESULTS/logs/$name-$s.log" 2>&1 < /dev/null
  rc=$?
  kill $DOG 2>/dev/null
  [ -n "$REC" ] && { kill -INT $REC 2>/dev/null; sleep 3; }
  echo "$name rc=$rc in $(( ($(date +%s)-s)/60 )) min" | tee -a "$RESULTS/logs/passes.txt"
  grep -E "Test Case .*(passed|failed)|error:|\*\* TEST" "$RESULTS/logs/$name-$s.log" | tail -30
  # The pass's timeline and its notes, into the job's log (the notes are the tests' text evidence).
  echo "######## TIMELINE $name"
  grep -E "S4I t=" "$RESULTS/logs/$name-$s.log" | cut -c1-300 || true
  echo "######## NOTES $name"
  find "$RESULTS/shots/$name" -name "*.txt" 2>/dev/null | sort | while IFS= read -r f; do
    echo "### NOTE $(basename "$f")"
    case "$f" in
      *-tree.txt) head -c 12000 "$f" ;;
      *-audit.txt) head -c 20000 "$f" ;;
      *) head -c 6000 "$f" ;;
    esac
    echo
  done
  echo "######## END $name"
done 3< <(grep -v '^#' "$PASSES")
