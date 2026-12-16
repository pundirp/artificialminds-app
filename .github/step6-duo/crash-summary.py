# Step 4 tester "duo": a short summary of an iOS crash report (.ips) for the job log: the exception, the
# termination reason and the first frames of the crashed thread. Paths of the runner are cut to file names.
import json, sys

path = sys.argv[1]
text = open(path, encoding="utf-8", errors="replace").read()
parts = text.split("\n", 1)
try:
    head = json.loads(parts[0])
    body = json.loads(parts[1]) if len(parts) > 1 else {}
except Exception:
    print(text[:3000])
    sys.exit(0)
print("app:", head.get("app_name"), head.get("app_version"), head.get("bug_type"), head.get("timestamp"))
for k in ("exception", "termination", "asi", "lastExceptionBacktrace", "ktriageinfo"):
    if k in body:
        print(k + ":", json.dumps(body[k])[:1200])
images = body.get("usedImages", [])
threads = body.get("threads", [])
for t in threads:
    if t.get("triggered"):
        print("crashed thread:", t.get("name") or t.get("queue") or "")
        for f in t.get("frames", [])[:25]:
            img = images[f.get("imageIndex", 0)] if images else {}
            name = (img.get("name") or str(img.get("path", "")).split("/")[-1])
            print("  ", name, f.get("symbol", ""), f.get("imageOffset", ""))
        break
