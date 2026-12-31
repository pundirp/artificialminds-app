#!/bin/bash
# Scratch. run.sh TAG: builds the tree in the folder TAG and plays the look on each simulator.
exec 2> /dev/null
tag="$1"; root="$PWD"; cd "$tag" || exit 1
cp "$root/.gate/M39Look.swift" "$root/.gate/AMLookPose.m" UITests/
BIN="$(sh tools/install-xcodegen.sh)"
"$BIN/xcodegen" generate --spec project.yml > "$root/.gate/gen-$tag.log" || { echo "M39 $tag no project"; exit 1; }
read -r _ FIRST < "$root/.gate/sims.txt"
xcodebuild build-for-testing -project ArtificialMinds.xcodeproj -scheme ArtificialMinds -destination "id=$FIRST" \
  -derivedDataPath "$root/DD-$tag" -enableCodeCoverage NO COMPILER_INDEX_STORE_ENABLE=NO CODE_SIGNING_ALLOWED=NO > "$root/.gate/build-$tag.log" 2>&1
echo "M39 build $tag ended with $?"
grep -E "error:" "$root/.gate/build-$tag.log" | sort -u | head -20
cd "$root"; plan="$(ls "DD-$tag"/Build/Products/*.xctestrun | head -1)"
only=(); for t in $(cat .gate/tests.txt); do only+=("-only-testing:ArtificialMindsUITests/$t"); done
while read -r short id; do
  (
    play() { # name, turned, opened
      out="$root/m39-out/$1"; mkdir -p "$out"
      TEST_RUNNER_M39_OUT="$out" TEST_RUNNER_M39_TURN="$2" TEST_RUNNER_M39_OPEN="$3" perl -e 'alarm shift; exec @ARGV' 1260 \
        xcodebuild test-without-building -xctestrun "$plan" -destination "id=$id" -derivedDataPath "$root/.gate/d-$1" \
        -collect-test-diagnostics never "${only[@]}" > ".gate/$1.log" 2>&1
      echo "M39 $1 ended with $?"
      grep -hE "^Test Case .*(passed|failed)|: error: |^M39 |the cards stand|at the list's end" ".gate/$1.log" | cut -c1-600
    }
    if [ "$short" = mini ]; then export TEST_RUNNER_AM_STATE=turned; play mini-turned 0 0; else play "$short" 0 0; fi
    for mode in none; do [ "$mode" = open ] && [ "$short" != duo ] && continue; [ "$mode" = side ] && [ "$short" != mini ] && continue; case "$mode" in up) play "$short" 0 0;; side) play "$short-side" 1 0;; open) play "$short-open" 0 1;; esac; done
  ) < /dev/null &
done < .gate/sims.txt
wait
