#!/bin/bash
# Blind tester C: the host side of the UI tests' command channel. A test writes DIR/cmd/<id>.cmd holding one
# command; this loop runs it on the Mac (simctl, the network switch, Simulator's menus) and answers in DIR/done/<id>.out.
SIM="$1"; DIR="$2"; OUT="$3"
mkdir -p "$DIR/cmd" "$DIR/done" "$OUT/host"
chmod -R 777 "$DIR"
LOG="$OUT/host/helper.log"
IPS4="$(dig +short artificial-minds.org A | grep -E '^[0-9.]+$' | tr '\n' ' ')"
IPS6="$(dig +short artificial-minds.org AAAA | grep ':' | tr '\n' ' ')"
echo "site ips: $IPS4 / $IPS6" >> "$LOG"
[ -f /tmp/hosts.blindc.bak ] || sudo cp /etc/hosts /tmp/hosts.blindc.bak

osa() { perl -e 'alarm shift; exec @ARGV' 25 osascript "$@"; }
osa_menus() {
  osa <<'OSA' 2>&1
tell application "System Events"
  tell process "Simulator"
    set out to ""
    repeat with m in menu bar items of menu bar 1
      set mn to name of m
      try
        repeat with i in menu items of menu 1 of m
          try
            set out to out & mn & " > " & (name of i as text) & linefeed
            try
              repeat with j in menu items of menu 1 of i
                set out to out & mn & " > " & (name of i as text) & " > " & (name of j as text) & linefeed
              end repeat
            end try
          end try
        end repeat
      end try
    end repeat
    return out
  end tell
end tell
OSA
}
osa_click() { # menu|item[|subitem]
  IFS='|' read -r m i s <<< "$1"
  if [ -n "$s" ]; then
    osa -e "tell application \"System Events\" to tell process \"Simulator\" to click menu item \"$s\" of menu 1 of menu item \"$i\" of menu 1 of menu bar item \"$m\" of menu bar 1" 2>&1
  else
    osa -e "tell application \"System Events\" to tell process \"Simulator\" to click menu item \"$i\" of menu 1 of menu bar item \"$m\" of menu bar 1" 2>&1
  fi
}
hostshot() {
  local n="$1"
  xcrun simctl io "$SIM" screenshot "$OUT/host/$n.png" 2>&1
  for d in internal external; do xcrun simctl io "$SIM" screenshot --display="$d" "$OUT/host/$n-$d.png" 2>&1 | tail -1; done
}
run() {
  local c="$1"; local w="${c%% *}"; local rest=""; [ "$c" != "$w" ] && rest="${c#* }"
  case "$w" in
    net-off)
      sudo cp /tmp/hosts.blindc.bak /etc/hosts
      printf '0.0.0.0 artificial-minds.org\n0.0.0.0 www.artificial-minds.org\n::1 artificial-minds.org\n::1 www.artificial-minds.org\n' | sudo tee -a /etc/hosts >/dev/null
      sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder 2>/dev/null
      rules=""
      [ -n "$IPS4" ] && rules="block drop out quick inet from any to { $(echo $IPS4 | sed 's/ /, /g') }"$'\n'
      [ -n "$IPS6" ] && rules="${rules}block drop out quick inet6 from any to { $(echo $IPS6 | sed 's/ /, /g') }"$'\n'
      printf '%s' "$rules" | sudo pfctl -a com.apple/250.blindc -f - 2>&1 | tail -2
      sudo pfctl -E 2>&1 | tail -1
      for ip in $IPS4 $IPS6; do sudo pfctl -k 0.0.0.0/0 -k "$ip" >/dev/null 2>&1; sudo pfctl -k "$ip" >/dev/null 2>&1; done
      echo "check: $(curl -sS -m 6 -o /dev/null -w '%{http_code}' https://artificial-minds.org/ 2>&1 | tail -1)";;
    net-on)
      sudo cp /tmp/hosts.blindc.bak /etc/hosts
      sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder 2>/dev/null
      sudo pfctl -a com.apple/250.blindc -F all 2>&1 | tail -1
      echo "check: $(curl -sS -m 10 -o /dev/null -w '%{http_code}' https://artificial-minds.org/ 2>&1 | tail -1)";;
    netcheck) curl -sS -m 8 -o /dev/null -w '%{http_code}\n' https://artificial-minds.org/ 2>&1 | tail -1;;
    openurl) xcrun simctl openurl "$SIM" "$rest" 2>&1; echo "rc=$?";;
    pbpaste) xcrun simctl pbpaste "$SIM" 2>&1;;
    pbclear) printf 'cleared' | xcrun simctl pbcopy "$SIM" 2>&1;;
    privacy) xcrun simctl privacy "$SIM" $rest org.artificial-minds.app 2>&1; echo "rc=$?";;
    memwarn)
      for n in com.apple.UIKit.SimulatorMemoryWarning com.apple.system.lowmemory com.apple.system.memorypressure; do
        xcrun simctl spawn "$SIM" notifyutil -p "$n" 2>&1; echo "posted $n rc=$?"; done
      osa_click "Debug|Simulate Memory Warning"; echo "menu rc=$?"
      osa_click "Features|Simulate Memory Warning" ; echo "menu2 rc=$?";;
    shot) hostshot "$rest";;
    enumerate) xcrun simctl io "$SIM" enumerate 2>&1;;
    menus) osa_menus;;
    menu) osa_click "$rest";;
    fold-try)
      pgrep -lf "Simulator.app" | head -3 || true
      SAPP="$(xcode-select -p)/Applications/Simulator.app"
      pgrep -qf "Simulator.app/Contents/MacOS/Simulator" || { open "$SAPP" --args -CurrentDeviceUDID "$SIM" 2>&1; sleep 30; }
      pgrep -lf "Simulator.app" | head -3
      osa -e 'tell application "System Events" to get name of every process whose background only is false' 2>&1 | head -3
      # Every means we know of to fold or unfold the Duo: Simulator's menus, then any simctl verb that names it.
      osa_menus > "$OUT/host/menus-$(date +%H%M%S).txt"
      grep -iE "fold|posture|hinge|display|screen|open|close" "$OUT"/host/menus-*.txt | sort -u | head -60
      item="$(grep -iE " > (un)?fold| > open device| > close device|posture|hinge" "$OUT"/host/menus-*.txt | grep -iE "$rest" | head -1)"
      echo "chosen menu item: $item"
      if [ -n "$item" ]; then m="$(echo "$item" | awk -F' > ' '{print $1}')"; i="$(echo "$item" | awk -F' > ' '{print $2}')"; s="$(echo "$item" | awk -F' > ' '{print $3}')"
        osa_click "$m|$i${s:+|$s}"; echo "clicked rc=$?"; fi
      for v in "ui $SIM posture $rest" "ui $SIM fold $rest" "io $SIM posture $rest" "device $SIM posture $rest"; do
        echo "try: simctl $v"; xcrun simctl $v 2>&1 | head -3; done;;
    applog) xcrun simctl spawn "$SIM" log show --last "${rest:-3m}" --style compact --predicate 'process == "ArtificialMinds"' 2>&1 | tail -400 > "$OUT/host/applog-$(date +%H%M%S).txt"; echo saved;;
    crash) mkdir -p "$OUT/host/crash"; cp ~/Library/Logs/DiagnosticReports/*ArtificialMinds* "$OUT/host/crash/" 2>/dev/null; ls "$OUT/host/crash";;
    screen) set -- $rest; xcrun simctl io "$SIM" screenConfig --display="$1" power "$2" 2>&1; echo "rc=$?"; sleep 2; xcrun simctl io "$SIM" enumerate 2>&1 | grep -E "Device Name|Power state|Pixel Size|UI Orientation" | head -40;;
    simctl) xcrun simctl $rest 2>&1 | head -60;;
    swc)
      APP="$(xcrun simctl get_app_container "$SIM" org.artificial-minds.app 2>/dev/null)"; echo "app: $APP"
      [ -n "$APP" ] && codesign -d --entitlements - "$APP" 2>&1 | head -30
      [ -n "$APP" ] && codesign -dv "$APP" 2>&1 | grep -E "Signature|TeamIdentifier|Identifier" | head -5
      xcrun simctl spawn "$SIM" swcutil show 2>&1 | head -40
      curl -sS -m 10 -o /dev/null -w 'cdn %{http_code}\n' https://app-site-association.cdn-apple.com/a/v1/artificial-minds.org;;
    killweb)
      ps -axo pid=,command= | grep -E "com.apple.WebKit.WebContent|WebContent.xpc" | grep -v grep | grep -i -E "CoreSimulator|simruntime|Simulator" > /tmp/wc.txt
      echo "found: $(wc -l < /tmp/wc.txt)"; cut -c1-160 /tmp/wc.txt
      for p in $(awk '{print $1}' /tmp/wc.txt); do kill -9 "$p" && echo "killed $p"; done;;
    simapp)
      open "$(xcode-select -p)/Applications/Simulator.app" --args -CurrentDeviceUDID "$SIM" 2>&1; sleep 20
      pgrep -lf Simulator | head -5
      osa -e 'tell application "System Events" to get name of every process whose background only is false' 2>&1 | head -5;;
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
