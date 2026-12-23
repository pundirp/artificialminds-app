"""Each rule of check_rules.py, once on a small tree that keeps it and once on a tree that breaks it."""
import json
import os
import tempfile
import unittest

import check_rules

QUICK = """name: Quick
on: push
jobs:
  unit:
    runs-on: ubuntu-24.04
    steps:
      - run: python3 tools/test.py quick --kind unit
      - run: python3 tools/test.py quick --kind check
      - run: python3 tools/test.py quick --kind pages
      - run: python3 tools/test.py quick --combine parts
"""
ROW = {"id": "a", "name": "a", "area": "a", "levels": ["quick"], "devices": [], "kind": "check", "run": ["true"],
       "tests": ["Tests/a/test_a.py"]}


class Rules(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = folder.name
        self.exceptions = []
        self.put(".github/workflows/quick.yml", QUICK)
        self.put("tools/test.py", "")
        self.put("Tests/a/test_a.py", "")
        self.register(ROW)
        self.put(check_rules.OLD_LIST, "OldTests\n")
        self.put("UITests/OldTests.swift", "final class OldTests: XCTestCase {\n    func testOld() {}\n}\n")

    def put(self, path, text):
        full = os.path.join(self.root, path)
        os.makedirs(os.path.dirname(full), exist_ok=True)
        with open(full, "w", encoding="utf-8") as f:
            f.write(text)

    def register(self, *rows, **more):
        self.put("Tests/REGISTER.json", json.dumps({"rows": rows, **more}))

    def breaks(self):
        self.put(check_rules.EXCEPTIONS, json.dumps({"exceptions": self.exceptions}))
        return check_rules.check(self.root)[0]

    def assertBreaks(self, rule, *words):
        found = self.breaks()
        self.assertEqual(len(found), 1, found)
        for w in (rule + " ", *words):
            self.assertIn(w, found[0])

    def test_a_clean_tree_passes(self):
        self.assertEqual(self.breaks(), [])

    # continue-on-error
    LOOSE = "jobs:\n  x:\n    runs-on: ubuntu-24.04\n    steps:\n      - name: Loose step\n        continue-on-error: true\n        run: false\n"

    def test_a_new_continue_on_error(self):
        self.put(".github/workflows/new.yml", self.LOOSE)
        self.assertBreaks("continue-on-error", "new.yml", "Loose step")

    def test_continue_on_error_from_an_expression(self):
        self.put(".github/workflows/new.yml", self.LOOSE.replace("true", "${{ matrix.x }}"))
        self.assertBreaks("continue-on-error")

    def test_a_comment_about_it_is_no_break(self):
        self.put(".github/workflows/new.yml", "# continue-on-error: true\njobs:\n")
        self.assertEqual(self.breaks(), [])

    def test_a_known_one_passes_once_and_not_twice(self):
        self.exceptions = [{"rule": "continue-on-error", "file": ".github/workflows/new.yml", "where": "Loose step",
                            "reason": "old", "date": "2026-12-22"}]
        self.put(".github/workflows/new.yml", self.LOOSE)
        self.assertEqual(self.breaks(), [])
        step = self.LOOSE[self.LOOSE.index("      - name"):]
        self.put(".github/workflows/new.yml", self.LOOSE + step)
        self.assertBreaks("continue-on-error")

    def test_an_exception_needs_a_reason(self):
        self.exceptions = [{"rule": "x", "file": "x", "where": "x", "reason": "", "date": "2026-12-22"}]
        self.assertBreaks("known-exceptions", "reason")

    # the app's screen tests on GitHub's Macs
    def mac(self, runs_on, run):
        self.put(".github/workflows/new.yml", f"jobs:\n  mac:\n    runs-on: {runs_on}\n    steps:\n      - run: {run}\n")

    def test_screen_tests_on_a_hosted_mac(self):
        for label in ("macos-26", "xcode-27", "[macos-latest]", "\n      - xcode-27"):
            with self.subTest(label):
                self.mac(label, "xcodebuild test -only-testing:ArtificialMindsUITests/A")
                self.assertBreaks("screen-tests-on-hosted-mac", "(mac)")

    def test_the_gate_on_a_hosted_mac(self):
        self.mac("xcode-27", "python3 tools/test.py gate")
        self.assertBreaks("screen-tests-on-hosted-mac")

    def test_a_hosted_mac_named_by_the_matrix(self):
        self.put(".github/workflows/new.yml", "jobs:\n  mac:\n    runs-on: ${{ matrix.on }}\n    strategy:\n      matrix:\n"
                 "        on: [xcode-27]\n    steps:\n      - run: |\n          xcrun simctl boot x\n          xcodebuild \\\n            test-without-building\n")
        self.assertBreaks("screen-tests-on-hosted-mac")

    def test_the_owners_mac_and_the_mac_app_are_fine(self):
        self.mac("[self-hosted, pundir-mac]", "xcodebuild test -only-testing:ArtificialMindsUITests/A")
        self.assertEqual(self.breaks(), [])
        self.mac("macos-26", "swift run walk")
        self.assertEqual(self.breaks(), [])

    # quick.yml
    def test_quick_leaves_out_a_kind(self):
        self.put(".github/workflows/quick.yml", QUICK.replace("--kind pages", "--kind unit"))
        self.assertBreaks("quick-runs-every-kind", "pages")

    def test_quick_never_joins_the_summaries(self):
        self.put(".github/workflows/quick.yml", QUICK.replace("--combine", "--list"))
        self.assertBreaks("quick-runs-every-kind", "joins")

    def test_a_workflow_passes_over_missing_swift(self):
        self.put(".github/workflows/quick.yml", QUICK.replace("--kind unit", "--kind unit --allow-missing-toolchain"))
        self.assertBreaks("quick-runs-every-kind", "developer")

    # the register
    def test_a_file_with_no_row(self):
        self.put("Tests/a/test_b.py", "")
        self.assertBreaks("register", "test_b.py", "no row")

    def test_a_check_tool_with_no_row(self):
        self.put("tools/check-new.py", "")
        self.assertBreaks("register", "check-new.py", "no row")

    def test_a_helper_needs_a_reason(self):
        self.put("Tests/a/lib.py", "")
        self.register(ROW, helpers={"Tests/a/lib.py": "used by test_a.py"})
        self.assertEqual(self.breaks(), [])
        self.register(ROW, helpers={"Tests/a/lib.py": ""})
        self.assertBreaks("register", "no reason")

    def test_a_row_with_no_test(self):
        self.register(ROW, {**ROW, "id": "b", "tests": ["Tests/a/gone.py"]})
        self.assertBreaks("register", "(b)", "not in the tree")

    def test_a_test_with_two_rows(self):
        self.register(ROW, {**ROW, "id": "b"})
        self.assertBreaks("register", "(b)", "already belongs")

    def test_new_screen_tests_and_their_rows(self):
        self.put("UITests/Behaviours/Home.swift", "final class HomeTests: Base {\n    func testOpens() throws {}\n}\n"
                 "class Base: XCTestCase {}\n")
        self.assertBreaks("register", "HomeTests/testOpens", "no row")
        self.register(ROW, {**ROW, "id": "b", "tests": ["HomeTests/testOpens"]})
        self.assertEqual(self.breaks(), [])
        self.register(ROW, {**ROW, "id": "b", "tests": ["HomeTests/testOpens", "HomeTests/testGone"]})
        self.assertBreaks("register", "HomeTests/testGone", "not in the tree")

    def test_unit_classes_are_in_one_row_each(self):
        self.put("AMCore/Tests/AMCoreTests/A.swift", "final class SearchTests: XCTestCase {}\nfinal class HomeTests: XCTestCase {}\n")
        unit = {**ROW, "id": "search", "kind": "unit", "tests": ["AMCore/Tests/AMCoreTests"], "classes": "Search"}
        self.register(ROW, unit)
        self.assertBreaks("unit-rows", "HomeTests", "in 0 unit rows")
        self.register(ROW, unit, {**unit, "id": "rest", "classes": "Home|Sea"})
        self.assertBreaks("unit-rows", "SearchTests", "search, rest")
        rest = {k: v for k, v in unit.items() if k != "classes"}
        self.register(ROW, unit, {**rest, "id": "rest", "classes_not": "Search"})
        self.assertEqual(self.breaks(), [])

    # the old screen tests
    def test_a_new_old_style_class(self):
        self.put("UITests/More/NewTests.swift", "final class NewTests: OldTests {\n    func testX() {}\n}\n")
        self.assertBreaks("old-screen-tests", "NewTests")

    # skips
    def test_skips_without_a_reason(self):
        for call in ('XCTSkip()', 'XCTSkip("")', 'XCTSkipIf(isPad(1, "a, b"))', 'XCTSkipUnless(x, " ")'):
            with self.subTest(call):
                self.put("Tests/a/A.swift", f"throw {call}\n")
                self.register(ROW, helpers={"Tests/a/A.swift": "made up"})
                self.assertBreaks("skip-reason", "line 1")

    def test_skips_with_a_reason(self):
        self.put("Tests/a/A.swift", 'throw XCTSkip("no pencil")\ntry XCTSkipIf(isPad(1, 2), "the iPad has none")\n')
        self.register(ROW, helpers={"Tests/a/A.swift": "made up"})
        self.assertEqual(self.breaks(), [])

    # what stands in the files
    def test_a_long_dash(self):
        for path in ("Tests/a/test_a.py", "tools/test.py", ".github/workflows/new.yml"):
            with self.subTest(path):
                self.put(path, "a \u2014 b\n")
                self.assertBreaks("long-dash", path)
                self.put(path, "")

    def test_a_home_folder(self):
        for text in ("/" + "Users/someone", "/" + "home/someone"):
            with self.subTest(text):
                self.put("Tests/a/test_a.py", f"x = '{text}'\n")
                self.assertBreaks("home-folder", "line 1")
        self.put("Tests/a/test_a.py", "x = '/home/runner/work'\n")
        self.assertEqual(self.breaks(), [])


if __name__ == "__main__":
    unittest.main()
