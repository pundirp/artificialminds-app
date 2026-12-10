#!/usr/bin/env python3
"""Prints the UDID of an available simulator on the newest iOS runtime.

Usage: pick-simulator.py iPhone|iPad|Duo [preferred name ...]
Reads `xcrun simctl list devices available --json`. Names on GitHub's image change with each
image update, so the workflow never hard-codes one: it takes a preferred name when present and
otherwise any device of the family on the newest iOS runtime. Exit 1 when none (the Duo is optional).
"""
import json, re, subprocess, sys

family = sys.argv[1]
preferred = sys.argv[2:]
data = json.loads(subprocess.check_output(["xcrun", "simctl", "list", "devices", "available", "--json"]))

def version(runtime):
    m = re.search(r"iOS-(\d+)-(\d+)(?:-(\d+))?$", runtime)
    return tuple(int(x or 0) for x in m.groups()) if m else None

runtimes = sorted((r for r in data["devices"] if version(r)), key=version, reverse=True)
for runtime in runtimes:
    devices = data["devices"][runtime]
    if family == "Duo":
        pool = [d for d in devices if "Duo" in d["name"]]
    elif family == "iPhone":
        pool = [d for d in devices if d["name"].startswith("iPhone") and "Duo" not in d["name"]]
    else:
        pool = [d for d in devices if d["name"].startswith(family)]
    if not pool:
        continue
    for name in preferred:
        for d in pool:
            if d["name"] == name:
                print(d["udid"]); print(f"{d['name']} on {runtime}", file=sys.stderr); sys.exit(0)
    d = sorted(pool, key=lambda d: d["name"])[-1]
    print(d["udid"]); print(f"{d['name']} on {runtime}", file=sys.stderr); sys.exit(0)
sys.exit(1)
