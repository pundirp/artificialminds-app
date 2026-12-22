# Answers the walker's few requests to the simulator (text size, light or dark), for this job's simulator only.
# Usage: hostd.py UDID FOLDER. Ends when FOLDER/host.stop exists.
import os, subprocess, sys, time
udid, d = sys.argv[1], sys.argv[2]
SIZES = {"extra-small", "small", "medium", "large", "extra-large", "extra-extra-large", "extra-extra-extra-large", "accessibility-medium",
         "accessibility-large", "accessibility-extra-large", "accessibility-extra-extra-large", "accessibility-extra-extra-extra-large"}
while not os.path.exists(d + "/host.stop"):
    try:
        ask = open(d + "/host.ask").read().split()
        os.remove(d + "/host.ask")
    except OSError:
        time.sleep(0.2); continue
    cmd = None
    if len(ask) == 2 and ask[0] == "textsize" and ask[1] in SIZES: cmd = ["content_size", ask[1]]
    if len(ask) == 2 and ask[0] == "appearance" and ask[1] in ("light", "dark"): cmd = ["appearance", ask[1]]
    ok = False
    if cmd: ok = subprocess.run(["xcrun", "simctl", "ui", udid] + cmd, capture_output=True).returncode == 0
    with open(d + "/host.tmp", "w") as f: f.write("ok" if ok else "refused")
    os.replace(d + "/host.tmp", d + "/host.done")
