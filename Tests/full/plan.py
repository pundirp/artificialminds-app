"""How the full run is cut into jobs for the owner's Mac. tools/test.py calls it, .github/workflows/full.yml runs the jobs.

Each job has three simulators at most, and each simulator gets HOLDS seconds of tests, so a job ends well inside its 30
minutes. seconds.json holds how long each test took in an earlier full run. The cut is made from it and from nothing else, so
every job of a run finds the same one.
"""
import json
import os

SECONDS = "Tests/full/seconds.json"
SIMULATORS = 3                # in one job. Two jobs run side by side
HOLDS = 15 * 60
CALL = 20                     # what each call of the test tool costs: a simulator has one for each state it plays
GUESS = 70                    # a test that nobody has measured


def measured(root):
    with open(os.path.join(root, SECONDS), encoding="utf-8") as f:
        return json.load(f)


def simulators(rows, took, short):
    """[{"device", "seconds", "lists": {place: [row]}}]: the longest test first, each to the simulator with the least to do."""
    out = []
    for device in dict.fromkeys(short(r["place"]).split("-")[0] for r in rows):
        mine = []
        for r in rows:
            place = short(r["place"])
            if place.split("-")[0] == device:
                known = took.get(r["test"], {})
                mine.append((known.get(place) or known.get(device) or max(known.values(), default=GUESS), place, r))
        many = -(-sum(s for s, _, _ in mine) // HOLDS)
        some = [{"device": device, "seconds": 0, "lists": {}} for _ in range(many)]
        for seconds, place, r in sorted(mine, key=lambda x: (-x[0], x[1], x[2]["test"])):
            s = min(some, key=lambda s: s["seconds"] + CALL * (place not in s["lists"]))
            s["seconds"] += seconds + CALL * (place not in s["lists"])
            s["lists"].setdefault(place, []).append(r)
        out += some
    return out


def jobs(root, rows, short):
    """The jobs, each a list of simulators. The first has the least to do: it also makes the build for Apple."""
    sims = sorted(simulators(rows, measured(root), short), key=lambda s: (-s["seconds"], s["device"]))
    return [sims[i:i + SIMULATORS] for i in range(0, len(sims), SIMULATORS)][::-1]


def keep(root, results):
    """Writes down how long each test took, a line for each test."""
    took = measured(root)
    for test, place, seconds in results:
        took.setdefault(test, {})[place] = round(seconds)
    with open(os.path.join(root, SECONDS), "w", encoding="utf-8") as f:
        f.write("{\n" + ",\n".join(f"{json.dumps(t)}: {json.dumps(dict(sorted(took[t].items())))}" for t in sorted(took)) + "\n}\n")
