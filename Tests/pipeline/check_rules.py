#!/usr/bin/env python3
"""Reads the tree, the workflows and the screen tests, and stops what the testing system does not allow.

  python3 Tests/pipeline/check_rules.py [--root FOLDER]

The rules, by the name each FAIL line starts with:
  tree                every test hangs under one behaviour, one test for each level, the gate is GATE.txt (Tests/tree/tree.py)
  planted-faults      every planted fault still fits the code, and the gate's tests and the quick checks have one
  owners-mac          a job on the owner's Mac keeps the rules of that Mac: no pull_request, no word of its paths
  hosted-mac          no workflow uses a Mac of GitHub's, but for the uploads to Apple
  continue-on-error   no job or step of a workflow may fail without failing its run
  finger-library      a screen test stands in UITests/Behaviours/, acts through UITests/Finger/ alone, starts the app cut off,
                      and measures something
  no-network          no test asks an outside host for anything
  home-folder         no path of a person's home folder stands in a file of the testing system
  documents           every file, check and planted fault that the guides name is still there, and CLAUDE.md only leads to AGENTS.md

They fail a run on ready/... and on main. On other branches the quick check prints what they say and goes on.
Python 3 standard library only.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(HERE, "Tests", "tree"))
import tree

WORKFLOWS = ".github/workflows"
UPLOADS = ("testflight-api.yml", "testflight.yml")           # Apple takes a build from Xcode alone, on a clean Mac of GitHub's
SCREEN_TESTS, FINGER = "UITests/Behaviours", "UITests/Finger"
CODE = (".py", ".js", ".mjs", ".cjs", ".swift", ".sh", ".html")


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


# ---------------------------------------------------------------- the tree and the planted faults

def the_tree(root):
    try:
        for line in tree.faults(root):
            yield "Tests/tree", *line.split(": ", 1)
    except tree.Bad as e:
        yield "Tests/tree", "reading", str(e)


def planted_faults(root):
    spec = importlib.util.spec_from_file_location("plant", os.path.join(HERE, "tools", "plant.py"))
    plant = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(plant)
    try:
        for line in plant.faults(root):
            yield "Tests/plants/plants.py", *line.split(": ", 1)
    except tree.Bad as e:
        yield "Tests/plants/plants.py", "reading", str(e)


# ---------------------------------------------------------------- workflows

def bare(text):
    """The lines of a workflow without comment lines and without comments at the end of a line."""
    return [re.sub(r"(^|\s)#.*$", "", line).rstrip() for line in text.splitlines()]


def continue_on_error(root):
    for path in workflows(root):
        for i, line in enumerate(bare(read(root, path)), 1):
            m = re.search(r"[\"']?continue-on-error[\"']?\s*:\s*(.*)$", line)
            if m and m[1].strip().lower() != "false":
                yield path, f"line {i}", "this may fail and its run stays green"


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
    for path in workflows(root):
        if os.path.basename(path) not in UPLOADS:
            yield from find_in(root, [path], r"(?i)^[^#]*(?<![\w-])(macos|xcode)-(latest|\d)", "a job on a GitHub Mac: screen tests belong on the owner's Mac")


FILTER = "} | python3 -u Tests/gate/scrub.py"
OWNERS_MAC = {
    r"actions/checkout": "actions/checkout prints the Mac's folders: fetch quietly",
    r"\bsudo\b|\bbrew\b": "nothing is installed on the owner's Mac",
    r"shutdown all|erase all|\bkillall\b": "it touches simulators that are not its own",
    r"\bscreencapture\b": "no picture of the owner's desktop",
    r"\bhostname\b|\bwhoami\b|\bprintenv\b|^\s*(run: )?(env|id|pwd)\s*$": "it prints a name or a path of the Mac",
}


def run_steps(text):
    """The lines of each script in a job's text."""
    lines = text.splitlines()
    for i, line in enumerate(lines):
        m = re.match(r"(\s*(?:- +)?)run: *(.*)", line)
        if m and m[2].strip() not in ("|", ">", "|-", ">-", "|+"):
            yield i, [m[2].strip()]
        elif m:
            script = []
            for x in lines[i + 1:]:
                if len(x) - len(x.lstrip()) <= len(m[1]):
                    break
                script.append(x.strip())
            yield i, script


def owners_mac(root):
    """The rules of the owner's Mac, which runs jobs of a public repository and writes public logs."""
    for path in workflows(root):
        parts = jobs(read(root, path))
        for key, text in parts:
            if key and "/mac.yml" in text and re.search(r"\bpull_request\w*\b", parts[0][1]):
                yield path, key, "pull_request would let a stranger's code run on the owner's Mac"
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
            for number, (at, lines) in enumerate(run_steps(text)):
                name = next((x.split("name:")[1].strip() for x in reversed(text.splitlines()[:at]) if "name:" in x), "no name")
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


# ---------------------------------------------------------------- the screen tests

# What XCTest offers for touching the app, for finding a thing by its place and for starting the app. A test does not even
# name these: `x.tap` kept in a constant is a tap as well. The finger library wraps each one.
TOUCHES = "tap|doubleTap|twoFingerTap|press|swipe(Up|Down|Left|Right)|type(Text|Key)|pinch|rotate|adjust|scroll|hover|click|rightClick|doubleClick|clickAndDrag|coordinate|withOffset"
RAW = {
    r"\bXCUIApplication\s*(\(\s*\)|\.\s*init)|\.\s*(launch|launchArguments|launchEnvironment|open)\b|\bapp\s*\.\s*terminate\b|\bXCUIApplication\s*\([^()]*\)\s*\.\s*activate\b": "start the app with launch() or quitAndComeBack(), which keep it off the live site",
    r"\.\s*(" + TOUCHES + r")\b|\bXCUI(Coordinate|Device)\b": "act through the finger library: tap, bring, drag, flick, type, turn",
    r"\btap\s*\(\s*at\s*:|\bCG(Point|Vector|Rect)\s*\((?=[^()]*[(:,]\s*[\d.]+\s*[,)])|\bCGPoint\s*\(\s*[\d.]": "find the thing and tap it: a place on the screen moves with the device",
    r"boundBy|\ballElementsBoundBy\w+|\b(buttons|staticTexts|images|links|cells|textFields|otherElements)\s*\[\s*\d+\s*\]": "find things by name, never by their position in a list",
    r"\bXCTExpectFailure\b|\bcontinueAfterFailure\b": "a test that expects its own failure cannot fail",
    r"(?m)^(?!.*\bguard\s+!?isPad\s+else\b).*\{\s*return\s+say\s*\(": "a way out of the test that only says something, and nobody is told that the claims after it went unread",
    r"\bif\b[^{}\n]*\{\s*return\s*\}|\bguard\s+(?!let\b|bringFirst\b)[^{}\n]*\{\s*return\s*\}": "a way out of the test that says nothing: fail with a reason, or skip with one",
}
# What makes a test able to fail. 48 of the old suite's 346 tests named none of these.
MEASURES = r"\bXCTAssert\w*\s*\(|\bXCTUnwrap\s*\(|\b(pageShown|articleShown|appears|goes|until|standsWhereItStood|check)\s*\("


def swift_code(text):
    """Swift text with its comments and the insides of its strings blanked, each line where it was."""
    pattern = r'//[^\n]*|/\*.*?\*/|"""' + r'.*?"""|"(?:\\\((?:[^()\n]|\([^()\n]*\))*\)|\\.|[^"\\\n])*"'
    return re.sub(pattern, lambda m: '""' * (m[0][0] == '"') + "\n" * m[0].count("\n"), text, flags=re.S)


def finger_library(root):
    # The build takes every Swift file under UITests/, so a class in another folder would run, and no rule below would read it.
    for path in [p for p in files_under(root, "UITests") if p.endswith((".swift", ".m", ".mm")) and not p.startswith((SCREEN_TESTS + "/", FINGER + "/"))]:
        yield path, "its folder", "a screen test stands in UITests/Behaviours/, and what they share in UITests/Finger/"
    for path in [p for p in files_under(root, FINGER) if p.endswith((".swift", ".m", ".mm"))]:
        for m in re.finditer(r"\bfunc\s+(test\w*)\s*\(\s*\)|^\s*-\s*\(void\)\s*(test\w*)\s*[{;]?", swift_code(read(root, path)), re.M):
            yield path, m[1] or m[2], "a test in the finger library, where no rule reads it: UITests/Behaviours/"
    for path in [p for p in files_under(root, SCREEN_TESTS) if p.endswith(".swift")]:
        code = swift_code(read(root, path))
        for pattern, what in RAW.items():
            for m in re.finditer(pattern, code):
                yield path, f"line {code.count(chr(10), 0, m.start()) + 1}", what
        for m in re.finditer(r"\bclass\s+(\w+)\s*:\s*XCTestCase\b", code):
            yield path, m[1], "a screen test is built on FingerCase"
        for part in re.split(r"\n(?=(?:    |\t)?(?:@\w+ |private |final )*func )", code)[1:]:
            name = re.search(r"func (\w+)", part)[1]
            if name.startswith("test") and not re.search(MEASURES, part):
                yield path, name, "it checks nothing, so it cannot fail"
            started, back = re.search(r"\blaunch\s*\(", part), re.search(r"\.\s*activate\b", part)
            if name.startswith("test") and (not started or (back and back.start() < started.start())):
                yield path, name, "start the app with launch(), which keeps it off the live site"


# ---------------------------------------------------------------- what stands in the files

def find_in(root, paths, pattern, what):
    for path in paths:
        for i, line in enumerate(read(root, path).splitlines(), 1):
            if re.search(pattern, line):
                yield path, f"line {i}", what


def home_folder(root):
    paths = ["tools/test.py", "tools/ready.py", "tools/plant.py"] + [p for f in ("Tests", SCREEN_TESTS, FINGER) for p in files_under(root, f) if p.endswith((*CODE, ".md", ".json", ".txt"))]
    yield from find_in(root, [*paths, *workflows(root)], r"(?<![\w.])/(Users|home)/(?!runner\b)\w", "a path of a home folder")


GUIDES = ("AGENTS.md", "Tests/README.md", "Tests/STEWARD.md", "Tests/site/README.md")
ELSEWHERE = {"deleted.txt", "DELETED.txt", ".github/workflows/test.yml", "stats/data.json"}         # made by hand, or in the website's repository


def documents(root):
    there = ["/" + p for p in files_under(root, ".") if not p.startswith(".git/")]
    known = " ".join(read(root, p) for p in files_under(root, "Tests") if p.endswith((".json", "plants.py")))
    for path in GUIDES:
        for i, line in enumerate(read(root, path).splitlines(), 1):
            for name in set(re.findall(r"(?<![\w./<>$-])\.?\w[\w./-]*\.(?:py|mjs|js|json|md|txt|yml|sh|swift)\b", line)) - ELSEWHERE:
                if not any(p.endswith("/" + name) for p in there):
                    yield path, f"line {i}", f"it names {name}, and no such file is here"
            for name in " ".join(m[m.lastindex] for m in re.finditer(r"--only ((?:\w[\w@-]*(?: (?=\w))?)+)|test\.py plant (\w[\w-]*)|only=\"([\w@ -]+)\"", line)).split():
                if not re.search(rf"[\"']{re.escape(name.split('@')[0])}[\"']", known):
                    yield path, f"line {i}", f"it names {name}, and no behaviour, check or planted fault is called so"
    if read(root, "CLAUDE.md").strip() != "@AGENTS.md":
        yield "CLAUDE.md", "all of it", "it holds the one line @AGENTS.md, so that every agent reads the same page"


def no_network(root):
    # Built in parts: this file and the runner's tests name what they look for. The page checks answer for the site's
    # address from the bundle, so an address alone is no break, and a call is.
    call = "|".join((r"\burllib\.request", r"\bhttp\.client", r"\bimport (?:requests|socket)\b", r"\bURL" + "Session",
                     r"(?<![.\w])fet" + r"ch\(\s*['\"`]http", r"\bcu" + r"rl\b.*http", r"\bwg" + r"et\s"))
    paths = [p for p in files_under(root, "Tests") + files_under(root, "UITests") if p.endswith((*CODE, ".m", ".mm"))]
    yield from find_in(root, paths, call, "a test that could call an outside host")


RULES = {"tree": the_tree, "planted-faults": planted_faults, "owners-mac": owners_mac, "hosted-mac": hosted_mac,
         "continue-on-error": continue_on_error, "finger-library": finger_library, "no-network": no_network, "home-folder": home_folder,
         "documents": documents}


def check(root):
    return [f"{rule} {path} ({where}): {what}" for rule, find in RULES.items() for path, where, what in find(root)]


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--root", default=HERE)
    breaks = check(ap.parse_args(argv).root)
    for line in breaks:
        print("FAIL " + line)
    print(f"{len(RULES)} rules read, {len(breaks)} new break(s)")
    return 1 if breaks else 0


if __name__ == "__main__":
    sys.exit(main())
