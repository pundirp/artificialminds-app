#!/bin/bash
# Blind tester C: give the network back whatever happened.
[ -f /tmp/hosts.blindc.bak ] && sudo cp /tmp/hosts.blindc.bak /etc/hosts
sudo pfctl -a com.apple/250.blindc -F all >/dev/null 2>&1 || true
sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder 2>/dev/null || true
