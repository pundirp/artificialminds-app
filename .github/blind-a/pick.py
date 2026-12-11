#!/usr/bin/env python3
"""Blind tester A: list the iPhone device types the newest iOS runtime supports, with their screens in points,
and create a simulator of the smallest or the largest. Usage: pick.py small|large  (prints the UDID)."""
import json, os, plistlib, subprocess, sys

which = sys.argv[1]
rts = json.loads(subprocess.check_output(["xcrun", "simctl", "list", "runtimes", "available", "-j"]))["runtimes"]
import re
ios = [r for r in rts if r.get("platform") == "iOS" and r.get("isAvailable", True)
       and re.search(r"iOS-\d+-\d+(-\d+)?$", r["identifier"])]   # not the device-specific runtimes
ios.sort(key=lambda r: [int(x) for x in r["version"].split(".")])
rt = ios[-1]
rows = []
for d in rt.get("supportedDeviceTypes", []):
    if d.get("productFamily") != "iPhone" or "Duo" in d["name"]:
        continue
    try:
        pr = plistlib.load(open(os.path.join(d["bundlePath"], "Contents/Resources/profile.plist"), "rb"))
        w = pr["mainScreenWidth"] / pr["mainScreenScale"]; h = pr["mainScreenHeight"] / pr["mainScreenScale"]
    except Exception as e:
        print(f"skip {d['name']}: {e}", file=sys.stderr); continue
    rows.append((w * h, w, h, d["name"], d["identifier"]))
rows.sort()
with open(os.environ.get("BLIND_LIST", "/dev/stderr"), "a") as f:
    f.write(f"runtime {rt['name']} {rt['version']} ({rt['identifier']})\n")
    for a, w, h, n, i in rows:
        f.write(f"{n}: {w:g} x {h:g} pt ({i})\n")
pick = rows[0] if which == "small" else rows[-1]
udid = subprocess.check_output(["xcrun", "simctl", "create", f"blind-a-{which}", pick[4], rt["identifier"]]).decode().strip()
with open(os.environ.get("BLIND_LIST", "/dev/stderr"), "a") as f:
    f.write(f"chosen for {which}: {pick[3]} {pick[1]:g} x {pick[2]:g} pt on iOS {rt['version']}, udid {udid}\n")
print(udid)
