#!/usr/bin/env python3
"""Find, or create, the simulators for the store screenshots.

Usage: simulators.py "slot:Name|Fallback;slot2:Name" [create-slot ...]

For each slot the first name that exists on this image is used. A slot named in the create list may be created from
its device type on the newest iOS runtime that supports it. Prints one line, list=slot:UDID slot2:UDID, for
$GITHUB_OUTPUT, and a readable summary on stderr. A slot with no simulator is left out (the Duo is optional).
"""
import json
import re
import subprocess
import sys


def simctl_json():
    return json.loads(subprocess.check_output(["xcrun", "simctl", "list", "--json"]))


def version_key(r):
    return [int(x) for x in re.findall(r"\d+", r.get("version", "0"))]


def find(d, name):
    best = None
    for rt, devices in d["devices"].items():
        if "iOS" not in rt:
            continue
        for x in devices:
            if x["name"] == name and x.get("isAvailable"):
                best = x["udid"]
    return best


def create(d, name):
    types = [t for t in d["devicetypes"] if t["name"] == name]
    if not types:
        return None
    tid = types[0]["identifier"]
    rts = sorted([r for r in d["runtimes"] if r.get("isAvailable") and r["name"].startswith("iOS")
                  and any(t.get("identifier") == tid for t in r.get("supportedDeviceTypes", []))],
                 key=version_key, reverse=True)
    if not rts:
        return None
    out = subprocess.run(["xcrun", "simctl", "create", name, tid, rts[0]["identifier"]], capture_output=True, text=True)
    return out.stdout.strip() or None


def main():
    spec, creatable = sys.argv[1], set(sys.argv[2:])
    d = simctl_json()
    chosen = []
    for part in spec.split(";"):
        slot, names = part.split(":", 1)
        names = names.split("|")
        udid, used = None, None
        for n in names:
            udid = find(d, n)
            if udid:
                used = n
                break
        if not udid and slot in creatable:
            for n in names:
                udid = create(d, n)
                if udid:
                    used = n + " (created)"
                    d = simctl_json()
                    break
        print(f"{slot}: {used or 'none on this image'} {udid or ''}", file=sys.stderr)
        if udid:
            chosen.append(f"{slot}:{udid}")
    print("list=" + " ".join(chosen))


if __name__ == "__main__":
    main()
