"""Each rule of check_rules.py, once on a small tree that keeps it and once on a tree that breaks it."""
import os, sys; sys.path.sort(key=lambda p: os.path.realpath(p) in (os.path.dirname(os.path.realpath(__file__)), os.getcwd()))   # Python's own modules first
import importlib.util
import json
import re
import subprocess
import tempfile
import unittest

import check_rules

QUICK = """name: Quick
on:
  push:
    branches: ['**']
  workflow_dispatch:
jobs:
  unit:
    runs-on: ubuntu-24.04
    steps:
      - run: echo "AM_JOB_STARTED=$(date +%s)" >> "$GITHUB_ENV"
      - run: python3 tools/test.py quick --kind unit
      - run: python3 tools/test.py quick --kind check
      - run: python3 tools/test.py quick --kind pages
  last:
    name: Quick check
    needs: [unit]
    if: ${{ !cancelled() }}
    runs-on: ubuntu-24.04
    steps:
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
        self.pinned = False
        self.put(".github/workflows/quick.yml", QUICK)
        self.put("tools/test.py", "")
        self.put("Tests/a/test_a.py", "")
        self.register(ROW)
        self.require(a=1)
        self.pinned = False
        self.put(check_rules.OLD_LIST, "OldTests\n")
        self.put("UITests/OldTests.swift", "final class OldTests: XCTestCase {\n    func testOld() {}\n}\n")

    def put(self, path, text):
        full = os.path.join(self.root, path)
        os.makedirs(os.path.dirname(full), exist_ok=True)
        with open(full, "w", encoding="utf-8") as f:
            f.write(text)

    def register(self, *rows, **more):
        self.put("Tests/REGISTER.json", json.dumps({"rows": rows, "levels": {"quick": {"budget_seconds": 300}}, **more}))
        if len(rows) > 1 and not self.pinned:                      # tests of other rules: the list follows the register
            self.require(**{r["id"]: 1 for r in rows})
            self.pinned = False

    def require(self, **rows):
        self.pinned = True
        self.put("Tests/pipeline/required-quick.json", json.dumps({"budget_seconds": 300, "rows": rows}))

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
                            "line": "continue-on-error: true", "reason": "old", "date": "2026-12-22"}]
        self.put(".github/workflows/new.yml", self.LOOSE)
        self.assertEqual(self.breaks(), [])
        step = self.LOOSE[self.LOOSE.index("      - name"):]
        self.put(".github/workflows/new.yml", self.LOOSE + step)
        self.assertBreaks("continue-on-error")

    def test_an_exception_needs_a_reason(self):
        self.exceptions = [{"rule": "x", "file": "x", "where": "x", "reason": "", "date": "2026-12-22"}]
        self.assertBreaks("known-exceptions", "reason")

    def test_a_known_one_that_grows_is_new(self):
        step = self.LOOSE.replace("true", "${{ matrix.device == 'duo' }}")
        self.exceptions = [{"rule": "continue-on-error", "file": ".github/workflows/new.yml", "where": "Loose step",
                            "line": "continue-on-error: ${{ matrix.device == 'duo' }}", "reason": "old", "date": "2026-12-22"}]
        self.put(".github/workflows/new.yml", step)
        self.assertEqual(self.breaks(), [])
        self.put(".github/workflows/new.yml", self.LOOSE)
        self.assertBreaks("continue-on-error", "[continue-on-error: true]")
        self.put(".github/workflows/new.yml", step.replace("Loose step", "Another step"))
        self.assertBreaks("continue-on-error", "Another step")

    # GitHub's Macs
    def mac(self, runs_on, run="swift build"):
        self.put(".github/workflows/new.yml", f"jobs:\n  mac:\n    runs-on: {runs_on}\n    steps:\n      - run: {run}\n")

    def test_a_hosted_mac_whatever_it_runs(self):
        for label in ("macos-26", "macOS-Latest", "xcode-27", "[macos-latest]", "\n      - xcode-27", '"macos-26-xlarge"'):
            for run in ("xcodebuild test", "sh tools/some-script.sh"):
                with self.subTest(label + run):
                    self.mac(label, run)
                    self.assertBreaks("hosted-mac", "(mac)")

    def test_a_hosted_mac_in_a_file_with_deeper_steps(self):
        self.put(".github/workflows/new.yml", "jobs:\n    mac:\n        runs-on: macos-26\n        steps:\n            - run: x\n")
        self.assertBreaks("hosted-mac", "(mac)")

    def test_a_hosted_mac_named_by_the_matrix(self):
        self.put(".github/workflows/new.yml", "jobs:\n  mac:\n    runs-on: ${{ matrix.on }}\n    strategy:\n      matrix:\n"
                 "        on: [xcode-27]\n    steps:\n      - run: x\n")
        self.assertBreaks("hosted-mac")

    def test_a_machine_that_cannot_be_read(self):
        for on in ("${{ inputs.machine }}", "${{ fromJSON(needs.plan.outputs.on) }}"):
            with self.subTest(on):
                self.mac(on)
                self.assertBreaks("hosted-mac", "cannot be read")
        self.put(".github/workflows/new.yml", "jobs:\n  x:\n    runs-on: ${{ matrix.on }}\n    strategy:\n"
                 "      matrix: ${{ fromJSON(needs.plan.outputs.m) }}\n    steps:\n      - run: x\n")
        self.assertBreaks("hosted-mac", "cannot be read")

    def test_quick_itself_on_a_hosted_mac(self):
        self.put(".github/workflows/quick.yml", QUICK.replace("ubuntu-24.04", "macos-26", 1))
        self.assertBreaks("hosted-mac", "(unit)")

    def test_a_machine_of_ones_own_is_fine_and_a_hosted_one_can_be_allowed(self):
        self.mac("[self-hosted, example-mac]\n    timeout-minutes: 20", "|\n          exec 2> /dev/null\n          {\n            xcodebuild test\n          } | python3 -u Tests/gate/scrub.py")
        self.assertEqual(self.breaks(), [])
        self.mac("macos-26")
        self.exceptions = [{"rule": "hosted-mac", "file": ".github/workflows/new.yml", "where": "mac",
                            "line": "runs-on: macos-26", "reason": "the Mac app", "date": "2026-12-23"}]
        self.assertEqual(self.breaks(), [])

    # quick.yml
    def quick(self, old, new):
        self.assertIn(old, QUICK)
        self.put(".github/workflows/quick.yml", QUICK.replace(old, new))

    def test_quick_leaves_out_a_kind(self):
        self.quick("--kind pages", "--kind unit")
        self.assertBreaks("quick-workflow", "pages")

    def test_quick_never_joins_the_summaries(self):
        self.quick("--combine", "--list")
        self.assertIn("joins", " ".join(self.breaks()))

    def test_quick_leaves_out_a_push(self):
        self.quick("['**']", "['main']")
        self.assertBreaks("quick-workflow", "every push")
        self.quick("    branches: ['**']\n", "    branches: ['**']\n    paths: ['App/**']\n")
        self.assertBreaks("quick-workflow", "no filter")
        self.quick("  workflow_dispatch:\n", "  workflow_dispatch:\n  pull_request:\n")
        self.assertBreaks("quick-workflow", "pull_request")

    def test_the_name_that_main_asks_for(self):
        self.quick("name: Quick check", "name: Quick")
        self.assertBreaks("quick-workflow", "called Quick check")

    def test_quicks_last_job_is_silent(self):
        for new in ("if: false", "if: ${{ success() }}"):
            self.quick("if: ${{ !cancelled() }}", new)
            self.assertIn("the last job must have", " ".join(self.breaks()))
        self.quick("needs: [unit]", "needs: []")
        self.assertBreaks("quick-workflow", "does not wait for the job unit")

    def test_quick_may_leave_out_a_step(self):
        self.quick("      - run: python3 tools/test.py quick --kind check\n",
                   "      - run: python3 tools/test.py quick --kind check\n        if: ${{ github.actor == 'x' }}\n")
        self.assertBreaks("quick-workflow", "left out")

    def test_a_workflow_swallows_a_failure(self):
        for after in (" || true", "; true", " | tee x", " && echo"):
            with self.subTest(after):
                self.quick("--combine parts", "--combine parts" + after)
                self.assertBreaks("plain-runs")

    def test_a_workflow_passes_over_missing_swift(self):
        self.quick("--kind unit", "--kind unit --allow-missing-toolchain")
        self.assertBreaks("plain-runs", "developer")

    # what quick must hold
    def test_a_quick_row_that_leaves(self):
        other = {**ROW, "id": "b", "tests": ["Tests/a/test_b.py"]}
        self.put("Tests/a/test_b.py", "")
        self.require(a=1, b=1)
        self.register(ROW, other)
        self.assertEqual(self.breaks(), [])
        self.register(ROW, {**other, "levels": ["full"]})
        self.assertBreaks("required-rows", "b: the quick check must hold")
        self.put("Tests/a/test_b.py", "")
        self.register(ROW, helpers={"Tests/a/test_b.py": "x"})
        self.assertBreaks("required-rows", "b: the quick check must hold")

    def test_a_quick_row_that_shrinks_and_one_that_is_not_listed(self):
        self.require(a=158)
        self.assertBreaks("required-rows", "at least 158")
        self.require(c=1)
        self.assertEqual(len(self.breaks()), 2)

    def test_a_budget_that_grows(self):
        self.put("Tests/REGISTER.json", json.dumps({"rows": [ROW], "levels": {"quick": {"budget_seconds": 3000}}}))
        self.assertBreaks("required-rows", "300 seconds")

    def test_a_test_that_calls_an_outside_host(self):
        for line in ("x = urllib." + "request", "await fet" + "ch('https://example.org')", "cu" + "rl https://example.org"):
            with self.subTest(line):
                self.put("Tests/a/test_a.py", line + "\n")
                self.assertBreaks("no-network", "line 1")

    # the register
    def test_a_file_with_no_row(self):
        self.put("Tests/a/test_b.py", "")
        self.assertBreaks("register", "test_b.py", "no row")

    def test_a_check_tool_with_no_row(self):
        for path in ("tools/check-new.py", "tools/test_new.py", "Testing/new/check.py"):
            with self.subTest(path):
                self.put(path, "")
                self.assertBreaks("register", path, "no row")
                os.remove(os.path.join(self.root, path))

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
        self.put("UITests/Behaviours/Home.swift", 'final class HomeTests: FingerCase {\n    func testOpens() throws { launch(); appears(x, "x") }\n}\n')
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

    def test_a_unit_test_that_needs_apples_systems(self):
        self.put("AMCore/Tests/AMCoreTests/A.swift", "final class PictureTests: XCTestCase {\n    func testDecodes() async throws {}\n}\n")
        unit = {**ROW, "id": "u", "kind": "unit", "tests": ["AMCore/Tests/AMCoreTests"]}
        self.register(ROW, unit, {**ROW, "id": "b", "kind": "screen", "devices": ["iPhone SE"], "bundle": "AMCoreTests", "tests": ["PictureTests/testDecodes"]})
        self.assertEqual(self.breaks(), [])
        self.register(ROW, unit, {**ROW, "id": "b", "kind": "screen", "devices": ["iPhone SE"], "bundle": "AMCoreTests", "tests": ["PictureTests/testGone"]})
        self.assertBreaks("register", "PictureTests/testGone", "not in the tree")

    # the old screen tests
    def test_a_new_old_style_class(self):
        self.put("UITests/More/NewTests.swift", "final class NewTests: OldTests {\n    func testX() {}\n}\n")
        self.assertBreaks("old-screen-tests", "NewTests")
        self.put("UITests/More/NewTests.swift", "@available(iOS 17, *) @MainActor final class NewTests: XCTestCase {}\n")
        self.assertBreaks("old-screen-tests", "NewTests")

    # the gate
    GATE = """name: Gate
on:
  push:
    branches: [main, 'ready/**']
jobs:
  tree:
    runs-on: ubuntu-24.04
    steps:
      - run: python3 Tests/gate/join_main.py --plan x
  mac:
    runs-on: [self-hosted, example-mac]
    timeout-minutes: 29
    steps:
      - name: Get the commit
        run: |
          exec 2> /dev/null
          echo "T0=$(date +%s)" >> "$GITHUB_ENV"
          git fetch -q x > /dev/null || { echo "it cannot be fetched"; exit 1; }
          python3 Tests/gate/join_main.py --join x > /dev/null
      - name: Tests
        run: |
          exec 2> /dev/null
          {
            python3 tools/test.py gate --screen-lists lists
            python3 tools/test.py gate --kind build
          } | python3 -u Tests/gate/scrub.py
  sizes:
    runs-on: ubuntu-24.04
    steps:
      - run: python3 Tests/gate/join_main.py --join x
      - run: echo "AM_JOB_STARTED=$(date +%s)" >> "$GITHUB_ENV"
      - run: python3 tools/test.py gate --kind pages
  leaks:
    needs: [mac, sizes]
    if: ${{ always() }}
    runs-on: ubuntu-24.04
    steps:
      - run: python3 Tests/pipeline/scan_log.py --run 1
  gate:
    name: Merge gate
    needs: [tree, mac, sizes, leaks]
    if: ${{ !cancelled() }}
    runs-on: ubuntu-24.04
    steps:
      - run: python3 Tests/gate/ask_github.py parts
      - run: python3 tools/test.py gate --combine parts
"""
    TESTS = "xcodebuild -retry-tests-on-failure -test-iterations 2 \\\n"

    def gate(self, old="", new=""):
        self.assertIn(old, self.GATE)
        self.put(".github/workflows/gate.yml", self.GATE.replace(old, new) if old else self.GATE)
        self.put(check_rules.RUN_TESTS, self.TESTS)
        self.helpers = {check_rules.RUN_TESTS: "runs the tests"}
        if '"helpers"' not in check_rules.read(self.root, "Tests/REGISTER.json"):
            reg = json.loads(check_rules.read(self.root, "Tests/REGISTER.json"))
            self.put("Tests/REGISTER.json", json.dumps({**reg, "helpers": self.helpers}))

    def test_the_gates_workflow(self):
        self.gate()
        self.assertEqual(self.breaks(), [])
        self.gate("needs: [tree, mac, sizes, leaks]", "needs: [tree, sizes, leaks]")
        self.assertBreaks("gate-workflow", "does not wait for the job mac")
        self.gate("gate --kind pages", "gate --list")
        self.assertBreaks("gate-workflow", "page checks")
        for old, new, words in (("scan_log.py --run", "nothing.py", "run's logs and files"),
                                ("ask_github.py", "nothing.py", "what stopped the run"),
                                ("gate --kind build", "gate --list", "build that Apple would get"),
                                ("join_main.py --plan", "nothing.py", "joins the newest main"),
                                ("[main, 'ready/**']", "['ready/**']", "every push to main"), ("[main, 'ready/**']", "[main]", "to ready/**"),
                                ("name: Merge gate", "name: The gate", "called Merge gate"),
                                ("if: ${{ always() }}", "if: ${{ success() }}", "a cancelled run is searched too"),
                                ("      - run: python3 Tests/gate/join_main.py --join x\n", "", "another tree")):
            with self.subTest(words):
                self.gate(old, new)
                self.assertBreaks("gate-workflow", words)

    def test_a_slow_test_cannot_hide_before_the_clock(self):
        clock = '      - run: echo "AM_JOB_STARTED=$(date +%s)" >> "$GITHUB_ENV"\n'
        bring = "      - name: Playwright\n        run: python3 Tests/pages/install.py\n"
        limit = "        timeout-minutes: 3\n"
        for before, words in (("      - run: python3 Tests/a/slow.py\n", "its time would not count"),
                              (bring.replace("install.py", "install.py && node slow.js") + limit, "its time would not count: Playwright"),
                              ("      - uses: someone/slow@v1\n", "no known install step: someone/slow@v1"),
                              (bring, "an install step has a limit of its own")):
            with self.subTest(words):
                self.put(".github/workflows/quick.yml", QUICK.replace(clock, before + clock))
                self.assertBreaks("quick-workflow", "(unit)", words)
        self.put(".github/workflows/quick.yml", QUICK.replace(clock, bring + limit + clock))
        self.assertEqual(self.breaks(), [])
        self.put(".github/workflows/quick.yml", QUICK.replace(clock, ""))
        self.assertBreaks("quick-workflow", "(unit)", "no clock starts before its tests")
        self.put(".github/workflows/quick.yml", QUICK)
        self.gate(clock, "      - run: node slow.js\n" + clock)
        self.assertBreaks("gate-workflow", "(sizes)", "its time would not count")

    def test_no_package_runs_a_script_when_it_is_installed(self):
        for path, text, words in (
                ("Tests/pages/package.json", '{"scripts": {"postinstall": "node slow.js"}}', "(postinstall)"),
                ("Tests/pages/package.json", '{"scripts": {"pretest": "node slow.js"}}', "(pretest)"),
                ("Tests/pages/package.json", "{", "it cannot be read"),
                (".github/workflows/site.yml", "jobs:\n  a:\n    steps:\n      - run: npm ci --no-audit\n", "add --ignore-scripts"),
                ("tools/bring.sh", "npm install playwright\n", "add --ignore-scripts"),
                ("tools/bring.py", 'call(["npm", "ci", "--no-audit"])\n', "add --ignore-scripts"),
                ("tools/bring.js", "exec('npm rebuild')\n", "add --ignore-scripts")):
            with self.subTest(words + path):
                self.put(path, text)
                self.assertBreaks("install-scripts", path, words)
                os.remove(os.path.join(self.root, path))
        self.put("Tests/pages/package.json", '{"dependencies": {"playwright": "1.63.0"}}')
        self.put("tools/bring.py", 'call(["npm", "ci", "--ignore-scripts"])\n')
        self.assertEqual(self.breaks(), [])

    def test_the_install_runs_no_test(self):
        for text in ("run([\"node\", \"run.mjs\"])\n", "run([\"python3\", \"tools/test.py\", \"quick\"])\n", check_rules.FIRST_LINE + "\nimport layout\n"):
            with self.subTest(text):
                self.put("Tests/pages/install.py", text)
                self.register(ROW, helpers={"Tests/pages/install.py": "brings WebKit"})
                self.assertBreaks("install-scripts", "Tests/pages/install.py", "its time would not count")

    def test_the_tries_of_the_gate_are_two(self):
        self.gate()
        for text, words in ((self.TESTS.replace("2", "10"), "here it says 10"), (self.TESTS.replace("-test-iterations 2", ""), "nothing"),
                            (self.TESTS + self.TESTS, "2 and 2"), (self.TESTS + "xcrun simctl boot x\n", "started again")):
            with self.subTest(words):
                self.put(check_rules.RUN_TESTS, text)
                self.assertBreaks("gate-workflow", check_rules.RUN_TESTS, words)

    def test_a_gate_row_and_no_gate(self):
        self.put("Tests/a/test_b.py", "")
        self.put("Tests/pipeline/required-gate.json", json.dumps({"budget_seconds": 1200, "rows": {"b": 1}}))
        both = ROW, {**ROW, "id": "b", "levels": ["gate"], "tests": ["Tests/a/test_b.py"]}
        levels = {"quick": {"budget_seconds": 300}, "gate": {"budget_seconds": 1200}}
        self.require(a=1)
        self.register(*both, levels=levels)
        self.assertBreaks("gate-workflow", "no workflow runs them")
        self.gate()
        self.assertEqual(self.breaks(), [])
        self.put("Tests/pipeline/required-gate.json", json.dumps({"budget_seconds": 1200, "rows": {"b": 1, "c": 1}}))
        self.assertBreaks("required-rows", "c: the gate must hold this row")
        self.put("Tests/pipeline/required-gate.json", json.dumps({"budget_seconds": 1200, "rows": {"b": 2}}))
        self.assertBreaks("required-rows", "at least 2")

    def test_the_rules_of_the_owners_mac(self):
        for old, new, words in (
                ("  push:\n", "  pull_request:\n  push:\n", "stranger"),
                ("      - name: Tests\n", "      - uses: actions/checkout@v7\n      - name: Tests\n", "fetch quietly"),
                ("timeout-minutes: 29", "timeout-minutes: 60", "30 minutes"),
                ("          exec 2> /dev/null\n          {\n", "          {\n", "exec 2>"),
                ("lists\n", "lists\n            xcrun simctl shutdown all\n", "not its own"),
                ("lists\n", "lists\n            sudo true\n", "nothing is installed"),
                ("lists\n", "lists\n            hostname\n", "prints a name"),
                (" | python3 -u Tests/gate/scrub.py\n", "\n", "goes through the filter: put it all"),
                (" | python3 -u Tests/gate/scrub.py\n", " | python3 -u Tests/gate/scrub.py\n          cat build.log\n", "goes through the filter"),
                ("  sizes:\n", "      - name: More\n        run: |\n          exec 2> /dev/null\n          echo \"$PWD\"\n  sizes:\n", "[More]"),
                ('echo "it cannot be fetched"', 'echo "$PWD"', "[Get the commit]"),
                ("          git fetch -q x", "          cat .git/config\n          git fetch -q x", "[Get the commit]"),
                ("--join x > /dev/null\n", "--join x\n", "[Get the commit]")):
            with self.subTest(words):
                self.gate(old, new)
                self.assertBreaks("owners-mac", "(mac)", words)

    # the finger library
    def screen_test(self, body, more=""):
        self.put("UITests/Behaviours/Base.swift", "final class BaseTests: FingerCase {\n    func testIt() {\n" + body + "\n    }\n" + more + "}\n")
        self.register(ROW, {**ROW, "id": "b", "tests": ["BaseTests/testIt"]})

    GOOD = '        launch()\n        tap(row, "x")\n        appears(row, "x")\n'

    # The 26 snippets with which an independent check tried to get past this rule on 23 December 2026: 22 did.
    SNIPPETS = (
        'app.buttons["x"].tap()',   # control raw tap
        'app.buttons.element(boundBy: 0).exists',   # control boundBy
        'app.buttons["x"]\n.tap\n()',   # tap split over lines
        'app.buttons["x"].tap ()',   # tap with space
        'let go = app.buttons["x"].tap\ngo()',   # method reference
        '[app.buttons["x"]].forEach { $0.tap () }',   # optional chain tap
        'let p = app.buttons["x"].press(forDuration:)\np(0.01)',   # press by reference
        'app.coordinate (withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap ()',   # coordinate no paren space
        'let p = CGPoint(x: 100, y: 200)\ntap (at: p)',   # tap at expression
        'drag(-300, from: CGPoint(x: 100, y: 500))',   # drag from fixed point (library)
        'swipe(toNext: true, across: CGRect(x: 0, y: 100, width: 300, height: 200))',   # swipe library on fixed rect
        'for _ in stride(from: 0, to: 9, by: 1) { flick() }',   # loop stride
        'repeatElement((), count: 9).forEach { flick() }',   # loop repeatElement
        'var n = 0\nwhile n < 9 { flick(); n += 1 }',   # loop while counter
        'let n = 9\nfor _ in 0..<n { flick() }',   # loop range with names
        'tap(app.buttons.allElementsBoundByAccessibilityElement[3], "x")',   # by position allElements first
        'tap(app.buttons.element(boundBy:0), "x")',   # element at index typed
        'tap(app.buttons.firstMatch, "x")',   # firstMatch unnamed
        'XCUIApplication.init().launch ()',   # XCUIApplication.init
        'XCUIApplication(bundleIdentifier: "org.x").activate()',   # app bundle launch
        'guard app.exists else { return }',   # swallow: try? skip
        'app.terminate(); app.activate()',   # online via other start
        'app.open(URL(string: "https://example.org/")!)',   # url open
        'app.textFields["x"].typeText ("hello")',   # typeText split
        'let u = "https: //"; app.buttons["x"].tap()',   # comment trick
        'XCTAssertTrue(true)',   # hollow test
        # and more like them
        'app.swipeUp(velocity: .slow)',
        'rows.allElementsBoundByIndex[0]',
        'tap(at: place)',
        'XCTExpectFailure("x")',
        'XCUIDevice.shared.press(.home)',
        '(0..<9).forEach { _ in drag(-1) }',
        'app.buttons[3].exists',
        'app.descendants(matching: .button)[2].exists',
        'repeat { drag(-1) } while n < 9',
        'for _ in (1...5) { drag(-1) }',
        'for _ in Array(0..<5) { drag(-1) }',
        'app.perform(NSSelectorFromString("tap"))',
        'app.launchArguments = []',
        'continueAfterFailure = true',
        'row /* here */ .tap()',
        'drag(-9, from: CGPoint(x: f.midX, y: 500))',
        'if !isPad { return }',
    )

    def test_a_screen_test_that_leaves_the_finger_library(self):
        for code in self.SNIPPETS:
            with self.subTest(code):
                self.screen_test(self.GOOD + code)
                self.assertTrue(any(b.startswith("finger-library UITests/Behaviours/Base.swift (line ") for b in self.breaks()), self.breaks())
        self.put("UITests/Behaviours/Base.swift", "class Base: XCTestCase {}\n")
        self.assertIn("built on FingerCase", " ".join(self.breaks()))

    def test_a_screen_test_that_keeps_to_the_finger_library(self):
        self.screen_test(self.GOOD + '''        // app.tap() in words
        let words = "app.tap() and for _ in 0..<9, rows[3], \\(row.label) by XCUIApplication()"
        let closed = (1...12).filter { $0 > 1 }, middle = CGPoint(x: f.midX, y: f.midY)
        for name in names {}
        while Date() < stop {}
        for (rest, down) in [(0.1, true), (0.4, true)] {}
        guard let mark = whereTheReaderStands() else { return }
        guard bringFirst("x", "x") != nil else { return }
        let keys = app.keyboards.firstMatch, browser = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
        app.activate()''')
        self.assertEqual(self.breaks(), [])

    def test_a_screen_test_that_proves_nothing(self):
        self.screen_test("        launch()\n        // appears(row)")
        self.assertBreaks("finger-library", "testIt", "it checks nothing")
        self.screen_test('        appears(row, "x")')
        self.assertBreaks("finger-library", "testIt", "start the app with launch()")
        self.screen_test('        app.activate()\n        launch()\n        appears(row, "x")')
        self.assertBreaks("finger-library", "testIt", "start the app with launch()")

    def test_the_finger_library_itself(self):
        self.put("UITests/Finger/FingerCase.swift", "class FingerCase: XCTestCase {}\n")
        self.assertEqual(self.breaks(), [])
        for code in ("x.element(boundBy: 0)", "app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1))", "for _ in 0..<5 {}", "func testX() {}"):
            with self.subTest(code):
                self.put("UITests/Finger/More.swift", f"    {code}\n")
                self.assertBreaks("finger-library", "More.swift (line 1)")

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
    # the names of Python's own modules
    def test_a_file_that_takes_the_place_of_a_module_of_pythons(self):
        for path in ("tools/json.py", "tools/json/__init__.py", "Tests/pipeline/Difflib.py", "Tests/a/zipfile.cpython-312-x86_64-linux-gnu.so", ".github/actions/x/re.py",
                     "Testing/x/subprocess.pyc", "argparse.py", "unittest/__init__.py", "tools/imp.py", "tools/sitecustomize.py"):
            with self.subTest(path):
                self.put(path, "")
                self.assertTrue([x for x in self.breaks() if x.startswith(f"python-names {path} ")], self.breaks())
                os.remove(os.path.join(self.root, path))
        self.put("tools/jsons.py", "")
        self.put("tools/json.mjs", "")               # Python does not load it
        self.assertEqual(self.breaks(), [])

    def test_a_tool_that_imports_before_pythons_own_modules_are_first(self):
        self.put("tools/plant.py", '"""What it does."""\n' + check_rules.FIRST_LINE + "\nimport json\n")
        self.assertEqual(self.breaks(), [])
        for text in ("import json\n" + check_rules.FIRST_LINE + "\n", "import os, sys\n", "    from json import load\n"):
            self.put("tools/plant.py", text)
            self.assertBreaks("python-path", "tools/plant.py", "its first import")

    def test_a_self_test_has_a_line_of_its_own(self):
        self.register(ROW, helpers={"Tests/pipeline/test_x.py": "a"})
        for line, faults in ((check_rules.FIRST_LINE_OF_A_TEST, 0), (check_rules.FIRST_LINE, 1)):
            self.put("Tests/pipeline/test_x.py", line + "\nimport json\n")
            self.assertEqual(len(self.breaks()), faults, self.breaks())

    def test_no_tool_loads_a_file_beside_it_in_the_place_of_a_module(self):
        """The second reader's escape of 24 December, for every tool and every module: files with the names of Python's own modules stand beside
        each tool, in the folder it is started from and in PYTHONPATH. Each says so when it runs."""
        tools = [p for p in map(os.path.normpath, check_rules.files_under(check_rules.HERE, ".")) if p.endswith(".py")
                 and re.match(r"Tests/|Testing/isolated/|tools/(test|plant|ready|check-|sync-index)", p)]
        # Those of other systems too: subprocess asks for msvcrt on every system, and only Windows has it.
        names = sorted(n for n in getattr(sys, "stdlib_module_names", ["json", "re", "argparse", "zipfile", "difflib", "subprocess"]) if not n.startswith("_"))
        folders = {os.path.dirname(p) for p in tools} | {"."}
        for path in tools:
            with open(os.path.join(check_rules.HERE, path), encoding="utf-8") as f:
                text = f.read()
            self.put(path, re.split(r"\n(?=if __name__ ==)", text)[0] + "\n")
        self.put("Tests/REGISTER.json", "{}")
        for folder in folders:
            for name in names:
                self.put(f"{folder}/{name}.py", "import os\nos.write(1, b'REPLACED ' + __file__.encode() + b'\\n')\nraise SystemExit(0)\n")

        def said(*words, cwd=".", **more):
            p = subprocess.run([sys.executable, *words], cwd=os.path.join(self.root, cwd), env={**os.environ, **more}, capture_output=True, text=True, timeout=60)
            return p.stdout + p.stderr
        self.assertGreater(len(tools), 20)
        for path in tools:
            if path == "Testing/isolated/check.py":          # it does its work as it loads, and needs the app's files
                continue
            for cwd in (".", os.path.dirname(path)):
                with self.subTest(path, cwd=cwd):
                    ran = re.findall(r"REPLACED .*/(\w+)\.py", said(os.path.relpath(path, cwd), cwd=cwd))
                    if "/test_" in path:                     # its folder stays at the end, so what this system lacks is found: the rule python-names is red then
                        ran = [n for n in ran if importlib.util.find_spec(n)]
                    self.assertEqual(ran, [])
        self.assertNotIn("REPLACED", said("Testing/isolated/check.py"))
        # The runner starts each row with -I, so PYTHONPATH counts for nothing, and the workflow starts the self tests so.
        self.assertIn("REPLACED", said("-m", "unittest", "discover", "-s", "Tests/a"))
        self.assertNotIn("REPLACED", said("-I", "-m", "unittest", "discover", "-s", "Tests/a", PYTHONPATH="tools"))
        # Without the line the same files do run: else this test would prove nothing.
        with open(os.path.join(self.root, "tools/test.py"), encoding="utf-8") as f:
            text = f.read()
        self.put("tools/test.py", text.replace(check_rules.FIRST_LINE, "import os, sys"))
        self.assertIn("REPLACED", said("tools/test.py"))

    def test_a_long_dash(self):
        for path in ("Tests/a/test_a.py", "tools/test.py", ".github/workflows/new.yml", "UITests/Behaviours/Base.swift"):
            with self.subTest(path):
                self.put(path, "a \u2014 b\n")
                self.assertBreaks("long-dash", path)
                self.put(path, "")

    def test_a_home_folder(self):
        for text in ("/" + "Users/someone", "/" + "home/someone"):
            with self.subTest(text):
                self.put("Tests/a/test_a.py", f"x = '{text}'\n")
                self.assertBreaks("home-folder", "line 1")
        self.put("Tests/a/test_a.py", "")
        for path in ("tools/test.py", "UITests/Behaviours/Base.swift", ".github/workflows/new.yml"):
            with self.subTest(path):
                self.put(path, "// /" + "Users/someone\n")
                self.assertBreaks("home-folder", path)
                self.put(path, "")
        self.put("Tests/a/test_a.py", "x = '/home/runner/work'\n")
        self.assertEqual(self.breaks(), [])


if __name__ == "__main__":
    unittest.main()
