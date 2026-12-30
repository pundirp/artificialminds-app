#!/usr/bin/env python3
"""Scratch, never merge. Prints this app's own crash reports in full numbers and names of functions: no path, no machine, no other app."""
import glob, json, os, re, time

FROM, TO = 1798584361, 1798584660        # run 52630318565

def safe(s): return " ".join(w for w in str(s).split() if "/" not in w)[:300]

def load(p):
    head, _, body = open(p, encoding="utf-8", errors="replace").read().partition("\n")
    return json.loads(body)

def frame(r, f):
    im = r.get("usedImages", []); i = f.get("imageIndex", -1)
    name = im[i].get("name") if 0 <= i < len(im) else "?"
    return f"{name} {hex(f.get('imageOffset', 0))} {str(f.get('symbol', ''))[:200]} +{f.get('symbolLocation', '')} {os.path.basename(str(f.get('sourceFile', '')))}:{f.get('sourceLine', '')}"

def state(t):
    s = t.get("threadState") or {}
    out = [f"x{i}={x.get('value', 0):#x}" + (f"({safe(x.get('symbol'))})" if x.get("symbol") else "") + (f" [{safe(x.get('objc-selector'))}]" if x.get("objc-selector") else "") for i, x in enumerate(s.get("x") or [])]
    for k in ("pc", "lr", "sp", "fp", "far", "esr", "cpsr"):
        v = s.get(k) or {}
        out.append(f"{k}={v.get('value', 0):#x} {safe(v.get('description', ''))}")
    return out

seen = []
base = os.path.expanduser("~/Library/Logs/DiagnosticReports")
for p in sorted(glob.glob(base + "/**/ArtificialMinds-*.ips", recursive=True), key=os.path.getmtime): seen.append((os.path.getmtime(p), p))
print(f"CRASH reports of this app on the Mac: {len(seen)}")
for when, p in seen:
    try: r = load(p)
    except ValueError: print("CRASH not to be read"); continue
    e = r.get("exception") or {}; t = (r.get("threads") or [{}])[r.get("faultingThread") or 0]
    own = [str(f.get("symbol", ""))[:110] for f in t.get("frames", []) if "ArtificialMinds" in frame(r, f).split(" ")[0]][:3]
    top = [str(f.get("symbol", ""))[:60] for f in t.get("frames", [])[:3]]
    print(f"LIST {time.strftime('%Y-%m-%d %H:%M', time.gmtime(when))} {e.get('type')} {e.get('signal')} {safe(e.get('subtype'))} on {safe(t.get('queue') or t.get('name'))} | {top} | {own} | {safe((r.get('termination') or {}).get('indicator'))}")
for when, p in seen:
    r = load(p)
    if (r.get('exception') or {}).get('type') != 'EXC_BAD_ACCESS': continue
    print('REPORT ================', time.strftime('%Y-%m-%d %H:%M', time.gmtime(when)))
    print('FULL bytes', json.dumps(r.get('instructionByteStream')))
    print('FULL parent', safe(r.get('parentProc')), 'version', json.dumps(r.get('bundleInfo')))
    print("FULL exception", json.dumps({k: safe(v) for k, v in (r.get("exception") or {}).items()}))
    print("FULL termination", safe((r.get("termination") or {}).get("namespace")), safe((r.get("termination") or {}).get("code")), safe((r.get("termination") or {}).get("indicator")))
    print("FULL region", safe(r.get("vmRegionInfo") or r.get("vmregioninfo")))
    print("FULL system", safe((r.get("osVersion") or {}).get("train")), safe((r.get("osVersion") or {}).get("build")), safe(r.get("cpuType")), "translated", r.get("translated"))
    print("FULL launched", safe(r.get("procLaunch")), "caught", safe(r.get("captureTime")))
    for lib, notes in (r.get("asi") or {}).items(): print("FULL note", safe(lib), [safe(n) for n in notes])
    print("FULL keys", sorted(r))
    print("FULL external", json.dumps(r.get("extMods"))[:600])
    for i, t in enumerate(r.get("threads") or []):
        print(f"THREAD {i}{' FAULTED' if i == r.get('faultingThread') else ''} queue={safe(t.get('queue'))} name={safe(t.get('name'))} frames={len(t.get('frames', []))}")
        if t.get("threadState"):
            for line in state(t): print("   REG", line)
        for f in t.get("frames", [])[:60]: print("   ", frame(r, f))
    used = {f.get("imageIndex") for t in r.get("threads") or [] for f in t.get("frames", [])}
    for i, im in enumerate(r.get("usedImages", [])):
        if i in used: print(f"IMAGE {im.get('name')} base={im.get('base', 0):#x} size={im.get('size', 0):#x}")
