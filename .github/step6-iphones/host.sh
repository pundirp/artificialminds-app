#!/bin/bash
# Step 6 tester iphones (after step4's host.sh): the Mac side of the tests' command channel.
# A test writes DIR/cmd/<id>.cmd with one command; this loop runs it and answers in DIR/done/<id>.out, ending "END".
# The simulator in use is read from DIR/sim (run-passes.sh writes it), the device key from DIR/dev.
# Commands: net-off, net-on (the site's name and addresses blocked on the Mac and restored), pbpaste,
# rec-start NAME, rec-stop NAME (a screen video of the simulator, its start time kept for the frame reader),
# photos-reset (the app's Photos permission forgotten), snaps NAME S1,S2 (simctl screenshots later), kill-app,
# date-shift SECONDS and date-restore (the Mac's clock, which the simulator follows, moved and put back).
DIR="$1"; LOG="$2"
mkdir -p "$DIR/cmd" "$DIR/done"
chmod -R 777 "$DIR"
SITE=artificial-minds.org
IPS4="$(dig +short $SITE A | grep -E '^[0-9.]+$' | tr '\n' ' ')"
IPS6="$(dig +short $SITE AAAA | grep ':' | tr '\n' ' ')"
echo "site addresses: $IPS4 / $IPS6" >> "$LOG"
[ -f /tmp/hosts.s6i.bak ] || sudo cp /etc/hosts /tmp/hosts.s6i.bak
now() { perl -MTime::HiRes=time -e 'printf "%.3f", time'; }
run() {
  SIM="$(cat "$DIR/sim" 2>/dev/null)"; DEV="$(cat "$DIR/dev" 2>/dev/null)"
  case "$1" in
    net-off)
      sudo cp /tmp/hosts.s6i.bak /etc/hosts
      printf '0.0.0.0 %s\n0.0.0.0 www.%s\n::1 %s\n::1 www.%s\n' $SITE $SITE $SITE $SITE | sudo tee -a /etc/hosts >/dev/null
      sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder 2>/dev/null
      rules=""
      [ -n "$IPS4" ] && rules="block drop out quick inet from any to { $(echo $IPS4 | sed 's/ /, /g') }"$'\n'
      [ -n "$IPS6" ] && rules="${rules}block drop out quick inet6 from any to { $(echo $IPS6 | sed 's/ /, /g') }"$'\n'
      printf '%s' "$rules" | sudo pfctl -a com.apple/250.s6i -f - 2>&1 | tail -1
      sudo pfctl -E 2>&1 | tail -1
      for ip in $IPS4 $IPS6; do sudo pfctl -k "$ip" >/dev/null 2>&1; done
      c=$(curl -s -o /dev/null -m 6 -w '%{http_code}' "https://$SITE/robots.txt" 2>/dev/null)
      echo "cut (check $c)";;
    net-on)
      sudo cp /tmp/hosts.s6i.bak /etc/hosts
      sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder 2>/dev/null
      sudo pfctl -a com.apple/250.s6i -F all 2>&1 | tail -1
      echo "restored";;
    pbpaste) xcrun simctl pbpaste "$SIM" 2>&1 | head -c 400;;
    photos-reset) xcrun simctl privacy "$SIM" reset photos org.artificial-minds.app 2>&1 | tail -1; echo "photos reset";;
    rec-start\ *)
      set -- $1; name="$2"
      case "$name" in *[!A-Za-z0-9_-]*) echo "bad name"; return;; esac
      d="$RESULTS/video/$DEV"; mkdir -p "$d"
      f="$d/$name.mp4"; t0="$(now)"
      ( xcrun simctl io "$SIM" recordVideo --codec=h264 --force "$f" 2>&1 | while IFS= read -r l; do echo "$(now) $l"; done > "$d/$name.rec.log" ) > /dev/null 2>&1 &
      for i in $(seq 1 40); do grep -q -i "started" "$d/$name.rec.log" 2>/dev/null && break; sleep 0.25; done
      st="$(grep -i -m1 "started" "$d/$name.rec.log" | cut -d' ' -f1)"
      [ -n "$st" ] || st="$t0"
      echo "$st" > "$d/$name.start"
      echo "recording $name from $st";;
    rec-stop\ *)
      set -- $1; name="$2"
      case "$name" in *[!A-Za-z0-9_-]*) echo "bad name"; return;; esac
      pkill -INT -f "recordVideo.*/$name.mp4" 2>/dev/null
      for i in $(seq 1 40); do pgrep -f "recordVideo.*/$name.mp4" >/dev/null || break; sleep 0.5; done
      ls -l "$RESULTS/video/$DEV/$name.mp4" 2>&1 | awk '{print "stopped", $5, "bytes"}';;
    snaps\ *)
      set -- $1; name="$2"; when="$3"
      case "$name" in *[!A-Za-z0-9_-]*) echo "bad name"; return;; esac
      case "$when" in *[!0-9,]*|"") echo "bad times"; return;; esac
      d="$RESULTS/shots/$DEV"; mkdir -p "$d"
      ( prev=0; for s in ${when//,/ }; do sleep $((s-prev)); prev=$s
          xcrun simctl io "$SIM" screenshot "$d/9$(date +%H%M%S)__host__$name-${s}s.png" >/dev/null 2>&1; done ) > /dev/null 2>&1 &
      echo "snaps $name at $when";;
    kill-app) xcrun simctl terminate "$SIM" org.artificial-minds.app 2>&1 | tail -1; echo "app ended";;
    date-shift\ *)
      set -- $1; secs="$2"
      case "$secs" in *[!0-9]*|"") echo "bad seconds"; return;; esac
      sudo systemsetup -setusingnetworktime off >/dev/null 2>&1
      cur=$(date +%s); new=$((cur + secs))
      sudo date -u "$(date -u -r $new +%m%d%H%M%Y.%S)" >/dev/null 2>&1
      echo "$secs" >> /tmp/s6i.dateshift
      echo "clock now $(date -u +%Y-%m-%dT%H:%M:%SZ)";;
    date-restore)
      tot=0; [ -f /tmp/s6i.dateshift ] && for v in $(cat /tmp/s6i.dateshift); do tot=$((tot + v)); done
      cur=$(date +%s); sudo date -u "$(date -u -r $((cur - tot)) +%m%d%H%M%Y.%S)" >/dev/null 2>&1
      rm -f /tmp/s6i.dateshift
      sudo systemsetup -setusingnetworktime on >/dev/null 2>&1
      echo "clock back by $tot s, now $(date -u +%Y-%m-%dT%H:%M:%SZ)";;
    *) echo "unknown command";;
  esac
}
while true; do
  for f in "$DIR"/cmd/*.cmd; do
    [ -f "$f" ] || continue
    id="$(basename "$f" .cmd)"; c="$(cat "$f")"; rm -f "$f"
    o="$(run "$c" 2>&1 < /dev/null)"
    echo "$(date +%T) $c -> $o" >> "$LOG"
    printf '%s\nEND\n' "$o" > "$DIR/done/$id.tmp"; mv "$DIR/done/$id.tmp" "$DIR/done/$id.out"; chmod 666 "$DIR/done/$id.out"
  done
  sleep 0.3
done
