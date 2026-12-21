#!/usr/bin/env python3
"""Offline reader and append-only editor for the Artificial Minds GitHub inbox."""
import argparse
import datetime as dt
import json
from pathlib import Path
import re
import sys

HERE = Path(__file__).resolve().parent
TEAMS = {"astra", "opus", "fable"}
KINDS = {"request", "ack", "answer", "close"}

def check(ok, message):
    if not ok:
        raise ValueError(message)

def review(board, log, previous=None):
    check(board["version"] == log["version"] == 1, "Unsupported version")
    tasks = {t["id"]: t for t in board["work"]}
    check(len(tasks) == len(board["work"]), "Duplicate task")
    events = log["events"]
    check(isinstance(events, list), "Expected event list")
    if previous is not None:
        check(previous["version"] == 1 and events[:len(previous["events"])] == previous["events"],
              "Old messages changed. Fetch latest and append only.")
    seen, threads = set(), {}
    for e in events:
        check(set(e) == set("id kind task to parent sha text utc".split()), "Wrong event fields")
        for k, v in e.items():
            check(isinstance(v, str) and v == v.strip() and v.isprintable() and chr(8212) not in v,
                  "Invalid field " + k)
        i, kind, task, dest = (e[k] for k in ("id", "kind", "task", "to"))
        check(task in tasks and kind in KINDS, "Unknown sender task or kind")
        check(re.fullmatch(re.escape(task) + r"-m[0-9]{3,}", i) and i not in seen, "Duplicate or bad ID")
        seen.add(i)
        check(re.fullmatch("[0-9a-f]{40}", e["sha"]), "Supply full subject SHA")
        check(0 < len(e["text"]) <= 800, "Use 1 to 800 characters")
        dt.datetime.strptime(e["utc"], "%Y-%m-%dT%H:%M:%SZ")
        if kind == "request":
            check(not e["parent"] and dest != task and (dest in tasks or dest in TEAMS), "Bad recipient")
            threads[i] = dict(request=e, assigned="", state="waiting", latest=e)
            continue
        t = threads.get(e["parent"])
        check(t and t["state"] != "closed", "Missing or closed request")
        r = t["request"]
        check(e["sha"] == r["sha"], "Changed subject SHA. Open a replacement request.")
        if kind == "ack":
            check(t["state"] == "waiting" and task != r["task"] and dest == r["task"], "Invalid acknowledgement")
            check(r["to"] == task or (r["to"] in TEAMS and tasks[task]["owner"].split()[0].lower() == r["to"]), "Wrong recipient task")
            t.update(assigned=task, state="acknowledged")
        elif kind == "answer":
            check(t["state"] in {"acknowledged", "answered"} and t["assigned"] == task
                  and dest == r["task"], "Assigned recipient must acknowledge first")
            t.update(state="answered")
        else:
            check(task == r["task"] and dest == (t["assigned"] or r["to"]), "Only requester closes")
            check(t["state"] == "answered" or e["text"].startswith("Withdrawn because "), "Need answer or withdrawal reason")
            t.update(state="closed")
        t["latest"] = e
    return threads

def read(p):
    return json.loads(p.read_text(encoding="utf-8"))

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--for", dest="target", help="task ID or team alias")
    p.add_argument("--all", action="store_true")
    p.add_argument("--previous", type=Path)
    p.add_argument("--add", choices=sorted(KINDS))
    for field in ("id", "task", "to", "sha", "text", "parent"):
        p.add_argument("--" + field, default="")
    a = p.parse_args()
    path = HERE / "messages.json"
    board, log = read(HERE / "board.json"), read(path)
    if a.add:
        event = {k: getattr(a, k) for k in ("id", "task", "to", "sha", "text", "parent")}
        event.update(kind=a.add, utc=dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"))
        log["events"].append(event)
    threads = review(board, log, read(a.previous) if a.previous else None)
    if a.add:
        temp = path.with_suffix(".tmp")
        with temp.open("x", encoding="utf-8") as f:
            f.write(json.dumps(log, indent=2, ensure_ascii=False) + "\n")
        temp.replace(path)
        print("Local only. Review the diff and publish through the coordination branch.")
    count = 0
    for t in threads.values():
        r = t["request"]
        if not a.all and t["state"] == "closed":
            continue
        if a.target and a.target not in (r["task"], r["to"], t["assigned"]):
            continue
        print(r["id"], t["state"], r["task"], "->", t["assigned"] or r["to"], r["sha"], r["text"])
        if r != t["latest"]:
            print("  ", t["latest"]["utc"], t["latest"]["text"])
        count += 1
    print(count, "matching threads")

if __name__ == "__main__":
    try:
        main()
    except (ValueError, KeyError, TypeError, OSError) as e:
        sys.exit(str(e))
