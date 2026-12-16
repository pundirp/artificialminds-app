#!/bin/bash
# Step 6 tester "duo": the host side of the UI tests' command channel (from step4/test-duo's helper.sh, renamed).
# A test writes DIR/cmd/<id>.cmd holding one command; this loop runs it on the Mac and answers in DIR/done/<id>.out.
# Safety net for the whole job: the live visit counter's hosts never resolve, so nothing the simulator does can reach
# the counter. net-off cuts the site as well; net-on gives the site back, the counter stays blocked.
SIM="$1"; DIR="$2"; OUT="$3"
mkdir -p "$DIR/cmd" "$DIR/done" "$OUT/host"
chmod -R 777 "$DIR"
LOG="$OUT/host/helper.log"
IPS4="$(dig +short artificial-minds.org A | grep -E '^[0-9.]+$' | tr '\n' ' ')"
IPS6="$(dig +short artificial-minds.org AAAA | grep ':' | tr '\n' ' ')"
echo "site ips: $IPS4 / $IPS6" >> "$LOG"
bash "$(dirname "$0")/counter-block.sh" >> "$LOG" 2>&1
A11Y=com.apple.Accessibility

run() {
  local c="$1"; local w="${c%% *}"; local rest=""; [ "$c" != "$w" ] && rest="${c#* }"
  case "$w" in
    net-off)
      sudo cp /tmp/hosts.step6duo.base /etc/hosts
      printf '0.0.0.0 artificial-minds.org\n0.0.0.0 www.artificial-minds.org\n::1 artificial-minds.org\n::1 www.artificial-minds.org\n' | sudo tee -a /etc/hosts >/dev/null
      sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder 2>/dev/null
      rules=""
      [ -n "$IPS4" ] && rules="block drop out quick inet from any to { $(echo $IPS4 | sed 's/ /, /g') }"$'\n'
      [ -n "$IPS6" ] && rules="${rules}block drop out quick inet6 from any to { $(echo $IPS6 | sed 's/ /, /g') }"$'\n'
      printf '%s' "$rules" | sudo pfctl -a com.apple/250.step6duo -f - 2>&1 | tail -2
      sudo pfctl -E 2>&1 | tail -1
      for ip in $IPS4 $IPS6; do sudo pfctl -k 0.0.0.0/0 -k "$ip" >/dev/null 2>&1; sudo pfctl -k "$ip" >/dev/null 2>&1; done
      echo "check: $(curl -sS -m 6 -o /dev/null -w '%{http_code}' https://artificial-minds.org/ 2>&1 | tail -1)";;
    net-on)
      sudo cp /tmp/hosts.step6duo.base /etc/hosts
      sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder 2>/dev/null
      sudo pfctl -a com.apple/250.step6duo -F all 2>&1 | tail -1
      echo "check: $(curl -sS -m 10 -o /dev/null -w '%{http_code}' https://artificial-minds.org/ 2>&1 | tail -1)";;
    netcheck) curl -sS -m 8 -o /dev/null -w '%{http_code}\n' https://artificial-minds.org/ 2>&1 | tail -1;;
    pbpaste) xcrun simctl pbpaste "$SIM" 2>&1;;
    pbclear) printf 'cleared' | xcrun simctl pbcopy "$SIM" 2>&1;;
    enumerate) xcrun simctl io "$SIM" enumerate 2>&1 | head -120;;
    shot) xcrun simctl io "$SIM" screenshot "$OUT/host/$rest.png" 2>&1 | tail -1;;
    # System text size, appearance and contrast: simctl ui (rest = "content_size accessibility-large" and the like).
    ui) xcrun simctl ui "$SIM" $rest 2>&1 | tail -3; echo "ui $rest done";;
    # Accessibility switches by their defaults keys (rest = "Key true|false"). The app is launched again afterwards.
    a11y)
      k="${rest%% *}"; v="${rest##* }"
      xcrun simctl spawn "$SIM" defaults write $A11Y "$k" -bool "$v" 2>&1 | tail -2
      xcrun simctl spawn "$SIM" notifyutil -p com.apple.accessibility.cache.changed >/dev/null 2>&1
      echo "$k = $(xcrun simctl spawn "$SIM" defaults read $A11Y "$k" 2>&1)";;
    a11y-reset)
      for k in ReduceMotionEnabled EnhancedTextLegibilityEnabled EnhancedBackgroundContrastEnabled ButtonShapesEnabled InvertColorsEnabled DarkenSystemColors; do
        xcrun simctl spawn "$SIM" defaults delete $A11Y "$k" >/dev/null 2>&1
      done
      xcrun simctl ui "$SIM" content_size large >/dev/null 2>&1; xcrun simctl ui "$SIM" increase_contrast disabled >/dev/null 2>&1
      echo "reset";;
    applog) xcrun simctl spawn "$SIM" log show --last "${rest:-3m}" --style compact --predicate 'process == "ArtificialMinds"' 2>&1 | tail -400 > "$OUT/host/applog-$(date +%H%M%S).txt"; echo saved;;
    crash) ls ~/Library/Logs/DiagnosticReports/ 2>/dev/null | grep -i ArtificialMinds | head;;
    killweb)
      ps -axo pid=,command= | grep -E "com.apple.WebKit.WebContent|WebContent.xpc" | grep -v grep | grep -i -E "CoreSimulator|simruntime|Simulator" > /tmp/wc.txt
      echo "found: $(wc -l < /tmp/wc.txt)"
      for p in $(awk '{print $1}' /tmp/wc.txt); do kill -9 "$p" && echo "killed $p"; done;;
    # Screen recording of the cover display: one at a time. Marks are written as seconds after the recording began.
    rec-start)
      mkdir -p "$OUT/video"
      xcrun simctl io "$SIM" recordVideo --codec=h264 --force "$OUT/video/$rest.mov" > "$OUT/video/$rest.rec.log" 2>&1 &
      echo $! > /tmp/s6d-rec.pid; echo "$rest" > /tmp/s6d-rec.name
      perl -MTime::HiRes=time -e 'printf "%.3f\n", time' > /tmp/s6d-rec.t0
      sleep 1.5
      if ! kill -0 "$(cat /tmp/s6d-rec.pid)" 2>/dev/null; then
        echo "default display refused: $(tail -2 "$OUT/video/$rest.rec.log" | tr '\n' ' ')"
        xcrun simctl io "$SIM" recordVideo --codec=h264 --display=external --force "$OUT/video/$rest.mov" > "$OUT/video/$rest.rec.log" 2>&1 &
        echo $! > /tmp/s6d-rec.pid
        perl -MTime::HiRes=time -e 'printf "%.3f\n", time' > /tmp/s6d-rec.t0
        sleep 1.5
      fi
      echo "recording $rest pid $(cat /tmp/s6d-rec.pid) alive $(kill -0 "$(cat /tmp/s6d-rec.pid)" 2>/dev/null && echo yes || echo no)";;
    mark)
      t0="$(cat /tmp/s6d-rec.t0 2>/dev/null || echo 0)"; nm="$(cat /tmp/s6d-rec.name 2>/dev/null || echo none)"
      now="$(perl -MTime::HiRes=time -e 'printf "%.3f\n", time')"
      m="$(perl -e "printf '%.3f', $now - $t0")"
      echo "$rest $m" >> "$OUT/video/$nm.marks"; echo "mark $rest at $m";;
    rec-stop)
      p="$(cat /tmp/s6d-rec.pid 2>/dev/null)"
      [ -n "$p" ] && kill -INT "$p" 2>/dev/null
      for i in $(seq 1 30); do kill -0 "$p" 2>/dev/null || break; sleep 0.5; done
      rm -f /tmp/s6d-rec.pid; echo "stopped $(cat /tmp/s6d-rec.name 2>/dev/null); $(ls -la "$OUT/video" | tail -3 | tr '\n' ' ')";;
    *) echo "unknown command: $c";;
  esac
}
while true; do
  for f in "$DIR"/cmd/*.cmd; do
    [ -e "$f" ] || continue
    n="$(basename "$f" .cmd)"; c="$(cat "$f")"; rm -f "$f"
    echo "$(date +%T) start $n: $c" >> "$LOG"
    { echo "cmd: $c"; run "$c"; } > "$DIR/done/$n.tmp" 2>&1
    mv "$DIR/done/$n.tmp" "$DIR/done/$n.out"
    sed 's/^/    /' "$DIR/done/$n.out" | head -20 >> "$LOG"
  done
  sleep 0.3
done
