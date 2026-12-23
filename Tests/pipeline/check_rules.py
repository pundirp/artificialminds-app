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
  site-tests                  every test of the website has a row that names its file, and every such row its test
  site-workflow               site.yml tests the website in the three browsers, once an hour, and joins their results
  unit-rows                   every class of unit tests is in exactly one unit row
  old-screen-tests            no new test class joins the old ones in UITests/: new ones go in UITests/Behaviours/
  skip-reason                 a skip in the new test folders gives its reason
  long-dash                   the long dash stands in no file of the testing system
  home-folder                 no path of a person's home folder stands in a file of the testing system
  no-network                  no test asks an outside host for anything
  install-scripts             no package runs a script of its own when it is installed, which would be before the clock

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
OLD_WORKFLOWS = {"testflight-api.yml", "testflight.yml", "asc-status.yml"}   # here before the testing system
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
    if not re.search(r"^    name: Quick check$", text, re.M):
        yield path, "quick", "its last job must be called Quick check: main asks for the check by that name"
    for i, line in enumerate(whole, 1):
        m = re.match(r"\s*(?:- +)?if:\s*(.*)", line)
        if m and re.sub(r"^\$\{\{\s*|\s*\}\}$", "", m[1].strip()) not in QUICK_IF:
            yield path, f"line {i}", "a step or job that may be left out"
    yield from clock(root, path)


# What may stand before the clock of a job's tests, word for word: it brings what they need and tests nothing.
INSTALLS = ("command -v python3 >/dev/null || { apt-get update -qq && apt-get install -y -qq python3-minimal >/dev/null; }",
            'echo "image=$ImageVersion" >> "$GITHUB_OUTPUT"', "python3 Tests/pages/install.py")
JOIN = re.compile(r"python3 Tests/gate/join_main\.py --join (\w+|\$\{\{ [\w.]+ \}\})")
CLOCK = 'echo "AM_JOB_STARTED=$(date +%s)" >> "$GITHUB_ENV"'
ROWS = re.compile(r"python3 tools/test\.py (quick|gate) --kind (unit|check|pages)\b.*")


def job_steps(text):
    """[(name, the action it uses or "", its script, its whole text)] of a job's steps, in their order."""
    lines, out = text.splitlines(), []
    start = next((i for i, x in enumerate(lines) if re.match(r"\s*steps:\s*$", x)), len(lines))
    deep = next((len(x) - len(x.lstrip()) for x in lines[start + 1:] if x.lstrip().startswith("- ")), 0)
    for x in lines[start + 1:]:
        if x.startswith(" " * deep + "- "):
            out.append([])
        if out:
            out[-1].append(x)
    found = []
    for s in out:
        whole = "\n".join(s)
        name, uses = (re.search(rf"^\s*(?:- )?{k}: *(.+)$", whole, re.M) for k in ("name", "uses"))
        found.append((name[1] if name else "no name", uses[1] if uses else "", "\n".join(y for _, script in run_steps(whole) for y in script), whole))
    return found


def clock(root, path):
    """The clock of a job's tests starts before all that could be a test. A slow test in front of it would not count."""
    for key, text in jobs(read(root, path)):
        steps = job_steps(text)
        tests = [i for i, s in enumerate(steps) if ROWS.search(s[2])]
        if not tests or "self-hosted" in text:                 # the Mac job has a clock of its own, from its first step on
            continue
        start = next((i for i, s in enumerate(steps) if s[2] == CLOCK), None)
        if start is None or start > tests[0]:
            yield path, key, "no clock starts before its tests, so their time is not known: a step that runs " + CLOCK
            continue
        for name, uses, script, whole in steps[:start]:
            if uses:
                if not re.match(r"actions/(checkout|cache)@", uses):
                    yield path, key, f"it stands before the clock and is no known install step: {uses}"
            elif JOIN.fullmatch(script):
                continue
            elif script not in INSTALLS:
                yield path, key, f"it stands before the clock and is no known install step, so its time would not count: {name}"
            elif "timeout-minutes:" not in whole:
                yield path, key, f"an install step has a limit of its own, or a server that hangs takes the whole job: {name}"


def install_scripts(root):
    """`npm ci` would run the scripts of our own package.json and of every package it brings, before the clock and unseen."""
    call = re.compile(r"\bnpm\b[\"', ]+(ci|i|install|install-ci-test|cit|it|add|rebuild|clean-install|install-test)\b")
    paths = workflows(root) + [p for p in files_under(root, "Tests") + files_under(root, "tools") if p.endswith((".sh", ".mjs", ".cjs", ".js", ".py"))
                               and not re.search(r"/test_\w+\.py$|/check_rules\.py$", p)]
    for path in paths:
        text = bare(read(root, path)) if path.startswith(WORKFLOWS) else read(root, path).splitlines()
        for i, line in enumerate(text, 1):
            if call.search(line) and not line.lstrip().startswith(("#", "//")) and "--ignore-scripts" not in line \
                    and not re.search(r"throw new Error\(.*Run npm ci", line):
                yield path, f"line {i}", "npm runs the scripts of the packages it installs: add --ignore-scripts"
    install = "Tests/pages/install.py"
    if os.path.exists(os.path.join(root, install)):
        for i, line in enumerate(read(root, install).splitlines(), 1):
            if re.search(r"\brun\.mjs|\btest\.py|\bunittest\b|\blayout\b", line):
                yield install, f"line {i}", "a test in here would run before the clock, so its time would not count"
    for path in files_under(root, "Tests"):
        if os.path.basename(path) == "package.json":
            try:
                scripts = json.loads(read(root, path)).get("scripts") or {}
            except (ValueError, AttributeError):
                yield path, "scripts", "it cannot be read"
                continue
            for name in scripts:
                yield path, name, "a script here can run while the packages are installed: the runner and the workflows hold the commands"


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
                       ("gate --kind build", "nothing makes the build that Apple would get"),
                       ("Tests/gate/join_main.py --plan", "nothing joins the newest main into what is tested"),
                       ("Tests/gate/ask_github.py", "the summary cannot say what stopped the run, nor what was flaky before"),
                       ("Tests/pipeline/scan_log.py --run", "nothing looks for a path in the run's logs and files")):
        if call not in text:
            yield path, "gate", what
    head = jobs(read(root, path))[0][1]
    if not re.search(r"^\s+branches: \[main, 'ready/\*\*'", head, re.M):
        yield path, "on", "it must run on every push to main and to ready/**: main takes a commit only when a push there tested it"
    if not re.search(r"^    name: (Merge gate|\$\{\{ inputs\.plants && 'Planted faults' \|\| 'Merge gate' \}\})$", read(root, path), re.M):
        yield path, "gate", "its last job must be called Merge gate: main asks for the check by that name"
    for key, t in jobs(read(root, path)):
        if "scan_log.py --run" in t and not re.search(r"^\s*if: \$\{\{ always\(\) \}\}$", t, re.M):
            yield path, key, "a cancelled run is searched too: the job must have `if: ${{ always() }}`"
        if "gate --kind pages" in t or "self-hosted" in t:
            if "join_main.py --join" not in t:
                yield path, key, "it does not join main into the branch, so it tests another tree than the merge makes"
    yield from clock(root, path)
    yield from joined(root, path, "gate")
    tries = RUN_TESTS_TRIES.findall(read(root, RUN_TESTS)) if os.path.exists(os.path.join(root, RUN_TESTS)) else []
    if tries != ["2"]:
        yield RUN_TESTS, "tries", f"a test is tried twice at most, here it says {' and '.join(tries) or 'nothing'}"
    if re.search(r"simctl +(shutdown|boot|erase)\b", text_of_script(root)):
        yield RUN_TESTS, "device", "a device that is started again hides what failed before"


RUN_TESTS = "Tests/gate/run_tests.sh"
RUN_TESTS_TRIES = re.compile(r"-test-iterations +(\S+?)[\"\s]")


def text_of_script(root):
    path = os.path.join(root, RUN_TESTS)
    return "\n".join(bare(read(root, RUN_TESTS))) if os.path.exists(path) else ""


FILTER = "} | python3 -u Tests/gate/scrub.py"
OWNERS_MAC = {
    r"actions/checkout": "actions/checkout prints the Mac's folders: fetch quietly",
    r"\bsudo\b|\bbrew\b": "nothing is installed on the owner's Mac",
    r"shutdown all|erase all|\bkillall\b": "it touches simulators that are not its own",
    r"\bscreencapture\b": "no picture of the owner's desktop",
    r"\bhostname\b|\bwhoami\b|\bprintenv\b|^\s*(run: )?(env|id|pwd)\s*$": "it prints a name or a path of the Mac",
}


def run_steps(text):
    """[(the step's name, the lines of its script)] of a job's text."""
    out, lines = [], text.splitlines()
    for i, line in enumerate(lines):
        m = re.match(r"(\s*(?:- +)?)run: *(.*)", line)
        if not m:
            continue
        script = []
        if m[2].strip() in ("|", ">", "|-", ">-", "|+"):
            deep = len(m[1])
            for x in lines[i + 1:]:
                if len(x) - len(x.lstrip()) <= deep:
                    break
                script.append(x.strip())
        else:
            script = [m[2].strip()]
        out.append((named(lines, i), script))
    return out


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
            for number, (name, lines) in enumerate(run_steps(text)):
                if not lines or lines[0] != "exec 2> /dev/null":
                    yield path, key, f"a step that a timer ends prints the Mac's path: start it with exec 2> /dev/null [{name}]"
                lines = [x for x in lines if x != "exec 2> /dev/null"]
                if lines[:1] == ["{"] and lines[-1] == FILTER:
                    continue
                # The step that fetches the tree has no filter yet. It may print fixed words alone, and it comes first.
                parts = [p.strip() for x in lines for p in re.split(r"\|\||&&|[;{}]", x)]
                fixed = all(re.search(r">> \"\$GITHUB_ENV\"$|> /dev/null$", p) or not re.search(r"\b(printf|cat|tee|python3)\b|\becho\b.*[$`]", p) for p in parts)
                if number or not fixed or not any("git fetch" in x for x in lines):
                    yield path, key, f"what a step prints goes through the filter: put it all between {{ and {FILTER} [{name}]"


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
        if p not in listed and p not in helpers and not any(t.startswith(p + "#") for t in listed):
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

    # A test that needs Apple's systems may be a unit test: its row names the bundle.
    units = [p for p in files_under(root, UNIT_TESTS) if p.endswith(".swift")]
    apple = {t for r in reg.get("rows", []) if r.get("bundle") for t in r.get("tests", [])}
    if apple:
        screen.update({f"{c}/{t}": p for c, (p, ts) in swift_tests(root, units).items() for t in ts if f"{c}/{t}" in apple})

    for t, ids in listed.items():
        if "#" in t:                               # a test of the website: site_tests() looks at it
            continue
        there = t in screen if re.fullmatch(r"\w+/test\w*", t) else os.path.exists(os.path.join(root, t))
        if not there:
            yield path, ids[0], f"its test {t} is not in the tree"
        if len(ids) > 1:
            yield path, ids[1], f"{t} already belongs to the row {ids[0]}"


SITE = "Tests/site"


def site_tests(root):
    """The website's tests stand several to a file: test('site-name', ...), a check of the files, or a name in `also`."""
    try:
        rows = [r for r in json.loads(read(root, "Tests/REGISTER.json")).get("rows", []) if r.get("kind") == "site"]
    except (OSError, ValueError):
        return                                      # the rule "register" has said so
    if not os.path.isdir(os.path.join(root, SITE)):
        return
    written = {}
    for p in files_under(root, SITE):
        if p.endswith(".mjs") and "/lib/" not in p:
            code = re.sub(r"//.*", "", read(root, p))
            names = re.findall(r"\btest\('(site-[\w-]+)'|^  '(site-[\w-]+)': \(", code, re.M)
            names = {a or b for a, b in names if a or b}
            for block in re.findall(r"const ALSO = \[([^\]]*)\]|for \(const \[id, \w+\] of (\[\[.*?\]\])\)", code, re.S):
                names |= set(re.findall(r"'(site-[\w-]+)'", "".join(block)))
            names |= set(re.findall(r"const AFTER = '(site-[\w-]+)'", code))     # run.mjs asks this after every test
            for n in names:
                written[n] = p
    named = {}
    for r in rows:
        named[r.get("id")] = [t for t in r.get("tests", [])]
    for n, p in sorted(written.items()):
        if n not in named:
            yield p, n, "this test has no row in Tests/REGISTER.json"
        elif named[n] != [f"{p}#{n}"]:
            yield "Tests/REGISTER.json", n, f"its row must name its test: {p}#{n}"
    for n in sorted(set(named) - set(written)):
        yield "Tests/REGISTER.json", n, "its test is not in the tree"
    # A known fault is one fault: its test, page, thing, widths, browsers, the day it was seen, and what a reader sees.
    path = SITE + "/known-faults.json"
    if not os.path.exists(os.path.join(root, path)):
        return
    seen = set()
    for r in json.loads(read(root, path)):
        who = f"{r.get('page')} ({r.get('id')})"
        if not all(r.get(k) for k in ("id", "page", "key", "widths", "engines", "date", "says")):
            yield path, who, "a known fault needs its id, page, key, widths, engines, date and says"
        elif not re.fullmatch(r"20\d\d-[01]\d-[0-3]\d", r["date"]) or len(r["says"]) < 20:
            yield path, who, "a known fault needs the day it was first seen and the words of what a reader sees"
        elif r["id"] not in written:
            yield path, who, "a known fault of a test that is not in the tree"
        k = json.dumps([r.get(x) for x in ("id", "page", "key", "widths", "engines", "by")])
        if k in seen:
            yield path, who, "the same known fault stands there twice"
        seen.add(k)


def site_workflow(root):
    path = WORKFLOWS + "/site.yml"
    if not os.path.isdir(os.path.join(root, SITE)):
        return
    if not os.path.exists(os.path.join(root, path)):
        yield path, "site", "the workflow of the website's tests is gone"
        return
    text = "\n".join(bare(read(root, path)))
    for need, what in ((r"engine: \[webkit, chromium, firefox\]", "it does not run in the three browsers"),
                       (r"^\s*run: python3 tools/test\.py site --site site-copy --engines \$\{\{ matrix\.engine \}\} --part \$\{\{ matrix\.part \}\}$",
                        "no job tests every page"),
                       (r"^\s*run: python3 tools/test\.py site --combine artifacts/parts$", "no job joins the results"),
                       (r"^\s*- cron: '\d+ \* \* \* \*'$", "it does not look once an hour")):
        if not re.search(need, text, re.M):
            yield path, "site", what
    # The token of this workflow reads the code. One job may write issues, and nothing may write more.
    writes = re.findall(r"^ *[\w-]+: *(?:write|write-all)\b.*$|^ *permissions: *\S+.*$", text, re.M)
    if [w.strip() for w in writes] != ["issues: write"]:
        yield path, "site", "its token may write issues in one job and nothing else"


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


# What XCTest offers for touching the app, finding by place and starting it. A test may not even name these: `x.tap` kept
# in a constant is a tap as well. The finger library wraps each one.
TOUCHES = ("doubleTap", "twoFingerTap", "press", "swipeUp", "swipeDown", "swipeLeft", "swipeRight", "typeText", "typeKey", "pinch",
           "rotate", "adjust", "scroll", "hover", "click", "rightClick", "doubleClick", "clickAndDrag", "coordinate", "withOffset",
           "performAccessibilityAudit", "resetAuthorizationStatus")
STARTS = ("launch", "launchArguments", "launchEnvironment", "open")
RAW_TOUCH = {
    r"\bXCUIApplication\s*\(\s*\)|\bXCUIApplication\s*\.\s*init|\.\s*(" + "|".join(STARTS) + r")\b": "start the app with launch(), which keeps it off the live site",
    r"\.\s*tap\b|\.\s*(" + "|".join(TOUCHES) + r")\b|\bXCUICoordinate\b": "act through the finger library: tap, bring, drag, flick, type",
    r"\btap\s*\(\s*at\s*:|\bCGPoint\s*\(\s*(x\s*:\s*)?[\d.]+\s*,|\bCGPoint\s*\([^()]*,\s*(y\s*:\s*)?[\d.]+\s*\)|\bCGVector\b|\bCGRect\s*\((?=[^()]*\d)": "find the thing and tap it: a place on the screen moves with the device",
    r"\bapp\s*\.\s*(buttons|links|images|cells|staticTexts|otherElements)\s*\.\s*firstMatch\b": "the first of many is a position: name the thing",
    r"\bapp\s*\.\s*terminate\b|\bXCUIApplication\s*\([^()]*\)\s*\.\s*activate\b": "the app starts by launch() or quitAndComeBack() alone: started another way it can ask the live site",
    r"\bXCTAssert\w*\s*\(\s*(true|false|\d+)\s*[,)]": "a check of something that is always so",
    r"\bif\b[^{}\n]*\{\s*return\s*\}|\bguard\s+(?!let\b|bringFirst\b)[^{}\n]*\{\s*return\s*\}": "a way out of the test that says nothing: fail with a reason, or skip with one",
    r"boundBy|\ballElementsBoundBy\w+": "find things by name, never by their position in a list",
    r"\b(buttons|staticTexts|images|links|cells|textFields|scrollViews|otherElements|webViews|tables|switches|descendants\s*\([^()]*\)|children\s*\([^()]*\)|matching\s*\([^\n]*?\)|containing\s*\([^\n]*?\))\s*\[\s*\d+\s*\]": "find things by name, never by their position in a list",
    r"\bin\s*\(?\s*(\d+\s*\.\.[.<]|stride\b|Array\s*\(\s*\d|repeatElement\b)|\.\.[.<]\s*\w+\s*\)?\s*\.\s*forEach\b|\bstride\s*\(|\brepeatElement\s*\(|\bwhile\s+\w+\s*[<>]=?\s*\d|\brepeat\s*\{": "no loop with a set number of swipes: bring() scrolls until the thing is there",
    r"\bXCTExpectFailure\b|\bcontinueAfterFailure\b": "a test that expects its own failure cannot fail",
    r"\bXCUIDevice\b": "use turn() and quitAndComeBack()",
    r"\bNSSelectorFromString\b|\.\s*perform\s*\(": "nothing is called by the text of its name",
}
RAW_IN_LIBRARY = {
    r"element\s*\(\s*boundBy\s*:": "find things by name, never by their position in a list",
    r"withNormalizedOffset\s*:(?!\s*\.zero)": "a point is counted from the thing itself, never as a share of the screen",
    r"\bin\s+\d+\s*\.\.[.<]\s*\d+": "no loop with a set number of swipes",
    r"\bfunc\s+test\w*\s*\(\s*\)": "the library holds no test: tests go in " + NEW_SCREEN_TESTS + "/",
}
# What makes a test able to fail. One that names none of these proves nothing.
MEASURES = r"\bXCTAssert\w*\s*\(|\bXCTUnwrap\s*\(|\b(pageShown|articleShown|appears|goes|until|standsWhereItStood|check)\s*\("


def swift_code(text, keep_strings=False):
    """Swift text with its comments blanked, and the insides of its strings unless they are to be kept, each line where it was."""
    out, i, n = [], 0, len(text)
    while i < n:
        two, three = text[i:i + 2], text[i:i + 3]
        if two == "//":
            j = text.find("\n", i)
            j = n if j < 0 else j
        elif two == "/*":
            j = text.find("*/", i)
            j = n if j < 0 else j + 2
        elif three == '"""':
            j = text.find('"""', i + 3)
            j = n if j < 0 else j + 3
        elif text[i] == '"':
            j, deep = i + 1, 0
            while j < n and (text[j] != '"' or deep) and text[j] != "\n":
                if text[j] == "\\" and text[j + 1:j + 2] == "(":
                    deep += 1
                    j += 2
                    continue
                if text[j] == "\\":
                    j += 1
                elif deep:
                    deep += {"(": 1, ")": -1}.get(text[j], 0)
                j += 1
            j += 1
        else:
            out.append(text[i])
            i += 1
            continue
        if keep_strings and text[i] == '"':
            out.append(text[i:j])
        else:
            out.append('""' + re.sub(r"[^\n]", "", text[i:j]) if text[i] == '"' else re.sub(r"[^\n]", " ", text[i:j]))
        i = j
    return "".join(out)


def swift_functions(code):
    """[(name, first line, body)] of the functions in blanked Swift text."""
    out = []
    for m in re.finditer(r"\bfunc\s+(\w+)", code):
        at = code.find("(", m.end())
        depth, i = 0, at
        while 0 <= i < len(code):                                  # over the parameters, which may hold closures
            depth += {"(": 1, ")": -1}.get(code[i], 0)
            i += 1
            if depth == 0:
                break
        i = code.find("{", i)
        start, depth = i, 0
        while 0 <= i < len(code):
            depth += {"{": 1, "}": -1}.get(code[i], 0)
            i += 1
            if depth == 0:
                break
        out.append((m[1], code.count("\n", 0, m.start()) + 1, code[start:i] if start >= 0 else ""))
    return out


def finger_library(root):
    for folder, rules in ((NEW_SCREEN_TESTS, RAW_TOUCH), (FINGER, RAW_IN_LIBRARY)):
        for path in files_under(root, folder):
            if not path.endswith(".swift"):
                continue
            code = swift_code(read(root, path))
            for pattern, what in rules.items():
                for m in re.finditer(pattern, code):
                    yield path, f"line {code.count(chr(10), 0, m.start()) + 1}", what
            if folder != NEW_SCREEN_TESTS:
                continue
            for m in re.finditer(r"\bclass\s+(\w+)\s*:\s*XCTestCase\b", code):
                yield path, m[1], "a screen test is built on FingerCase"
            for name, line, body in swift_functions(code):
                if not name.startswith("test"):
                    continue
                if not re.search(MEASURES, body):
                    yield path, name, "it checks nothing, so it cannot fail"
                # Another app may be brought back to the front, after this one was started by launch() and not before.
                started, back = re.search(r"\blaunch\s*\(", body), re.search(r"\.\s*activate\b", body)
                if not started or (back and back.start() < started.start()):
                    yield path, name, "start the app with launch(), which keeps it off the live site"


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
            rows, limits = runner.load_required(root, level)
            faults = runner.required_faults(reg, rows, limits, level)
        except (OSError, ValueError, KeyError, TypeError, runner.Bad) as e:
            faults = [str(e)]
        for f in faults:
            yield "Tests/REGISTER.json", level, f


RULES = {"continue-on-error": continue_on_error, "hosted-mac": hosted_mac, "quick-workflow": quick_workflow,
         "plain-runs": plain_runs, "gate-workflow": gate_workflow, "owners-mac": owners_mac,
         "finger-library": finger_library, "required-rows": required_rows, "register": register,
         "site-tests": site_tests, "site-workflow": site_workflow,
         "unit-rows": unit_rows, "old-screen-tests": old_screen_tests,
         "skip-reason": skip_reason, "long-dash": long_dash, "home-folder": home_folder, "no-network": no_network,
         "install-scripts": install_scripts}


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
