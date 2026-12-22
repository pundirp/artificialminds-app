#!/usr/bin/env python3
"""Searches run logs for what must never be public: a Mac's home folder path, and the line a killed step prints.

  python3 Tests/pipeline/scan_log.py FILE [FILE ...]

Run logs of this repository can be read by anyone. A step that a timer ends once made the shell print its own path
("Alarm clock"), so that line counts as well. The tool prints the file and the line number of each find and never the
line itself, because what it prints lands in a public log too. Exit status 1 for a find, for a file that cannot be
read and for an empty file. When it fails, delete that run's logs.
"""
import os
import sys

# Written in two parts, so that this file does not hold the path it looks for.
MARKS = {"a home folder path": b"/" + b"Users/", "the line of a step that a timer killed": b"Alarm " + b"clock"}


def scan(path):
    """Returns the finds in one file as (line number, what)."""
    finds = []
    with open(path, "rb") as f:
        for number, line in enumerate(f, 1):
            finds += [(number, what) for what, mark in MARKS.items() if mark in line]
    return finds


def main(paths):
    if not paths:
        print("STOPPED: name at least one log file")
        return 2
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
