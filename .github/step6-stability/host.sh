#!/bin/bash
# Step 6 tester stability: the Mac side of the tests' command channel (after step 4's host.sh).
# A test writes DIR/cmd/<id>.cmd with one command; this loop runs it and answers in DIR/done/<id>.out, ending "END".
# Commands: mark, mem <label>, crashes, faults, ui <simctl ui args>, terminate, kill9, net-off, net-on.
SIM="$1"; DIR="$2"; LOG="$3"
APPID=org.artificial-minds.app
mkdir -p "$DIR/cmd" "$DIR/done"
chmod -R 777 "$DIR"
H="$(dirname "$0")"
run() {
  case "$1" in
    mark) date '+%Y-%m-%d %H:%M:%S' > "$DIR/mark"; echo "mark $(cat "$DIR/mark")";;
    mem\ *) bash "$H/diag.sh" mem "$SIM" "${1#mem }";;
    crashes) bash "$H/diag.sh" crashes "$SIM" "$(cat "$DIR/mark" 2>/dev/null)";;
    faults) bash "$H/diag.sh" faults "$SIM" "$(cat "$DIR/mark" 2>/dev/null)";;
    ui\ *) set -- $1; shift; xcrun simctl ui "$SIM" "$@" 2>&1 | head -3; echo "ui $* done";;
    terminate) xcrun simctl terminate "$SIM" "$APPID" 2>&1 | head -2; echo "terminated";;
    kill9) p="$(pgrep -x ArtificialMinds | head -1)"; [ -n "$p" ] && kill -9 "$p"; echo "kill -9 ${p:-none}";;
    net-off) bash "$H/block.sh" off;;
    net-on) bash "$H/block.sh" on;;
    *) echo "unknown command";;
  esac
}
while true; do
  for f in "$DIR"/cmd/*.cmd; do
    [ -f "$f" ] || continue
    id="$(basename "$f" .cmd)"; c="$(cat "$f")"; rm -f "$f"
    o="$(run "$c" 2>&1 < /dev/null)"
    echo "$(date +%T) $c -> $(echo "$o" | head -1)" >> "$LOG"
    printf '%s\nEND\n' "$o" > "$DIR/done/$id.tmp"; mv "$DIR/done/$id.tmp" "$DIR/done/$id.out"; chmod 666 "$DIR/done/$id.out"
  done
  sleep 0.3
done
