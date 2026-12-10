#!/usr/bin/env python3
"""Writes Starter/home-art.json: what Home needs from the website that app.json does not carry yet.

Stand-in for the index fields `frame`, Home's own pictures, their `tint`, the closed titles and the title lines
(NOTES, "Findings for the website" 4). The gallery is "Still Point Gallery" (the owner, sitting 3), where the
website's home page still says "Stillpoint". Made from the mock's build of the website's own files (its home page script's
FRAMES, its home pictures under img/home/, which are live) and the mock's measured.js tints.

Usage: home-art.py <mock-build.json> <measured.js> <out.json>
  mock-build.json: the output of the mock's build-content.js (tools/home-art-dump.mjs prints it).
The app reads the index's own fields first when they arrive; this file only fills what is missing.
"""
import json, sys

SITE = "https://artificial-minds.org/"
build = json.load(open(sys.argv[1]))
m = open(sys.argv[2]).read()
tints = json.loads(m[m.index("{"):m.rindex("}") + 1])["tint"]

def best(p):
    # the 700w file when there is one (the slices are at most a few hundred points wide), else the src
    for u, w in p.get("set", []):
        if w == 700:
            return u
    return p["src"]

h = build["home"]
cards = []
for c in h["cards"]:
    pics = [{"url": SITE + best(p), "w": p["w"], "h": p["h"], "alt": p.get("alt", ""),
             "tint": tints.get(p["src"]) or tints.get(best(p)) or "#f2f2f2"} for p in c["pics"]]
    closed = [x.replace("Stillpoint Gallery", "Still Point Gallery") for x in c["closed"]]
    card = {"n": c["n"], "address": SITE + c["rel"], "closed": closed,
            "lines": [{"t": l["t"].replace("Stillpoint Gallery", "Still Point Gallery"), "nowrap": bool(l.get("nowrap"))} for l in c["lines"]],
            "when": c["when"], "kind": c["kind"], "far": c["far"], "alt": c.get("alt", ""), "pics": pics}
    fr = c.get("frame")
    if isinstance(fr, list):
        card["frames"] = [{k: f[k] for k in ("bs", "ss") if k in f} for f in fr]
    elif fr:
        card["frame"] = {k: fr[k] for k in ("ink", "bs", "ss", "bclip", "bink") if k in fr}
    cards.append(card)
out = {"made": "tools/home-art.py from the mock's build of the website's files, 10 December 2026",
       "band": {"min": h["band"][0], "vw": h["band"][1], "max": h["band"][2]}, "pr": h["pr"], "pr1": h["pr1"],
       "intro": build.get("intro"), "cards": cards}
json.dump(out, open(sys.argv[3], "w"), ensure_ascii=False, indent=1)
print(len(cards), "cards")
