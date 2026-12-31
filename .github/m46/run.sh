#!/bin/bash
# Scratch. run.sh TAG: builds the tree in the folder TAG and plays the look on each simulator.
exec 2> /dev/null
tag="$1"; root="$PWD"; cd "$tag" || exit 1
cp "$root/.gate/FightTests.swift" UITests/Behaviours/
BIN="$(sh tools/install-xcodegen.sh)"
"$BIN/xcodegen" generate --spec project.yml > "$root/.gate/gen-$tag.log" || { echo "M46 $tag no project"; exit 1; }
read -r _ FIRST < "$root/.gate/sims.txt"
xcodebuild build-for-testing -project ArtificialMinds.xcodeproj -scheme ArtificialMinds -destination "id=$FIRST" \
  -derivedDataPath "$root/DD-$tag" -enableCodeCoverage NO COMPILER_INDEX_STORE_ENABLE=NO CODE_SIGNING_ALLOWED=NO > "$root/.gate/build-$tag.log" 2>&1
echo "M46 build $tag ended with $?"
grep -E "error:" "$root/.gate/build-$tag.log" | sort -u | head -20
cd "$root"; plan="$(ls "DD-$tag"/Build/Products/*.xctestrun | head -1)"
only=(); for t in $(cat .gate/tests.txt); do only+=("-only-testing:ArtificialMindsUITests/$t"); done
while read -r short id; do
  (
    out="$root/m46-out/$short"; mkdir -p "$out"
    TEST_RUNNER_M46_OUT="$out" perl -e 'alarm shift; exec @ARGV' 1200 \
      xcodebuild test-without-building -xctestrun "$plan" -destination "id=$id" -derivedDataPath "$root/.gate/d-$short" \
      -collect-test-diagnostics never "${only[@]}" > ".gate/$short.log" 2>&1
    echo "M46 $short ended with $?"
    grep -hE "^Test Case .*(passed|failed)|: error: |FIGHT" ".gate/$short.log" | sed "s/^/$short /" | cut -c1-420
  ) < /dev/null &
done < .gate/sims.txt
wait
