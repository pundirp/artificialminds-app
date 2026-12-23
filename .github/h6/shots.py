# Exported attachments to small JPEGs named by what they show: shots.py SRC OUT
import json, os, re, subprocess, sys
src, out = sys.argv[1:3]; os.makedirs(out, exist_ok=True); n = 0
for t in json.load(open(os.path.join(src, "manifest.json"))):
    for a in t.get("attachments", []):
        h = a.get("suggestedHumanReadableName", "")
        if "v2-" not in h and "polish-" not in h and "-VW-" not in h or n > 260: continue
        name = re.sub(r"[^A-Za-z0-9-]+", "_", re.sub(r"_\d+_[0-9A-F-]{36}.*$", "", h))
        subprocess.run(["sips", "-Z", "1300", "-s", "format", "jpeg", "-s", "formatOptions", "70", os.path.join(src, a["exportedFileName"]), "--out", os.path.join(out, name + ".jpg")], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL); n += 1
print("V2 pictures", n)
