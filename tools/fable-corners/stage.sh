# One stage of the corner run: the device and tests on the line "<stage> <device> <tests>" of run.txt.
read -r n key tests <<< "$(grep "^$1 " tools/fable-corners/run.txt)"
OUT="corner-out/$n"; mkdir -p "$OUT/shots"
LEFT=$(( JOB_T0 + 345 * 60 - $(date +%s) )); [ "$LEFT" -gt 4200 ] && LEFT=4200
[ "$LEFT" -gt 300 ] || { echo "CORNER stage $n: no time left" | tee "$OUT/log.txt"; exit 0; }
id="$(cat ".corner/$key")"
for k in iphone ipad; do [ "$k" = "$key" ] || xcrun simctl shutdown "$(cat ".corner/$k")" > /dev/null 2>&1 || true; done
xcrun simctl boot "$id" > /dev/null 2>&1 || true
xcrun simctl bootstatus "$id" -b > /dev/null 2>&1
for d in com.apple.Preferences com.apple.keyboard.preferences; do xcrun simctl spawn "$id" defaults write "$d" DidShowContinuousPathIntroduction -bool true || true; done
sel=""; for t in $tests; do sel="$sel -only-testing:ArtificialMindsUITests/$t"; done
perl -e 'alarm shift; exec @ARGV' "$LEFT" xcodebuild test-without-building -project ArtificialMinds.xcodeproj -scheme ArtificialMinds \
  -destination "id=$id" -derivedDataPath "$PWD/DerivedData" -resultBundlePath "$PWD/.corner/$n.xcresult" \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 1800 -maximum-test-execution-time-allowance 1800 $sel > .corner/raw.log 2>&1
code=$?
grep -E "^CORNER|Test Case .*(passed|failed|skipped)|error: |Executed [0-9]+ test|TEST EXECUTE" .corner/raw.log | cut -c1-1500 | tee "$OUT/log.txt"
xcrun xcresulttool export attachments --path ".corner/$n.xcresult" --output-path "$OUT/shots" > /dev/null 2>&1 || true
exit "$code"
