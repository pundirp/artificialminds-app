"""The website's two levels, for tools/test.py site. Python 3 standard library only.

site-quick   a publish: the cut. The changed pages, Home, About and the site map, in WebKit and Chromium. lib/chosen.mjs
             says which tests are in it and where they run
site-full    every page, in WebKit, Chromium and Firefox

Tests/site/run.mjs does the work and leaves one results file for each browser. This file compares those with the rows of
kind "site" in Tests/REGISTER.json: a row whose test did not run, or that ran in fewer browsers than the row has, fails.
In the cut a test may run in one of the two browsers.
"""
import json
import os
import re
import shutil
import subprocess
import sys
import time

ENGINES = {"site-quick": ["webkit", "chromium"], "site-full": ["webkit", "chromium", "firefox"]}
NAMES = {"webkit": "Safari's engine", "chromium": "Chrome's engine", "firefox": "Firefox"}


def rows_of(reg, level):
    return [r for r in reg["rows"] if r["kind"] == "site" and level in r["levels"]]


def run(a, root, runner):
    reg = runner.load_register(root)
    level = "site-quick" if a.pages else "site-full"
    if a.level:
        level = "site-" + a.level
    rows = rows_of(reg, level)
    if a.list:
        for r in rows:
            print(f"{r['id']}: {r['name']}")
        print(f"{len(rows)} rows")
        return 0
    whole = ENGINES[level]
    engines = a.engines.split(",") if a.engines else whole
    out = os.path.join(a.out, "site")
    began = float(os.environ.get("AM_JOB_STARTED") or time.time())
    if a.combine:
        parts, engines = read_parts(a.combine), whole
        began = min([p["began"] for p in parts if p.get("began")] or [began])
    else:
        unknown = [e for e in engines if e not in NAMES]
        if unknown:
            raise runner.Bad(f"there is no browser called {', '.join(unknown)}")
        if not a.site or not os.path.isfile(os.path.join(a.site, "index.html")):
            raise runner.Bad("site needs --site FOLDER, a copy of the website (its index.html is not there)")
        if a.pages and not os.path.isfile(a.pages):
            raise runner.Bad(f"--pages names a file that is not there: {a.pages}")
        if not shutil.which("node"):
            raise runner.Bad("node is not installed")
        if not os.path.isdir(os.path.join(root, "Tests", "pages", "node_modules", "playwright")):
            raise runner.Bad("the browser tools are not installed: cd Tests/pages && npm ci --ignore-scripts")
        parts = work(a, root, level, engines, out, began)
    # The budget is one for GitHub's machines. On a person's own computer the time is told and fails nothing.
    budget = reg["levels"].get(level, {}).get("budget_seconds") if os.environ.get("GITHUB_ACTIONS") else None
    s = join(rows, parts, engines, level, whole, a, runner, time.time() - began, budget)
    code = runner.finish(s, a.out, level if a.combine or engines == whole else f"{level}-{'-'.join(engines)}" + (a.part or "").replace("/", "-of-"))
    tell(parts)
    if a.combine:
        os.makedirs(a.out, exist_ok=True)
        with open(os.path.join(a.out, "site-state.txt"), "w", encoding="utf-8") as f:
            f.write(state(s, parts) + "\n")
        with open(os.path.join(a.out, "issue.md"), "w", encoding="utf-8") as f:
            f.write(short(s))
    return code


def state(s, parts):
    """What site.yml may note about the commit. passed: it need not be tested again. failed: the site has a fault, and
    every later run stays red. lost: something else went wrong, such as a lost machine, so the next hour tries again."""
    if s["ok"]:
        return "passed"
    whole = len(parts) == len(ENGINES["site-full"]) and not any(p.get("error") for p in parts)
    return "failed" if whole and any(p["faults"] for p in parts) else "lost"


def short(s):
    """The faults alone, for the issue. Words of the site stand in it as text: no @name in them calls anyone."""
    lines = []
    for r in s["results"]:
        if r["status"] != "passed":
            lines += ["", f"**{r['name']}** (`{r['id']}`)"] + ["- " + w[:300] for w in r["why"][:5]]
            if len(r["why"]) > 5:
                lines.append(f"- and {len(r['why']) - 5} more")
    lines += [""] + ["- " + p[:300] for p in s["problems"] if not p.endswith((": failed", ": missing"))]
    text = "\n".join(lines).strip() + "\n"
    return re.sub(r"@(?=\w)", "@\u200b", text)[:30000]


def work(a, root, level, engines, out, began):
    os.makedirs(out, exist_ok=True)
    for e in engines:                              # an old result must not stand for a run that ended early
        if os.path.exists(os.path.join(out, e + ".json")):
            os.remove(os.path.join(out, e + ".json"))
    command = ["node", os.path.join(root, "Tests", "site", "run.mjs"), "--site", os.path.abspath(a.site), "--level",
               level.split("-")[1], "--engines", ",".join(engines), "--out", out]
    if a.pages:
        command += ["--pages", os.path.abspath(a.pages)]
    if a.part:
        command += ["--part", a.part]
    if a.only:
        command += ["--only", ",".join(a.only)]
    code = subprocess.call(command, cwd=root, stdin=subprocess.DEVNULL)
    parts = []
    for e in engines:
        path = os.path.join(out, e + ".json")
        part = {"engine": e, "error": f"its tests ended early, with exit status {code}, and left no result"}
        if os.path.exists(path):
            with open(path, encoding="utf-8") as f:
                part = json.load(f)
            part["began"] = began
            with open(path, "w", encoding="utf-8") as f:
                json.dump(part, f, indent=1)
        parts.append(part)
    if code and not any(p.get("error") or p.get("faults") or lost(p) for p in parts):
        parts[0]["error"] = f"its tests ended with exit status {code} and named no fault"
    return parts


def lost(p):
    """Tests that were to run and looked at nothing."""
    told = {f["id"] for f in p.get("faults", []) + p.get("known", [])}
    return [x for x in p.get("planned", []) if not p["did"].get(x) and x not in told]


def read_parts(folder):
    parts = []
    for base, _, files in sorted(os.walk(folder)):
        for file in sorted(files):
            if file in [e + ".json" for e in NAMES]:
                with open(os.path.join(base, file), encoding="utf-8") as f:
                    parts.append(json.load(f))
    return [together([p for p in parts if p["engine"] == e]) for e in NAMES if any(p["engine"] == e for p in parts)]


def together(halves):
    """One browser's result from the machines that shared its visits. A machine that left nothing makes an error."""
    bad = [p for p in halves if p.get("error")]
    if bad:
        return bad[0]
    p, need = dict(halves[0]), halves[0].get("of", 1)
    have = sorted(h.get("part", 1) for h in halves)
    if have != list(range(1, need + 1)):
        return {"engine": p["engine"], "error": f"it ran on {need} machines and results came from {len(set(have))}"}
    for h in halves[1:]:
        p["planned"] = sorted(set(p["planned"]) | set(h["planned"]))
        p["did"] = {k: p["did"].get(k, 0) + h["did"].get(k, 0) for k in {*p["did"], *h["did"]}}
        p["each"] = {k: p["each"].get(k, 0) + h["each"].get(k, 0) for k in {*p["each"], *h["each"]}}
        for k in ("faults", "known", "notes", "questions", "remarks"):
            p[k] = p[k] + h[k]
        p["jobs"], p["seconds"] = p["jobs"] + h["jobs"], max(p["seconds"], h["seconds"])
        p["began"] = min(p.get("began", time.time()), h.get("began", time.time()))
    # A known fault is gone when no machine has seen it.
    p["cured"] = [k for k in p["cured"] if all(k in h["cured"] for h in halves)]
    return p


def words(f):
    at = " and ".join(str(w) for w in f["widths"]) if f["widths"] else "any width"
    return f"{f['page']}, {at}, {f['engine']}: {f['says']}"


def join(rows, parts, engines, level, whole, a, runner, seconds, budget):
    by = {p["engine"]: p for p in parts}
    results, expected, away = [], [], []
    for row in rows:
        id = row["id"]
        if a.only and id not in a.only and not any(id in p.get("planned", []) for p in by.values()):
            continue
        ran = [p for p in by.values() if id in p.get("planned", [])]
        here = [p for p in by.values() if not p.get("error")]
        if (level == "site-quick" or a.part or not set(engines) & set(row.get("engines", engines))) and here and not ran and all(id in p["all"] for p in here):
            away.append(id)                        # none of the chosen pages holds what this row tests
            continue
        expected.append(row)
        if not ran and here:
            continue                               # it shows as "it was to run and did not"
        r = {"id": id, "name": row["name"], "kind": "site", "status": "passed", "seconds": 0, "why": [], "known": []}
        r["seconds"] = sum(p.get("each", {}).get(id, 0) for p in ran)
        for e in engines:
            p = by.get(e)
            if e not in row.get("engines", engines) or (level == "site-quick" and p and not p.get("error") and id not in p["planned"]):
                continue
            if p is None or p.get("error"):
                r["why"].append(f"it did not run in {NAMES[e]}")
            elif id not in p["planned"]:
                r["why"].append(f"it was not planned in {NAMES[e]}")
            elif id in lost(p):
                r["why"].append(f"it looked at nothing in {NAMES[e]}")
        seen = {}
        for p in ran:
            for f in p["faults"]:
                if f["id"] == id:
                    k = (f["page"], f["key"], tuple(f["widths"]))
                    if k in seen:
                        seen[k]["engine"] += ", " + f["engine"]
                    else:
                        seen[k] = dict(f)
            r["known"] += [words(f) + ". " + f["known"] for f in p["known"] if f["id"] == id]
        lines = [words(f) for f in seen.values()]
        r["why"] += lines[:12] + ([f"and {len(lines) - 12} more, all in the results file"] if len(lines) > 12 else [])
        if r["why"]:
            r["status"] = "failed"
        results.append(r)
    scope = "whole level" if engines == whole and not a.only and not a.part else ", ".join(engines) + (", chosen rows" if a.only else "")
    s = runner.summarise(level, scope, expected, results, seconds, budget)
    for e in engines:
        p = by.get(e)
        if p is None:
            s["problems"].append(f"{NAMES[e]} ({e}) left no result")
        elif p.get("error"):
            s["problems"].append(f"{NAMES[e]}: {p['error']}")
        else:
            s["notes"].append(f"{e} {p['version']}: {p['pages']} pages, {p['jobs']} visits, {runner.seconds_words(p['seconds'])}")
            unknown = sorted(set(p["planned"]) - {r["id"] for r in rows})
            if unknown and not a.only:
                s["problems"].append(f"ran in {e} with no row in Tests/REGISTER.json: {', '.join(unknown)}")
            s["notes"] += [f"{k['page']}: a known fault is gone, take it out of Tests/site/known-faults.json: {k['says']}"
                           for k in p.get("cured", [])]
            s["notes"] += p.get("remarks", [])
    s["short"] = True
    s["results"].sort(key=lambda r: r["status"] == "passed")
    s["notes"] = list(dict.fromkeys(s["notes"]))
    if away:
        s["notes"].append(f"{len(away)} tests belong to " + ("the other machines or browsers" if a.part or level == "site-full" else "pages that did not change, or to the whole run,")
                          + " and were not run")
    s["ok"] = not s["problems"]
    return s


def tell(parts):
    """The counts that are no faults, and the questions: once for each page, whatever the browser."""
    lines = {}
    for p in parts:
        for n in p.get("notes", []):
            lines.setdefault((n["page"], n["id"]), set()).add(re.sub(r"\s+", " ", n["says"]))
        for q in p.get("questions", []):
            lines.setdefault((q["page"], "question"), set()).add(q["says"])
    if lines:
        print("\nTo know, no faults:")
    for (page, id), says in sorted(lines.items()):
        says = sorted(says)
        print(f"  {page} [{id}]: {says[0]}" + (f" (and {len(says) - 1} more)" if len(says) > 1 else ""))
    sys.stdout.flush()
