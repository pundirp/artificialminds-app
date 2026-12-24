#!/usr/bin/env python3
"""Searches run logs for what must never be public: a Mac's home folder path, and the line a killed step prints.

  python3 Tests/pipeline/scan_log.py FILE [FILE ...]      files that are already here
  python3 Tests/pipeline/scan_log.py --run ID             every log and every uploaded file of a run on GitHub, whether
                                                          it passed, failed or was cancelled (needs gh)

Run logs of this repository can be read by anyone. A step that a timer ends once made the shell print its own path
("Alarm clock"), so that line counts as well. The tool prints the file and the line number of each find and never the
line itself, because what it prints lands in a public log too. Exit status 1 for a find, for a file that cannot be
read and for an empty file. When it fails, delete that run's logs, and its artifacts if the find is in one:

  gh api -X DELETE repos/pundirp/artificialminds-app/actions/runs/ID/logs
  gh api -X DELETE repos/pundirp/artificialminds-app/actions/artifacts/ARTIFACT
"""
import os, sys; sys.path[:] = [p for p in sys.path if __name__ != "__main__" or os.path.realpath(p) not in (os.path.dirname(os.path.realpath(__file__)), os.getcwd())]   # Python's own modules alone
import io
import json
import re
import subprocess
import time
import zipfile

REPO = "pundirp/artificialminds-app"
# Written in two parts, so that this file does not hold the path it looks for. GitHub's own Macs have an account of a
# fixed name, which is nobody's.
MARKS = {"a home folder path": re.compile(b"/" + b"Users/(?!runner/)"), "the line of a step that a timer killed": re.compile(b"Alarm " + b"clock"),
         "a path of the Mac's temporary folder": re.compile(b"/var/" + b"folders/")}
# GitHub prints the machine's name at the top of each log, before any step can filter it. These names say nothing.
MACHINE = re.compile(rb"Machine name: '(?!am-mac'|am-mac-2'|am-mac-3'|runner|fv-|GitHub|sat)")


def scan_bytes(data):
    """Returns the finds as (line number, what)."""
    finds = []
    for number, line in enumerate(data.split(b"\n"), 1):
        finds += [(number, what) for what, mark in MARKS.items() if mark.search(line)]
        if MACHINE.search(line):
            finds.append((number, "the name of a machine that is not one of the known names"))
    return finds


def scan(path):
    with open(path, "rb") as f:
        return scan_bytes(f.read())


def gh(path):
    """An answer of GitHub's API as bytes, or None when there is nothing there. A newer gh wants to be told that a log may
    hold colour codes; an older one does not know the word."""
    for wait in (0, 5, 15):
        time.sleep(wait)
        for more in (["--allow-escape-sequences"], []):
            p = subprocess.run(["gh", "api", *more, path], capture_output=True)
            if p.returncode == 0:
                return p.stdout
            if b"HTTP 404" in p.stderr or b"HTTP 410" in p.stderr:
                return None
    raise OSError(f"GitHub did not answer {path.split('?')[0]}")


def scan_run(run, ask=gh):
    """(what was searched, the problems) of a run: the log of every job of every attempt, and every uploaded file."""
    searched, bad = [], []

    def look(name, data):
        searched.append(name)
        bad.extend(f"{name} line {n}: {what}" for n, what in scan_bytes(data))
    jobs = json.loads(ask(f"repos/{REPO}/actions/runs/{run}/jobs?filter=all&per_page=100") or b'{"jobs": []}')["jobs"]
    if not jobs:
        bad.append(f"run {run}: it has no job that can be read")
    for job in jobs:
        name = f"job '{job['name']}' ({job['conclusion'] or job['status']})"
        if job["status"] != "completed":
            continue                                  # its log is not there yet; the job that searches is one of these
        if not job.get("runner_name"):
            print(f"note {name}: no machine took it, so it has no log")
            continue
        log = ask(f"repos/{REPO}/actions/jobs/{job['id']}/logs")
        if log:
            look(name, log)
        else:
            bad.append(f"{name}: it ran and its log cannot be read, so it was not searched (or it is deleted)")
    for a in json.loads(ask(f"repos/{REPO}/actions/runs/{run}/artifacts?per_page=100") or b'{"artifacts": []}')["artifacts"]:
        if a["expired"]:
            continue
        data = ask(f"repos/{REPO}/actions/artifacts/{a['id']}/zip")
        try:
            with zipfile.ZipFile(io.BytesIO(data or b"")) as z:
                for member in z.namelist():
                    look(f"artifact {a['name']} ({a['id']}), {member}", member.encode() + b"\n" + z.read(member))
        except zipfile.BadZipFile:
            bad.append(f"artifact {a['name']} ({a['id']}): it cannot be opened, so it was not searched")
    return searched, bad


def main(paths):
    if not paths or (paths[0] == "--run" and not (len(paths) == 2 and paths[1].isdigit())):
        print("STOPPED: name at least one log file, or --run and the number of a run")
        return 2
    if paths[0] == "--run":
        try:
            searched, bad = scan_run(paths[1])
        except (OSError, ValueError, KeyError) as e:
            searched, bad = [], [f"run {paths[1]}: {e}"]
        for line in bad:
            print("FAIL " + line)
        print(f"{len(searched)} log(s) and file(s) of run {paths[1]} searched, {len(bad)} problem(s)")
        if any("line " in b for b in bad):
            print(f"Delete what is public: gh api -X DELETE repos/{REPO}/actions/runs/{paths[1]}/logs")
        return 1 if bad else 0
    bad = 0
    for path in paths:
        name = os.path.basename(path)
        try:
            empty = os.path.getsize(path) == 0
            finds = scan(path)
        except OSError as e:
            print(f"FAIL {name}: cannot be read ({e.strerror})")
            bad += 1
            continue
        if empty:
            print(f"FAIL {name}: the log is empty, so nothing was searched")
            bad += 1
        for number, what in finds:
            print(f"FAIL {name} line {number}: {what}")
            bad += 1
    print(f"{len(paths)} log(s) searched, {bad} problem(s)")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
