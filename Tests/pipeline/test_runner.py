"""The runner of tools/test.py: a failure, a skip, a check that did not run and a slow level all end in a failure."""
import contextlib
import importlib.util
import io
import json
import os
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
spec = importlib.util.spec_from_file_location("runner", os.path.join(ROOT, "tools", "test.py"))
runner = importlib.util.module_from_spec(spec)
spec.loader.exec_module(runner)

LEVELS = {"quick": {"budget_seconds": 300}, "gate": {}, "full": {}}
SWIFT = """[1/3] Testing AMCoreTests.ATests/testOne
[2/3] Testing AMCoreTests.ATests/testTwo
[3/3] Testing AMCoreTests.ATests/testThree
Test Case 'ATests.testOne' passed (0.25 seconds)
Test Case 'ATests.testTwo' passed (0.5 seconds)
/w/A.swift:9: ATests.testThree : Test skipped: Apple alone has it
Test Case 'ATests.testThree' skipped (0.0 seconds)
"""


def row(id="a", code="print('done')", **more):
    return {"id": id, "name": id, "area": "x", "levels": ["quick"], "devices": [], "kind": "check",
            "run": ["python3", "-c", code], "tests": ["x"], **more}


class Runner(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = folder.name
        clean = {k: v for k, v in os.environ.items() if k not in ("GITHUB_STEP_SUMMARY", "AM_JOB_STARTED")}
        patch = mock.patch.dict(os.environ, clean, clear=True)
        patch.start()
        self.addCleanup(patch.stop)

    def run_level(self, rows, *args, levels=LEVELS):
        os.makedirs(os.path.join(self.root, "Tests"), exist_ok=True)
        with open(os.path.join(self.root, "Tests", "REGISTER.json"), "w") as f:
            json.dump({"levels": levels, "rows": rows}, f)
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            status = runner.main(["quick", *args], root=self.root)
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

    def test_a_level_over_its_budget_fails(self):
        levels = {**LEVELS, "quick": {"budget_seconds": 0.001}}
        status, out = self.run_level([row()], levels=levels)
        self.assertEqual(status, 1)
        self.assertIn("Over budget: yes", out)

    def test_a_level_or_a_kind_with_no_rows_stops(self):
        self.assertEqual(self.run_level([])[0], 2)
        for kind in ("unit", "pages"):
            self.assertEqual(self.run_level([row()], "--kind", kind)[0], 2)

    def test_known_faults_are_printed_when_the_check_passes(self):
        status, out = self.run_level([row(code="print('KNOWN about: a drawing is too wide')")])
        self.assertEqual(status, 0)
        self.assertIn("1 known fault(s)", out)
        self.assertIn("known: about: a drawing is too wide", out)

    def test_a_faulty_register_stops(self):
        for wrong in ({"levels": []}, {"levels": ["quik"]}, {"kind": "other"}, {"run": []}, {"id": "Bad Id"}):
            with self.subTest(wrong):
                status, out = self.run_level([{**row(), **wrong}])
                self.assertEqual(status, 2)
        no_area = row()
        del no_area["area"]
        self.assertIn("a: no area", self.run_level([no_area])[1])
        self.assertIn("used twice", self.run_level([row(), row()])[1])

    # joining the jobs
    def join(self, rows, parts):
        folder = os.path.join(self.root, "parts")
        for i, part in enumerate(parts):
            os.makedirs(os.path.join(folder, str(i)))
            with open(os.path.join(folder, str(i), f"quick-{i}.json"), "w") as f:
                json.dump({"started_at": 1000, "ended_at": 1010, "results": part}, f)
        os.makedirs(folder, exist_ok=True)
        with mock.patch.object(runner.time, "time", return_value=1020):
            return self.run_level(rows, "--combine", folder)

    @staticmethod
    def result(id, status="passed"):
        return {"id": id, "name": id, "kind": "check", "status": status, "seconds": 1, "why": []}

    def test_joined_jobs_pass(self):
        status, out = self.join([row("a"), row("b")], [[self.result("a")], [self.result("b")]])
        self.assertEqual(status, 0, out)
        self.assertIn("Time 20 s", out)

    def test_a_job_that_left_nothing_shows_as_not_run(self):
        status, out = self.join([row("a"), row("b")], [[self.result("a")]])
        self.assertEqual(status, 1)
        self.assertIn("1 did not run", out)
        self.assertIn("b: missing", out)

    def test_no_job_left_a_summary(self):
        self.assertEqual(self.join([row("a")], [])[0], 1)

    def test_a_failed_job_fails_the_join(self):
        self.assertEqual(self.join([row("a")], [[self.result("a", "failed")]])[0], 1)

    # the unit tests
    def unit(self, text=SWIFT, code=0, **more):
        """Runs a unit row with a stand-in for swift that prints `text`."""
        bin, tests = os.path.join(self.root, "bin"), os.path.join(self.root, runner.UNIT_TESTS)
        os.makedirs(bin, exist_ok=True)
        os.makedirs(tests, exist_ok=True)
        with open(os.path.join(tests, "A.swift"), "w") as f:
            f.write("final class ATests: XCTestCase {\n    func testOne() {}\n    func testTwo() async throws {}\n"
                    "    @MainActor func testThree() {}\n    #if canImport(X)\n    func testApple() {}\n    #endif\n"
                    "    func testHelper(_ x: Int) {}\n}\n")
        with open(os.path.join(bin, "said.txt"), "w") as f:
            f.write(text)
        with open(os.path.join(bin, "swift"), "w") as f:
            f.write(f'#!/bin/sh\ncat "{bin}/said.txt"\nexit {code}\n')
        os.chmod(os.path.join(bin, "swift"), 0o755)
        r = {**row("u", kind="unit", run=["swift", "test"]), "expect_tests": 3,
             "allowed_skips": {"ATests/testThree": "Apple alone"}, "not_on_linux": {"ATests/testApple": "Apple"}, **more}
        with mock.patch.dict(os.environ, {"PATH": bin + os.pathsep + os.environ["PATH"]}):
            return self.run_level([r])

    def test_unit_tests_pass_and_name_their_skip(self):
        status, out = self.unit()
        self.assertEqual(status, 0, out)
        self.assertIn("skipped inside: ATests/testThree: Apple alone has it", out)

    def test_fewer_unit_tests_than_expected(self):
        status, out = self.unit(expect_tests=4)
        self.assertEqual(status, 1)
        self.assertIn("3 unit tests ran, skips counted, and the register expects 4", out)

    def test_more_unit_tests_than_expected_is_a_note(self):
        status, out = self.unit(expect_tests=2)
        self.assertEqual(status, 0)
        self.assertIn("raise expect_tests", out)

    def test_a_unit_test_that_is_written_and_never_ran(self):
        status, out = self.unit(not_on_linux={})
        self.assertEqual(status, 1)
        self.assertIn("did not run: ATests/testApple", out)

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
        status, out = self.unit(classes="Search", expect_tests=3, not_on_linux={})
        self.assertEqual(status, 0, out)            # ATests/testApple belongs to another row and is not missed here
        status, out = self.unit(classes_not="Search", not_on_linux={})
        self.assertIn("did not run: ATests/testApple", out)
        both = {"classes": "Search", "classes_not": "Deep"}
        self.assertTrue(runner.covers(both, "SearchTests/testX"))
        self.assertFalse(runner.covers(both, "DeepSearchTests/testX"))
        self.assertEqual(runner.swift_filter(both), ["--filter", r"\.\w*(Search)\w*/", "--skip", r"\.\w*(Deep)\w*/"])

    def test_no_swift_fails_unless_it_is_allowed(self):
        r = row("u", kind="unit", run=["swift", "test"], expect_tests=3)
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
