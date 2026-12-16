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
# The addresses of the services the runner itself talks to, so that a cut never takes the runner's own connection.
CUT_AT=0
GH=""
for h in github.com api.github.com pipelines.actions.githubusercontent.com results-receiver.actions.githubusercontent.com \
  broker.actions.githubusercontent.com runner.actions.githubusercontent.com codeload.github.com objects.githubusercontent.com; do
  for t in A AAAA; do GH="$GH $(dig +short $t $h | grep -E '^[0-9a-fA-F:.]+$' | tr '\n' ' ')"; done
done
echo "github service addresses: $(echo $GH | wc -w | tr -d ' ')"
keep_github_out() {
  out=""
  for ip in "$@"; do
    case " $GH " in *" $ip "*) echo "kept open (a GitHub service address too): $ip" >&2 ;; *) out="$out $ip" ;; esac
  done
  echo $out
}
do_cut() {
  ips=""
  for h in $HOSTS; do
    for t in A AAAA; do ips="$ips $(dig +short $t $h | grep -E '^[0-9a-fA-F:.]+$' | tr '\n' ' ')"; done
  done
  ips="$(echo $ips | tr ' ' '\n' | sort -u | tr '\n' ' ')"
  ips="$(keep_github_out $ips 2>>"$CTL/cut-notes.txt")"
  echo "$ips" > "$CTL/blocked-ips.txt"
  CUT_AT=$(date +%s)
  rules=""
  for ip in $ips; do rules="${rules}block return out quick from any to $ip
"; done
  printf '%s' "$rules" > /tmp/s6i-block.conf
  sudo pfctl -a com.apple/s6iblock -f /tmp/s6i-block.conf 2>/dev/null
  sudo pfctl -E 2>/dev/null | tail -1
  for h in $HOSTS; do echo "0.0.0.0 $h # s6i" | sudo tee -a /etc/hosts >/dev/null; echo ":: $h # s6i" | sudo tee -a /etc/hosts >/dev/null; done
  sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder 2>/dev/null
  echo "cut at $(now): $(echo $ips | wc -w | tr -d ' ') addresses blocked, pf rules $(sudo pfctl -a com.apple/s6iblock -sr 2>/dev/null | grep -c block), hosts lines $(grep -c '# s6i$' /etc/hosts), lookup now '$(dscacheutil -q host -a name artificial-minds.org | grep -m1 ip_address | awk '{print $2}')', $(tail -2 "$CTL/cut-notes.txt" 2>/dev/null | tr '\n' ' ')"
}
do_restore() {
  CUT_AT=0
  sudo pfctl -a com.apple/s6iblock -F all 2>/dev/null
  sudo sed -i '' '/# s6i$/d' /etc/hosts
  sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder 2>/dev/null
  echo "restored at $(now): pf rules $(sudo pfctl -a com.apple/s6iblock -sr 2>/dev/null | grep -c block), hosts lines $(grep -c '# s6i$' /etc/hosts), lookup now '$(dscacheutil -q host -a name artificial-minds.org | grep -m1 ip_address | awk '{print $2}')'"
}
while :; do
  # Watchdog: a cut that nobody restored within 240 s is restored here.
  if [ "$CUT_AT" -gt 0 ] && [ $(( $(date +%s) - CUT_AT )) -gt 240 ]; then echo "watchdog: $(do_restore)"; fi
  for req in "$CTL"/*.req; do
    [ -f "$req" ] || continue
    name="$(basename "$req" .req)"; body="$(cat "$req")"; rm -f "$req"
    case "$name" in
      cut) do_cut > "$CTL/cut.tmp" 2>&1; mv "$CTL/cut.tmp" "$CTL/cut.done" ;;
      restore) do_restore > "$CTL/restore.tmp" 2>&1; mv "$CTL/restore.tmp" "$CTL/restore.done" ;;
      recstart)
        v="$(echo "$body" | head -1)"
        xcrun simctl io "$ID" recordVideo --codec=h264 --force "$VID/$v.mp4" > "$VID/$v.rec.log" 2>&1 &
        echo $! > "$VID/$v.pid"
        for i in $(seq 1 50); do grep -q "Recording started" "$VID/$v.rec.log" 2>/dev/null && break; sleep 0.2; done
        t="$(now)"; echo "$t" > "$VID/$v.start"
        echo "$body" | tail -n +2 > "$VID/$v.opts"
        echo "recording $v started at $t" > "$CTL/recstart.tmp"; mv "$CTL/recstart.tmp" "$CTL/recstart.done" ;;
      recstop)
        v="$(echo "$body" | head -1)"
        pid="$(cat "$VID/$v.pid" 2>/dev/null)"
        [ -n "$pid" ] && kill -INT "$pid" 2>/dev/null
        for i in $(seq 1 300); do kill -0 "$pid" 2>/dev/null || break; sleep 0.2; done
        kill -0 "$pid" 2>/dev/null && st="still running" || st="ended"
        echo "recording $v stopped at $(now) ($st), $(du -h "$VID/$v.mp4" 2>/dev/null | awk '{print $1}')" > "$CTL/recstop.tmp"; mv "$CTL/recstop.tmp" "$CTL/recstop.done" ;;
      *) echo "unknown $name" > "$CTL/$name.tmp"; mv "$CTL/$name.tmp" "$CTL/$name.done" ;;
    esac
  done
  sleep 0.2
done
