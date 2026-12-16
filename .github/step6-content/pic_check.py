"""Compare the viewer's PIC lines from a job log with Starter/app.json.
Usage: python3 pic_check.py app.json log.txt"""
import json, sys, unicodedata, re
def norm(s):
    s = unicodedata.normalize("NFKC", s or "")
    for a, b in (("“", ""), ("”", ""), ('"', ""), ("‑", "-"), ("’", "'"), (" ", " ")):
        s = s.replace(a, b)
    return " ".join(s.split())
pics = json.load(open(sys.argv[1]))["pictures"]
rows = {}
for line in open(sys.argv[2], errors="replace"):
    m = re.search(r"PIC (\d+)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t(.*)$", line.rstrip("\n"))
    if m:
        rows[int(m.group(1))] = m.groups()[1:]
bad = 0
for k, p in enumerate(pics, 1):
    r = rows.get(k)
    if not r:
        print(f"{k} MISSING {p['id']}"); bad += 1; continue
    vid, title, place, note = r
    errs = []
    if p["id"] not in vid: errs.append(f"id {vid}")
    if norm(title) != norm(p["title"]): errs.append(f"title '{title}'")
    if not re.match(rf"^\s*{k}[ ,]+of 99\s*$", place, re.I): errs.append(f"place {place!r}")
    want = norm(p.get("note"))
    got = norm(note)
    if want == "" and got not in ("", "(no about)", "-", "none"): errs.append(f"note shown where none: '{got[:60]}'")
    if want and got != want: errs.append(f"note differs: '{got[:80]}'")
    if errs: bad += 1; print(k, p["id"], "; ".join(errs))
ids = [r[0] for r in rows.values()]
print(f"lines {len(rows)} distinct ids {len(set(ids))} bad {bad}")
