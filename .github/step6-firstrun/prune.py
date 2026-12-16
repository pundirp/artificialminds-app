# Thins a repetition's cut frames to a budget. Keeps, round by round over the marked windows in order:
# 1) each window's first frame, 2) its first blank and first dark frame, 3) its first frame after a change (-c),
# 4) its last frame, 5) the rest evenly. Prints what it kept per window. Usage: prune.py FRAMES_DIR BUDGET
import os, sys, re
d, budget = sys.argv[1], int(sys.argv[2])
files = sorted(f for f in os.listdir(d) if f.endswith(".jpg"))
if len(files) <= budget:
    print(f"S6P kept all {len(files)} frames"); sys.exit(0)
wins, order = {}, []
for f in files:
    m = re.match(r"v\d+__(.+?)__p\d+ms", f)
    w = m.group(1) if m else "?"
    if w not in wins: wins[w] = []; order.append(w)
    wins[w].append(f)
def ranks(fs):
    first = [fs[0]]
    blank = [f for f in fs if "-blank" in f][:1] + [f for f in fs if "-dark" in f][:1]
    chg = [f for f in fs if f.endswith("-c.jpg")][:1]
    last = [fs[-1]]
    rest = [f for f in fs if f not in first + blank + chg + last]
    # spread the rest: middle first, then halves
    spread, q = [], [rest]
    while q:
        nq = []
        for r in q:
            if not r: continue
            m = len(r) // 2
            spread.append(r[m]); nq += [r[:m], r[m+1:]]
        q = nq
    out = []
    for f in first + blank + chg + last + spread:
        if f not in out: out.append(f)
    return out
lists = {w: ranks(wins[w]) for w in order}
keep, rnd = set(), 0
while len(keep) < budget:
    added = False
    for w in order:
        if rnd < len(lists[w]) and len(keep) < budget:
            keep.add(lists[w][rnd]); added = True
    if not added: break
    rnd += 1
for f in files:
    if f not in keep: os.remove(os.path.join(d, f))
print(f"S6P kept {len(keep)} of {len(files)} frames; per window: " + " ".join(f"{w}={sum(1 for f in wins[w] if f in keep)}/{len(wins[w])}" for w in order))
