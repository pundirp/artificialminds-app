#!/usr/bin/env python3
# tool/sim-remote self-test: plays the browser against server.py from inside the job. Takes shots, taps the first
# essay card found through dump, swipes, types into the search field, turns the device, reads the trace, quits.
# Saves six scaled shots and a summary into the output folder; exits 1 unless at least three shots differ.
# Python standard library only; prints no path.
import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
import time
import urllib.error
import urllib.request

P = argparse.ArgumentParser()
P.add_argument("--port", type=int, required=True)
P.add_argument("--out", required=True)
A = P.parse_args()
BASE = "http://127.0.0.1:%d" % A.port
os.makedirs(A.out, exist_ok=True)
SUMMARY = []


def say(line):
    SUMMARY.append(line)
    print("SELFTEST " + line, flush=True)


def req(method, path, body=None, timeout=200):
    data = json.dumps(body).encode() if body is not None else None
    r = urllib.request.Request(BASE + path, data=data, method=method,
                               headers={"X-AM": "selftest", "Content-Type": "application/json"})
    with urllib.request.urlopen(r, timeout=timeout) as resp:
        return resp.read()


def cmd(c):
    t0 = time.time()
    try:
        a = json.loads(req("POST", "/cmd", c))
    except urllib.error.HTTPError as e:
        try:
            a = json.loads(e.read())
        except Exception:
            a = {"ok": False, "text": "HTTP %d" % e.code}
    except Exception as e:
        a = {"ok": False, "text": "request failed: " + type(e).__name__}
    first = (a.get("text") or "").split("\n")[0][:160]
    say("%s %s -> %s in %d ms: %s" % (c["verb"], json.dumps({k: v for k, v in c.items() if k != "verb"}),
                                       "ok" if a.get("ok") else "NOT OK", int((time.time() - t0) * 1000), first))
    return a


SHOTS = []


def shot(name):
    t0 = time.time()
    try:
        data = req("GET", "/shot.jpg", timeout=60)
    except Exception as e:
        say("shot %s failed: %s" % (name, type(e).__name__))
        return
    full = os.path.join(A.out, "full-%s.jpg" % name)
    with open(full, "wb") as fh:
        fh.write(data)
    small = os.path.join(A.out, "shot-%d-%s.jpg" % (len(SHOTS) + 1, name))
    subprocess.run(["sips", "-Z", "640", full, "--out", small], capture_output=True)
    tiny = os.path.join(A.out, "tiny-%s.bmp" % name)
    subprocess.run(["sips", "-s", "format", "bmp", "-z", "64", "32", full, "--out", tiny], capture_output=True)
    pix = open(tiny, "rb").read()[54:] if os.path.exists(tiny) else b""
    for f in (full, tiny):
        try:
            os.remove(f)
        except OSError:
            pass
    SHOTS.append((name, pix))
    say("shot %s: %d bytes in %d ms" % (name, len(data), int((time.time() - t0) * 1000)))


def dump():
    a = cmd({"verb": "dump"})
    return (a.get("text") or "") if a.get("ok") else ""


def find(text, pattern):
    for line in text.split("\n"):
        if re.search(pattern, line):
            m = re.search(r"n=([0-9.]+),([0-9.]+)", line)
            if m:
                return float(m.group(1)), float(m.group(2)), line.strip()[:120]
    return None


def main():
    # The test connects once the app is launched.
    t_end = time.time() + 600
    while time.time() < t_end:
        try:
            s = json.loads(req("GET", "/status", timeout=10))
            if s.get("test_connected"):
                break
        except Exception:
            pass
        time.sleep(3)
    else:
        say("the test never connected")
        return 1
    say("test connected")
    cmd({"verb": "wait", "seconds": 8})
    shot("home")

    d = dump()
    hit = find(d, r"id=intro-close")
    if hit:
        cmd({"verb": "tap", "x": hit[0], "y": hit[1]})
        cmd({"verb": "wait", "seconds": 2})
        d = dump()
    hit = find(d, r"id=band-2\b") or find(d, r"^\s*Button .*(Feel|Likely|Toddler|Truck|Protein|Law|Finch)")
    if hit:
        say("first essay card: " + hit[2])
        cmd({"verb": "tap", "x": hit[0], "y": hit[1]})
    else:
        say("no essay card in the dump; tapping the middle")
        cmd({"verb": "tap", "x": 0.5, "y": 0.45})
    cmd({"verb": "wait", "seconds": 4})
    shot("card")

    d = dump()
    read = find(d, r"id=Read\b|^\s*Button 'Read")
    if read:
        cmd({"verb": "tap", "x": read[0], "y": read[1]})
        cmd({"verb": "wait", "seconds": 6})
    cmd({"verb": "swipe", "x1": 0.5, "y1": 0.8, "x2": 0.5, "y2": 0.25, "duration": 0.5, "hold": 0.2})
    cmd({"verb": "wait", "seconds": 2})
    shot("swiped")

    def tapname(pattern, name):
        item = find(dump(), pattern)
        if not item:
            say("missing " + name)
            return False
        cmd({"verb": "tap", "x": item[0], "y": item[1]})
        cmd({"verb": "wait", "seconds": 2})
        shot(name)
        return True
    if tapname(r"^\s*Button 'Menu'", "tiles"):
        if tapname(r"^\s*Button 'Settings'", "settings"):
            tapname(r"id=size-120", "large")
            tapname(r"^\s*Button 'Done'", "after-size")
        else:
            tapname(r"^\s*Button 'Close'", "closed")
    if tapname(r"^\s*Button 'Contents'", "contents"):
        tapname(r"^\s*Button 'Close'", "after-contents")
    # Back to the tabs, then Search.
    for _ in range(3):
        d = dump()
        back = find(d, r"^\s*Button 'Back'")
        if not back:
            break
        cmd({"verb": "tap", "x": back[0], "y": back[1]})
        cmd({"verb": "wait", "seconds": 2})
    d = dump()
    tab = find(d, r"^\s*Button 'Search'")
    if tab:
        cmd({"verb": "tap", "x": tab[0], "y": tab[1]})
        cmd({"verb": "wait", "seconds": 2})
        d = dump()
    field = find(d, r"^\s*(SearchField|TextField)")
    if field:
        say("search field: " + field[2])
        cmd({"verb": "type", "text": "toddler", "x": field[0], "y": field[1]})
    else:
        say("no search field in the dump")
    cmd({"verb": "kbd"})
    cmd({"verb": "wait", "seconds": 2})
    shot("search")

    # Commands that must answer with an error and leave the session running.
    cmd({"verb": "alert", "title": "No such button"})
    cmd({"verb": "dance"})

    cmd({"verb": "rotate", "to": "landscapeLeft"})
    cmd({"verb": "wait", "seconds": 3})
    d = dump()
    say("dump after the turn: " + (d.split("\n")[0] if d else "none"))
    shot("landscape")
    cmd({"verb": "rotate", "to": "portrait"})
    cmd({"verb": "textsize", "size": "larger"})
    cmd({"verb": "textsize", "size": "large"})
    cmd({"verb": "home"})
    cmd({"verb": "wait", "seconds": 2})

    cmd({"verb": "foreground"})

    # What the app fetched: the trace names where each page file came from.
    try:
        tr = req("GET", "/trace", timeout=60).decode("utf-8", "replace")
    except Exception:
        tr = ""
    served = re.findall(r"served (\S+) \d+ bytes from ([a-z ()]+?) in", tr)
    by = {}
    for name, src in served:
        by.setdefault(src.strip(), []).append(name)
    say("trace lines read: %d" % len(tr.splitlines()))
    for src, names in sorted(by.items()):
        say("page files from %s: %d (%s)" % (src, len(names), ", ".join(sorted(set(names))[:12])))
    net = by.get("network", []) + by.get("network (other hash)", [])
    say("page files from the network: %d" % len(net))

    try:
        log = json.loads(req("GET", "/log", timeout=30))
        say("log entries: %d" % len(log))
    except Exception:
        say("log not read")
    req("POST", "/quit", {})
    say("quit sent")

    names = [n for n, _ in SHOTS]
    distinct = []
    for n, pix in SHOTS:
        same = False
        for m, q in distinct:
            if len(pix) == len(q) and len(pix) > 0:
                diff = sum(abs(a - b) for a, b in zip(pix, q)) / len(pix)
                if diff < 2.0:
                    same = True
                    break
        if not same:
            distinct.append((n, pix))
    say("shots %d: %s; distinct: %d (%s)" % (len(SHOTS), ", ".join(names), len(distinct), ", ".join(n for n, _ in distinct)))
    return 0 if len(distinct) >= 3 else 1


if __name__ == "__main__":
    try:
        rc = main()
    except BaseException as e:
        say("self-test stopped: " + type(e).__name__)
        rc = 1
    with open(os.path.join(A.out, "selftest.txt"), "w") as fh:
        fh.write("\n".join(SUMMARY) + "\n")
    os._exit(rc)
