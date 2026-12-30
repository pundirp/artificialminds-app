#!/usr/bin/env python3
"""Says how the app crashed on this job's simulators, one line for each crash: its kind, its codes and the functions of the thread that crashed.

  python3 Tests/gate/crashes.py SIMS SINCE

SIMS is .gate/sims.txt, "number id" on each line, and SINCE the start of the job in seconds since 1970. macOS writes a report of each crash into
one folder, for all simulators and for the Mac itself: only a report that names a simulator of this job is used. Such a report is full of paths. What is
printed is put together from a few of its fields, and each lets through only what looks as it should: a name in capitals, a number, the name of a
function, a queue or a module. A word that does not is a "?". Nothing here may turn a run red.
"""
import glob
import json
import os
import re
import sys

MOST, DEEP = 6, 25


# The words that stand between the names in what the tools of Swift and C++ write for a function.
BETWEEN = set("""closure in of for to from with and partial apply thunk specialized static class implicit function signature merged outlined copy destroy init take
assign release retain getter setter modify read reabstraction helper async await suspend resume protocol witness conformance type metadata accessor
lazy cache variable default argument initialization expression property wrapper backing key path one-time initializer infix prefix postfix operator inout
some any throws where const unsigned signed int long short char bool void float double non-virtual virtual block invoke -> == & * A B C""".split())
QUEUE = re.compile(r"(com\.apple|org\.artificial-minds|am)\.[A-Za-z0-9_.-]+|[A-Za-z_]\w*")
ID = re.compile(r"[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-")


def shaped(shape, text, most=40):
    text = str(text or "")
    return text[:most] if re.fullmatch(shape, text) and not ID.search(text) else ""


def function(text, most=90):
    """The name of a function, without the words that are no part of one: no path, no address of a person, no name with a hyphen as a Mac has it."""
    words = str(text or "").split()

    def fits(w):
        if w in BETWEEN:
            return True
        return bool(re.fullmatch(r"[\w$:.,()<>\[\]@&*~+\-#=?!^|{}']+", w)) and not re.search(r"[\w.]@\w|\w-\w", w) and (len(words) == 1 or bool(re.search(r"[_:.()<>\[\]#@]", w)))
    return " ".join(w if fits(w) else "?" for w in words)[:most]


def told(report):
    """The crash in one line, from the decoded body of a report."""
    kind, end = report.get("exception") or {}, report.get("termination") or {}
    threads, at = report.get("threads") or [], report.get("faultingThread") or 0
    thread = threads[at] if at < len(threads) else {}
    images = report.get("usedImages") or []

    def called(f):
        i = f.get("imageIndex", -1)
        module = shaped(r"[\w.+]+", images[i].get("name")) if 0 <= i < len(images) else ""
        return function(f.get("symbol")) or f"? in {module or '?'}"
    code = end.get("code")
    ended = shaped(r"[A-Z_]{3,}", end.get("namespace"))                 # the system ended it, say for a main thread that stood still
    what = [shaped(r"EXC_[A-Z_]+", kind.get("type")), shaped(r"SIG[A-Z0-9]+", kind.get("signal")),
            " ".join(re.findall(r"\bKERN_[A-Z_]+\b|\b0x[0-9a-fA-F]+\b", str(kind.get("subtype") or ""))[:4]),
            " ".join(re.findall(r"\b0x[0-9a-fA-F]+\b", str(kind.get("codes") or ""))[:4]),
            f"{ended} {code:#x}" if ended and ended != "SIGNAL" and isinstance(code, int) else ""]
    where = shaped(QUEUE, thread.get("queue") or thread.get("name"), 80) or "?"
    return f"{', '.join(w for w in what if w) or 'of no known kind'}, on thread {int(at)} ({where}): " + " < ".join(called(f) for f in (thread.get("frames") or [])[:DEEP])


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
        except Exception:                                               # a report nested too deep among them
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
    except Exception:
        print("GATE the crash reports cannot be read")
