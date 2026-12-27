"""The runner of tools/test.py: a failure, a skip and a check that did not run all end in a failure."""
import contextlib
import importlib.util
import io
import json
import os
import re
import shutil
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
spec = importlib.util.spec_from_file_location("runner", os.path.join(ROOT, "tools", "test.py"))
runner = importlib.util.module_from_spec(spec)
spec.loader.exec_module(runner)

LEVELS = {"quick": {"budget_seconds": 300}, "gate": {"budget_seconds": 1200, "flaky_limit": 2}, "full": {}}
SWIFT = """[1/3] Testing AMCoreTests.ATests/testOne
[2/3] Testing AMCoreTests.ATests/testTwo
[3/3] Testing AMCoreTests.ATests/testThree
Test Case 'ATests.testOne' passed (0.25 seconds)
Test Case 'ATests.testTwo' passed (0.5 seconds)
/w/A.swift:9: ATests.testThree : Test skipped: Apple alone has it
Test Case 'ATests.testThree' skipped (0.0 seconds)
"""


def row(id="a", code="print('done')", **more):
    return {"id": id, "says": id, "level": "quick", "kind": "check", "run": ["python3", "-c", code], **more}


class Runner(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = folder.name
        clean = {k: v for k, v in os.environ.items() if k not in ("GITHUB_STEP_SUMMARY", "AM_JOB_STARTED", "GITHUB_RUN_ATTEMPT", "GITHUB_REF_NAME")}
        patch = mock.patch.dict(os.environ, clean, clear=True)
        patch.start()
        self.addCleanup(patch.stop)

    def run_level(self, rows, *args, levels=LEVELS, level="quick"):
        """Runs a level of a tree that holds these checks, and these screen tests with a behaviour each."""
        behaviours = [{"id": r["id"], "says": r["says"], "tests": [{**r, "test": "UITests/Behaviours/" + r["test"]}]} for r in rows if r["kind"] == "screen"]
        os.makedirs(os.path.join(self.root, "Tests", "tree", "app"), exist_ok=True)
        for name, what in (("app/a.json", {"product": "app", "area": "A", "behaviours": behaviours}), ("checks.json", {"levels": levels, "checks": [r for r in rows if r["kind"] != "screen"]}), ("GATE.txt", None)):
            with open(os.path.join(self.root, "Tests", "tree", name), "w") as f:
                f.write(json.dumps(what) if what else "")
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            status = runner.main([level, *args], root=self.root)
        return status, out.getvalue()

    def test_passing_checks_pass_and_leave_a_summary(self):
        summary = os.path.join(self.root, "step.md")
        with mock.patch.dict(os.environ, {"GITHUB_STEP_SUMMARY": summary}):
            status, out = self.run_level([row("a"), row("b")])
        self.assertEqual(status, 0, out)
        self.assertIn("2 to run, 2 ran, 2 passed, 0 failed, 0 skipped, 0 did not run, 0 known", out)
        with open(summary) as f:
            self.assertIn("2 passed", f.read())
        with open(os.path.join(self.root, "artifacts/test-results/quick-all.json")) as f:
            self.assertTrue(json.load(f)["ok"])

    def test_a_failure_fails_and_the_rest_still_runs(self):
        status, out = self.run_level([row("a", "print('why it broke'); raise SystemExit(3)"), row("b")])
        self.assertEqual(status, 1)
        self.assertIn("2 ran, 1 passed, 1 failed", out)
        self.assertIn("exit status 3", out)
        self.assertIn("| why it broke", out)

    def test_a_check_that_does_not_show_its_work_fails(self):
        status, out = self.run_level([row(must_print="^PASS", at_least=2, code="print('PASS')")])
        self.assertEqual(status, 1)
        self.assertIn("1 time(s), at least 2", out)

    def test_a_check_that_says_it_skipped_fails_the_level(self):
        for code in ("print('SKIPPED: no browser')", "print('OK (skipped=2)')"):
            status, out = self.run_level([row(code=code)])
            self.assertEqual(status, 1)
            self.assertIn("1 skipped", out)

    def test_a_program_that_is_not_installed_is_a_skip_that_fails(self):
        status, out = self.run_level([row(run=["no-such-program-here"])], "--allow-missing-toolchain")
        self.assertEqual(status, 1)
        self.assertIn("no-such-program-here is not installed", out)

    def test_a_check_past_its_limit_is_stopped(self):
        status, out = self.run_level([row(code="import time; time.sleep(30)", limit_seconds=1)])
        self.assertEqual(status, 1)
        self.assertIn("stopped after its limit of 1 seconds", out)

    def test_a_level_over_its_time_says_so_first_and_stops_nothing(self):
        status, out = self.run_level([row()], levels={**LEVELS, "quick": {"budget_seconds": 0.001}})
        self.assertEqual(status, 0, out)
        self.assertLess(out.index("OVER ITS TIME"), out.index("1 to run"))

    def test_a_rule_for_merges_is_noted_elsewhere_and_fails_a_merge(self):
        broken = row("rules", "print('FAIL a rule'); raise SystemExit(1)", at_merge=True)
        for ref, args, want in (("fable/x", (), 0), ("", (), 0), ("ready/x", (), 1), ("main", (), 1), ("fable/x", ("--only", "rules"), 1)):
            with self.subTest(ref + str(args)), mock.patch.dict(os.environ, {"GITHUB_REF_NAME": ref}):
                status, out = self.run_level([broken, row()], *args)
                self.assertEqual(status, want, out)
                self.assertIn("FAIL a rule", out)
                self.assertEqual("1 noted: it would stop a merge" in out, not want)

    def test_a_level_or_a_kind_with_no_rows_stops(self):
        self.assertEqual(self.run_level([])[0], 2)
        for kind in ("unit", "page"):
            self.assertEqual(self.run_level([row()], "--kind", kind)[0], 2)

    def test_known_faults_are_printed_when_the_check_passes(self):
        status, out = self.run_level([row(code="print('KNOWN about: a drawing is too wide')")])
        self.assertEqual(status, 0)
        self.assertIn("1 known fault(s)", out)
        self.assertIn("known: about: a drawing is too wide", out)

    # joining the jobs
    def join(self, rows, parts, **how):
        folder = os.path.join(self.root, "parts")
        shutil.rmtree(folder, ignore_errors=True)
        for i, part in enumerate(parts):
            more = {} if isinstance(part, list) else part
            part = more.pop("results") if more else part
            os.makedirs(os.path.join(folder, str(i)))
            with open(os.path.join(folder, str(i), f"quick-{i}.json"), "w") as f:
                json.dump({"started_at": 1000, "ended_at": 1010, "attempt": 1, "scope": "kind check", "results": part, **more}, f)
        os.makedirs(folder, exist_ok=True)
        with mock.patch.object(runner.time, "time", return_value=1020):
            return self.run_level(rows, "--combine", folder, **how)

    @staticmethod
    def result(id, status="passed"):
        return {"id": id, "name": id, "kind": "check", "status": status, "seconds": 1, "why": []}

    def test_joined_jobs_pass(self):
        status, out = self.join([row("a"), row("b")], [[self.result("a")], [self.result("b")]])
        self.assertEqual(status, 0, out)
        self.assertIn("Time 10 s of 5 min 00 s", out)

    EACH = {**LEVELS, "quick": {"budget_seconds": 300, "budget_for": "each job"}}

    def test_a_job_that_left_nothing_shows_as_not_run(self):
        status, out = self.join([row("a"), row("b")], [[self.result("a")]])
        self.assertEqual(status, 1)
        self.assertIn("1 did not run", out)
        self.assertIn("b: missing", out)

    def test_no_job_left_a_summary(self):
        self.assertEqual(self.join([row("a")], [])[0], 1)

    def test_a_failed_job_fails_the_join(self):
        self.assertEqual(self.join([row("a")], [[self.result("a", "failed")]])[0], 1)

    def test_a_rerun_takes_the_newer_result(self):
        first = {"results": [self.result("a", "failed")], "started_at": 0, "ended_at": 9}
        with mock.patch.dict(os.environ, {"GITHUB_RUN_ATTEMPT": "2"}):
            status, out = self.join([row("a")], [{"results": [self.result("a")], "attempt": 2}, first])
            self.assertEqual(status, 0, out)
            self.assertIn("1 result(s) are from an earlier attempt", self.join([row("a")], [{**first, "results": [self.result("a")]}])[1])

    def test_two_jobs_that_ran_one_row(self):
        self.assertIn("two jobs ran it", self.join([row("a")], [[self.result("a")], [self.result("a")]])[1])

    # the screen tests
    BOTH = ("iPhone SE", "iPad Pro 13-inch")

    def screen_row(self, id="s", test="HomeTests/testOpens", places=BOTH):
        return {"id": id, "says": id, "level": "gate", "kind": "screen", "test": test, "places": list(places)}

    @staticmethod
    def case(result="Passed", name="HomeTests/testOpens", tries=(), said=(), seconds=12.5):
        told = [{"nodeType": "Failure Message", "name": m} for m in said]
        again = [{"nodeType": "Repetition", "name": str(i), "result": t, "children": told if t == "Failed" else []} for i, t in enumerate(tries)]
        return {"nodeType": "Test Case", "nodeIdentifier": name + "()", "result": result, "durationInSeconds": seconds,
                "children": again or told}

    MODELS = {"se": "iPhone SE (3rd generation)", "ipad": "iPad Pro 13-inch (M5)"}

    @staticmethod
    def asked(stop=None, end="failure", runner_=True, **more):
        """What the jobs of a run did: every step went well, or it stopped at one."""
        steps = [[n, "success"] for n in (*runner.MAC_STEPS, "The screen tests, all simulators side by side")]
        if stop:
            at = [n for n, _ in steps].index(stop)
            steps = steps[:at] + [[stop, end]] + [[n, "skipped"] for n, _ in steps[at + 1:]]
        job = {"name": "Screen tests" + runner.MAC_JOB, "conclusion": end if stop or not runner_ else "success", "runner": runner_, "steps": steps if runner_ else []}
        return {"head": "a" * 40, "main": "b" * 40, "trouble": "", "jobs": [job], **more}

    def gate(self, cases, rows=None, mac=(100, 700), asked=None, more=None, models=MODELS):
        """The gate's last job: `cases` is what Xcode said for each device, by its short name."""
        folder = os.path.join(self.root, "parts")
        os.makedirs(folder, exist_ok=True)
        for name, what in {"jobs.json": json.dumps(asked or self.asked()), **(more or {})}.items():
            with open(os.path.join(folder, name), "w") as f:
                f.write(what)
        for short, nodes in cases.items():
            with open(os.path.join(folder, f"screen-{short}.json"), "w") as f:
                json.dump({"devices": [{"modelName": models[short]}], "testNodes": [{"nodeType": "Test Plan", "children": [{"nodeType": "Test Suite", "children": nodes}]}]}, f)
        if mac:
            with open(os.path.join(folder, "mac.json"), "w") as f:
                json.dump({"started_at": mac[0], "ended_at": mac[1], "attempt": 1, "build_seconds": 27}, f)
        with open(os.path.join(folder, "gate-build.json"), "w") as f:
            json.dump({"started_at": 40, "ended_at": 440, "attempt": 1, "scope": "kind build", "results": [{**self.result("p"), "kind": "build"}]}, f)
        rows = rows or [self.screen_row()]
        return self.run_level([row("p", kind="build", level="gate"), *rows], "--combine", folder, level="gate")

    def test_screen_tests_that_pass_on_both_devices(self):
        status, out = self.gate({"se": [self.case()], "ipad": [self.case()]})
        self.assertEqual(status, 0, out)
        self.assertIn("3 to run, 3 ran, 3 passed", out)
        self.assertIn("Time 10 min 00 s of 20 min 00 s", out)                 # the longest job, not the wait for the Mac
        self.assertIn("s on iPhone SE", out)

    def test_a_screen_test_that_fails_on_one_device(self):
        status, out = self.gate({"se": [self.case()], "ipad": [self.case("Failed", tries=("Failed", "Failed"), said=["the card did not open"])]})
        self.assertEqual(status, 1)
        self.assertIn("s on iPad Pro 13-inch: failed", out)
        self.assertIn("the card did not open", out)
        self.assertIn("each of 2 tries", out)

    def test_a_pass_on_the_second_try_is_called_flaky(self):
        for last in ("Passed", "Failed"):                       # whatever Xcode calls the whole
            status, out = self.gate({"se": [self.case()], "ipad": [self.case(last, tries=("Failed", "Passed"), said=["too slow"])]})
            self.assertEqual(status, 0, out)
            self.assertIn("2 passed, 1 flaky, 0 failed", out)
            self.assertIn("PASSED, with 1 flaky", out)
            self.assertIn("flaky  s on iPad Pro 13-inch", out)
            self.assertIn("passed on the second try: too slow", out)

    FLAKY = ("Failed", "Passed")

    def many(self, flaky, of=5):
        """Rows with one device each, the first `flaky` of them passed on the second try."""
        rows = [self.screen_row(f"r{i}", f"HomeTests/test{i}", ["iPhone SE"]) for i in range(of)]
        return rows, {"se": [self.case(name=f"HomeTests/test{i}", tries=self.FLAKY if i < flaky else ()) for i in range(of)]}

    def test_more_than_two_flaky_results_fail_the_gate(self):
        for flaky, status in ((2, 0), (3, 1)):
            rows, cases = self.many(flaky)
            got, out = self.gate(cases, rows)
            self.assertEqual(got, status, out)
        self.assertIn("3 results are flaky, and a run may have 2: r0 on iPhone SE, r1 on iPhone SE, r2 on iPhone SE", out)

    def test_a_test_that_is_flaky_on_both_devices_fails_the_gate(self):
        both = self.case(tries=self.FLAKY)
        status, out = self.gate({"se": [both], "ipad": [both]})
        self.assertEqual(status, 1)
        self.assertIn("s: flaky at more than one place", out)

    def test_the_summary_says_first_what_stopped_the_mac(self):
        rows = [self.screen_row(f"r{i}", f"HomeTests/test{i}") for i in range(3)]
        for asked, more, words in (
                (self.asked("Build once"), {"build-errors.txt": "App/A.swift:3:1: error: no such thing\n** TEST BUILD FAILED **\n"}, "the app does not build"),
                (self.asked("The simulators are up"), {}, "a simulator did not boot"),
                (self.asked("Room on the disk"), {}, "the disk of the owner's Mac is nearly full"),
                (self.asked(runner_=False, end="cancelled"), {}, "no Mac answered"),
                (self.asked(trouble="The branch does not join the newest main"), {}, "The branch does not join the newest main"),
                (self.asked("The screen tests, all simulators side by side"), {}, "the tests did not run on iPhone SE and iPad Pro 13-inch")):
            with self.subTest(words):
                status, out = self.gate({}, rows, mac=None, asked=asked, more=more)
                self.assertEqual(status, 1)
                lines = [x for x in out.splitlines() if x.strip()]
                self.assertIn("What stopped it: " + words, lines[1])
                self.assertIn("6 results, because of what stopped it", out)
                self.assertNotIn("it was to run and did not", out)
                if more:
                    self.assertIn("App/A.swift:3:1: error: no such thing", lines[2])

    def test_a_failed_test_is_not_called_a_stop(self):
        status, out = self.gate({"se": [self.case()], "ipad": [self.case("Failed", said=["no"])]}, asked=self.asked("The screen tests, all simulators side by side"))
        self.assertEqual(status, 1)
        self.assertNotIn("What stopped it", out)

    def test_a_mac_job_that_failed_with_every_test_green_fails(self):
        status, out = self.gate({"se": [self.case()], "ipad": [self.case()]}, asked=self.asked("The screen tests, all simulators side by side"))
        self.assertEqual(status, 1)
        self.assertIn("the job 'Screen tests / Mac' ended as failure, at 'The screen tests, all simulators side by side'", out)

    def test_the_steps_that_are_named_are_the_workflows_own(self):
        with open(os.path.join(ROOT, ".github", "workflows", "mac.yml")) as f:
            text = f.read()
        self.assertIn(f"\n    name: {runner.MAC_JOB[3:]}\n", text)
        for step in runner.MAC_STEPS:
            self.assertIn(f"\n      - name: {step}\n", text)

    def test_results_of_another_device_and_a_clock_that_runs_back(self):
        both = {"se": [self.case()], "ipad": [self.case()]}
        status, out = self.gate(both, models={"se": "iPhone SE (3rd generation)", "ipad": "iPhone SE (3rd generation)"})
        self.assertEqual(status, 1)
        self.assertIn("the results for iPad Pro 13-inch come from iPhone SE (3rd generation)", out)
        status, out = self.gate(both, mac=(700, 100))
        self.assertEqual(status, 1)
        self.assertIn("ended before it started", out)
        os.remove(os.path.join(self.root, "parts", "mac.json"))
        self.assertIn("left no clock", self.gate(both, mac=None)[1])

    def test_a_screen_test_that_did_not_run_fails_the_gate(self):
        status, out = self.gate({"se": [self.case()], "ipad": []})
        self.assertEqual(status, 1)
        self.assertIn("s on iPad Pro 13-inch: missing", out)
        os.remove(os.path.join(self.root, "parts", "screen-ipad.json"))
        status, out = self.gate({"se": [self.case()]})
        self.assertEqual(status, 1)
        self.assertIn("left no results for iPad Pro 13-inch", out)

    def test_a_screen_test_that_skips_fails_the_gate_with_its_reason(self):
        skip = {**self.case("Skipped"), "children": [{"nodeType": "Skip Message", "name": "Test skipped - no pencil"}]}
        status, out = self.gate({"se": [self.case()], "ipad": [skip]})
        self.assertEqual(status, 1)
        self.assertIn("1 skipped", out)
        self.assertIn("no pencil", out)

    def test_a_screen_test_with_no_row_is_named(self):
        status, out = self.gate({"se": [self.case(), self.case(name="HomeTests/testMore")], "ipad": [self.case()]})
        self.assertEqual(status, 1)
        self.assertIn("HomeTests/testMore ran on iPhone SE and is not in the tree for it", out)

    def test_the_lists_for_the_mac(self):
        lists = os.path.join(self.root, "lists")
        rows = [self.screen_row(), self.screen_row("t", "MenuTests/testRests", ["iPhone SE"])]
        status, out = self.run_level(rows, "--screen-lists", lists, level="gate")
        self.assertEqual(status, 0, out)
        with open(os.path.join(lists, "tests-se.1.txt")) as f:
            self.assertEqual(f.read(), "-only-testing:ArtificialMindsUITests/HomeTests/testOpens\n-only-testing:ArtificialMindsUITests/MenuTests/testRests\n")
        with open(os.path.join(lists, "tests-ipad.2.txt")) as f:
            self.assertEqual(f.read().count("\n"), 1)
        with open(os.path.join(lists, "slots.txt")) as f:
            self.assertEqual(f.read(), "1 se\n2 ipad\n")

    def test_a_green_quick_check_names_what_it_did_not_look_at(self):
        status, out = self.run_level([row("a"), self.screen_row("menu-opens", "MenuTests/testA")])
        self.assertEqual(status, 0, out)
        self.assertIn("NOT looked at here, the gate alone does: menu-opens", out)
        self.assertNotIn("NOT looked at", self.run_level([row("a")])[1])

    def test_a_build_needs_a_green_whole_full_run_of_its_own_code(self):
        def asked(title, tree):
            answers = {"git": "t1", "gh run": json.dumps([{"headSha": "s", "displayTitle": title, "url": "U"}]), "gh api": tree}
            return lambda words, **_: mock.Mock(returncode=0, stderr="", stdout=answers["git" if words[0] == "git" else " ".join(words[:2])])
        for title, tree, status in (("Full run main ", "t1", 0), ("Full run main ", "t2", 1), ("Full run main gallery-grip@se", "t1", 1)):
            with mock.patch.object(runner.subprocess, "run", asked(title, tree)):
                self.assertEqual(self.run_level([], "--last", level="full")[0], status, (title, tree))

    # the full run
    def full(self, cases, rows, *args, jobs=None):
        """The full run's last job. `cases` is what each simulator of each job left: (job, place, number) and its cases."""
        folder = os.path.join(self.root, "parts")
        shutil.rmtree(folder, ignore_errors=True)
        for (job, short, n), nodes in cases.items():
            os.makedirs(os.path.join(folder, str(job)), exist_ok=True)
            with open(os.path.join(folder, str(job), f"screen-{short}.{n}.json"), "w") as f:
                json.dump({"devices": [{"modelName": {"duo": "iPhone"}.get(short, self.MODELS["se"])}], "testNodes": nodes}, f)
            with open(os.path.join(folder, str(job), "mac.json"), "w") as f:
                json.dump({"started_at": 100 * job, "ended_at": 100 * job + 600, "build_seconds": 27}, f)
        with open(os.path.join(folder, "jobs.json"), "w") as f:
            json.dump({"head": "a" * 40, "main": "", "trouble": "", "jobs": jobs or self.asked()["jobs"]}, f)
        return self.run_level(rows, "--combine", folder, *args, level="full")

    def full_row(self, id, test, places=("iPhone SE",), **more):
        return {**self.screen_row(id, test, places), "level": "full", **more}

    def test_the_full_run_joins_its_jobs(self):
        rows = [self.full_row("a", "HomeTests/testA", ["iPhone SE", "iPhone SE, turned", "iPhone Duo folded"]), self.full_row("b", "HomeTests/testB")]
        a, b = self.case(name="HomeTests/testA"), self.case(name="HomeTests/testB")
        parts = {(1, "se", 1): [a], (1, "duo", 2): [a], (2, "se", 1): [b], (2, "se-turned", 1): [a]}
        status, out = self.full(parts, rows)
        self.assertEqual(status, 0, out)
        self.assertIn("4 to run, 4 ran, 4 passed", out)
        self.assertIn("together 20 minutes of the Mac in 2 jobs, 12 minutes by the clock", out)
        self.assertNotIn("a on iPhone SE:", out)                          # what is green is counted alone
        parts[(2, "se", 1)] = []
        status, out = self.full(parts, rows)
        self.assertEqual(status, 1)
        self.assertIn("missing  b on iPhone SE", out)
        self.assertEqual(self.full(parts, rows, "--only", "a")[0], 0)

    def test_a_waiting_test_stands_apart_and_stops_nothing(self):
        rows = [self.full_row("a", "HomeTests/testA", waiting={"why": "the row stands too high", "at": ["iPhone SE"], "says": "-88"}), self.full_row("b", "HomeTests/testB")]
        red, green = self.case("Failed", name="HomeTests/testA", said=["-88"]), self.case(name="HomeTests/testB")
        status, out = self.full({(1, "se", 1): [red, green]}, rows)
        self.assertEqual(status, 0, out)
        self.assertIn("1 red and waiting", out)
        self.assertIn("it waits: the row stands too high", out)
        self.assertIn("take the mark out", self.full({(1, "se", 1): [self.case(name="HomeTests/testA"), green]}, rows)[1])
        self.assertEqual(self.full({(1, "se", 1): [green]}, rows)[0], 1)     # it still has to run
        other = self.case("Failed", name="HomeTests/testA", said=["the app did not come up"])
        self.assertEqual(self.full({(1, "se", 1): [other, green]}, rows)[0], 1)     # the mark excuses its own fault alone

    def test_a_job_that_gave_way_is_named(self):
        gone = {**self.asked()["jobs"][0], "name": "Job 2 / Mac", "conclusion": "cancelled"}
        status, out = self.full({(1, "se", 1): []}, [self.full_row("a", "HomeTests/testA")], jobs=[*self.asked()["jobs"], gone])
        self.assertEqual(status, 1)
        self.assertIn("What stopped it: Job 2: a merge gate took its place", out)

    def test_the_plan_of_the_full_run_holds_every_test_once(self):
        whole = runner.tree.load(ROOT)
        rows = runner.by_place([r for r in runner.tree.rows(whole, "full") if r["kind"] == "screen"])
        cut = runner.plan.jobs(ROOT, rows, runner.tree.short)
        self.assertEqual(cut, runner.plan.jobs(ROOT, rows, runner.tree.short))
        self.assertEqual(sorted(r["id"] for j in cut for s in j for rs in s["lists"].values() for r in rs), sorted(r["id"] for r in rows))
        for job in cut:
            self.assertLessEqual(len(job), runner.plan.SIMULATORS)
            self.assertLess(max(s["seconds"] for s in job), 17 * 60)

    def test_screen_tests_without_a_mac_do_not_pass(self):
        rows = [self.screen_row(), row("p", level="gate")]
        status, out = self.run_level(rows, level="gate")
        self.assertEqual(status, 1)
        self.assertIn("2 did not run", out)
        self.assertEqual(self.run_level(rows, "--kind", "screen", level="gate")[0], 2)

    # what quick must hold
    def test_a_check_that_reports_a_fault_and_ends_well(self):
        for line in ("ERROR: one was wrong", "FAIL one"):
            status, out = self.run_level([row(code=f"print({line!r}); print('done')", must_print="^done")])
            self.assertEqual(status, 1)
            self.assertIn("report a fault, the first: " + line, out)

    # the unit tests
    def unit(self, text=SWIFT, code=0, **more):
        """Runs a unit row with a stand-in for swift that prints `text`."""
        bin, tests = os.path.join(self.root, "bin"), os.path.join(self.root, runner.UNIT_TESTS)
        os.makedirs(bin, exist_ok=True)
        os.makedirs(tests, exist_ok=True)
        with open(os.path.join(tests, "A.swift"), "w") as f:
            f.write("final class ATests: XCTestCase {\n    func testOne() {}\n    func testTwo() async throws {}\n"
                    "\t@MainActor func testThree() {}\n    #if canImport(X)\n    func testApple() {}\n    #endif\n"
                    "    func testHelper(_ x: Int) {}\n}\n")
        with open(os.path.join(bin, "said.txt"), "w") as f:
            f.write(text)
        with open(os.path.join(bin, "swift"), "w") as f:
            f.write(f'#!/bin/sh\ncat "{bin}/said.txt"\nexit {code}\n')
        os.chmod(os.path.join(bin, "swift"), 0o755)
        r = {**row("u", kind="unit", run=["swift", "test"]),
             "allowed_skips": {"ATests/testThree": "Apple alone"}, "not_on_linux": {"ATests/testApple": "Apple"}, **more}
        with mock.patch.dict(os.environ, {"PATH": bin + os.pathsep + os.environ["PATH"]}):
            return self.run_level([r])

    def test_unit_tests_pass_and_name_their_skip(self):
        status, out = self.unit()
        self.assertEqual(status, 0, out)
        self.assertIn("skipped inside: ATests/testThree: Apple alone has it", out)

    def test_a_unit_test_that_is_written_and_never_ran(self):
        status, out = self.unit(not_on_linux={})
        self.assertEqual(status, 1)
        self.assertIn("did not run: ATests/testApple", out)

    def test_a_swift_testing_test_is_not_missed(self):
        tests = os.path.join(self.root, runner.UNIT_TESTS)
        os.makedirs(tests)
        with open(os.path.join(tests, "B.swift"), "w") as f:
            f.write('struct New {\n    @Test("it opens")\n    func opens() {}\n    func helper() {}\n    @Test func shuts() {}\n}\n')
        status, out = self.unit()
        self.assertEqual(status, 1)
        self.assertIn("2 written in AMCore/Tests/AMCoreTests did not run: New/opens, New/shuts", out)

    def test_a_skip_that_is_not_listed(self):
        status, out = self.unit(allowed_skips={})
        self.assertEqual(status, 1)
        self.assertIn("not in allowed_skips: Apple alone has it", out)

    def test_a_failed_unit_test_is_named_with_its_message(self):
        status, out = self.unit(SWIFT.replace("'ATests.testTwo' passed", "'ATests.testTwo' failed") +
                                "/w/A.swift:5: error: ATests.testTwo : XCTAssertTrue failed\n", code=1)
        self.assertEqual(status, 1)
        self.assertIn("ATests/testTwo failed: A.swift:5: XCTAssertTrue failed", out)

    def test_a_failed_unit_test_fails_even_when_swift_ends_well(self):
        self.assertEqual(self.unit(SWIFT.replace("'ATests.testTwo' passed", "'ATests.testTwo' failed"))[0], 1)

    def test_a_crashed_unit_test_is_named(self):
        status, out = self.unit(SWIFT.replace("Test Case 'ATests.testTwo' passed (0.5 seconds)\n", ""), code=1)
        self.assertEqual(status, 1)
        self.assertIn("ATests/testTwo started and gave no result", out)

    def test_a_unit_row_holds_its_own_classes_alone(self):
        status, out = self.unit(classes="Search", not_on_linux={})
        self.assertEqual(status, 0, out)            # ATests/testApple belongs to another row and is not missed here
        status, out = self.unit(classes_not="Search", not_on_linux={})
        self.assertIn("did not run: ATests/testApple", out)
        both = {"classes": "Search", "classes_not": "Deep"}
        self.assertTrue(runner.tree.covers(both, "SearchTests/testX"))
        self.assertFalse(runner.tree.covers(both, "DeepSearchTests/testX"))
        self.assertEqual(runner.swift_filter(both), ["--filter", r"\.\w*(Search)\w*/", "--skip", r"\.\w*(Deep)\w*/"])

    def test_no_swift_fails_unless_it_is_allowed(self):
        r = row("u", kind="unit", run=["swift", "test"])
        with mock.patch.object(runner.shutil, "which", return_value=None):
            status, out = self.run_level([r, row()])
            self.assertEqual(status, 1)
            self.assertIn("no Swift toolchain", out)
            status, out = self.run_level([r, row()], "--allow-missing-toolchain")
            self.assertEqual(status, 0)
            self.assertIn("no Swift toolchain", out)
            self.assertIn("for this part of the level alone", out)


if __name__ == "__main__":
    unittest.main()
