#!/usr/bin/env python3
"""ui-matrix hunt: print the UDID of a simulator of the named device type on the newest or oldest iOS runtime
that supports it, creating one when the image lacks it. Usage: sim.py newest|oldest "Name" ["Fallback" ...]
Only runtimes from iOS 26.0 (the deployment target) count."""
import json, re, subprocess, sys

which, names = sys.argv[1], sys.argv[2:]
d = json.loads(subprocess.check_output(["xcrun", "simctl", "list", "--json"]))

def ver(s):
    return [int(x) for x in re.findall(r"\d+", s)]

runtimes = [r for r in d["runtimes"] if r.get("isAvailable") and r["name"].startswith("iOS") and ver(r["version"]) >= [26, 0]]
runtimes.sort(key=lambda r: ver(r["version"]), reverse=(which == "newest"))
print("iOS runtimes:", ", ".join(f'{r["version"]} ({r["buildversion"]})' for r in runtimes), file=sys.stderr)
types = {t["name"]: t["identifier"] for t in d["devicetypes"]}
for r in runtimes:                       # the runtime first: "oldest" must stay the oldest
    for name in names:
        tid = types.get(name)
        if not tid or not any(t.get("identifier") == tid for t in r.get("supportedDeviceTypes", [])):
            continue
        have = [x for x in d["devices"].get(r["identifier"], []) if x["name"] == name and x.get("isAvailable")]
        if have:
            udid = have[0]["udid"]
        else:
            udid = subprocess.check_output(["xcrun", "simctl", "create", name, tid, r["identifier"]], text=True).strip()
        print(f"{name} on iOS {r['version']}: {udid}", file=sys.stderr)
        print(udid)
        sys.exit(0)
print("none of", names, file=sys.stderr)
sys.exit(1)
