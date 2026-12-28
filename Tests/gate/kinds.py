#!/usr/bin/env python3
"""Which simulator the Mac job makes for a device: system|type|version|name of the newest of its kind, or dashes for none.

  python3 Tests/gate/kinds.py se|ipad|duo|mini

It lists the systems and the kinds of device that this Mac has. It lists no simulator, and changes nothing.
"""
import json
import re
import subprocess
import sys

STARTS = {"se": "iPhone SE (", "ipad": "iPad Pro 13-inch (", "duo": "iPhone Duo", "mini": "iPhone 17 Pro"}


def simctl(what):
    return json.loads(subprocess.check_output(["xcrun", "simctl", "list", "--json", what]))[what]


def main(short):
    systems = sorted((r for r in simctl("runtimes") if r.get("isAvailable") and r["name"].startswith("iOS")),
                     key=lambda r: [int(n) for n in re.findall(r"\d+", r["version"])], reverse=True)
    # The newest of its kind: "iPhone SE (3rd generation)", "iPad Pro 13-inch (M5)", and "iPhone Duo", which has no number.
    start = STARTS[short]
    named = sorted((t for t in simctl("devicetypes") if t["name"].startswith(start) and "Max" not in t["name"]),
                   key=lambda t: int(re.search(r"\d+", t["name"][len(start):] + "0")[0]))
    found = [(r["identifier"], t["identifier"], r["version"], t["name"]) for r in systems for t in reversed(named)
             if any(s.get("identifier") == t["identifier"] for s in r.get("supportedDeviceTypes", []))]
    print("|".join(found[0] if found else ("-", "-", "-", "-")))


if __name__ == "__main__":
    main(sys.argv[1])
