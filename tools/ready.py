#!/usr/bin/env python3
"""Is this branch ready to be merged into main? For whoever merges, before every merge.

  python3 tools/ready.py BRANCH

READY needs all four, for the branch's newest commit and no other:
  1. it holds the newest main, so what was tested is what main will be
  2. the quick check passed on it
  3. the merge gate passed on it, with that main in it
  4. no run is still going that could say otherwise
A run that is missing, skipped, cancelled or red is a no. It then prints the "looser than main" list: every test, check,
row and limit that the branch weakened (Tests/pipeline/looser.py). An empty list says "nothing made looser". When it is
not empty, a second agent who did not write the branch reads each line and signs in the merge commit:

  Looser: <number of lines>, read by <agent>

Run it from a checkout of main, so that the branch does not bring its own judge. It asks GitHub with gh and fetches with
git, reads alone, and changes nothing. Exit status 0 for READY, 1 for NOT READY, 2 when it could not find out.
"""
import io
import json
import os
import subprocess
import sys
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "Tests", "pipeline"))
import looser

REPO = "pundirp/artificialminds-app"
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


def runs_for(level, branch, head, ask):
    """The runs of a level's workflow that tested this commit, the newest first. A gate started by hand runs from main and
    names what it tests in its title, so its summary is asked for the commit."""
    file = LEVELS[level][0]
    out = list(ask(f"repos/{REPO}/actions/workflows/{file}/runs?head_sha={head}&per_page=30")["workflow_runs"])
    if level == "gate":
        out = [r for r in out if r["event"] != "workflow_dispatch"]
        for r in ask(f"repos/{REPO}/actions/workflows/{file}/runs?event=workflow_dispatch&per_page=30")["workflow_runs"]:
            if r["display_title"].split()[-1] in (branch, head) and r["display_title"].startswith("Merge gate"):
                out.append(r)
    return sorted(out, key=lambda r: r["run_number"], reverse=True)


def level_faults(level, branch, head, main, ask):
    """(why this level is not green for the commit, a line on the run that says so)"""
    name = LEVELS[level][1]
    for r in runs_for(level, branch, head, ask):
        link = f"run {r['id']}"
        if r["status"] != "completed":
            return [f"{name} is still {r['status'].replace('_', ' ')} ({link})"], ""
        s = summary(r["id"], level, ask) if r["conclusion"] not in ("skipped",) else None
        if level == "gate" and r["event"] == "workflow_dispatch" and (s or {}).get("head") != head:
            continue                                    # it tested an older commit of the branch
        if r["conclusion"] != "success":
            why = (s or {}).get("problems") or []
            return [f"{name} ended as {r['conclusion']} ({link})" + (f": {why[0]}" if why else "")], ""
        if not s or not s.get("ok"):
            return [f"{name} says success and its summary does not ({link})"], ""
        if level == "gate" and (s.get("head"), s.get("main")) != (head, main):
            return [f"{name} was made with another main or another commit ({link}): run it again"], ""
        flaky = [x["id"] for x in s["results"] if x["status"] == "flaky"]
        return [], f"{name}: {s['passed']} of {s['expected']} passed" + (f", flaky: {', '.join(flaky)}" if flaky else "") + f" ({link})"
    return [f"{name} has no run for this commit"], ""


def judge(branch, ask=api, commits=None, trees=None):
    """(ready, lines to print, the looser list)"""
    head, main, holds = (commits or commits_of)(branch)
    faults, good = [], []
    if not holds:
        faults.append(f"the branch does not hold the newest main, {main[:8]}: merge main into it and let both checks run again")
    for level in LEVELS:
        bad, line = level_faults(level, branch, head, main, ask)
        faults += bad
        good += [line] if line else []
    made = looser.looser(*(trees or trees_of)(head, main))
    lines = [("READY" if not faults else "NOT READY") + f": {branch} {head[:8]}"]
    lines += ["  " + f for f in faults] + ["  " + g for g in good]
    lines += ["", f"Looser than main {main[:8]}: {len(made)} line(s). A second agent reads and signs them:" if made else "nothing made looser"]
    lines += ["  " + x for x in made]
    return not faults, lines, made


def commits_of(branch):
    git("fetch", "-q", "--depth", "300", "origin", "+refs/heads/main:refs/remotes/origin/main", f"+refs/heads/{branch}:refs/remotes/origin/{branch}")
    head, main = git("rev-parse", f"refs/remotes/origin/{branch}"), git("rev-parse", "refs/remotes/origin/main")
    # GitHub counts it, since a shallow copy here may miss the commit where the two parted.
    return head, main, api(f"repos/{REPO}/compare/{main}...{head}?per_page=1")["behind_by"] == 0


def trees_of(head, main):
    return looser.GitTree(ROOT, main), looser.GitTree(ROOT, head)


def main(argv):
    if len(argv) != 1 or argv[0].startswith("-"):
        print(__doc__)
        return 2
    try:
        ready, lines, _ = judge(argv[0])
    except (Unknown, OSError, ValueError, KeyError, subprocess.CalledProcessError, zipfile.BadZipFile) as e:
        print(f"NOT READY: it could not be found out. {e}")
        return 2
    print("\n".join(lines))
    return 0 if ready else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
