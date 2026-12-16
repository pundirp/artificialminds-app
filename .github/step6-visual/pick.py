#!/usr/bin/env python3
"""Step 6 visual: the UDID of a simulator by name, created from its device type when the image lacks it.

Usage: pick.py NAME
NAME is matched exactly first, then as a prefix ("iPad mini" matches "iPad mini (A17 Pro)"), on the newest iOS
runtime that has it. The Duo is taken as ci.yml takes it (tools/pick-simulator.py Duo). Prints the UDID on stdout
and "S6V pick <name> on <runtime>" on stderr; exit 1 when there is none.
"""
import json, re, subprocess, sys

name = sys.argv[1]
if "Duo" in name:
    r = subprocess.run(["python3", "tools/pick-simulator.py", "Duo", name], capture_output=True, text=True)
    if r.returncode == 0 and r.stdout.strip():
        print(r.stdout.strip()); print("S6V pick Duo: " + r.stderr.strip(), file=sys.stderr); sys.exit(0)
    print("S6V pick no Duo simulator on this image", file=sys.stderr); sys.exit(1)

def ver(s):
    return [int(x) for x in re.findall(r"\d+", s)]

d = json.loads(subprocess.check_output(["xcrun", "simctl", "list", "--json"]))
rts = {r["identifier"]: r for r in d["runtimes"] if r.get("isAvailable") and r["name"].startswith("iOS")}
order = sorted(rts, key=lambda k: ver(rts[k]["version"]), reverse=True)
for match in (lambda n: n == name, lambda n: n.startswith(name)):
    for rid in order:
        for dev in d["devices"].get(rid, []):
            if dev.get("isAvailable") and match(dev["name"]):
                print(dev["udid"]); print(f"S6V pick {dev['name']} on {rts[rid]['name']}", file=sys.stderr); sys.exit(0)
for match in (lambda n: n == name, lambda n: n.startswith(name)):
    types = [t for t in d["devicetypes"] if match(t["name"])]
    if not types:
        continue
    t = sorted(types, key=lambda t: t["name"])[-1]
    for rid in order:
        if any(x.get("identifier") == t["identifier"] for x in rts[rid].get("supportedDeviceTypes", [])):
            r = subprocess.run(["xcrun", "simctl", "create", t["name"], t["identifier"], rid], capture_output=True, text=True)
            if r.returncode == 0:
                print(r.stdout.strip()); print(f"S6V pick created {t['name']} on {rts[rid]['name']}", file=sys.stderr); sys.exit(0)
print(f"S6V pick none for {name}", file=sys.stderr)
sys.exit(1)
