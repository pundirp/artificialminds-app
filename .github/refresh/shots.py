# Copies only the pictures of tests with a failed run, named by test and step; no text file and no path is copied.
import json, os, re, shutil, sys
src, out, cases = sys.argv[1:4]
try: man = json.load(open(os.path.join(src, "manifest.json")))
except Exception: man = []
bad = {c["test"] for c in json.load(open(cases))["cases"] if c["result"] == "Failed" or any(r[1] == "Failed" for r in c["repetitions"])}
n = 0
for t in man:
    tid = t.get("testIdentifier", "")
    if tid not in bad and not any(k in tid for k in ('RefreshedPagesTests', 'ReaderLayerFixTests')): continue
    name = re.sub(r"\W+", "_", tid)[-70:]
    for a in t.get("attachments", []):
        f = a.get("exportedFileName", "")
        if not f.lower().endswith((".png", ".jpg", ".jpeg", ".heic")) or n >= 150: continue
        h = re.sub(r"\W+", "_", a.get("suggestedHumanReadableName", "")[:60])
        shutil.copy(os.path.join(src, f), os.path.join(out, f"{name}-{n:03d}-{h}{os.path.splitext(f)[1]}")); n += 1
print("SUITE pictures of failed tries:", n)
