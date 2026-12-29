#!/bin/bash
# Runs one simulator's lists of screen tests, one after the other. Called by mac.yml alone:
#   run_tests.sh NUMBER SIMULATOR TRIES END
# A list is .gate/tests-<what>.<number>.txt, where <what> is a place of the tree (se, or se-turned) or a round of planted
# faults (se-round2). TRIES: 2 (a pass on the second try is called flaky), 1 for planted faults. END: when all must be over,
# in seconds since 1970. Prints fixed words alone. .gate/<number>.rc holds the worst exit status.
exec 2> /dev/null
slot="$1"; id="$2"; tries="$3"; end="$4"; worst=0
plan="$(ls DerivedData/Build/Products/*.xctestrun | head -1)"
again=""

if [ "$LEVEL" = full ]; then                      # a few tests of the full run need a made-up site on this machine
  python3 Tests/full/servers.py ".gate/sites-$slot" < /dev/null > /dev/null &
  sites=$!
  for _ in $(seq 60); do [ ! -f ".gate/sites-$slot/ports.env" ] || break; sleep 1; done
  while IFS="=" read -r name port; do export "TEST_RUNNER_$name=$port"; done < ".gate/sites-$slot/ports.env"
fi

# Scratch: the app of build 65 comes first on this simulator, starts once with each kept list, and the tests then put the new app over it.
if cat .gate/tests-*."$slot".txt | grep -q testUpdate; then
  (
    old="$PWD/.gate/old"; bin="$(sh tools/install-xcodegen.sh)"; rm -rf "$old"; mkdir -p "$old"
    git -C "$old" init -q . && git -C "$old" fetch -q --depth 1 https://github.com/pundirp/artificialminds-app.git d01942d08087e6e37166c8b44878edfc470cce50
    git -C "$old" checkout -q FETCH_HEAD && cd "$old" && "$bin/xcodegen" generate --spec project.yml &&
    xcodebuild build -project ArtificialMinds.xcodeproj -scheme ArtificialMinds -configuration Debug -destination "id=$id" -derivedDataPath "$old/dd" -enableCodeCoverage NO COMPILER_INDEX_STORE_ENABLE=NO CODE_SIGNING_ALLOWED=NO
  ) > .gate/old.log 2>&1
  echo "GATE the old app: $(ls -d .gate/old/dd/Build/Products/*/*.app | wc -l) app(s) made"
  app="$(ls -d .gate/old/dd/Build/Products/Debug-iphonesimulator/*.app | grep -v -i test | head -1)"; [ -d "$app" ] || app=""
  [ -n "$app" ] && echo "GATE the old app is built" || { echo "GATE the old app is not built"; { grep -iE "error|fatal|not found" .gate/old.log | sort -u | head -6; echo ---; tail -4 .gate/old.log; ls .gate/old | head -20 | tr '\n' ' '; } | cut -c1-300 | python3 Tests/gate/scrub.py; }
  name="$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$app/Info.plist")"
  xcrun simctl install "$id" "$app" && echo "GATE the old app is on the simulator"
  n=0
  for v in older equal newer; do
    n=$((n+1)); key="0000000$n-0000-4000-8000-000000000000"
    curl -s --noproxy 127.0.0.1 "http://127.0.0.1:$TEST_RUNNER_AM_SITE_PORT/__am/use?v=$v" > /dev/null
    SIMCTL_CHILD_AM_SITE_TEST_ID="$key" xcrun simctl launch "$id" "$name" -uiTesting -uiTestingRestore -uiTestingSiteAt "$TEST_RUNNER_AM_SITE_PORT" > /dev/null && echo "GATE the old app has started with the list $v"
    sleep 14
    xcrun simctl terminate "$id" "$name" > /dev/null
    kept="$(xcrun simctl get_app_container "$id" "$name" data)/tmp/site-test-$key/Library/Application Support/ArtificialMinds/index/index.json"
    echo "GATE the old app kept its list: without $(python3 -I -c "import json,sys; a={p['id'] for p in json.load(open(sys.argv[1]))['pieces']}; print(sorted({'5','6b','7','8','9'}-a))" "$kept")"
  done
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
    -test-timeouts-enabled YES -maximum-test-execution-time-allowance 480 -default-test-execution-time-allowance 480 -collect-test-diagnostics never \
    $(cat "$list") > ".gate/$name.log" 2>&1
  rc=$?; ran=1
  kill "$watch"
  [ "$rc" = 0 ] || worst="$rc"
done
[ "$ran" = 1 ] || { echo "GATE no list of tests for simulator $slot"; worst=1; }
[ -z "$sites" ] || kill "$sites"
echo "$worst" > ".gate/$slot.rc"
