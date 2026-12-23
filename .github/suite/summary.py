# Reads one xcresult's summary and tests JSON (already scrubbed) and writes a digest: every test case with its result,
# duration and repetitions (first run, retries, iterations), and the totals. Usage: summary.py NAME SUMMARY TESTS OUTDIR
import json, sys
name, sp, tp, out = sys.argv[1:5]
try: s = json.load(open(sp))
except Exception: s = {}
try: t = json.load(open(tp))
except Exception: t = {}
cases = []
def walk(n):
    if n.get("nodeType") == "Test Case": cases.append(n)
    for c in n.get("children", []) or []: walk(c)
for n in t.get("testNodes", []): walk(n)
rows = []
for c in cases:
    reps = [x for x in c.get("children", []) or [] if x.get("nodeType") == "Repetition"]
    msgs = []
    def m(n):
        if n.get("nodeType") == "Failure Message": msgs.append(n.get("name", "")[:300])
        for x in n.get("children", []) or []: m(x)
    m(c)
    rows.append({"test": c.get("nodeIdentifier") or c.get("name"), "result": c.get("result"),
                 "seconds": round(c.get("durationInSeconds") or 0, 1),
                 "repetitions": [[x.get("name"), x.get("result"), round(x.get("durationInSeconds") or 0, 1)] for x in reps],
                 "messages": msgs[:6]})
by = {}
for r in rows: by[r["result"]] = by.get(r["result"], 0) + 1
retried = [r for r in rows if len(r["repetitions"]) > 1]
head = {k: s.get(k) for k in ("result", "totalTestCount", "passedTests", "failedTests", "skippedTests", "expectedFailures", "startTime", "finishTime")}
dur = (s.get("finishTime") or 0) - (s.get("startTime") or 0)
json.dump({"name": name, "summary": head, "seconds": round(dur), "by_result": by, "cases": rows}, open(f"{out}/{name}-cases.json", "w"), indent=1)
with open(f"{out}/{name}-digest.txt", "w") as f:
    f.write(f"SUITE {name} {head} duration {round(dur)} s\n")
    f.write(f"SUITE {name} cases {len(rows)} by result {by}; with more than one run: {len(retried)}\n")
    for r in rows:
        if r["result"] != "Passed" or len(r["repetitions"]) > 1 or r["messages"]:
            if r["result"] == "Skipped" and not r["messages"]: continue
            f.write(f"SUITE CASE {r['result']} {r['test']} {r['seconds']} s runs {r['repetitions']} messages {r['messages']}\n")
    sk = [r["test"] for r in rows if r["result"] == "Skipped"]
    f.write(f"SUITE {name} skipped ({len(sk)}): {', '.join(sk)}\n")
print(open(f"{out}/{name}-digest.txt").read())
