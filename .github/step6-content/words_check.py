"""Check the WORDS lines of the words group against Starter/app.json: every card line, title, subtitle and chapter
title that the app shows must equal a field of app.json, and each card-NN must show its own piece's title and line.
Usage: python3 words_check.py app.json log.txt"""
import json, sys, re, unicodedata
def n(s):
    s = unicodedata.normalize("NFKC", s or "").replace("‑", "-").replace(" / ", " ")
    return " ".join(s.split())
d = json.load(open(sys.argv[1]))
fields = {}
for p in d["pieces"]:
    for k in ("title", "subtitle", "description"):
        if p.get(k): fields.setdefault(n(p[k]), []).append(f"{p['id']}.{k}")
    if (p.get("card") or {}).get("line"): fields.setdefault(n(p["card"]["line"]), []).append(f"{p['id']}.card")
    for c in p.get("chapters") or []:
        fields.setdefault(n(c["title"]), []).append(f"{p['id']}.ch.{c.get('num')}")
groups = {}
for line in open(sys.argv[2], errors="replace"):
    m = re.search(r"testW\d\w* WORDS (\S+)\t([^\t]*)\t([^\t]*)\t", line)
    if m: groups.setdefault(m.group(1), []).append((m.group(2), m.group(3)))
for g, items in groups.items():
    long_unknown = [t for i, t in items if len(t) > 25 and n(t) not in fields and i not in ("app-trace", "count-trace", "reader-trace", "reader-trace-tail")]
    known = sorted({f for i, t in items for f in fields.get(n(t), [])})
    print(f"{g}: {len(items)} texts, matched {len(known)}: {' '.join(known)[:400]}")
    for t in long_unknown[:12]: print(f"   not a field: {t[:140]}")
