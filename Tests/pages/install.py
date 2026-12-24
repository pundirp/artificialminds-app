#!/usr/bin/env python3
"""Brings what the page checks need to a Linux machine of GitHub's: Playwright, WebKit and the system files WebKit uses.

  python3 Tests/pages/install.py          in a job with a cache for KEPT, before the clock of the tests starts

It tests nothing, and nothing here can turn a red test green: when a part does not come, it says "install failed, tests
did not run", leaves install-failed.json for the run's summary and ends with status 1.

The system files. `playwright install-deps` asked Ubuntu's package servers in every job. Mostly that took half a minute, but
in 1 job of 7 it took from 2 to 8 minutes, and run 51409586083 of main got no test at all. It also upgraded packages that the
machine had already, compilers among them, because a new package can ask for the newest version of an old one. So here:
  - the files come from GitHub's cache, as WebKit itself does. The package servers are asked only when the cache is empty
  - they are asked for the packages that the machine lacks. Nothing that is there is upgraded
  - what arrived stays for the next try, and the second try asks another server
The packages are Playwright's own list, unpacked to the places where an install would put them. Then WebKit must start.
"""
import os, sys; sys.path[:] = [p for p in sys.path if __name__ != "__main__" or os.path.realpath(p) not in (os.path.dirname(os.path.realpath(__file__)), os.getcwd())]   # Python's own modules alone
import json
import re
import shutil
import signal
import subprocess
import tempfile
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
KEPT = os.path.expanduser("~/.cache/webkit-system-files")
FAILED = os.path.join(ROOT, "artifacts", "test-results", "install-failed.json")
WORDS = "install failed, tests did not run: not a fault in the app or the tests"
LONGEST = 600           # seconds for all of it. The step in the workflow has a minute more, so that this file has the last word
# GitHub's machines stand in several clouds, and each names the server nearest to it in this file. That one brings all of it in 5
# to 40 s, or hangs: it did on 3 machines of 12 on 23 December 2026, on two of them for 15 minutes. The other then took 19 s.
NEAREST, OTHER = "/etc/apt/apt-mirrors.txt", "archive.ubuntu.com"
ENDS = time.time() + LONGEST


class Failed(Exception):
    pass


def run(command, limit, cwd=None, env=None):
    """The output of a command. It fails with the command's own last words, or when a limit is over: its own or that of it all."""
    limit = max(1, min(limit, ENDS - time.time()))
    with tempfile.TemporaryFile() as said:                      # a file and no pipe: a grandchild that lives on would hold a pipe open
        try:
            p = subprocess.Popen(command, cwd=cwd, env=env, stdin=subprocess.DEVNULL, stdout=said, stderr=subprocess.STDOUT, start_new_session=True)
        except OSError as e:
            raise Failed(f"{command[0]} cannot be started: {e.strerror}")
        try:
            p.wait(limit)
        except subprocess.TimeoutExpired:
            os.killpg(p.pid, signal.SIGKILL)                    # its helpers too
            p.wait()
            raise Failed(f"{command[0]} was stopped after its limit of {limit:.0f} s")
        said.seek(0)
        text = said.read().decode("utf-8", "replace")
    if p.returncode:
        raise Failed(f"{command[0]} ended with {p.returncode}: " + " / ".join(text.strip().splitlines()[-6:])[-700:])
    return text


def tries(what, attempts):
    """Runs the attempts one after another until one works. Each that failed is printed, and it all fails with the last."""
    for number, attempt in enumerate(attempts, 1):
        began = time.time()
        try:
            return attempt()
        except Failed as e:
            print(f"::notice::{what}, try {number} of {len(attempts)} failed after {time.time() - began:.0f} s: {e}", flush=True)
            last = e
    raise Failed(f"{what}: {last}")


def as_root(*command):
    return list(command) if os.geteuid() == 0 else ["sudo", "-n", *command]


# ---------------------------------------------------------------- the packages

def servers():
    """One server for each try, with its seconds."""
    near = "azure.archive.ubuntu.com"
    try:
        with open(NEAREST, encoding="utf-8") as f:
            near = next((m[1] for line in f if (m := re.match(r"https?://([\w.-]+)/ubuntu/?\s", line))), near)
    except OSError:
        pass
    return [(near, 60), (OTHER, 120), (near, 120)]


def wanted(folder):
    """Playwright's own list for WebKit. Its dry run hands the list to apt-get, and here a stand-in writes it down."""
    fake, said = os.path.join(folder, "bin"), os.path.join(folder, "asked.txt")
    os.makedirs(fake, exist_ok=True)
    with open(os.path.join(fake, "apt-get"), "w", encoding="utf-8") as f:
        f.write(f'#!/bin/sh\nprintf "%s\\n" "$@" > "{said}"\n')
    os.chmod(os.path.join(fake, "apt-get"), 0o755)
    run(["npx", "playwright", "install-deps", "webkit", "--dry-run"], 60, HERE, {**os.environ, "PATH": fake + os.pathsep + os.environ["PATH"]})
    with open(said, encoding="utf-8") as f:
        names = sorted({x for x in f.read().split() if not x.startswith("-") and x != "install"})
    if len(names) < 20:
        raise Failed(f"Playwright named {len(names)} packages for WebKit, so its list was not read")
    return names


def installed():
    """The names of the packages on this machine."""
    out = run(["dpkg-query", "-W", "-f", "${db:Status-Abbrev} ${Package}\n"], 30)
    return {line.split()[1] for line in out.splitlines() if line.startswith("ii ")}


def new_packages(simulated):
    """([name=version] that the machine lacks, how many old ones apt would upgrade) from what `apt-get -s install` prints."""
    lacks, upgrades = [], 0
    for m in re.finditer(r"^Inst (\S+)( \[[^\]]+\])? \((\S+) ", simulated, re.M):
        if m[2]:
            upgrades += 1
        else:
            lacks.append(f"{m[1]}={m[3]}")
    return lacks, upgrades


def apt(folder, server):
    """An apt-get that reads one server and keeps its lists and packages in our own folder. It needs no root and holds no lock."""
    with open("/etc/os-release", encoding="utf-8") as f:
        name = re.search(r"^VERSION_CODENAME=(\w+)", f.read(), re.M)[1]
    source = os.path.join(folder, "sources.list")
    with open(source, "w", encoding="utf-8") as f:
        for suite in (name, name + "-updates", name + "-security"):
            f.write(f"deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://{server}/ubuntu {suite} main universe\n")
    for d in ("lists/partial", "cache/archives/partial", "debs"):
        os.makedirs(os.path.join(folder, d), exist_ok=True)
    options = {"Dir::Etc::sourcelist": source, "Dir::Etc::sourceparts": "-", "Dir::State::lists": folder + "/lists", "Dir::Cache": folder + "/cache",
               "Acquire::Languages": "none", "Acquire::Retries": "2", "Acquire::http::Timeout": "15", "APT::Sandbox::User": "", "Debug::NoLocking": "1"}
    return ["apt-get", "-q"] + [x for k, v in options.items() for x in ("-o", f"{k}={v}")]


def fetch(folder, names, server, limit):
    """Brings the packages that this machine lacks into folder/debs and says how long it took. What is there already stays."""
    ends, began, call = time.time() + limit, time.time(), apt(folder, server)
    run([*call, "update"], ends - time.time())
    listed = time.time()
    lacks, upgrades = new_packages(run([*call, "-s", "--no-install-recommends", "install", *names], ends - time.time()))
    if lacks:
        run([*call, "download", *lacks], ends - time.time(), os.path.join(folder, "debs"))
    debs = [os.path.join(folder, "debs", x) for x in os.listdir(os.path.join(folder, "debs")) if x.endswith(".deb")]
    size = sum(os.path.getsize(x) for x in debs)
    print(f"{server}: its lists took {listed - began:.0f} s, {len(lacks)} new packages with {size / 1e6:.0f} MB took {time.time() - listed:.0f} s. "
          f"Left alone: {upgrades} upgrades", flush=True)
    if len(debs) < len(lacks):
        raise Failed(f"{len(lacks)} packages were asked for and {len(debs)} came")
    return debs, sorted(x.split("=")[0].split(":")[0] for x in lacks)


def keep(folder, debs, names, came):
    """One archive with the files of all packages, and a note on what it holds. The note comes last: without it nothing is kept."""
    tree = os.path.join(folder, "tree")
    os.makedirs(tree, exist_ok=True)
    for deb in debs:
        run(["dpkg-deb", "-x", deb, tree], 60)
    shutil.rmtree(KEPT, ignore_errors=True)
    os.makedirs(KEPT)
    files = sorted(os.path.relpath(os.path.join(b, x), tree) for b, folders, names_ in os.walk(tree) for x in names_ + [d for d in folders if os.path.islink(os.path.join(b, d))])
    with open(os.path.join(folder, "files.txt"), "w", encoding="utf-8") as f:
        f.write("\n".join(files) + "\n")
    # Files alone and no folders, so that the machine's own folders keep their rights and their links.
    run(["tar", "-C", tree, "--owner=0", "--group=0", "-cf", os.path.join(KEPT, "files.tar"), "-T", os.path.join(folder, "files.txt")], 120)
    with open(os.path.join(KEPT, "packages.json"), "w", encoding="utf-8") as f:
        json.dump({"wanted": names, "came": came}, f, indent=1)


def lacking(note, there):
    """The packages of Playwright's list that are neither on this machine nor among those that were kept."""
    return sorted(set(note["wanted"]) - set(note["came"]) - set(there))


def put_in_place():
    """Unpacks what is kept over the machine, where an install would have put it. A file that is there already stays."""
    try:
        with open(os.path.join(KEPT, "packages.json"), encoding="utf-8") as f:
            gone = lacking(json.load(f), installed())
    except (OSError, ValueError, KeyError) as e:
        raise Failed(f"nothing is kept from an earlier run ({type(e).__name__})")
    if gone:
        raise Failed("this machine lacks what an earlier one had: " + ", ".join(gone))
    run(as_root("tar", "-C", "/", "--skip-old-files", "--keep-directory-symlink", "-xf", os.path.join(KEPT, "files.tar")), 90)
    # Two packages leave their library in a folder of its own, and an install then points to it.
    folders = [f"/usr/lib/x86_64-linux-gnu/{x}" for x in ("blas", "lapack")]
    run(as_root("sh", "-c", f"printf '%s\\n' {' '.join(folders)} > /etc/ld.so.conf.d/webkit-system-files.conf && ldconfig"), 60)
    # What Ubuntu's own install does at its end: the lists of settings, of network parts and of fonts are made anew. Without the
    # first two every page took five times as long to open, and the page checks ran into their limit.
    glib = "/usr/lib/x86_64-linux-gnu/glib-2.0"
    run(as_root(f"{glib}/glib-compile-schemas", "/usr/share/glib-2.0/schemas"), 60)
    run(as_root(f"{glib}/gio-querymodules", "/usr/lib/x86_64-linux-gnu/gio/modules"), 60)
    run(as_root("fc-cache", "--system-only"), 60)
    lost = loose_ends()
    if lost:
        raise Failed("these libraries miss another one: " + "; ".join(lost[:5]))
    starts()


def loose_ends():
    """The kept libraries that ask for one which is nowhere on the machine: those that any program may load, and the players of
    sound and film. A library in a folder of its own is found by its own program, or is an extra that Ubuntu leaves incomplete."""
    names = run(["tar", "-tf", os.path.join(KEPT, "files.tar")], 30).splitlines()
    libraries = ["/" + x for x in names if re.fullmatch(r"usr/lib/x86_64-linux-gnu/(gstreamer-1\.0/)?[^/]+\.so[.\d]*", x) and os.path.isfile("/" + x) and not os.path.islink("/" + x)]
    lost = []
    for i in range(0, len(libraries), 200):
        name = libraries[i]
        for line in run(["sh", "-c", 'ldd "$@"; true', "ldd", *libraries[i:i + 200]], 60).splitlines():       # ldd fails on a file it cannot read
            if line.endswith(":") and not line.startswith("\t"):
                name = line[:-1]
            elif "not found" in line:
                lost.append(f"{os.path.basename(name)} asks for {line.split('=>')[0].strip()}")
    return lost


def starts():
    print(run(["node", os.path.join(HERE, "starts.mjs")], 60).strip(), flush=True)


def system_files():
    """From the cache when that fits this machine, else from the package servers."""
    began = time.time()
    try:
        put_in_place()
        print(f"INSTALL the system files came from the cache in {time.time() - began:.0f} s", flush=True)
        return
    except Failed as e:
        print(f"The cache gave no system files: {e}", flush=True)
    folder = tempfile.mkdtemp(prefix="webkit-system-files-")
    names = wanted(folder)

    def bring(server, limit):
        debs, came = fetch(folder, names, server, limit)
        keep(folder, debs, names, came)
        put_in_place()
    tries("the system files", [lambda s=s: bring(*s) for s in servers()])
    print(f"INSTALL the system files came from the package servers in {time.time() - began:.0f} s", flush=True)


# ---------------------------------------------------------------- all of it

def timed(what, work):
    began = time.time()
    work()
    print(f"INSTALL {what} in {time.time() - began:.0f} s", flush=True)


def failed(why):
    """Says it where a person looks: in the log, on the run's page and, by way of the file, in the run's one summary."""
    os.makedirs(os.path.dirname(FAILED), exist_ok=True)
    with open(FAILED, "w", encoding="utf-8") as f:
        json.dump({"words": WORDS, "why": why, "job": os.environ.get("GITHUB_JOB", ""), "attempt": int(os.environ.get("GITHUB_RUN_ATTEMPT") or 1)}, f)
    print(f"::error::{WORDS}. {why}")
    if os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as f:
            f.write(f"### {WORDS}\n\n{why}\n")
    return 1


def main():
    # No package may run a script of its own here: it would do so before the clock of the tests, and unseen.
    npm = ["npm", "ci", "--ignore-scripts", "--no-audit", "--no-fund"]
    try:
        timed("Playwright", lambda: tries("Playwright", [lambda: run(npm, 60, HERE)] * 3))
        timed("WebKit", lambda: tries("WebKit", [lambda: run(["npx", "playwright", "install", "webkit"], 100, HERE)] * 3))
        system_files()
    except Failed as e:
        return failed(str(e))
    return 0


if __name__ == "__main__":
    sys.exit(main())
