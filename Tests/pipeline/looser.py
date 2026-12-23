"""What a branch made looser in the tests, against main. tools/ready.py prints it and a second agent signs it.

looser(old, new) compares two trees and returns lines, each one thing that lets more through than before: a test, a check
or a row that is gone, a limit that was raised, a fault that was listed as known, a new way out of a test. It cannot tell
an honest change from a dishonest one, and does not try: it makes both visible. A row, a list or a limit that only gets
stricter is not listed, and neither is a check that is only added. A line that changed inside an existing test is always
shown, the old text and the new.

What it cannot see: whether a changed line is right, whether a new test measures what its name says, and what a value
means that comes from the app's own code. It shows text, and somebody has to read it.
A tree is anything with paths() and read(path), where read gives None for a file that is not there.
"""
import collections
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
                    r"|Tests/(pages|link|words|site)/.*\.(py|mjs|js)|Tests/site/truth\.json|tools/(check-pages|check-privacy|sync-index-words)\.py|tools/page-hooks\.json"
                    r"|Testing/isolated/.*|UITests/Finger/.*|Tests/plants/.*)$")
ASSIGNS = re.compile(r"^(?!(?:if|guard|for|while|return|switch|case|else)\b)(?:(?:let|var) +)?\(?(\w[\w.]*)[^=<>!\"(]*[-+*]?(?<![=<>!])=(?!=)")
ACCEPTED = "Tests/pipeline/accepted-losses.json"
SCRIPT_TESTS = re.compile(r"^(Tests/pipeline/test_\w+\.py|tools/test-[\w-]+\.js)$")
CHECKS = check_rules.MEASURES + r"|\bXCTFail\s*\(|\b(bring|bringFirst|paste|typeWords)\s*\("
LIMITS = r"\b(accuracy|within|timeout|most|least|seconds|tolerance|limit|times|patience\w*)\b"
WAYS_OUT = {r"\bXCTSkip\w*": "a skip", r"\bXCTExpectFailure\b": "an expected failure", r"\bcontinueAfterFailure\b": "continueAfterFailure",
            r"\breturn\b(?!\s*XCTFail)": "a return", r"\bisPad\b|\buserInterfaceIdiom\b": "a branch by device", r"^\s*#if\b": "an #if",
            r"\bcatch\b|\btry\?": "a swallowed error"}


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
    """The list. Two trees of git tell by their marks which files are the same, and only the others are read."""
    if isinstance(old, GitTree) and isinstance(new, GitTree):
        same = {p for p, mark in old.paths().items() if new.paths().get(p) == mark}
        old.marks, new.marks = ({p: m for p, m in t.paths().items() if p not in same} for t in (old, new))
    out, had, has = [], {os.path.normpath(p) for p in old.paths()}, {os.path.normpath(p) for p in new.paths()}
    out += registers(old, new)
    out += lists(old, new)
    out += swift(old, new, had, has)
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


def lists(old, new):
    out = rows_added(old, new, "Tests/pages/known-faults.json", "faults", "a known fault", ("check", "page", "kind", "where", "words", "width"))
    out += rows_added(old, new, "Tests/site/known-faults.json", "faults", "a known fault of the website", ("id", "page", "key", "by", "widths", "engines"))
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
    path = "Tests/plants/plants.py"

    def plants(tree):
        return set(re.findall(r'^plant\("([\w-]+)"', tree.read(path) or "", re.M))
    out += [f"{path}: the planted fault {p} is gone" for p in sorted(plants(old) - plants(new))]
    return out


# ---------------------------------------------------------------- the tests themselves

def functions(text):
    """{Class/name: body} of a Swift file, comments out and strings kept."""
    code, out = check_rules.swift_code(text), {}
    lines, plain = text.splitlines(), code.splitlines()
    places = [(m.start(), m[2]) for m in re.finditer(r"^(?:@\w+(?:\([^)]*\))?\s+|final |private |public |open )*(class|extension|struct|enum)\s+(\w+)", code, re.M)]
    for name, first, body in check_rules.swift_functions(code):
        at = sum(len(x) + 1 for x in plain[:first - 1])
        owner = next((c for start, c in reversed(places) if start <= at + len(plain[first - 1])), "")
        begin = code.find(body, at) if body else at
        top = code.count("\n", 0, begin)
        # The lines as written, but none that is a comment alone.
        kept = [re.sub(r"\s+//.*$", "", x).strip() for x, y in zip(lines[top:top + body.count("\n") + 1], plain[top:]) if y.strip()]
        key, n = f"{owner}/{name}", 2
        while key in out:
            key, n = f"{owner}/{name} ({n})", n + 1
        out[key] = [x for x in kept if x not in ("{", "}")]
    return out


def swift(old, new, had, has):
    out, was, now = [], {}, {}
    for tree, paths, into in ((old, had, was), (new, has, now)):
        for path in sorted(paths):
            if path.startswith(SWIFT) and path.endswith(".swift"):
                other = (new if tree is old else old).read(path)
                text = tree.read(path)
                if text != other:                               # most files are the same on both sides
                    for key, body in functions(text).items():
                        into[key] = (path, body)
                    if other is not None and tree is old:
                        out += constants(path, text, other)
    for key, (path, body) in was.items():
        test = key.split("/")[1].startswith("test")
        if key not in now:
            if test:
                out.append(f"{path}: the test {key} is gone")
            continue
        # Two versions of one test under #if and #else: the one most like the old is its heir, the other is a way around it.
        heirs = [k for k in now if k == key or (re.fullmatch(re.escape(key) + r" \(\d+\)", k) and k not in was)]
        heir = max(heirs, key=lambda k: difflib.SequenceMatcher(None, "\n".join(body), "\n".join(now[k][1])).ratio())
        out += changed(now[heir][0], key, body, now[heir][1])
        out += [f"{now[k][0]}: {key} has a second version: {brief(' '.join(now[k][1]))}" for k in heirs if k != heir]
    return out


def constants(path, old, new):
    def read(text):
        return dict(re.findall(r"^\s*(?:private |static |fileprivate )*(?:let|var) (\w+)(?:: *\w+)? *= *(-?[\d_.]+)\s*(?://.*)?$", text, re.M))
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


def changed(path, key, a, b):
    """What a test, or a helper that tests use, lets through now and did not before."""
    out, where = [], f"{path}: {key}"
    if a == b:
        return out
    went, came, seen = minus(a, b), minus(b, a), set()
    before, after = (sum(len(re.findall(CHECKS, x)) for x in body) for body in (a, b))
    if after < before:
        out.append(f"{where}: {before} checks before, {after} now")
    for pattern, word in WAYS_OUT.items():
        fresh = [x for x in came if re.search(pattern, x)]
        if sum(bool(re.search(pattern, x)) for x in b) > sum(bool(re.search(pattern, x)) for x in a):
            out += [f"{where}: {word} is new: {brief(x)}" for x in fresh[:4]]
            seen.update(fresh[:4])
    watched = re.compile(CHECKS + "|" + LIMITS + r"|\babs\(|\bguard\b|\bwhile\b")
    gone, come = [x for x in went if watched.search(x)], list(came)
    for line in gone:
        twin = next((x for x in come if shape(x) == shape(line)), None)
        if twin:
            come.remove(twin)
            seen.update((line, twin))
            softer = [f"{where}: {word or 'a number'} was {was:g}, now {now:g}: {brief(twin)}" for (word, was), (_, now) in zip(numbers(line), numbers(twin))
                      if was != now and not (re.fullmatch(LIMITS, word) and word != "least" and now < was)]
            out += softer or [f"{where}: assertion changed. It was: {brief(line)} It is: {brief(twin)}"]
            continue
        near = difflib.get_close_matches(line, come, 1, 0.5)
        if near:
            come.remove(near[0])
        seen.update([line, *near])
        out.append(f"{where}: assertion changed. It was: {brief(line)} It is: {brief(near[0]) if near else 'gone'}")
    # The lines that feed the checks: a number that is now compared with itself, or a constant where a measurement was.
    named = {m[1] for x in a if (m := ASSIGNS.match(x))}
    for line in [x for x in went if x not in seen and ASSIGNS.match(x)]:
        name = ASSIGNS.match(line)[1]
        heir = next((x for x in come if (m := ASSIGNS.match(x)) and m[1] == name), None) or next(iter(difflib.get_close_matches(line, come, 1, 0.5)), None)
        if heir:
            come.remove(heir)
        seen.update([line, heir])
        out.append(f"{where}: a value changed. It was: {brief(line)} It is: {brief(heir) if heir else 'gone'}")
    for line in come:
        m = ASSIGNS.match(line)
        if m and m[1] in named:
            seen.add(line)
            out.append(f"{where}: a value is set once more: {brief(line)}")
    # All else that is not a check that was only added: what the test does on its way.
    left = [sum(x not in seen for x in went), sum(x not in seen and not re.search(CHECKS, x) for x in came)]
    if any(left):
        out.append(f"{where}: its other lines changed, {left[0]} out, {left[1]} in: read it")
    if minus(a, went) != minus(b, came):
        out.append(f"{where}: its lines stand in another order: read it")
    return out


def script_tests(path, a, b):
    if a is None or a == b:
        return []
    if b is None:
        return [f"{path}: the test file is gone"]
    out = []
    if path.endswith(".py"):
        def names(text):
            return re.findall(r"^\s+def (test_\w+)", text, re.M)
        out += [f"{path}: the test {n} is gone" for n in names(a) if n not in names(b)]
    pattern = r"\bself\.assert\w+\(" if path.endswith(".py") else r"\b(assert|check|ok|equal|expect|near|same)\w*\s*[.(]"
    before, after = len(re.findall(pattern, a)), len(re.findall(pattern, b))
    if after < before:
        out.append(f"{path}: {before} checks before, {after} now")
    lines = [x.strip() for x in a.splitlines() if re.search(pattern, x)]
    there = {x.strip() for x in b.splitlines()}
    out += [f"{path}: a check changed or went: {brief(x)}" for x in [x for x in lines if x not in there][:6]]
    return out
