"""The short test of the website before a publish: the published site with the changed files laid over it.

    python3 tools/test.py site-prepublish --base CLONE --overlay CHANGED [--deleted deleted.txt]
    python3 tools/test.py site-prepublish --base CLONE --overlay CHANGED [--deleted deleted.txt] --accept

CLONE is a clone of the published site. CHANGED holds the changed files alone, each at its path in the site. deleted.txt names
the files that go, one on each line. The two folders are read and never changed: the site to be is built in a scratch folder.
At most fifteen lines come out. The first says PASS or FAIL. Exit status 0 passes, 1 is a fault of the site, 2 means that the
test itself could not run. With --accept it writes the new recording of the changed pages (Tests/site/outcomes/ and truth.json)
and prints every outcome that changes for a reader. Tests/site/README.md, "Before a publish", has the lines that install the browsers.
"""
import json
import os
import re
import shutil
import subprocess
import tempfile
import time

LINES = 15
INSTALL = "cd Tests/pages && npm ci --ignore-scripts --no-audit --no-fund && npx playwright install --with-deps webkit chromium firefox && cd ../.."
NAMES = {"webkit": "Safari's engine", "chromium": "Chrome's engine"}
# Parts that a script of the site writes into every page. A page that changed in these alone gets the tests of every page.
STAMPED = re.compile(r"<!-- (site-menu|print-view|continue-reading|focus ring guard|article-end css|article-end js) (?:begin|start)\b.*?-->.*?<!-- \1 end\b.*?-->", re.S)


class Stop(Exception):
    """The test could not run. The text says why, in words a reader of the summary can act on."""


def names(folder):
    found = []
    for base, folders, files in os.walk(folder):
        folders[:] = sorted(f for f in folders if f != ".git")
        for f in sorted(files) + [x for x in folders if os.path.islink(os.path.join(base, x))]:
            path = os.path.join(base, f)
            if os.path.islink(path):
                raise Stop(f"{os.path.relpath(path, folder)} is a link and not a file")
            if f != ".DS_Store":
                found.append(os.path.relpath(path, folder).replace(os.sep, "/"))
    return sorted(found)


def text(path):
    with open(path, encoding="utf-8", errors="replace") as f:
        return f.read()


def same(a, b):
    with open(a, "rb") as f, open(b, "rb") as g:
        return f.read() == g.read()


def build(base, overlay, deleted, to):
    """Makes the site to be in `to` and gives back the list of what changed, in the words of lib/chosen.mjs."""
    for what, folder in (("--base", base), ("--overlay", overlay)):
        if not folder or not os.path.isdir(folder):
            raise Stop(f"{what} names no folder: {folder}")
    if not os.path.isfile(os.path.join(base, "index.html")):
        raise Stop("--base is no copy of the website: its index.html is not there")
    gone = []
    if deleted:
        if not os.path.isfile(deleted):
            raise Stop(f"--deleted names no file: {deleted}")
        gone = [x.strip().removeprefix("./").lstrip("/") for x in text(deleted).splitlines() if x.strip()]
    shutil.copytree(base, to, ignore=shutil.ignore_patterns(".git"), dirs_exist_ok=True)
    changed, there = [], set(names(to))
    for f in names(overlay):
        old, new = os.path.join(to, f), os.path.join(overlay, f)
        if f in there and same(old, new):
            continue
        # Paths differ in capitals alone: on the owner's Mac both are one file, on GitHub they are two.
        twin = next((x for x in there if x.lower() == f.lower() and x != f), None) if f not in there else None
        if twin:
            raise Stop(f"the changed file {f} differs from {twin} in its capitals alone")
        stamped = f in there and f.endswith(".html") and STAMPED.sub("", text(old)) == STAMPED.sub("", text(new))
        changed.append(("S " if stamped else "") + f)
        os.makedirs(os.path.dirname(old), exist_ok=True)
        shutil.copyfile(new, old)
    for f in gone:
        path = os.path.normpath(os.path.join(to, f))
        if not path.startswith(os.path.abspath(to) + os.sep) or not os.path.isfile(path):
            raise Stop(f"--deleted names what is not in the site: {f}")
        if os.path.exists(os.path.join(overlay, f)):
            raise Stop(f"{f} is in the changed files and in the deleted ones")
        os.remove(path)
        changed.append("D " + f)
    if not changed:
        raise Stop("nothing changed: every file of the overlay is already in the published site, and nothing is deleted")
    return changed


def faults_of(results):
    """One line for each fault: page, width, engine, and what a visitor would see. The same fault in both browsers is one."""
    seen = {}
    for r in results:
        for f in r["faults"]:
            k = seen.setdefault((f["page"], re.sub(r"\s*\[.*", "", f["says"])[:90], f["key"]), {"says": f["says"], "widths": set(), "engines": []})
            k["widths"] |= set(f["widths"])
            if f["engine"] not in k["engines"]:
                k["engines"].append(f["engine"])
    lines = []
    for (page, _, _), f in seen.items():
        at = " and ".join(str(w) for w in sorted(f["widths"])) if f["widths"] else "any width"
        engines = " and ".join(NAMES.get(e, e) for e in f["engines"]) if f["widths"] else "the file itself"
        lines.append(f"{page}, {at}, {engines}: {' '.join(f['says'].split())}"[:230])
    # The first fault of each page comes first, so that fifteen lines name every page they can.
    first, later, pages = [], [], set()
    for (page, _, _), line in zip(seen, lines):
        (later if page in pages else first).append(line)
        pages.add(page)
    return first + later


def run(a, root):
    began, scratch = time.time(), tempfile.mkdtemp(prefix="site-prepublish-")
    out = os.path.join(a.out, "site")
    try:
        if getattr(a, "accept", False) is True:
            return accept(a, root, os.path.join(scratch, "site"), scratch, out)
        code, lines = check(a, root, os.path.join(scratch, "site"), scratch, out)
    except Stop as e:
        code, lines = 2, [f"FAIL: the test could not run: {e}"]
    finally:
        shutil.rmtree(scratch, ignore_errors=True)
    secs = round(time.time() - began)
    last = f"It took {secs} seconds."
    if len(lines) > LINES - 1:
        lines = lines[:LINES - 2] + [f"and {len(lines) - LINES + 2} more, all in {os.path.join(out, 'run.log')}"]
    print("\n".join([*lines, last]))
    return code


def prepare(a, root, site, scratch, out):
    if not shutil.which("node"):
        raise Stop("node is not installed")
    if not os.path.isdir(os.path.join(root, "Tests", "pages", "node_modules", "playwright")):
        raise Stop(f"the browser tools are not installed. Run: {INSTALL}")
    changed = build(a.base, a.overlay, a.deleted, site)
    with open(os.path.join(scratch, "changed.txt"), "w", encoding="utf-8") as f:
        f.write("\n".join(changed) + "\n")
    if not (getattr(a, "accept", False) is True and os.environ.get("SITE_RESUME")):     # the finished walks of a run that was cut off
        shutil.rmtree(out, ignore_errors=True)
    os.makedirs(out, exist_ok=True)
    return changed


def accept(a, root, site, scratch, out):
    """The new recording: the changed pages are walked in every browser at both widths, what changes for a reader is printed in
    full, and the recording and truth.json are written. A page that disagrees with the site's own data is not recorded."""
    prepare(a, root, site, scratch, out)
    node, here = ["node"], os.path.join(root, "Tests", "site")
    with open(os.path.join(out, "run.log"), "w", encoding="utf-8") as log:
        subprocess.call(node + [os.path.join(here, "run.mjs"), "--site", site, "--level", "quick", "--accept", "yes", "--only", "site-outcomes,site-landings",
                                "--pages", os.path.join(scratch, "changed.txt"), "--out", out], cwd=root, stdin=subprocess.DEVNULL, stdout=log, stderr=subprocess.STDOUT)
    stopped = []
    for e in ("webkit", "chromium", "firefox"):
        path = os.path.join(out, e + ".json")
        r = json.loads(text(path)) if os.path.exists(path) else {"error": f"{e} left no result, see {os.path.join(out, 'run.log')}"}
        stopped += [r["error"]] if r.get("error") else [f"{f['page']}: {f['says']}" for f in r["faults"] if f["key"].startswith("STUCK")]
    if stopped:
        raise Stop(f"{stopped[0]}. A new recording needs all three browsers and whole walks. {INSTALL}")
    if not os.path.isdir(os.path.join(out, "walks")):
        print("No page changed for a reader: nothing is recorded anew.")
        return 0
    code = subprocess.call(node + [os.path.join(here, "crawl", "accept.mjs"), "--site", site, "--walks", os.path.join(out, "walks"), "--write"], cwd=root)
    if not code:
        code = subprocess.call(node + [os.path.join(here, "truth.mjs"), "--site", site, "--write"], cwd=root)
    return code


def check(a, root, site, scratch, out):
    changed = prepare(a, root, site, scratch, out)
    with open(os.path.join(out, "run.log"), "w", encoding="utf-8") as log:
        code = subprocess.call(["node", os.path.join(root, "Tests", "site", "run.mjs"), "--site", site, "--level", "quick",
                                "--engines", "webkit,chromium", "--pages", os.path.join(scratch, "changed.txt"), "--out", out],
                               cwd=root, stdin=subprocess.DEVNULL, stdout=log, stderr=subprocess.STDOUT)
    results = []
    for e in NAMES:
        path = os.path.join(out, e + ".json")
        if not os.path.exists(path):
            why = [x for x in text(os.path.join(out, "run.log")).splitlines() if x.startswith("ERROR")]
            raise Stop(why[0].removeprefix("ERROR ") if why else f"{NAMES[e]} left no result, see {os.path.join(out, 'run.log')}")
        r = json.loads(text(path))
        if r.get("error"):
            raise Stop(f"{r['error']}. The lines that install both browsers: {INSTALL}" if "install" in r["error"] else r["error"])
        results.append(r)
    pages, visits = min(r["pages"] for r in results), sum(r["jobs"] for r in results)
    if not pages or not all(r["jobs"] for r in results):
        raise Stop("no page was opened, so nothing was tested")
    faults = faults_of(results)
    silent = sorted({x for r in results for x in r["planned"] if not r["did"].get(x) and not any(f["id"] == x for f in r["faults"] + r["known"])})
    faults += [f"the test {x} looked at nothing" for x in silent]
    if code and not faults:
        raise Stop(f"the run ended with status {code} and named no fault, see {os.path.join(out, 'run.log')}")
    s = "s" if len(faults) != 1 else ""
    what = f"{len(changed)} changed file(s), {pages} pages opened, {visits} visits in two browsers"
    known = len({(k["page"], k["key"]) for r in results for k in r["known"]})
    if faults:
        moved = [f for f in faults if " (was: " in f or "no recording" in f or "stands now" in f]
        hint = ["When every change of what a page shows is meant, run the same command with --accept."] if len(moved) == len(faults) else []
        return 1, [f"FAIL: {len(faults)} fault{s}. {what}.", *hint, *faults]
    return 0, [f"PASS: {what}, no new fault.", f"{known} known fault(s) of the site were seen again and do not count."]
