#!/usr/bin/env python3
"""Step 4 tester duo (copied from blind/c): name the exported attachments by their test names (manifest.json from xcresulttool)."""
import json, os, re, sys
d = sys.argv[1]
m = os.path.join(d, "manifest.json")
if not os.path.exists(m):
    sys.exit(0)
for t in json.load(open(m)):
    for a in t.get("attachments", []):
        src = os.path.join(d, a["exportedFileName"])
        if not os.path.exists(src):
            continue
        ext = os.path.splitext(a["exportedFileName"])[1]
        name = a.get("suggestedHumanReadableName") or a["exportedFileName"]
        name = re.sub(r"_\d+_[0-9A-F-]{36}", "", name)
        name = re.sub(r"[^A-Za-z0-9._+-]", "_", os.path.splitext(name)[0])[:150] + ext
        dst = os.path.join(d, name)
        i = 1
        while os.path.exists(dst):
            dst = os.path.join(d, f"{os.path.splitext(name)[0]}~{i}{ext}"); i += 1
        os.rename(src, dst)
