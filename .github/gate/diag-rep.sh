#!/bin/bash
# Gate diagnostic (dd24f65): one repetition of the Part A journey or of step 8, with the app's trace on, the screen
# filmed, the xcresult kept and summarised, and a watchdog that, when step 8 makes no mark for 60 s, shoots the
# simulator's screen and samples the app and the test runner (their main-thread stacks at the stall).
# Usage: diag-rep.sh SIM REP OUTROOT FILTERS LIMIT_SECONDS MAX_ALLOWANCE KEEP_VIDEO
#   FILTERS: S7FJourneyTests methods or classes joined by "+"; MAX_ALLOWANCE: "" for the tests' own allowances, or
#   seconds (xcodebuild's -maximum-test-execution-time-allowance); KEEP_VIDEO: always or stall.
# Needs DERIVED and SCRUB (the log filter) in the environment. Every printed line goes through the filter.
set -u
SIM="$1"; REP="$2"; ROOT="$3"; FILTERS="$4"; LIMIT="$5"; MAXA="$6"; KEEP="$7"
OUT="$ROOT/$REP"; mkdir -p "$OUT/shots" "$OUT/stall"
say() { echo "DIAG $REP $*" | python3 -u "$SCRUB"; }
say "begin $(date -u +%H:%M:%S) filters=$FILTERS"
xcrun simctl boot "$SIM" > /dev/null 2>&1 || true
xcrun simctl bootstatus "$SIM" -b > /dev/null 2>&1 || true
xcrun simctl io "$SIM" recordVideo --codec=h264 --force "$OUT/screen.mp4" > "$OUT/rec.log" 2>&1 &
REC=$!
for i in $(seq 1 150); do grep -qi "recording started" "$OUT/rec.log" 2> /dev/null && break; sleep 0.1; done
python3 -c 'import time; print("%.3f" % time.time())' > "$OUT/video-start.txt"
ONLY=()
IFS='+' read -ra PARTS <<< "$FILTERS"
for p in "${PARTS[@]}"; do ONLY+=("-only-testing:ArtificialMindsUITests/$p"); done
ALLOW=(-test-timeouts-enabled YES -default-test-execution-time-allowance 600)
if [ -n "$MAXA" ]; then ALLOW+=(-maximum-test-execution-time-allowance "$MAXA"); else ALLOW+=(-maximum-test-execution-time-allowance 3600); fi
T0=$(date +%s)
TEST_RUNNER_S7_OUT="$OUT/shots" TEST_RUNNER_S7_PHOTOS=allow TEST_RUNNER_S7_BURST=0 TEST_RUNNER_S7_ARGS="-uiTestingTrace" \
  xcodebuild test-without-building -enableCodeCoverage NO \
  -project ArtificialMinds.xcodeproj -scheme ArtificialMinds -destination "id=$SIM" \
  -derivedDataPath "$DERIVED" -resultBundlePath "$OUT/tests.xcresult" "${ONLY[@]}" "${ALLOW[@]}" \
  > "$OUT/test-raw.log" 2>&1 < /dev/null &
XB=$!

# The watchdog: step 8's last mark older than 60 s while xcodebuild runs.
pidof_sim() {  # the host pid of a simulator process whose launchd label holds $1
  { xcrun simctl spawn "$SIM" launchctl list 2> /dev/null || true; } | awk -v k="$1" 'index($3, k) && $1 ~ /^[0-9]+$/ { print $1; exit }'
}
STALLS=0; LASTCAUGHT=""
while kill -0 $XB 2> /dev/null; do
  if [ $(( $(date +%s) - T0 )) -gt "$LIMIT" ]; then
    say "watchdog: xcodebuild ran past $LIMIT s, stopped"
    kill -TERM $XB 2> /dev/null; sleep 15; kill -9 $XB 2> /dev/null; break
  fi
  M="$OUT/shots/marks.tsv"
  if [ -f "$M" ]; then
    read -r MT ML _ <<< "$(tail -1 "$M")"
    AGE=$(python3 -c "import time,sys; print(int(time.time() - float(sys.argv[1])))" "${MT:-0}" 2> /dev/null || echo 0)
    if [ "${ML#s08-}" != "$ML" ] && [ "$AGE" -ge 60 ] && [ "$LASTCAUGHT" != "$MT" ]; then
      LASTCAUGHT="$MT"; STALLS=$((STALLS + 1))
      S="$OUT/stall/$STALLS"; mkdir -p "$S"
      say "STALL $STALLS: step 8's last mark '$ML' is $AGE s old; shooting and sampling"
      xcrun simctl io "$SIM" screenshot "$S/screen-at-stall.png" > /dev/null 2>&1 || say "screenshot failed"
      APID="$(pidof_sim "UIKitApplication:org.artificial-minds.app[")"
      RPID="$(pidof_sim "xctrunner")"
      say "STALL $STALLS: app pid found: ${APID:+yes} runner pid found: ${RPID:+yes}"
      for pair in "app:$APID" "runner:$RPID"; do
        who="${pair%%:*}"; pid="${pair#*:}"
        [ -n "$pid" ] || continue
        sample "$pid" 5 -file "$S/raw-$who.txt" > /dev/null 2>&1 || true
        if [ -f "$S/raw-$who.txt" ]; then
          python3 "$SCRUB" "$S/raw-$who.txt" > "$S/sample-$who.txt"; rm -f "$S/raw-$who.txt"
          say "STALL $STALLS: $who sample $(wc -l < "$S/sample-$who.txt" | tr -d ' ') lines"
        else
          say "STALL $STALLS: $who sample not taken"
        fi
      done
      C="$(xcrun simctl get_app_container "$SIM" org.artificial-minds.app data 2> /dev/null || true)"
      [ -n "$C" ] && [ -f "$C/Library/Caches/am-trace.txt" ] && python3 "$SCRUB" "$C/Library/Caches/am-trace.txt" > "$S/trace-at-stall.txt"
      sleep 20
      xcrun simctl io "$SIM" screenshot "$S/screen-20s-later.png" > /dev/null 2>&1 || true
    fi
  fi
  sleep 5
done
wait $XB 2> /dev/null; RC=$?
say "test rc=$RC after $(( $(date +%s) - T0 )) s, stalls caught $STALLS"
kill -INT $REC 2> /dev/null; sleep 6; kill -9 $REC 2> /dev/null
echo "$STALLS" > "$OUT/stalls.txt"
{ grep -E "^Test Case .*(passed|failed|skipped)|: error: |\*\* TEST|exceeded|S7F t=" "$OUT/test-raw.log" || true; } | python3 -u "$SCRUB" > "$OUT/test-lines.txt"
rm -f "$OUT/test-raw.log"
{ grep -E "^Test Case|error:|exceeded|\*\* TEST" "$OUT/test-lines.txt" || true; } | cut -c1-400
{ grep -E "test_t08.*(mark|bringIntoView|card|missing|gave up|toHome)" "$OUT/test-lines.txt" || true; } | cut -c1-300 | head -30
# The app's trace for the whole repetition.
C="$(xcrun simctl get_app_container "$SIM" org.artificial-minds.app data 2> /dev/null || true)"
if [ -n "$C" ] && [ -f "$C/Library/Caches/am-trace.txt" ]; then
  python3 "$SCRUB" "$C/Library/Caches/am-trace.txt" > "$OUT/am-trace.txt"
  : > "$C/Library/Caches/am-trace.txt" 2> /dev/null || true
  say "trace lines $(wc -l < "$OUT/am-trace.txt" | tr -d ' '), main-thread stalls of 1 s or more: $(grep -cE 'STALL main thread [0-9]{4,}' "$OUT/am-trace.txt")"
  { grep -E "STALL main thread [0-9]{4,}" "$OUT/am-trace.txt" || true; } | head -10 | cut -c1-300
else
  say "no trace file"
fi
# The xcresult: tests, and for each test that did not pass its last activities and its attachments.
R="$OUT/tests.xcresult"
if [ -d "$R" ]; then
  xcrun xcresulttool get test-results tests --path "$R" 2> /dev/null | python3 "$SCRUB" > "$OUT/tests.json" || true
  python3 - "$OUT/tests.json" > "$OUT/not-passed.txt" <<'PY' || true
import json, sys
try: t = json.load(open(sys.argv[1]))
except Exception: t = {}
def walk(n):
    if n.get("nodeType") == "Test Case" and n.get("result") not in ("Passed", "Skipped"): print(n.get("nodeIdentifier"))
    for c in n.get("children", []) or []: walk(c)
for n in t.get("testNodes", []): walk(n)
PY
  while read -r tid; do
    [ -n "$tid" ] || continue
    safe="$(echo "$tid" | tr -c 'A-Za-z0-9_\n' '_')"
    xcrun xcresulttool get test-results activities --test-id "$tid" --path "$R" 2> /dev/null | python3 "$SCRUB" > "$OUT/activities-$safe.json" || true
    python3 - "$OUT/activities-$safe.json" <<'PY' | python3 -u "$SCRUB" | tee "$OUT/activities-$safe-last.txt" || true
import json, sys
try: a = json.load(open(sys.argv[1]))
except Exception: a = {}
flat = []
def walk(n, d):
    flat.append((d, n.get("startTime"), n.get("title", "")))
    for c in n.get("childActivities", []) or []: walk(c, d + 1)
for run in a.get("testRuns", []) or []:
    for n in run.get("activities", []) or []: walk(n, 0)
print("DIAG activities", len(flat), "; the last 40:")
for d, t, title in flat[-40:]: print("  " * d + ("%.3f " % t if t else "") + title[:240])
PY
    mkdir -p "$OUT/attachments-$safe"
    xcrun xcresulttool export attachments --path "$R" --output-path "$OUT/attachments-$safe" --test-id "$tid" > /dev/null 2>&1 || true
  done < "$OUT/not-passed.txt"
  rm -rf "$R"
fi
# Attachments and samples: text is filtered; files that are neither text nor pictures are dropped.
find "$OUT" -type f \( -path '*attachments-*' \) | while read -r f; do
  case "$f" in
    *.png|*.jpg|*.jpeg|*.heic) : ;;
    *) if file -b --mime "$f" | grep -q "^text/\|json"; then python3 "$SCRUB" "$f" > "$f.s" && mv "$f.s" "$f"; else rm -f "$f"; fi ;;
  esac
done
# A last check: no account path in any text file of this repetition.
if grep -rIl "/Users/" "$OUT" > /dev/null 2>&1; then
  grep -rIl "/Users/" "$OUT" | while read -r f; do sed -i '' -E 's#/Users/[^/ ]+#/Users/ACCOUNT#g' "$f"; done
  say "account paths found after the filter and replaced"
fi
if [ "$KEEP" = always ] || [ "$STALLS" -gt 0 ]; then
  say "video kept ($(du -h "$OUT/screen.mp4" 2> /dev/null | cut -f1))"
else
  rm -f "$OUT/screen.mp4"
fi
rm -f "$OUT/rec.log"
exit 0
