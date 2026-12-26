#!/usr/bin/env python3
"""Says what stood still when a screen test hangs. Started by run_tests.sh beside one simulator's tests, and ended by it:

  python3 Tests/gate/stalls.py LOG SIMULATOR OUT

LOG is what xcodebuild writes, a line for each step of a test. When a test runs and no line comes for 25 seconds, this keeps in
OUT: the test's last steps, the main thread of the app and of the test tool (what each does, from Apple's `sample`), how busy both
are, and two pictures of the simulator a second apart. A frozen app stands in its own code; one that waits for a finger stands in
mach_msg, and then the tool is what waits. At most four stalls for each list. Every text goes through scrub.py's names, only the
call graph of `sample` is kept, since the rest is paths, and a private screen leaves no picture. Prints nothing.
"""
import os
import re
import subprocess
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pictures
import scrub

QUIET, MOST, STEPS = 25, 4, 40
APP = "org.artificial-minds.app"
STARTED = re.compile(r"Test Case '-\[(?:\w+\.)?(\w+) (\w+)\]' started")
ENDED = re.compile(r"Test Case '.*' (passed|failed|skipped) \(")
STEP = re.compile(r"^\s*t =\s*[\d.]+s |^FINGER ")


def now_running(lines):
    """(the test that runs, its last steps), or ("", []) between two tests."""
    test, steps = "", []
    for line in lines:
        m = STARTED.search(line)
        if m:
            test, steps = f"{m[1]}/{m[2]}", []
        elif ENDED.search(line):
            test, steps = "", []
        elif test and STEP.search(line):
            steps.append(line.rstrip()[:240])
    return test, steps[-STEPS:]


def processes(listed):
    """The app and the test runner in what the simulator's `launchctl list` printed: {name: pid}."""
    found = {}
    for line in listed.splitlines():
        m = re.match(r"(\d+)\s+\S+\s+UIKitApplication:([\w.-]+)\[", line.strip())
        if m:
            found["the app" if m[2] == APP else "the test tool" if m[2].endswith("xctrunner") else ""] = m[1]
    found.pop("", None)
    return found


def main_thread(report):
    """The call graph of the main thread alone, without addresses."""
    out = []
    for line in report.partition("Call graph:")[2].splitlines():
        if re.match(r"\s+\d+ Thread_", line):
            if out:
                break
            out.append(line.strip())
        elif out and not line.strip():
            break
        elif out:
            out.append(re.sub(r"\s*\[0x[\da-f, x.]+\]", "", line)[:200])
    return out[:150]


def ask(*command, seconds=20):
    try:
        return subprocess.run(command, capture_output=True, text=True, errors="replace", timeout=seconds, stdin=subprocess.DEVNULL).stdout
    except (OSError, subprocess.TimeoutExpired):
        return ""


def keep(simulator, out, number, test, steps, private):
    os.makedirs(out, exist_ok=True)
    name = os.path.join(out, f"{number}-{re.sub(r'[^A-Za-z0-9]+', '_', test)}")
    text = [f"{test}: no step for {QUIET} seconds", "", "The last steps", *steps]
    for turn in "ab":
        if test not in private and not pictures.PRIVATE.search(test):
            ask("xcrun", "simctl", "io", simulator, "screenshot", f"{name}-{turn}.png")
        time.sleep(1)
    for who, pid in processes(ask("xcrun", "simctl", "spawn", simulator, "launchctl", "list")).items():
        graph = main_thread(ask("sample", pid, "2", "-mayDie", "-file", "/dev/stdout", seconds=40))
        text += ["", f"The main thread of {who}, {ask('ps', '-o', '%cpu=', '-p', pid).strip() or '?'} % of a core", *(graph or ["`sample` gave nothing"])]
    swaps = scrub.names()
    with open(name + ".txt", "w", encoding="utf-8") as f:
        for line in text:
            for word, instead in swaps:
                line = line.replace(word, instead)
            f.write(re.sub(r"/(private/)?var/\S*", "FOLDER", line) + "\n")


def watch(log, simulator, out):
    private, size, since, kept, told = pictures.private(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))), -1, time.time(), 0, False
    while kept < MOST:
        time.sleep(2)
        try:
            grown = os.path.getsize(log)
        except OSError:
            continue
        if grown != size:
            size, since, told = grown, time.time(), False
        elif not told and time.time() - since > QUIET:
            told = True
            with open(log, encoding="utf-8", errors="replace") as f:
                test, steps = now_running(f)
            if test:
                kept += 1
                keep(simulator, out, kept, test, steps, private)


if __name__ == "__main__":
    try:
        watch(*sys.argv[1:4])
    except BaseException:
        os._exit(0)
