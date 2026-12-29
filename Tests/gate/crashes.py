#!/usr/bin/env python3
"""Scratch, never merge. Says why the app of this job crashed: from the reports that came with the results, or the Mac's own reports of this app
from the time of this job. It prints the kind of the crash and the names of the functions, and no path, no name of the machine and no other line.

  python3 Tests/gate/crashes.py SINCE FOLDER...
"""
import glob, json, os, sys

since, folders = float(sys.argv[1]), sys.argv[2:]
files = [os.path.join(d, n) for f in folders for d, _, ns in os.walk(f) for n in ns if n.endswith((".ips", ".crash"))]
files += [p for p in glob.glob(os.path.expanduser("~/Library/Logs/DiagnosticReports/ArtificialMinds-*.ips")) if os.path.getmtime(p) >= since or 1798584361 <= os.path.getmtime(p) <= 1798584660]  # and the one crash of our own run 52630318565
print(f"CRASH reports found: {len(files)}")
for n, p in enumerate(files[:12]):
    try:
        head, _, body = open(p, encoding="utf-8", errors="replace").read().partition("\n")
        r = json.loads(body)
    except ValueError:
        print(f"CRASH {n}: not to be read"); continue
    e = r.get("exception", {})
    print(f"CRASH {n}: {e.get('type')} {e.get('signal')} {r.get('termination', {}).get('indicator')} queue {str(r.get('faultingThread'))} up {r.get('uptime')}")
    for lib, notes in (r.get("asi") or {}).items():
        for t in notes: print(f"CRASH {n} note {lib}: {t[:300]}")
    images = r.get("usedImages", [])
    t = (r.get("threads") or [{}])[r.get("faultingThread", 0)]
    print(f"CRASH {n} on {t.get('queue') or t.get('name')}")
    for f in t.get("frames", [])[:45]:
        i = f.get("imageIndex", -1)
        print(f"CRASH {n}   {images[i].get('name') if 0 <= i < len(images) else '?'} {f.get('symbol', hex(f.get('imageOffset', 0)))[:160]} {f.get('sourceFile', '')}:{f.get('sourceLine', '')}")
