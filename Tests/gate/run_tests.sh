#!/bin/bash
# Runs one simulator's lists of screen tests, one after the other. Called by mac.yml alone:
#   run_tests.sh NUMBER SIMULATOR TRIES END
# A list is .gate/tests-<what>.<number>.txt, where <what> is a place of the tree (se, or se-turned) or a round of planted
# faults (se-round2). TRIES: 2 (a pass on the second try is called flaky), 1 for planted faults. END: when all must be over,
# in seconds since 1970. Prints fixed words alone. .gate/<number>.rc holds the worst exit status.
exec 2> /dev/null
slot="$1"; id="$2"; tries="$3"; end="$4"; worst=0
plan="$(ls DerivedData/Build/Products/*.xctestrun | head -1)"
tries=1      # scratch: each try once
again=""; [ "$tries" = 2 ] && again="-retry-tests-on-failure -test-iterations 2"

if [ "$LEVEL" = full ]; then                      # a few tests of the full run need a made-up site on this machine
  python3 Tests/full/servers.py ".gate/sites-$slot" < /dev/null > /dev/null &
  sites=$!
  for _ in $(seq 60); do [ ! -f ".gate/sites-$slot/ports.env" ] || break; sleep 1; done
  while IFS="=" read -r name port; do export "TEST_RUNNER_$name=$port"; done < ".gate/sites-$slot/ports.env"
fi

ran=0
for list in .gate/tests-*."$slot".txt; do
  # With an empty list xcodebuild would run every test there is.
  [ -s "$list" ] || continue
  name="$(basename "$list" .txt)"; name="${name#tests-}"
  what="${name%."$slot"}"; round="${what#*-round}"; [ "$round" != "$what" ] || round=""
  state="${what#*-}"; [ "$state" != "$what" ] && [ -z "$round" ] || state=""
  left=$(( end - $(date +%s) ))
  [ "$left" -gt 30 ] || { worst=1; break; }
  python3 Tests/gate/stalls.py ".gate/$name.log" "$id" "gate-out/stalls-$name" < /dev/null > /dev/null &      # what stood still, when a test hangs
  watch=$!
  # shellcheck disable=SC2046,SC2086
  TEST_RUNNER_AM_PLANT_ROUND="$round" TEST_RUNNER_AM_STATE="$state" perl -e 'alarm shift; exec @ARGV' "$left" \
    xcodebuild test-without-building -xctestrun "$plan" -destination "id=$id" -derivedDataPath "$PWD/.gate/derived-$slot" \
    -resultBundlePath "$PWD/.gate/$name.xcresult" $again \
    -test-timeouts-enabled YES -maximum-test-execution-time-allowance 180 -default-test-execution-time-allowance 180 -collect-test-diagnostics never \
    $(cat "$list") > ".gate/$name.log" 2>&1
  rc=$?; ran=1
  kill "$watch"
  [ "$rc" = 0 ] || worst="$rc"
done
[ "$ran" = 1 ] || { echo "GATE no list of tests for simulator $slot"; worst=1; }
[ -z "$sites" ] || kill "$sites"
echo "$worst" > ".gate/$slot.rc"
