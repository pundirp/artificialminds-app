#!/usr/bin/env python3
"""Step 6 tester iphones: create a fresh simulator of the named iPhone on the newest iOS runtime that supports it.
Usage: pick.py se|17|pm  (prints the UDID). se = iPhone SE (3rd generation), 17 = iPhone 17, pm = iPhone 17 Pro Max.
A new device each time, so every job starts from an erased simulator."""
import json, os, re, subprocess, sys

NAMES = {"se": "iPhone SE (3rd generation)", "17": "iPhone 17", "pm": "iPhone 17 Pro Max"}
log = open(os.environ.get("S6_LIST", "/dev/stderr"), "a")
key = sys.argv[1]
name = NAMES[key]
d = json.loads(subprocess.check_output(["xcrun", "simctl", "list", "--json"]))
types = [t for t in d["devicetypes"] if t["name"] == name]
if not types:
    log.write(f"S6I no device type named {name}\n")
    sys.exit(1)
tid = types[0]["identifier"]
rts = sorted([r for r in d["runtimes"] if r.get("isAvailable") and r["name"].startswith("iOS")
              and any(t.get("identifier") == tid for t in r.get("supportedDeviceTypes", []))],
             key=lambda r: [int(x) for x in re.findall(r"\d+", r["version"])], reverse=True)
if not rts:
    log.write(f"S6I no runtime supports {name}\n")
    sys.exit(1)
rt = rts[0]
udid = subprocess.check_output(["xcrun", "simctl", "create", f"s6i-{key}", tid, rt["identifier"]]).decode().strip()
log.write(f"S6I device {key}: {name} on {rt['name']} {rt['version']}, udid {udid}\n")
print(udid)
