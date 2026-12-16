#!/bin/bash
# Step 6 stability: what the Mac can tell about the app.
#   diag.sh mem SIM LABEL        the app's footprint and resident size, and WebKit's page processes
#   diag.sh crashes SIM SINCE    crash and hang reports since SINCE (host DiagnosticReports and the simulator's own)
#   diag.sh faults SIM SINCE     the app's faults and errors, Auto Layout complaints, hangs, web process ends, since SINCE
# Every line starts with S6SDIAG so the job's log can be grepped. Reports are copied to $RESULTS/crash.
what="$1"; SIM="$2"; ARG="$3"
case "$what" in
  mem)
    p="$(pgrep -x ArtificialMinds | head -1)"
    if [ -z "$p" ]; then echo "S6SDIAG mem $ARG app not running"; exit 0; fi
    rss="$(ps -o rss= -p "$p" | tr -d ' ')"
    fp="$(sudo footprint "$p" 2>/dev/null | grep -iE 'footprint' | head -2 | tr -s ' ' | tr '\n' ';')"
    web=0; wn=0
    for w in $(pgrep -f 'com.apple.WebKit.WebContent'); do r="$(ps -o rss= -p "$w" | tr -d ' ')"; web=$((web + ${r:-0})); wn=$((wn+1)); done
    echo "S6SDIAG mem $ARG pid=$p rss_kb=$rss footprint=[$fp] webcontent_procs=$wn webcontent_rss_kb=$web";;
  crashes)
    since="${ARG:-1970-01-01 00:00:00}"
    mkdir -p "${RESULTS:-/tmp}/crash"
    ref="/tmp/s6s-since-$$"; touch -d "$(echo "$since" | sed 's/ /T/')" "$ref" 2>/dev/null || touch -t "$(date -j -f '%Y-%m-%d %H:%M:%S' "$since" '+%Y%m%d%H%M.%S')" "$ref"
    n=0
    for d in "$HOME/Library/Logs/DiagnosticReports" /Library/Logs/DiagnosticReports \
             "$HOME/Library/Developer/CoreSimulator/Devices/$SIM/data/Library/Logs/CrashReporter" \
             "$HOME/Library/Developer/CoreSimulator/Devices/$SIM/data/Library/Logs/DiagnosticReports"; do
      [ -d "$d" ] || continue
      while IFS= read -r f; do
        case "$(basename "$f")" in *ArtificialMinds*|*WebContent*|*TodaysPicture*|*XCTRunner*|*ArtificialMindsUITests*) ;; *) continue;; esac
        n=$((n+1)); cp "$f" "${RESULTS:-/tmp}/crash/" 2>/dev/null
        echo "S6SDIAG crash-report $f"
        python3 - "$f" <<'PY' | sed 's/^/S6SDIAG crash   /'
import json, sys
p = sys.argv[1]
t = open(p, errors="replace").read()
try:
    head, body = t.split("\n", 1)
    h = json.loads(head); b = json.loads(body)
    print("name", h.get("app_name"), "bug_type", h.get("bug_type"), "time", h.get("timestamp"), "os", h.get("os_version"))
    e = b.get("exception", {}); print("exception", e.get("type"), e.get("signal"), e.get("codes"))
    print("termination", json.dumps(b.get("termination", {}))[:300])
    print("asi", json.dumps(b.get("asi", {}))[:400])
    th = b.get("threads", []); ft = b.get("faultingThread", 0)
    imgs = b.get("usedImages", [])
    if th:
        for fr in th[ft].get("frames", [])[:18]:
            im = imgs[fr.get("imageIndex", 0)].get("name", "?") if imgs else "?"
            print("  frame", im, fr.get("symbol", "?"), "+", fr.get("symbolLocation", ""))
except Exception as ex:
    for l in t.splitlines()[:40]: print(l[:200])
PY
      done < <(find "$d" -maxdepth 2 -type f \( -name '*.ips' -o -name '*.crash' -o -name '*.hang' -o -name '*.spin' \) -newer "$ref" 2>/dev/null)
    done
    echo "S6SDIAG crashes since $since: $n report(s)";;
  faults|faults-file)
    PRED='(process == "ArtificialMinds" AND (messageType == fault OR messageType == error)) OR (eventMessage CONTAINS[c] "unable to simultaneously satisfy") OR (eventMessage CONTAINS[c] "WebContent" AND (eventMessage CONTAINS[c] "terminat" OR eventMessage CONTAINS[c] "crash")) OR (eventMessage CONTAINS[c] "webProcessDidTerminate") OR (process == "ArtificialMinds" AND eventMessage CONTAINS[c] "hang") OR (subsystem == "com.apple.hangtracer") OR (eventMessage CONTAINS "ArtificialMinds" AND eventMessage CONTAINS[c] "jetsam")'
    if [ "$what" = faults-file ]; then
      out="$ARG"; since="the pass's start (log stream)"
    else
      # On demand from a test: the last three minutes only, and never longer than 90 s (a long log show once ran past
      # the job's step limit).
      since="the last 3 minutes"
      out="${RESULTS:-/tmp}/faults-$(date +%s).txt"
      xcrun simctl spawn "$SIM" log show --style compact --last 3m --predicate "$PRED" > "$out" 2>&1 &
      lp=$!; ( sleep 90; kill $lp 2>/dev/null ) & wait $lp 2>/dev/null
    fi
    total="$(grep -cE '^[0-9]{4}-' "$out")"
    faults="$(grep -E '^[0-9]{4}-' "$out" | grep -c ' F ')"
    errs="$(grep -E '^[0-9]{4}-' "$out" | grep -c ' E ')"
    al="$(grep -ci 'unable to simultaneously satisfy' "$out")"
    wp="$(grep -iE 'webcontent|webProcessDidTerminate' "$out" | grep -ciE 'terminat|crash')"
    hg="$(grep -ciE 'hang' "$out")"
    echo "S6SDIAG faults since $since: lines=$total fault=$faults error=$errs autolayout=$al webprocess_end=$wp hang_lines=$hg"
    # The distinct messages, with their counts (time and pid stripped), most frequent first.
    grep -E '^[0-9]{4}-' "$out" | sed -E 's/^[0-9-]+ [0-9:.]+ +[A-Za-z]+ +//; s/\[[0-9]+:[0-9a-fx]+\]//g; s/0x[0-9a-f]+/0x/g; s/[0-9]{3,}/N/g' | cut -c1-220 \
      | sort | uniq -c | sort -rn | head -30 | sed 's/^/S6SDIAG fault   /'
    # Hang lines and the ends of WebKit's page processes in full (an end by signal 15 follows the app's own quit).
    grep -iE 'hang' "$out" | cut -c1-260 | head -8 | sed 's/^/S6SDIAG hang    /'
    grep -iE 'webcontent|webProcessDidTerminate' "$out" | grep -iE 'terminat|crash' | grep -oE 'termination reported by launchd \([0-9, ]+\)|webProcessDidTerminate.*|crash.*' \
      | cut -c1-160 | sort | uniq -c | sed 's/^/S6SDIAG webend  /';;
esac
