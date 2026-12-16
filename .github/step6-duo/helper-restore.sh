#!/bin/bash
# Step 6 tester "duo": give the site back whatever happened; the counter's hosts stay blocked.
[ -f /tmp/hosts.step6duo.base ] && sudo cp /tmp/hosts.step6duo.base /etc/hosts
sudo pfctl -a com.apple/250.step6duo -F all >/dev/null 2>&1 || true
sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder 2>/dev/null || true
