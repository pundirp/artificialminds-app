#!/usr/bin/env python3
"""The way into main. For whoever merges. Run it from a checkout of main, so that no branch brings its own judge.

  1.  python3 tools/ready.py prepare BRANCH [--read-by AGENT]     makes one merge commit, main plus the branch, here
  2.  the push line that it prints                                puts that commit on ready/<name>: both checks start
  3.  python3 tools/ready.py check BRANCH                         READY or NOT READY, and the line that moves main

A commit goes to main only when a push has made its checks "Quick check" and "Merge gate" green. This tool holds that
rule: do not count on GitHub to refuse a wrong push. So the commit that was
tested is the commit that main becomes. A new merge commit made afterwards is refused, and so is a run started by hand.

Both steps read what the branch does to the tests, against main:
  - what is REFUSED: a tree that breaks its rules (Tests/tree/tree.py: a test with no behaviour, two tests at one level, a
    gate test that is not in GATE.txt), and a change that Tests/tree/DECISIONS.md does not explain: of the gate's list, a
    behaviour that came or went, a mark "waiting" that excuses a red test, a larger budget or number of flaky results
  - the LIST for a second reader: every changed file of the tests and every file of the app whose words to the tests changed,
    and first what went, each new mark "waiting" with its test and reason, and what a check must no longer show. It judges
    nothing. A second agent who did not write the branch reads the diff of those files, and --read-by puts that agent's
    name into the merge commit. Without a name `prepare` prints the list and makes nothing.
One rule on force: a branch ready/<name> is a scratch pointer, and `prepare` may put a newer commit in its place. Nothing
else is ever forced, main least of all. The line for it names that one branch and the commit it holds now, so a push that
somebody else made in between is not lost. A ready branch whose commit is in main already stays: it shows what was merged.

It asks GitHub with gh and fetches with git. It pushes nothing and changes no file: it prints the lines to push. Exit
status 0 for prepared or READY, 1 for a no, 2 when it could not find out.
"""
import argparse
import contextlib
import io
import json
import os
import re
import subprocess
import sys
import tarfile
import tempfile
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "Tests", "tree"))
import tree

REPO = "pundirp/artificialminds-app"
# What makes up the tests: a change in here is read by a second agent.
TESTS = ("Tests", "UITests", "AMCore/Tests", "AMCore/Package.swift", "Testing", ".github", "project.yml", "AGENTS.md", "tools/test.py", "tools/ready.py",
         "tools/plant.py", "tools/check-pages.py", "tools/check-privacy.py", "tools/page-hooks.json", "tools/sync-index-words.py", "tools/test-*", "tools/install-xcodegen.sh")
# The app's own words to the tests: its traces, and the switches it is started with. A test believes them.
TOLD = "[tT]race|TestSwitch"
DECISIONS = "Tests/tree/DECISIONS.md"
LEVELS = {"quick": ("quick.yml", "the quick check"), "gate": ("gate.yml", "the merge gate")}


class Unknown(Exception):
    """GitHub or git gave no answer: nothing can be said."""


def api(path, raw=False):
    p = subprocess.run(["gh", "api", path], capture_output=True)
    if p.returncode:
        raise Unknown(f"GitHub did not answer {path.split('?')[0]}")
    return p.stdout if raw else json.loads(p.stdout)


def git(*words):
    p = subprocess.run(["git", *words], cwd=ROOT, capture_output=True, text=True)
    if p.returncode:
        raise Unknown(f"git {words[0]} did not work: {p.stderr.strip()[:200]}")
    return p.stdout.strip()


def summary(run, level, ask):
    """The level's summary that the run kept, or None."""
    found = [a for a in ask(f"repos/{REPO}/actions/runs/{run}/artifacts?per_page=50")["artifacts"] if a["name"] == "summary" and not a["expired"]]
    if not found:
        return None
    newest = max(found, key=lambda a: a["created_at"])
    with zipfile.ZipFile(io.BytesIO(ask(f"repos/{REPO}/actions/artifacts/{newest['id']}/zip", raw=True))) as z:
        return json.loads(z.read(level + ".json")) if level + ".json" in z.namelist() else None


def level_faults(level, head, main, ask):
    """(why this level is not green for the commit, a line on the run that says so). Pushes count alone, as they do for main."""
    file, name = LEVELS[level]
    runs = ask(f"repos/{REPO}/actions/workflows/{file}/runs?head_sha={head}&event=push&per_page=30")["workflow_runs"]
    runs = sorted((r for r in runs if r["event"] == "push" and r["head_sha"] == head), key=lambda r: r["run_number"], reverse=True)
    if not runs:
        return [f"{name} has no run that a push of this commit started"], ""
    r = runs[0]
    link = f"run {r['id']}"
    if r["status"] != "completed":
        return [f"{name} is still {r['status'].replace('_', ' ')} ({link})"], ""
    s = summary(r["id"], level, ask)
    if r["conclusion"] != "success":
        why = (s or {}).get("problems") or []
        return [f"{name} ended as {r['conclusion']} ({link})" + (f": {why[0]}" if why else "")], ""
    if not s or not s.get("ok"):
        return [f"{name} says success and its summary does not ({link})"], ""
    if level == "gate" and (s.get("head"), s.get("main")) != (head, main):
        return [f"{name} was made with another main or another commit ({link}): prepare again"], ""
    flaky = [x["id"] for x in s["results"] if x["status"] == "flaky"]
    return [], f"{name}: {s['passed']} of {s['expected']} passed" + (f", flaky: {', '.join(flaky)}" if flaky else "") + f" ({link})"


def ready_name(branch):
    return branch if branch.startswith("ready/") else "ready/" + branch.split("/", 1)[-1].replace("/", "-")


@contextlib.contextmanager
def unpacked(commit):
    """The tests of a commit in a folder of their own, so that main's rules can read them."""
    with tempfile.TemporaryDirectory(prefix="am-ready-") as folder:
        there = [p for p in ("Tests", "UITests", "AMCore/Tests", "tools", "Testing") if git("ls-tree", commit, p)]
        data = subprocess.run(["git", "archive", commit, *there], cwd=ROOT, capture_output=True, check=True).stdout
        with tarfile.open(fileobj=io.BytesIO(data)) as t:
            t.extractall(folder, filter="data")
        yield folder


def facts(folder):
    """What two trees are compared by, or None for a commit from before the tree."""
    if not os.path.exists(os.path.join(folder, "Tests", "tree", "checks.json")):
        return None
    whole = tree.load(folder)
    checks = {c["id"]: c for c in whole["checks"]}
    decisions = []
    with contextlib.suppress(OSError), open(os.path.join(folder, DECISIONS), encoding="utf-8") as f:
        decisions = f.read().splitlines()
    return {"decisions": decisions, "gate": set(whole["gate"]) | {i for i, c in checks.items() if c["level"] == "gate"},
            "behaviours": {b["id"] for b in tree.behaviours(whole)},
            "limits": {**{f"the {n} level's {k}": v for n, level in whole["levels"].items() for k, v in level.items()}, **{f"{i}'s {k}": c[k] for i, c in checks.items() for k in ("limit_seconds",) if k in c}},
            "marks": {(b["id"], t["test"], p): w for b in tree.behaviours(whole) for t in b["tests"] if "waiting" in t for w in [t["waiting"]] if isinstance(w, dict) for p in w.get("at", [])},
            "proofs": {i: (c.get("must_print"), c.get("at_least", 1), sorted(c.get("allowed_skips", {}))) for i, c in checks.items()},
            "places": {f"{t['test']} on {p}" for b in tree.behaviours(whole) for t in b["tests"] for p in t.get("places", [t["level"]])} | {f"the check {i}" for i in checks},
            "source": set(tree.swift_tests(folder, tree.UNIT_TESTS)) | set(tree.swift_tests(folder, tree.SCREEN_TESTS))}


def compare(old, new):
    """(what is refused, what a second reader looks at first) of two trees' facts."""
    said = [x for x in new["decisions"] if x not in old["decisions"] and re.match(r"\d{4}-\d\d-\d\d \|", x)]

    def told(*words):
        return any(all(re.search(rf"(?<![\w-]){w}(?![\w-])", x, re.I) for w in words) for x in said)
    no = [f"{i} {'left' if i in old['gate'] else 'entered'} the gate, and no new line of {DECISIONS} names it with the word gate" for i in sorted(old["gate"] ^ new["gate"]) if not told(i, "gate")]
    no += [f"{i} is a new behaviour, and no new line of {DECISIONS} names it" for i in sorted(new["behaviours"] - old["behaviours"]) if not told(i)]
    no += [f"{i} is no behaviour any more, and no new line of {DECISIONS} names it" for i in sorted(old["behaviours"] - new["behaviours"]) if not told(i)]
    marks = [(k, w) for k, w in sorted(new["marks"].items()) if old["marks"].get(k) != w]
    no += [f"{i} may be red now, and no new line of {DECISIONS} names it with the word mark" for i in sorted({k[0] for k, _ in marks}) if not told(i, "mark")]
    waits = [x for x in said if "WAITING" in x]
    no += [f"{len(waits)} tests wait for the steward. One branch may bring one: ask the steward first"] if len(waits) > 1 else []
    grew = [f"{k} grew from {old['limits'][k]} to {v}" for k, v in new["limits"].items() if v > old["limits"].get(k, v)]
    no += [f"{x}, and no new line of {DECISIONS} says budget and owner" for x in grew if "budget" in x and not told("budget", "owner")]
    no += [f"{x}, and no new line of {DECISIONS} says flaky" for x in grew if "flaky" in x and not told("flaky")]
    first = [f"GONE: {x}" for x in sorted(old["source"] - new["source"]) + sorted(old["places"] - new["places"])]
    first += [f"MAY BE RED: {test} on {p}, when it says '{w['says']}'. The reason given: {w['why']}" for (_, test, p), w in marks]
    first += [f"OTHER PROOF: the check {i} had to show {old['proofs'][i]} and has to show {x}" for i, x in new["proofs"].items() if x != old["proofs"].get(i, x)]
    return no, first + grew


def tests_changed(head, main):
    """(what is refused, the list for a second reader) of a merged commit against main."""
    files = [" ".join(x.split("\t")) for x in git("diff", "--name-status", "--no-renames", main, head, "--", *TESTS).splitlines()]
    files += [f"{x}: what the app tells the tests" for x in git("diff", "--name-only", "--no-renames", "-G", TOLD, main, head, "--", "App", "AMCore/Sources").splitlines()]
    with unpacked(main) as a, unpacked(head) as b:
        try:
            broken, old, new = tree.faults(b), facts(a), facts(b)
        except tree.Bad as e:
            return [str(e)], files
        no, first = compare(old, new) if old else ([], [])
    return broken + no, first + files


def list_lines(read, main):
    return ["", f"The tests against main {main[:8]}, {len(read)} line(s). A second agent reads the diff of these files:" if read else "No file of the tests changed."] + ["  " + x for x in read]


def signed(message):
    """(the number of lines, the agent) that the merge commit names, or None."""
    m = re.search(r"^Tests changed: (\d+), read by (\S.*)$", message, re.M)
    return (int(m[1]), m[2].strip()) if m else None


def judge(branch, found, ask=api, changed=tests_changed):
    """(ready, the lines to print). `found` is what look_up() says about the commit on ready/<name>."""
    head, main, faults, good = found["head"], found["main"], [], []
    if not found["holds_main"]:
        faults.append(f"it does not hold the newest main, {main[:8]}, so main cannot become it: prepare again")
    if found.get("branch") and not found["holds_branch"]:
        faults.append(f"{branch} has moved on to {found['branch'][:8]} since it was prepared: prepare again")
    for level in LEVELS:
        bad, line = level_faults(level, head, main, ask)
        faults += bad
        good += [line] if line else []
    refused, read = changed(head, main)
    faults += [f"REFUSED: {x}" for x in refused]
    who = signed(found["message"])
    if read and (not who or who[0] != len(read)):
        faults.append(f"{len(read)} line(s) on the tests and " + (f"{who[1]} read {who[0]}" if who else "nobody has read them") + ": prepare again with --read-by")
    elif read:
        good.append(f"the changes to the tests were read by {who[1]}")
    lines = [("READY" if not faults else "NOT READY") + f": {ready_name(branch)} {head[:8]}"] + ["  " + x for x in faults + good]
    lines += list_lines(read, main)
    if not faults:
        lines += ["", "Move main to this very commit:", f"  git push origin {head}:refs/heads/main"]
    return not faults, lines


def fetch(*branches):
    git("fetch", "-q", "--depth", "300", "origin", *[f"+refs/heads/{b}:refs/remotes/origin/{b}" for b in branches])


def there(branch):
    """The branch's newest commit on GitHub, or an empty text."""
    return git("ls-remote", "origin", f"refs/heads/{branch}").split("\t")[0]


def holds(this, that):
    # GitHub counts it, since a shallow copy here may miss the commit where the two parted.
    return api(f"repos/{REPO}/compare/{that}...{this}?per_page=1")["behind_by"] == 0


def look_up(branch):
    name = ready_name(branch)
    if not there(name):
        raise Unknown(f"there is no branch {name} on GitHub: prepare it and push it first")
    fetch("main", name)
    head, main = git("rev-parse", f"refs/remotes/origin/{name}"), git("rev-parse", "refs/remotes/origin/main")
    newest = there(branch) if branch != name else ""
    return {"head": head, "main": main, "holds_main": holds(head, main), "branch": newest,
            "holds_branch": not newest or holds(head, newest), "message": git("log", "-1", "--format=%B", head)}


def in_main(commit, main):
    """Whether main holds this commit already."""
    def asked():
        return subprocess.run(["git", "merge-base", "--is-ancestor", commit, main], cwd=ROOT, capture_output=True).returncode
    if asked() and git("rev-parse", "--is-shallow-repository") == "true":           # a shallow copy may miss it
        git("fetch", "-q", "--filter=tree:0", "--unshallow", "origin", main, commit)
    answer = asked()
    if answer not in (0, 1):
        raise Unknown(f"git could not say whether main holds {commit[:8]}")
    return answer == 0


def push_line(commit, name, old):
    """The line that puts the commit on ready/<name>. `old` is what stands there now, or "". Nothing else is ever forced."""
    ref = f"refs/heads/{name}"
    assert name.startswith("ready/") and len(name) > len("ready/"), name
    return "git push " + (f"--force-with-lease={ref}:{old} " if old else "") + f"origin {commit}:{ref}"


def prepare(branch, reader, changed=tests_changed):
    """(whether the commit was made, the lines to print)"""
    name = ready_name(branch)
    old = there(name)
    fetch("main", branch, *[name] * bool(old))
    if old and in_main(old, git("rev-parse", "refs/remotes/origin/main")):
        return False, [f"NOT PREPARED: {name} holds {old[:8]}, which is in main already. It shows what was merged and stays. "
                       "Give the branch another name and prepare that"]
    main, head = git("rev-parse", "refs/remotes/origin/main"), git("rev-parse", f"refs/remotes/origin/{branch}")
    if subprocess.run(["git", "merge-base", main, head], cwd=ROOT, capture_output=True).returncode:       # a shallow copy
        git("fetch", "-q", "--filter=blob:none", "--unshallow", "origin", main, head)
    p = subprocess.run(["git", "merge-tree", "--write-tree", "--name-only", "--no-messages", main, head], cwd=ROOT, capture_output=True, text=True)
    if p.returncode == 1:
        return False, [f"NOT PREPARED: {branch} and main conflict in {', '.join(x for x in p.stdout.splitlines()[1:] if x)}. Merge main into the branch first"]
    if p.returncode:
        raise Unknown("git could not try the merge")
    joined = p.stdout.split()[0]
    refused, read = changed(joined, main)
    if refused:
        return False, ["NOT PREPARED: Tests/STEWARD.md says how a test gets in"] + [f"  REFUSED: {x}" for x in refused] + list_lines(read, main)
    if read and not reader:
        return False, [f"NOT PREPARED: a second agent reads this list first. Then: python3 tools/ready.py prepare {branch} --read-by <agent>"] + list_lines(read, main)
    message = f"Merge {branch}\n\nmain {main[:8]} and {head[:8]}, made by tools/ready.py.\n" + (f"Tests changed: {len(read)}, read by {reader}\n" if read else "No file of the tests changed.\n")
    who = [] if git("config", "--default", "", "user.email") else ["-c", "user.name=Claude", "-c", "user.email=noreply@anthropic.com"]
    commit = git(*who, "commit-tree", joined, "-p", main, "-p", head, "-m", message)
    return True, [f"PREPARED: {commit[:8]}, main {main[:8]} plus {branch} {head[:8]}"] + list_lines(read, main) + [
        "", "Push it, and both checks start on it:" if not old else f"Push it, and both checks start on it. It takes the place of {old[:8]}, which is not in main:",
        "  " + push_line(commit, name, old),
        "", f"When they have ended: python3 tools/ready.py check {branch}"]


def main(argv):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("step", choices=("prepare", "check"))
    ap.add_argument("branch")
    ap.add_argument("--read-by", metavar="AGENT", default="", help="the second agent who read the changes to the tests")
    a = ap.parse_args(argv)
    try:
        good, lines = prepare(a.branch, a.read_by.strip()) if a.step == "prepare" else judge(a.branch, look_up(a.branch))
    except (Unknown, OSError, ValueError, KeyError, subprocess.CalledProcessError, zipfile.BadZipFile) as e:
        print(f"NOT READY: it could not be found out. {e}")
        return 2
    print("\n".join(lines))
    return 0 if good else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
