#!/bin/bash
# Step 6 stability: cut or restore every way from this Mac (and so from the simulator and its Safari) to the live site,
# so that a tap that leaves the app can never count a visit (brief 4.7). The cut is checked by name resolution only;
# nothing is ever sent to the site to check it.
SITE=artificial-minds.org
case "$1" in
  off)
    [ -f /tmp/hosts.s6s.bak ] || sudo cp /etc/hosts /tmp/hosts.s6s.bak
    IPS4="$(dig +short $SITE A | grep -E '^[0-9.]+$' | tr '\n' ' ')"
    IPS6="$(dig +short $SITE AAAA | grep ':' | tr '\n' ' ')"
    sudo cp /tmp/hosts.s6s.bak /etc/hosts
    printf '0.0.0.0 %s\n0.0.0.0 www.%s\n::1 %s\n::1 www.%s\n' $SITE $SITE $SITE $SITE | sudo tee -a /etc/hosts >/dev/null
    sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder 2>/dev/null
    rules=""
    [ -n "$IPS4" ] && rules="block drop out quick inet from any to { $(echo $IPS4 | sed 's/ /, /g') }"$'\n'
    [ -n "$IPS6" ] && rules="${rules}block drop out quick inet6 from any to { $(echo $IPS6 | sed 's/ /, /g') }"$'\n'
    printf '%s' "$rules" | sudo pfctl -a com.apple/250.s6s -f - 2>&1 | tail -1
    sudo pfctl -E 2>&1 | tail -1
    for ip in $IPS4 $IPS6; do sudo pfctl -k "$ip" >/dev/null 2>&1; done
    sleep 1
    echo "site cut: $(dscacheutil -q host -a name $SITE | grep -E 'address' | tr '\n' ' ') pf rules: $(sudo pfctl -a com.apple/250.s6s -s rules 2>/dev/null | wc -l | tr -d ' ')";;
  on)
    [ -f /tmp/hosts.s6s.bak ] && sudo cp /tmp/hosts.s6s.bak /etc/hosts
    sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder 2>/dev/null
    sudo pfctl -a com.apple/250.s6s -F all 2>&1 | tail -1
    echo "site restored";;
esac
