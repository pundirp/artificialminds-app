#!/usr/bin/env python3
"""Writes Starter/covers.json from the mock's covers.js: where each essay's page sets its title and lead picture,
per reader width (measured in WebKit by the mock's measure-covers.mjs). Stands in for the index's `cover` field.
y is made relative to the page's own top (the mock's reader adds 64 px above every page; the app adds its bar).
Usage: covers.py <covers.js> <out.json>
"""
import json, sys
SITE = "https://artificial-minds.org/"
TOP = 64
s = open(sys.argv[1]).read()
j = json.loads(s[s.index("{"):s.rindex("}") + 1])
out = {}
for key, c in j.items():
    at = []
    for a in c.get("at", []):
        ti = [[t["t"][0], t["t"][1] - TOP, t["t"][2], t["t"][3], t.get("fs", 34), t.get("lh", 0)] for t in a.get("ti", [])]
        p = a.get("p")
        at.append({"fw": a["fw"], "ti": ti, "p": [p[0], p[1] - TOP, p[2], p[3]] if p else None,
                   "src": SITE + a["src"] if a.get("src") else None})
    out[SITE + key] = {"title": c.get("title"), "at": at}
json.dump({"made": "tools/covers.py from the mock's covers.js (9 December 2026)", "pages": out}, open(sys.argv[2], "w"))
print(len(out), "pages")
