#!/usr/bin/env python3
"""The gate tests what a merge would make: the branch with the newest main joined in. Nothing of it is pushed.

  python3 Tests/gate/join_main.py --plan REF NAME   once, on Linux: which commit, which main, and do they join?
  python3 Tests/gate/join_main.py --join MAIN       in a checked out branch: joins that main into it, in this copy alone

--plan writes head, main, join (yes or no) and trouble to $GITHUB_OUTPUT, so that every job of a run tests one tree, also
when main moves while the owner's Mac is waited for. REF is the name of a branch or a full commit of this repository:
anything else is refused before a Mac sees it, so no stranger's pull request can be tested by its number or commit. NAME is
the branch it came by. A branch ready/... holds the very commit that main will become (tools/ready.py makes it), so nothing
is joined into that one: when it does not hold the newest main, the run ends and says so.
"""
import os, sys; sys.path[:] = [p for p in sys.path if __name__ != "__main__" or os.path.realpath(p) not in (os.path.dirname(os.path.realpath(__file__)), os.getcwd())]   # Python's own modules alone
import re
import subprocess

REPO = "https://github.com/pundirp/artificialminds-app.git"


class Refused(Exception):
    pass


def git(*words, cwd=None, may_fail=False):
    p = subprocess.run(["git", *words], cwd=cwd, capture_output=True, text=True)
    if p.returncode and not may_fail:
        raise Refused(f"git {words[0]} did not work")          # never its own words: they can hold a path
    return p


def plan(ref, folder, repo=REPO, name=""):
    """(head, main, whether they must be joined, the files that conflict)"""
    if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._/-]*", ref) or ".." in ref or ref.startswith("refs/"):
        raise Refused("this is no name of a branch and no commit")
    git("init", "-q", folder)
    git("fetch", "-q", "--filter=tree:0", repo, "+refs/heads/*:refs/remotes/origin/*", cwd=folder)
    named = git("rev-parse", "-q", "--verify", f"refs/remotes/origin/{ref}^{{commit}}", cwd=folder, may_fail=True).stdout.strip()
    if not named and not re.fullmatch(r"[0-9a-f]{40}", ref):
        raise Refused("there is no such branch; a commit is given with all its 40 digits")
    head, main = named or ref, git("rev-parse", "refs/remotes/origin/main", cwd=folder).stdout.strip()
    if not git("branch", "-r", "--contains", head, cwd=folder, may_fail=True).stdout.strip():
        raise Refused("this commit is on no branch of this repository")
    def holds(this, that):
        return git("merge-base", "--is-ancestor", that, this, cwd=folder, may_fail=True).returncode == 0
    if holds(head, main) or holds(main, head):        # a commit of main itself is tested as it is
        return head, main, False, []
    if name.startswith("ready/"):
        raise Refused(f"main has moved to {main[:8]} and this commit does not hold it, so main cannot become it. Make it again: python3 tools/ready.py prepare <branch>")
    p = git("merge-tree", "--write-tree", "--name-only", "--no-messages", head, main, cwd=folder, may_fail=True)
    if p.returncode not in (0, 1):
        raise Refused("git could not try the merge")
    return head, main, True, p.stdout.split("\n")[1:] if p.returncode else []


def join(main, folder=".", repo=REPO):
    head = git("rev-parse", "HEAD", cwd=folder).stdout.strip()
    shallow = git("rev-parse", "--is-shallow-repository", cwd=folder).stdout.strip() == "true"
    git("fetch", "-q", "--filter=blob:none", *(["--unshallow"] if shallow else []), repo, head, main, cwd=folder)
    p = git("-c", "user.name=gate", "-c", "user.email=gate@invalid", "merge", "-q", "--no-edit", "--no-ff", main, cwd=folder, may_fail=True)
    if p.returncode:
        raise Refused("main does not join this branch without a conflict: merge main into the branch first")


def main(argv):
    if len(argv) != {"--plan": 3, "--join": 2}.get(argv[0] if argv else ""):
        print("STOPPED: --plan REF NAME or --join MAIN")
        return 2
    try:
        if argv[0] == "--join":
            join(argv[1])
            print(f"GATE the newest main, {argv[1][:8]}, is joined into this copy")
            return 0
        head, newest, needed, conflicts = plan(argv[1], os.path.join(os.environ.get("RUNNER_TEMP", "."), "join"), name=argv[2])
    except Refused as e:
        return say(f"The gate cannot test this: {e}", {})
    conflicts = [c for c in conflicts if c]
    values = {"head": head, "main": newest, "join": "yes" if needed else "no"}
    if conflicts:
        return say(f"The branch does not join the newest main ({newest[:8]}) without a conflict in {', '.join(conflicts[:8])}"
                   f"{' and more' if len(conflicts) > 8 else ''}. Merge main into the branch and push", values)
    write(values)
    print(f"The gate tests {head[:8]}" + (f" with main {newest[:8]} joined in, because the branch does not hold it yet" if needed else f". Nothing is joined in, the newest main is {newest[:8]}"))
    return 0


def say(trouble, values):
    write({**values, "trouble": trouble})
    print(f"::error::{trouble}")
    return 1


def write(values):
    if os.environ.get("GITHUB_OUTPUT"):
        with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as f:
            f.write("".join(f"{k}={v}\n" for k, v in values.items()))


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
