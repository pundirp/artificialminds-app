#!/bin/bash
# Scratch. run.sh TAG: builds the tree in the folder TAG and plays the look on each simulator.
exec 2> /dev/null
tag="$1"; root="$PWD"; cd "$tag" || exit 1

BIN="$(sh tools/install-xcodegen.sh)"
"$BIN/xcodegen" generate --spec project.yml > "$root/.gate/gen-$tag.log" || { echo "M46 $tag no project"; exit 1; }
read -r _ FIRST < "$root/.gate/sims.txt"
xcodebuild build-for-testing -project ArtificialMinds.xcodeproj -scheme ArtificialMinds -destination "id=$FIRST" \
  -derivedDataPath "$root/DD-$tag" -enableCodeCoverage NO COMPILER_INDEX_STORE_ENABLE=NO CODE_SIGNING_ALLOWED=NO > "$root/.gate/build-$tag.log" 2>&1
echo "M46 build $tag ended with $?"
grep -E "error:" "$root/.gate/build-$tag.log" | sort -u | head -20
cd "$root"; plan="$(ls "DD-$tag"/Build/Products/*.xctestrun | head -1)"
(cd "$tag" && exec python3 Tests/full/servers.py "$root/.gate/sites" < /dev/null > /dev/null) & sites=$!
for _ in $(seq 60); do [ ! -f .gate/sites/ports.env ] || break; sleep 1; done
while IFS="=" read -r name port; do export "TEST_RUNNER_$name=$port"; done < .gate/sites/ports.env
n=0
while read -r kind id; do
  n=$((n+1)); short="$kind$n"
  (
    out="$root/m46-out/$short"; mkdir -p "$out"
    xcrun simctl spawn "$id" log stream --style compact --predicate 'eventMessage CONTAINS "org.artificial-minds.app"' > ".gate/$short.system" 2> /dev/null < /dev/null & system=$!
    python3 "$tag/Tests/gate/stalls.py" ".gate/$short.log" "$id" "$out/stalls" < /dev/null > /dev/null & stalls=$!
    TEST_RUNNER_M46_OUT="$out" perl -e 'alarm shift; exec @ARGV' 1260 \
      xcodebuild test-without-building -xctestrun "$plan" -destination "id=$id" -derivedDataPath "$root/.gate/d-$short" -test-iterations 9 \
      -test-timeouts-enabled YES -maximum-test-execution-time-allowance 180 -default-test-execution-time-allowance 180 \
      -collect-test-diagnostics never -only-testing:ArtificialMindsUITests/SpokenTests/testSearchSaysHowManyResultsItFound > ".gate/$short.log" 2>&1
    echo "M46 $short ended with $?"
    kill "$system" "$stalls"
    grep -hE "^Test Case .*(passed|failed)|: error: |FINGER" ".gate/$short.log" | sed "s/^/$short /" | cut -c1-420
    grep -B80 ": error: " ".gate/$short.log" | python3 "$tag/Tests/gate/scrub.py" | cut -c1-300 > "$out/steps.txt"
    grep -iE "terminat|exited|exit reason|jetsam|watchdog|killed|died|crash" ".gate/$short.system" | python3 "$tag/Tests/gate/scrub.py" | sed -E 's#/(private/)?(var|Users)/[^ ]*#FOLDER#g' | cut -c1-400 > "$out/system.txt"
    if grep -q ": error: " ".gate/$short.log"; then
      tail -60 "$out/steps.txt" | sed "s/^/$short step /"
      tail -90 "$out/system.txt" | sed "s/^/$short system /"
    fi
    echo "$short system lines $(wc -l < "$out/system.txt")"
    tail -3 "$out/system.txt" | sed "s/^/$short last /"
  ) < /dev/null &
done < .gate/sims.txt
for j in $(jobs -p); do [ "$j" = "$sites" ] || wait "$j"; done
kill "$sites"
