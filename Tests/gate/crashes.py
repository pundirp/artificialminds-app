#!/usr/bin/env python3
"""Says how the app crashed on this job's simulators, one line for each crash: its kind, its codes and the functions of the thread that crashed.

  python3 Tests/gate/crashes.py SIMS SINCE

SIMS is .gate/sims.txt, "number id" on each line, and SINCE the start of the job in seconds since 1970. macOS writes a report of each crash into
one folder, for all simulators and for the Mac itself: only a report that names a simulator of this job is used. Such a report is full of paths. What is
printed is put together from a few of its fields, and a word with a slash in it is left out.
"""
import glob
import json
import os
import re
import sys

MOST, DEEP = 6, 25


def plain(text, most=90):
    return " ".join(w for w in str(text or "").split() if "/" not in w)[:most]


def told(report):
    """The crash in one line, from the decoded body of a report."""
    kind, end = report.get("exception") or {}, report.get("termination") or {}
    threads, at = report.get("threads") or [], report.get("faultingThread") or 0
    thread = threads[at] if at < len(threads) else {}
    images = report.get("usedImages") or []

    def function(f):
        i = f.get("imageIndex", -1)
        return plain(f.get("symbol")) or "? in " + (plain(images[i].get("name")) if 0 <= i < len(images) else "?")
    what = [plain(x) for x in (kind.get("type"), kind.get("signal"), kind.get("subtype"), kind.get("codes"), end.get("indicator"))]
    where = plain(thread.get("queue") or thread.get("name")) or "no name"
    return f"{', '.join(w for w in what if w) or 'of no known kind'}, on thread {at} ({where}): " + " < ".join(function(f) for f in (thread.get("frames") or [])[:DEEP])


def crashes(sims, since, folder):
    """(the simulator's number, the crash in one line) for each crash of the app on these simulators, {id: number}."""
    found = []
    for path in sorted(glob.glob(os.path.join(folder, "ArtificialMinds-*.ips"))):
        try:
            if os.path.getmtime(path) < since:
                continue
            with open(path, encoding="utf-8", errors="replace") as f:
                text = f.read()
            slot = next((n for i, n in sims.items() if i.lower() in text.lower()), None)
            if slot is None:
                continue
            found.append((slot, told(json.loads(text.partition("\n")[2]))))
        except (OSError, ValueError, AttributeError, TypeError):
            found.append(("?", "its report cannot be read"))
    return found


def main(sims, since, folder=os.path.expanduser("~/Library/Logs/DiagnosticReports")):
    with open(sims) as f:
        ids = {i: n for n, i in (line.split()[:2] for line in f if len(line.split()) > 1)}
    found = crashes(ids, float(since), folder)
    for slot, line in found[:MOST]:
        print(f"GATE the app crashed on simulator {slot}: {line}")
    if len(found) > MOST:
        print(f"GATE the app crashed {len(found) - MOST} more time(s)")


if __name__ == "__main__":
    try:
        main(*sys.argv[1:3])
    except (OSError, ValueError, TypeError):
        print("GATE the crash reports cannot be read")
