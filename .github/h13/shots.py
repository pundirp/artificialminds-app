# Exported attachments to small JPEGs named by what they show: shots.py SRC OUT
import json, os, re, subprocess, sys
src, out = sys.argv[1:3]; os.makedirs(out, exist_ok=True); n = 0
for t in json.load(open(os.path.join(src, "manifest.json"))):
    for a in t.get("attachments", []):
        h = a.get("suggestedHumanReadableName", "")
        if ("h13-" not in h and "at-the-failure" not in h) or n > 200: continue
        name = re.sub(r"[^A-Za-z0-9-]+", "_", re.sub(r"_\d+_[0-9A-F-]{36}.*$", "", h))
        if "failure" in h: name = re.sub(r"\W+", "_", t["testIdentifier"])[:80] + "-failed"
        subprocess.run(["sips", "-Z", "1400", "-s", "format", "jpeg", "-s", "formatOptions", "85", os.path.join(src, a["exportedFileName"]), "--out", os.path.join(out, name + ".jpg")], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL); n += 1
print("H13 pictures", n)
