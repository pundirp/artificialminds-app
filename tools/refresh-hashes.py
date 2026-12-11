#!/usr/bin/env python3
"""Sets every hash and size in Starter/app.json to the bytes the live site serves today (sweep D-F13: the site has
no app.json yet, a 1.1 matter, so the bundled index is the app's only one; stale hashes made every page a second
fetch). Usage: tools/refresh-hashes.py (from the repository root)"""
import hashlib, json, urllib.request
p = "Starter/app.json"; d = json.load(open(p))
def fetch(u):
    with urllib.request.urlopen(urllib.request.Request(u.replace(" ", "%20"), headers={"User-Agent": "artificial-minds-app-bundle"}), timeout=60) as r:
        b = r.read()
    return hashlib.sha256(b).hexdigest(), len(b)
n = 0
for x in d["pieces"]:
    for o in [x] + ([x["gallery"]] if isinstance(x.get("gallery"), dict) else []):
        if "url" in o and "hash" in o:
            o["hash"], o["bytes"] = fetch(o["url"]); n += 1
g = d.get("gallery")
if g and g.get("data"):
    g["hash"], g["bytes"] = fetch(g["data"]); n += 1
json.dump(d, open(p, "w"), ensure_ascii=False, indent=1)
print(n, "hashes set")
