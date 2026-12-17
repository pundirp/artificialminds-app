# Thins a repetition's cut frames to a budget. Keeps, round by round over the marked windows in order:
# 1) each window's first frame, 2) its first blank and first dark frame, 3) its first frame after a change (-c),
# 4) its last frame, 5) the rest evenly. Prints what it kept per window. Usage: prune.py FRAMES_DIR BUDGET
import os, sys, re
d, budget = sys.argv[1], int(sys.argv[2])
files = sorted(f for f in os.listdir(d) if f.endswith(".jpg"))
if len(files) <= budget:
    print(f"S7P kept all {len(files)} frames"); sys.exit(0)
wins, order = {}, []
for f in files:
    m = re.match(r"v\d+__(.+?)__p\d+ms", f)
    w = m.group(1) if m else "?"
    if w not in wins: wins[w] = []; order.append(w)
    wins[w].append(f)
IMPORTANT = ("open", "back", "launch", "relaunch", "jump", "foreground", "close", "landscape", "portrait", "save", "share", "alert", "tab")
def ranks(fs):
    blank = [f for f in fs if "-bare" in f][:1] + [f for f in fs if "-blank" in f][:1] + [f for f in fs if "-dark" in f][:1]
    chg = [f for f in fs if f.endswith("-c.jpg")][:2]
    last = [fs[-1]]
    first = [fs[0]]
    rest = [f for f in fs if f not in first + blank + chg + last]
    spread, q = [], [rest]
    while q:
        nq = []
        for r in q:
            if not r: continue
            m = len(r) // 2
            spread.append(r[m]); nq += [r[:m], r[m+1:]]
        q = nq
    out = []
    for f in blank + chg + last + spread[:2] + first + spread[2:]:
        if f not in out: out.append(f)
    return out
lists = {w: ranks(wins[w]) for w in order}
imp = [w for w in order if any(k in w for k in IMPORTANT)]
oth = [w for w in order if w not in imp]
keep = set()
for group, maxr in ((imp, 6), (oth, 1), (imp, 99), (oth, 99)):
    rnd = 0
    while len(keep) < budget and rnd < maxr:
        added = False
        for w in group:
            if rnd < len(lists[w]) and len(keep) < budget and lists[w][rnd] not in keep:
                keep.add(lists[w][rnd]); added = True
        if not added: break
        rnd += 1
for f in files:
    if f not in keep: os.remove(os.path.join(d, f))
print(f"S7P kept {len(keep)} of {len(files)} frames; per window: " + " ".join(f"{w}={sum(1 for f in wins[w] if f in keep)}/{len(wins[w])}" for w in order))
