#!/bin/bash
# Scratch. run.sh TAG: builds the tree in the folder TAG and plays the look on each simulator.
exec 2> /dev/null
tag="$1"; root="$PWD"; cd "$tag" || exit 1
cp "$root/.gate/M27Look.swift" UITests/
sed -i '' 's/messageRoute: MessageRoute = .safari/messageRoute: MessageRoute = .inApp/' App/Support/Provisional.swift
BIN="$(sh tools/install-xcodegen.sh)"
"$BIN/xcodegen" generate --spec project.yml > "$root/.gate/gen-$tag.log" || { echo "M27 $tag no project"; exit 1; }
read -r _ FIRST < "$root/.gate/sims.txt"
xcodebuild build-for-testing -project ArtificialMinds.xcodeproj -scheme ArtificialMinds -destination "id=$FIRST" \
  -derivedDataPath "$root/DD-$tag" -enableCodeCoverage NO COMPILER_INDEX_STORE_ENABLE=NO CODE_SIGNING_ALLOWED=NO > "$root/.gate/build-$tag.log" 2>&1
echo "M27 build $tag ended with $?"
grep -E "error:" "$root/.gate/build-$tag.log" | sort -u | head -20
cd "$root"; plan="$(ls "DD-$tag"/Build/Products/*.xctestrun | head -1)"
while read -r short id; do
  (
    out="$root/m27-out/$short"; mkdir -p "$out"
    TEST_RUNNER_M27_OUT="$out" TEST_RUNNER_M27_TAG="$tag" perl -e 'alarm shift; exec @ARGV' 620 \
      xcodebuild test-without-building -xctestrun "$plan" -destination "id=$id" -derivedDataPath "$root/.gate/d-$short-$tag" \
      -collect-test-diagnostics never -only-testing:ArtificialMindsUITests/M27Look/testLargeText -only-testing:ArtificialMindsUITests/M27Look/testStill > ".gate/$short-$tag.log" 2>&1
    echo "M27 $short $tag ended with $?"
    grep -hE "^Test Case .*(passed|failed)|: error: |^M27 " ".gate/$short-$tag.log" | cut -c1-500
  ) < /dev/null &
done < .gate/sims.txt
wait
