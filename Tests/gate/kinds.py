#!/usr/bin/env python3
"""Which simulators the Mac job makes: a line for each device, short|system|type|version|name, or dashes for none.

It lists the systems and the kinds of device that this Mac has. It lists no simulator, and changes nothing.
"""
import os, sys; sys.path[:] = [p for p in sys.path if __name__ != "__main__" or os.path.realpath(p) not in (os.path.dirname(os.path.realpath(__file__)), os.getcwd())]   # Python's own modules alone
import json
import re
import subprocess


def simctl(what):
    return json.loads(subprocess.check_output(["xcrun", "simctl", "list", "--json", what]))[what]


def main():
    systems = sorted((r for r in simctl("runtimes") if r.get("isAvailable") and r["name"].startswith("iOS")),
                     key=lambda r: [int(n) for n in re.findall(r"\d+", r["version"])], reverse=True)
    types = simctl("devicetypes")
    for short, start in (("se", "iPhone SE ("), ("ipad", "iPad Pro 13-inch (")):
        # The newest of its kind: "iPhone SE (3rd generation)", "iPad Pro 13-inch (M5)".
        named = sorted((t for t in types if t["name"].startswith(start)),
                       key=lambda t: int(re.search(r"\d+", t["name"][len(start):])[0]))
        found = [(r["identifier"], t["identifier"], r["version"], t["name"]) for r in systems for t in reversed(named)
                 if any(s.get("identifier") == t["identifier"] for s in r.get("supportedDeviceTypes", []))]
        print("|".join((short, *(found[0] if found else ("-", "-", "-", "-")))))


if __name__ == "__main__":
    main()
