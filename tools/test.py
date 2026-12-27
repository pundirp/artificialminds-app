#!/usr/bin/env python3
"""The one way to look at the app's tests and to run a level of them.

  python3 tools/test.py where "WORDS"               the behaviours closest to some words, and their tests: look here first
  python3 tools/test.py tree                        the whole tree as an outline, with a count for each level

  python3 tools/test.py quick                       every check of the quick level, one after the other
  python3 tools/test.py quick --kind unit           one kind alone: unit, check or page (the workflow's jobs)
  python3 tools/test.py quick --only ID [ID ...]    chosen checks alone
  python3 tools/test.py quick --list                what the level holds, without running it
  python3 tools/test.py quick --combine FOLDER      join the jobs' summaries into the level's one summary
  python3 tools/test.py full                        how to start the full run on the owner's Mac, and how the last one ended
  python3 tools/test.py full --last [COMMIT]        before a build for Apple: has this very code had a green whole full run?
  python3 tools/test.py full --plan                 its jobs, cut from the tree (--only ID or ID@se picks some tests)
  python3 tools/test.py full --screen-lists FOLDER --shard 2    for a Mac job: its simulators, and a list of tests for each
  python3 tools/test.py plant NAME                  plant a known fault and see its test fail (--list names them)
  python3 tools/test.py release --site FOLDER       before a build for Apple: what in the bundle is older than the website

What a level holds is written in Tests/tree. The runner compares what was to run with what ran and prints one summary.
The exit status is 1 when a check failed or when one that was to run did not. Python 3 standard library only.
"""
import argparse
import fnmatch
import importlib.util
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import tempfile
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "Tests", "tree"))
sys.path.insert(0, os.path.join(ROOT, "Tests", "full"))
import plan
import tree
from tree import Bad, UNIT_TESTS, covers

SCREEN_BUNDLE = "ArtificialMindsUITests"
DEFAULT_LIMIT = 120          # seconds a check may take when it gives no limit of its own


# ---------------------------------------------------------------- running one row

def run_command(command, cwd, limit, log):
    """Runs a command, keeps all it prints in a file. Returns (exit status or None when it ran out of time, text)."""
    os.makedirs(os.path.dirname(log), exist_ok=True)
    with open(log, "wb") as f:
        p = subprocess.Popen(command, cwd=cwd, stdout=f, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL,
                             start_new_session=True)
        try:
            code = p.wait(timeout=limit)
        except subprocess.TimeoutExpired:
            os.killpg(p.pid, signal.SIGKILL)     # the whole group: a test runner starts others
            p.wait()
            code = None
        except BaseException:
            os.killpg(p.pid, signal.SIGKILL)
            raise
    with open(log, encoding="utf-8", errors="replace") as f:
        return code, f.read()


def swift_filter(row):
    """The same choice in the words of `swift test`, whose patterns read Module.Class/testName."""
    out = []
    for field, flag in (("classes", "--filter"), ("classes_not", "--skip")):
        if field in row:
            out += [flag, r"\.\w*(" + row[field] + r")\w*/"]
    return out


def run_row(row, root, out, strict=True):
    """Runs one check. The result holds status (passed, noted, failed, skipped), seconds and the reasons in plain words.
    A check with `at_merge` is a rule for merges: where nothing is merged its faults are noted and stop nothing."""
    r = {"id": row["id"], "name": row["name"], "kind": row["kind"], "status": "failed", "seconds": 0.0, "why": []}
    command = list(row["run"])
    if command[0] == "python3":
        command[0] = sys.executable
    elif not shutil.which(command[0]):
        r["status"] = "skipped"
        r["why"] = ["no Swift toolchain" if command[0] == "swift" else f"{command[0]} is not installed"]
        r["no_toolchain"] = command[0] == "swift"
        return r
    if row["kind"] == "unit":
        command += swift_filter(row)
    limit = row.get("limit_seconds", DEFAULT_LIMIT)
    began = time.time()
    code, text = run_command(command, os.path.join(root, row.get("cwd", ".")), limit,
                             os.path.join(out, "logs", row["id"] + ".txt"))
    r["seconds"] = round(time.time() - began, 1)
    if code is None:
        r["why"].append(f"it was stopped after its limit of {limit} seconds")
    elif code != 0:
        r["why"].append(f"it ended with exit status {code}")
    r["known"] = re.findall(r"^KNOWN (.*)", text, re.M)       # faults that are listed and wait for their cure
    judge = judge_unit if row["kind"] == "unit" else judge_check
    judge(row, root, text, r)
    if not r["why"]:
        r["status"] = "passed"
    elif r.pop("said_skipped", False) and code == 0:
        r["status"] = "skipped"
    if r["status"] == "failed":
        if row.get("at_merge") and not strict:
            r["status"] = "noted"
        lines = [x for x in text.splitlines() if x.strip()]
        faults = [x for x in lines[:-10] if re.match(r"\s*(FAIL|FAULT|ERROR|STOPPED|\w*Error:)", x)]
        r["tail"] = faults[:15] + lines[-10:] if faults else lines[-25:]       # the faults first, notes can be many
    return r


def judge_check(row, root, text, r):
    """A check passes when it ends with status 0, says that it skipped nothing and prints what shows it did its work."""
    for line in text.splitlines():
        m = re.match(r"SKIPPED: *(.*)", line) or re.match(r"OK \((.*skipped=\d+.*)\)$", line)
        if m:
            r["said_skipped"] = True
            r["why"].append("part of it was skipped: " + (m[1] or "no reason given"))
    wrong = [x for x in text.splitlines() if re.match(r"(FAIL|FAILED|ERROR|FAULT)\b", x)]
    if wrong:
        r["why"].append(f"it printed {len(wrong)} line(s) that report a fault, the first: {wrong[0][:200]}")
    proof = row.get("must_print")
    if proof:
        need, got = row.get("at_least", 1), len(re.findall(proof, text, re.M))
        if got < need:
            r["said_skipped"] = False
            r["why"].append(f"it printed \"{proof}\" {got} time(s), at least {need} were expected")


# ---------------------------------------------------------------- the unit tests

def read_swift_test(text):
    """What `swift test --parallel --verbose` says about each test: passed, failed or skipped, with skip reasons."""
    result, seconds, reasons, errors = {}, {}, {}, {}
    for m in re.finditer(r"Test Case '(?:\w+\.)?(\w+)\.(\w+)' (passed|failed|skipped) \(([\d.]+) seconds\)", text):
        result[f"{m[1]}/{m[2]}"] = m[3]
        seconds[f"{m[1]}/{m[2]}"] = float(m[4])
    for m in re.finditer(r"([\w+.-]+\.swift:\d+): (?:error: )?(?:\w+\.)?(\w+)\.(test\w*) : (.*)", text):
        name, words = f"{m[2]}/{m[3]}", m[4]
        if "Test skipped" in words:
            reasons[name] = words.split("Test skipped", 1)[1].lstrip(": -") or "no reason given"
        elif ": error: " in m[0]:
            errors.setdefault(name, []).append(f"{m[1]}: {words}")
    started = {f"{a}/{b}" for a, b in re.findall(r"\[\d+/\d+\] Testing \w+\.(\w+)/(\w+)", text)}
    return result, seconds, reasons, errors, started


def judge_unit(row, root, text, r):
    """Every test written in the source must have run. So a new unit test needs no number and no line anywhere."""
    result, seconds, reasons, errors, started = read_swift_test(text)
    allowed, elsewhere = row.get("allowed_skips", {}), row.get("not_on_linux", {})
    skipped = {n for n, s in result.items() if s == "skipped"}
    failed = {n for n, s in result.items() if s == "failed"}
    lost = sorted({n for n in tree.swift_tests(root, UNIT_TESTS) if covers(row, n)} - set(result) - set(elsewhere))
    r["tests"] = {"passed": len(result) - len(skipped) - len(failed), "failed": len(failed),
                  "skipped": {n: reasons.get(n, "no reason given") for n in sorted(skipped)},
                  "slowest": [[n, seconds[n]] for n in sorted(seconds, key=seconds.get, reverse=True)[:5]]}
    if not result:
        r["why"].append("no unit test ran")
    if lost:
        r["why"].append(f"{len(lost)} written in {UNIT_TESTS} did not run: " + ", ".join(lost[:10]) + (" and more" if len(lost) > 10 else ""))
    for n in sorted(failed):
        r["why"].append(f"{n} failed: " + " / ".join(errors.get(n, ["no message"])[:3]))
    for n in sorted((started | set(errors)) - set(result)):
        r["why"].append(f"{n} started and gave no result: it crashed or was stopped")
    for n in sorted(skipped - set(allowed)):
        r["why"].append(f"{n} was skipped and is not in allowed_skips: {reasons.get(n, 'no reason given')}")


# ---------------------------------------------------------------- the screen tests

def by_place(rows):
    """A screen test counts once for each of its places: it can hold on one and fail on the other."""
    return [{**r, "id": f"{r['id']} on {p}", "place": p, "waits": r.get("waits", {}).get(p)} if p else r
            for r in rows for p in (r["places"] if r["kind"] == "screen" else [None])]


def write_lists(folder, simulators):
    """For a Mac job: slots.txt numbers its simulators, and tests-<what>.<number>.txt holds what each runs, in xcodebuild's
    words. `simulators` is [(device, {what: [test]})], where what is a place or a round of planted faults."""
    os.makedirs(folder, exist_ok=True)
    with open(os.path.join(folder, "slots.txt"), "w", encoding="utf-8") as slots:
        for n, (device, lists) in enumerate(simulators, 1):
            slots.write(f"{n} {device}\n")
            for what, tests in lists.items():
                with open(os.path.join(folder, f"tests-{what}.{n}.txt"), "w", encoding="utf-8") as f:
                    f.writelines(f"-only-testing:{SCREEN_BUNDLE}/{t}\n" for t in tests)
                print(f"simulator {n}, {what}: {len(tests)} screen tests")


def screen_lists(rows, a, root):
    """The simulators of one Mac job. The gate has one job with a simulator for each place."""
    screens = by_place([r for r in rows if r["kind"] == "screen"])
    if not screens:
        raise Bad("the tree has no screen test for this level")
    if a.command == "full":
        cut = plan.jobs(root, screens, tree.short)
        if not a.shard.isdigit() or not 0 < int(a.shard) <= len(cut):
            raise Bad(f"the full run has the jobs 1 to {len(cut)}, and none is called {a.shard or 'nothing'}")
        some = [(s["device"], {w: [r["test"] for r in rs] for w, rs in s["lists"].items()}) for s in cut[int(a.shard) - 1]]
    else:
        some = [(short, {short: [r["test"] for r in screens if tree.short(r["place"]) == short]}) for short in dict.fromkeys(tree.short(r["place"]) for r in screens)]
    write_lists(os.path.abspath(a.screen_lists), some)
    return 0


def picked(rows, words):
    """The rows that some words name: the id of a check or a behaviour, or ID@PLACE for a screen test at one place alone."""
    out = {}
    for word in words:
        name, _, at = word.partition("@")
        found = [{**r, "places": [p for p in r["places"] if at in ("", tree.short(p))]} if r["kind"] == "screen" else r for r in rows if name in (r["id"], r["id"].split(" (")[0])]
        found = [r for r in found if r["kind"] != "screen" or r["places"]]
        if not found:
            raise Bad(f"no such row in this level: {word}")
        for r in found:
            out[r["id"]] = {**r, "places": list(dict.fromkeys(out.get(r["id"], r).get("places", []) + r["places"]))} if r["kind"] == "screen" else r
    return list(out.values())


def read_screens(folder, rows):
    """The results of the Mac jobs, one for each test and place, and what is wrong with the files themselves.

    screen-<place>.<simulator>.json is what Xcode says about its tests (xcresulttool get test-results tests).
    """
    results, problems = [], []
    for place in dict.fromkeys(r["place"] for r in rows if r["kind"] == "screen"):
        want, cases, texts = {r["test"]: r for r in rows if r.get("place") == place}, {}, all_found(folder, f"screen-{tree.short(place)}.*json")
        for text in texts:
            try:
                said, some = json.loads(text), {}
                walk_cases(said.get("testNodes", []), some)
                models, device = [d.get("modelName", "no name") for d in said.get("devices", [])], place.split(",")[0].replace(" folded", "")
                if models and all(m.startswith(device) or (device, m) == ("iPhone Duo", "iPhone") for m in models):       # what the Duo calls itself
                    cases.update(some)
                else:
                    problems.append(f"the results for {place} come from {', '.join(models) or 'no device'}")
            except (ValueError, AttributeError):
                problems.append(f"a simulator of {place} left results that cannot be read")
        if not texts:
            problems.append(f"the Mac job left no results for {place}")
        for name, case in cases.items():
            if name in want:
                results.append({"id": want[name]["id"], "name": want[name]["name"], "kind": "screen", **judge_case(case)})
            else:
                problems.append(f"{name} ran on {place} and is not in the tree for it")
    return results, problems


def walk_cases(nodes, out):
    for n in nodes or []:
        if n.get("nodeType") == "Test Case":
            out[re.sub(r"\(\)$", "", n.get("nodeIdentifier") or n.get("name") or "")] = n
        else:
            walk_cases(n.get("children"), out)


def judge_case(case):
    """One test on one device. A pass on the second try is called flaky, never passed."""
    tries = [n for n in case.get("children") or [] if n.get("nodeType") == "Repetition"]
    first = tries[0] if tries else case
    said = messages(first) or messages(case)
    r = {"seconds": round(case.get("durationInSeconds") or 0, 1), "why": said[:3]}
    last = (tries[-1] if tries else case).get("result")
    if last == "Passed" and all(t.get("result") == "Passed" for t in tries):
        r["status"], r["why"] = "passed", []
    elif last == "Passed":
        r["status"] = "flaky"
        r["why"] = ["it failed at first and passed on the second try: " + (said[0] if said else "no message")]
    elif last == "Skipped":
        r["status"], r["why"] = "skipped", said[:3] or ["no reason given"]
    else:
        r["status"], r["why"] = "failed", said[:3] or [f"Xcode says {last} and gives no message"]
        if len(tries) > 1:
            r["why"].append(f"it failed on each of {len(tries)} tries")
    return r


def messages(node):
    out = [node["name"].strip()] if node.get("nodeType") in ("Failure Message", "Skip Message") and node.get("name") else []
    for child in node.get("children") or []:
        out += messages(child)
    return out


# ---------------------------------------------------------------- the summary

def seconds_words(s):
    return f"{s:.0f} s" if s < 90 else f"{int(s) // 60} min {int(s) % 60:02d} s"


def flaky_faults(results, limit):
    """A pass on the second try is let through twice in a run and no more, and never for one test at two places."""
    flaky = [r["id"] for r in results if r["status"] == "flaky"]
    faults, tests = [], [id.split(" on ")[0] for id in flaky]
    if limit is not None and len(flaky) > limit:
        faults.append(f"{len(flaky)} results are flaky, and a run may have {limit}: " + ", ".join(flaky[:8]) + (" and more" if len(flaky) > 8 else ""))
    return faults + [f"{t}: flaky at more than one place, so it is no chance of one simulator" for t in sorted(set(tests)) if tests.count(t) > 1]


def summarise(level, scope, expected, results, seconds, budget, allow_missing=False, flaky_limit=None):
    """Compares what was to run with what ran. `expected` is a list of rows, `results` what came back."""
    by = {r["id"]: r for r in results}
    s = {"level": level, "scope": scope, "expected": len(expected), "seconds": round(seconds, 1),
         "budget_seconds": budget, "results": [], "problems": [], "notes": []}
    counts, green = dict(passed=0, noted=0, flaky=0, failed=0, waiting=0, skipped=0, missing=0), {}
    for row in expected:
        r = by.get(row["id"]) or {"id": row["id"], "name": row["name"], "kind": row["kind"], "status": "missing", "seconds": 0, "why": ["it was to run and did not"]}
        if row.get("waits"):
            green.setdefault(row["test"], []).append(r["status"] == "passed")
            # The mark excuses the fault that it names. Any other failure of the test counts.
            if r["status"] == "failed" and any(re.search(row["waits"]["says"], w) for w in r["why"]):
                r = {**r, "status": "waiting", "why": [f"it waits: {row['waits']['why']}", *r["why"]]}
        counts[r["status"]] += 1
        s["results"].append(r)
        if r["status"] in ("passed", "noted", "flaky", "waiting") or (r.get("no_toolchain") and allow_missing):
            continue
        s["problems"].append(f"{r['id']}: {r['status']}")
    s.update(counts, ran=len(expected) - counts["skipped"] - counts["missing"])
    s["problems"] += flaky_faults(s["results"], flaky_limit)
    s["notes"] += [f"{t} is marked as waiting and is green: take the mark out of the tree" for t, all_green in green.items() if all(all_green)]
    s["partial"] = scope != "whole level" or (counts["skipped"] > 0 and allow_missing)
    s["over_budget"] = bool(budget and seconds > budget)
    s["ok"] = not s["problems"]
    return s


def as_text(s, markdown=False):
    b = (lambda x: f"**{x}**") if markdown else (lambda x: x)
    item = "- " if markdown else "  "
    title = f"{s['level']} ({s['scope']})"
    verdict = "PASSED" if s["ok"] else "FAILED"
    if s["ok"] and s["partial"]:
        verdict = "PASSED for this part of the level alone"
    if s["ok"] and s["flaky"]:
        verdict += f", with {s['flaky']} flaky"
    if s["waiting"]:
        verdict += f", {s['waiting']} waiting"
    if s["noted"]:
        verdict += f", {s['noted']} noted: it would stop a merge"
    time_line = f"Time {seconds_words(s['seconds'])}" + (f" of {seconds_words(s['budget_seconds'])}" if s["budget_seconds"] else "")
    time_line = b(time_line + ": OVER ITS TIME. It stops nothing; the steward looks for the slow test") if s["over_budget"] else time_line + "."
    lines = [("### " if markdown else "==== ") + f"{title}: {verdict}", "", time_line, "",
             f"{s['expected']} to run, {s['ran']} ran, {s['passed']} passed, " +
             (f"{s['flaky']} flaky, " if s["flaky"] else "") + (f"{s['waiting']} red and waiting, " if s["waiting"] else "") + f"{s['failed']} failed, "
             f"{s['skipped']} skipped, {s['missing']} did not run, "
             f"{sum(len(r.get('known', [])) for r in s['results'])} known fault(s).", ""]
    for i, c in enumerate(s.get("cause", [])):       # what stopped it stands first, before a word on any test
        lines.insert(1 + i, f"{b('What stopped it:')} {c}")
    if s.get("tested"):
        lines += [s["tested"], ""]
    never = [r for r in s["results"] if r["status"] == "missing"]
    if s.get("cause") and len(never) > 3:
        lines += [f"{item}{b('did not run')}  {len(never)} results, because of what stopped it: " + ", ".join(r["id"] for r in never[:3]) + " and others"]
    order = ("failed", "skipped", "missing", "flaky", "waiting")           # the full run is long: what is green there is counted alone
    for r in sorted((r for r in s["results"] if r["status"] in order), key=lambda r: order.index(r["status"])) if s["level"] == "full" else s["results"]:
        if s.get("cause") and len(never) > 3 and r["status"] == "missing":
            continue
        t = r.get("tests")
        extra = f", {t['passed']} tests passed, {t['failed']} failed, {len(t['skipped'])} skipped" if t else ""
        lines.append(f"{item}{b(r['status'])}  {r['id']}: {r['name']} ({seconds_words(r['seconds'])}{extra})")
        for w in r["why"] + r.get("notes", []):
            lines.append(f"{'  - ' if markdown else '      '}{w}")
        for k in r.get("known", []):
            lines.append(f"{'  - ' if markdown else '      '}known: {k}")
        for n, why in (t["skipped"] if t else {}).items():
            lines.append(f"{'  - ' if markdown else '      '}skipped inside: {n}: {why}")
    lines += [""] * bool(s["notes"]) + [item + n for n in s["notes"]]
    if s["problems"]:
        lines += ["", b("Not right:")] + [item + p for p in s["problems"]]
    return "\n".join(lines) + "\n"


def finish(s, out, name):
    os.makedirs(out, exist_ok=True)
    with open(os.path.join(out, name + ".json"), "w", encoding="utf-8") as f:
        json.dump(s, f, indent=1)
        f.write("\n")
    with open(os.path.join(out, name + ".md"), "w", encoding="utf-8") as f:
        f.write(as_text(s, markdown=True))
    if os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as f:
            f.write(as_text(s, markdown=True) + "\n")
    print()
    print(as_text(s), end="")
    return 0 if s["ok"] else 1


# ---------------------------------------------------------------- the commands

def at_merge(a):
    """Whether this run decides on a merge: on ready/... and main. A check that somebody names is strict anywhere."""
    ref = os.environ.get("GITHUB_REF_NAME", "")
    return ref == "main" or ref.startswith("ready/") or bool(a.only)


def level_command(a, root):
    whole = tree.load(root)
    rows, level = tree.rows(whole, a.command), whole["levels"].get(a.command, {})
    if a.list:
        for r in rows:
            print(f"{r['kind']:6} {r['id']}: {r['name']}")
        print(f"{len(rows)} rows")
        return 0
    if a.command == "release":
        if not a.site or not os.path.isfile(os.path.join(a.site, "index.html")):
            raise Bad("release needs --site FOLDER, a copy of the published website")
        rows = [{**r, "run": [os.path.abspath(a.site) if x == "SITE" else x for x in r["run"]]} for r in rows]
    scope = "whole level"
    if a.command == "quick" and not (a.kind or a.only):
        level = {**level, "unseen": unseen(whole)}
    if a.kind:
        rows, scope = [r for r in rows if r["kind"] == a.kind], f"kind {a.kind}"
    if a.only:
        rows, scope = picked(rows, a.only), ", ".join(a.only[:3]) + (f" and {len(a.only) - 3} more" if len(a.only) > 3 else "")
    if a.command == "full" and a.last:
        return had_a_green_full_run(a.last, root)
    if a.command == "full" and a.plan:
        return show_plan(rows, root)
    if a.command == "full" and a.keep_seconds:
        by, took = {r["id"]: r for r in by_place(rows)}, json.loads(found(a.keep_seconds, "full.json") or '{"results": []}')["results"]
        plan.keep(root, [(by[r["id"]]["test"], tree.short(by[r["id"]]["place"]), r["seconds"]) for r in took if "place" in by.get(r["id"], {}) and r["status"] in ("passed", "waiting")])
        return 0
    if a.command == "full" and not (a.kind or a.only or a.screen_lists or a.combine):
        return how_full()
    if a.screen_lists:
        return screen_lists(rows, a, root)
    if a.combine:
        return combine(a, by_place(rows), level, scope)
    if not rows:
        raise Bad(f"the tree holds nothing for {a.command}, {scope}: nothing would be tested")
    if a.kind == "screen":
        raise Bad("the screen tests need a Mac: mac.yml runs them, and --combine reads what they left")
    began = float(os.environ.get("AM_JOB_STARTED") or time.time())
    results, rows = [], by_place(rows)
    for row in [r for r in rows if "run" in r]:                  # the screen tests show as "did not run"
        print(f"-- {row['id']}: {row['name']}", flush=True)
        r = run_row(row, root, a.out, at_merge(a))
        results.append(r)
        print(f"   {r['status']} in {seconds_words(r['seconds'])}", flush=True)
        for line in r.get("tail", []) if r["status"] in ("failed", "noted") else []:
            print("   | " + line[:400])
        for name, sec in r.get("tests", {}).get("slowest", []):
            print(f"   slow: {sec:.1f} s {name}")
    ended = time.time()
    s = summarise(a.command, scope, rows, results, ended - began, level.get("budget_seconds"), a.allow_missing_toolchain)
    s["started_at"], s["ended_at"], s["attempt"] = began, ended, attempt()
    s["notes"] += level.get("unseen", [])
    return finish(s, a.out, "-".join([a.command, *(a.only or [a.kind or "all"])]))


def unseen(whole):
    """What a green quick check has not looked at: the behaviours that have a test, and none at this level."""
    levels = {b["id"]: {t["level"] for t in b["tests"]} for a in whole["areas"] if a["product"] == "app" for b in a["behaviours"]}
    gate, full = ([i for i, ls in levels.items() if "quick" not in ls and "gate" in ls], [i for i, ls in levels.items() if ls == {"full"}])
    return ["NOT looked at here, the gate alone does: " + ", ".join(gate)] * bool(gate) + [f"NOT looked at here, the full run alone does: {len(full)} more behaviours. python3 tools/test.py tree names them"] * bool(full)


def attempt():
    """GitHub counts the attempts of a run: 1 at first, more after "Re-run"."""
    return int(os.environ.get("GITHUB_RUN_ATTEMPT") or 1)


# ---------------------------------------------------------------- the full run

def show_plan(rows, root):
    """The jobs of the full run, and for its workflow the two lanes in which they run side by side."""
    screens = by_place([r for r in rows if r["kind"] == "screen"])
    cut = plan.jobs(root, screens, tree.short)
    for n, job in enumerate(cut, 1):
        print(f"job {n}, about {max(s['seconds'] for s in job) / 60:.0f} minutes of tests: "
              + "; ".join(f"{w}: {len(rs)}" for s in job for w, rs in s["lists"].items()))
    print(f"{len(screens)} results in {len(cut)} jobs, {sum(s['seconds'] for j in cut for s in j) / 60:.0f} minutes of simulators")
    if os.environ.get("GITHUB_OUTPUT"):
        numbers = [str(n) for n in range(1, len(cut) + 1)]
        with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as f:
            f.write(f"a={json.dumps(numbers[0::2])}\nb={json.dumps(numbers[1::2])}\n")
    return 0


def how_full():
    print("""The full run plays every screen test at every place the tree names, on the owner's Mac. It takes about an hour by the clock.

  gh workflow run full.yml --ref main                                      everything
  gh workflow run full.yml --ref BRANCH -f only="gallery-grip search-map-rows-open@se"     some behaviours, or one at one place
  gh run rerun RUN --failed                                                the jobs that gave their place to a gate, or could not run

A merge gate that starts takes the place of one of its two jobs. A test with "waiting" in the tree may be red.
""")
    ask = lambda *words: subprocess.run(["gh", "run", *words], cwd=ROOT, capture_output=True, text=True).stdout
    try:
        last = json.loads(ask("list", "--workflow", "full.yml", "--limit", "1", "--json", "databaseId,headBranch,createdAt,status,url"))[0]
    except (OSError, ValueError, IndexError):
        print("The last run: none that GitHub names")
        return 0
    print(f"The last run: {last['createdAt'][:16].replace('T', ' ')} on {last['headBranch']}, {last['status']}, {last['url']}")
    with tempfile.TemporaryDirectory() as folder:
        ask("download", str(last["databaseId"]), "--name", "summary", "--dir", folder)
        print("\n".join((found(folder, "full.md") or "It has left no summary").splitlines()[:40]))
    return 0


def had_a_green_full_run(commit, root):
    """Whether a whole full run was green on this code. A merge that changed no file has a commit of its own and the same tree."""
    def ask(*words):
        r = subprocess.run(words, cwd=root, capture_output=True, text=True)
        if r.returncode:
            raise Bad(f"{' '.join(words[:3])} gave no answer: {r.stderr.strip()[:200]}")
        return r.stdout.strip()
    code = ask("git", "rev-parse", "--verify", commit + "^{tree}")
    runs = json.loads(ask("gh", "run", "list", "--workflow", "full.yml", "--status", "success", "--limit", "50", "--json", "headSha,displayTitle,url"))
    for r in runs:
        if len(r["displayTitle"].split()) == 3 and ask("gh", "api", f"repos/{{owner}}/{{repo}}/git/commits/{r['headSha']}", "--jq", ".tree.sha") == code:      # "Full run BRANCH", and no names of single tests
            print(f"YES: {commit} has a green whole full run, {r['url']}")
            return 0
    print(f"NO: no whole full run was green on the code of {commit}. Do not build it for Apple. gh workflow run full.yml --ref BRANCH starts one")
    return 1


# The steps of mac.yml, and what it means when one fails. A self test holds the names to the workflow.
MAC_JOB = " / Mac"              # GitHub puts the calling job before it: "Screen tests / Mac", "Job 3 / Mac"
MAC_STEPS = {
    "Get the commit": "the Mac could not fetch the commit, or could not join main into it",
    "Room on the disk": "the disk of the owner's Mac is nearly full",
    "The tests to run and the Xcode project": "the list of tests or the Xcode project could not be made",
    "This job's simulators": "a simulator could not be made on the Mac",
    "Build once": "the app does not build",
    "The simulators are up": "a simulator did not boot",
}


def all_found(folder, pattern):
    """The texts of the files that the jobs left under such a name, wherever their artifacts put them."""
    out = []
    for base, folders, files in os.walk(folder):
        folders.sort()
        for name in sorted(fnmatch.filter(files, pattern)):
            with open(os.path.join(base, name), encoding="utf-8", errors="replace") as f:
                out.append(f.read())
    return out


def found(folder, pattern):
    return next(iter(all_found(folder, pattern)), "")


def what_stopped(folder, asked, rows, results):
    """Why screen tests did not run, in plain words, the first cause of each Mac job alone; empty when they did."""
    if asked.get("trouble"):
        return [asked["trouble"]]
    macs, out = [j for j in asked["jobs"] if j["name"].endswith(MAC_JOB)], []
    for mac in macs or [{"name": "", "runner": False}]:
        which = f"{mac['name'][:-len(MAC_JOB)]}: " if len(macs) > 1 else ""
        if not mac["runner"]:
            out.append(which + "no Mac answered: none of the owner's three runners took the job. Is his Mac on and awake?")
            continue
        name = next((name for name, end in mac["steps"] if end not in ("success", "skipped") and name in MAC_STEPS), None)
        if name:
            errors = [x.strip() for x in found(folder, "build-errors.txt").splitlines() if "error:" in x] if name == "Build once" else []
            out += [which + MAC_STEPS[name]] + errors[:5]
        elif mac["conclusion"] == "cancelled" and len(macs) > 1:
            out.append(which + "a merge gate took its place, or somebody stopped it. gh run rerun RUN --failed runs it again")
    if out:
        return out
    ran = {r["id"] for r in results}
    none = [p for p in dict.fromkeys(r["place"] for r in rows if "place" in r) if not any(r.get("place") == p and r["id"] in ran for r in rows)]
    if none:
        return [f"the tests did not run on {' and '.join(none)}: the test tool left no results"
                + (", because the job ran out of time" if macs[0]["conclusion"] in ("cancelled", "timed_out") else "")]
    return []


def ask_the_run(folder, rows, results, s):
    """Adds to the summary what Tests/gate/ask_github.py wrote down: which tree was tested, and what stopped the run."""
    try:
        asked = json.loads(found(folder, "jobs.json"))
        if asked.get("error"):
            raise ValueError(asked["error"])
        s.update({k: asked[k] for k in ("head", "main")})
        s["tested"] = f"Tested: {asked['head'][:8] or 'nothing'}" + (f" with main {asked['main'][:8]} in it." if asked["main"] else ".")
        s["cause"] = what_stopped(folder, asked, rows, results)
        s["problems"] = s["cause"][:1] + s["problems"]
        s["notes"] += [x for x in "\n".join(all_found(folder, "notes.txt")).splitlines() if x.strip()]
        for j in asked["jobs"]:
            if j["conclusion"] not in ("success", "skipped"):
                steps = [name for name, end in j["steps"] if end not in ("success", "skipped")]
                s["problems"].append(f"the job '{j['name']}' ended as {j['conclusion']}" + (f", at '{steps[0]}'" if steps else ""))
    except (ValueError, KeyError, TypeError) as e:
        s["problems"].append(f"what the jobs of this run did is not known: {e}")


def combine(a, rows, level, scope):
    """The level's one summary from the summaries its jobs wrote. A job that wrote none shows as rows not run."""
    parts, now, latest, wrong, notes = [], attempt(), {}, [], []
    for base, _, files in os.walk(a.combine):
        for file in sorted(files):
            if file.startswith(a.command + "-") and file.endswith(".json"):
                with open(os.path.join(base, file), encoding="utf-8") as f:
                    parts.append(json.load(f))
    # After "Re-run failed jobs" the jobs that passed keep the summaries of the earlier attempt.
    for p in sorted(parts, key=lambda p: p["attempt"]):
        for r in [r for r in p["results"] if r["status"] != "missing"]:
            if r["id"] in latest and latest[r["id"]][0] == p["attempt"]:
                wrong.append(f"{r['id']}: two jobs ran it")
            latest[r["id"]] = (p["attempt"], r)
    old = sum(n < now for n, _ in latest.values())
    if old:
        notes.append(f"{old} result(s) are from an earlier attempt of this run")
    results, screens = [r for _, r in latest.values()], any(r["kind"] == "screen" for r in rows)
    if screens:
        more, bad = read_screens(a.combine, rows)
        results, wrong = results + more, wrong + bad
    took, lines, bad = longest_job(a.combine, parts, screens)
    s = summarise(a.command, scope, rows, results, took, level.get("budget_seconds"), flaky_limit=level.get("flaky_limit"))
    if screens:
        ask_the_run(a.combine, rows, results, s)
    stopped = installs_that_failed(a.combine, now)
    s["cause"] = s.get("cause", []) + stopped
    s["notes"] += lines + notes + level.get("unseen", [])
    s["problems"] = stopped + s["problems"] + wrong + bad + ["no job left a summary"] * (not parts and any("place" not in r for r in rows)) + ["the tree holds nothing for this level"] * (not rows)
    s["ok"] = not s["problems"]
    return finish(s, a.out, a.command)


def installs_that_failed(folder, now):
    """What Tests/pages/install.py left when a machine could not get what its tests need. It never excuses a run: it names the cause."""
    out = []
    for base, _, files in sorted(os.walk(folder)):
        if "install-failed.json" in files:
            try:
                with open(os.path.join(base, "install-failed.json"), encoding="utf-8") as f:
                    r = json.load(f)
                if r["attempt"] == now:                         # an earlier attempt may have failed where this one did not
                    out.append(f"{r['words']}. Job {r['job']}: {r['why']}")
            except (OSError, ValueError, KeyError, TypeError) as e:
                out.append(f"an install failed and left no reason that can be read: {e}")
    return out


def longest_job(folder, parts, mac_job):
    """The time of the longest job, a line on each, and what is wrong. mac.json is a Mac job's own clock. A wait for a
    machine or for a package is no fault of the tests, so it does not count."""
    took = [p["ended_at"] - p["started_at"] for p in parts]
    notes = [f"{p['scope']}: {seconds_words(t)} on {'the Mac' if p['scope'] == 'kind build' else 'Linux'}" for p, t in zip(parts, took)]
    if not mac_job:
        return max(took, default=0), notes, []
    try:
        macs = [json.loads(text) for text in all_found(folder, "mac.json")]
        each = [mac["ended_at"] - mac["started_at"] for mac in macs]
        notes += [f"screen tests: {seconds_words(t)} on the Mac, of it the build {seconds_words(mac.get('build_seconds') or 0)}" for t, mac in zip(each, macs)]
        if len(macs) > 1:
            notes.append(f"together {sum(each) / 60:.0f} minutes of the Mac in {len(macs)} jobs, {(max(m['ended_at'] for m in macs) - min(m['started_at'] for m in macs)) / 60:.0f} minutes by the clock")
        return max(took + each), notes, ["the Mac job's clock ended before it started, so its time is not known"] if min(each) <= 0 else []
    except (ValueError, KeyError, TypeError):
        return max(took, default=0), notes, ["the Mac job left no clock, so its time is not known"]


def main(argv=None, root=ROOT):
    argv = sys.argv[1:] if argv is None else argv
    if argv[:1] == ["plant"]:                       # it has words of its own: tools/plant.py
        spec = importlib.util.spec_from_file_location("plant", os.path.join(root, "tools", "plant.py"))
        plant = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(plant)
        return plant.main(argv[1:])
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("command", choices=("where", "tree", *tree.LEVELS, "release"))
    ap.add_argument("words", nargs="*", help="for where: what the reader meets, in a few words")
    ap.add_argument("--kind", choices=sorted({*tree.KINDS, *tree.CHECK_KINDS}))
    ap.add_argument("--only", nargs="+", metavar="ID")
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--combine", metavar="FOLDER")
    ap.add_argument("--screen-lists", metavar="FOLDER")
    ap.add_argument("--shard", metavar="N", default="", help="full --screen-lists: which job")
    ap.add_argument("--plan", action="store_true", help="full: print its jobs")
    ap.add_argument("--last", nargs="?", const="HEAD", metavar="COMMIT", help="full: whether this code has had a green whole full run")
    ap.add_argument("--keep-seconds", metavar="FOLDER", help="full: keep how long each test took, from the summary of a run, for the next plan")
    ap.add_argument("--site", metavar="FOLDER")
    ap.add_argument("--out", default=os.path.join(root, "artifacts", "test-results"))
    ap.add_argument("--allow-missing-toolchain", action="store_true",
                    help="on a machine without Swift: run the rest and do not fail for the unit tests")
    a = ap.parse_args(argv)
    a.out = os.path.abspath(a.out)
    try:
        if a.command in ("where", "tree"):
            whole = tree.load(root)
            print("\n".join(tree.outline(whole) if a.command == "tree" else tree.where(whole, " ".join(a.words), root=ROOT)))
            return 0
        return level_command(a, root)
    except Bad as e:
        print(f"STOPPED: {e}")
        return 2


if __name__ == "__main__":
    sys.exit(main())
