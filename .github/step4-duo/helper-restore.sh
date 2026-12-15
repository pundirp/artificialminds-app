#!/bin/bash
# Step 4 tester "duo": give the site back whatever happened; the counter's hosts stay blocked.
[ -f /tmp/hosts.step4duo.base ] && sudo cp /tmp/hosts.step4duo.base /etc/hosts
sudo pfctl -a com.apple/250.step4duo -F all >/dev/null 2>&1 || true
sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder 2>/dev/null || true
