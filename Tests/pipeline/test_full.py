"""The full run: a job that dies, a share that runs nothing, a device that never boots, a skip, a new fault under an old name.
Each is planted here in made-up results, and the level must not be green."""
import contextlib
import importlib.util
import io
import json
import os
import re
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
spec = importlib.util.spec_from_file_location("runner_for_full", os.path.join(ROOT, "tools", "test.py"))
runner = importlib.util.module_from_spec(spec)
spec.loader.exec_module(runner)
full = runner.full_run

OLD = "final class OldTests: XCTestCase {\n    func testOne() {}\n    func testTwo() throws {}\n}\n"
SUITE = {"id": "older-old", "name": "The older tests of OldTests hold", "area": "x", "levels": ["full"], "devices": ["iPhone SE", "iPhone Duo"], "kind": "suite",
         "classes": "^OldTests$", "tests": ["UITests/OldTests.swift"]}
GRIP = {"id": "grip", "name": "The grip moves", "area": "x", "levels": ["gate", "full"], "devices": ["iPhone SE"], "also_at_full": ["iPad mini, turned"],
        "kind": "screen", "tests": ["GripTests/testGrip"]}
MODEL = {"iPhone SE": "iPhone SE (3rd generation)", "iPad Pro 13-inch": "iPad Pro 13-inch (M5)", "iPhone Duo": "iPhone Duo", "iPad mini": "iPad mini (A20 Pro)"}


def case(name, *ends, said="it broke"):
    tries = [{"nodeType": "Repetition", "result": e, "children": [{"nodeType": "Failure Message" if e == "Failed" else "Skip Message", "name": said}]
              if e in ("Failed", "Skipped") else []} for e in ends]
    return {"nodeType": "Test Case", "nodeIdentifier": name + "()", "result": ends[-1], "durationInSeconds": 10, "children": tries}


class Full(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = folder.name
        clean = {k: v for k, v in os.environ.items() if k not in ("GITHUB_STEP_SUMMARY", "GITHUB_OUTPUT", "AM_PICK", "AM_JOB_STARTED")}
        patch = mock.patch.dict(os.environ, clean, clear=True)
        patch.start()
        self.addCleanup(patch.stop)
        self.known = {"known": [], "asserts_nothing": {}, "duplicates": {}}
        self.level = {"budget_seconds": 1680, "budget_for": "each job", "machine_minutes": 60}
        self.rows = [json.loads(json.dumps(r)) for r in (SUITE, GRIP)]
        self.put("UITests/OldTests.swift", OLD)
        self.jobs = None

    def put(self, path, what):
        file = os.path.join(self.root, path)
        os.makedirs(os.path.dirname(file), exist_ok=True)
        with open(file, "w", encoding="utf-8") as f:
            f.write(what if isinstance(what, str) else json.dumps(what))

    def call(self, *args):
        self.put("Tests/REGISTER.json", {"levels": {"quick": {}, "gate": {}, "full": self.level}, "rows": self.rows})
        self.put("Tests/pipeline/required-full.json", {**self.level, "rows": {r["id"]: len(full.places(r)) if r["kind"] in ("suite", "screen") else 1 for r in self.rows}})
        self.put(full.KNOWN, self.known)
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            status = runner.main(["full", *args], root=self.root)
        return status, out.getvalue()

    def cut(self):
        self.call("--list")
        rows = [r for r in runner.load_register(self.root)["rows"] if "full" in r["levels"]]
        return full.shards(full.items(runner, self.root, rows)[0])

    def results(self, change=lambda place, name, c: c, minutes=10, models=None, lines=False):
        """What the Mac jobs of a good run leave, with a change to each case. None takes the case away."""
        for n, shard in enumerate(self.cut()):
            name = full.number(n)
            with contextlib.redirect_stdout(io.StringIO()):
                full.write_shard(self.cut(), name, os.path.join(self.root, "parts", "full-mac-" + name))
            for k, slot in enumerate(shard["slots"], 1):
                for p, part in enumerate(slot["parts"], 1):
                    cases = [c for c in (change(part["place"], i.name, case(i.name, "Passed")) for i in part["tests"]) if c]
                    base = f"parts/full-mac-{name}/"
                    if lines:
                        text = "".join(f"Test Case '-[ArtificialMindsUITests.{c['nodeIdentifier'][:-2].replace('/', ' ')}]' {t['result'].lower()} (4.0 seconds)\n"
                                       for c in cases for t in c["children"])
                        self.put(base + f"lines-{name}-{k}-{p}.txt", text)
                        continue
                    self.put(base + f"screen-{name}-{k}-{p}.json", {"devices": [{"modelName": (models or MODEL)[slot["device"]]}], "testNodes": [
                        {"nodeType": "UI test bundle", "name": "ArtificialMindsUITests", "children": cases}]})
            self.put(f"parts/full-mac-{name}/mac-{name}.json", {"started_at": 1000, "ended_at": 1000 + 60 * minutes, "shard": name})

    def combine(self):
        self.put("parts/jobs.json", {"head": "abcdef1234", "jobs": self.jobs or [
            {"name": "Shard 01 / Mac", "conclusion": "success", "runner": True, "steps": []}]})
        status, out = self.call("--combine", os.path.join(self.root, "parts"))
        return status, out, out.strip().splitlines()[-1]

    def test_a_good_run_is_green_in_one_line(self):
        self.results()
        status, out, last = self.combine()
        self.assertEqual((status, last), (0, "full run on abcdef12: green"), out)
        self.assertIn("6 expected to run, 6 ran: 6 passed", out)

    def test_a_failure_is_red_and_named(self):
        self.results(lambda place, name, c: case(name, "Failed", "Failed") if place == "iPad mini, turned" else c)
        status, out, last = self.combine()
        self.assertEqual(status, 1)
        self.assertIn("RED: 1 failed: grip on iPad mini, turned", last)
        self.assertIn("it broke", out)

    def test_a_job_that_died(self):
        self.results()
        for file in os.listdir(os.path.join(self.root, "parts/full-mac-01")):
            os.remove(os.path.join(self.root, "parts/full-mac-01", file))
        self.jobs = [{"name": "Shard 01 / Mac", "conclusion": "failure", "runner": True, "steps": [["Build once", "failure"]]}]
        status, out, last = self.combine()
        self.assertEqual(status, 1)
        self.assertIn("did not run", last)
        self.assertIn("**What stopped it:** job 01", out)
        self.assertIn("the app does not build", out)

    def test_a_share_that_ran_no_test(self):
        self.results(lambda place, name, c: None if place == "iPhone Duo" else c)
        status, out, last = self.combine()
        self.assertEqual((status, last), (1, "full run on abcdef12: RED: 2 did not run"))
        self.assertIn("nothing ran on iPhone Duo: the device never booted", out)

    def test_a_device_that_never_booted(self):
        self.results(lambda place, name, c: None if place.startswith("iPad mini") else c)
        self.jobs = [{"name": "Shard 01 / Mac", "conclusion": "failure", "runner": True, "steps": [["The simulators are up", "failure"]]}]
        status, out, _ = self.combine()
        self.assertEqual(status, 1)
        self.assertIn("a simulator did not boot", out)

    def test_one_test_that_is_written_and_did_not_run(self):
        self.results(lambda place, name, c: None if name == "OldTests/testTwo" and place == "iPhone SE" else c)
        status, out, last = self.combine()
        self.assertEqual(status, 1)
        self.assertIn("1 did not run", last)
        self.assertIn("OldTests/testTwo on iPhone SE", out)

    def test_a_skip_needs_leave(self):
        skip = lambda place, name, c: case(name, "Skipped", said="iPad only") if name == "OldTests/testOne" and place == "iPhone SE" else c
        self.results(skip)
        self.assertIn("1 skipped with no leave", self.combine()[2])
        self.rows[0]["may_skip"] = {"OldTests/testOne": {"on": ["iPhone SE"], "reason": "an iPad has the column"}}
        status, out, _ = self.combine()
        self.assertEqual(status, 0, out)
        self.assertIn("an iPad has the column", out)

    def test_a_known_red_covers_its_place_and_its_words_alone(self):
        words = ["the row is gone"]
        self.known["known"] = [{"test": "OldTests/testOne", "on": ["iPhone SE"], "sort": "test to update", "says": "the row is gone",
                                "reason": "the row moved to the Menu", "date": "2026-12-24"}]
        red = lambda where: lambda place, name, c: case(name, "Failed", "Failed", said=words[0]) if name == "OldTests/testOne" and place == where else c
        self.results(red("iPhone SE"))
        status, out, _ = self.combine()
        self.assertEqual(status, 0, out)
        self.assertIn("1 red and known", out)
        self.results(red("iPhone Duo"))
        self.assertEqual(self.combine()[0], 1)
        words[0] = "the page is blank"
        self.results(red("iPhone SE"))
        self.assertIn("RED: 1 failed", self.combine()[2])

    def test_a_known_red_that_is_green_is_named(self):
        self.known["known"] = [{"test": "OldTests/testOne", "on": ["iPhone SE"], "sort": "test to update", "says": "x", "reason": "y", "date": "2026-12-24"}]
        self.results()
        self.assertIn("green now. Take them out of it:** OldTests/testOne", self.combine()[1])

    def test_a_known_red_needs_its_words_a_reason_and_a_date(self):
        self.known["known"] = [{"test": "OldTests/testOne", "on": ["iPhone SE"], "sort": "test to update", "says": "", "reason": "y", "date": "2026-12-24"}]
        self.results()
        self.assertIn("needs on, sort, says, reason and date", self.combine()[2])

    def test_a_pass_on_the_second_try_is_flaky(self):
        self.results(lambda place, name, c: case(name, "Failed", "Passed") if name == "GripTests/testGrip" and place == "iPhone SE" else c)
        status, out, _ = self.combine()
        self.assertEqual(status, 0, out)
        self.assertIn("1 flaky", out)
        self.assertIn("grip on iPhone SE: it failed at first and passed on the second try", out)

    def test_the_lines_of_a_job_that_was_ended_count(self):
        self.results(lines=True)
        self.assertEqual(self.combine()[2], "full run on abcdef12: green")

    def test_results_of_another_device_do_not_count(self):
        self.results(models={**MODEL, "iPhone Duo": "iPhone 17"})
        status, out, last = self.combine()
        self.assertEqual(status, 1)
        self.assertIn("come from iPhone 17", last)

    def test_too_long_a_job_and_too_much_of_the_mac(self):
        self.results(minutes=29)
        self.assertIn("over budget: a job took 29 min", self.combine()[2])
        self.results(minutes=20)
        self.level["machine_minutes"] = 15
        self.assertIn("20 minutes of the Mac, the level has 15", self.combine()[2])

    def test_nobody_asked_github(self):
        self.results()
        self.jobs = [{}]
        os.makedirs(os.path.join(self.root, "parts"), exist_ok=True)
        self.put("parts/jobs.json", {"error": "GitHub did not answer"})
        status, out = self.call("--combine", os.path.join(self.root, "parts"))
        self.assertEqual(status, 1)
        self.assertIn("GitHub did not answer", out)

    def test_a_check_beside_the_mac_that_did_not_run(self):
        self.rows.append({"id": "drift", "name": "drift", "area": "x", "levels": ["full"], "devices": [], "kind": "check", "run": ["true"], "tests": ["x"]})
        self.results()
        status, out, last = self.combine()
        self.assertEqual(status, 1)
        self.assertIn("drift: missing", out)

    def test_a_part_is_never_called_the_whole(self):
        self.results()
        with mock.patch.dict(os.environ, {"AM_PICK": "all"}):
            self.assertIn("a part alone (all): green", self.combine()[2])
        with mock.patch.dict(os.environ, {"AM_PICK": "gripp"}):
            self.assertEqual(self.combine()[0], 2)

    def test_a_job_that_gave_way_runs_again_and_another_does_not(self):
        cut = [None] * 3
        job = lambda n, end: {"name": f"Shard {n} / Mac", "conclusion": end}
        asked = {"jobs": [job("01", "cancelled"), job("02", "failure"), job("03", "cancelled"), job("03", "success")]}
        self.assertEqual(full.gave_way(asked, cut), ["01"])

    def test_a_class_whose_tests_are_gone_stops_the_run(self):
        self.put("UITests/OldTests.swift", "")
        self.assertEqual(self.call("--plan")[0], 2)

    def test_the_plan_of_the_register_holds_every_test_once(self):
        rows = [r for r in runner.load_register(ROOT)["rows"] if "full" in r["levels"]]
        items, _ = full.items(runner, ROOT, rows)
        cut = full.shards(items)
        planned = [i.id for s in cut for x in s["slots"] for p in x["parts"] for i in p["tests"]]
        self.assertEqual(sorted(planned), sorted(i.id for i in items))
        self.assertEqual(len(planned), len(set(planned)))
        self.assertTrue(all(len(s["slots"]) <= full.SIMULATORS for s in cut))
        a, b = full.lanes(cut)
        self.assertEqual(sorted(a + b), [full.number(n) for n in range(len(cut))])
        for s in cut:                                    # a job ends at 25 minutes, with about 3 before the first test
            self.assertLessEqual(s["seconds"], 21 * 60)

    def test_the_known_list_of_the_repository_is_right(self):
        known, faults = full.load_known(ROOT)
        self.assertEqual(faults, [])
        written = runner.tests_in_tree(ROOT, "UITests")
        named = {k["test"] for k in known["known"]} | set(known["asserts_nothing"]) | set(known["duplicates"])
        self.assertEqual(sorted(named - written), [], "tests that are gone")
        rows = {r["id"] for r in runner.load_register(ROOT)["rows"]}
        self.assertEqual({w.split(":")[0] for w in known["duplicates"].values()} - rows, set(), "a duplicate names the row that covers it")

    def test_the_words_of_the_register_are_checked(self):
        for bad, says in (({"also_at_full": ["iPhone 5"]}, "no place is called iPhone 5"), ({"also_at_full": ["iPhone SE"]}, "a place stands twice"),
                          ({"leave_out": {"a": {"on": ["iPhone SE"], "reason": ""}}}, "leave_out of a needs")):
            self.assertIn(says, " ".join(full.row_faults({**GRIP, **bad})))

    def test_the_steps_are_those_of_the_workflow(self):
        with open(os.path.join(ROOT, ".github/workflows/full-mac.yml"), encoding="utf-8") as f:
            text = f.read()
        for step in full.STEPS:
            self.assertIn(f"- name: {step}\n", text)


class Servers(unittest.TestCase):
    def test_the_made_up_site_is_the_whole_bundle(self):
        spec = importlib.util.spec_from_file_location("servers", os.path.join(ROOT, "Tests/full/servers.py"))
        servers = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(servers)
        files = servers.bundle(ROOT)
        with open(os.path.join(ROOT, "Starter/app.json"), encoding="utf-8") as f:
            index = json.load(f)
        wanted = [p["url"] for p in index["pieces"]] + [p["file"] for p in index["pictures"]]
        for address in wanted:
            path = re.sub(r"^https://[^/]+|[?#].*$", "", address)
            self.assertTrue(os.path.isfile(files.get(servers.unquote(path), "")), path)


if __name__ == "__main__":
    unittest.main()
