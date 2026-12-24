import json, sys
inc = []
for l in open(".github/h20/%s.txt" % (sys.argv[1] if len(sys.argv) > 1 else "mac")):
    if "|" not in l or l.startswith("#"): continue
    tag, host, kind, typ, sel = [x.strip() for x in l.split("|")]
    inc.append({"tag": tag, "host": host, "kind": kind, "type": typ, "sel": sel})
print("matrix=" + json.dumps({"include": inc}))
