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
