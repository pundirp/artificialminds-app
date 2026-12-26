import json
inc = []
for l in open(".github/brk/mac.txt"):
    if "|" not in l or l.startswith("#"): continue
    tag, kind, typ, sel = [x.strip() for x in l.split("|")]
    inc.append({"tag": tag, "kind": kind, "type": typ, "sel": sel})
print("matrix=" + json.dumps({"include": inc}))
