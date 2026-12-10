#!/usr/bin/env python3
"""Writes Starter/gallery-marks.json: the colour and shadow of the model's name on each gallery picture.

Stand-in for two fields the website's stillpoint/data.js has (`mark`, the name's colour; `lbl`, "d" for a dark
shadow on a light name or "l" for a light shadow on a dark name) and app.json does not carry yet.
Usage: gallery-marks.py <mock-build.json> <out.json>   (mock-build.json: see tools/home-art-dump.mjs)
"""
import json, sys
b = json.load(open(sys.argv[1]))
out = {p["id"]: {"mark": p.get("mark") or p.get("lc") or "#ddd8cf", "lbl": p.get("lbl") or "d"} for p in b["stillpoint"]}
json.dump({"made": "tools/gallery-marks.py from the mock's build of stillpoint/data.js, 10 December 2026", "marks": out},
          open(sys.argv[2], "w"), indent=0)
print(len(out), "pictures")
