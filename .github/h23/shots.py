# Exported attachments under the names they show, as they are: shots.py SRC OUT
import json, os, re, shutil, sys
src, out = sys.argv[1:3]; os.makedirs(out, exist_ok=True); n = 0
for t in json.load(open(os.path.join(src, "manifest.json"))):
    for a in t.get("attachments", []):
        h = a.get("suggestedHumanReadableName", "")
        if not re.match(r"(h23-|at-the-failure)", h) or n > 260: continue
        name = re.sub(r"[^A-Za-z0-9-]+", "_", re.sub(r"_\d+_[0-9A-F-]{36}.*$", "", h)); n += 1
        if h.startswith("at-the"): name = t.get("testIdentifier", "x").split("/")[-1].strip("()") + "-failure"
        if os.path.exists(os.path.join(out, name + ".png")): name += "-%d" % n
        shutil.copy(os.path.join(src, a["exportedFileName"]), os.path.join(out, name + ".png"))
print("VS pictures", n)
