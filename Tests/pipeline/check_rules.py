#!/usr/bin/env python3
"""Reads the workflows and the test sources and stops what the testing system does not allow.

  python3 Tests/pipeline/check_rules.py [--root FOLDER]
  python3 Tests/pipeline/check_rules.py --write-old-list     remakes old-screen-tests.txt from UITests/

The rules, by the name each FAIL line starts with:
  continue-on-error           no job or step of a workflow may fail without failing its run
  screen-tests-on-hosted-mac  no workflow runs the app's screen tests on a Mac of GitHub's
  quick-runs-every-kind       quick.yml runs each kind of row, joins the summaries, and never passes over missing Swift
  register                    every test has a row in Tests/REGISTER.json and every row has its test
  unit-rows                   every class of unit tests is in exactly one unit row
  old-screen-tests            no new test class joins the old ones in UITests/: new ones go in UITests/Behaviours/
  skip-reason                 a skip in the new test folders gives its reason
  long-dash                   the long dash stands in no file of the testing system
  home-folder                 no path of a person's home folder stands in a file under Tests/

Breaks that are known are in known-exceptions.json, each with its reason and date. They are printed on every run.
Python 3 standard library only.
"""
import argparse
import json
import os
import re
import sys

WORKFLOWS = ".github/workflows"
OLD_WORKFLOWS = {"ci.yml", "testflight-api.yml", "testflight.yml", "asc-status.yml"}   # here before the testing system
OLD_LIST = "Tests/pipeline/old-screen-tests.txt"
EXCEPTIONS = "Tests/pipeline/known-exceptions.json"
NEW_SCREEN_TESTS = "UITests/Behaviours"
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
                yield path, named(lines, i), f"line {i + 1}: this may fail and its run stays green"


def jobs(text):
    """Each job of a workflow: (its key, its text)."""
    key, block, inside, out = None, [], False, []
    for line in bare(text):
        if re.match(r"\S", line):
            inside = line.startswith("jobs:")
            continue
        m = re.match(r"  ([\w-]+):\s*$", line) if inside else None
        if m:
            if key:
                out.append((key, "\n".join(block)))
            key, block = m[1], []
        elif inside:
            block.append(line)
    if key:
        out.append((key, "\n".join(block)))
    return out


def hosted_mac(root):
    label = r"\b(macos-(?:latest|\d+)[\w.-]*|xcode-\d+[\w.-]*)\b"
    for path in workflows(root):
        for key, text in jobs(read(root, path)):
            m = re.search(r"^ {4}runs-on:(.*(?:\n {5,}.*)*)", text, re.M)
            where = m[1] if m else ""
            if "${{" in where:                      # the label comes from the matrix or an input: look at the whole job
                where = text
            if "self-hosted" in where or not re.search(label, where):
                continue
            screen = "ArtificialMindsUITests" in text or re.search(r"tools/test\.py +(gate|full)\b", text) or \
                ("simctl" in text and re.search(r"xcodebuild\b[^\n]*(?:\\\n[^\n]*)*\btest(?:-without-building)?\b", text))
            if screen:
                yield path, key, "it runs the app's screen tests on a GitHub Mac; they belong on the owner's Mac"


def quick_runs_every_kind(root):
    path = WORKFLOWS + "/quick.yml"
    if not os.path.exists(os.path.join(root, path)):
        yield path, "quick", "the workflow of the quick check is gone"
        return
    text = "\n".join(bare(read(root, path)))
    for kind in ("unit", "check", "pages"):
        if not re.search(rf"tools/test\.py quick --kind {kind}\b", text):
            yield path, "quick", f"no job runs the rows of kind {kind}"
    if not re.search(r"tools/test\.py quick --combine\b", text):
        yield path, "quick", "no job joins the summaries, so a job that ran nothing would go unseen"
    for other in workflows(root):
        if "--allow-missing-toolchain" in "\n".join(bare(read(root, other))):
            yield other, "workflow", "--allow-missing-toolchain is for a developer's machine alone"


# ---------------------------------------------------------------- the register and the tree

def swift_tests(root, paths):
    """The test classes in Swift files: {class: (file, [test names])}. A class counts when it inherits a test class."""
    classes, parent, tests = {}, {}, {}
    for path in paths:
        current = None
        for line in read(root, path).splitlines():
            m = re.match(r"(?:@\w+ +|final +|open +|public +)*(class|extension) +(\w+)(?: *: *(\w+))?", line)
            if m:
                current = m[2]
                if m[1] == "class":
                    parent[current], classes[current] = m[3], path
            m = re.match(r" +(?:@\w+ +|final +)*func +(test\w*) *\( *\)", line)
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

    # Every script under Tests/, and every check in tools/, is a row's test or a helper with a reason.
    scripts = [p for p in files_under(root, "Tests") if p.endswith(CODE)]
    scripts += [p for p in files_under(root, "tools") if re.fullmatch(r"tools/(check|test)-[\w-]+\.(py|js|mjs|cjs)", p)]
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
    paths = [p for p in files_under(root, "UITests") if p.endswith(".swift") and not p.startswith(NEW_SCREEN_TESTS + "/")]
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
            "# The rule checker fails on a class that is not here. Make the list again when a class goes, never to add one."]
    with open(os.path.join(root, OLD_LIST), "w", encoding="utf-8") as f:
        f.write("\n".join(head + sorted(found)) + "\n")
    print(f"{OLD_LIST}: {len(found)} classes")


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
    paths = [p for f in ("Tests", NEW_SCREEN_TESTS) for p in files_under(root, f) if p.endswith(".swift")]
    for path in paths:
        text = read(root, path)
        for m in re.finditer(r"\bXCTSkip(If|Unless)?\s*\(", text):
            args = arguments(text, m.end() - 1)
            reason = args[0 if not m[1] else 1:]
            if not reason or not reason[0].strip('" '):
                yield path, "line " + str(text.count("\n", 0, m.start()) + 1), "a skip that gives no reason"


def testing_files(root):
    out = files_under(root, "Tests") + ["tools/test.py"]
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
    yield from find_in(root, files_under(root, "Tests"), "/" + r"Users/|/" + r"home/(?!runner\b)\w", "a path of a home folder")


RULES = {"continue-on-error": continue_on_error, "screen-tests-on-hosted-mac": hosted_mac,
         "quick-runs-every-kind": quick_runs_every_kind, "register": register,
         "unit-rows": unit_rows, "old-screen-tests": old_screen_tests,
         "skip-reason": skip_reason, "long-dash": long_dash, "home-folder": home_folder}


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
        for path, where, what in find(root):
            line = f"{rule} {path} ({where}): {what}"
            # One exception covers one break: a second one in the same place is new.
            i = next((i for i, e in enumerate(known) if i not in used and
                      (e.get("rule"), e.get("file"), e.get("where")) == (rule, path, where)), None)
            if i is None:
                breaks.append(line)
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
