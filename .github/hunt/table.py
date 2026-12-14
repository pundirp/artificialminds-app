#!/usr/bin/env python3
"""ui-matrix hunt: a PASS/FAIL table from an xcodebuild log. Usage: table.py CELL LOG"""
import re, sys
from collections import OrderedDict

cell, path = sys.argv[1], sys.argv[2]
text = open(path, errors="replace").read()
res = OrderedDict()
for m in re.finditer(r"Test Case '-\[ArtificialMindsUITests\.(\w+) (\w+)\]' (passed|failed|skipped) \(([\d.]+) seconds\)", text):
    key = f"{m.group(1)}.{m.group(2)}"
    res[key] = (m.group(3), float(m.group(4)))
started = re.findall(r"Test Case '-\[ArtificialMindsUITests\.(\w+) (\w+)\]' started", text)
for c, t in started:
    res.setdefault(f"{c}.{t}", ("UNFINISHED", 0.0))
errors = {}
for m in re.finditer(r"error: -\[ArtificialMindsUITests\.(\w+) (\w+)\] : (.*)", text):
    errors.setdefault(f"{m.group(1)}.{m.group(2)}", []).append(m.group(3).strip()[:220])
crash = [l.strip()[:200] for l in text.splitlines() if re.search(r"crashed|Crashed|Terminating app|Restarting after unexpected exit|terminated due to signal|exited unexpectedly", l)][:10]
n = {k: sum(1 for v in res.values() if v[0] == k) for k in ("passed", "failed", "skipped", "UNFINISHED")}
out = [f"### Cell {cell}: {n['passed']} passed, {n['failed']} failed, {n['skipped']} skipped, {n['UNFINISHED']} unfinished", "",
       "| test | result | s | first failure |", "|---|---|---|---|"]
for k, (r, s) in res.items():
    tag = "PASS" if r == "passed" else "FAIL" if r == "failed" else r.upper()
    e = (errors.get(k) or [""])[0].replace("|", "/")
    out.append(f"| {k} | {tag} | {s:.0f} | {e} |")
if crash:
    out += ["", "Crash or exit lines:"] + ["    " + c for c in crash]
hunt = list(OrderedDict.fromkeys(l[l.index(k):].strip()[:300] for l in text.splitlines()
                                 for k in ("HUNT[", "LISTS ", "A04 ") if k in l and "t =" not in l))
if hunt:
    out += ["", "Hunt lines:"] + ["    " + h for h in hunt[:250]]
print("\n".join(out))
for k, msgs in errors.items():
    for m in msgs[1:6]:
        print(f"    more {k}: {m}")
