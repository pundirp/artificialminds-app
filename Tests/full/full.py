"""The full run: what it runs, how it is cut into jobs for the owner's Mac, and its one summary.

tools/test.py calls it (`python3 tools/test.py full ...`), Tests/README.md "The full run" tells how to use it. What runs is
written in Tests/REGISTER.json at level full:

  a row of kind screen    one test of UITests/Behaviours/ on its devices, and on the places in `also_at_full`
  a row of kind suite     every test that is written in the classes it names, on its devices: an older class of UITests/, or
                          the unit tests on a phone. A test that is written and did not run fails the level

A place is a device, or a device in a state: "iPhone Duo", "iPad mini, turned", "iPhone SE, largest text".
`leave_out` names tests that do not run at some place, `may_skip` tests that may skip there. Each has a reason.
Python 3 standard library only.
"""
import collections
import json
import os
import re

DEVICES = {"iPhone SE": "se", "iPad Pro 13-inch": "ipad", "iPhone Duo": "duo", "iPad mini": "mini"}
MODELS = {"iPhone SE": "iPhone SE (", "iPad Pro 13-inch": "iPad Pro 13-inch (", "iPhone Duo": "iPhone", "iPad mini": "iPad mini"}      # the Duo calls itself "iPhone"
STATES = {"": "", "turned": "turned", "largest text": "largest"}
OLD_NAMES = {"iPhone SE": "iphone", "iPad Pro 13-inch": "ipad", "iPhone Duo": "duo", "iPad mini": "ipadmini"}   # what the older tests call them
KNOWN = "Tests/full/known-red.json"
SECONDS = "Tests/full/seconds.json"
SORTS = ("test to update", "duplicate", "asserts nothing", "not on this device")
SIMULATORS = 3           # at once in one job. Two jobs make six; when a gate starts, one of the two gives way
HOLDS = 15 * 60          # seconds of tests that one simulator gets in one job; a failed test runs twice, and a job ends at 26 minutes
PART = 20                # seconds that each further call of the test tool costs
GUESS = 60               # a test that nobody has measured

Item = collections.namedtuple("Item", "id row name place bundle seconds")


def place_faults(place):
    device, _, state = place.partition(", ")
    return [] if device in DEVICES and state in STATES else [f"no place is called {place}"]


def row_faults(row):
    """What is wrong with a row's words for the full run. The register's reader asks this."""
    out = [f for p in row.get("also_at_full", []) for f in place_faults(p)]
    if row.get("also_at_full") and "full" not in row.get("levels", []):
        out.append("also_at_full in a row that is not at level full")
    if set(row.get("also_at_full", [])) & set(row.get("devices") or []) or len(set(row.get("also_at_full", []))) != len(row.get("also_at_full", [])):
        out.append("a place stands twice")
    if row.get("kind") == "suite":
        out += [f"no device is called {d}" for d in row.get("devices") or [] if d not in DEVICES]
        out += [] if row.get("devices") else ["a suite row names its devices"]
        out += [] if row.get("classes") else ["a suite row names its classes, as a pattern"]
        out += [] if row.get("levels") == ["full"] else ["a suite row belongs to the full run alone"]
    for key in ("leave_out", "may_skip"):
        for test, what in (row.get(key) or {}).items():
            if not isinstance(what, dict) or not str(what.get("reason", "")).strip() or not what.get("on"):
                out.append(f"{key} of {test} needs `on`, a list of places, and a reason")
            else:
                out += [f for p in what["on"] for f in place_faults(p)]
    return out


def allowed(row, key, name, place):
    """The reason why a test is left out, or may skip, at this place; empty when it may not."""
    what = (row.get(key) or {}).get(name)
    return what["reason"] if what and place in what["on"] else ""


def places(row):
    return list(row["devices"]) + list(row.get("also_at_full", []))


def measured(root):
    """{device: {Class/test: seconds}} as earlier full runs measured it."""
    try:
        with open(os.path.join(root, SECONDS), encoding="utf-8") as f:
            return json.load(f)["seconds"]
    except (OSError, ValueError, KeyError):
        return {}


def items(runner, root, rows):
    """(every test at every place, [(id, reason)] of what is left out). Nothing here depends on the clock or on chance:
    every job of a run cuts the same list in the same way."""
    out, left, took, trees = [], [], measured(root), {}
    for row in rows:
        if row["kind"] == "screen":
            names = list(row["tests"])
        elif row["kind"] == "suite":
            folder = row.get("folder", "UITests")
            if folder not in trees:
                trees[folder] = runner.tests_in_tree(root, folder)
            names = sorted(n for n in trees[folder] if runner.covers(row, n))
            if not names:
                raise runner.Bad(f"{row['id']}: no test is written in the classes it names")
        else:
            continue
        bundle = row.get("bundle", runner.SCREEN_BUNDLE)
        for place in places(row):
            device = place.split(", ")[0]
            for n in names:
                why = allowed(row, "leave_out", n, place)
                id = f"{row['id'] if row['kind'] == 'screen' else n} on {place}"
                if why:
                    left.append((id, why))
                    continue
                known = took.get(place, {}).get(n) or took.get(device, {}).get(n) or took.get("iPhone SE", {}).get(n)
                out.append(Item(id, row, n, place, bundle, known if known else 0.1 if bundle == "AMCoreTests" else GUESS))
    return out, left


def picked(all_items, words, rows):
    """The items that some words name, for a try of a part: NAME, or NAME@PLACE, several with semicolons between them.
    A name is "all", the id of a row, a class or Class/test."""
    if not words.strip():
        return all_items
    out = []
    for word in [w.strip() for w in words.split(";") if w.strip()]:
        name, _, place = (x.strip() for x in word.partition("@"))
        found = [i for i in all_items if name in ("all", i.row["id"], i.name, i.name.split("/")[0]) and place in ("", i.place)]
        if not found:
            raise ValueError(f"nothing in the full run is called {word}")
        out += [i for i in found if i not in out]
    return out


def shards(all_items):
    """[{"slots": [{"device", "parts": [{"place", "old", "tests": [item]}], "seconds"}], "seconds"}]: a job has three simulators
    at most, and each gets about 15 minutes of tests. The tests of a class stay together: some lean on the one before."""
    slots = []
    for device in DEVICES:
        groups = collections.OrderedDict()
        for i in all_items:
            if i.place.split(", ")[0] == device:
                key = i.name.split("/")[0] if i.row["kind"] == "suite" else i.id
                groups.setdefault((i.place, i.row["kind"] == "suite", key), []).append(i)
        cut = []
        for (place, old, key), some in groups.items():
            part, t = [], 0
            for i in some:
                if part and t + i.seconds > HOLDS:
                    cut.append((place, old, key, part, t))
                    part, t = [], 0
                part.append(i)
                t += i.seconds
            cut.append((place, old, key, part, t))
        bins = []
        for place, old, key, some, t in sorted(cut, key=lambda c: (-c[4], c[0], c[2])):
            for b in bins:
                more = 0 if (place, old) in b["parts"] else PART
                if b["seconds"] + t + more <= HOLDS:
                    break
            else:
                b, more = {"device": device, "parts": {}, "seconds": 0}, 0
                bins.append(b)
            b["parts"].setdefault((place, old), []).extend(some)
            b["seconds"] += t + more
        slots += bins
    slots.sort(key=lambda s: (-s["seconds"], s["device"]))
    out = []
    for a in range(0, len(slots), SIMULATORS):
        some = slots[a:a + SIMULATORS]
        out.append({"seconds": max(s["seconds"] for s in some), "slots": [
            {"device": s["device"], "seconds": s["seconds"], "parts": [{"place": p, "old": old, "tests": t} for (p, old), t in sorted(s["parts"].items())]}
            for s in some]})
    return out


def number(n):
    return f"{n + 1:02d}"


def lanes(cut):
    """The two halves of a full run, which run side by side, each one job after the other."""
    a, b, times = [], [], [0, 0]
    for n, s in enumerate(cut):
        lane = 0 if times[0] <= times[1] else 1
        (a, b)[lane].append(number(n))
        times[lane] += s["seconds"] + 270            # the fetch, the build and the simulators
    return a, b


def plan(cut, out=print):
    a, b = lanes(cut)
    for n, s in enumerate(cut):
        out(f"job {number(n)}, about {s['seconds'] / 60:.0f} min of tests: " + "; ".join(
            f"{x['device']}: {sum(len(p['tests']) for p in x['parts'])} tests" for x in s["slots"]))
    out(f"{sum(len(p['tests']) for s in cut for x in s['slots'] for p in x['parts'])} tests in {len(cut)} jobs, "
        f"about {sum(x['seconds'] for s in cut for x in s['slots']) / 60:.0f} minutes of simulators")
    return a, b


def write_shard(cut, name, folder, shard_items_only=False):
    """For one Mac job: slots.txt with a line for each simulator, and for each call of the test tool its list and its surroundings."""
    shard = next((s for n, s in enumerate(cut) if number(n) == name), None)
    if shard is None:
        raise ValueError(f"there is no job {name}, the plan has {len(cut)}")
    os.makedirs(folder, exist_ok=True)
    with open(os.path.join(folder, "slots.txt"), "w", encoding="utf-8") as f:
        for k, s in enumerate(shard["slots"], 1):
            f.write(f"{name}-{k} {DEVICES[s['device']]}\n")
    for k, s in enumerate(shard["slots"], 1):
        for p, part in enumerate(s["parts"], 1):
            base = os.path.join(folder, f"part-{name}-{k}-{p}")
            with open(base + ".txt", "w", encoding="utf-8") as f:
                f.write("".join(f"-only-testing:{i.bundle}/{i.name}\n" for i in part["tests"]))
            state = STATES[part["place"].partition(", ")[2]]
            with open(base + ".env", "w", encoding="utf-8") as f:
                f.write(f"AM_STATE={state}\nAM_DEVICE={OLD_NAMES[s['device']]}\nOLD={'yes' if part['old'] else 'no'}\n")
            with open(base + ".json", "w", encoding="utf-8") as f:
                json.dump({"device": s["device"], "place": part["place"], "tests": {f"{i.bundle}/{i.name}": i.id for i in part["tests"]}}, f)
            print(f"{part['place']}: {len(part['tests'])} tests")


# ---------------------------------------------------------------- what came back

LINE = re.compile(r"^Test Case '-\[(\w+)\.(\w+) (\w+)\]' (passed|failed|skipped) \(([\d.]+) seconds\)", re.M)
FAULT = re.compile(r"\.swift:\d+: error: -\[(\w+)\.(\w+) (\w+)\] : (.*)")


def from_lines(runner, text):
    """{Bundle/Class/test: a case as Xcode gives it} from the lines of the log: the results of a call that was stopped."""
    tries, said = {}, {}
    for line in text.splitlines():
        m = FAULT.search(line)
        if m:
            said.setdefault(f"{m[1]}/{m[2]}/{m[3]}", []).append(m[4])
        m = LINE.match(line)
        if m:
            key = f"{m[1]}/{m[2]}/{m[3]}"
            faults = said.pop(key, [])
            tries.setdefault(key, []).append({"nodeType": "Repetition", "result": m[4].capitalize(), "durationInSeconds": float(m[5]),
                                             "children": [{"nodeType": "Failure Message", "name": x} for x in faults]})
    return {k: {"nodeType": "Test Case", "result": t[-1]["result"], "durationInSeconds": sum(x["durationInSeconds"] for x in t),
                "children": t} for k, t in tries.items()}


def read_jobs(runner, folder):
    """({item id: result}, {job: its clock}, [what is wrong]) from the files that the Mac jobs left. Of two tries of a job the
    later one counts, test by test."""
    parts, wrong, clocks = [], [], {}
    files = {}
    for base, _, names in os.walk(folder):
        for n in names:
            files[os.path.join(base, n)] = n
    for path, n in sorted(files.items()):
        base = os.path.dirname(path)
        m = re.fullmatch(r"part-(\w+)-(\d)-(\d+)\.json", n)
        if re.fullmatch(r"mac-\w+\.json", n):
            try:
                with open(path, encoding="utf-8") as f:
                    clocks[base] = json.load(f)
            except ValueError:
                wrong.append(f"{n} cannot be read")
        if m:
            with open(path, encoding="utf-8") as f:
                parts.append((base, n[5:-5], json.load(f)))
    results, when = {}, {}
    for base, tag, what in parts:
        started = clocks.get(base, {}).get("started_at", 0)
        cases = {}
        try:
            with open(os.path.join(base, f"screen-{tag}.json"), encoding="utf-8") as f:
                said = json.load(f)
            models = [d.get("modelName", "no name") for d in said.get("devices", [])]
            names = [d.get("deviceName", "") for d in said.get("devices", [])]
            right = all(x.startswith(MODELS[what["device"]]) and (what["device"] != "iPhone Duo" or x in ("iPhone", "iPhone Duo")) for x in models)
            if models and not (right and all(n.endswith(tag.rsplit("-", 1)[0]) for n in names if n)):
                wrong.append(f"the results for {what['device']} in job {tag[:2]} come from {', '.join(models)}")
                continue
            for bundle in bundles(said.get("testNodes", [])):
                found = {}
                runner.walk_cases([bundle[1]], found)
                cases.update({f"{bundle[0]}/{k}": v for k, v in found.items()})
        except (OSError, ValueError, AttributeError, KeyError):
            pass
        try:
            with open(os.path.join(base, f"lines-{tag}.txt"), encoding="utf-8", errors="replace") as f:
                for k, v in from_lines(runner, f.read()).items():
                    cases.setdefault(k, v)
        except OSError:
            pass
        for key, id in what["tests"].items():
            if key in cases and started >= when.get(id, 0):
                r = runner.judge_case(cases[key])
                if r["why"][:1] != ["Testing was canceled"]:          # the job's time was over: it has no result
                    results[id], when[id] = r, started
    return results, clocks, wrong


def bundles(nodes, name=""):
    """[(the bundle's name, a node with tests)]: two bundles may hold a test of the same name."""
    out = []
    for n in nodes or []:
        if n.get("nodeType") in ("Unit test bundle", "UI test bundle"):
            out.append((n.get("name", ""), n))
        elif n.get("nodeType") == "Test Case":
            out.append((name, n))
        else:
            out += bundles(n.get("children"), name)
    return out


def load_known(root):
    with open(os.path.join(root, KNOWN), encoding="utf-8") as f:
        d = json.load(f)
    faults = []
    for k in d["known"]:
        name = k.get("test", "a row")
        if k.get("sort") not in SORTS or not str(k.get("reason", "")).strip() or not str(k.get("says", "")).strip() \
                or not re.fullmatch(r"\d{4}-\d\d-\d\d", k.get("date", "")) or not k.get("on"):
            faults.append(f"{KNOWN}: {name} needs on, sort, says, reason and date")
    for key in ("asserts_nothing", "duplicates"):
        faults += [f"{KNOWN}: {key}: {t} has no reason" for t, why in d.get(key, {}).items() if not str(why).strip()]
    return d, faults


def known_reason(known, item, result):
    """The row of the known list that covers this failure: the same test, the same place and the same words."""
    said = " / ".join(result["why"])
    return next((k for k in known["known"] if k["test"] == item.name and item.place in k["on"] and k["says"] in said), None)


STEPS = {
    "Get the commit": "the Mac could not fetch the commit",
    "Room on the disk": "the disk of the owner's Mac is nearly full",
    "The tests to run and the Xcode project": "the list of tests or the Xcode project could not be made",
    "This job's simulators": "a simulator could not be made on the Mac",
    "Build once": "the app does not build",
    "The simulators are up": "a simulator did not boot",
}


def why_jobs_ended(asked, wanted):
    """{job number: why it gave nothing, in plain words}. The same job may have run twice, once after it gave way."""
    out = {}
    for j in asked.get("jobs", []):
        m = re.match(r"Shard (\w+)\b", j["name"])
        if not m or m[1] not in wanted:
            continue
        bad = [n for n, end in j["steps"] if end not in ("success", "skipped")]
        named = next((STEPS[n] for n in bad if n in STEPS), None)
        if j["conclusion"] == "cancelled":
            why = "it gave its place to a merge gate, or somebody stopped it"
        elif not j["runner"]:
            why = "no Mac answered: none of the owner's three runners took it. Is his Mac on and awake?"
        elif named:
            why = named
        elif bad:
            why = f"it ended at the step '{bad[0]}'"
        else:
            why = "it ended well and left no result of these tests"
        out[m[1]] = why
    return out


def gave_way(asked, cut):
    """The jobs that a merge gate ended and that no later job of the run made good."""
    ends = {}
    for j in asked.get("jobs", []):
        m = re.match(r"Shard (\w+)\b", j["name"])
        if m:
            ends.setdefault(m[1], []).append(j["conclusion"])
    return sorted(n for n, c in ends.items() if n in {number(i) for i in range(len(cut))} and set(c) == {"cancelled"})


def summary(runner, root, level, all_items, left, cut, folder, asked, others, scope):
    """The one summary, as (numbers and lists, text). `others` are the results of the rows that need no simulator."""
    results, clocks, wrong = read_jobs(runner, folder)
    known, faults = load_known(root)
    problems, cause = wrong + faults, []
    of = {i.id: number(n) for n, s in enumerate(cut) for x in s["slots"] for p in x["parts"] for i in p["tests"]}
    ended = why_jobs_ended(asked, set(of.values()))
    if asked.get("error"):
        problems.append(f"what the jobs of this run did is not known: {asked['error']}")
    lists = collections.defaultdict(list)
    table = {p: collections.Counter() for p in dict.fromkeys(i.place for i in all_items)}
    used = set()
    for i in all_items:
        r = results.get(i.id)
        if r is None:
            status, r = "missing", {"why": [], "seconds": 0}
        else:
            status = r["status"]
        if status == "failed":
            k = known_reason(known, i, r)
            if k:
                status, r = "known", {**r, "why": [f"{k['sort']}, since {k['date']}: {k['reason']}"]}
                used.add(id(k))
        elif status == "skipped":
            why = allowed(i.row, "may_skip", i.name, i.place)
            if why:
                status, r = "may skip", {**r, "why": [why]}
        lists[status].append((i, r))
        table[i.place][status] += 1
        table[i.place]["seconds"] += r["seconds"]
        if status in ("passed", "flaky") and i.name in known.get("asserts_nothing", {}):
            table[i.place]["empty"] += 1
    ran = {i.place for s in ("passed", "flaky", "failed", "known") for i, _ in lists[s]}
    for n in sorted({of[i.id] for i, _ in lists["missing"]}):
        some = [i for i, _ in lists["missing"] if of[i.id] == n]
        cause.append(f"job {n}: {len(some)} test(s) did not run on {', '.join(sorted({i.place for i in some}))}: "
                     f"{ended.get(n, 'the job never ran')}")
    cause += [f"nothing ran on {p}: the device never booted, or its jobs died" for p in table if p not in ran and table[p]["skipped"] + table[p]["may skip"] == 0]
    for r in others:
        if r["status"] != "passed":
            cause.append(f"{r['id']}: {r['status']}: {'; '.join(r['why'][:3])}")
    work = sum(c["ended_at"] - c["started_at"] for c in clocks.values())
    longest = max([c["ended_at"] - c["started_at"] for c in clocks.values()], default=0)
    spent = (max(c["ended_at"] for c in clocks.values()) - min(c["started_at"] for c in clocks.values())) if clocks else 0
    over = []
    if level.get("budget_seconds") and longest > level["budget_seconds"]:
        over.append(f"over budget: a job took {runner.seconds_words(longest)}, each has {runner.seconds_words(level['budget_seconds'])}")
    if level.get("machine_minutes") and scope == "whole level" and work > level["machine_minutes"] * 60:
        over.append(f"over budget: {work / 60:.0f} minutes of the Mac, the level has {level['machine_minutes']}")
    count = {k: len(v) for k, v in lists.items()}
    good = count.get("passed", 0) + sum(r["status"] == "passed" for r in others)
    bad = count.get("failed", 0) + sum(r["status"] == "failed" for r in others)
    missing = count.get("missing", 0) + sum(r["status"] == "missing" for r in others)
    skipped = count.get("skipped", 0) + sum(r["status"] == "skipped" for r in others)
    total = len(all_items) + len(others)
    red = []
    if bad:
        names = [i.id for i, _ in lists["failed"]] + [r["id"] for r in others if r["status"] == "failed"]
        red.append(f"{bad} failed: " + ", ".join(names[:12]) + (f" and {len(names) - 12} more" if len(names) > 12 else ""))
    if missing:
        red.append(f"{missing} did not run")
    if skipped:
        red.append(f"{skipped} skipped with no leave")
    red += over + problems
    if not total:
        red.append("nothing was to run")
    head = (asked.get("head") or "")[:8] or "an unknown commit"
    if scope != "whole level":
        head += f", a part alone ({scope})"
    if os.environ.get("AM_PLANTS"):
        head += f", with the planted fault {os.environ['AM_PLANTS']} in the app"
    line = f"full run on {head}: " + ("green" if not red else "RED: " + "; ".join(red))
    s = {"level": "full", "scope": scope, "head": asked.get("head", ""), "ok": not red, "line": line, "expected": total,
         "ran": total - missing - skipped - count.get("may skip", 0), "passed": good, "failed": bad, "skipped": skipped, "missing": missing,
         "flaky": [i.id for i, _ in lists["flaky"]], "known": [i.id for i, _ in lists["known"]], "machine_minutes": round(work / 60, 1),
         "clock_minutes": round(spent / 60, 1), "over_budget": bool(over), "cause": cause,
         "places": {p: dict(c) for p, c in table.items()},
         "results": [{"id": i.id, "test": i.name, "row": i.row["id"], "place": i.place, "status": st, "seconds": r["seconds"], "why": r["why"]}
                     for st, some in lists.items() for i, r in some] + [{"id": r["id"], "status": r["status"], "seconds": r["seconds"], "why": r["why"]} for r in others]}
    out = [f"### {line}", ""]
    out += [f"**What stopped it:** {c}" for c in cause] + [""] * bool(cause)
    out += [f"{total} expected to run, {s['ran']} ran: {good} passed, {bad} failed, {count.get('flaky', 0)} flaky, {count.get('known', 0)} red and known; "
            f"{skipped} skipped with no leave, {count.get('may skip', 0)} skipped as the register allows, {missing} did not run. "
            f"{len(left)} left out by the register, with a reason. Over budget: {'yes' if over else 'no'}.",
            f"The Mac worked {work / 60:.0f} minutes in {len(clocks)} job(s), the longest {runner.seconds_words(longest)}, in {spent / 60:.0f} minutes by the clock.", ""]
    if lists["failed"] or any(r["status"] == "failed" for r in others):
        out += ["**Red**", ""]
        for i, r in lists["failed"]:
            out += [f"- **{i.id}**: {i.name}"] + [f"  - {w[:600]}" for w in r["why"]]
        for r in others:
            if r["status"] == "failed":
                out += [f"- **{r['id']}**: {r['name']}"] + [f"  - {w[:600]}" for w in r["why"]]
        out.append("")
    for key, title in (("skipped", "Skipped with no leave"), ("flaky", "Flaky: failed at first, passed on the second try"),
                       ("known", f"Red and known ({KNOWN})"), ("may skip", "Skipped as the register allows")):
        if lists[key]:
            out += [f"**{title}**", ""] + [f"- {i.id}: {' / '.join(r['why'])[:300]}" for i, r in lists[key]] + [""]
    if lists["missing"]:
        out += ["**Did not run**", ""]
        for n in sorted({of[i.id] for i, _ in lists["missing"]}):
            some = [i.id for i, _ in lists["missing"] if of[i.id] == n]
            out.append(f"- job {n}: {len(some)}: " + ", ".join(some[:6]) + (" and others" if len(some) > 6 else ""))
        out.append("")
    out += ["| Where | Expected | Passed | Failed | Flaky | Known red | Skipped | Did not run | Of the passed assert nothing | Minutes |", "|" + "---|" * 10]
    for p, c in table.items():
        n = sum(v for k, v in c.items() if k not in ("seconds", "empty"))
        out.append(f"| {p} | {n} | {c['passed']} | {c['failed']} | {c['flaky']} | {c['known']} | {c['skipped'] + c['may skip']} | {c['missing']} | {c['empty']} | {c['seconds'] / 60:.0f} |")
    for r in others:
        out.append(f"\n- {r['status']}: {r['id']}: {r['name']} ({runner.seconds_words(r['seconds'])})")
    ids = {(i.name, i.place) for i, _ in lists["passed"]}
    quiet = [k for k in known["known"] if id(k) not in used and all((k["test"], p) in ids for p in k["on"])]
    if quiet:
        out += ["", "**On the known list and green now. Take them out of it:** " + ", ".join(sorted({k["test"] for k in quiet}))]
    if left:
        out += ["", "**Left out by the register**", ""] + [f"- {why}: {', '.join(x for x, w in left if w == why)}"[:900] for why in dict.fromkeys(w for _, w in left)]
    return s, "\n".join(out) + "\n"


def keep_seconds(root, summary_file, date):
    """Writes what a run measured into seconds.json, from which the next run cuts its jobs."""
    with open(summary_file, encoding="utf-8") as f:
        s = json.load(f)
    path, held = os.path.join(root, SECONDS), measured(root)
    for r in s["results"]:
        if r.get("test") and r["seconds"] and r["status"] in ("passed", "flaky", "failed", "known"):
            held.setdefault(r["place"], {})[r["test"]] = r["seconds"]
    with open(path, "w", encoding="utf-8") as f:
        json.dump({"about": "How long each test took in the last full run that measured it, by place. The jobs of a full run are cut from it, nothing is judged by it. "
                            "Made by: python3 tools/test.py full --keep-seconds SUMMARY", "date": date,
                   "seconds": {p: dict(sorted(t.items())) for p, t in sorted(held.items())}}, f, indent=0)
        f.write("\n")
    print(f"{SECONDS}: {sum(len(t) for t in held.values())} times")
