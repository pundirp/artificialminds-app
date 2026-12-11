#!/usr/bin/env python3
"""Writes Website/apple-app-site-association from Starter/app.json (sitting 13, tester C-01): the exact pages the app
has a screen for, their earlier and moved addresses, Home, and a search address; everything else (pictures, files,
feeds, stats, About, Privacy, unknown pages) stays with Safari, so an address the app cannot show never opens it.
Usage: tools/aasa.py"""
import json, urllib.parse
d = json.load(open("Starter/app.json"))
def path(u): return urllib.parse.urlparse(u).path
comps = [
    {"/": "/site-map/site-map.html", "#": "q=*", "comment": "A search address opens the app's search."},
    {"/": "/", "comment": "Home."},
    {"/": "/index.html"},
]
seen = set()
def add(p, comment=None):
    if p in seen: return
    seen.add(p); c = {"/": p}
    if comment: c["comment"] = comment
    comps.append(c)
for x in d["pieces"]:
    if x.get("status", "live") != "live": continue
    add(path(x["url"]))
    for w in ([x["was"]] if isinstance(x.get("was"), str) else x.get("was", [])): add(path(w), "An earlier address.")
    if isinstance(x.get("gallery"), dict): add(path(x["gallery"]["url"]), "The collection; #<id> opens one picture.")
for m in d.get("moved", []): add(path(m["old"]), "A moved address.")
out = {"applinks": {"details": [{"appIDs": ["R4UBQGZ5K9.org.artificial-minds.app"], "components": comps}]}}
json.dump(out, open("Website/apple-app-site-association", "w"), indent=2)
print(len(comps), "components")
