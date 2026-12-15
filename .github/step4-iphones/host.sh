#!/bin/bash
# Step 4 tester iphones (after blind/c's tools/blindc/helper.sh): the Mac side of the tests' command channel.
# A test writes DIR/cmd/<id>.cmd with one command; this loop runs it and answers in DIR/done/<id>.out, ending "END".
# Commands: net-off (the site's name and addresses blocked on the Mac), net-on (restored), pbpaste,
# snaps <pass> <name> <seconds,...> (simctl screenshots later, in the background).
SIM="$1"; DIR="$2"; LOG="$3"
mkdir -p "$DIR/cmd" "$DIR/done"
chmod -R 777 "$DIR"
SITE=artificial-minds.org
IPS4="$(dig +short $SITE A | grep -E '^[0-9.]+$' | tr '\n' ' ')"
IPS6="$(dig +short $SITE AAAA | grep ':' | tr '\n' ' ')"
echo "site addresses: $IPS4 / $IPS6" >> "$LOG"
[ -f /tmp/hosts.s4i.bak ] || sudo cp /etc/hosts /tmp/hosts.s4i.bak
run() {
  case "$1" in
    net-off)
      sudo cp /tmp/hosts.s4i.bak /etc/hosts
      printf '0.0.0.0 %s\n0.0.0.0 www.%s\n::1 %s\n::1 www.%s\n' $SITE $SITE $SITE $SITE | sudo tee -a /etc/hosts >/dev/null
      sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder 2>/dev/null
      rules=""
      [ -n "$IPS4" ] && rules="block drop out quick inet from any to { $(echo $IPS4 | sed 's/ /, /g') }"$'\n'
      [ -n "$IPS6" ] && rules="${rules}block drop out quick inet6 from any to { $(echo $IPS6 | sed 's/ /, /g') }"$'\n'
      printf '%s' "$rules" | sudo pfctl -a com.apple/250.s4i -f - 2>&1 | tail -1
      sudo pfctl -E 2>&1 | tail -1
      for ip in $IPS4 $IPS6; do sudo pfctl -k "$ip" >/dev/null 2>&1; done
      echo "cut";;
    net-on)
      sudo cp /tmp/hosts.s4i.bak /etc/hosts
      sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder 2>/dev/null
      sudo pfctl -a com.apple/250.s4i -F all 2>&1 | tail -1
      echo "restored";;
    pbpaste) xcrun simctl pbpaste "$SIM" 2>&1 | head -c 400;;
    snaps\ *)
      # snaps <pass> <name> <s1,s2,...>: simctl screenshots into the pass's folder, in the background.
      set -- $1; pass="$2"; name="$3"; when="$4"
      case "$pass$name" in *[!A-Za-z0-9_-]*) echo "bad name"; return;; esac
      case "$when" in *[!0-9,]*|"") echo "bad times"; return;; esac
      d="$RESULTS/shots/$pass"; mkdir -p "$d"
      ( prev=0; for s in ${when//,/ }; do sleep $((s-prev)); prev=$s
          xcrun simctl io "$SIM" screenshot "$d/host-$name-${s}s.png" >/dev/null 2>&1; echo "$(date +%T) snap $name ${s}s" >> "$LOG"; done ) > /dev/null 2>&1 &
      echo "snaps $name at $when";;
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
  sleep 0.5
done
