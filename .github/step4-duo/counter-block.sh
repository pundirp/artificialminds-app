#!/bin/bash
# Step 4 tester "duo": the live visit counter's hosts never resolve on this Mac (and so not in the simulator).
# Makes /tmp/hosts.step4duo.base (the image's hosts file plus the block) once and puts it in place.
[ -f /tmp/hosts.step4duo.orig ] || sudo cp /etc/hosts /tmp/hosts.step4duo.orig
if [ ! -f /tmp/hosts.step4duo.base ]; then
  cp /tmp/hosts.step4duo.orig /tmp/hosts.step4duo.base
  printf '0.0.0.0 artificialminds.goatcounter.com\n0.0.0.0 gc.zgo.at\n::1 artificialminds.goatcounter.com\n::1 gc.zgo.at\n' >> /tmp/hosts.step4duo.base
fi
sudo cp /tmp/hosts.step4duo.base /etc/hosts
sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder 2>/dev/null || true
echo "counter hosts blocked: $(grep -c goatcounter /etc/hosts) line(s); gc.zgo.at answers: $(curl -sS -m 5 -o /dev/null -w '%{http_code}' https://gc.zgo.at/count.js 2>&1 | tail -1)"
