#!/usr/bin/env python3
"""Where the time of the screen tests goes, read from what xcodebuild wrote about each step of a finger.

  python3 Tests/gate/times.py LOG [LOG ...] --steps FILE        prints a table, and keeps every step in FILE

The tool writes a line as each step begins ("t = 12.34s Tap ..."), so a step lasts until the next line. The steps are put
together by what the tool did: waited for the app to be idle, looked for a thing, took a picture, moved the finger. What a
test slept by itself counts for the step before it. It judges nothing: it is there to be read when the gate grows slow.
"""
import os, sys; sys.path[:] = [p for p in sys.path if __name__ != "__main__" or os.path.realpath(p) not in (os.path.dirname(os.path.realpath(__file__)), os.getcwd())]   # Python's own modules alone
import collections
import re

STARTED = re.compile(r"Test Case '-\[(?:\w+\.)?(\w+) (\w+)\]' started")
ENDED = re.compile(r"Test Case '-\[(?:\w+\.)?(\w+) (\w+)\]' (passed|failed|skipped) \(([\d.]+) seconds\)")
STEP = re.compile(r"^\s*t =\s*([\d.]+)s( +)(.*)$")
KINDS = (("wait for idle", r"Wait for .* to idle|animations? complete"), ("start or end the app", r"Open |Launch |Terminate |Setting up automation|accessibility to load|Set Up|Tear Down|Activate "),
         ("finger", r"Synthesize event|Press |Drag|Tap |Swipe|Type |Pressing|Rotat|Set device orientation"), ("picture", r"screenshot|attachment"),
         ("wait for a thing", r"Waiting |Checking `|Checking existence|exist"), ("look", r"Find |Get |Capture|[Ss]napshot|Requesting|Computed|Collecting"))


def kind(words):
    return next((k for k, pattern in KINDS if re.search(pattern, words)), "other")


def read(lines):
    """[(test, seconds, {kind: seconds}, [(at, lasted, words)])], one for each try."""
    out, name, steps = [], "", []
    for line in lines:
        m = STARTED.search(line)
        if m:
            name, steps = f"{m[1]}/{m[2]}", []
            continue
        m = STEP.match(line)
        if m and name:
            steps.append((float(m[1]), m[3].strip()))
            continue
        m = ENDED.search(line)
        if m:
            total, took, long = float(m[4]), collections.Counter(), []
            for (at, words), (then, _) in zip(steps, steps[1:] + [(total, "")]):
                took[kind(words)] += max(0, then - at)
                long.append((at, max(0, then - at), words))
            out.append((f"{m[1]}/{m[2]}", total, took, long))
            name = ""
    return out


def main(argv):
    keep = argv[argv.index("--steps") + 1]
    columns = [k for k, _ in KINDS] + ["other"]
    with open(keep, "w", encoding="utf-8") as f:
        for path in argv[:argv.index("--steps")]:
            with open(path, encoding="utf-8", errors="replace") as log:
                tests = read(log)
            print("seconds | " + " | ".join(columns) + " | test")
            for name, total, took, steps in tests:
                print(f"{total:.0f} | " + " | ".join(f"{took[c]:.0f}" for c in columns) + f" | {name}")
                f.write(f"{name} {total:.1f} s\n" + "".join(f"{at:8.2f} {lasted:6.2f}  {words[:200]}\n" for at, lasted, words in steps))
            print(f"{sum(t[1] for t in tests):.0f} | " + " | ".join(f"{sum(t[2][c] for t in tests):.0f}" for c in columns) + " | all of them")


if __name__ == "__main__":
    main(sys.argv[1:])
