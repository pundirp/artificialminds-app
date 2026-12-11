#!/usr/bin/env python3
"""Blind tester B: print the UDID of the newest-runtime simulator whose name starts with argv[1] (last by name)."""
import json, re, subprocess, sys
prefix = sys.argv[1]
data = json.loads(subprocess.check_output(["xcrun", "simctl", "list", "devices", "available", "--json"]))
def ver(r):
    m = re.search(r"iOS-(\d+)-(\d+)(?:-(\d+))?$", r)
    return tuple(int(x or 0) for x in m.groups()) if m else None
for r in sorted((r for r in data["devices"] if ver(r)), key=ver, reverse=True):
    pool = sorted((d for d in data["devices"][r] if d["name"].startswith(prefix)), key=lambda d: d["name"])
    if pool:
        d = pool[-1]
        print(d["udid"]); print(f"{d['name']} on {r}", file=sys.stderr); sys.exit(0)
sys.exit(1)
