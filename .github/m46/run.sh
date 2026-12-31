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
    only=(); for t in $(cat ".gate/tests-$n.txt"); do only+=("-only-testing:ArtificialMindsUITests/$t"); done
    out="$root/m46-out/$short"; mkdir -p "$out"
    TEST_RUNNER_M46_OUT="$out" perl -e 'alarm shift; exec @ARGV' 1200 \
      xcodebuild test-without-building -xctestrun "$plan" -destination "id=$id" -derivedDataPath "$root/.gate/d-$short" \
      -collect-test-diagnostics never "${only[@]}" > ".gate/$short.log" 2>&1
    echo "M46 $short ended with $?"
    echo "M46 $short holds: $(xcrun simctl pbpaste "$id" | cut -c1-200)"
    find "$HOME/Library/Developer/CoreSimulator/Devices/$id/data" -name "Bookmarks*.db" 2> /dev/null | while read -r db; do
      cp "$db" ".gate/$short.db"; for x in wal shm; do [ ! -f "$db-$x" ] || cp "$db-$x" ".gate/$short.db-$x"; done
      sqlite3 ".gate/$short.db" "select title || ' | ' || url from bookmarks where url like '%minds%'" | sed "s/^/M46 $short reading list: /"
    done
    grep -hE "^Test Case .*(passed|failed)|: error: |FINGER" ".gate/$short.log" | sed "s/^/$short /" | cut -c1-420
  ) < /dev/null &
done < .gate/sims.txt
for j in $(jobs -p); do [ "$j" = "$sites" ] || wait "$j"; done
kill "$sites"
