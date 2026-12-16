#!/bin/bash
# Step 6 shell fixer (temporary): one device's tests with a screen video around them, then the frames read.
# Usage: run-device.sh KEY "Simulator name" "test list (space separated -only-testing names)"
KEY="$1"; NAME="$2"; TESTS="$3"
set -o pipefail
OUT="$RESULTS/$KEY"; mkdir -p "$OUT/frames"
ID="$(python3 - "$NAME" <<'PY'
import json, re, subprocess, sys
name = sys.argv[1]
d = json.loads(subprocess.check_output(["xcrun", "simctl", "list", "--json"]))
for rt, xs in d["devices"].items():
    for x in xs:
        if "iOS" in rt and x.get("isAvailable") and x["name"] == name:
            print(x["udid"]); raise SystemExit
types = [t for t in d["devicetypes"] if t["name"] == name]
rts = sorted([r for r in d["runtimes"] if r.get("isAvailable") and r["name"].startswith("iOS")
              and types and any(s.get("identifier") == types[0]["identifier"] for s in r.get("supportedDeviceTypes", []))],
             key=lambda r: [int(x) for x in re.findall(r"\d+", r["version"])], reverse=True)
if types and rts:
    print(subprocess.check_output(["xcrun", "simctl", "create", name, types[0]["identifier"], rts[0]["identifier"]], text=True).strip())
PY
)"
echo "S6SHELL device $KEY: $NAME $ID"
[ -n "$ID" ] || exit 1
xcrun simctl shutdown all >/dev/null 2>&1 || true
xcrun simctl boot "$ID" || true
xcrun simctl bootstatus "$ID" -b >/dev/null
xcrun simctl spawn "$ID" defaults write com.apple.Preferences DidShowContinuousPathIntroduction -bool true || true
xcrun simctl spawn "$ID" defaults write com.apple.keyboard.preferences DidShowContinuousPathIntroduction -bool true || true
now() { perl -MTime::HiRes=time -e 'printf "%.3f", time'; }
( xcrun simctl io "$ID" recordVideo --codec=hevc --force "$OUT/screen.mp4" 2>&1 | while IFS= read -r l; do echo "$(now) $l"; done > "$OUT/rec.log" ) &
for i in $(seq 1 60); do grep -q -i "started" "$OUT/rec.log" 2>/dev/null && break; sleep 0.25; done
START="$(grep -i -m1 "started" "$OUT/rec.log" | cut -d' ' -f1)"
echo "S6SHELL video start $START"
ONLY=""; for t in $TESTS; do ONLY="$ONLY -only-testing:ArtificialMindsUITests/$t"; done
TEST_RUNNER_AM_DEVICE="$KEY" TEST_RUNNER_AM_DIAG=1 xcodebuild test-without-building \
  -project ArtificialMinds.xcodeproj -scheme ArtificialMinds -destination "id=$ID" \
  -derivedDataPath "$DERIVED" -resultBundlePath "$OUT/tests.xcresult" $ONLY > "$OUT/test.log" 2>&1
RC=$?
pkill -INT -f "recordVideo.*$OUT/screen.mp4" || true
for i in $(seq 1 40); do pgrep -f "recordVideo.*$OUT/screen.mp4" >/dev/null || break; sleep 0.5; done
grep -E "S6SHELL\||FLOW\||S4SHELL\|" "$OUT/test.log" | grep -v "S6SHELL|mark" | cut -c1-1500
grep -E "Test Case .*(passed|failed|skipped)|error: -\[|XCTAssert" "$OUT/test.log" | cut -c1-400 | head -80
grep -h "S6SHELL|mark|" "$OUT/test.log" | sed 's/.*S6SHELL|mark|//' | sort -u > "$OUT/marks.txt"
echo "S6SHELL marks:"; cat "$OUT/marks.txt"
ls -l "$OUT/screen.mp4" 2>&1
"$RUNNER_TEMP/s6s-frames" "$OUT/screen.mp4" "${START:-0}" "$OUT/marks.txt" "$OUT/frames" 8 3 2>&1 | cut -c1-5000 | tee "$OUT/frames.txt"
echo "S6SHELL tests rc=$RC"
grep -q "GATE .* FAIL" "$OUT/frames.txt" && { echo "::error::$KEY: a search landing showed more than one blank frame in a row"; RC=1; }
exit $RC
