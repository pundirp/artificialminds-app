# Copies only the pictures of failing tests, named by test and step; no text file and no path is copied.
import json, os, re, shutil, sys
src, out = sys.argv[1:3]
try: man = json.load(open(os.path.join(src, "manifest.json")))
except Exception: man = []
n = 0
for t in man:
    name = re.sub(r"\W+", "_", t.get("testIdentifier", "test"))[-70:]
    for a in t.get("attachments", []):
        f = a.get("exportedFileName", "")
        if not f.lower().endswith((".png", ".jpg", ".jpeg", ".heic")) or n >= 150: continue
        h = re.sub(r"\W+", "_", a.get("suggestedHumanReadableName", "")[:60])
        shutil.copy(os.path.join(src, f), os.path.join(out, f"{name}-{n:03d}-{h}{os.path.splitext(f)[1]}")); n += 1
print("SUITE pictures of failures:", n)
