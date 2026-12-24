# Exported attachments to small JPEGs named by what they show: shots.py SRC OUT
import json, os, re, subprocess, sys
src, out = sys.argv[1:3]; os.makedirs(out, exist_ok=True); n = 0
for t in json.load(open(os.path.join(src, "manifest.json"))):
    for a in t.get("attachments", []):
        h = a.get("suggestedHumanReadableName", "")
        if not re.match(r"h\d+-|at-the-failure", h) or n > 160: continue
        name = re.sub(r"[^A-Za-z0-9-]+", "_", re.sub(r"_\d+_[0-9A-F-]{36}.*$", "", h))
        subprocess.run(["sips", "-Z", "1400", "-s", "format", "jpeg", "-s", "formatOptions", "85", os.path.join(src, a["exportedFileName"]), "--out", os.path.join(out, name + ("-%d" % n if h.startswith("at-") else "") + ".jpg")], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL); n += 1
print("VS pictures", n)
