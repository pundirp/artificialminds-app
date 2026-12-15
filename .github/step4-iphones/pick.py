#!/usr/bin/env python3
"""Step 4 tester iphones: create a simulator of the named iPhone on the newest iOS runtime that supports it.
Usage: pick.py small|large  (prints the UDID). small = iPhone SE (3rd generation), large = iPhone 17 Pro Max."""
import json, os, re, subprocess, sys

NAMES = {"small": "iPhone SE (3rd generation)", "large": "iPhone 17 Pro Max"}
log = open(os.environ.get("S4_LIST", "/dev/stderr"), "a")
name = NAMES[sys.argv[1]]
d = json.loads(subprocess.check_output(["xcrun", "simctl", "list", "--json"]))
types = [t for t in d["devicetypes"] if t["name"] == name]
if not types:
    log.write(f"no device type named {name}\n")
    sys.exit(1)
tid = types[0]["identifier"]
rts = sorted([r for r in d["runtimes"] if r.get("isAvailable") and r["name"].startswith("iOS")
              and any(t.get("identifier") == tid for t in r.get("supportedDeviceTypes", []))],
             key=lambda r: [int(x) for x in re.findall(r"\d+", r["version"])], reverse=True)
if not rts:
    log.write(f"no runtime supports {name}\n")
    sys.exit(1)
rt = rts[0]
udid = subprocess.check_output(["xcrun", "simctl", "create", f"s4i-{sys.argv[1]}", tid, rt["identifier"]]).decode().strip()
log.write(f"chosen for {sys.argv[1]}: {name} on {rt['name']} {rt['version']} ({rt['identifier']}), udid {udid}\n")
print(udid)
