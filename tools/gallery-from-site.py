#!/usr/bin/env python3
"""Rebuilds the gallery's picture records in Starter/app.json and Starter/gallery-marks.json from the website's
stillpoint/data.js (live-site-3, 14 December 2026: the site re-cropped 9 pictures and re-coloured 7 names, while the
bundled records stayed at 9 December's, so the grid cropped those pictures and the viewer drew bands round them).

What it takes from each data.js entry, for the picture with the same id:
  w, h      -> the record's width and height (the shape the grid and the viewer draw)
  widths    -> the record's sizes (only the copies the site has; a size it no longer lists gave 404)
  lc        -> the record's colour, and gallery-marks.json's mark (the name's colour)
  lbl       -> gallery-marks.json's lbl ("d" a dark shadow on a light name, "l" a light one on a dark name)
Titles, makers, notes, files and the order are checked, not changed: a picture added, taken out or moved needs its
small copy bundled too (tools/bundle-files.py), so the tool stops and says so. gallery.hash and gallery.bytes are set to
the data.js bytes read.

Usage (from the repository root): tools/gallery-from-site.py [data.js file or URL]   (default: the live data.js)
Standard library only.
"""
import hashlib, json, sys, urllib.parse, urllib.request

SITE = "https://artificial-minds.org/"
DATA = SITE + "stillpoint/data.js"
src = sys.argv[1] if len(sys.argv) > 1 else DATA

if src.startswith("https://"):
    req = urllib.request.Request(src, headers={"User-Agent": "artificial-minds-app-bundle"})
    with urllib.request.urlopen(req, timeout=60) as r:
        raw = r.read()
else:
    raw = open(src, "rb").read()
text = raw.decode("utf-8")
start = text.index("window.GALLERY = ") + len("window.GALLERY = ")
gallery = json.loads(text[start:text.index("];", start) + 1])


def address(path):
    """A data.js path ("_img/Opus 5.5/x-600w.jpg") as the index writes it (spaces as %20)."""
    return urllib.parse.urljoin(DATA, urllib.parse.quote(path))


index = json.load(open("Starter/app.json"))
marks_file = json.load(open("Starter/gallery-marks.json"))
pictures = index["pictures"]
live_ids = [o["id"] for o in gallery]
ours = [p["id"] for p in pictures]
if live_ids != ours:
    sys.exit("gallery-from-site: data.js lists other pictures or another order than Starter/app.json "
             f"(added {sorted(set(live_ids) - set(ours))}, gone {sorted(set(ours) - set(live_ids))}); "
             "bundle their small copies first (tools/bundle-files.py)")

changed = []
marks = {}
for p, o in zip(pictures, gallery):
    for field, live in (("title", o["title"]), ("maker", o.get("artist")), ("note", o.get("note", "")),
                        ("file", address(o["src"]))):
        if p.get(field, "" if field == "note" else None) != live:
            sys.exit(f"gallery-from-site: {p['id']}'s {field} differs from data.js; refresh it on purpose")
    new = {"width": o["w"], "height": o["h"],
           "sizes": {k: address(v) for k, v in sorted((o.get("widths") or {}).items(), key=lambda kv: int(kv[0]))},
           "colour": o["lc"]}
    diff = [k for k in new if p.get(k) != new[k]]
    if diff:
        changed.append(f"{p['id']}: " + ", ".join(f"{k} {p.get(k)} -> {new[k]}" for k in diff))
        p.update(new)
    marks[p["id"]] = {"mark": o["lc"], "lbl": o.get("lbl") or "d"}

old_marks = marks_file["marks"]
for k, m in marks.items():
    if old_marks.get(k) != m:
        changed.append(f"{k}: name {old_marks.get(k)} -> {m}")
index["gallery"]["hash"] = hashlib.sha256(raw).hexdigest()
index["gallery"]["bytes"] = len(raw)

json.dump(index, open("Starter/app.json", "w"), ensure_ascii=False, indent=1)
json.dump({"made": "tools/gallery-from-site.py from the website's stillpoint/data.js (sha256 %s)"
                   % index["gallery"]["hash"][:16], "marks": marks},
          open("Starter/gallery-marks.json", "w"), indent=0)
print(f"{len(gallery)} pictures; {len(changed)} changes:")
for c in changed:
    print("  " + c)
