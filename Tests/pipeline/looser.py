"""What a branch made looser in the tests, against main. tools/ready.py prints it and a second agent signs it.

looser(old, new) compares two trees and returns lines, each one thing that lets more through than before: a test, a check
or a row that is gone, a limit that was raised, a fault that was listed as known, a new way out of a test, a check that now
stands behind a condition. It cannot tell an honest change from a dishonest one, and does not try: it makes both visible. A
row, a list or a limit that only gets stricter is not listed. Neither is a new check that is one whole line and nothing
else. Every other line that changed inside an existing test is listed, the text of a page script in it too.

It compares text, and somebody has to read it. What it cannot see:
  - whether a changed line is right, and whether a new test or a new file measures what its name says
  - a plain new check whose own argument does something: XCTAssertTrue(goBack()) looks like any other check
  - a change of the app's code, or of a file the tests read (AMCore/Tests/AMCoreTests/Fixtures, a bundled page), that alters what
    a test meets
  - what a new version of a package does: package-lock.json is listed as changed, the package's own code is not here to compare
  - whether a condition, a loop or a closure that stands around a check ever lets it run
A tree is anything with paths() and read(path), where read gives None for a file that is not there.
"""
import collections
import datetime
import difflib
import json
import os
import re
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import check_rules

SWIFT = ("UITests/", "AMCore/Tests/")
# The programs and lists that judge everything else. A change here is listed whatever it is: read it.
JUDGES = re.compile(r"^(\.github/workflows/(?!testflight|asc-status).*|tools/(test|ready|plant)\.py|Tests/pipeline/(?!test_).*\.py|Tests/gate/.*"
                    r"|Tests/(pages|link|words)/(?!known-faults\.json$|words\.json$).*|tools/(check-pages|check-privacy|sync-index-words)\.py|tools/page-hooks\.json"
                    r"|Tests/site/(?!known-faults\.json$|waiting\.json$|truth\.json$|outcomes/[^/]*\.json$|README\.md$).*"
                    r"|Testing/isolated/.*|UITests/Finger/.*|Tests/plants/.*|Tests/pipeline/accepted-losses\.json"
                    # What an install runs or brings, and what decides which files are compiled into the tests.
                    r"|(.*/)?(package|package-lock|npm-shrinkwrap)\.json|(.*/)?\.npmrc|Tests/.*\.sh|project\.yml|AMCore/Package\.swift"
                    # What tells Xcode which tests to run, and how.
                    r"|.*\.(xctestplan|xcscheme|xctestrun|xcconfig)|.*\.xcodeproj/.*"
                    # What stands beside the Swift tests in another language, or is no code: nothing below can read it.
                    r"|UITests/(?!.*\.swift$).*|AMCore/Tests/(?!.*\.swift$|AMCoreTests/Fixtures/).*)$")
ASSIGNS = re.compile(r"^(?!(?:if|guard|for|while|return|switch|case|else)\b)(?:(?:let|var) +)?\(?(\w[\w.]*)[^=<>!\"(]*[-+*]?(?<![=<>!])=(?!=)")
# What gets between a test and its result with no line of the test changed: it watches XCTest, or changes what a call does.
WATCHES = re.compile(r"\bXCTestObserv\w*|\b(?:add|remove)TestObserver\b|\bmethod_(?:setImplementation|exchangeImplementations)\b"
                     r"|\bclass_(?:replaceMethod|addMethod)\b|\bimp_implementationWithBlock\b|\bobject_setClass\b|@_dynamicReplacement|@_silgen_name|@_cdecl|\bdlsym\b"
                     r"|\boverride\s+(?:class|static)\s+(?:var|func)\s+\w+|\bNSClassFromString\b|\b_?exit\s*\(|\babort\s*\(|\bsignal\s*\(")
ACCEPTED = "Tests/pipeline/accepted-losses.json"
SCRIPT_TESTS = re.compile(r"^(Tests/pipeline/test_\w+\.py|tools/test-[\w-]+\.js)$")
CHECKS = check_rules.MEASURES + r"|\bXCTFail\s*\(|\b(bring|bringFirst|paste|typeWords)\s*\("
# A new line that is one of these calls and nothing else can only make a test stricter. `bring` and `typeWords` act, so they are not here.
PLAIN = re.compile(r"(?:try )?(?:await )?(?:" + check_rules.MEASURES + r"|\bXCTFail\s*\()")
LIMITS = r"\b(accuracy|within|timeout|most|least|seconds|tolerance|limit|times|patience\w*)\b"
WAYS_OUT = {r"\bXCTSkip\w*": "a skip", r"\bXCTExpectFailure\b": "an expected failure", r"\bcontinueAfterFailure\b": "continueAfterFailure",
            r"\breturn\b(?!\s*XCTFail)": "a return", r"\bisPad\b|\buserInterfaceIdiom\b": "a branch by device", r"^\s*#if\b": "an #if",
            r"\bcatch\b|\btry\?": "a swallowed error", r"\b(break|continue)\b": "a way out of a loop"}


class GitTree:
    def __init__(self, repo, revision):
        self.repo, self.revision, self.marks = repo, revision, None

    def paths(self):
        """{path: git's mark of its contents}"""
        if self.marks is None:
            out = subprocess.run(["git", "ls-tree", "-r", self.revision], cwd=self.repo, capture_output=True, text=True, check=True)
            self.marks = {line.split("\t", 1)[1]: line.split()[2] for line in out.stdout.splitlines()}
        return self.marks

    def read(self, path):
        p = subprocess.run(["git", "show", f"{self.revision}:{path}"], cwd=self.repo, capture_output=True)
        return p.stdout.decode("utf-8", "replace") if p.returncode == 0 else None


class FolderTree:
    def __init__(self, root):
        self.root = root

    def paths(self):
        return check_rules.files_under(self.root, ".") if self.root else []

    def read(self, path):
        try:
            with open(os.path.join(self.root, path), encoding="utf-8", errors="replace") as f:
                return f.read()
        except OSError:
            return None


def looser(old, new):
    """The list. Two trees of git tell by their marks which files are the same, and mostly only the others are read."""
    whole = [p for p in old.paths() if is_swift_test(os.path.normpath(p))]       # also those that are the same on both sides
    if isinstance(old, GitTree) and isinstance(new, GitTree):
        same = {p for p, mark in old.paths().items() if new.paths().get(p) == mark}
        old.marks, new.marks = ({p: m for p, m in t.paths().items() if p not in same} for t in (old, new))
    out, had, has = [], {os.path.normpath(p) for p in old.paths()}, {os.path.normpath(p) for p in new.paths()}
    out += registers(old, new)
    out += lists(old, new)
    out += swift(old, new, had, has)
    out += stand_ins(old, new, had, has, whole)
    out += watchers(old, new, has)
    for path in sorted(p for p in had | has if SCRIPT_TESTS.match(p)):
        out += script_tests(path, old.read(path), new.read(path))
    for path in sorted(p for p in had | has if JUDGES.match(p)):
        a, b = old.read(path), new.read(path)
        if a != b:
            what = "is gone" if b is None else "is new" if a is None else "changed, " + size_of_change(a, b)
            out.append(f"the judge: {path} {what}: read it" + (f". {lost(new, path)}" if b is None else ""))
    return out


def lost(tree, path):
    """What goes with a judge that is gone, in the words of accepted-losses.json. Its author wrote them: compare."""
    row = next((r for r in data(tree, ACCEPTED, {}).get("losses", []) if r.get("gone") == path), None)
    if row is None:
        return f"{ACCEPTED} does not say what is lost with it"
    return f"LOST WITH IT, until {row.get('until')}: {' '.join(row.get('lost') or ['nothing is written down'])}"


def size_of_change(a, b):
    lines = [x for x in difflib.unified_diff(a.splitlines(), b.splitlines(), lineterm="", n=0) if not x.startswith(("+++", "---", "@@"))]
    return f"{sum(x[0] == '-' for x in lines)} line(s) out, {sum(x[0] == '+' for x in lines)} in"


def data(tree, path, empty):
    text = tree.read(path)
    if text is None:
        return empty
    try:
        return json.loads(text)
    except ValueError:
        return empty


def brief(value):
    text = value if isinstance(value, str) else json.dumps(value, ensure_ascii=False)
    return text if len(text) < 160 else text[:157] + "..."


def was_is(a, b):
    """Two lines side by side. Long ones that begin alike are shown from shortly before the place where they part."""
    same = len(os.path.commonprefix([a, b]))
    if b and same > 100 and max(len(a), len(b)) >= 160:
        a, b = ("..." + x[same - 40:] for x in (a, b))
    return f"It was: {brief(a)} It is: {brief(b) if b else 'gone'}"


def some(lines, most=12):
    return " | ".join(brief(x) for x in lines[:most]) + (f" | and {len(lines) - most} more: read the diff" if len(lines) > most else "")


# ---------------------------------------------------------------- the register and the lists

def registers(old, new):
    out, path = [], "Tests/REGISTER.json"
    a, b = data(old, path, {}), data(new, path, {})
    if a and not b:
        return [f"{path}: gone, or it cannot be read"]
    for level, was in a.get("levels", {}).items():
        now = b.get("levels", {}).get(level, {})
        for key in ("budget_seconds", "flaky_limit"):
            if was.get(key) is not None and (now.get(key) is None or now[key] > was[key]):
                out.append(f"{path}: {key} of {level} raised from {was[key]} to {now.get(key)}")
        if was.get("budget_for") != now.get("budget_for"):
            out.append(f"{path}: the budget of {level} counts for {now.get('budget_for')}, it was {was.get('budget_for')}")
    rows = {r.get("id"): r for r in b.get("rows", [])}
    for was in a.get("rows", []):
        id, now = was["id"], rows.get(was["id"])
        if now is None:
            out.append(f"{path}: the row {id} is gone ({was['name']})")
            continue
        for key in ("levels", "devices", "tests"):
            lost = [x for x in was.get(key, []) if x not in now.get(key, [])]
            if lost:
                out.append(f"{path}: {id} lost {key} {', '.join(lost)}")
        for key in ("expect_tests", "at_least"):
            if was.get(key, 1) > now.get(key, 1):
                out.append(f"{path}: {key} of {id} lowered from {was.get(key, 1)} to {now.get(key, 1)}")
        if (now.get("limit_seconds") or 120) > (was.get("limit_seconds") or 120):
            out.append(f"{path}: limit_seconds of {id} raised from {was.get('limit_seconds', 120)} to {now['limit_seconds']}")
        for key in ("must_print", "run", "classes", "classes_not", "kind", "cwd"):
            if was.get(key) != now.get(key):
                out.append(f"{path}: {key} of {id} changed from {brief(was.get(key))} to {brief(now.get(key))}")
    for id, now in rows.items():
        was = next((r for r in a.get("rows", []) if r["id"] == id), {})
        for key in ("allowed_skips", "not_on_linux"):
            for test, why in (now.get(key) or {}).items():
                if test not in (was.get(key) or {}):
                    out.append(f"{path}: {id} may pass over {test} ({key}): {why}")
    for helper, why in b.get("helpers", {}).items():
        if any(helper in r.get("tests", []) for r in a.get("rows", [])):
            out.append(f"{path}: {helper} was a test and is called a helper now: {why}")
    for level in ("quick", "gate", "full"):
        path = f"Tests/pipeline/required-{level}.json"
        a, b = data(old, path, {}), data(new, path, {})
        for id, least in a.get("rows", {}).items():
            now = b.get("rows", {}).get(id)
            if now is None:
                out.append(f"{path}: {id} is no longer required")
            elif now < least:
                out.append(f"{path}: {id} must show {now}, it was {least}")
        for key in ("budget_seconds", "flaky_limit"):
            if a.get(key) is not None and (b.get(key) is None or b[key] > a[key]):
                out.append(f"{path}: {key} raised from {a[key]} to {b.get(key)}")
        if a.get("budget_for") and a["budget_for"] != b.get("budget_for"):
            out.append(f"{path}: the budget counts for {b.get('budget_for')}, it was {a.get('budget_for')}")
    return out


def rows_added(old, new, path, key, word, same):
    """New rows of a list of things that are let through, and rows whose numbers grew. `same` names a row."""
    def rows(tree):
        d = data(tree, path, {})
        return d if isinstance(d, list) else d.get(key, [])
    out, was = [], {}
    for r in rows(old):
        was.setdefault(brief([r.get(k) for k in same]), []).append(r)
    for r in rows(new):
        before = was.get(brief([r.get(k) for k in same]), [])
        if r in before:
            before.remove(r)
            continue
        name = ", ".join(str(r[k]) for k in same if r.get(k) not in (None, ""))
        if not before:
            often = f", {r['times']} time(s)" if r.get("times") else ""
            out.append(f"{path}: {word} added: {name[:200]}{often}. Reason given: {brief(str(r.get('reason') or r.get('why') or r.get('says') or 'none'))}")
            continue
        one = before.pop(0)
        for k, v in r.items():
            if v != one.get(k) and k not in ("reason", "why", "date", "seen", "says"):
                if isinstance(v, dict) and isinstance(one.get(k), dict):           # points for each text size
                    grown = [f"{x} from {one[k].get(x, 'none')} to {n}" for x, n in v.items() if n > one[k].get(x, 0)]
                    out += [f"{path}: {name[:120]}: grew at {g}" for g in grown]
                elif not (isinstance(v, (int, float)) and isinstance(one.get(k), (int, float)) and v < one[k]):
                    out.append(f"{path}: {name[:120]}: {k} was {brief(one.get(k))}, now {brief(v)}")
    return out


def facts_of_the_site(old, new):
    """What the website's tests hold to be right: each fact and each recorded outcome that is another one now, old and new."""
    out, path = [], "Tests/site/truth.json"
    a, b = data(old, path, {}), data(new, path, {})

    def differ(x, y, name):
        if x == y:
            return
        if isinstance(x, dict) and isinstance(y, dict):
            for k in dict.fromkeys([*x, *y]):
                differ(x.get(k), y.get(k), f"{name}, {k}" if name else k)
        else:
            out.append(f"{path}: {name}: " + (f"added: {brief(y)}" if x is None else f"removed, it was: {brief(x)}" if y is None else was_is(brief_text(x), brief_text(y))))
    if a:
        differ(a, b, "")
    elif b:
        out.append(f"{path}: the list is new, with {sum(len(v) for v in b.get('facts', {}).values())} facts")
    folder = "Tests/site/outcomes/"
    for path in sorted({p for t in (old, new) for p in t.paths() if p.startswith(folder)}):
        a, b = data(old, path, {}), data(new, path, {})
        if a == b:
            continue
        if not a or not b:
            out.append(f"{path}: the recording is " + (f"new, with {len(b.get('acts', {}))} acts" if b else "gone, so nothing of that page is compared any more"))
            continue
        rows = []
        for part, was, now in [("", a.get("acts", {}), b.get("acts", {})), ("the address #", a.get("places", {}), b.get("places", {}))]:
            for k in dict.fromkeys([*was, *now]):
                x, y = was.get(k), now.get(k)
                if x == y:
                    continue
                x, y = lines_of(x), lines_of(y)
                rows.append(f"{part}{k}: " + ("new. It shows: " + brief("; ".join(y)) if not x else "gone. It showed: " + brief("; ".join(x)) if not y else
                                              f"it showed: {brief('; '.join(l for l in x if l not in y) or 'other lines')} It shows: {brief('; '.join(l for l in y if l not in x) or 'fewer lines')}"))
        out += [f"{path}: {r}" for r in rows[:40]]
        if len(rows) > 40:
            out.append(f"{path}: and {len(rows) - 40} more outcomes, all in git diff of this file")
        for walk, had in a.get("reach", {}).items():
            has = b.get("reach", {}).get(walk, {})
            if has.get("acted", 0) < had.get("acted", 0):
                out.append(f"{path}: in {walk} {had['acted']} things were used, and {has.get('acted', 0)} are now")
    return out


def brief_text(value):
    return value if isinstance(value, str) else json.dumps(value, ensure_ascii=False)


def lines_of(act):
    """The lines of a recorded outcome as the file has them. One that is like an earlier one names it and what differs."""
    if act is None:
        return []
    if isinstance(act, str):
        return [act]
    if isinstance(act, list):
        return act
    if "the same as" in act or "but" in act:
        return ([f"the same as {act['the same as']}"] if "the same as" in act else []) + act.get("but", [])
    return [x if k == "lines" else f"{k}: {x}" for k, v in act.items() for x in lines_of(v)]


def lists(old, new):
    out = facts_of_the_site(old, new)
    out += rows_added(old, new, "Tests/pages/known-faults.json", "faults", "a known fault", ("check", "page", "kind", "where", "words", "width"))
    out += rows_added(old, new, "Tests/site/known-faults.json", "faults", "a known fault of the website", ("id", "page", "key", "by", "within", "widths", "engines"))
    out += rows_added(old, new, "Tests/site/crawl/honest.json", "links", "a link whose words may differ from its place", ("words", "to", "page"))
    out += rows_added(old, new, "Tests/site/waiting.json", "waiting", "words of the website that may stay out of sight", ("page", "where", "above", "below"))
    out += rows_added(old, new, "Tests/pipeline/known-exceptions.json", "exceptions", "a known break of a rule", ("rule", "file", "where", "line"))
    out += rows_added(old, new, "Tests/pipeline/flaky-cleared.json", "cleared", "a flaky test forgiven", ("id",))
    out += rows_added(old, new, "Tests/words/words.json", "known", "a known word", ("place", "term"))
    terms = {t["id"]: t for t in data(new, "Tests/words/words.json", {}).get("terms", [])}
    for t in data(old, "Tests/words/words.json", {}).get("terms", []):
        if terms.get(t["id"], {}).get("pattern") != t["pattern"]:
            out.append(f"Tests/words/words.json: the term {t['id']} " + ("changed its pattern" if t["id"] in terms else "is no longer looked for"))
    path = "Tests/pipeline/old-screen-tests.txt"

    def classes(tree):
        return {x.strip() for x in (tree.read(path) or "").splitlines() if x.strip() and not x.startswith("#")}
    joined = sorted(classes(new) - classes(old))
    if old.read(path) is None and joined:
        out.append(f"{path}: the list is new, with {len(joined)} classes for which none of the new rules holds")
    else:
        out += [f"{path}: the class {c} joined the old tests, so none of the new rules holds for it" for c in joined]
    losses = [{r.get("gone"): r for r in data(t, ACCEPTED, {}).get("losses", [])} for t in (old, new)]
    for gone, was in losses[0].items():
        now = losses[1].get(gone)
        if now is None:
            out.append(f"{ACCEPTED}: the loss of {gone} is no longer written down. Is it made good? It was due on {was.get('until')}")
            continue
        if was.get("until") != now.get("until"):
            out.append(f"{ACCEPTED}: the day for {gone} moved from {was.get('until')} to {now.get('until')}")
        out += [f"{ACCEPTED}: {gone} no longer says: {x}" for x in was.get("lost", []) if x not in now.get("lost", [])]
    out += [f"{ACCEPTED}: a loss is accepted: {gone}, until {r.get('until')}: {some(r.get('lost') or ['nothing is written down'])}"
            for gone, r in losses[1].items() if gone not in losses[0]]
    path = "Tests/plants/plants.py"

    def plants(tree):
        return set(re.findall(r'^plant\("([\w-]+)"', tree.read(path) or "", re.M))
    out += [f"{path}: the planted fault {p} is gone" for p in sorted(plants(old) - plants(new))]
    return out


# ---------------------------------------------------------------- the tests themselves

Line = collections.namedtuple("Line", "text inside quoted")       # inside: the openings of the blocks it stands in


def functions(text):
    """({Class/name: its lines}, the lines outside all functions) of a Swift file, comments out and strings kept."""
    code, out = check_rules.swift_code(text), {}
    lines, plain = check_rules.swift_code(text, keep_strings=True).splitlines(), code.splitlines()
    free = [bool(x.strip()) for x in lines]
    places = [(m.start(), m[2]) for m in re.finditer(r"^(?:@\w+(?:\([^)]*\))?\s+|final |private |public |open )*(class|extension|struct|enum|actor|protocol)\s+(?!func\b|var\b|let\b)(\w+)", code, re.M)]
    for name, first, body in check_rules.swift_functions(code):
        at = sum(len(x) + 1 for x in plain[:first - 1])
        owner = next((c for start, c in reversed(places) if start <= at + len(plain[first - 1])), "")
        begin = code.find(body, at) if body else at
        top = code.count("\n", 0, begin)
        last = top + body.count("\n") + 1
        key, n = f"{owner}/{name}", 2
        while key in out:
            key, n = f"{owner}/{name} ({n})", n + 1
        head = [Line(x.strip(), (), False) for x in lines[first - 1:top] if x.strip()]         # a head may take several lines
        out[key] = head + blocks(lines[top:last], body.split("\n"))
        free[first - 1:last] = [False] * (last - first + 1)
    return out, [x.strip() for x, y in zip(lines, free) if y]


def blocks(lines, code):
    """The lines of a function, each with the openings of the blocks around it: `if x {`, `for y in z {`, `let later = {`."""
    out, stack, switches = [], [], []
    for number, (line, bare) in enumerate(zip(lines, code)):
        text, quoted = line.strip(), number > 0 and not bare.strip() and bool(line.strip())
        closing = len(re.match(r"[\s})\]]*", bare)[0])
        was = ""
        for ch in bare[:closing]:
            if ch == "}" and stack:
                was = stack.pop()
        if text.startswith(("#else", "#elseif", "#endif")) and switches and not quoted:
            was = switches.pop()
        if text and (quoted or text not in ("{", "}")):
            out.append(Line(text, tuple(stack[1:] + switches), quoted))
        opening = f"{was} ... {text}" if was and re.match(r"[}\s]*else|#else", text) else text
        if text.startswith(("#if", "#else")) and not quoted:
            switches.append(opening)
        for ch in bare[closing:]:
            if ch == "{":
                stack.append(opening)
            elif ch == "}" and stack:
                stack.pop()
    return out


def is_plain(line):
    """Whether a line is one check and nothing else: no block, no second statement, nothing after its bracket."""
    code = check_rules.swift_code(line)
    m, depth = PLAIN.match(code), 0
    if not m or "{" in code or ";" in code:
        return False
    for i, ch in enumerate(code):
        depth += {"(": 1, ")": -1}.get(ch, 0)
        if ch == ")" and depth == 0:
            return i == len(code) - 1
    return False


def is_swift_test(path):
    return path.startswith(SWIFT) and path.endswith(".swift")


def swift(old, new, had, has):
    """The functions of the files that differ. Each is known by its file, its class and its name: helpers in two files share a name."""
    out, was, now = [], {}, {}
    for path in sorted(p for p in had | has if is_swift_test(p)):
        a, b = old.read(path), new.read(path)
        if a == b:                                              # most files are the same on both sides
            continue
        (before, outside), (after, there) = (functions(t or "") for t in (a, b))
        was.update({(path, key): body for key, body in before.items()})
        now.update({(path, key): body for key, body in after.items()})
        if a is not None and b is not None:
            out += constants(path, a, b)
            out += around(path, outside, there)
            out += [f"{path}: the helper {key} is gone" for key in before if key not in after and not key.split("/")[1].startswith("test")]
    fresh = {}                                                  # what stands in a file where it did not stand before
    for (path, key) in now:
        if (path, key) not in was:
            fresh.setdefault(key, []).append(path)
    for (path, key), body in was.items():
        # Its own file first. Only what is no longer there is looked for in the others: then it has moved.
        homes = [path] if (path, key) in now else fresh.get(key, [])
        if not homes:
            if key.split("/")[1].startswith("test"):
                out.append(f"{path}: the test {key} is gone")
            continue
        # Two versions of one test under #if and #else: the one most like the old is its heir, the other is a way around it.
        heirs = [(p, k) for p, k in now if p in homes and (k == key or (re.fullmatch(re.escape(key) + r" \(\d+\)", k) and (p, k) not in was))]

        def words(lines):
            return "\n".join(x.text for x in lines)
        heir = max(heirs, key=lambda k: difflib.SequenceMatcher(None, words(body), words(now[k])).ratio())
        out += changed(heir[0], key, body, now[heir])
        out += [f"{k[0]}: {key} has a second version: {brief(' '.join(x.text for x in now[k]))}" for k in heirs if k != heir]
    return out


TYPE = re.compile(r"\b(class|extension|struct|enum|actor|protocol|typealias|associatedtype)\s+(?!func\b|var\b|let\b|subscript\b|override\b)([\w.]+)")
MEMBER = re.compile(r"\b(?:func\s+(\w+|[^\s\w(]+)|(?:var|let)\s+(\w+)|(subscript|init)\b(?=\s*[?(<]))")


def declared(code):
    """[(the types it stands in as (kind, name), its own kind, its name, what it reads like)] of blanked Swift: types and members, nothing local."""
    out, stack, depth, at = [], [], 0, 0
    marks = sorted([(m.start(m.lastindex), "type", m) for m in TYPE.finditer(code)] + [(m.start(m.lastindex), "member", m) for m in MEMBER.finditer(code)], key=lambda x: x[0])
    for place, what, m in marks:
        for ch in code[at:place]:
            if ch == "{":
                depth += 1
            elif ch == "}":
                depth -= 1
                while stack and stack[-1][0] >= depth:
                    stack.pop()
        at = place
        line = " ".join(code[code.rfind("\n", 0, place) + 1:(code.find("\n", place) + 1 or len(code) + 1) - 1].split())
        around_it = tuple(x[1] for x in stack)
        if depth != len(stack):                                 # inside a function: nobody else can call it
            continue
        if what == "type":
            out.append((around_it, m[1], m[2], line))
            if m[1] not in ("typealias", "associatedtype"):
                stack.append((depth, (m[1], m[2])))
        else:
            out.append((around_it, "member", m[1] or m[2] or m[3], line))
    return out


def stand_ins(old, new, had, has, whole):
    """What is new and takes the place of something the tests use already, in whatever file it stands, so that no line of a test changes."""
    fresh = []                                                  # (path, types around it, kind, name, line)
    for path in sorted(p for p in has if is_swift_test(p)):
        a, b = old.read(path), new.read(path)
        if a == b or b is None:
            continue
        before = collections.Counter(x[:3] for x in declared(check_rules.swift_code(a or "")))
        for x in declared(check_rules.swift_code(b)):
            if before[x[:3]]:
                before[x[:3]] -= 1
            else:
                fresh.append((path, *x))
    if not fresh:
        return []
    code = [check_rules.swift_code(old.read(p) or "") for p in whole]
    mine = {name for _, _, kind, name, _ in fresh if kind not in ("extension", "member")}
    types = {x[2] for text in code for x in declared(text) if x[1] not in ("extension", "member")}
    used = set(re.findall(r"\w+", "\n".join(code)))
    out, told = [], {}
    for path, inside_of, kind, name, line in fresh:
        extends = next((n for k, n in inside_of if k == "extension"), None)
        shared = extends and (extends in types or extends not in mine)              # a class that was there, or one of Apple's
        if kind == "extension":
            if name in types or name not in mine:
                told.setdefault((path, name), [])
        elif kind != "member":
            if name in used:
                out.append(f"{path}: a new {kind} {name} has the name of something that tests use already: read it. {brief(line)}")
        # In a class that is new here only its own tests can call it. Everywhere else an old test can.
        elif shared or not any(n in mine for _, n in inside_of):
            if name.startswith("test") and inside_of:
                continue
            if name in used or not re.match(r"\w", name) or name in ("subscript", "init") or re.search(CHECKS, name + "(") or name.startswith("XCT") \
                    or re.search(r"\boverride\b", line):
                what = "function" if re.search(rf"\bfunc\s+{re.escape(name)}", line) else "value"
                out.append(f"{path}: a new {what} {name} takes the place of one that tests use already: read it. "
                           + (f"It belongs to {extends} everywhere. " if shared else "") + brief(line))
                told[path, extends] = None                      # the extension is named by this line
            elif shared and told.get((path, extends), []) is not None:
                told.setdefault((path, extends), []).append(line)
    for (path, name), lines in told.items():
        if lines is not None:
            out.append(f"{path}: a new extension of {name}, or new members in one, for every test: read it. {some(lines) or 'It holds no function'}")
    return out


def watchers(old, new, has):
    """New lines, in whatever test file, that can change a result from outside the test: a class that watches XCTest."""
    out = []
    for path in sorted(p for p in has if is_swift_test(p)):
        a, b = old.read(path), new.read(path)
        if a == b or b is None:
            continue
        lines = [[" ".join(x.split()) for x in check_rules.swift_code(t or "").splitlines() if WATCHES.search(x)] for t in (a, b)]
        out += [f"{path}: a new line can change results from outside a test ({WATCHES.search(x)[0]}): read it. {brief(x)}" for x in minus(lines[1], lines[0])]
    return out


def around(path, a, b):
    """Lines outside the functions: a class's head, a kept value, an #if around a whole test. Numbers have their own lines."""
    number = re.compile(NUMBER)
    names = [{m[1] for x in lines if (m := number.match(x))} for lines in (a, b)]
    order = [[x for x in lines if not number.match(x)] for lines in (a, b)]
    out, come = ([x for x in lines if x not in ("{", "}") and not ((m := number.match(x)) and m[1] in names[0] & names[1])] for lines in (minus(a, b), minus(b, a)))
    if not out and not come:
        return [f"{path}: lines outside its functions stand in another order: read it"] if order[0] != order[1] else []
    return [f"{path}: lines outside its functions changed, {len(out)} out, {len(come)} in: read it. Out: {some(out) or 'none'}. In: {some(come) or 'none'}"]


NUMBER = r"^\s*(?:private |static |fileprivate )*(?:let|var) (\w+)(?:: *\w+)? *= *(-?[\d_.]+)\s*(?://.*)?$"


def constants(path, old, new):
    def read(text):
        return dict(re.findall(NUMBER, text, re.M))
    was, now = read(old), read(new)
    return [f"{path}: {name} was {was[name]}, now {now[name]}" for name in was if name in now and was[name] != now[name]
            and not (re.search(r"patience|limit|most|tolerance|accuracy", name, re.I) and float(now[name].replace("_", "")) < float(was[name].replace("_", "")))]


def numbers(line):
    """[(the word before the number or '', the number)] of a line, strings aside."""
    line = re.sub(r'"(?:[^"\\]|\\.)*"', '""', line)
    return [(m[1] or "", float(m[2].replace("_", ""))) for m in re.finditer(r"(?:(\w+)\s*:\s*)?(?<![\w.])(-?\d[\d_]*(?:\.\d+)?)(?!\w)", line)]


def shape(line):
    return re.sub(r"(?<![\w.])-?\d[\d_]*(?:\.\d+)?(?!\w)", "#", line)


def minus(a, b):
    """The lines of a that b does not have, each as often as it is too many."""
    left, out = collections.Counter(b), []
    for x in a:
        if left[x]:
            left[x] -= 1
        else:
            out.append(x)
    return out


def paired(a, b):
    """Which line of a is which line of b, by their text, in the same block where that is possible: {place in b: place in a}."""
    pairs, taken = {}, set()
    for same in (lambda x: (x.text, x.inside), lambda x: x.text):
        free = {}
        for i, x in enumerate(a):
            if i not in taken:
                free.setdefault(same(x), []).append(i)
        for j, x in enumerate(b):
            if j not in pairs and free.get(same(x)):
                pairs[j] = free[same(x)].pop(0)
                taken.add(pairs[j])
    return pairs


def changed(path, key, a, b):
    """What a test, or a helper that tests use, lets through now and did not before. a and b are lists of Line."""
    out, where = [], f"{path}: {key}"
    if a == b:
        return out
    pairs = paired(a, b)
    went = [i for i in range(len(a)) if i not in pairs.values()]
    come = [j for j in range(len(b)) if j not in pairs]
    told_a, told_b = set(), set()                                # the lines that stand in the list already
    before, after = (sum(len(re.findall(CHECKS, x.text)) for x in body if not x.quoted) for body in (a, b))
    if after < before:
        out.append(f"{where}: {before} checks before, {after} now")
    out += behind(where, a, b, pairs)
    for pattern, word in WAYS_OUT.items():
        fresh = [j for j in come if re.search(pattern, b[j].text) and not b[j].quoted]
        if sum(bool(re.search(pattern, x.text)) for x in b if not x.quoted) > sum(bool(re.search(pattern, x.text)) for x in a if not x.quoted):
            for j in fresh:
                below = sum(bool(re.search(CHECKS, x.text)) for x in b[j + 1:] if not x.quoted)
                skips = f". THE {below} LINE(S) WITH A CHECK BELOW IT MAY NOT RUN" if below and word in ("a skip", "a return") else ""
                out.append(f"{where}: {word} is new: {brief(b[j].text)}{inside(b[j])}{skips}")
            told_b.update(fresh)
    for body, places in ((a, went), (b, come)):
        places[:] = [i for i in places if not body[i].quoted]

    def near(i):
        found = difflib.get_close_matches(a[i].text, [b[j].text for j in come], 1, 0.5)
        return next((j for j in come if found and b[j].text == found[0]), None)
    watched = re.compile(CHECKS + "|" + LIMITS + r"|\babs\(|\bguard\b|\bwhile\b")
    for i in [i for i in went if watched.search(a[i].text)]:
        line = a[i].text
        twin = next((j for j in come if shape(b[j].text) == shape(line)), None)
        heir = near(i) if twin is None else twin
        told_a.add(i)
        moved = ""
        if heir is not None:
            come.remove(heir)
            told_b.add(heir)
            if b[heir].inside != a[i].inside:
                moved = inside(b[heir]) or ". It stands in no block now"
        if twin is not None:
            now = b[twin].text
            softer = [f"{where}: {word or 'a number'} was {was:g}, now {new:g}: {brief(now)}{moved}" for (word, was), (_, new) in zip(numbers(line), numbers(now))
                      if was != new and not (re.fullmatch(LIMITS, word) and word != "least" and new < was)]
            out += softer or [f"{where}: assertion changed. {was_is(line, now)}{moved}"]
        else:
            out.append(f"{where}: assertion changed. {was_is(line, b[heir].text if heir is not None else '')}{moved}")
    # The lines that feed the checks: a number that is now compared with itself, or a constant where a measurement was.
    named = {m[1] for x in a if (m := ASSIGNS.match(x.text)) and not x.quoted}
    for i in [i for i in went if i not in told_a and ASSIGNS.match(a[i].text)]:
        name = ASSIGNS.match(a[i].text)[1]
        heir = next((j for j in come if (m := ASSIGNS.match(b[j].text)) and m[1] == name), None)
        heir = near(i) if heir is None else heir
        told_a.add(i)
        if heir is not None:
            come.remove(heir)
            told_b.add(heir)
        out.append(f"{where}: a value changed. {was_is(a[i].text, b[heir].text if heir is not None else '')}")
    for j in come:
        m = ASSIGNS.match(b[j].text)
        if m and m[1] in named and j not in told_b:
            told_b.add(j)
            out.append(f"{where}: a value is set once more: {brief(b[j].text)}{inside(b[j])}")
    # All that is left, but for a new check that is one plain line: what the test does on its way, and the text in its strings.
    left = [i for i in range(len(a)) if i not in pairs.values() and i not in told_a]
    more = [j for j in range(len(b)) if j not in pairs and j not in told_b and (b[j].quoted or not is_plain(b[j].text))]
    for quoted, what in ((True, "THE PAGE SCRIPT OR LONG TEXT IN IT CHANGED"), (False, "its other lines changed")):
        gone, fresh = [a[i].text for i in left if a[i].quoted == quoted], [b[j].text for j in more if b[j].quoted == quoted]
        if gone or fresh:
            out.append(f"{where}: {what}, {len(gone)} out, {len(fresh)} in: read it. Out: {some(gone) or 'none'}. In: {some(fresh) or 'none'}")
    if [a[i].text for i in sorted(pairs.values())] != [b[j].text for j in sorted(pairs)]:
        out.append(f"{where}: its lines stand in another order: read it")
    return out


def inside(line):
    return f". It stands inside: {' > '.join(brief(x) for x in line.inside)}" if line.inside else ""


def behind(where, a, b, pairs):
    """Lines that are the same and stand in another block now: a check behind a condition, in a loop, in a closure."""
    out, moves = [], {}
    for j, i in sorted(pairs.items()):
        if a[i].inside != b[j].inside:
            moves.setdefault((a[i].inside, b[j].inside), []).append(b[j])
    for (was, now), lines in moves.items():
        checks = [x.text for x in lines if re.search(CHECKS, x.text) and not x.quoted]
        gained = [x for x in now if x not in was]
        words = f"{' > '.join(brief(x) for x in now) or 'no block'}. Before: {' > '.join(brief(x) for x in was) or 'no block'}"
        if checks and gained:
            out.append(f"{where}: {len(checks)} CHECK(S) MAY NOT RUN NOW: {some(checks)}. Now inside: {words}")
        else:
            out.append(f"{where}: {len(lines)} line(s) stand in another block now: {some([x.text for x in lines])}. Now inside: {words}")
    return out


def script_tests(path, a, b):
    if a is None or a == b:
        return []
    if b is None:
        return [f"{path}: the test file is gone"]
    out = []
    python = path.endswith(".py")
    pattern = r"\bself\.assert\w+\(" if python else r"\b(assert|check|ok|equal|expect|near|same)\w*\s*[.(]"
    was, now = pieces(a, python), pieces(b, python)
    before, after = len(re.findall(pattern, a)), len(re.findall(pattern, b))
    if after < before:
        out.append(f"{path}: {before} checks before, {after} now")
    for name, lines in was.items():
        if name not in now:
            out.append(f"{path}: the {'test' if name.split('.')[-1].startswith('test') else 'helper'} {name.split('.')[-1]} is gone")
            continue
        # With their indents: a check that is put behind a condition moves to the right.
        gone, fresh = minus(lines, now[name]), minus(now[name], lines)
        fresh = [x for x in fresh if not (re.match(r"\s*" + pattern, x) and x.rstrip(";").endswith(")") and x.count("(") == x.count(")")
                                          and not re.search(r";.|\{", x) and indent(x) <= least(lines))]
        if gone or fresh:
            out.append(f"{path}: {name} changed, {len(gone)} line(s) out, {len(fresh)} in: read it. Out: {some([x.strip() for x in gone]) or 'none'}. "
                       f"In: {some([x.strip() for x in fresh]) or 'none'}")
        elif [x for x in now[name] if x in set(lines)] != lines:
            out.append(f"{path}: the lines of {name} stand in another order: read it")
    out += [f"{path}: a new function {n} takes the place of one that tests use already: read it" for n in sorted({x.split(".")[-1] for x in set(now) - set(was)})
            if not n.startswith("test") and (re.match(r"assert|fail|setUp|tearDown|run$|skip", n) or re.search(rf"(?<!def )\b{n}\(", a))]
    return out


def indent(line):
    return len(line) - len(line.lstrip())


def least(lines):
    return min((indent(x) for x in lines[1:] if x.strip()), default=0)


def pieces(text, python):
    """{name: lines} of a script: each function of a Python file, and what stands outside them. Another script is one piece."""
    out, name, owner, deep = {}, "the file", "", None
    for line in text.splitlines():
        if not line.strip() or line.strip().startswith("#" if python else "//"):
            continue
        m = re.match(r"( *)(?:async )?def (\w+)|class (\w+)", line) if python else None
        if deep is not None and indent(line) <= deep and not re.match(r"\s*[)\]}]", line):
            name, deep = owner or "the file", None
        if m and m[3]:
            name = owner = m[3]
        elif m and deep is None:
            owner = owner if m[1] else ""
            name, deep = f"{owner}.{m[2]}" if owner else m[2], len(m[1])
        elif deep is None and not line.startswith(" "):
            name, owner = "the file", ""
        out.setdefault(name, []).append(line)
    return out


def overdue(tree, today=None):
    """What was accepted for a while and whose day has passed. tools/ready.py prints it in both steps."""
    today = today or datetime.date.today().isoformat()
    return [f"OVERDUE: {r.get('gone')} was accepted as lost until {r.get('until')}: {some(r.get('lost') or ['nothing is written down'])}"
            for r in data(tree, ACCEPTED, {}).get("losses", []) if str(r.get("until") or "") < today]
