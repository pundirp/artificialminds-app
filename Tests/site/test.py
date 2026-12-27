#!/usr/bin/env python3
"""The tests of the website, against copies of it in folders. They never open the live site.

Before a publish, one command. It reads both folders and changes neither:

  python3 Tests/site/test.py prepublish --base CLONE --overlay CHANGED [--deleted deleted.txt]
      CLONE is a clone of the published site, CHANGED holds the changed files alone, each at its path in the site, and deleted.txt
      names the files that go, one on each line. The first line it prints is the answer, and the exit status is the same answer:
        PASS (0)   nothing is broken, and nothing is other for a reader
        READ (3)   nothing is broken. What a reader will find changed is listed: publish when each line is meant
        FAIL (1)   something is broken: do not publish
        STOP (2)   the test itself could not run, and the line says why
      After PASS, or READ when each line is meant, put the line "Short test: read" into the commit message of the site.
      --keep FOLDER holds finished walks for the next time (~/.cache/site-walks when it is not given).

The whole site, as GitHub runs it (.github/workflows/site.yml):

  python3 Tests/site/test.py whole --site FOLDER [--old FOLDER] [--engines files,webkit] [--part 1/2] [--only id,id]
  python3 Tests/site/test.py join FOLDER         joins the results of the machines and writes the summary, state.json and issue.md
  python3 Tests/site/test.py look --repo CLONE   what the hourly run has to do: site.yml asks it
  python3 Tests/site/test.py tree                checks Tests/tree/site/ against the tests that are there

What is tested stands in Tests/tree/site/, one file for each area. Python 3 standard library only.
"""
import argparse
import filecmp
import glob
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "artifacts", "test-results", "site")
INSTALL = "cd Tests/pages && npm ci --ignore-scripts --no-audit --no-fund && npx playwright install --with-deps webkit chromium && cd ../.."
NAMES = {"files": "the files", "webkit": "Safari's engine", "chromium": "Chrome's engine", "firefox": "Firefox"}
READ = re.compile(r"^Short test: read\b", re.M)
DAILY = "stats/data.json"


class Stop(Exception):
    """The tests could not run. The text says why, in words a reader of the summary can act on."""


def text(path):
    with open(path, encoding="utf-8", errors="replace") as f:
        return f.read()


def put(path, words):
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        f.write(words)


# ---- the tree
def tree(root=ROOT):
    """Every test of Tests/tree/site/ with what it says, in the order of the areas."""
    areas = sorted((json.loads(text(f)) for f in glob.glob(os.path.join(root, "Tests", "tree", "site", "*.json"))), key=lambda a: a["order"])
    return {t["test"].split("#")[1]: (b["says"], t["test"].split("#")[0]) for a in areas for b in a["behaviours"] for t in b["tests"]}


def check_tree():
    rows, there = tree(), {}
    for f in ("files.mjs", "files-more.mjs", "visit.mjs", "shared.mjs", "pieces.mjs", "run.mjs", "crawl/outcomes.mjs"):
        code = text(os.path.join(HERE, f))
        found = re.findall(r"\btest\('(site-[\w-]+)'|^  '(site-[\w-]+)': \(|\bAFTER = '(site-[\w-]+)'", code, re.M)
        for block in re.findall(r"\b(?:also:|ALSO =) \[([^\]]*)\]", code):
            found += [(x,) for x in re.findall(r"'(site-[\w-]+)'", block)]
        there.update({next(filter(None, x)): "Tests/site/" + f for x in found})
    bad = [f"{x} is a test with no behaviour in Tests/tree/site/" for x in there if x not in rows]
    bad += [f"{x} stands in the tree, and {f} has no such test" for x, (_, f) in rows.items() if there.get(x) != f]
    print("\n".join(bad + [f"{len(rows)} tests in the tree, {len(there)} in the files"]))
    return 1 if bad else 0


# ---- running
def run(site, out, *more, log=None):
    if not os.path.isdir(os.path.join(ROOT, "Tests", "pages", "node_modules", "playwright")):
        raise Stop(f"the browser tools are not installed. Run: {INSTALL}")
    if not shutil.which("node"):
        raise Stop("node is not installed")
    for f in glob.glob(os.path.join(out, "*.json")) + glob.glob(os.path.join(out, "*.png")):
        os.remove(f)                               # an old result must not stand for a run that ended early
    os.makedirs(out, exist_ok=True)
    return subprocess.call(["node", os.path.join(HERE, "run.mjs"), "--site", site, "--out", out, *more], cwd=ROOT,
                           stdin=subprocess.DEVNULL, stdout=log, stderr=subprocess.STDOUT if log else None)


def results(folder):
    parts = [json.loads(text(f)) for e in NAMES for f in sorted(glob.glob(os.path.join(folder, "**", e + ".json"), recursive=True))]
    for p in parts:
        if p.get("error"):
            raise Stop(p["error"] + (f" Both browsers: {INSTALL}" if "not installed" in p["error"] else ""))
    return parts


def lines(items):
    """The same fault or change in two browsers is one line: page, where, and what a reader sees. Each page's first comes first."""
    seen = {}
    for x in items:
        k = seen.setdefault((x["page"], re.sub(r"[\d.]+", "0", x["says"])), {"says": x["says"], "id": x.get("id"), "at": []})
        for w in x.get("widths") or [x.get("width")]:
            at = f"{NAMES[x['engine']]} at {w}" if w else NAMES[x["engine"]]
            if at not in k["at"]:
                k["at"].append(at)
    first, later, pages = [], [], set()
    for (page, _), f in seen.items():
        line = f"{page}: {' '.join(f['says'].split())} ({', '.join(f['at'][:3])}{f'; {f['id']}' if f['id'] else ''})"
        (later if page in pages else first).append(line)
        pages.add(page)
    return first + later


# ---- before a publish
def build(base, overlay, deleted, to):
    for folder, name in ((base, "--base"), (overlay, "--overlay")):
        if not os.path.isdir(folder):
            raise Stop(f"{name} is no folder: {folder}")
    if not os.path.isfile(os.path.join(base, "index.html")):
        raise Stop("--base is no copy of the website: its index.html is not there")
    files = lambda d: {os.path.relpath(os.path.join(b, f), d) for b, _, l in os.walk(d) for f in l if f != ".DS_Store" and ".git" not in os.path.relpath(b, d).split(os.sep)}
    shutil.copytree(base, to, ignore=shutil.ignore_patterns(".git"), dirs_exist_ok=True)
    there, changed = files(to), 0
    for f in sorted(files(overlay)):
        new, old = os.path.join(overlay, f), os.path.join(to, f)
        if os.path.islink(new):
            raise Stop(f"{f} is a link and not a file")
        # Paths that differ in capitals alone: on the owner's Mac both are one file, on GitHub they are two.
        twin = next((x for x in there if x.lower() == f.lower() and x != f), None)
        if twin:
            raise Stop(f"the changed file {f} differs from {twin} in its capitals alone")
        if f in there and filecmp.cmp(new, old, shallow=False):
            continue
        changed += 1
        os.makedirs(os.path.dirname(old), exist_ok=True)
        shutil.copyfile(new, old)
    for f in [x.strip().removeprefix("./").lstrip("/") for x in text(deleted).splitlines() if x.strip()] if deleted else []:
        if f not in there or os.path.exists(os.path.join(overlay, f)):
            raise Stop(f"--deleted names what is not in the site, or what is in the changed files as well: {f}")
        os.remove(os.path.join(to, f))
        changed += 1
    if not changed:
        raise Stop("nothing changed: every file of the overlay is already in the published site, and nothing is deleted")
    return changed


def prepublish(a):
    began, scratch, log = time.time(), tempfile.mkdtemp(prefix="site-prepublish-"), os.path.join(OUT, "run.log")
    try:
        new, n = os.path.join(scratch, "site"), 0
        if a.deleted and not os.path.isfile(a.deleted):
            raise Stop(f"--deleted names no file: {a.deleted}")
        n = build(a.base, a.overlay, a.deleted, new)
        os.makedirs(OUT, exist_ok=True)
        with open(log, "w", encoding="utf-8") as f:
            code = run(new, OUT, "--old", os.path.abspath(a.base), "--cut", "yes", "--engines", "files,webkit,chromium", "--walks", os.path.abspath(os.path.expanduser(a.keep)), log=f)
        parts = results(OUT)
        if len(parts) < 3:
            raise Stop(next((x for x in text(log).splitlines() if x.startswith("ERROR")), f"the run ended with status {code}, see {log}"))
        faults, changes = lines([f for p in parts for f in p["faults"]]), lines([c for p in parts for c in p["changes"]])
        what = f"{n} changed file(s), {max(p['pages'] for p in parts)} page(s) opened, {sum(p['visits'] for p in parts)} visits in two browsers"
        if code and not faults:
            raise Stop(f"the run ended with status {code} and named no fault, see {log}")
        put(os.path.join(OUT, "changes.txt"), "\n".join(changes) + "\n")
        stuck = lines([c for p in parts for c in p.get("stuck", [])])
        if faults:
            code, said = 1, [f"FAIL: {len(faults)} fault(s). {what}."] + faults[:20] + ([f"and {len(faults) - 20} more, all in {log}"] if len(faults) > 20 else [])
        elif changes:
            code, said = 3, [f"READ: nothing is broken, and {len(changes)} thing(s) are other for a reader. {what}."]
        else:
            code, said = 0, [f"PASS: nothing is broken, and nothing is other for a reader. {what}."]
        said += (["Other for a reader:"] if faults and changes else []) + changes[:40] + ([f"and {len(changes) - 40} more, all in {os.path.join(OUT, 'changes.txt')}"] if len(changes) > 40 else [])
        said += ["Made a second time, because the page gave no answer: " + x for x in stuck]
        if code != 1:
            said.append(('When each line is meant, put' if changes else 'Put') + ' this line into the commit message of the site: "Short test: read"')
    except Stop as e:
        code, said = 2, [f"STOP: the test could not run: {e}"]
    finally:
        shutil.rmtree(scratch, ignore_errors=True)
    print("\n".join([*said, f"It took {round(time.time() - began)} seconds."]))
    return code


# ---- the hourly run
def git(repo, *args):
    p = subprocess.run(["git", "-C", repo, *args], capture_output=True, text=True)
    return p.stdout if p.returncode == 0 else None


def look(a):
    """Prints what site.yml has to do, as lines for GITHUB_OUTPUT: commit, old (the last commit that passed), go, read."""
    last = json.loads(text(a.state)) if a.state and os.path.exists(a.state) else {}
    head = a.commit or git(a.repo, "rev-parse", "HEAD").strip()
    if git(a.repo, "cat-file", "-e", head + "^{commit}") is None:
        raise Stop(f"the website has no commit {head[:12]}")
    passed, tested = (x if x and git(a.repo, "cat-file", "-e", x + "^{commit}") is not None else "" for x in (last.get("passed"), last.get("tested")))
    since = lambda x: [f for f in (git(a.repo, "diff", "--name-only", x, head) or "").splitlines() if f != DAILY]
    done = tested and last.get("tests") == a.tests and last.get("state") != "lost" and not since(tested)
    old = passed if passed and since(passed) else ""
    # Every publish since the last good one was read by the short test's reader, or somebody says so by hand.
    unread = [c for c in (git(a.repo, "rev-list", f"{old}..{head}", "--", ".", f":!{DAILY}") or "").split() if old and not READ.search(git(a.repo, "log", "-1", "--format=%B", c))]
    go = a.always or not done
    print(f"commit={head}\nold={old}\ngo={'true' if go else 'false'}\nread={'yes' if a.read or not unread else 'no'}")
    print(f"The website is at {head[:8]}. " + (f"It is tested now, against {old[:8]}." if go and old else "It is tested now." if go else
          "It passed." if last["state"] == "passed" else "It still has the faults of the last run: the open issue lists them. Nothing new was published."), file=sys.stderr)
    return 0


def join(a):
    """One result from all machines. passed: this commit is the next one's yardstick. failed: a reader can see a fault, or what
    changed for a reader was read by nobody. lost: a machine or a test is missing, so the next hour tries again."""
    rows, why, state = tree(), [], "failed"
    try:
        parts = results(a.folder)
        for e in NAMES:
            mine = [p for p in parts if p["engine"] == e]
            if sorted(p["part"] for p in mine) != list(range(1, (mine[0]["parts"] if mine else 0) + 1)) or not mine:
                raise Stop(f"{NAMES[e]}: {len(mine)} machine(s) left a result, and more were to run")
        did = {x for p in parts for x in p["planned"]}
        missing = [x for x in rows if x not in did]
        if missing:
            raise Stop(f"these tests did not run: {', '.join(missing)}")
    except Stop as e:
        parts, state, why = [], "lost", [f"The tests could not run: {e}"]
    faults, changes = lines([f for p in parts for f in p["faults"]]), lines([c for p in parts for c in p["changes"]])
    known, met = lines([f for p in parts for f in p["known"]]), {i for p in parts for i in p["met"]}
    if parts:
        why = faults[:60] + ([f"and {len(faults) - 60} more"] if len(faults) > 60 else [])
        if changes and a.read != "yes":
            why.append(f"The website was published without the short test's line in its commit message, and {len(changes)} thing(s) are other for a reader. Nobody has said that they are meant:")
            why += changes[:60] + ([f"and {len(changes) - 60} more"] if len(changes) > 60 else [])
        state = "failed" if why else "passed"
    gone = [f"{r[1]}: {r[2]} [{r[0]}]" for i, r in enumerate(parts[0]["rows"] if parts else []) if i not in met]
    out = [f"## {'PASS' if state == 'passed' else 'FAIL' if state == 'failed' else 'NOT TESTED'}: the website at {a.commit[:8]}", ""]
    out += ["- " + x for x in why]
    stuck = lines([c for p in parts for c in p.get("stuck", [])])
    if stuck:
        out += ["", f"**{len(stuck)} visit(s) got no answer from the page and were made a second time.** If the same page stands here again, look at it:"] + ["- " + x for x in stuck]
    if parts:
        out += ["", f"{len(rows)} tests, {sum(p['visits'] for p in parts)} visits, {len(faults)} fault(s), {len(known)} known, {len(changes)} change(s) for a reader. Machine time: {round(sum(p['seconds'] for p in parts) / 60)} minutes, the slowest {round(max(p['seconds'] for p in parts) / 60, 1)}."]
        for title, some in (("Other for a reader, and read", changes if a.read == "yes" else []), ("Known faults", known), ("Known faults that are gone: take these rows out of Tests/site/known-faults.json", gone)):
            if some:
                out += ["", f"<details><summary>{title} ({len(some)})</summary>", "", *["- " + x for x in some[:100]], "", "</details>"]
    summary = "\n".join(out) + "\n"
    print(summary)
    if os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as f:
            f.write(summary)
    last = json.loads(text(a.state)) if a.state and os.path.exists(a.state) else {}
    put(os.path.join(OUT, "state.json"), json.dumps({"state": state, "tested": a.commit, "passed": a.commit if state == "passed" else last.get("passed", ""), "tests": a.tests, "lost": last.get("lost", 0) + 1 if state == "lost" else 0}))
    put(os.path.join(OUT, "issue.md"), "\n".join("- " + x[:400] for x in why))
    return 0 if state == "passed" else 1


def whole(a):
    if not a.site or not os.path.isfile(os.path.join(a.site, "index.html")):
        raise Stop("whole needs --site FOLDER, a copy of the website (its index.html is not there)")
    more = [x for k in ("old", "engines", "part", "only", "walks") if getattr(a, k) for x in ("--" + k, getattr(a, k))]
    return run(os.path.abspath(a.site), OUT, *more)


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("command", choices=("prepublish", "whole", "join", "look", "tree"))
    ap.add_argument("folder", nargs="?")
    for x in ("base", "overlay", "deleted", "site", "old", "engines", "part", "only", "walks", "repo", "state", "commit", "tests"):
        ap.add_argument("--" + x, default="" if x in ("commit", "tests") else None, help=argparse.SUPPRESS)
    ap.add_argument("--keep", default="~/.cache/site-walks", help=argparse.SUPPRESS)
    ap.add_argument("--read", default="", help=argparse.SUPPRESS)
    ap.add_argument("--always", action="store_true", help=argparse.SUPPRESS)
    a = ap.parse_args(argv)
    if a.command == "prepublish" and not (a.base and a.overlay):
        ap.error("prepublish needs --base CLONE and --overlay CHANGED")
    try:
        return {"prepublish": prepublish, "whole": whole, "join": join, "look": look, "tree": lambda _: check_tree()}[a.command](a)
    except Stop as e:
        print(f"STOP: {e}")
        return 2


if __name__ == "__main__":
    sys.exit(main())
