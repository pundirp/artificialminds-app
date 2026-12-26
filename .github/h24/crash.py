# Temporary: what broke, from the crash reports that the test tool put into the result: kind, words and the top of the stack, names alone.
import glob, json, os, re, sys
for p in glob.glob(sys.argv[1] + "/**/*.ips", recursive=True):
    if "ArtificialMinds" not in os.path.basename(p): continue
    try: head, body = open(p, errors="replace").read().split("\n", 1); d = json.loads(body)
    except Exception as e: print("CRASH unreadable", type(e).__name__); continue
    print("CRASH", d.get("exception", {}).get("type"), d.get("exception", {}).get("signal"), json.dumps(d.get("termination", {}).get("reasons", ""))[:300], json.dumps(d.get("asi", ""))[:500])
    im = d.get("usedImages", [])
    for f in d["threads"][d.get("faultingThread", 0)]["frames"][:45]:
        print("CRASH  ", im[f["imageIndex"]].get("name", "?"), f.get("symbol", "?")[:150])
