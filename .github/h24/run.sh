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
  APP=DerivedData/Build/Products/Release-iphonesimulator/ArtificialMinds.app; BASIC="-uiTesting -uiTestingForgetPlace -introDismissed YES"
  for round in 1 2; do for which in old new; do
    at="$APP"; [ $which = new ] || at="old/$APP"
    xcrun simctl install "$SIM" "$at" > /dev/null; sleep 3
    for k in 0 1 2 3 4 5 6; do                          # the first after an install is not counted
      rm -f .vs/clock; xcrun simctl launch --stdout="$W/.vs/clock" --terminate-running-process "$SIM" $ID $BASIC $SITE -uiTestingForce OPENING > /dev/null; sleep 6
      n="$which"; [ $k != 0 ] || n="first-$which"
      echo "VS clock $n $(grep AMCLOCK .vs/clock | cut -d' ' -f2,3 | tr '\n' ' ')"
      xcrun simctl terminate "$SIM" $ID > /dev/null; sleep 1
    done
  done; done
  for n in 1 2; do
    xcrun simctl io "$SIM" recordVideo --codec h264 --force "vs-out/opening-$n.mp4" > /dev/null & REC=$!
    sleep 2; xcrun simctl launch "$SIM" $ID $BASIC $SITE -uiTestingForce OPENING > /dev/null; sleep 6
    kill -INT $REC; wait $REC; xcrun simctl terminate "$SIM" $ID > /dev/null
  done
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
    -test-timeouts-enabled YES -maximum-test-execution-time-allowance 180 -default-test-execution-time-allowance 180 -collect-test-diagnostics ${DIAG:-never} "${SEL[@]}" > ".vs/$n.log" 2>&1 < /dev/null
  rc=$?; [ "$rc" = 0 ] || worst="$rc"; echo "VS $n rc=$rc, $(( $(date +%s) - T0 )) s"
  { grep -E "^FINGER |^Test Case .*(passed|failed|skipped)|: error: |Executed [0-9]+ test|Restarting after" ".vs/$n.log" || true; } | cut -c1-700
  mkdir -p ".vs/att/$n"; xcrun xcresulttool export attachments --path ".vs/$n.xcresult" --output-path ".vs/att/$n" > /dev/null
  python3 -I .github/h24/shots.py ".vs/att/$n" "vs-out/pictures-$n"
}
A=OpeningTests/testItPlaysOnceOnAColdLaunchToHomeAndNotOtherwise; B=OpeningTests/testWhateverTheReaderDoesEndsItAtOnce
case "$1" in
  early) DIAG=on-failure; for t in testEarlyWith testEarlyWithout; do go "$t" "" DuoStills/$t; mkdir -p ".vs/dg$t"; xcrun xcresulttool export diagnostics --path ".vs/$t.xcresult" --output-path ".vs/dg$t" > /dev/null; find ".vs/dg$t" -name "*.ips" | wc -l | sed 's/^/VS reports/'; python3 -I .github/h24/crash.py ".vs/dg$t"; xcrun simctl spawn "$SIM" log show --last 6m --style compact --predicate 'process == "runningboardd" AND eventMessage CONTAINS "artificial-minds.app" AND (eventMessage CONTAINS "termination" OR eventMessage CONTAINS "exited" OR eventMessage CONTAINS "crash")' | grep -oE "(termination|terminat|exited|crash|0x[0-9a-f]{8})[^/]{0,160}" | sort | uniq -c | sort -rn | head -14 | sed 's/^/CRASH log /'; done; exit 0;;
  crash) DIAG=on-failure; for n in 1 2 3; do go "crash$n" "" $A; mkdir -p ".vs/dg$n"; xcrun xcresulttool export diagnostics --path ".vs/crash$n.xcresult" --output-path ".vs/dg$n" > /dev/null; find ".vs/dg$n" -name "*.ips" | wc -l | sed 's/^/VS reports/'; python3 -I .github/h24/crash.py ".vs/dg$n"; done; exit 0;;
  shots) go shots "" DuoStills; exit 0;;
  faults) for f in release warm leave address; do go "$f" "$f" $A; done; for f in swallow turn; do go "$f" "$f" $B; done; exit 0;;
  padfaults) for f in scroll key; do go "$f" "$f" $B; done; exit 0;;
esac
go main "" OpeningTests
exit "$worst"
