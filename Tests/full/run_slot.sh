#!/bin/bash
# Runs one simulator's share of a job of the full run, one call of the test tool after the other. Called by full-mac.yml alone:
#   run_slot.sh SLOT SIMULATOR END
# SLOT: the job's number and the simulator's, as 07-1. END: when all must be over, in seconds since 1970. Prints nothing.
# .gate/<slot>.rc holds the worst exit status. A test that fails is tried once more, and the summary calls a pass on the
# second try flaky. When the time is over the tool is asked to stop (it then writes down what it has) before it is ended.
exec > /dev/null 2>&1
slot="$1"; id="$2"; end="$3"; worst=0; ran=0
plan="$(ls DerivedData/Build/Products/*.xctestrun | head -1)"
python3 Tests/full/servers.py ".gate/servers-$slot" < /dev/null &
servers=$!
for _ in $(seq 60); do [ -f ".gate/servers-$slot/ports.env" ] && break; sleep 1; done
[ -f ".gate/servers-$slot/ports.env" ] || worst=1          # the tests that need a made-up site then fail or skip, and are seen

for list in .gate/part-"$slot"-*.txt; do
  # With an empty list xcodebuild would run every test there is.
  [ -s "$list" ] || continue
  tag="$(basename "$list" .txt)"; tag="${tag#part-}"
  left=$(( end - $(date +%s) ))
  [ "$left" -gt 45 ] || { worst=1; break; }
  (
    # shellcheck disable=SC1090
    . "${list%.txt}.env"
    export TEST_RUNNER_AM_STATE="$AM_STATE"
    [ -z "$PLANTS" ] || export TEST_RUNNER_AM_PLANT_ROUND=1
    if [ "$OLD" = yes ]; then
      # The older tests skip unless these are set, or then ask the live site. Every one of them runs here.
      while IFS="=" read -r name port; do export "TEST_RUNNER_$name=$port"; done < ".gate/servers-$slot/ports.env"
      mkdir -p ".gate/s7-$tag"
      export TEST_RUNNER_AM_DEVICE="$AM_DEVICE" TEST_RUNNER_AM_DIAG=1 TEST_RUNNER_AM_WAYS=1 TEST_RUNNER_HUNT_CELL="$AM_DEVICE" TEST_RUNNER_S7_OUT="$PWD/.gate/s7-$tag"
      most=900
    else
      most=180
    fi
    # shellcheck disable=SC2046
    exec perl -e '$SIG{INT} = "DEFAULT"; exec @ARGV' xcodebuild test-without-building -xctestrun "$plan" -destination "id=$id" -derivedDataPath "$PWD/.gate/derived-$slot" \
      -resultBundlePath "$PWD/.gate/$tag.xcresult" -retry-tests-on-failure -test-iterations 2 \
      -test-timeouts-enabled YES -maximum-test-execution-time-allowance "$most" -default-test-execution-time-allowance "$most" -collect-test-diagnostics never \
      $(cat "$list") > ".gate/log-$tag.log" 2>&1
  ) &
  tool=$!
  while kill -0 "$tool" && [ "$(date +%s)" -lt "$end" ]; do sleep 2; done
  if kill -0 "$tool"; then
    kill -INT "$tool"
    for _ in $(seq 25); do kill -0 "$tool" || break; sleep 1; done
    kill -9 "$tool"; worst=1
  fi
  wait "$tool"; rc=$?; ran=1
  [ "$rc" = 0 ] || worst="$rc"
done
[ "$ran" = 1 ] || worst=1
kill "$servers"
echo "$worst" > ".gate/$slot.rc"
