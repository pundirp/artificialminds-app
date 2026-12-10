#!/usr/bin/env python3
"""Refreshes Starter/ from the live website before a release build (technical design, section 18).

Starter/ is what the app and the widget show on a first launch with no connection: the index,
the search index, and each gallery picture's small file (Starter/pictures/<id>.jpg) so the widget
shows the right picture offline on every day the list covers. Standard library only.

Usage: python3 tools/bundle.py [--site https://artificial-minds.org/]
Stops (exit 1) when the live index fails the app's own checks, so a broken site never ships.
"""
import hashlib, json, os, sys, urllib.request

SITE = sys.argv[sys.argv.index("--site") + 1] if "--site" in sys.argv else "https://artificial-minds.org/"
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(HERE, "Starter")


def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "ArtificialMinds-bundle/1"})
    with urllib.request.urlopen(req, timeout=30) as r:
        return r.read()


def stop(why):
    print("STOPPED: " + why)
    sys.exit(1)


index_bytes = get(SITE + "app.json")
index = json.loads(index_bytes)
if int(str(index.get("schema", "0")).split(".")[0]) != 1:
    stop("app.json is not schema 1")
live = [p for p in index.get("pieces", []) if p.get("status", "live") == "live"]
if not live:
    stop("app.json lists no live piece")
if len(index_bytes) > 200_000:
    stop("app.json is over 200 KB (plan, section 3)")
search_bytes = get(SITE + "search-index.json")
if json.loads(search_bytes).get("v") != 2:
    stop("search-index.json is not format 2 (the app refuses format 1)")

os.makedirs(os.path.join(OUT, "pictures"), exist_ok=True)
open(os.path.join(OUT, "app.json"), "wb").write(index_bytes)
open(os.path.join(OUT, "search-index.json"), "wb").write(search_bytes)
kept = 0
for pic in index.get("pictures", []):
    sizes = pic.get("sizes") or {}
    small = sizes.get("600") or pic.get("file")
    if not small:
        continue
    data = get(small)
    open(os.path.join(OUT, "pictures", pic["id"] + ".jpg"), "wb").write(data)
    kept += 1
print(f"Starter: app.json {len(index_bytes)} bytes ({hashlib.sha256(index_bytes).hexdigest()[:12]}), "
      f"search-index.json {len(search_bytes)} bytes, {kept} small pictures")
