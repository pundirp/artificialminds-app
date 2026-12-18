# Gate diagnostic digest: per repetition the test results, step 8's result and time, the watchdog's stalls, the app
# trace's main-thread stalls of 1 s or more, and for each caught stall the first lines of the main thread in the app's
# and the test runner's samples. Usage: diag-summary.py GATE_OUT OUT_FILE
import os, re, sys
root, outp = sys.argv[1], sys.argv[2]
L = []
tot = {"reps": 0, "t08 passed": 0, "t08 failed": 0, "t08 not run": 0, "reps with a stall": 0}
def main_thread(path, n=45):
    if not os.path.exists(path): return ["  (no sample)"]
    lines = open(path, errors="replace").read().splitlines()
    out, on = [], False
    for l in lines:
        if not on and re.search(r"Thread_\d+.*(com\.apple\.main-thread|DispatchQueue_1:)", l): on = True
        elif on and re.match(r"\s{4}\d+ Thread_\d+", l): break
        if on:
            out.append("  " + l[:220])
            if len(out) >= n: break
    return out or ["  (main thread not found in the sample)"]
for job in sorted(os.listdir(root)):
    jd = os.path.join(root, job)
    if not os.path.isdir(jd): continue
    for rep in sorted(os.listdir(jd), key=lambda r: [int(x) if x.isdigit() else x for x in re.split(r"(\d+)", r)]):
        d = os.path.join(jd, rep)
        if not os.path.isdir(d): continue
        tot["reps"] += 1
        L.append(f"== {rep}")
        tl = os.path.join(d, "test-lines.txt")
        lines = open(tl, errors="replace").read().splitlines() if os.path.exists(tl) else []
        t08 = None
        for l in lines:
            m = re.match(r"Test Case '-\[\S+ (\S+)\]' (passed|failed|skipped) \(([\d.]+) seconds\)", l)
            if m:
                L.append(f"TEST {m.group(1)} {m.group(2)} {m.group(3)} s")
                if m.group(1) == "test_t08_Rotation": t08 = m.group(2)
            elif "error:" in l or "exceeded" in l:
                L.append("ERROR " + l[:300])
                if "test_t08_Rotation" in l and "exceeded" in l: t08 = "failed"
        tot["t08 passed" if t08 == "passed" else "t08 failed" if t08 == "failed" else "t08 not run"] += 1
        s8 = [l for l in lines if "test_t08_Rotation" in l and re.search(r"mark|bringIntoView|missing|gave up|toHome|state", l)]
        for l in s8[:12]: L.append("  " + l[:200])
        st = os.path.join(d, "stalls.txt")
        n = int(open(st).read().strip() or 0) if os.path.exists(st) else 0
        if n: tot["reps with a stall"] += 1
        L.append(f"watchdog stalls {n}")
        tr = os.path.join(d, "am-trace.txt")
        if os.path.exists(tr):
            t = open(tr, errors="replace").read().splitlines()
            big = [l for l in t if re.search(r"STALL main thread \d{4,}", l)]
            L.append(f"trace lines {len(t)}; main-thread stalls of 1 s or more {len(big)}")
            for l in big[:8]: L.append("  " + l[:300])
        for k in range(1, n + 1):
            sd = os.path.join(d, "stall", str(k))
            L.append(f"-- stall {k}: files {sorted(os.listdir(sd)) if os.path.isdir(sd) else []}")
            L.append(" app main thread:"); L += main_thread(os.path.join(sd, "sample-app.txt"))
            L.append(" runner main thread:"); L += main_thread(os.path.join(sd, "sample-runner.txt"), 30)
        for f in sorted(os.listdir(d)):
            if f.endswith("-last.txt"):
                L.append(f"-- {f}"); L += ["  " + x[:240] for x in open(os.path.join(d, f), errors="replace").read().splitlines()[-25:]]
L.append("TOTALS " + ", ".join(f"{k} {v}" for k, v in tot.items()))
open(outp, "w").write("\n".join(L) + "\n")
print("\n".join(l for l in L if l.startswith(("==", "TEST", "ERROR", "watchdog", "trace lines", "TOTALS", "-- stall"))))
