#!/usr/bin/env python3
"""The one way to run a level of the app's tests.

  python3 tools/test.py quick                       every check of the quick level, one after the other
  python3 tools/test.py quick --kind unit           one kind alone: unit, check or pages (the workflow's jobs)
  python3 tools/test.py quick --only ID [ID ...]    chosen rows alone
  python3 tools/test.py quick --combine FOLDER      join the jobs' summaries into the level's one summary
  python3 tools/test.py quick --list                what the level holds, without running it
  python3 tools/test.py link-drift --site FOLDER    the bundle and the app's words against a copy of the website
  python3 tools/test.py site --site FOLDER          the website itself, every page in three browsers (Tests/site/README.md)
  python3 tools/test.py site --site FOLDER --pages changed.txt    the cut: the pages in the list and three more
  python3 tools/test.py site-prepublish --base CLONE --overlay CHANGED    before a publish: the same cut, in fifteen lines

What a level holds is written in Tests/REGISTER.json (Tests/README.md says how). The runner compares what was to run
with what ran and prints one summary. The exit status is 1 when a check failed, when a check that was to run did not,
or when the level took longer than its budget. Python 3 standard library only.
"""
import argparse
import importlib.util
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import time
import types

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LEVELS = ("quick", "gate", "full")
SITE_LEVELS = ("site-quick", "site-full")      # the website's own levels: the command is `site`
KINDS = ("unit", "check", "pages", "site")
FIELDS = ("id", "name", "area", "levels", "devices")
UNIT_TESTS = "AMCore/Tests/AMCoreTests"
DEFAULT_LIMIT = 120          # seconds a row may take when it gives no limit of its own


class Bad(Exception):
    """The register or the call is wrong: nothing can be said about the tests."""


# ---------------------------------------------------------------- the register

def load_register(root):
    path = os.path.join(root, "Tests", "REGISTER.json")
    try:
        with open(path, encoding="utf-8") as f:
            reg = json.load(f)
    except (OSError, ValueError) as e:
        raise Bad(f"Tests/REGISTER.json cannot be read: {e}")
    faults = register_faults(reg)
    if faults:
        raise Bad("Tests/REGISTER.json is not right:\n  " + "\n  ".join(faults))
    return reg


def register_faults(reg):
    faults, seen = [], set()
    for level in LEVELS:
        if level not in reg.get("levels", {}):
            faults.append(f"levels: {level} is missing")
    for i, row in enumerate(reg.get("rows", [])):
        name = row.get("id") or f"row {i + 1}"
        for field in FIELDS:
            if field not in row:
                faults.append(f"{name}: no {field}")
        if row.get("id") in seen:
            faults.append(f"{name}: the id is used twice")
        seen.add(row.get("id"))
        if not re.fullmatch(r"[a-z0-9][a-z0-9-]*", str(row.get("id"))):
            faults.append(f"{name}: an id holds small letters, digits and hyphens alone")
        levels = row.get("levels") or []
        if not levels:
            faults.append(f"{name}: it belongs to no level, so it would never run")
        faults += [f"{name}: no level is called {x}" for x in levels if x not in LEVELS + SITE_LEVELS]
        if (row.get("kind") == "site") != bool(set(levels) & set(SITE_LEVELS)) or \
                (row.get("kind") == "site" and set(levels) & set(LEVELS)):
            faults.append(f"{name}: the rows of kind site, and they alone, are at {' or '.join(SITE_LEVELS)}")
        if row.get("kind") not in KINDS:
            faults.append(f"{name}: kind is {row.get('kind')}, not one of {', '.join(KINDS)}")
        if not row.get("run") and row.get("kind") != "site":
            faults.append(f"{name}: no command to run")
        if not row.get("tests"):
            faults.append(f"{name}: names no test file")
        if row.get("kind") == "unit" and not row.get("expect_tests"):
            faults.append(f"{name}: a unit row gives expect_tests")
    return faults


def load_required(root):
    """What the quick level must hold, by Tests/pipeline/required-quick.json: ({id: least amount}, budget)."""
    try:
        with open(os.path.join(root, "Tests", "pipeline", "required-quick.json"), encoding="utf-8") as f:
            d = json.load(f)
        if not d["rows"]:
            raise ValueError("it holds no row")
        return d["rows"], d["budget_seconds"]
    except (OSError, ValueError, KeyError) as e:
        raise Bad(f"Tests/pipeline/required-quick.json cannot be read: {e}")


def required_faults(reg, required, budget):
    """Where the register's quick level and the required list differ. The rule checker asks the same."""
    rows, faults = {r["id"]: r for r in reg["rows"] if "quick" in r["levels"]}, []
    for id, least in required.items():
        row = rows.get(id)
        if row is None:
            faults.append(f"{id}: the quick check must hold this row and the register does not have it at quick")
        elif (row.get("expect_tests") or row.get("at_least", 1)) < least:
            faults.append(f"{id}: it must show at least {least}, the register asks for less")
    faults += [f"{id}: a quick row that is not in required-quick.json: add it" for id in rows if id not in required]
    if reg["levels"]["quick"].get("budget_seconds") != budget:
        faults.append(f"the register's budget for quick is not the required {budget} seconds")
    return faults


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


def covers(row, name):
    """Whether a unit row holds the test Class/testName: `classes` and `classes_not` are patterns of class names."""
    c = name.split("/")[0]
    return bool(re.search(row.get("classes", ""), c)) and not ("classes_not" in row and re.search(row["classes_not"], c))


def swift_filter(row):
    """The same choice in the words of `swift test`, whose patterns read Module.Class/testName."""
    out = []
    for field, flag in (("classes", "--filter"), ("classes_not", "--skip")):
        if field in row:
            out += [flag, r"\.\w*(" + row[field] + r")\w*/"]
    return out


def run_row(row, root, out):
    """Runs one row. The result holds status (passed, failed, skipped), seconds and the reasons in plain words."""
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
    if r["status"] == "failed" and "tail" not in r:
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

def tests_in_tree(root, folder=UNIT_TESTS):
    """Every Class/testName written in the Swift files of a folder, by reading them."""
    names, modern = set(), False
    for base, _, files in os.walk(os.path.join(root, folder)):
        for file in files:
            if not file.endswith(".swift"):
                continue
            current = None
            with open(os.path.join(base, file), encoding="utf-8") as f:
                for line in f:
                    m = re.match(r"(?:@\w+(?:\([^)]*\))? +|final +|open +|public +)*(?:class|extension|struct) +(\w+)", line)
                    if m:
                        current = m[1]
                    # @Test is Swift Testing's mark: its tests have any name, and the runner cannot read their results,
                    # so they show as "did not run".
                    modern = modern or bool(re.match(r"\s*@Test\b", line))
                    m = re.match(r"\s+(?:@\w+(?:\([^)]*\))? *|final +|nonisolated +)*func +(\w+) *\(( *\))?", line)
                    if m and current and (modern or (m[1].startswith("test") and m[2])):
                        names.add(f"{current}/{m[1]}")
                    modern = modern and not m
    return names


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
    result, seconds, reasons, errors, started = read_swift_test(text)
    allowed, elsewhere = row.get("allowed_skips", {}), row.get("not_on_linux", {})
    ran = {n for n, s in result.items() if s != "skipped"}
    skipped = {n for n, s in result.items() if s == "skipped"}
    failed = {n for n, s in result.items() if s == "failed"}
    written = {n for n in tests_in_tree(root) if covers(row, n)}
    lost = sorted(written - set(result) - set(elsewhere))
    expect = row["expect_tests"]
    r["tests"] = {"expected": expect, "reported": len(result), "passed": len(ran - failed), "failed": len(failed),
                  "skipped": {n: reasons.get(n, "no reason given") for n in sorted(skipped)},
                  "slowest": [[n, seconds[n]] for n in sorted(seconds, key=seconds.get, reverse=True)[:10]]}
    if len(result) < expect:
        r["why"].append(f"{len(result)} unit tests ran, skips counted, and the register expects {expect}")
    elif len(result) > expect:
        r.setdefault("notes", []).append(f"{len(result)} unit tests ran and the register expects {expect}: raise "
                                         f"expect_tests of {row['id']} to {len(result)}")
    if lost:
        r["why"].append(f"{len(lost)} written in {UNIT_TESTS} did not run: " + ", ".join(lost[:10]) +
                        (" and more" if len(lost) > 10 else ""))
    for n in sorted(failed):
        r["why"].append(f"{n} failed: " + " / ".join(errors.get(n, ["no message"])[:3]))
    for n in sorted((started | set(errors)) - set(result)):
        r["why"].append(f"{n} started and gave no result: it crashed or was stopped")
    for n in sorted(skipped - set(allowed)):
        r["why"].append(f"{n} was skipped and is not in allowed_skips: {reasons.get(n, 'no reason given')}")
    for n in sorted(set(allowed) & ran):
        r.setdefault("notes", []).append(f"{n} is in allowed_skips and ran: take it out of the list")


# ---------------------------------------------------------------- the summary

def seconds_words(s):
    return f"{s:.0f} s" if s < 90 else f"{int(s) // 60} min {int(s) % 60:02d} s"


def summarise(level, scope, expected, results, seconds, budget, allow_missing=False):
    """Compares what was to run with what ran. `expected` is a list of rows, `results` what came back."""
    by = {r["id"]: r for r in results}
    s = {"level": level, "scope": scope, "expected": len(expected), "seconds": round(seconds, 1),
         "budget_seconds": budget, "results": [], "problems": [], "notes": []}
    counts = dict(passed=0, failed=0, skipped=0, missing=0)
    for row in expected:
        r = by.get(row["id"])
        if r is None:
            r = {"id": row["id"], "name": row["name"], "kind": row["kind"], "status": "missing", "seconds": 0,
                 "why": ["it was to run and did not"]}
        counts[r["status"]] += 1
        s["results"].append(r)
        if r["status"] == "passed" or (r.get("no_toolchain") and allow_missing):
            continue
        s["problems"].append(f"{r['id']}: {r['status']}")
    s.update(counts, ran=counts["passed"] + counts["failed"])
    s["partial"] = scope != "whole level" or (counts["skipped"] > 0 and allow_missing)
    s["over_budget"] = bool(budget and seconds > budget)
    if s["over_budget"]:
        s["problems"].append(f"over budget: {seconds_words(seconds)}, the level has {seconds_words(budget)}")
    s["ok"] = not s["problems"]
    return s


def as_text(s, markdown=False):
    b = (lambda x: f"**{x}**") if markdown else (lambda x: x)
    item = "- " if markdown else "  "
    title = f"{s['level']} ({s['scope']})"
    verdict = "PASSED" if s["ok"] else "FAILED"
    if s["ok"] and s["partial"]:
        verdict = "PASSED for this part of the level alone"
    over = "yes" if s["over_budget"] else "no"
    budget = f" of {seconds_words(s['budget_seconds'])}" if s["budget_seconds"] else ", no budget set yet"
    lines = [("### " if markdown else "==== ") + f"{title}: {verdict}", "",
             f"{s['expected']} to run, {s['ran']} ran, {s['passed']} passed, {s['failed']} failed, "
             f"{s['skipped']} skipped, {s['missing']} did not run, "
             f"{sum(len(r.get('known', [])) for r in s['results'])} known fault(s). Time {seconds_words(s['seconds'])}{budget}. "
             f"Over budget: {over}.", ""]
    for r in s["results"]:
        if s.get("short") and r["status"] == "passed" and not r.get("known"):
            continue                               # the website has too many rows: what passed is a count above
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

def level_command(a, root):
    reg = load_register(root)
    rows = [r for r in reg["rows"] if a.command in r["levels"]]
    budget = reg["levels"][a.command].get("budget_seconds")
    if a.list:
        for r in rows:
            print(f"{r['kind']:6} {r['id']}: {r['name']}")
        print(f"{len(rows)} rows")
        return 0
    # The unit jobs name their rows and leave this to the job that joins them.
    lost = required_faults(reg, *load_required(root)) if a.command == "quick" and not a.only else []
    if a.combine:
        return combine(a, rows, budget, lost)
    scope = "whole level"
    if a.kind:
        rows, scope = [r for r in rows if r["kind"] == a.kind], f"kind {a.kind}"
    if a.only:
        unknown = set(a.only) - {r["id"] for r in rows}
        if unknown:
            raise Bad("no such row in this level: " + ", ".join(sorted(unknown)))
        rows, scope = [r for r in rows if r["id"] in a.only], "chosen rows"
    if not rows:
        raise Bad(f"the register holds nothing for {a.command}, {scope}: nothing would be tested")
    began = float(os.environ.get("AM_JOB_STARTED") or time.time())
    results = []
    for row in rows:
        print(f"-- {row['id']}: {row['name']}", flush=True)
        r = run_row(row, root, a.out)
        results.append(r)
        print(f"   {r['status']} in {seconds_words(r['seconds'])}", flush=True)
        for line in r.get("tail", []) if r["status"] == "failed" else []:
            print("   | " + line)
        for name, sec in r.get("tests", {}).get("slowest", []):
            print(f"   slow: {sec:.1f} s {name}")
    ended = time.time()
    s = summarise(a.command, scope, rows, results, ended - began, budget, a.allow_missing_toolchain)
    s["started_at"], s["ended_at"], s["attempt"] = began, ended, attempt()
    s["problems"] += lost
    s["ok"] = not s["problems"]
    return finish(s, a.out, "-".join([a.command, *(a.only or [a.kind or "all"])]))


def attempt():
    """GitHub counts the attempts of a run: 1 at first, more after "Re-run"."""
    return int(os.environ.get("GITHUB_RUN_ATTEMPT") or 1)


def combine(a, rows, budget, lost):
    """The level's one summary from the summaries its jobs wrote. A job that wrote none shows as rows not run."""
    parts = []
    for base, _, files in os.walk(a.combine):
        for file in sorted(files):
            if file.startswith(a.command + "-") and file.endswith(".json"):
                with open(os.path.join(base, file), encoding="utf-8") as f:
                    parts.append(json.load(f))
    # After "Re-run failed jobs" the jobs that passed keep the summaries of the earlier attempt. Their results count and
    # their hours do not: the clock is this attempt's own.
    now, latest, twice = attempt(), {}, set()
    for p in sorted(parts, key=lambda p: p.get("attempt", 1)):
        for r in p["results"]:
            if r["status"] == "missing":
                continue
            had = latest.get(r["id"])
            if had and had[0] == p.get("attempt", 1):
                twice.add(r["id"])
            latest[r["id"]] = (p.get("attempt", 1), r)
    results = [r for _, r in latest.values()]
    starts = [p["started_at"] for p in parts if p.get("attempt", 1) == now]
    starts.append(float(os.environ.get("AM_JOB_STARTED") or time.time()))
    s = summarise(a.command, "whole level", rows, results, time.time() - min(starts), budget)
    s["problems"] += lost + [f"{x}: two jobs ran it" for x in sorted(twice)]
    for n in sorted({p.get("attempt", 1) for p in parts} - {now}):
        old = [p for p in parts if p.get("attempt", 1) == n]
        took = max(p["ended_at"] for p in old) - min(p["started_at"] for p in old)
        s["notes"].append(f"{sum(k == n for k, _ in latest.values())} result(s) are from attempt {n} of this run, which "
                          f"took {seconds_words(took)}; the time above is attempt {now}'s alone")
        if budget and took > budget:       # else a second look at a slow run would make it green
            s["problems"].append(f"attempt {n} was over budget itself: use \"Re-run all jobs\"")
    if len(results) < len(rows):
        s["problems"].append(f"{len(results)} rows ran, {len(rows)} are required")
    if not parts:
        s["problems"].append("no job left a summary")
    if not rows:
        s["problems"].append("the register holds nothing for this level")
    s["ok"] = not s["problems"]
    return finish(s, a.out, a.command)


def link_drift(a, root):
    """Not part of the quick check: the website changes on its own days, so this can fail with no change in the app."""
    if not a.site or not os.path.isfile(os.path.join(a.site, "index.html")):
        raise Bad("link-drift needs --site FOLDER, a copy of the published website")
    site, py = os.path.abspath(a.site), sys.executable
    rows = [
        {"id": "drift-bundle", "name": "Every bundled file is the website's own copy", "kind": "check",
         "run": [py, "Tests/link/check_bundle.py", "--site", site], "must_print": r"^RESULT 0 FAIL"},
        {"id": "drift-hooks", "name": "The website's pages still have the marks the app relies on", "kind": "check",
         "run": [py, "tools/check-pages.py", site, "--index", "Starter/app.json", "--baseline",
                 "tools/page-hooks.json"], "must_print": r"^OK$"},
        {"id": "drift-words", "name": "Titles, card lines and chapters equal the website's", "kind": "check",
         "run": [py, "tools/sync-index-words.py", site, "--dry-run"], "must_print": r"^0 field\(s\) changed"},
    ]
    began = time.time()
    results = []
    for row in rows:
        print(f"-- {row['id']}: {row['name']}", flush=True)
        r = run_row(row, root, a.out)
        results.append(r)
        for line in r.get("tail", []):
            print("   | " + line[:300])
    return finish(summarise("link-drift", "whole level", rows, results, time.time() - began, None), a.out,
                  "link-drift")


def site(a, root):
    """The website: its own command, because it needs a copy of the site and its own browsers."""
    spec = importlib.util.spec_from_file_location("site_level", os.path.join(root, "Tests", "site", "level.py"))
    level = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(level)
    return level.run(a, root, types.SimpleNamespace(**globals()))


def site_prepublish(a, root):
    """The short test before a publish. It prints its own summary, at most fifteen lines."""
    spec = importlib.util.spec_from_file_location("site_prepublish", os.path.join(root, "Tests", "site", "prepublish.py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module.run(a, root)


def main(argv=None, root=ROOT):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("command", choices=LEVELS + ("link-drift", "site", "site-prepublish"))
    ap.add_argument("--kind", choices=KINDS)
    ap.add_argument("--only", nargs="+", metavar="ID")
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--combine", metavar="FOLDER")
    ap.add_argument("--site", metavar="FOLDER")
    ap.add_argument("--pages", metavar="FILE", help="site: a list of changed files, one on each line")
    ap.add_argument("--base", metavar="FOLDER", help="site-prepublish: a clone of the published site")
    ap.add_argument("--overlay", metavar="FOLDER", help="site-prepublish: the changed files alone, at their paths in the site")
    ap.add_argument("--deleted", metavar="FILE", help="site-prepublish: a list of the files that go, one on each line")
    ap.add_argument("--engines", metavar="NAMES", help="site: webkit,chromium,firefox or some of them")
    ap.add_argument("--part", metavar="1/2", help="site: one half of the visits, for a machine that shares the work")
    ap.add_argument("--level", choices=("quick", "full"), help="site: quick when --pages is given, else full")
    ap.add_argument("--out", default=os.path.join(root, "artifacts", "test-results"))
    ap.add_argument("--allow-missing-toolchain", action="store_true",
                    help="on a machine without Swift: run the rest and do not fail for the unit tests")
    a = ap.parse_args(argv)
    a.out = os.path.abspath(a.out)
    try:
        special = {"link-drift": link_drift, "site": site, "site-prepublish": site_prepublish}
        return special.get(a.command, level_command)(a, root)
    except Bad as e:
        print(f"STOPPED: {e}")
        return 2


if __name__ == "__main__":
    sys.exit(main())
