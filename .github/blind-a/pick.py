#!/usr/bin/env python3
"""Blind tester A: list the iPhone device types the newest general iOS runtime supports, with their screens in
points, and create a simulator of the smallest or the largest. Usage: pick.py small|large  (prints the UDID)."""
import json, os, plistlib, re, subprocess, sys

# Points, from Apple's published screen sizes, for when a profile does not say.
KNOWN = {"iPhone SE (2nd generation)": (375, 667), "iPhone SE (3rd generation)": (375, 667),
         "iPhone 12 mini": (375, 812), "iPhone 13 mini": (375, 812), "iPhone 11": (414, 896), "iPhone 11 Pro": (375, 812),
         "iPhone 11 Pro Max": (414, 896), "iPhone 12": (390, 844), "iPhone 12 Pro": (390, 844), "iPhone 12 Pro Max": (428, 926),
         "iPhone 13": (390, 844), "iPhone 13 Pro": (390, 844), "iPhone 13 Pro Max": (428, 926), "iPhone 14": (390, 844),
         "iPhone 14 Plus": (428, 926), "iPhone 14 Pro": (393, 852), "iPhone 14 Pro Max": (430, 932), "iPhone 15": (393, 852),
         "iPhone 15 Plus": (430, 932), "iPhone 15 Pro": (393, 852), "iPhone 15 Pro Max": (430, 932), "iPhone 16": (393, 852),
         "iPhone 16 Plus": (430, 932), "iPhone 16 Pro": (402, 874), "iPhone 16 Pro Max": (440, 956), "iPhone 16e": (390, 844),
         "iPhone 17": (402, 874), "iPhone 17 Pro": (402, 874), "iPhone 17 Pro Max": (440, 956), "iPhone Air": (420, 912),
         "iPhone 17e": (390, 844)}
log = open(os.environ.get("BLIND_LIST", "/dev/stderr"), "a")

def screen(bundle):
    try:
        pr = plistlib.load(open(os.path.join(bundle, "Contents/Resources/profile.plist"), "rb"))
    except Exception as e:
        return None, f"no profile ({e})"
    flat = {}
    def walk(x, path=""):
        if isinstance(x, dict):
            for k, v in x.items(): walk(v, f"{path}/{k}")
        elif isinstance(x, (int, float)) and not isinstance(x, bool):
            flat[path] = x
    walk(pr)
    def find(word):
        ks = [k for k in flat if word.lower() in k.lower() and "screen" in k.lower()]
        return (flat[ks[0]], ks[0]) if ks else (None, None)
    w, kw = find("width"); h, kh = find("height"); s, ks = find("scale")
    if w and h:
        s = s or 1
        if w > 1000 or h > 1000: w, h = w / (s if s > 1 else 3), h / (s if s > 1 else 3)
        return (w, h), f"{kw} {kh} {ks}"
    return None, "keys: " + ", ".join(sorted(flat)[:40])

try:
    rts = json.loads(subprocess.check_output(["xcrun", "simctl", "list", "runtimes", "available", "-j"]))["runtimes"]
    ios = [r for r in rts if r.get("platform") == "iOS" and re.search(r"iOS-\d+-\d+(-\d+)?$", r["identifier"])]
    ios.sort(key=lambda r: [int(x) for x in r["version"].split(".")])
    rt = ios[-1]
    rows = []
    for order, d in enumerate(rt.get("supportedDeviceTypes", [])):
        if d.get("productFamily") != "iPhone" or "Duo" in d["name"]:
            continue
        sz, why = screen(d.get("bundlePath", ""))
        if sz is None and d["name"] in KNOWN:
            sz, why = KNOWN[d["name"]], "known table (" + why[:200] + ")"
        if sz is None:
            log.write(f"{d['name']}: size unknown ({why[:300]})\n"); continue
        rows.append((sz[0] * sz[1], order, sz[0], sz[1], d["name"], d["identifier"]))
        log.write(f"{d['name']}: {sz[0]:g} x {sz[1]:g} pt [{why[:120]}]\n")
    log.write(f"runtime {rt['name']} {rt['version']} ({rt['identifier']})\n")
    small = sorted(rows, key=lambda r: (r[0], r[1]))[0]
    large = sorted(rows, key=lambda r: (-r[0], r[1]))[0]
    pick = small if sys.argv[1] == "small" else large
    udid = subprocess.check_output(["xcrun", "simctl", "create", f"blind-a-{sys.argv[1]}", pick[5], rt["identifier"]]).decode().strip()
    log.write(f"chosen for {sys.argv[1]}: {pick[4]} {pick[2]:g} x {pick[3]:g} pt on iOS {rt['version']}, udid {udid}\n")
    print(udid)
except Exception as e:
    log.write(f"picker failed: {e!r}; falling back by name\n")
    name = "iPhone SE (3rd generation)" if sys.argv[1] == "small" else "iPhone 17 Pro Max"
    devs = json.loads(subprocess.check_output(["xcrun", "simctl", "list", "devices", "available", "-j"]))["devices"]
    for rtid in sorted(devs, reverse=True):
        for d in devs[rtid]:
            if d["name"] == name:
                log.write(f"fallback: {name} on {rtid}\n"); print(d["udid"]); sys.exit(0)
    for rtid in sorted(devs, reverse=True):
        for d in devs[rtid]:
            if d["name"].startswith("iPhone") and "Duo" not in d["name"]:
                log.write(f"fallback: {d['name']} on {rtid}\n"); print(d["udid"]); sys.exit(0)
    sys.exit(1)
