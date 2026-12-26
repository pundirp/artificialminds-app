#!/usr/bin/env python3
"""The tree of what is tested, read and checked here and nowhere else.

  Tests/tree/app/<area>.json, site/<area>.json    areas, their behaviours, and the tests that hold each behaviour
  Tests/tree/checks.json                          the commands: each check that needs no simulator, and how to run it
  Tests/tree/GATE.txt                             the behaviours that may stop a merge, a fixed list
  Tests/tree/DECISIONS.md                         why a test came or went (Tests/STEWARD.md says who decides)

tools/test.py takes its lists from rows(), Tests/pipeline/check_rules.py and tools/ready.py ask faults(). A file that
cannot be read raises Bad. Python 3 standard library only.
"""
import collections
import glob
import json
import math
import os
import re

LEVELS = ("quick", "gate", "full", "site")
KINDS = ("unit", "check", "page", "screen", "walk")
# A check may also stand outside the levels: `release` before a build goes to Apple, `alone` for what a workflow calls itself.
CHECK_LEVELS = LEVELS + ("release", "alone")
CHECK_KINDS = ("unit", "check", "page", "build")
PLACES = {"iPhone SE": "se", "iPad Pro 13-inch": "ipad", "iPhone Duo folded": "duo", "iPad mini": "mini"}
STATES = {"turned": "turned", "largest text": "largest"}
GATE_SIZE = 20
UNIT_TESTS, SCREEN_TESTS = "AMCore/Tests/AMCoreTests", "UITests"


class Bad(Exception):
    """The tree or the call is wrong: nothing can be said about the tests."""


# ---------------------------------------------------------------- reading

def read(root, path):
    try:
        with open(os.path.join(root, path), encoding="utf-8") as f:
            return f.read()
    except OSError:
        raise Bad(f"{path} cannot be read") from None


def area_files(root):
    return sorted(os.path.relpath(p, root).replace(os.sep, "/") for d in ("app", "site") for p in glob.glob(os.path.join(root, "Tests", "tree", d, "*.json")))


def load(root):
    """{"areas": [...], "checks": [...], "levels": {...}, "gate": [ids]}. Each behaviour knows its area and its file."""
    try:
        areas = []
        for path in area_files(root):
            area = {**json.loads(read(root, path)), "file": path}
            for b in area["behaviours"]:
                b["id"], b["says"], b["tests"] = b["id"], b["says"], [{**t, "test": t["test"], "level": t["level"], "kind": t["kind"]} for t in b["tests"]]
            areas.append({"order": 99, **area, "area": area["area"], "product": area["product"]})
        checks = json.loads(read(root, "Tests/tree/checks.json"))
        for c in checks["checks"]:
            c["id"], c["says"], c["level"], c["kind"]                                       # what every command needs
            c["files"] = [x for x in c["run"] if re.search(r"\.(py|js|mjs|cjs|sh)$", x)]
    except (ValueError, KeyError, TypeError, IndexError) as e:
        raise Bad(f"the tree in Tests/tree cannot be read: {type(e).__name__} {e}") from None
    gate = [x.strip() for x in read(root, "Tests/tree/GATE.txt").splitlines() if x.strip() and not x.startswith("#")]
    return {"areas": sorted(areas, key=lambda a: (a["product"], a["order"])), "checks": checks["checks"], "levels": checks["levels"], "gate": gate}


def behaviours(tree):
    return [b for a in tree["areas"] for b in a["behaviours"]]


def short(place):
    """The name of a place in a file's name: "iPad mini, turned" is mini-turned."""
    device, *states = place.split(", ")
    return "-".join([PLACES[device], *(STATES[s] for s in states)])


def rows(tree, level):
    """What the runner needs for a level: the checks with their commands, and the screen tests with their places. What the
    gate runs on the Mac belongs to the full run too. `waits` says at which places a red test waits for a mend of the app, and with which words."""
    out = [{**c, "name": c["says"]} for c in tree["checks"] if c["level"] == level or (level, c["level"], c["kind"]) == ("full", "gate", "build")]
    for b in behaviours(tree):
        mine = {}
        for t in b["tests"]:
            if t["kind"] == "screen" and (t["level"] == level or (level, t["level"]) == ("full", "gate")):
                name = "/".join(t["test"].split("/")[-2:])
                was = mine.get(name, {"places": [], "waits": {}})                 # one test, with more places in the full run
                mine[name] = {**t, "test": name, "name": b["says"], "places": list(dict.fromkeys(was["places"] + t["places"])),
                              "waits": {**was["waits"], **{p: t["waiting"] for p in t.get("waiting", {}).get("at", [])}}}
        out += [{**t, "id": b["id"] + (f" ({t['level']})" if len(mine) > 1 else "")} for t in mine.values()]
    return out


# ---------------------------------------------------------------- the tests in the source

def swift_tests(root, folder):
    """{Class/testName: file} for every test written in the Swift files of a folder."""
    names, modern = {}, False
    for path in sorted(glob.glob(os.path.join(root, folder, "**", "*.swift"), recursive=True)):
        current = None
        with open(path, encoding="utf-8", errors="replace") as f:
            for line in f:
                m = re.match(r"(?:@\w+(?:\([^)]*\))? +|final +|open +|public +)*(?:class|extension|struct) +(\w+)", line)
                current = m[1] if m else current
                # @Test is Swift Testing's mark. The runner cannot read its results, so such a test shows as "did not run".
                modern = modern or bool(re.match(r"\s*@Test\b", line))
                m = re.match(r"\s+(?:@\w+(?:\([^)]*\))? *|final +|nonisolated +)*func +(\w+) *\(( *\))?", line)
                if m and current and (modern or (m[1].startswith("test") and m[2])):
                    names[f"{current}/{m[1]}"] = os.path.relpath(path, root).replace(os.sep, "/")
                modern = modern and not m
    return names


def covers(row, name):
    """Whether a unit row holds the test Class/testName: `classes` and `classes_not` are patterns of class names."""
    c = name.split("/")[0]
    return bool(re.search(row.get("classes", ""), c)) and not ("classes_not" in row and re.search(row["classes_not"], c))


# ---------------------------------------------------------------- the rules of the structure

def faults(root, tree=None):
    """Where the tree breaks its own rules, one line each."""
    tree = tree or load(root)
    out, all_of = [], behaviours(tree)
    screens, units = swift_tests(root, SCREEN_TESTS), swift_tests(root, UNIT_TESTS)
    classes, gate, run_here = {n.split("/")[0] for n in units}, tree["gate"], {x for c in tree["checks"] for x in c["run"]}

    ids = collections.Counter([b["id"] for b in all_of] + [c["id"] for c in tree["checks"]])
    out += [f"{i}: the id is used {n} times" for i, n in ids.items() if n > 1]
    out += [f"{i}: an id holds small letters, digits and hyphens alone" for i in ids if not re.fullmatch(r"[a-z0-9][a-z0-9-]*", i)]
    for a in tree["areas"]:
        if a["product"] != a["file"].split("/")[2]:
            out.append(f"{a['file']}: its product is {a['product']}")
    named = collections.defaultdict(set)
    for b in all_of:
        if not b["tests"] and not str(b.get("why_none", "")).strip():
            out.append(f"{b['id']}: it has no test and no why_none")
        for level, n in collections.Counter(t["level"] for t in b["tests"]).items():
            if n > 1:
                out.append(f"{b['id']}: {n} tests at the level {level}. A behaviour has one at each level: make that one stronger")
        for t in b["tests"]:
            named[t["test"]].add(b["id"])
            out += [f"{b['id']}: {x}" for x in test_faults(root, t, screens, units, classes, run_here)]
            if t["level"] == "gate" and b["id"] not in gate:
                out.append(f"{b['id']}: it has a test in the gate and is not in GATE.txt")
    out += [f"{t}: it hangs under {' and '.join(sorted(ids))}. A test belongs to one behaviour" for t, ids in named.items() if len(ids) > 1]

    has = {b["id"] for b in all_of if any(t["level"] == "gate" for t in b["tests"])}
    out += [f"{i}: it is in GATE.txt and has no test in the gate" for i in gate if i not in has]
    if len(gate) > GATE_SIZE:
        out.append(f"GATE.txt holds {len(gate)} behaviours and has room for {GATE_SIZE}: one in, one out")

    for c in tree["checks"]:
        if c["level"] not in CHECK_LEVELS or c["kind"] not in CHECK_KINDS:
            out.append(f"{c['id']}: no check has the level {c['level']} and the kind {c['kind']}")
        out += [f"{c['id']}: its test {t} is not there" for t in c["files"] if not os.path.exists(os.path.join(root, t))]

    # No test without a line in the tree.
    in_tree = {"/".join(t.split("/")[-2:]) for t in named}
    out += [f"{screens[n]}: {n} hangs under no behaviour. Tests/STEWARD.md says how a test gets in" for n in screens if n not in in_tree]
    for folder in ("Tests", "tools", "Testing"):
        for base, folders, files in os.walk(os.path.join(root, folder)):
            folders[:] = [d for d in folders if d not in ("node_modules", "__pycache__", ".build")]
            for f in files:
                p = os.path.relpath(os.path.join(base, f), root).replace(os.sep, "/")
                if re.fullmatch(r"(check|test)([-_][\w-]+)?\.(py|js|mjs|cjs|sh)", f) and p not in run_here | set(named) and f != "test.py" and not (f.startswith("test_") and os.path.dirname(p) in run_here):
                    out.append(f"{p}: this test has no line in Tests/tree")
    unit_rows = [c for c in tree["checks"] if c["kind"] == "unit"]
    for c in sorted(classes):
        n = sum(covers(r, c) for r in unit_rows)
        if n != 1:
            out.append(f"{c}: {n} unit rows of checks.json hold this class, one must")
    return out


def test_faults(root, t, screens, units, classes, run_here):
    name, screen = "/".join(t["test"].split("/")[-2:]), t["kind"] == "screen"
    if t["level"] not in LEVELS or t["kind"] not in KINDS:
        yield f"no test has the level {t['level']} and the kind {t['kind']}"
    elif screen and name not in screens:
        yield f"{t['test']} is not in {SCREEN_TESTS}/"
    elif t["kind"] == "unit" and t["test"].split("/", 1)[-1] not in classes | set(units):
        yield f"{t['test']} is not in {UNIT_TESTS}/"
    elif not screen and t["kind"] != "unit":
        file = re.split(r"#|::", t["test"])[0]
        if not os.path.exists(os.path.join(root, file)):
            yield f"{file} is not there"
        elif t["level"] != "site" and file not in run_here:
            yield f"nothing runs {file}: it has no command in checks.json"
    for p in t.get("places", []):
        device, *states = p.split(", ")
        if device not in PLACES or set(states) - set(STATES):
            yield f"no place is called {p}"
        elif t["level"] == "gate" and short(p) not in ("se", "ipad"):
            yield f"the gate has an iPhone SE and an iPad Pro 13-inch, not {p}"
    if "waiting" in t:
        w = t["waiting"] if isinstance(t["waiting"], dict) else {}
        if t["level"] != "full" or set(w) != {"why", "at", "says"} or not all(w.values()):
            yield "a test of the full run alone may wait, and gives why, at which places, and what it says there"
        elif set(w["at"]) - set(t["places"]):
            yield f"it waits at {', '.join(sorted(set(w['at']) - set(t['places'])))}, and does not run there"
    if screen != bool(t.get("places")):
        yield "a screen test names its places, and no other test does"


# ---------------------------------------------------------------- for a person

def marks(b):
    return [f"{t['level']}: {t['test']}" + (f" ({'; '.join(t['places'])})" if t.get("places") else "") + (f" MAY BE RED on {'; '.join(t['waiting']['at'])}: {t['waiting']['why']}" if t.get("waiting") else "") for t in b["tests"]] or [f"no test: {b.get('why_none')}"]


def outline(tree):
    out, product = [], ""
    for a in tree["areas"]:
        if a["product"] != product:
            product = a["product"]
            out += ["", f"==== {product}"]
        out += ["", a["area"]]
        for b in a["behaviours"]:
            out += [f"  {b['id']}{'  GATE' if b['id'] in tree['gate'] else ''}", f"      {b['says']}"] + [f"      {m}" for m in marks(b)]
    out += ["", "==== checks and tooling, with their commands in checks.json", ""] + [f"  {c['level']:8}{c['kind']:6} {c['id']}: {c['says']}" for c in tree["checks"]]
    tests = [(a["product"], t["level"]) for a in tree["areas"] for b in a["behaviours"] for t in b["tests"]] + [("checks", c["level"]) for c in tree["checks"]]
    out += ["", f"{'':8}{'behaviours':>11}" + "".join(f"{x:>9}" for x in CHECK_LEVELS)]
    for p in ("app", "site", "checks"):
        n = sum(len(a["behaviours"]) for a in tree["areas"] if a["product"] == p)
        out.append(f"{p:8}{n or '':>11}" + "".join(f"{tests.count((p, x)) or '':>9}" for x in CHECK_LEVELS))
    screens = [r for r in rows(tree, "full") if r["kind"] == "screen"]
    at = collections.Counter(p for r in screens for p in r["places"])
    out += ["", f"The full run: {len(screens)} screen tests, the gate's among them, give {sum(at.values())} results: " + ", ".join(f"{p} {n}" for p, n in at.most_common()),
            f"Waiting for a mend of the app: {', '.join(r['id'] for r in screens if r['waits']) or 'none'}"]
    return out + [f"{len(tree['gate'])} of {GATE_SIZE} places in the gate are taken"]


def stems(text):
    text = re.sub(r"([a-z])([A-Z])", r"\1 \2", text).lower()
    return {re.sub(r"(ing|ed|es|s|e)$", "", w) for w in re.findall(r"[a-z]{3,}", text)} - {"the", "and", "that", "with", "for", "it", "test"}


def where(tree, words, most=5, root=None):
    """The behaviours closest to some words, and with `root` the unit tests too. A rare word counts for more than a common one."""
    things = [(stems(" ".join([b["id"], b["says"], a["area"], *(t["test"] for t in b["tests"])])), f"{b['id']}  [{a['product']}, {a['area']}]", b["says"], marks(b))
              for a in tree["areas"] for b in a["behaviours"]]
    things += [(stems(f"{c['id']} {c['says']}"), f"{c['id']}  [checks.json]", c["says"], [f"{c['level']}: {' '.join(c['run'])}"]) for c in tree["checks"]]
    # A unit test hangs under no behaviour, so it is found by its own name and its file's.
    units = swift_tests(root, UNIT_TESTS) if root else {}
    things += [(stems(f"{n} {path.split('/')[-1]}"), f"{n}  [unit test]", re.sub(r"([a-z0-9])([A-Z])", r"\1 \2", n.split("/")[1][4:]).lower(), [f"quick: {path}"]) for n, path in units.items()]
    seen, asked = collections.Counter(w for t in things for w in t[0]), stems(words)
    score = {i: sum(math.log(1 + len(things) / seen[w]) for w in asked & t[0]) for i, t in enumerate(things)}
    near = [i for i in sorted(score, key=score.get, reverse=True) if score[i] > 0 and score[i] >= max(score.values()) / 3]
    first = len(things) - len(units)                # behaviours first: the many unit tests must not hide them
    best = [i for i in near if i < first][:most] + [i for i in near if i >= first][:3]
    out = [line for i in best for line in (things[i][1], f"    {things[i][2]}", *(f"    {m}" for m in things[i][3]), "")]
    return out + ["Read the nearest test first. COVERED, EXTEND or NEW: Tests/STEWARD.md" if best else "Nothing in the tree is near these words. Try others, then ask for a new behaviour: Tests/STEWARD.md"]
