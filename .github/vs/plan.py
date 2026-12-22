import json
inc = []
for l in open(".github/vs/mac.txt"):
    if "|" not in l or l.startswith("#"): continue
    tag, kind, typ, high, sel = [x.strip() for x in l.split("|")]
    inc.append({"tag": tag, "kind": kind, "type": typ, "high": high, "sel": sel})
print("matrix=" + json.dumps({"include": inc}))
