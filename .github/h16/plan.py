import json, sys
inc = []
for l in open(".github/h16/%s.txt" % sys.argv[1]):
    if "|" not in l or l.startswith("#"): continue
    tag, kind, typ, sel = [x.strip() for x in l.split("|")]
    inc.append({"tag": tag, "kind": kind, "type": typ, "sel": sel})
print("matrix=" + json.dumps({"include": inc}))
