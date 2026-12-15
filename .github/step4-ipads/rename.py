#!/usr/bin/env python3
"""Step 4 tester "ipads": give exported attachments readable names (from manifest.json) and shrink the PNG
screenshots to JPEG with sips (long side at most 1800 px), so the artifact stays small.
Usage: rename.py <export dir> <out dir>"""
import json, os, re, shutil, subprocess, sys

src, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
man = os.path.join(src, "manifest.json")
names = {}
if os.path.exists(man):
    try:
        data = json.load(open(man))
        for test in data if isinstance(data, list) else []:
            for a in test.get("attachments", []):
                f = a.get("exportedFileName")
                n = a.get("suggestedHumanReadableName") or f
                if f:
                    names[f] = n
    except Exception as e:  # keep going with the raw names
        print("manifest unreadable:", e)
for f in sorted(os.listdir(src)):
    p = os.path.join(src, f)
    if f == "manifest.json" or not os.path.isfile(p):
        continue
    n = names.get(f, f)
    base, ext = os.path.splitext(n)
    base = re.sub(r"_\d+_[0-9A-Fa-f-]{36}$", "", base)
    base = re.sub(r"[^A-Za-z0-9._+-]", "_", base)
    if ext.lower() == ".png":
        dst = os.path.join(out, base + ".jpg")
        r = subprocess.run(["sips", "-Z", "1800", "-s", "format", "jpeg", "-s", "formatOptions", "78", p, "--out", dst],
                           capture_output=True, text=True)
        if r.returncode != 0:
            shutil.copy(p, os.path.join(out, base + ext))
    else:
        shutil.copy(p, os.path.join(out, base + (ext or ".txt")))
print(len(os.listdir(out)), "files in", out)
