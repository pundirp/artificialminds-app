#!/usr/bin/env python3
"""The one way to run a level of the app's tests.

  python3 tools/test.py quick                       every check of the quick level, one after the other
  python3 tools/test.py quick --kind unit           one kind alone: unit, check or pages (the workflow's jobs)
  python3 tools/test.py quick --only ID [ID ...]    chosen rows alone
  python3 tools/test.py quick --combine FOLDER      join the jobs' summaries into the level's one summary
  python3 tools/test.py quick --list                what the level holds, without running it
  python3 tools/test.py gate --screen-lists FOLDER  for a Mac job: a file for each device with the screen tests to run
  python3 tools/test.py full --plan                 the full run's jobs on the Mac (Tests/full/full.py, .github/workflows/full.yml)
  python3 tools/test.py full --shard 07 --screen-lists FOLDER    for one of those jobs: what each of its simulators runs
  python3 tools/test.py plant NAME                  plant a known fault and see its test fail (--list names them)
  python3 tools/test.py link-drift --site FOLDER    the bundle and the app's words against a copy of the website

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

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LEVELS = ("quick", "gate", "full")
KINDS = ("unit", "check", "pages", "screen", "build", "suite")
# The simulators of the screen tests, and the short names their files have: screen-se.json holds what ran on the SE.
SCREENS = {"iPhone SE": "se", "iPad Pro 13-inch": "ipad"}
SCREEN_BUNDLE = "ArtificialMindsUITests"          # a row whose test lives elsewhere names its own bundle
MODELS = {"iPhone SE": "iPhone SE (", "iPad Pro 13-inch": "iPad Pro 13-inch ("}
FLAKY_CLEARED = "Tests/pipeline/flaky-cleared.json"
FIELDS = ("id", "name", "area", "levels", "devices")
UNIT_TESTS = "AMCore/Tests/AMCoreTests"
DEFAULT_LIMIT = 120          # seconds a row may take when it gives no limit of its own


class Bad(Exception):
    """The register or the call is wrong: nothing can be said about the tests."""


_full = importlib.util.spec_from_file_location("full_run", os.path.join(ROOT, "Tests", "full", "full.py"))
full_run = importlib.util.module_from_spec(_full)
_full.loader.exec_module(full_run)
ME = type("Runner", (), {"__getattr__": lambda self, name: globals()[name]})()       # this file, for full.py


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
        faults += [f"{name}: no level is called {x}" for x in levels if x not in LEVELS]
        if row.get("kind") not in KINDS:
            faults.append(f"{name}: kind is {row.get('kind')}, not one of {', '.join(KINDS)}")
        faults += [f"{name}: {f}" for f in full_run.row_faults(row)]
        if row.get("kind") == "suite":
            faults += [f"{name}: a suite row has no command, the Mac job runs its tests"] if row.get("run") else []
        elif row.get("kind") == "screen":
            faults += [f"{name}: no simulator is called {d}" for d in row.get("devices") or [] if d not in SCREENS]
            if not row.get("devices"):
                faults.append(f"{name}: a screen row names its devices")
            if len(row.get("tests") or []) != 1 or not re.fullmatch(r"\w+/test\w+", (row.get("tests") or [""])[0]):
                faults.append(f"{name}: a screen row names one test, as Class/testName")
            if row.get("run"):
                faults.append(f"{name}: a screen row has no command, the Mac job runs its test")
        elif not row.get("run"):
            faults.append(f"{name}: no command to run")
        if not row.get("tests"):
            faults.append(f"{name}: names no test file")
        if row.get("kind") == "unit" and not row.get("expect_tests"):
            faults.append(f"{name}: a unit row gives expect_tests")
    return faults


LIMITS = ("budget_seconds", "budget_for", "flaky_limit", "machine_minutes")
PINNED = ("quick", "gate", "full")       # the levels whose rows are pinned in Tests/pipeline/required-<level>.json


def load_required(root, level="quick"):
    """What a level must hold, by Tests/pipeline/required-<level>.json: ({id: least amount}, {the level's limits})."""
    try:
        with open(os.path.join(root, "Tests", "pipeline", f"required-{level}.json"), encoding="utf-8") as f:
            d = json.load(f)
        if not d["rows"]:
            raise ValueError("it holds no row")
        return d["rows"], {"budget_seconds": d["budget_seconds"], **{k: d.get(k) for k in LIMITS if k != "budget_seconds"}}
    except (OSError, ValueError, KeyError) as e:
        raise Bad(f"Tests/pipeline/required-{level}.json cannot be read: {e}")


def amount(row, level="quick"):
    """How much a row shows: the devices of a screen test, the tests of a unit row, the proof lines of a check. At the full
    run a row of the screen shows at all its places."""
    if level == "full" and row.get("kind") in ("screen", "suite"):
        return len(full_run.places(row))
    return len(row["devices"]) if row.get("kind") == "screen" else row.get("expect_tests") or row.get("at_least", 1)


def required_faults(reg, required, limits, level="quick"):
    """Where a level in the register and its required list differ. The rule checker asks the same."""
    rows, faults = {r["id"]: r for r in reg["rows"] if level in r["levels"]}, []
    for id, least in required.items():
        row = rows.get(id)
        if row is None:
            faults.append(f"{id}: the {'quick check' if level == 'quick' else level} must hold this row and the register does not have it at {level}")
        elif amount(row, level) < least:
            faults.append(f"{id}: it must show at least {least}, the register asks for less")
    faults += [f"{id}: a {level} row that is not in required-{level}.json: add it" for id in rows if id not in required]
    faults += [f"the register's {k} for {level} is {reg['levels'][level].get(k)}, not the required {limits.get(k)}{' seconds' if k == 'budget_seconds' else ''}" for k in LIMITS
               if reg["levels"][level].get(k) != limits.get(k)]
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


# ---------------------------------------------------------------- the screen tests

def by_device(rows):
    """A screen test counts once for each of its devices: it can hold on one and fail on the other."""
    return [{**r, "id": f"{r['id']} on {d}", "device": d} if d else r for r in rows
            for d in (r["devices"] if r["kind"] == "screen" else [None])]


def screen_lists(rows, folder):
    """For the Mac job: one file for each device, with the choice of tests in xcodebuild's words."""
    os.makedirs(folder, exist_ok=True)
    for device, short in SCREENS.items():
        names = [f"{r.get('bundle', SCREEN_BUNDLE)}/{t}" for r in rows if r["kind"] == "screen" and device in r["devices"] for t in r["tests"]]
        if not names:
            raise Bad(f"no screen test is listed for {device}")
        with open(os.path.join(folder, f"tests-{short}.txt"), "w", encoding="utf-8") as f:
            f.write("".join(f"-only-testing:{n}\n" for n in names))
        print(f"{device}: {len(names)} screen tests")
    return 0


def read_screens(folder, rows):
    """The results of the Mac job, one for each test and device, and what is wrong with the files themselves.

    screen-<device>.json is what Xcode says about the tests of one device (xcresulttool get test-results tests).
    """
    results, problems, files = [], [], {}
    for base, _, names in os.walk(folder):
        files.update({n: os.path.join(base, n) for n in names})
    for device, short in SCREENS.items():
        want = {r["tests"][0]: r for r in rows if r["kind"] == "screen" and r["device"] == device}
        if not want:
            continue
        cases = {}
        try:
            with open(files[f"screen-{short}.json"], encoding="utf-8") as f:
                said = json.load(f)
            walk_cases(said.get("testNodes", []), cases)
            models = [d.get("modelName", "no name") for d in said.get("devices", [])]
            if not models or not all(m.startswith(MODELS[device]) for m in models):
                problems.append(f"the results for {device} come from {', '.join(models) or 'no device'}")
                cases = {}
        except (KeyError, OSError, ValueError, AttributeError):
            problems.append(f"the Mac job left no results for {device}")
        for name, case in cases.items():
            if name not in want:
                problems.append(f"{name} ran on {device} and has no row for it")
                continue
            results.append({"id": want[name]["id"], "name": want[name]["name"], "kind": "screen", **judge_case(case)})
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
    """A pass on the second try is let through twice in a run and no more, and never for one test on both devices."""
    flaky = [r["id"] for r in results if r["status"] == "flaky"]
    faults, tests = [], [id.split(" on ")[0] for id in flaky]
    if limit is not None and len(flaky) > limit:
        faults.append(f"{len(flaky)} results are flaky, and a run may have {limit}: " + ", ".join(flaky[:8]) + (" and more" if len(flaky) > 8 else ""))
    faults += [f"{t}: flaky on both devices, so it is no chance of one simulator" for t in sorted(set(tests)) if tests.count(t) > 1]
    return faults


def remembered(root, expected, runs):
    """(problems, notes) from the last gates of main, the newest first. A test that was flaky in two of them in a row fails
    every later run, until its row in Tests/pipeline/flaky-cleared.json says since which run it is cured, or until the
    test is pulled from the gate. Both are changes that a reviewer sees, and tools/ready.py lists them."""
    try:
        with open(os.path.join(root, FLAKY_CLEARED), encoding="utf-8") as f:
            rows = json.load(f)["cleared"]
        cleared = {}
        for c in rows:
            if not c["reason"].strip() or not re.fullmatch(r"\d{4}-\d\d-\d\d", c["date"]):
                raise ValueError(f"{c['id']} needs a reason and a date")
            cleared[c["id"]] = max(c["after_run"], cleared.get(c["id"], 0))
    except (OSError, ValueError, KeyError, TypeError, AttributeError) as e:
        return [f"{FLAKY_CLEARED} cannot be read: {e}"], []
    here, problems, notes = {r["id"].split(" on ")[0] for r in expected}, [], []
    if not runs:
        notes.append("no gate of main has run yet, so nothing is known of tests that were flaky before")
    for id in sorted(here & {f for r in runs for f in r["flaky"]}):
        was = [r["number"] for r in runs[:2] if id in r["flaky"] and r["number"] > cleared.get(id, 0)]
        if len(was) == 2:
            problems.append(f"{id}: flaky in the last two gates of main (runs {was[1]} and {was[0]}): cure it, then add it to {FLAKY_CLEARED} with after_run {was[0]}")
        elif was and was[0] == runs[0]["number"]:
            notes.append(f"{id} was flaky in the last gate of main (run {was[0]}): once more and every gate fails")
    return problems, notes


def summarise(level, scope, expected, results, seconds, budget, allow_missing=False, flaky_limit=None):
    """Compares what was to run with what ran. `expected` is a list of rows, `results` what came back."""
    by = {r["id"]: r for r in results}
    s = {"level": level, "scope": scope, "expected": len(expected), "seconds": round(seconds, 1),
         "budget_seconds": budget, "results": [], "problems": [], "notes": []}
    counts = dict(passed=0, flaky=0, failed=0, skipped=0, missing=0)
    for row in expected:
        r = by.get(row["id"])
        if r is None:
            r = {"id": row["id"], "name": row["name"], "kind": row["kind"], "status": "missing", "seconds": 0,
                 "why": ["it was to run and did not"]}
        counts[r["status"]] += 1
        s["results"].append(r)
        if r["status"] in ("passed", "flaky") or (r.get("no_toolchain") and allow_missing):
            continue
        s["problems"].append(f"{r['id']}: {r['status']}")
    s.update(counts, ran=counts["passed"] + counts["flaky"] + counts["failed"])
    s["problems"] += flaky_faults(s["results"], flaky_limit)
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
    if s["ok"] and s["flaky"]:
        verdict += f", with {s['flaky']} flaky"
    over = "yes" if s["over_budget"] else "no"
    budget = f" of {seconds_words(s['budget_seconds'])}" if s["budget_seconds"] else ", no budget set yet"
    lines = [("### " if markdown else "==== ") + f"{title}: {verdict}", "",
             f"{s['expected']} to run, {s['ran']} ran, {s['passed']} passed, " +
             (f"{s['flaky']} flaky, " if s["flaky"] else "") + f"{s['failed']} failed, "
             f"{s['skipped']} skipped, {s['missing']} did not run, "
             f"{sum(len(r.get('known', [])) for r in s['results'])} known fault(s). Time {seconds_words(s['seconds'])}{budget}. "
             f"Over budget: {over}.", ""]
    for i, c in enumerate(s.get("cause", [])):       # what stopped it stands first, before a word on any test
        lines.insert(1 + i, f"{b('What stopped it:')} {c}")
    if s.get("tested"):
        lines += [s["tested"], ""]
    never = [r for r in s["results"] if r["status"] == "missing"]
    if s.get("cause") and len(never) > 3:
        lines += [f"{item}{b('did not run')}  {len(never)} results, because of what stopped it: " + ", ".join(r["id"] for r in never[:3]) + " and others"]
    for r in s["results"]:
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

def level_command(a, root):
    reg = load_register(root)
    rows = [r for r in reg["rows"] if a.command in r["levels"]]
    budget = reg["levels"][a.command].get("budget_seconds")
    if a.list:
        for r in rows:
            print(f"{r['kind']:6} {r['id']}: {r['name']}")
        print(f"{len(rows)} rows")
        return 0
    if a.command == "full" and (a.plan or a.screen_lists or a.combine or a.keep_seconds):
        return full_command(a, rows, reg["levels"]["full"], root)
    # The unit jobs name their rows and leave this to the job that joins them.
    lost = []
    if a.command in PINNED and not a.only:
        lost = required_faults(reg, *load_required(root, a.command), a.command)
    if a.screen_lists:
        return screen_lists(rows, os.path.abspath(a.screen_lists))
    if a.combine:
        return combine(a, by_device(rows), reg["levels"][a.command], lost, root)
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
    if a.command == "full" and a.kind == "screen":
        raise Bad("the screen tests of the full run need a Mac: full.yml runs them, and --combine reads what they left")
    if a.kind in ("screen", "suite"):
        raise Bad("the screen tests need a Mac: gate.yml's Mac job runs them, and --combine reads what they left")
    began = float(os.environ.get("AM_JOB_STARTED") or time.time())
    results, rows = [], by_device(rows)
    for row in [r for r in rows if r["kind"] not in ("screen", "suite")]:       # the others show as "did not run"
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


def full_command(a, rows, level, root):
    """The parts of the full run that its workflow calls: the plan, one job's lists, and the one summary."""
    if a.keep_seconds:
        full_run.keep_seconds(root, a.keep_seconds, time.strftime("%Y-%m-%d"))
        return 0
    all_items, left = full_run.items(ME, root, rows)
    pick = os.environ.get("AM_PICK", "")
    try:
        all_items = full_run.picked(all_items, pick, rows)
        cut = full_run.shards(all_items)
        if a.screen_lists:
            full_run.write_shard(cut, a.shard, os.path.abspath(a.screen_lists))
            return 0
    except ValueError as e:
        raise Bad(str(e)) from None
    if a.plan:
        lanes = full_run.plan(cut)
        if a.after:             # what a merge gate ended, for the job after the two halves
            lanes = [full_run.gave_way(json.loads(found(a.after, "jobs.json") or "{}"), cut), []]
            print(f"to run again, since a gate took their place: {', '.join(lanes[0]) or 'none'}")
        if os.environ.get("GITHUB_OUTPUT"):
            with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as f:
                f.write(f"a={json.dumps(lanes[0])}\nb={json.dumps(lanes[1])}\n")
        return 0
    lost = required_faults({"rows": rows, "levels": {"full": level}}, *load_required(root, "full"), "full")
    others, expected = {}, [r for r in rows if r["kind"] not in ("screen", "suite")] if not pick.strip() else []
    for base, _, files in os.walk(a.combine):
        for file in files:
            if re.fullmatch(r"full-(check|pages|build)\.json", file):
                with open(os.path.join(base, file), encoding="utf-8") as f:
                    others.update({r["id"]: r for r in json.load(f)["results"] if r["status"] != "missing"})
    others = [others.get(r["id"]) or {"id": r["id"], "name": r["name"], "kind": r["kind"], "status": "missing", "seconds": 0,
                                      "why": ["it was to run and did not"]} for r in expected]
    try:
        asked = json.loads(found(a.combine, "jobs.json") or '{"error": "no job asked GitHub"}')
    except ValueError:
        asked = {"error": "jobs.json cannot be read"}
    s, text = full_run.summary(ME, root, level, all_items, left if not pick.strip() else [], cut, a.combine, asked, others,
                               "whole level" if not pick.strip() else pick)
    if lost:
        s["ok"], s["line"] = False, s["line"].replace(": green", ": RED: ") + "; ".join(lost)
        text = f"### {s['line']}\n\n" + text
    os.makedirs(a.out, exist_ok=True)
    for name, what in (("full.json", json.dumps(s, indent=1) + "\n"), ("full.md", text)):
        with open(os.path.join(a.out, name), "w", encoding="utf-8") as f:
            f.write(what)
    if os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as f:
            f.write(text.encode()[:1_000_000].decode("utf-8", "ignore"))       # GitHub takes a megabyte
    print(text)
    print(s["line"])
    return 0 if s["ok"] else 1


def attempt():
    """GitHub counts the attempts of a run: 1 at first, more after "Re-run"."""
    return int(os.environ.get("GITHUB_RUN_ATTEMPT") or 1)


# The steps of gate.yml's Mac job, and what it means when one fails. A self test holds the names to the workflow.
MAC_JOB = "Screen tests"
MAC_STEPS = {
    "Get the commit": "the Mac could not fetch the commit, or could not join main into it",
    "Room on the disk": "the disk of the owner's Mac is nearly full",
    "The tests to run and the Xcode project": "the list of tests or the Xcode project could not be made",
    "This job's two simulators": "a simulator could not be made on the Mac",
    "Build once": "the app does not build",
    "The simulators are up": "a simulator did not boot",
}


def found(folder, name):
    """The text of a file that a job left, wherever its artifact put it; empty when there is none."""
    for base, _, files in os.walk(folder):
        if name in files:
            with open(os.path.join(base, name), encoding="utf-8", errors="replace") as f:
                return f.read()
    return ""


def what_stopped(folder, asked, rows, results):
    """Why the screen tests did not run, in plain words, the first cause alone; empty when they did."""
    if asked.get("trouble"):
        return [asked["trouble"]]
    mac = next((j for j in asked["jobs"] if j["name"] == MAC_JOB), None)
    if mac is None or not mac["runner"]:
        return ["no Mac answered: none of the owner's three runners took the job. Is his Mac on and awake?"]
    bad = [name for name, end in mac["steps"] if end not in ("success", "skipped")]
    for name in bad:
        if name in MAC_STEPS:
            errors = [x.strip() for x in found(folder, "build-errors.txt").splitlines() if "error:" in x] if name == "Build once" else []
            return [MAC_STEPS[name]] + errors[:5]
    ran = {r["id"] for r in results}
    none = [d for d in SCREENS if any(r.get("device") == d for r in rows) and not any(r.get("device") == d and r["id"] in ran for r in rows)]
    if none:
        return [f"the tests did not run on {' and '.join(none)}: the test tool left no results"
                + (", because the job ran out of time" if mac["conclusion"] in ("cancelled", "timed_out") else "")]
    return []


def ask_the_run(folder, root, rows, results, s):
    """Adds to the summary what Tests/gate/ask_github.py wrote down: which tree, what stopped it, and the memory."""
    try:
        asked, memory = json.loads(found(folder, "jobs.json")), json.loads(found(folder, "memory.json"))
        for part in (asked, memory):
            if part.get("error"):
                raise ValueError(part["error"])
        s.update({k: asked[k] for k in ("head", "main")})
        s["tested"] = f"Tested: {asked['head'][:8] or 'nothing'} with main {asked['main'][:8] or 'unknown'} in it."
        s["cause"] = what_stopped(folder, asked, rows, results)
        s["problems"] = s["cause"][:1] + s["problems"]
        problems, notes = remembered(root, rows, memory["runs"])
        s["problems"] += problems
        s["notes"] += notes + [x for x in found(folder, "notes.txt").splitlines() if x.strip()]
        for j in asked["jobs"]:
            if j["conclusion"] not in ("success", "skipped"):
                steps = [name for name, end in j["steps"] if end not in ("success", "skipped")]
                s["problems"].append(f"the job '{j['name']}' ended as {j['conclusion']}" + (f", at '{steps[0]}'" if steps else ""))
    except (ValueError, KeyError, TypeError) as e:
        s["problems"].append(f"what the jobs of this run did is not known: {e}")


def combine(a, rows, level, lost, root):
    """The level's one summary from the summaries its jobs wrote. A job that wrote none shows as rows not run."""
    budget, parts = level.get("budget_seconds"), []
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
    results, notes, wrong = [r for _, r in latest.values()], [], []
    if any(r["kind"] == "screen" for r in rows):
        screens, wrong = read_screens(a.combine, rows)
        results += screens
    starts = [p["started_at"] for p in parts if p.get("attempt", 1) == now]
    starts.append(float(os.environ.get("AM_JOB_STARTED") or time.time()))
    took = time.time() - min(starts)
    each = level.get("budget_for") == "each job"
    if each:       # a wait for a machine or for a package is no fault of the tests
        took, notes, more = longest_job(a.combine, parts, any(r["kind"] == "screen" for r in rows))
        wrong += more
    s = summarise(a.command, "whole level", rows, results, took, budget, flaky_limit=level.get("flaky_limit"))
    if any(r["kind"] == "screen" for r in rows):
        ask_the_run(a.combine, root, rows, results, s)
    stopped = installs_that_failed(a.combine, now)
    s["cause"] = s.get("cause", []) + stopped
    s["problems"] = stopped + s["problems"]
    s["notes"] += notes
    s["problems"] += wrong + lost + [f"{x}: two jobs ran it" for x in sorted(twice)]
    for n in sorted({p.get("attempt", 1) for p in parts} - {now}):
        old = [p for p in parts if p.get("attempt", 1) == n]
        took = max(p["ended_at"] - p["started_at"] for p in old) if each else max(p["ended_at"] for p in old) - min(p["started_at"] for p in old)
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
    """The time of the longest job, a line on each, and what is wrong. mac.json is the Mac job's own clock."""
    notes, wrong, took = [], [], [p["ended_at"] - p["started_at"] for p in parts]
    notes += [f"{p['scope']}: {seconds_words(p['ended_at'] - p['started_at'])} on {'the Mac' if p['scope'] == 'kind build' else 'Linux'}" for p in parts]
    if not mac_job:
        return max(took, default=0), notes, wrong
    path = next((os.path.join(b, "mac.json") for b, _, files in os.walk(folder) if "mac.json" in files), None)
    try:
        with open(path or "", encoding="utf-8") as f:
            mac = json.load(f)
        took.append(mac["ended_at"] - mac["started_at"])
        if took[-1] <= 0:
            wrong.append("the Mac job's clock ended before it started, so its time is not known")
        line = f"screen tests: {seconds_words(took[-1])} on the Mac"
        if mac.get("build_seconds"):
            line += f", of it the build {seconds_words(mac['build_seconds'])}"
        same = [p["started_at"] for p in parts if p.get("attempt", 1) == mac.get("attempt", 1)]
        if same:
            line += f"; it waited {seconds_words(max(0, mac['started_at'] - min(same)))} for the Mac, which does not count"
        notes.append(line)
    except (OSError, ValueError, KeyError, TypeError):
        wrong.append("the Mac job left no clock, so its time is not known")
    return max(took, default=0), notes, wrong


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


def main(argv=None, root=ROOT):
    argv = sys.argv[1:] if argv is None else argv
    if argv[:1] == ["plant"]:                       # it has words of its own: tools/plant.py
        spec = importlib.util.spec_from_file_location("plant", os.path.join(root, "tools", "plant.py"))
        plant = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(plant)
        return plant.main(argv[1:])
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("command", choices=LEVELS + ("link-drift",))
    ap.add_argument("--kind", choices=KINDS)
    ap.add_argument("--only", nargs="+", metavar="ID")
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--combine", metavar="FOLDER")
    ap.add_argument("--screen-lists", metavar="FOLDER")
    ap.add_argument("--plan", action="store_true", help="full: print the jobs of the full run")
    ap.add_argument("--after", metavar="FOLDER", help="full --plan: name the jobs that gave way to a gate, from jobs.json in this folder")
    ap.add_argument("--shard", metavar="NN", default="", help="full --screen-lists: which job")
    ap.add_argument("--keep-seconds", metavar="SUMMARY", help="full: write the times of a run's full.json into Tests/full/seconds.json")
    ap.add_argument("--site", metavar="FOLDER")
    ap.add_argument("--out", default=os.path.join(root, "artifacts", "test-results"))
    ap.add_argument("--allow-missing-toolchain", action="store_true",
                    help="on a machine without Swift: run the rest and do not fail for the unit tests")
    a = ap.parse_args(argv)
    a.out = os.path.abspath(a.out)
    try:
        return link_drift(a, root) if a.command == "link-drift" else level_command(a, root)
    except Bad as e:
        print(f"STOPPED: {e}")
        return 2


if __name__ == "__main__":
    sys.exit(main())
