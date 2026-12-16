#!/bin/bash
# Step 6 tester iphones: runs each pass of a plan within the job's time, each under its own alarm, one simulator
# booted at a time. Plan lines: name|device|anim|setup|test[,test...]|minutes|textsize
#   device: se, 17 or pm (ids in $RESULTS/dev-<key>.id); anim: 1 = no -uiTesting (as the owner sees it)
#   setup: none, erase (erase the simulator first), a11y (accessibility settings on, then reboot)
START="$1"; BUDGET_MIN="$2"; PLAN="$3"; CMD="$4"
mkdir -p "$RESULTS/logs"
CUR=""
prep() {  # boot the device for a pass: only one simulator at a time
  local key="$1" setup="$2" id
  id="$(cat "$RESULTS/dev-$key.id")"
  if [ "$CUR" != "$key" ] || [ "$setup" != "none" ]; then
    local p0; p0=$(date +%s)
    xcrun simctl shutdown all >/dev/null 2>&1 || true
    if [ "$setup" = "erase" ]; then xcrun simctl erase "$id" || true; fi
    xcrun simctl boot "$id" >/dev/null 2>&1 || true
    xcrun simctl bootstatus "$id" -b > /dev/null 2>&1 || true
    xcrun simctl spawn "$id" defaults write com.apple.Preferences DidShowContinuousPathIntroduction -bool true || true
    xcrun simctl spawn "$id" defaults write com.apple.keyboard.preferences DidShowContinuousPathIntroduction -bool true || true
    if [ "$setup" = "invert" ]; then
      xcrun simctl spawn "$id" defaults write com.apple.Accessibility InvertColorsEnabled -bool YES || true
      xcrun simctl shutdown "$id" || true; xcrun simctl boot "$id" || true; xcrun simctl bootstatus "$id" -b >/dev/null 2>&1 || true
    fi
    if [ "$setup" = "a11y" ]; then
      for k in ReduceMotionEnabled EnhancedTextLegibilityEnabled DarkenSystemColors EnhancedBackgroundContrastEnabled ButtonShapesEnabled; do
        xcrun simctl spawn "$id" defaults write com.apple.Accessibility "$k" -bool YES || true
      done
      xcrun simctl ui "$id" increase_contrast enabled || true
      xcrun simctl shutdown "$id" || true; xcrun simctl boot "$id" || true; xcrun simctl bootstatus "$id" -b >/dev/null 2>&1 || true
      xcrun simctl ui "$id" increase_contrast 2>&1 | sed 's/^/S6I a11y increase_contrast: /'
    fi
    CUR="$key"
    echo "S6I prep $key setup $setup took $(( $(date +%s) - p0 )) s"
  fi
  echo "$id" > "$CMD/sim"; echo "$key" > "$CMD/dev"
}
while IFS='|' read -r -u 3 name dev anim setup cls mins size; do
  [ -z "$name" ] && continue
  now=$(date +%s); left=$(( (START + BUDGET_MIN*60 - now) / 60 ))
  if [ "$left" -lt 4 ]; then echo "S6I pass $name skipped: $left min left"; continue; fi
  t=$mins; [ "$t" -gt $((left-1)) ] && t=$((left-1))
  prep "$dev" "$setup"
  ID="$(cat "$RESULTS/dev-$dev.id")"
  xcrun simctl terminate "$ID" org.artificial-minds.app >/dev/null 2>&1 || true
  xcrun simctl terminate "$ID" org.artificial-minds.app.uitests.xctrunner >/dev/null 2>&1 || true
  echo "== S6I pass $name on $dev ($cls) for at most $t min, anim $anim, setup $setup, size ${size:-default}"
  mkdir -p "$RESULTS/shots/$dev"
  s=$(date +%s)
  ( end=$(( $(date +%s) + t*60 )); while [ "$(date +%s)" -lt "$end" ]; do sleep 5; done
    echo "S6I watchdog killed $name"; pkill -9 -f "xcodebuild test-without-building"; sleep 10; pkill -9 -f "xcodebuild test-without-building" ) &
  DOG=$!
  TEST_RUNNER_S6_OUT="$RESULTS/shots/$dev" TEST_RUNNER_S6_CMD="$CMD" TEST_RUNNER_S6_PASS="$name" TEST_RUNNER_S6_SIZE="$size" \
  TEST_RUNNER_S6_ANIM="$anim" TEST_RUNNER_S6_DEV="$dev" \
  xcodebuild test-without-building -enableCodeCoverage NO \
    -project ArtificialMinds.xcodeproj -scheme ArtificialMinds -destination "id=$ID" \
    -derivedDataPath "$DERIVED" -resultBundlePath "$RESULTS/xcresult/$name-$s.xcresult" \
    $(for c in ${cls//,/ }; do printf -- '-only-testing:ArtificialMindsUITests/%s ' "$c"; done) \
    -test-timeouts-enabled YES -default-test-execution-time-allowance $((t*60)) -maximum-test-execution-time-allowance $((t*60+60)) \
    > "$RESULTS/logs/$name-$s.log" 2>&1 < /dev/null
  rc=$?
  kill $DOG 2>/dev/null
  # Any recording a cut test left running is stopped.
  pkill -INT -f "recordVideo" 2>/dev/null; sleep 2
  # A cut test may have left the site blocked or the clock moved: both are put back before the next pass.
  if [ -f /tmp/hosts.s6i.bak ]; then sudo cp /tmp/hosts.s6i.bak /etc/hosts; sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder 2>/dev/null; fi
  sudo pfctl -a com.apple/250.s6i -F all >/dev/null 2>&1 || true
  if [ -f /tmp/s6i.dateshift ]; then
    tot=0; for v in $(cat /tmp/s6i.dateshift); do tot=$((tot + v)); done
    cur=$(date +%s); sudo date -u "$(date -u -r $((cur - tot)) +%m%d%H%M%Y.%S)" >/dev/null 2>&1; rm -f /tmp/s6i.dateshift
    sudo systemsetup -setusingnetworktime on >/dev/null 2>&1 || true; echo "S6I clock put back by $tot s after $name"
  fi
  # A pass the watchdog ended leaves the test runner in a bad state: the simulator is started afresh for the next.
  [ "$rc" = "137" ] && CUR=""
  echo "S6I pass $name rc=$rc in $(( ($(date +%s)-s)/60 )) min"
  grep -E "Test Case .*(passed|failed)|error:|\*\* TEST|Fatal|crash|Crash" "$RESULTS/logs/$name-$s.log" | grep -v "S6I t=" | cut -c1-300 | tail -25
  echo "######## TIMELINE $name"
  grep -E "S6I t=" "$RESULTS/logs/$name-$s.log" | cut -c1-4000 || true
  echo "######## END $name"
  rm -rf "$RESULTS/xcresult"
done 3< <(grep -v '^#' "$PLAN")
xcrun simctl shutdown all >/dev/null 2>&1 || true
