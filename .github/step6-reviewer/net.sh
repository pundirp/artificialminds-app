#!/bin/bash
# Step 6 reviewer: cuts and restores the simulator's way to the site on the runner (after step4/test-iphones host.sh).
# A Release build has no -uiTestingOffline, so "offline" is made on the Mac: the site's names point nowhere in
# /etc/hosts and a pf rule drops every packet to its addresses. The simulator shares the Mac's network, so the app can
# reach nothing of artificial-minds.org; the runner's own link to GitHub is untouched.
# This is not Airplane Mode: the system still reports a network path, so the app's "No connection" line, which follows
# the system's path, may not show. The report says so.
# Usage: net.sh off | on | check
SITE=artificial-minds.org
case "$1" in
  off)
    IPS4="$(dig +short $SITE A | grep -E '^[0-9.]+$' | tr '\n' ' ')"
    IPS6="$(dig +short $SITE AAAA | grep ':' | tr '\n' ' ')"
    echo "S6R net site addresses: $IPS4 / $IPS6"
    [ -f /tmp/hosts.s6r.bak ] || sudo cp /etc/hosts /tmp/hosts.s6r.bak
    sudo cp /tmp/hosts.s6r.bak /etc/hosts
    printf '0.0.0.0 %s\n0.0.0.0 www.%s\n::1 %s\n::1 www.%s\n' $SITE $SITE $SITE $SITE | sudo tee -a /etc/hosts >/dev/null
    sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder 2>/dev/null
    rules=""
    [ -n "$IPS4" ] && rules="block drop out quick inet from any to { $(echo $IPS4 | sed 's/ /, /g') }"$'\n'
    [ -n "$IPS6" ] && rules="${rules}block drop out quick inet6 from any to { $(echo $IPS6 | sed 's/ /, /g') }"$'\n'
    printf '%s' "$rules" | sudo pfctl -a com.apple/250.s6r -f - 2>&1 | tail -1
    sudo pfctl -E 2>&1 | tail -1
    for ip in $IPS4 $IPS6; do sudo pfctl -k "$ip" >/dev/null 2>&1; done
    echo "S6R net cut"
    ;;
  on)
    if [ -f /tmp/hosts.s6r.bak ]; then sudo cp /tmp/hosts.s6r.bak /etc/hosts; fi
    sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder 2>/dev/null
    sudo pfctl -a com.apple/250.s6r -F all 2>&1 | tail -1
    echo "S6R net restored"
    ;;
  check)
    # A name lookup and a TCP connect only (no HTTP request, so no page is fetched and nothing is counted).
    echo "S6R net check lookup: $(dscacheutil -q host -a name $SITE | grep -E 'ip_address|ipv6' | head -2 | tr '\n' ' ')"
    if nc -z -G 4 $SITE 443 2>/dev/null; then echo "S6R net check connect 443: open"; else echo "S6R net check connect 443: refused or dropped"; fi
    ;;
esac
