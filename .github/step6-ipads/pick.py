#!/usr/bin/env python3
"""Step 6 tester "ipads": print the UDID of a simulator whose name starts with argv[1], on the newest iOS runtime
that has one. If none exists, create one from the newest device type with that prefix on the newest runtime that
supports it (as ci.yml does for the 13-inch iPad and the mini)."""
import json, re, subprocess, sys

prefix = sys.argv[1]
data = json.loads(subprocess.check_output(["xcrun", "simctl", "list", "--json"]))


def ver(s):
    return [int(x) for x in re.findall(r"\d+", s)]


rts = {r["identifier"]: r for r in data["runtimes"] if r.get("isAvailable") and r["name"].startswith("iOS")}
best = None
for rt, devs in data["devices"].items():
    if rt not in rts:
        continue
    pool = sorted((d for d in devs if d.get("isAvailable") and d["name"].startswith(prefix)), key=lambda d: d["name"])
    if pool:
        cand = (ver(rts[rt]["version"]), pool[-1], rt)
        if best is None or cand[0] > best[0]:
            best = cand
if best:
    print(best[1]["udid"])
    print(f"{best[1]['name']} on {best[2]}", file=sys.stderr)
    sys.exit(0)
types = sorted((t for t in data["devicetypes"] if t["name"].startswith(prefix)), key=lambda t: t["name"])
for t in reversed(types):
    for r in sorted(rts.values(), key=lambda r: ver(r["version"]), reverse=True):
        if any(s.get("identifier") == t["identifier"] for s in r.get("supportedDeviceTypes", [])):
            udid = subprocess.check_output(["xcrun", "simctl", "create", t["name"], t["identifier"], r["identifier"]], text=True).strip()
            print(udid)
            print(f"created {t['name']} on {r['identifier']}", file=sys.stderr)
            sys.exit(0)
sys.exit(1)
