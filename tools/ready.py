#!/usr/bin/env python3
"""The way into main. For whoever merges. Run it from a checkout of main, so that no branch brings its own judge.

  1.  python3 tools/ready.py prepare BRANCH [--read-by AGENT]     makes one merge commit, main plus the branch, here
  2.  the push line that it prints                                puts that commit on ready/<name>: both checks start
  3.  python3 tools/ready.py check BRANCH                         READY or NOT READY, and the line that moves main

main takes a commit only when a push has made its checks "Quick check" and "Merge gate" green. So the commit that was
tested is the commit that main becomes. A new merge commit made afterwards is refused, and so is a run started by hand.

Both steps print the "looser than main" list: every test, check, row and limit that the branch weakened
(Tests/pipeline/looser.py). When it is not empty, a second agent who did not write the branch reads each line, and
--read-by puts that agent's name into the merge commit. Without a name `prepare` prints the list and makes nothing.
One rule on force: a branch ready/<name> is a scratch pointer, and `prepare` may put a newer commit in its place. Nothing
else is ever forced, main least of all. The line for it names that one branch and the commit it holds now, so a push that
somebody else made in between is not lost. A ready branch whose commit is in main already stays: it shows what was merged.

A loss that was accepted until a day (Tests/pipeline/accepted-losses.json) is printed above the list once that day has
passed. It stops nothing.

It asks GitHub with gh and fetches with git. It pushes nothing and changes no file: it prints the lines to push. Exit
status 0 for prepared or READY, 1 for a no, 2 when it could not find out.
"""
import os, sys; sys.path[:] = [p for p in sys.path if __name__ != "__main__" or os.path.realpath(p) not in (os.path.dirname(os.path.realpath(__file__)), os.getcwd())]   # Python's own modules alone
import argparse
import importlib.util
import io
import json
import re
import subprocess
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if "looser" not in sys.modules:                  # by its path: nothing else can stand in for it
    spec = importlib.util.spec_from_file_location("looser", os.path.join(ROOT, "Tests", "pipeline", "looser.py"))
    sys.modules["looser"] = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(sys.modules["looser"])
looser = sys.modules["looser"]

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


def list_lines(made, main):
    late = looser.overdue(looser.FolderTree(ROOT))
    return [""] * bool(late) + late + ["", f"Looser than main {main[:8]}: {len(made)} line(s). A second agent reads them:" if made else "nothing made looser"] + ["  " + x for x in made]


def signed(message):
    """(the number of lines, the agent) that the merge commit names, or None."""
    m = re.search(r"^Looser: (\d+), read by (\S.*)$", message, re.M)
    return (int(m[1]), m[2].strip()) if m else None


def judge(branch, found, ask=api, trees=None):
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
    made = looser.looser(*(trees or trees_of)(head, main))
    who = signed(found["message"])
    if made and (not who or who[0] != len(made)):
        faults.append(f"{len(made)} line(s) are looser and " + (f"{who[1]} read {who[0]}" if who else "nobody has read them") + ": prepare again with --read-by")
    elif made:
        good.append(f"the list below was read by {who[1]}")
    lines = [("READY" if not faults else "NOT READY") + f": {ready_name(branch)} {head[:8]}"] + ["  " + x for x in faults + good]
    lines += list_lines(made, main)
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


def prepare(branch, reader, trees=None):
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
    tree = p.stdout.split()[0]
    made = looser.looser(*(trees or trees_of)(tree, main))
    if made and not reader:
        return False, [f"NOT PREPARED: a second agent reads this list first. Then: python3 tools/ready.py prepare {branch} --read-by <agent>"] + list_lines(made, main)
    message = f"Merge {branch}\n\nmain {main[:8]} and {head[:8]}, made by tools/ready.py.\n" + (f"Looser: {len(made)}, read by {reader}\n" if made else "Nothing made looser.\n")
    who = [] if git("config", "--default", "", "user.email") else ["-c", "user.name=Claude", "-c", "user.email=noreply@anthropic.com"]
    commit = git(*who, "commit-tree", tree, "-p", main, "-p", head, "-m", message)
    return True, [f"PREPARED: {commit[:8]}, main {main[:8]} plus {branch} {head[:8]}"] + list_lines(made, main) + [
        "", "Push it, and both checks start on it:" if not old else f"Push it, and both checks start on it. It takes the place of {old[:8]}, which is not in main:",
        "  " + push_line(commit, name, old),
        "", f"When they have ended: python3 tools/ready.py check {branch}"]


def trees_of(head, main):
    return looser.GitTree(ROOT, main), looser.GitTree(ROOT, head)


def main(argv):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("step", choices=("prepare", "check"))
    ap.add_argument("branch")
    ap.add_argument("--read-by", metavar="AGENT", default="", help="the second agent who read the looser list")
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
