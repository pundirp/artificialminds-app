#!/bin/bash
# Step 6 tester ipads: the host's side of the test channel. Runs in the background during the tests.
# The test writes <name>.req into CTL and waits for <name>.done:
#   cut       block the site's addresses with pf (a real cut seen from the simulator), hosts lines too
#   restore   remove the block
#   recstart  start `simctl io recordVideo` (body: the recording's name); answer with the start time
#   recstop   stop it (body: the name)
# Usage: hostctl.sh SIM_ID CTL_DIR VID_DIR
ID="$1"; CTL="$2"; VID="$3"
mkdir -p "$CTL" "$VID"
now() { python3 -c 'import time; print("%.3f" % time.time())'; }
HOSTS="artificial-minds.org www.artificial-minds.org"
cut() {
  ips=""
  for h in $HOSTS; do
    for t in A AAAA; do ips="$ips $(dig +short $t $h | grep -E '^[0-9a-fA-F:.]+$' | tr '\n' ' ')"; done
  done
  ips="$(echo $ips | tr ' ' '\n' | sort -u | tr '\n' ' ')"
  echo "$ips" > "$CTL/blocked-ips.txt"
  rules=""
  for ip in $ips; do rules="${rules}block return out quick from any to $ip
"; done
  printf '%s' "$rules" > /tmp/s6i-block.conf
  sudo pfctl -a com.apple/s6iblock -f /tmp/s6i-block.conf 2>/dev/null
  sudo pfctl -E 2>/dev/null | tail -1
  for h in $HOSTS; do echo "0.0.0.0 $h # s6i" | sudo tee -a /etc/hosts >/dev/null; echo ":: $h # s6i" | sudo tee -a /etc/hosts >/dev/null; done
  sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder 2>/dev/null
  first="$(echo $ips | tr ' ' '\n' | grep -v ':' | head -1)"
  if [ -n "$first" ] && nc -z -G 3 "$first" 443 2>/dev/null; then chk="tcp 443 still open"; else chk="tcp 443 refused"; fi
  echo "cut at $(now): $(echo $ips | wc -w | tr -d ' ') addresses blocked ($chk)"
}
restore() {
  sudo pfctl -a com.apple/s6iblock -F all 2>/dev/null
  sudo sed -i '' '/# s6i$/d' /etc/hosts
  sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder 2>/dev/null
  echo "restored at $(now)"
}
while :; do
  for req in "$CTL"/*.req; do
    [ -f "$req" ] || continue
    name="$(basename "$req" .req)"; body="$(cat "$req")"; rm -f "$req"
    case "$name" in
      cut) cut > "$CTL/cut.done" 2>&1 ;;
      restore) restore > "$CTL/restore.done" 2>&1 ;;
      recstart)
        v="$(echo "$body" | head -1)"
        xcrun simctl io "$ID" recordVideo --codec=h264 --force "$VID/$v.mp4" > "$VID/$v.rec.log" 2>&1 &
        echo $! > "$VID/$v.pid"
        for i in $(seq 1 50); do grep -q "Recording started" "$VID/$v.rec.log" 2>/dev/null && break; sleep 0.2; done
        t="$(now)"; echo "$t" > "$VID/$v.start"
        echo "$body" | tail -n +2 > "$VID/$v.opts"
        echo "recording $v started at $t" > "$CTL/recstart.done" ;;
      recstop)
        v="$(echo "$body" | head -1)"
        pid="$(cat "$VID/$v.pid" 2>/dev/null)"
        [ -n "$pid" ] && kill -INT "$pid" 2>/dev/null
        for i in $(seq 1 100); do kill -0 "$pid" 2>/dev/null || break; sleep 0.2; done
        echo "recording $v stopped at $(now), $(du -h "$VID/$v.mp4" 2>/dev/null | cut -f1)" > "$CTL/recstop.done" ;;
      *) echo "unknown $name" > "$CTL/$name.done" ;;
    esac
  done
  sleep 0.2
done
