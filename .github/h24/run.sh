#!/bin/bash
# Temporary. run.sh KIND: pictures (stills, films, launch times) or tests or faults, on the simulator of .vs/sim.txt.
exec 2> /dev/null
set +e
SIM="$(cat .vs/sim.txt)"; W="$PWD"; END=$(( T0 + 25 * 60 )); worst=0; ID=org.artificial-minds.app
APP=DerivedData/Build/Products/Debug-iphonesimulator/ArtificialMinds.app
BASIC="-uiTesting -uiTestingFreshFolder -uiTestingForgetPlace -introDismissed YES"
if [ "$1" = pictures ] || [ "$1" = stills ]; then
  mkdir -p .vs/empty vs-out/stills
  python3 -c 'import http.server,functools,sys
class H(http.server.SimpleHTTPRequestHandler):
    def log_message(*a): pass
s=http.server.ThreadingHTTPServer(("127.0.0.1",0),functools.partial(H,directory=".vs/empty"));open(".vs/port","w").write(str(s.server_port));s.serve_forever()' > /dev/null &
  SRV=$!; sleep 1; SITE="-uiTestingSiteAt $(cat .vs/port)"
  xcrun simctl install "$SIM" "$APP" > /dev/null
  xcrun simctl launch "$SIM" $ID $BASIC $SITE > /dev/null; sleep 6; xcrun simctl terminate "$SIM" $ID > /dev/null
  for at in 0 300 600 900 1200 1500 1900 2100 2200 2300 2400 2480 2520 2535 2560; do
    SIMCTL_CHILD_AM_AT=$at xcrun simctl launch "$SIM" $ID $BASIC $SITE -uiTestingForce OPENING > /dev/null; sleep 4
    xcrun simctl io "$SIM" screenshot "vs-out/stills/at-$at.png" > /dev/null
    xcrun simctl terminate "$SIM" $ID > /dev/null
  done
  xcrun simctl launch "$SIM" $ID $BASIC $SITE > /dev/null; sleep 5; xcrun simctl io "$SIM" screenshot vs-out/stills/home.png > /dev/null; xcrun simctl terminate "$SIM" $ID > /dev/null
  for n in 1 2; do
    xcrun simctl io "$SIM" recordVideo --codec h264 --force "vs-out/opening-$n.mp4" > /dev/null & REC=$!
    sleep 2; xcrun simctl launch "$SIM" $ID $BASIC $SITE -uiTestingForce OPENING > /dev/null; sleep 7
    kill -INT $REC; wait $REC; xcrun simctl terminate "$SIM" $ID > /dev/null
  done
  echo "VS stills $(ls vs-out/stills | wc -l | tr -d ' ')"
  [ "$1" = stills ] || for round in 1 2; do for which in old new; do
    [ "$(date +%s)" -lt "$END" ] || break
    at="$APP"; [ $which = new ] || at="old/$APP"
    xcrun simctl install "$SIM" "$at" > /dev/null; sleep 2
    for k in 0 1 2 3 4 5; do                          # the first after an install is not counted
      rm -f .vs/clock; ( xcrun simctl launch --stdout="$W/.vs/clock" --terminate-running-process "$SIM" $ID $BASIC $SITE -uiTestingForce OPENING > /dev/null ); sleep 7
      [ $k = 0 ] || echo "VS clock $which $(grep AMCLOCK .vs/clock | cut -d' ' -f2,3 | tr '\n' ' ')" | tee -a vs-out/clock.txt
      xcrun simctl terminate "$SIM" $ID > /dev/null; sleep 1
    done
  done; done
  kill $SRV
  exit 0
fi
for d in com.apple.Preferences com.apple.keyboard.preferences; do xcrun simctl spawn "$SIM" defaults write $d DidShowContinuousPathIntroduction -bool true > /dev/null; done
mkdir -p .vs/att
go() {   # go NAME FAULT TESTS...
  n="$1"; fault="$2"; shift 2; SEL=(); for s in "$@"; do SEL+=("-only-testing:ArtificialMindsUITests/$s"); done
  left=$(( END - $(date +%s) )); [ "$left" -gt 40 ] || { echo "VS no time for $n"; worst=1; return; }
  TEST_RUNNER_AM_FAULT="$fault" perl -e 'alarm shift; exec @ARGV' "$left" xcodebuild test-without-building -project ArtificialMinds.xcodeproj \
    -scheme ArtificialMinds -destination "id=$SIM" -derivedDataPath DerivedData -resultBundlePath ".vs/$n.xcresult" \
    -test-timeouts-enabled YES -maximum-test-execution-time-allowance 180 -default-test-execution-time-allowance 180 -collect-test-diagnostics never "${SEL[@]}" > ".vs/$n.log" 2>&1 < /dev/null
  rc=$?; [ "$rc" = 0 ] || worst="$rc"; echo "VS $n rc=$rc, $(( $(date +%s) - T0 )) s"
  { grep -E "^FINGER |^Test Case .*(passed|failed|skipped)|: error: |Executed [0-9]+ test|Restarting after" ".vs/$n.log" || true; } | cut -c1-700
  mkdir -p ".vs/att/$n"; xcrun xcresulttool export attachments --path ".vs/$n.xcresult" --output-path ".vs/att/$n" > /dev/null
  python3 -I .github/h24/shots.py ".vs/att/$n" "vs-out/pictures-$n"
}
if [ "$1" = shots ]; then go shots "" DuoStills; exit 0; fi
if [ "$1" = again ]; then go turn turn OpeningTests; exit 0; fi
if [ "$1" = faults ]; then
  for f in release warm swallow turn; do go "$f" "$f" OpeningTests; done
  exit 0
fi
go main "" OpeningTests
exit "$worst"
