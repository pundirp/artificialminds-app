#!/usr/bin/env python3
"""Adds the website's card drawings to Starter/files (sitting 13): the menu's drawing of every essay
(img/menu/p<id>.webp) and the carved "-card" sketch of every experiment, from the live site, so the app's cards
show them on a first launch with no connection. Usage: tools/bundle-cards.py (from the repository root)"""
import hashlib, json, urllib.request
SITE = "https://artificial-minds.org/"
m = json.load(open("Starter/files/manifest.json"))
idx = json.load(open("Starter/app.json"))
urls = []
for p in idx["pieces"]:
    if p.get("status", "live") != "live": continue
    if p["kind"] == "experiment" and p.get("card", {}).get("url", "").endswith(".webp"):
        urls.append(p["card"]["url"].replace(".webp", "-card.webp"))
    elif p["kind"] == "essay":
        urls.append(SITE + "img/menu/p%s.webp" % p["id"])
n = 0
for u in urls:
    try:
        with urllib.request.urlopen(urllib.request.Request(u, headers={"User-Agent": "artificial-minds-app-bundle"}), timeout=60) as r:
            data = r.read()
    except Exception as e:
        print("missing", u, e); continue
    name = hashlib.sha256(u.encode()).hexdigest()[:20] + ".webp"
    open("Starter/files/" + name, "wb").write(data); m["files"][u] = name; n += 1
json.dump(m, open("Starter/files/manifest.json", "w"), indent=0, sort_keys=True)
print(n, "drawings bundled")
