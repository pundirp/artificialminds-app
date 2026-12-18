# Part A digest for one job's gathered folder (gather.sh output): per repetition the test cases with result and
# duration, the S7B opening lines, the trace counts, every reader opening by the app's clock (open, painted, cover
# lifted), and the film's blank runs per marked window with the cover-lift time in that window.
# Usage: parta-summary.py GATHERED_DIR OUT_FILE
import os, re, sys
src, outp = sys.argv[1], sys.argv[2]
L = []
def p(s): L.append(s)
KEYS = [("cover-stays", "the cover stays"), ("did-not-load", "did not load"), ("load-not-started", "load not started"),
        ("gave-up", "gave up"), ("backstop", "cover lifted by the backstop"), ("new-web-view", "not drawn 4 s after the load"),
        ("no-blank-page", "no blank page"), ("closing-takes-place", "the closing view takes its place"),
        ("second-view", "a second web view"), ("limit", "the limit ends")]
tot = {"openings": 0, "cover6": 0, "lift-before-painted": 0}
for k, _ in KEYS: tot[k] = 0
for rep in sorted(os.listdir(src)):
    d = os.path.join(src, rep)
    if not os.path.isdir(d): continue
    p(f"== {rep}")
    tl = os.path.join(d, "test-lines.txt")
    lines = open(tl, errors="replace").read().splitlines() if os.path.exists(tl) else []
    for l in lines:
        m = re.match(r"Test Case '-\[\S+ (\S+)\]' (passed|failed|skipped) \(([\d.]+) seconds\)", l)
        if m: p(f"TEST {m.group(1)} {m.group(2)} {m.group(3)} s")
    for l in lines:
        if "error:" in l: p("ERROR " + l[:400])
    for l in lines:
        if l.startswith("S7B|PAGE") or l.startswith("S7B|ESSAY") or l.startswith("S7B|DONE"): p(l[:400])
    jl = [l for l in lines if l.startswith("S7F t=")]
    p(f"journey lines {len(jl)}")
    for l in jl:
        if re.search(r"step|PASS|FAIL|alert|Safari|app state|white", l, re.I): p("  " + l[:300])
    tr = os.path.join(d, "am-trace.txt")
    marks = []
    mk = os.path.join(d, "marks.tsv")
    if os.path.exists(mk):
        for l in open(mk):
            w = l.rstrip("\n").split("\t")
            try: marks.append((float(w[0]), w[1], float(w[2])))
            except Exception: pass
    lifts = {}
    if os.path.exists(tr):
        t = open(tr, errors="replace").read().splitlines()
        cnt = {k: sum(1 for l in t if s in l) for k, s in KEYS}
        for k in cnt: tot[k] += cnt[k]
        p("trace counts " + " ".join(f"{k} {v}" for k, v in cnt.items()))
        ev = []
        for l in t:
            m = re.match(r"(\d+\.\d+) (.*)", l)
            if m: ev.append((float(m.group(1)), m.group(2)))
        for i, (ts, msg) in enumerate(ev):
            if not msg.startswith("open reader"): continue
            painted = None; lifted = None
            for ts2, msg2 in ev[i + 1:]:
                if msg2.startswith("open reader"): break
                if painted is None and msg2.startswith("painted"): painted = ts2
                if msg2.startswith("cover lifted"): lifted = ts2; break
            tot["openings"] += 1
            c = (lifted - ts) if lifted else None
            if c is None or c >= 6: tot["cover6"] += 1
            if lifted and (painted is None or painted > lifted): tot["lift-before-painted"] += 1
            win = [m for m in marks if m[0] <= ts < m[0] + m[2]]
            wl = win[-1][1] if win else "-"
            if win and lifted: lifts[wl] = lifted - win[-1][0]
            p(f"OPEN {msg[12:40]:28s} cover {('%.2f s' % c) if c is not None else 'NEVER LIFTED'} painted {('%.2f s' % (painted - ts)) if painted else 'none'} window {wl}")
    else:
        p("no trace file")
    cl = os.path.join(d, "cut.log")
    if os.path.exists(cl):
        for l in open(cl, errors="replace"):
            m = re.match(r"S7V win (\S+) at=\S+ frames=(\d+) .* blank=(\d+)ms runs=\[([^\]]*)\]", l)
            if m and (m.group(4) or m.group(1) in lifts):
                lift = lifts.get(m.group(1))
                p(f"FILM {m.group(1)} frames {m.group(2)} blank {m.group(3)} ms runs [{m.group(4)}] cover lifted at {('+%.2f s' % lift) if lift is not None else '-'}")
            elif l.startswith("S7V decoded") or l.startswith("S7V no"): p(l.strip())
p("TOTALS " + " ".join(f"{k} {v}" for k, v in tot.items()))
open(outp, "w").write("\n".join(L) + "\n")
print("\n".join(L[-40:]))
