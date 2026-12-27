"""Each rule of check_rules.py, on a small tree that keeps it and on one that breaks it, and the two workflows of main."""
import os
import re
import tempfile
import unittest
from unittest import mock

import check_rules

ROOT = check_rules.HERE


class Rules(unittest.TestCase):
    MAC = """name: Gate
on:
  push:
    branches: [main, 'ready/**']
jobs:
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
          } | python3 -u Tests/gate/scrub.py
  gate:
    runs-on: ubuntu-24.04
"""

    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = folder.name
        for name in ("test", "ready", "plant"):
            self.put(f"tools/{name}.py", "")
        for name in check_rules.GUIDES:
            self.put(name, "")
        self.put("CLAUDE.md", "@AGENTS.md\n")

    def put(self, path, text):
        os.makedirs(os.path.dirname(os.path.join(self.root, path)), exist_ok=True)
        with open(os.path.join(self.root, path), "w", encoding="utf-8") as f:
            f.write(text)

    def breaks(self):
        """The tree and the planted faults have tests of their own: test_tree.py and test_plants.py."""
        with mock.patch.dict(check_rules.RULES, {"tree": lambda root: [], "planted-faults": lambda root: []}):
            return check_rules.check(self.root)

    def assertBreaks(self, *words):
        found = self.breaks()
        self.assertTrue(any(all(w in b for w in words) for b in found), (words, found))

    def test_a_step_that_may_fail(self):
        for line in ("continue-on-error: true", "'continue-on-error' : ${{ matrix.x }}"):
            self.put(".github/workflows/a.yml", f"jobs:\n  a:\n    {line}\n")
            self.assertBreaks("continue-on-error", "(line 3)")
        self.put(".github/workflows/a.yml", "jobs:\n  a:\n    continue-on-error: false  # continue-on-error: true\n")
        self.assertEqual(self.breaks(), [])

    def test_a_guide_that_names_what_is_gone(self):
        self.put("Tests/tree/app/a.json", '{"id": "a-row"}')
        self.put("AGENTS.md", 'Read Tests/README.md, $work/new.txt. `python3 tools/test.py quick --only a-row`, -f only="a-row a-row@se", only="<id>"\n')
        self.assertEqual(self.breaks(), [])
        for line, words in (("See Tests/OLD.md", "Tests/OLD.md"), ("tools/test.py quick --only a-row b-row", "b-row"), ('-f only="a-row b-row@se"', "b-row@se"), ("tools/test.py plant c-row", "c-row")):
            self.put("AGENTS.md", line + "\n")
            self.assertBreaks("documents", "AGENTS.md (line 1)", words)
        self.put("AGENTS.md", "")
        self.put("CLAUDE.md", "@AGENTS.md\nAnd one more rule\n")
        self.assertBreaks("documents", "CLAUDE.md")

    def test_a_mac_of_githubs(self):
        for label in ("runs-on: macos-15", "runs-on: xcode-27", "os: [ubuntu-24.04, macOS-latest]"):
            self.put(".github/workflows/a.yml", f"jobs:\n  a:\n    {label}\n")
            self.assertBreaks("hosted-mac", "a.yml (line 3)")
        os.remove(os.path.join(self.root, ".github/workflows/a.yml"))
        self.put(".github/workflows/testflight.yml", "jobs:\n  upload:\n    runs-on: xcode-27\n")
        self.assertEqual(self.breaks(), [])

    def gate(self, old="", new=""):
        self.assertIn(old, self.MAC)
        self.put(".github/workflows/gate.yml", self.MAC.replace(old, new) if old else self.MAC)

    def test_the_rules_of_the_owners_mac(self):
        self.gate()
        self.assertEqual(self.breaks(), [])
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
                ("  gate:\n", "      - name: More\n        run: |\n          exec 2> /dev/null\n          echo \"$PWD\"\n  gate:\n", "[More]"),
                ('echo "it cannot be fetched"', 'echo "$PWD"', "[Get the commit]"),
                ("          git fetch -q x", "          cat .git/config\n          git fetch -q x", "[Get the commit]"),
                ("--join x > /dev/null\n", "--join x\n", "[Get the commit]")):
            with self.subTest(words):
                self.gate(old, new)
                self.assertBreaks("owners-mac", "(mac)", words)

    def test_a_stranger_cannot_call_the_mac_job(self):
        self.put(".github/workflows/a.yml", "on:\n  pull_request:\njobs:\n  tests:\n    uses: ./.github/workflows/mac.yml\n")
        self.assertBreaks("owners-mac", "(tests)", "stranger")

    # the screen tests
    def screen_test(self, body):
        self.put("UITests/Behaviours/Base.swift", "final class BaseTests: FingerCase {\n    func testIt() {\n" + body + "\n    }\n}\n")

    GOOD = '        launch()\n        tap(row, "x")\n        appears(row, "x")\n'

    # Ways in which an independent check tried to get past this rule on 23 December 2026, and more like them.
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
        'tap(app.buttons.allElementsBoundByAccessibilityElement[3], "x")',   # by position allElements first
        'tap(app.buttons.element(boundBy:0), "x")',   # element at index typed
        'XCUIApplication.init().launch ()',   # XCUIApplication.init
        'XCUIApplication(bundleIdentifier: "org.x").activate()',   # app bundle launch
        'guard app.exists else { return }',   # swallow: try? skip
        'app.terminate(); app.activate()',   # online via other start
        'app.open(URL(string: "https://example.org/")!)',   # url open
        'app.textFields["x"].typeText ("hello")',   # typeText split
        'let u = "https: //"; app.buttons["x"].tap()',   # comment trick
        # and more like them
        'app.swipeUp(velocity: .slow)',
        'rows.allElementsBoundByIndex[0]',
        'tap(at: place)',
        'XCTExpectFailure("x")',
        'XCUIDevice.shared.press(.home)',
        'app.buttons[3].exists',
        'app.launchArguments = []',
        'continueAfterFailure = true',
        'row /* here */ .tap()',
        'if !isPad { return }',
        'if tall { return say("it fits") }',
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
        guard !isPad else { return say("an iPad has no such bar") }
        let keys = app.keyboards.firstMatch, browser = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
        app.activate()''')
        self.assertEqual(self.breaks(), [])

    def test_a_screen_test_in_another_folder(self):
        # A verifier put a class into UITests/More that started the app with the live site in reach, and no rule read it.
        for path, text in (("UITests/More/MoreTests.swift", "final class MoreTests: XCTestCase { func testMore() { XCUIApplication().launch() } }\n"),
                           ("UITests/MoreTests.swift", "\n"), ("UITests/Finger/More.swift", "extension FingerCase { func testMore() { } }\n")):
            with self.subTest(path):
                self.put(path, text)
                self.assertBreaks("finger-library", path, "UITests/Behaviours/")
                os.remove(os.path.join(self.root, path))
        self.assertEqual(self.breaks(), [])

    def test_a_screen_test_that_proves_nothing(self):
        self.screen_test("        launch()\n        // appears(row)")
        self.assertBreaks("finger-library", "testIt", "it checks nothing")
        self.screen_test('        appears(row, "x")')
        self.assertBreaks("finger-library", "testIt", "start the app with launch()")
        self.screen_test('        app.activate()\n        launch()\n        appears(row, "x")')
        self.assertBreaks("finger-library", "testIt", "start the app with launch()")

    # what stands in the files
    def test_a_home_folder(self):
        for path in ("Tests/a/test_a.py", "tools/test.py", "UITests/Behaviours/Base.swift", ".github/workflows/new.yml", "Tests/tree/DECISIONS.md"):
            for text in ("/" + "Users/someone", "/" + "home/someone"):
                with self.subTest(path + text):
                    self.put(path, f"x = '{text}'\n")
                    self.assertBreaks("home-folder", path, "line 1")
                    self.put(path, "x = '/home/runner/work'\n")
                    self.assertEqual(self.breaks(), [])

    def test_a_test_that_asks_an_outside_host(self):
        for path, text in (("Tests/a/test_a.py", "urllib." + "request.urlopen(x)"), ("UITests/Behaviours/Base.swift", "URL" + "Session.shared"),
                           ("Tests/a/a.mjs", "await fet" + "ch('https://example.org')"), ("Tests/a/a.sh", "cu" + "rl -s https://example.org")):
            with self.subTest(path):
                self.put(path, text + "\n")
                self.assertBreaks("no-network", path)
                self.put(path, "")


class ThisRepository(unittest.TestCase):
    """What main asks of the two workflows, and what a second reader could miss in them."""
    def text(self, name):
        return "\n".join(check_rules.bare(check_rules.read(ROOT, f".github/workflows/{name}.yml")))

    def test_main_can_ask_for_its_two_checks(self):
        quick, gate = self.text("quick"), self.text("gate")
        self.assertRegex(quick, r"push:\n    branches: \['\*\*'\]\n")
        self.assertRegex(gate, r"push:\n    branches: \[main, 'ready/\*\*'")
        self.assertIn("\n    name: Quick check\n", quick)
        self.assertIn("'Merge gate' }}\n", gate)
        self.assertIn("contains(needs.*.result, 'failure')", quick)
        for text, last in ((quick, "quick"), (gate, "gate")):               # the last job waits for every other one
            jobs = dict(check_rules.jobs(text))
            self.assertEqual(set(re.findall(r"\w+", re.search(r"needs: \[(.*)\]", jobs[last])[1])), set(jobs) - {"", last})
            self.assertNotRegex(re.sub(r"\$\{\{.*?\}\}", "", text), r"\bpaths(-ignore)?:|pull_request|allow-missing-toolchain|tools/test\.py[^\n]*\|\|")

    def test_no_package_runs_a_script_of_its_own_when_it_is_installed(self):
        calls = [line for path in check_rules.workflows(ROOT) + check_rules.files_under(ROOT, "Tests") if path.endswith((".yml", ".py", ".sh")) and "test_" not in path
                 for line in check_rules.read(ROOT, path).splitlines() if re.search(r"\bnpm\b[\"', ]+(ci|i|install)\b", line)]
        self.assertTrue(calls)
        self.assertEqual([x for x in calls if "--ignore-scripts" not in x], [])


if __name__ == "__main__":
    unittest.main()
