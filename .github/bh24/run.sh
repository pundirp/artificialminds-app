#!/bin/bash
# Temporary. run.sh KIND: pictures (stills, films, launch times) or tests or faults, on the simulator of .vs/sim.txt.
exec 2> /dev/null
set +e
SIM="$(cat .vs/sim.txt)"; W="$PWD"; END=$(( T0 + 25 * 60 )); worst=0; ID=org.artificial-minds.app
APP=DerivedData/Build/Products/Debug-iphonesimulator/ArtificialMinds.app
for d in com.apple.Preferences com.apple.keyboard.preferences; do xcrun simctl spawn "$SIM" defaults write $d DidShowContinuousPathIntroduction -bool true > /dev/null; done
mkdir -p .vs/att
go() {   # go NAME FAULT TESTS...
  n="$1"; fault="$2"; shift 2; SEL=(); for s in "$@"; do SEL+=("-only-testing:ArtificialMindsUITests/$s"); done
  left=$(( END - $(date +%s) )); [ "$left" -gt 40 ] || { echo "VS no time for $n"; worst=1; return; }
  TEST_RUNNER_AM_FAULT="$fault" perl -e 'alarm shift; exec @ARGV' "$left" xcodebuild test-without-building -project ArtificialMinds.xcodeproj \
    -scheme ArtificialMinds -destination "id=$SIM" -derivedDataPath DerivedData -resultBundlePath ".vs/$n.xcresult" \
    -test-timeouts-enabled YES -maximum-test-execution-time-allowance 180 -default-test-execution-time-allowance 180 -collect-test-diagnostics never "${SEL[@]}" > ".vs/$n.log" 2>&1 < /dev/null
  rc=$?; [ "$rc" = 0 ] || worst="$rc"; echo "VS $n rc=$rc, $(( $(date +%s) - T0 )) s"
  { grep -E "^FINGER |^Test Case .*(passed|failed|skipped)|: error: |Executed [0-9]+ test|Restarting after" ".vs/$n.log" || true; } | cut -c1-3000
  mkdir -p ".vs/att/$n"; xcrun xcresulttool export attachments --path ".vs/$n.xcresult" --output-path ".vs/att/$n" > /dev/null
  python3 -I .github/bh24/shots.py ".vs/att/$n" "vs-out/pictures-$n"
}
go address "" BreakOpeningTests/testAnAddressStartsTheAppAfterAQuit
go away "" BreakOpeningTests/testAwayInTheMiddle
if [ "$1" = ipad ]; then go sidebar "" BreakOpeningTests/testTheSidebarStandsOpen; else go largest "" BreakOpeningTests/testTheLargestText; fi
xcrun simctl spawn "$SIM" defaults write com.apple.Accessibility ReduceMotionEnabled -bool true > /dev/null
xcrun simctl shutdown "$SIM" > /dev/null; xcrun simctl boot "$SIM" > /dev/null; perl -e 'alarm shift; exec @ARGV' 160 xcrun simctl bootstatus "$SIM" -b > /dev/null; sleep 8
go still "" BreakOpeningTests/testTheSystemsReduceMotion
exit "$worst"
