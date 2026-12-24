#!/usr/bin/env python3
"""Plants a known fault and sees whether its test fails. The faults are in Tests/plants/plants.py.

  python3 tools/test.py plant --list                 the faults, with the row each belongs to
  python3 tools/test.py plant NAME [NAME ...]        one fault after the other, in a scratch copy of what is committed
  python3 tools/test.py plant checks                 every fault that this machine can show without a simulator

A screen test's fault needs the Mac. For it the tool sees that the fault still fits the code, and prints the command that
runs it there: the gate's workflow plants it itself, so no commit with a fault in it ever stands in the repository.

The gate's workflow calls these two:
  python3 tools/plant.py --in-place NAMES --lists FOLDER      plants screen faults in this very copy
  python3 tools/plant.py --judge FOLDER NAMES                 reads what the Mac left: did each test fail as it should?
NAMES is a plant, several with commas, the id of a row, or "all".
"""
import os, sys; sys.path[:] = [p for p in sys.path if __name__ != "__main__" or os.path.realpath(p) not in (os.path.dirname(os.path.realpath(__file__)), os.getcwd())]   # Python's own modules alone
import contextlib
import hashlib
import importlib.util
import io
import json
import re
import subprocess
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def load(name, path):
    spec = importlib.util.spec_from_file_location(name, os.path.join(ROOT, path))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


runner = load("runner", "tools/test.py")
book = load("plants", "Tests/plants/plants.py")


class Stale(Exception):
    """The fault no longer fits the code."""


def row_of(plant, root=ROOT):
    row = next((r for r in runner.load_register(root)["rows"] if r["id"] == plant["row"]), None)
    if row is None:
        raise Stale(f"{plant['name']}: the register has no row {plant['row']}")
    return row


def on_the_mac(plant):
    return row_of(plant)["kind"] in ("screen", "build")


def chosen(words):
    """The plants that some words name: their own names, their rows, all, or checks."""
    out = []
    for w in [x for word in words for x in word.split(",") if x]:
        found = [p for p in book.PLANTS.values() if w in (p["name"], p["row"], "all") or (w == "checks" and not on_the_mac(p))]
        if not found:
            raise Stale(f"no planted fault is called {w}: see --list")
        out += [p for p in found if p not in out]
    return out


def place(root, path):
    if not path.startswith("page:"):
        return os.path.join(root, path)
    with open(os.path.join(root, "Pages", "manifest.json"), encoding="utf-8") as f:
        pages = json.load(f)["pages"]
    page = next((v for k, v in pages.items() if k.split("/", 3)[-1] == path[5:]), None)
    if page is None:
        raise Stale(f"the bundle has no page {path[5:]}")
    return os.path.join(root, "Pages", page["name"])


def apply(root, edits, dry=False):
    """Makes the edits, or only sees that each fits."""
    held = {}
    for path, old, new, *times in edits:
        file = place(root, path)
        try:
            if file not in held:
                with open(file, encoding="utf-8") as f:
                    held[file] = f.read()
        except OSError:
            raise Stale(f"{path} is not there any more") from None
        got, want = held[file].count(old), times[0] if times else 1
        if got != want:
            raise Stale(f"in {path} this stands {got} time(s) and not {want}: {old.strip()[:90]!r}. Move the plant with the code")
        held[file] = held[file].replace(old, new)
    if dry:
        return
    for file, text in held.items():
        with open(file, "w", encoding="utf-8") as f:
            f.write(text)
    # A page that the site changed comes into the bundle with its new hash. Without it every page plant would fail for that.
    manifest = os.path.join(root, "Pages", "manifest.json")
    if any(path.startswith("page:") for path, *_ in edits):
        with open(manifest, encoding="utf-8") as f:
            whole = json.load(f)
        for page in whole["pages"].values():
            file = os.path.join(root, "Pages", page["name"])
            if file in held:
                page["hash"] = hashlib.sha256(held[file].encode()).hexdigest()
        with open(manifest, "w", encoding="utf-8") as f:
            json.dump(whole, f)


def faults(root=ROOT):
    """What is wrong with the plants themselves: a fault that no longer fits, a row without one, one that nothing plants."""
    out = []
    rows = {r["id"]: r for r in runner.load_register(root)["rows"]}
    for plant in book.PLANTS.values():
        if plant["row"] not in rows:
            out.append(f"{plant['name']}: the register has no row {plant['row']}")
            continue
        try:
            apply(root, plant["edits"], dry=True)
        except Stale as e:
            out.append(f"{plant['name']}: {e}")
        if plant["passes"] and rows[plant["row"]]["kind"] != "screen":
            out.append(f"{plant['name']}: only a screen test can be asked to stay green")
        if on_the_mac(plant) and not (plant["switches"] or plant["page"] or plant["edits"]) and rows[plant["row"]]["area"] != "Logic with no screen" \
                and plant["row"] != "release-build" and not any(f'"{plant["name"]}"' in new for _, _, new, *_ in book.APP):
            out.append(f"{plant['name']}: nothing in APP plants it")
    try:
        apply(root, book.APP, dry=True)
    except Stale as e:
        out.append(f"the screen plants: {e}")
    has = {p["row"] for p in book.PLANTS.values() if not p["passes"]}
    out += [f"{id}: a row of the quick check or the gate with no planted fault, so nobody has seen it fail" for id, r in rows.items()
            if {"quick", "gate"} & set(r["levels"]) and id not in has]
    return out


# ---------------------------------------------------------------- on Linux

def scratch(root):
    """A copy of what is committed or changed here, beside the repository's own folder. Returns its path."""
    folder = tempfile.mkdtemp(prefix="am-plant-")
    now = subprocess.run(["git", "stash", "create"], cwd=root, capture_output=True, text=True).stdout.strip() or "HEAD"
    subprocess.run(["git", "worktree", "add", "-q", "--detach", folder, now], cwd=root, check=True)
    parts = "Tests/pages/node_modules"
    if os.path.isdir(os.path.join(root, parts)):
        os.symlink(os.path.realpath(os.path.join(root, parts)), os.path.join(folder, parts))
    return folder


def run_check(plant, folder):
    """(whether the test failed as it should, what to say)"""
    row = row_of(plant)
    if plant["needs"] and not runner.shutil.which(plant["needs"]):
        return None, f"cannot be shown here: {plant['needs']} is not installed. Run it on a machine that has it"
    level = "quick" if "quick" in row["levels"] else "gate"
    apply(folder, plant["edits"])
    try:
        said = io.StringIO()
        with contextlib.redirect_stdout(said):
            r = runner.run_row(row, folder, os.path.join(folder, "artifacts", "plant"))
    finally:
        subprocess.run(["git", "checkout", "-q", "--", "."], cwd=folder, check=True)
    text = "\n".join(x for x in r["why"] + r.get("tail", []) if not x.lstrip().startswith("note "))
    if r["status"] == "passed":
        return False, f"{row['id']} passed with the fault in it, so it does not see it"
    if r["status"] != "failed" or not re.search(plant["says"], text):
        return False, f"{row['id']} ended as {r['status']}, and not for this fault: {text[-400:]}"
    line = next((x for x in text.splitlines() if re.search(plant["says"], x)), r["why"][0])
    return True, f"{row['id']} ({level}) failed as it should: {line.strip()[:200]}"


def here(root=ROOT):
    branch = subprocess.run(["git", "branch", "--show-current"], cwd=root, capture_output=True, text=True).stdout.strip()
    return branch or "<branch>"


def run(words):
    plants, bad, folder = chosen(words), 0, None
    try:
        for plant in plants:
            print(f"-- {plant['name']}: {plant['what']}", flush=True)
            if on_the_mac(plant):
                folder = folder or scratch(ROOT)
                apply(folder, book.APP, dry=True)
                print("   it still fits the code. To see its test fail on the owner's Mac:")
                print(f"   gh workflow run gate.yml --ref {here()} -f ref={here()} -f plants={plant['name']}")
                continue
            folder = folder or scratch(ROOT)
            good, what = run_check(plant, folder)
            print(f"   {'yes' if good else 'not shown' if good is None else 'NO'}: {what}")
            bad += good is False
    finally:
        if folder:
            subprocess.run(["git", "worktree", "remove", "--force", folder], cwd=ROOT)
    print(f"{len(plants)} planted fault(s), {bad} not caught")
    return 1 if bad else 0


# ---------------------------------------------------------------- on the Mac

def rounds(plants):
    """{(round, device): [plant]}: one fault for each test in a round, so a test with two faults runs in two rounds."""
    out, count = {}, {}
    for plant in plants:
        if row_of(plant)["kind"] != "screen":
            continue
        n = count[plant["row"]] = count.get(plant["row"], 0) + 1
        for short in plant["devices"]:
            out.setdefault((n, short), []).append(plant)
    return out


def swift(text):
    return json.dumps(text, ensure_ascii=False)


def in_place(words, lists):
    plants = [p for p in chosen(words) if on_the_mac(p)]
    apply(ROOT, book.APP)
    now = {}
    os.makedirs(lists, exist_ok=True)
    for (n, short), some in sorted(rounds(plants).items()):
        with open(os.path.join(lists, f"tests-{short}-round{n}.txt"), "w", encoding="utf-8") as f:
            for plant in some:
                row = row_of(plant)
                now[f"{n} {row['tests'][0].split('/')[1]}"] = plant["name"]
                f.write(f"-only-testing:{row.get('bundle', runner.SCREEN_BUNDLE)}/{row['tests'][0]}\n")
        print(f"round {n} on {short}: {len(some)} planted fault(s)")

    def table(name, kind, pairs):
        return f"    static let {name}: {kind} = [" + (", ".join(f"{swift(k)}: {v}" for k, v in pairs) or ":") + "]\n"
    with open(os.path.join(ROOT, "UITests", "Finger", "FingerCase.swift"), "a", encoding="utf-8") as f:
        f.write("\n/// Written by tools/plant.py in a scratch copy, never committed.\nenum Plants {\n"
                + table("now", "[String: String]", [(k, swift(v)) for k, v in now.items()])
                + table("switches", "[String: [String]]", [(p["name"], "[" + ", ".join(map(swift, p["switches"])) + "]") for p in plants if p["switches"]])
                + table("pages", "[String: String]", [(p["name"], swift("(function () { " + p["page"] + " })()")) for p in plants if p["page"]])
                + "}\n")
    return 0


def judge(folder, words, out=None):
    """Each planted fault must have made its test fail, and for its own reason."""
    plants, expected, results = [p for p in chosen(words) if on_the_mac(p)], [], []
    for (n, short), some in sorted(rounds(plants).items()):
        cases = {}
        text = runner.found(folder, f"screen-{short}-round{n}.json")
        with contextlib.suppress(ValueError, AttributeError):
            runner.walk_cases(json.loads(text).get("testNodes", []), cases)
        for plant in some:
            row = {"id": f"{plant['name']} on {short}", "name": plant["what"], "kind": "screen"}
            expected.append(row)
            case = cases.get(row_of(plant)["tests"][0])
            if case is None:
                continue                                    # it shows as "did not run"
            r = runner.judge_case(case)
            said = " / ".join(r["why"])
            if plant["passes"]:
                good = r["status"] == "passed"
                results.append({**row, "status": "passed" if good else "failed", "seconds": r["seconds"], "notes": ["no fault, and the test stayed green, as it should"] if good else [],
                                "why": [] if good else [f"a false alarm: this change is no fault, and {plant['row']} said: {said[:300]}"]})
                continue
            good = r["status"] == "failed" and re.search(plant["says"], said)
            why = f"{plant['row']} said: {said[:300]}" if r["status"] == "failed" else f"{plant['row']} {r['status']} with the fault in the app"
            results.append({**row, "status": "passed" if good else "failed", "seconds": r["seconds"], "notes": [why] if good else [],
                            "why": [] if good else [why + ("" if r["status"] != "failed" else f". It should say: {plant['says']}")]})
    for plant in plants:
        if row_of(plant)["kind"] == "build":
            row = {"id": plant["name"], "name": plant["what"], "kind": "build"}
            expected.append(row)
            with contextlib.suppress(ValueError, KeyError, IndexError):
                r = {x["id"]: x for x in json.loads(runner.found(folder, "gate-build.json"))["results"]}[plant["row"]]
                said = " / ".join(r["why"] + r.get("tail", []))
                good = r["status"] == "failed" and re.search(plant["says"], said)
                results.append({**row, "status": "passed" if good else "failed", "seconds": r["seconds"], "why": [] if good else [said[:300] or "the check passed"],
                                "notes": [said[:300]] if good else []})
    s = runner.summarise("plants", " ".join(words), expected, results, 0, None)
    s["notes"].append("passed means here: the test failed with this fault in the app, and said why")
    if not expected:
        s["problems"].append("no planted fault for the Mac was asked for")
    with contextlib.suppress(ValueError, KeyError):
        asked = json.loads(runner.found(folder, "jobs.json"))
        s["cause"] = runner.what_stopped(folder, asked, [], [])
        s["problems"] = s["cause"][:1] + s["problems"]
    s["ok"], s["partial"] = not s["problems"], False
    return runner.finish(s, out or os.path.join(ROOT, "artifacts", "test-results"), "plants")


def main(argv):
    try:
        if argv[:1] == ["--list"]:
            for p in book.PLANTS.values():
                print(f"{'Mac  ' if on_the_mac(p) else 'Linux'} {p['name']} ({p['row']}): {p['what']}")
            return 0
        if argv[:1] == ["--in-place"] and len(argv) == 4 and argv[2] == "--lists":
            return in_place([argv[1]], argv[3])
        if argv[:1] == ["--judge"] and len(argv) == 3:
            return judge(argv[1], [argv[2]])
        if argv and not argv[0].startswith("-"):
            return run(argv)
    except (Stale, runner.Bad) as e:
        print(f"STOPPED: {e}")
        return 2
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
