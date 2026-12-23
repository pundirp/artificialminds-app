#!/usr/bin/env python3
"""Reads the workflows and the test sources and stops what the testing system does not allow.

  python3 Tests/pipeline/check_rules.py [--root FOLDER]
  python3 Tests/pipeline/check_rules.py --write-old-list     remakes old-screen-tests.txt from UITests/

The rules, by the name each FAIL line starts with:
  continue-on-error           no job or step of a workflow may fail without failing its run
  hosted-mac                  no workflow uses a Mac of GitHub's, but for the jobs in known-exceptions.json
  quick-workflow              quick.yml runs each kind of row on every push, and its last job joins the summaries
  plain-runs                  no workflow can swallow the runner's failure or pass over missing Swift
  gate-workflow               gate.yml runs both kinds of gate row, and its last job joins them and reads the Mac's log
  owners-mac                  a job on the owner's Mac keeps the rules of that Mac: no pull_request, no word of its paths
  finger-library              a screen test acts through UITests/Finger/ alone, and finds nothing by its position
  required-rows               the quick level and the gate hold what required-<level>.json asks for, no less
  register                    every test has a row in Tests/REGISTER.json and every row has its test
  unit-rows                   every class of unit tests is in exactly one unit row
  old-screen-tests            no new test class joins the old ones in UITests/: new ones go in UITests/Behaviours/
  skip-reason                 a skip in the new test folders gives its reason
  long-dash                   the long dash stands in no file of the testing system
  home-folder                 no path of a person's home folder stands in a file of the testing system
  no-network                  no test asks an outside host for anything

Breaks that are known are in known-exceptions.json, each with its exact line, its reason and its date. They are printed on every run.
Python 3 standard library only.
"""
import argparse
import importlib.util
import json
import os
import re
import sys

WORKFLOWS = ".github/workflows"
OLD_WORKFLOWS = {"ci.yml", "testflight-api.yml", "testflight.yml", "asc-status.yml"}   # here before the testing system
OLD_LIST = "Tests/pipeline/old-screen-tests.txt"
EXCEPTIONS = "Tests/pipeline/known-exceptions.json"
NEW_SCREEN_TESTS = "UITests/Behaviours"
FINGER = "UITests/Finger"
UNIT_TESTS = "AMCore/Tests/AMCoreTests"
CODE = (".py", ".js", ".mjs", ".cjs", ".swift", ".sh", ".html")
HERE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def read(root, path):
    with open(os.path.join(root, path), encoding="utf-8", errors="replace") as f:
        return f.read()


def files_under(root, folder):
    """The files below a folder, as paths from the root. Caches that Python leaves are no part of the tree."""
    out = []
    for base, folders, names in os.walk(os.path.join(root, folder)):
        folders[:] = sorted(d for d in folders if d not in ("__pycache__", "node_modules", ".build"))
        out += [os.path.relpath(os.path.join(base, n), root).replace(os.sep, "/") for n in sorted(names)]
    return out


def workflows(root):
    return [p for p in files_under(root, WORKFLOWS) if p.endswith((".yml", ".yaml"))]


# ---------------------------------------------------------------- workflows

def bare(text):
    """The lines of a workflow without comment lines and without comments at the end of a line."""
    return [re.sub(r"(^|\s)#.*$", "", line).rstrip() for line in text.splitlines()]


def column(line):
    """Where a line's key starts, after the hyphen of a list."""
    return len(re.match(r"\s*(?:- +)?", line)[0])


def named(lines, i):
    """The name of the job or step that line i belongs to: the nearest name: in the same column."""
    col = column(lines[i])
    order = list(range(i, -1, -1)) + list(range(i + 1, len(lines)))
    for j in order:
        if lines[j].strip() and column(lines[j]) == col:
            m = re.match(r"\s*(?:- +)?name:\s*(.+)$", lines[j])
            if m:
                return m[1].strip().strip("'\"")
    return "no name"


def continue_on_error(root):
    for path in workflows(root):
        lines = bare(read(root, path))
        for i, line in enumerate(lines):
            m = re.search(r"[\"']?continue-on-error[\"']?\s*:\s*(.*)$", line)
            if m and m[1].strip().lower() != "false":
                yield path, named(lines, i), f"line {i + 1}: this may fail and its run stays green", line.strip()


def jobs(text):
    """Each job of a workflow, at whatever depth it is written: (its key, its text). What stands outside is ("", text)."""
    key, inside, deep, out = "", False, None, {"": []}
    for line in bare(text):
        if not line.strip():
            continue
        depth = len(line) - len(line.lstrip())
        if depth == 0:
            inside, key = bool(re.match(r"[\"']?jobs[\"']?\s*:", line)), ""
        elif inside:
            deep = depth if deep is None else deep
            m = re.match(r"\s*[\"']?([\w-]+)[\"']?\s*:", line)
            if m and depth == deep:
                key = m[1]
        out.setdefault(key, []).append(line)
    return [(k, "\n".join(v)) for k, v in out.items()]


def hosted_mac(root):
    """Every job that could land on a Mac of GitHub's, whatever it runs: what it runs may stand in a script."""
    label = re.compile(r"(?<![\w-])(macos-(?:latest|\d+)[\w.-]*|xcode-(?:latest|\d+)[\w.-]*)", re.I)
    for path in workflows(root):
        for key, text in jobs(read(root, path)):
            m = label.search(text)
            if m:
                line = next(x.strip() for x in text.splitlines() if label.search(x))
                yield path, key or "outside the jobs", f"a job on a GitHub Mac ({m[1]}); screen tests belong on the owner's Mac", line
                continue
            # A label that comes from somewhere else cannot be read here. The matrix of the same job can, unless it is
            # made while the workflow runs.
            on = re.search(r"runs-on[\"']?\s*:(.*(?:\n\s*-.*)*)", text)
            if on and "${{" in on[1] and "self-hosted" not in on[1]:
                if not re.search(r"\$\{\{\s*matrix\.[\w-]+\s*\}\}", on[1]) or re.search(r"matrix[\"']?\s*:\s*\$\{\{|:\s*\$\{\{\s*fromJSON", text, re.I):
                    yield path, key, "the machine of this job cannot be read from the workflow: write its label", on[1].strip()


QUICK_IF = {"always()", "!cancelled()"}


def quick_workflow(root):
    """quick.yml runs everything on every push, and nothing in it can turn a failure green."""
    path = WORKFLOWS + "/quick.yml"
    if not os.path.exists(os.path.join(root, path)):
        yield path, "quick", "the workflow of the quick check is gone"
        return
    whole = bare(read(root, path))
    text = "\n".join(whole)
    for kind in ("unit", "check", "pages"):
        if not re.search(rf"tools/test\.py quick --kind {kind}\b", text):
            yield path, "quick", f"no job runs the rows of kind {kind}"
    yield from joined(root, path, "quick")
    head = jobs(read(root, path))[0][1]
    if not re.search(r"^\s+branches: \['\*\*'\]$", head, re.M) or not re.search(r"^\s+push:", head, re.M):
        yield path, "on", "it must run on every push: branches: ['**']"
    if re.search(r"\b(paths|paths-ignore|branches-ignore|pull_request\w*)\s*:", head):
        yield path, "on", "push and workflow_dispatch start it, with no filter and no pull_request"
    for i, line in enumerate(whole, 1):
        m = re.match(r"\s*(?:- +)?if:\s*(.*)", line)
        if m and re.sub(r"^\$\{\{\s*|\s*\}\}$", "", m[1].strip()) not in QUICK_IF:
            yield path, f"line {i}", "a step or job that may be left out"


def joined(root, path, level):
    """The last job of a level's workflow waits for every other job and joins their summaries, whatever they did."""
    parts = jobs(read(root, path))
    last = [(k, t) for k, t in parts if re.search(rf"tools/test\.py {level} --combine\b", t)]
    if not last:
        yield path, level, "no job joins the summaries, so a job that ran nothing would go unseen"
    for key, t in last:
        if not re.search(r"^\s*if: \$\{\{ !cancelled\(\) \}\}$", t, re.M):
            yield path, key, "the last job must have `if: ${{ !cancelled() }}`, or a failed job keeps it from speaking"
        m = re.search(r"^\s*needs: *\[([^\]]*)\]", t, re.M)
        waits = {x.strip() for x in m[1].split(",")} if m else set()
        for k, _ in parts:
            if k and k != key and k not in waits:
                yield path, key, f"it does not wait for the job {k}"


def gate_workflow(root):
    """gate.yml runs the page checks and the screen tests, joins them, and looks for a path in the Mac's log."""
    path = WORKFLOWS + "/gate.yml"
    if not os.path.exists(os.path.join(root, path)):
        if any("gate" in r.get("levels", []) for r in json.loads(read(root, "Tests/REGISTER.json")).get("rows", [])):
            yield path, "gate", "the register has rows for the gate and no workflow runs them"
        return
    text = "\n".join(bare(read(root, path)))
    for call, what in (("gate --kind pages", "no job runs the page checks"), ("gate --screen-lists", "the Mac job does not take its tests from the register"),
                       ("Tests/pipeline/scan_log.py", "nothing looks for a path in the Mac's log")):
        if call not in text:
            yield path, "gate", what
    yield from joined(root, path, "gate")


OWNERS_MAC = {
    r"actions/checkout": "actions/checkout prints the Mac's folders: fetch quietly",
    r"\bsudo\b|\bbrew\b": "nothing is installed on the owner's Mac",
    r"shutdown all|erase all|\bkillall\b": "it touches simulators that are not its own",
    r"\bscreencapture\b": "no picture of the owner's desktop",
    r"\bhostname\b|\bwhoami\b|\bprintenv\b|^\s*(run: )?(env|id|pwd)\s*$": "it prints a name or a path of the Mac",
}


def owners_mac(root):
    """The rules of the owner's Mac, which runs jobs of a public repository and writes public logs."""
    for path in workflows(root):
        parts = jobs(read(root, path))
        for key, text in parts:
            if not key or not re.search(r"runs-on.*self-hosted|runs-on[\"']?\s*:\s*\n(?:\s*-.*\n)*\s*- self-hosted", text):
                continue
            if re.search(r"\bpull_request\w*\b", parts[0][1]):
                yield path, key, "pull_request would let a stranger's code run on the owner's Mac"
            for pattern, what in OWNERS_MAC.items():
                if re.search(pattern, text, re.M):
                    yield path, key, what
            limit = re.search(r"timeout-minutes: *(\d+)", text)
            if not limit or int(limit[1]) >= 30:
                yield path, key, "a job on the owner's Mac ends within 30 minutes: give it timeout-minutes under 30"
            for m in re.finditer(r"^\s*(?:- +)?run: *(.*)\n?(.*)", text, re.M):
                if "exec 2> /dev/null" not in (m[2] if m[1].strip() in ("|", ">", "|-", ">-") else m[1]):
                    yield path, key, f"a step that a timer ends prints the Mac's path: start it with exec 2> /dev/null [{(m[2] or m[1]).strip()[:60]}]"


def plain_runs(root):
    """A workflow calls the runner on a line of its own, so that nothing after it can swallow its exit status."""
    for path in workflows(root):
        text = "\n".join(bare(read(root, path)))
        if "--allow-missing-toolchain" in text:
            yield path, "workflow", "--allow-missing-toolchain is for a developer's machine alone"
        for i, line in enumerate(text.splitlines(), 1):
            if re.search(r"tools/test\.py|unittest discover", line) and \
                    not re.fullmatch(r"\s*(?:- +)?(?:run: )?python3 (?:tools/test\.py|-m unittest discover)(?: (?:[\w./-]+|\$\{\{ [\w.]+ \}\}))*", line):
                yield path, f"line {i}", "write the call of the runner alone on its line, with nothing before or after it"


# ---------------------------------------------------------------- the register and the tree

def swift_tests(root, paths):
    """The test classes in Swift files: {class: (file, [test names])}. A class counts when it inherits a test class."""
    classes, parent, tests = {}, {}, {}
    for path in paths:
        current = None
        for line in read(root, path).splitlines():
            m = re.match(r"\s*(?:@\w+(?:\([^)]*\))? *|final +|open +|public +)*(class|extension) +(\w+)(?: *: *(\w+))?", line)
            if m:
                current = m[2]
                if m[1] == "class":
                    parent[current], classes[current] = m[3], path
            m = re.match(r"\s+(?:@\w+(?:\([^)]*\))? *|final +)*func +(test\w*) *\( *\)", line)
            if m and current:
                tests.setdefault(current, []).append(m[1])

    def is_test(c, seen=()):
        return c == "XCTestCase" or (c in parent and c not in seen and is_test(parent[c], (*seen, c)))
    return {c: (p, tests.get(c, [])) for c, p in classes.items() if is_test(c) or c in tests}


def register(root):
    path = "Tests/REGISTER.json"
    try:
        reg = json.loads(read(root, path))
    except (OSError, ValueError) as e:
        yield path, "register", f"cannot be read: {e}"
        return
    listed = {}
    for row in reg.get("rows", []):
        for t in row.get("tests", []):
            if row.get("kind") != "unit":          # unit rows share their folder; unit_rows() looks at them
                listed.setdefault(t, []).append(row.get("id"))
    helpers = reg.get("helpers", {})

    # Every script under Tests/, and every file named check or test in tools/ and Testing/, is a row's test or a helper
    # with a reason.
    scripts = [p for p in files_under(root, "Tests") if p.endswith(CODE)]
    scripts += [p for f in ("tools", "Testing") for p in files_under(root, f)
                if re.search(r"/(check|test)([-_][\w-]+)?\.(py|js|mjs|cjs|sh)$", p) and p != "tools/test.py"]
    for p in scripts:
        if p not in listed and p not in helpers:
            yield p, "file", "this test has no row in Tests/REGISTER.json"
    for p, reason in helpers.items():
        if not os.path.exists(os.path.join(root, p)):
            yield path, p, "a helper that is not in the tree"
        elif not str(reason).strip():
            yield path, p, "a helper with no reason"

    # New screen tests: a row names Class/testName, one row for one behaviour.
    behaviours = [p for p in files_under(root, NEW_SCREEN_TESTS) if p.endswith(".swift")]
    screen = {f"{c}/{t}": p for c, (p, ts) in swift_tests(root, behaviours).items() for t in ts}
    for name, p in screen.items():
        if name not in listed:
            yield p, name, "this test has no row in Tests/REGISTER.json"

    for t, ids in listed.items():
        there = t in screen if re.fullmatch(r"\w+/test\w*", t) else os.path.exists(os.path.join(root, t))
        if not there:
            yield path, ids[0], f"its test {t} is not in the tree"
        if len(ids) > 1:
            yield path, ids[1], f"{t} already belongs to the row {ids[0]}"


def unit_rows(root):
    """Every class of unit tests belongs to exactly one unit row, so that none is left out and none runs twice."""
    try:
        rows = [r for r in json.loads(read(root, "Tests/REGISTER.json")).get("rows", []) if r.get("kind") == "unit"]
    except (OSError, ValueError):
        return                                      # the rule "register" has said so
    paths = [p for p in files_under(root, UNIT_TESTS) if p.endswith(".swift")]
    for c, (p, _) in sorted(swift_tests(root, paths).items()):
        ids = [r["id"] for r in rows if re.search(r.get("classes", ""), c) and
               not ("classes_not" in r and re.search(r["classes_not"], c))]
        if len(ids) != 1:
            yield p, c, f"in {len(ids)} unit rows of Tests/REGISTER.json, must be in one ({', '.join(ids) or 'none'})"


def old_classes(root):
    paths = [p for p in files_under(root, "UITests") if p.endswith(".swift") and not p.startswith((NEW_SCREEN_TESTS + "/", FINGER + "/"))]
    return swift_tests(root, paths)


def old_screen_tests(root):
    if not os.path.isdir(os.path.join(root, "UITests")):
        return
    try:
        known = {x.strip() for x in read(root, OLD_LIST).splitlines() if x.strip() and not x.startswith("#")}
    except OSError:
        yield OLD_LIST, "list", "the list of old test classes is gone"
        return
    for c, (p, _) in sorted(old_classes(root).items()):
        if c not in known:
            yield p, c, f"a new test class outside {NEW_SCREEN_TESTS}/"


def write_old_list(root):
    found = old_classes(root)
    head = ["# Old screen test classes, to be replaced by the tests in UITests/Behaviours/ and then taken out.",
            "# Made by: python3 Tests/pipeline/check_rules.py --write-old-list",
            "# The rule checker fails on a class that is not here. Tests/README.md says when a class may join."]
    with open(os.path.join(root, OLD_LIST), "w", encoding="utf-8") as f:
        f.write("\n".join(head + sorted(found)) + "\n")
    print(f"{OLD_LIST}: {len(found)} classes")


RAW_TOUCH = {
    r"\bXCUIApplication\(\s*\)|\.launch\(|\blaunchArguments\b|\blaunchEnvironment\b": "start the app with launch(), which keeps it off the live site",
    r"\.(tap|doubleTap|twoFingerTap|press|swipe\w+|typeText|typeKey|pinch|rotate|adjust|scroll)\(": "act through the finger library: tap, bring, drag, flick, type",
    r"\bcoordinate\(|\btap\(at:": "find the thing and tap it: a place on the screen moves with the device",
    r"boundBy|\bBoundByIndex\b|\ballElementsBoundByIndex\b": "find things by name, never by their position in a list",
    r"\bin\s+\d+\s*\.\.[.<]\s*\d+": "no loop with a set number of swipes: bring() scrolls until the thing is there",
    r"\bXCTExpectFailure\b": "a test that expects its own failure cannot fail",
    r"\bXCUIDevice\b": "use turn() and quitAndComeBack()",
}
RAW_IN_LIBRARY = {
    r"element\(boundBy:": "find things by name, never by their position in a list",
    r"withNormalizedOffset:(?!\s*\.zero)": "a point is counted from the thing itself, never as a share of the screen",
    r"\bin\s+\d+\s*\.\.[.<]\s*\d+": "no loop with a set number of swipes",
    r"\bfunc\s+test\w*\s*\(\s*\)": "the library holds no test: tests go in " + NEW_SCREEN_TESTS + "/",
}


def finger_library(root):
    for folder, rules in ((NEW_SCREEN_TESTS, RAW_TOUCH), (FINGER, RAW_IN_LIBRARY)):
        for path in files_under(root, folder):
            if not path.endswith(".swift"):
                continue
            for i, line in enumerate(read(root, path).splitlines(), 1):
                code = re.sub(r"(^|\s)//.*$", "", line)
                for pattern, what in rules.items():
                    if re.search(pattern, code):
                        yield path, f"line {i}", what
                m = re.match(r"\s*(?:@\w+ +|final +|public +)*class +(\w+) *: *(\w+)", code)
                if folder == NEW_SCREEN_TESTS and m and m[2] == "XCTestCase":
                    yield path, m[1], "a screen test is built on FingerCase"


# ---------------------------------------------------------------- what stands in the files

def arguments(text, start):
    """The arguments of a call whose opening bracket is at `start`, split at the commas outside brackets and strings."""
    depth, quoted, out, here, i = 0, False, [], "", start
    while i < len(text):
        ch = text[i]
        if quoted:
            here += ch
            if ch == "\\":
                i += 1
                here += text[i:i + 1]
            elif ch == '"':
                quoted = False
        elif ch in "([{":
            depth += 1
            here += ch if depth > 1 else ""
        elif ch in ")]}":
            depth -= 1
            if depth == 0:
                break
            here += ch
        elif ch == "," and depth == 1:
            out.append(here.strip())
            here = ""
        else:
            quoted = ch == '"'
            here += ch
        i += 1
    return [x for x in out + [here.strip()] if x]


def skip_reason(root):
    paths = [p for f in ("Tests", NEW_SCREEN_TESTS, FINGER) for p in files_under(root, f) if p.endswith(".swift")]
    for path in paths:
        text = read(root, path)
        for m in re.finditer(r"\bXCTSkip(If|Unless)?\s*\(", text):
            args = arguments(text, m.end() - 1)
            reason = args[0 if not m[1] else 1:]
            if not reason or not reason[0].strip('" '):
                yield path, "line " + str(text.count("\n", 0, m.start()) + 1), "a skip that gives no reason"


def testing_files(root):
    out = files_under(root, "Tests") + ["tools/test.py"] + files_under(root, NEW_SCREEN_TESTS) + files_under(root, FINGER)
    return out + [p for p in workflows(root) if os.path.basename(p) not in OLD_WORKFLOWS]


def find_in(root, paths, pattern, what):
    for path in paths:
        if not os.path.exists(os.path.join(root, path)):
            continue
        with open(os.path.join(root, path), "rb") as f:
            raw = f.read()
        if b"\0" in raw[:4096]:                    # a picture or another file that is not text
            continue
        for i, line in enumerate(raw.decode("utf-8", "replace").splitlines(), 1):
            if re.search(pattern, line):
                yield path, f"line {i}", what


def long_dash(root):
    yield from find_in(root, testing_files(root), "\u2014|&" + "mdash;|&#" + "8212;", "a long dash")


def home_folder(root):
    # In parts, so that this file does not hold what it looks for.
    yield from find_in(root, testing_files(root), "/" + r"Users/|/" + r"home/(?!runner\b)\w", "a path of a home folder")


def no_network(root):
    # Built in parts: this file and the runner's tests name what they look for. The page checks answer for the site's
    # address from the bundle, so an address alone is no break, and a call is.
    call = "|".join((r"\burllib\.request", r"\bhttp\.client", r"\bimport (?:requests|socket)\b", r"\bURL" + "Session",
                     r"(?<![.\w])fet" + r"ch\(\s*['\"`]http", r"\bcu" + r"rl\s+\S*http", r"\bwg" + r"et\s"))
    paths = [p for p in files_under(root, "Tests") + files_under(root, NEW_SCREEN_TESTS) + files_under(root, FINGER) if p.endswith(CODE)]
    yield from find_in(root, paths, call, "a test that could call an outside host")


def required_rows(root):
    """The runner has this check too. Here it speaks in the same words when a row is gone or the runner is not asked."""
    path = os.path.join(HERE, "tools", "test.py")
    spec = importlib.util.spec_from_file_location("runner", path)
    runner = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(runner)
    for level in runner.PINNED:
        try:
            reg = json.loads(read(root, "Tests/REGISTER.json"))
            pinned = os.path.exists(os.path.join(root, "Tests", "pipeline", f"required-{level}.json"))
            if level != "quick" and not pinned and not any(level in r["levels"] for r in reg["rows"]):
                continue                            # a tree without that level
            faults = runner.required_faults(reg, *runner.load_required(root, level), level)
        except (OSError, ValueError, KeyError, TypeError, runner.Bad) as e:
            faults = [str(e)]
        for f in faults:
            yield "Tests/REGISTER.json", level, f


RULES = {"continue-on-error": continue_on_error, "hosted-mac": hosted_mac, "quick-workflow": quick_workflow,
         "plain-runs": plain_runs, "gate-workflow": gate_workflow, "owners-mac": owners_mac,
         "finger-library": finger_library, "required-rows": required_rows, "register": register,
         "unit-rows": unit_rows, "old-screen-tests": old_screen_tests,
         "skip-reason": skip_reason, "long-dash": long_dash, "home-folder": home_folder, "no-network": no_network}


def check(root):
    """Returns (breaks, known breaks, notes) as lines of text."""
    try:
        known = json.loads(read(root, EXCEPTIONS))["exceptions"]
    except (OSError, ValueError, KeyError) as e:
        return [f"known-exceptions {EXCEPTIONS}: cannot be read: {e}"], [], []
    breaks, accepted, used = [], [], set()
    for e in known:
        if not e.get("reason") or not re.fullmatch(r"\d{4}-\d\d-\d\d", e.get("date", "")):
            breaks.append(f"known-exceptions {e.get('file')} ({e.get('where')}): it needs a reason and a date")
    for rule, find in RULES.items():
        for path, where, what, *exact in find(root):
            line = f"{rule} {path} ({where}): {what}"
            exact = exact[0] if exact else None
            # One exception covers one break: a second one in the same place is new.
            i = next((i for i, e in enumerate(known) if i not in used and
                      (e.get("rule"), e.get("file"), e.get("where"), e.get("line")) == (rule, path, where, exact)), None)
            if i is None:
                breaks.append(line + (f" [{exact}]" if exact else ""))
            else:
                used.add(i)
                accepted.append(f"{line}. Known since {known[i].get('date')}: {known[i].get('reason')}")
    notes = [f"{e.get('rule')} {e.get('file')} ({e.get('where')}): no longer there, take it out of {EXCEPTIONS}"
             for i, e in enumerate(known) if i not in used]
    return breaks, accepted, notes


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--root", default=HERE)
    ap.add_argument("--write-old-list", action="store_true")
    a = ap.parse_args(argv)
    if a.write_old_list:
        write_old_list(a.root)
        return 0
    breaks, accepted, notes = check(a.root)
    for line in accepted:
        print("KNOWN " + line)
    for line in notes:
        print("note " + line)
    for line in breaks:
        print("FAIL " + line)
    print(f"{len(RULES)} rules read, {len(breaks)} new break(s), {len(accepted)} known")
    return 1 if breaks else 0


if __name__ == "__main__":
    sys.exit(main())
