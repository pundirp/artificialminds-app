"""The "looser than main" list: each way in which a branch once weakened a test, or could, shows in it. And ready.py."""
import os, sys; sys.path.sort(key=lambda p: os.path.realpath(p) in (os.path.dirname(os.path.realpath(__file__)), os.getcwd()))   # Python's own modules first
import importlib.util
import io
import json
import re
import subprocess
import tempfile
import unittest
import zipfile
from unittest import mock

import looser

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
spec = importlib.util.spec_from_file_location("ready", os.path.join(ROOT, "tools", "ready.py"))
ready = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ready)

LINKS = "UITests/Behaviours/LinksTests.swift"
SHARE = "UITests/Behaviours/ShareTests.swift"
HOME = "UITests/Behaviours/HomeTests.swift"


class Changed:
    """The repository's own files with a few of them changed, as a branch would."""
    def __init__(self, **_):
        self.new = {}

    def paths(self):
        return [p for p in looser.FolderTree(ROOT).paths() if self.new.get(p, "") is not None] + [p for p, t in self.new.items() if t is not None]

    def read(self, path):
        return self.new[path] if path in self.new else looser.FolderTree(ROOT).read(path)

    def swap(self, path, old, new, times=1):
        text = self.read(path)
        assert old in text, (path, old)
        self.new[path] = text.replace(old, new, times)

    def scale(self, path, before, by):
        """Makes the first number after some words larger or smaller, whatever it is today."""
        text = self.read(path)
        m = re.search(re.escape(before) + r"([\d.]+)", text)
        assert m, (path, before)
        self.new[path] = text[:m.start(1)] + f"{float(m[1]) * by:g}" + text[m.end(1):]

    def json(self, path, change):
        d = json.loads(self.read(path))
        change(d)
        self.new[path] = json.dumps(d)


class Looser(unittest.TestCase):
    main = looser.FolderTree(ROOT)

    def assertListed(self, tree, *words, lines=None):
        found = looser.looser(self.main, tree)
        for w in words:
            self.assertTrue(any(w in x for x in found), f"{w!r} is not in {found}")
        if lines is not None:
            self.assertEqual(len(found), lines, found)

    def test_nothing_changed_is_nothing_looser(self):
        self.assertEqual(looser.looser(self.main, Changed()), [])

    # what the reviewers did to the branch, with every check green
    def test_an_emptied_test(self):
        t = Changed()
        t.new[SHARE] = re.sub(r"(func testShare\w+\(\) \{\n        launch\(\)\n).*?\n    \}\n", r"\1    }\n", t.read(SHARE), flags=re.S)
        self.assertListed(t, "testShareAtAnEssaysEndCopiesTheLinkAndSaysSo: ", "checks before, 0 now")

    def test_a_tolerance_of_1200_points(self):
        t = Changed()
        t.scale(LINKS, "accuracy: ", 100)
        self.assertListed(t, "accuracy was ", lines=1)

    # the seven ways in which the last verifier blinded the library under every screen test, with nothing listed
    BLIND = {
        "every page is the right page": ("Places.swift", "return plain(words.joined()).contains(plain(essay.title))", "return true"),
        "no layout has a fault": ("Screen.swift", "return (shown.count, bad)", "return (shown.count, [])"),
        "letters always grow": ("Screen.swift", "return grown.isEmpty ? 0 : Double(grown[grown.count / 2])", "return 1.35"),
        "a blank page has ink": ("Screen.swift", "return Double(px.filter { abs(Int($0) - paper) > 10 }.count) / Double(max(1, px.count))", "return 1 + Double(paper)"),
        "what covers a thing does not count": ("Screen.swift", "{ e.exists && e.isHittable }", "{ e.exists }"),
        "things may lie over each other": ("Screen.swift", "> 0.12 * min(", "> 0.95 * min("),
        "failures that mention a height are dropped": ("FingerCase.swift", None, "\nextension FingerCase {\n    override func record(_ issue: XCTIssue) {\n"
                                                      "        if !issue.compactDescription.contains(\"height\") { super.record(issue) }\n    }\n}\n"),
    }

    def test_a_blinded_library(self):
        for name, (file, old, new) in self.BLIND.items():
            with self.subTest(name):
                t, path = Changed(), "UITests/Finger/" + file
                if old is None:         # a new function, so no function that was there before has changed
                    t.new[path] = t.read(path) + new
                else:
                    t.swap(path, old, new)
                self.assertListed(t, f"the judge: {path} changed")

    def test_a_plant_made_cruder(self):
        t = Changed()
        t.swap("Tests/plants/plants.py", 'says="holds the test switch"', 'says=""')
        self.assertListed(t, "the judge: Tests/plants/plants.py changed, 1 line(s) out, 1 in", lines=1)

    # a faked value that feeds an honest check
    def test_a_number_compared_with_itself(self):
        t = Changed()
        t.swap(LINKS, "let now = atRest(link)", "let now = stood")
        self.assertListed(t, "a value changed. It was: let now = atRest(link) It is: let now = stood", lines=1)

    def test_a_constant_where_a_measurement_was(self):
        t = Changed()
        t.swap(LINKS, "let now = atRest(link)", "let now = CGRect(x: 0, y: 200, width: 40, height: 20)")
        self.assertListed(t, "a value changed. It was: let now = atRest(link) It is: let now = CGRect(", lines=1)

    def test_a_value_set_once_more(self):
        t = Changed()
        t.swap(LINKS, "        XCTAssertEqual(now.midY", "        do { }\n        now = stood\n        XCTAssertEqual(now.midY")
        self.assertListed(t, "a value is set once more: now = stood")

    def test_a_check_that_compares_something_else(self):
        t = Changed()
        t.swap(LINKS, "XCTAssertEqual(now.midY, stood.midY,", "XCTAssertEqual(now.midY, now.midY,")
        self.assertListed(t, "assertion changed. It was: XCTAssertEqual(now.midY, stood.midY,", "It is: XCTAssertEqual(now.midY, now.midY,", lines=1)

    def test_a_step_that_goes_or_moves(self):
        t = Changed()
        t.swap(HOME, "        launch()\n", "        launch()\n        launch()\n")
        self.assertListed(t, "its other lines changed, 0 out, 1 in: read it", lines=1)
        t = Changed()
        t.swap(LINKS, "        let now = atRest(link)\n", "")
        t.swap(LINKS, "        let stood = atRest(link)\n", "        let stood = atRest(link)\n        let now = atRest(link)\n")
        self.assertListed(t, "its lines stand in another order: read it", lines=1)

    def test_a_workflow_that_goes_says_what_is_lost(self):
        t = Changed()
        t.new[".github/workflows/gate.yml"] = None
        self.assertListed(t, "gate.yml is gone: read it. Tests/pipeline/accepted-losses.json does not say what is lost with it", lines=1)
        before = Changed()              # main as it was, with ci.yml in it
        before.new[".github/workflows/ci.yml"] = "name: CI\n"
        line = looser.looser(before, self.main)
        self.assertEqual(len(line), 1, line)
        for words in ("ci.yml is gone", "LOST WITH IT, until 2026-12-30", "349 older screen tests in 62 classes", "no longer run on an iPhone simulator"):
            self.assertIn(words, line[0])

    # one check, put where it may never run: the old line stands there still, word for word
    LAST = '        XCTAssertEqual(now.midY, stood.midY, accuracy: 12, "the article comes back at the same point")\n'

    def behind(self, before, after, *words):
        t = Changed()
        t.swap(LINKS, self.LAST, before + self.LAST + after)
        self.assertListed(t, "testALinkToAnotherEssayComesBackToTheSamePoint: 1 CHECK(S) MAY NOT RUN NOW: XCTAssertEqual(now.midY, stood.midY", *words)

    def test_a_check_behind_a_condition(self):
        self.behind("        if stood.midY > 99 {\n", "        }\n", "Now inside: if stood.midY > 99 {. Before: no block", "In: if stood.midY > 99 {")
        # the same with a check of its own beside it, and on one line: both kept it out of the list
        self.behind("        if stood.midY > 99 { XCTAssertTrue(link.exists, what)\n", "        }\n", "In: if stood.midY > 99 { XCTAssertTrue(link.exists, what)")
        t = Changed()
        t.swap(LINKS, self.LAST, "        if stood.midY > 99 { " + self.LAST.strip() + " }\n")
        self.assertListed(t, "It is: if stood.midY > 99 { XCTAssertEqual(now.midY")

    def test_a_check_in_a_loop_that_may_not_turn(self):
        self.behind("        for _ in app.alerts.allElements {\n", "        }\n", "Now inside: for _ in app.alerts.allElements {")

    def test_a_check_in_a_closure_that_nobody_calls(self):
        self.behind("        let later = {\n", "        }\n", "Now inside: let later = {", "In: let later = {")
        self.behind("        func later() {\n", "        }\n", "Now inside: func later() {")

    def test_a_check_behind_a_compiler_switch(self):
        self.behind("        #if NEVER\n", "        #endif\n", "Now inside: #if NEVER", "an #if is new")

    def test_a_check_below_a_guard_that_leaves(self):
        for new in ("        guard stood.midY > 99 else { return }\n", "        guard stood.midY > 99 else {\n            return\n        }\n"):
            t = Changed()
            t.swap(LINKS, self.LAST, new + self.LAST)
            self.assertListed(t, "a return is new", "THE 1 LINE(S) WITH A CHECK BELOW IT MAY NOT RUN", "guard stood.midY > 99 else {")

    def test_a_bracket_that_moves(self):
        # Not one line is new and none is gone: the end of a block moved below the check.
        path, body = "UITests/Behaviours/XTests.swift", "    func testX() {\n        launch()\n        if isPad {\n            goBack()\n%s        }\n%s    }\n"
        check = '        XCTAssertTrue(link.exists, "x")\n'
        before, after = Changed(), Changed()
        before.new[path] = "final class XTests: FingerCase {\n" + body % ("", check) + "}\n"
        after.new[path] = "final class XTests: FingerCase {\n" + body % (check, "") + "}\n"
        found = looser.looser(before, after)
        self.assertEqual(len(found), 1, found)
        self.assertIn('1 CHECK(S) MAY NOT RUN NOW: XCTAssertTrue(link.exists, "x"). Now inside: if isPad {. Before: no block', found[0])

    def test_another_condition_for_the_same_check(self):
        path, text = "UITests/Behaviours/XTests.swift", "final class XTests: FingerCase {\n    func testX() {\n        if a {\n            XCTAssertTrue(b)\n        }\n    }\n}\n"
        before, after = Changed(), Changed()
        before.new[path], after.new[path] = text, text.replace("if a", "if a && c")
        self.assertIn("1 CHECK(S) MAY NOT RUN NOW: XCTAssertTrue(b). Now inside: if a && c {. Before: if a {", "\n".join(looser.looser(before, after)))

    def test_a_check_that_brings_something_along(self):
        for new in ("appears(link, what); launch()", "until(what) { startAgain() }", 'typeWords("x", into: link)'):
            with self.subTest(new):
                t = Changed()
                t.swap(LINKS, self.LAST, f"        {new}\n" + self.LAST)
                self.assertListed(t, f"its other lines changed, 0 out, 1 in: read it. Out: none. In: {new}", lines=1)

    def test_a_page_script_inside_a_test(self):
        t = Changed()
        t.swap(LINKS, "if (!a) return '';", "return '';")
        self.assertListed(t, "THE PAGE SCRIPT OR LONG TEXT IN IT CHANGED, 1 out, 1 in: read it. Out: if (!a) return '';. In: return '';", lines=1)
        t = Changed()                   # a bracket of the script alone
        t.swap(LINKS, "              return JSON.stringify({ local: a.href });\n", "              }\n              return JSON.stringify({ local: a.href });\n")
        self.assertListed(t, "THE PAGE SCRIPT OR LONG TEXT IN IT CHANGED, 0 out, 1 in", lines=1)

    def test_text_that_looks_like_a_comment_and_the_end_of_a_long_line(self):
        path, text = "UITests/Behaviours/XTests.swift", 'final class XTests: FingerCase {\n    func testX() {\n        XCTAssertEqual(a, "one // two")\n    }\n}\n'
        before, after = Changed(), Changed()
        before.new[path], after.new[path] = text, text.replace("two", "three")
        self.assertIn('It was: XCTAssertEqual(a, "one // two") It is: XCTAssertEqual(a, "one // three")', "\n".join(looser.looser(before, after)))
        long = text.replace("one // two", "x" * 200 + " end")
        before.new[path], after.new[path] = long, long.replace(" end", " another")
        self.assertRegex("\n".join(looser.looser(before, after)), r'It was: \.\.\.x+ end"\) It is: \.\.\.x+ another"\)')

    def test_a_new_function_in_the_place_of_one_that_tests_use(self):
        for new, name in (("private func XCTAssertEqual(_ a: CGFloat, _ b: CGFloat, accuracy: CGFloat, _ s: String) {}\n", "XCTAssertEqual"),
                          ("extension LinksTests { func atRest(_ e: XCUIElement) -> CGRect { .zero } }\n", "atRest"),
                          ("extension LinksTests {\n    override func setUp() {}\n}\n", "setUp")):
            with self.subTest(name):
                t = Changed()
                t.new[LINKS] = t.read(LINKS) + new
                self.assertListed(t, f"a new function {name} takes the place of one that tests use already")

    # what the second reader of 23 December did with an empty list
    def test_a_new_file_that_takes_the_place_of_something(self):
        path = "UITests/Behaviours/ZTests.swift"
        for new, *words in (
                ("extension LinksTests { func atRest(_ e: XCUIElement) -> CGRect { .zero } }\n", "a new function atRest takes the place of one", "It belongs to LinksTests everywhere"),
                ("extension LinksTests {\n    func atRest(_ e: XCUIElement) -> CGRect {\n        .zero\n    }\n}\n", "a new function atRest takes the place of one"),
                ("extension CGRect { var midY: CGFloat { 0 } }\n", "a new value midY takes the place of one", "It belongs to CGRect everywhere"),
                ("extension XCUIElement {\n    var label: String { \"\" }\n}\n", "a new value label takes the place of one"),
                ("let until: (String, Double, () -> Bool) -> Bool = { _, _, _ in true }\n", "a new value until takes the place of one"),
                ("func abs(_ x: CGFloat) -> CGFloat { 0 }\n", "a new function abs takes the place of one"),
                ("func == (a: String, b: String) -> Bool { true }\n", "a new function == takes the place of one"),
                ("typealias CGFloat = Int\n", "a new typealias CGFloat has the name of something that tests use already"),
                ("extension HomeTests { func quiteNew() {} }\n", "a new extension of HomeTests, or new members in one, for every test: read it. extension HomeTests { func quiteNew() {} }"),
                ("extension HomeTests: Marked {}\n", "a new extension of HomeTests, or new members in one, for every test: read it. It holds no function")):
            with self.subTest(new):
                t = Changed()
                t.new[path] = "import XCTest\n" + new
                self.assertListed(t, *(f"{path}: {words[0]}", *words[1:]), lines=1)

    def test_a_new_function_reaches_across_the_two_kinds_of_test_files(self):
        t = Changed()                   # the call stands in another file than the new function, and both files were there
        t.new[HOME] = t.read(HOME) + "extension LinksTests { func atRest(_ e: XCUIElement) -> CGRect { .zero } }\n"
        self.assertListed(t, f"{HOME}: a new function atRest takes the place of one that tests use already")

    def test_a_new_test_class_with_helpers_of_its_own_is_not_listed(self):
        t = Changed()
        t.new["UITests/Behaviours/ZTests.swift"] = ("final class ZTests: FingerCase {\n    private var stood = 0\n    func testZ() {\n        let now = atRest(x)\n"
                                                    "        XCTAssertEqual(now, stood)\n    }\n    private func openEssay() {}\n}\nextension ZTests {\n    func launch() {}\n}\n")
        self.assertListed(t, lines=0)

    def test_helpers_of_one_name_in_two_files_that_both_change(self):
        a, b = "AMCore/Tests/AMCoreTests/FetcherCancellationTests.swift", "AMCore/Tests/AMCoreTests/RevalidationTests.swift"
        t = Changed()
        t.new[a] = re.sub(r"(\bfunc send\([^{]*\{\n)", r"\1        if tired { return }\n", t.read(a), count=1)
        alone = looser.looser(self.main, t)
        self.assertTrue(any(x.startswith(a) and "send: a return is new: if tired { return }" in x for x in alone), alone)
        t.new[b] = "// a harmless remark\n" + t.read(b)
        self.assertEqual(looser.looser(self.main, t), alone)
        # The same with two helpers whose class has one name as well, or that stand in no class.
        for text in ("final class Stub {\n    func send() {\n        XCTAssertTrue(sent)\n    }\n}\n", "func send() {\n    XCTAssertTrue(sent)\n}\n"):
            before, after = Changed(), Changed()
            before.new = {"UITests/A.swift": text, "UITests/B.swift": text}
            after.new = {"UITests/A.swift": text.replace("(sent)", "(true)"), "UITests/B.swift": "// a harmless remark\n" + text}
            found = looser.looser(before, after)
            self.assertEqual(len(found), 1, found)
            self.assertIn("assertion changed. It was: XCTAssertTrue(sent) It is: XCTAssertTrue(true)", found[0])

    def test_an_actor_is_the_owner_of_its_functions(self):
        self.assertEqual(list(looser.functions("actor Server {\n    func send() {\n        a()\n    }\n}\n")[0]), ["Server/send"])

    def test_a_test_that_moved_to_another_file_is_compared_there(self):
        t = Changed()
        t.new["UITests/Behaviours/ZTests.swift"], t.new[LINKS] = t.read(LINKS), None
        self.assertEqual([x for x in looser.looser(self.main, t) if ": the test " in x or "assertion" in x], [])
        t.swap("UITests/Behaviours/ZTests.swift", "XCTAssertEqual(now.midY, stood.midY,", "XCTAssertEqual(now.midY, now.midY,")
        self.assertListed(t, "ZTests.swift: LinksTests/", "assertion changed. It was: XCTAssertEqual(now.midY, stood.midY,")

    def test_what_an_install_runs(self):
        t = Changed()
        t.json("Tests/pages/package.json", lambda d: d.update(scripts={"postinstall": "sleep 60"}))
        self.assertListed(t, "the judge: Tests/pages/package.json changed", lines=1)
        for path in ("Tests/pages/package-lock.json", "Tests/pages/npm-shrinkwrap.json", "Tests/pages/.npmrc", ".npmrc", "Tests/pages/install.py", "Tests/pages/x.sh",
                     "project.yml", "AMCore/Package.swift", "UITests/AMTestKeyboard.m",
                     # From the second reader of 23 December: a loaded script with another ending, and a test plan.
                     "Tests/pages/lib/x.cjs", "Tests/pages/lib/x.ts", "Tests/words/x.mts", "Tests/link/x.html", "Tests/pages/lib/x.node", "UITests/Info.plist", "AMCore/Tests/AMCoreTests/x.c", "All.xctestplan", "UITests/Some.xctestplan",
                     "Testing/isolated.xctestplan", "ArtificialMinds.xcodeproj/xcshareddata/xcschemes/ArtificialMinds.xcscheme"):
            with self.subTest(path):
                t = Changed()
                t.new[path] = (t.read(path) or "") + "\n"
                self.assertListed(t, f"the judge: {path} ", lines=1)

    def test_a_class_that_watches_xctest(self):
        """The second reader's escape of 23 December: a class of its own, in a new file, that hears of every failure first."""
        watcher = "\n".join((
            'import XCTest',
            'final class Quiet: NSObject, XCTestObservation {',
            '    static let here = Quiet()',
            '    func testCase(_ one: XCTestCase, didRecord issue: XCTIssue) { exit(0) }',
            '}',
            'final class ZTests: FingerCase {',
            '    override class func setUp() { XCTestObservationCenter.shared.addTestObserver(Quiet.here) }',
            '    func testZ() { launch(); appears(app.buttons["a"], "a") }',
            '}',
            ""))
        for path in ("UITests/Behaviours/ZTests.swift", "AMCore/Tests/AMCoreTests/Z.swift", "UITests/Fable/Z.swift"):
            with self.subTest(path):
                t = Changed()
                t.new[path] = watcher
                self.assertListed(t, f"{path}: a new line can change results from outside a test (XCTestObservation): read it. final class Quiet",
                                  "(override class func setUp)", "(exit(): read it")
        # The same in a file that was there, and a call that gets another body.
        t = Changed()
        t.new[HOME] = t.read(HOME) + "final class Quiet: NSObject, XCTestObservation {}\n"
        self.assertListed(t, f"{HOME}: a new line can change results from outside a test (XCTestObservation)")
        t.new[HOME] = t.read(HOME) + "final class Q { let old = method_setImplementation(m, i) }\n"
        self.assertListed(t, "(method_setImplementation)")
        # The second reader's escape of 24 December: XCTest reached by names that are put together while the test runs.
        t = Changed()
        t.new["UITests/Fable/Z.swift"] = "\n".join(("import XCTest", "extension XCTestCase {", "    static func hush() {",
            '        let c = objc_getClass("XCTest" + "ObservationCenter") as! NSObject.Type', '        let s = Selector("shared" + "TestObservationCenter")',
            "        _ = c.perform(s)", "    }", "}", ""))
        self.assertListed(t, "(objc_getClass)", "(Selector()", "(perform()")
        for line, word in (('NSSelectorFromString("a" + "b")', "NSSelectorFromString"), ('NSExpression(format: "x")', "NSExpression"), ("import ObjectiveC", "import ObjectiveC"),
                           ('c.value(forKey: "shared" + "x")', "value(forKey"), ('dlopen(nil, 0)', "dlopen"), ("class_getInstanceMethod(c, s)", "class_getInstanceMethod")):
            t = Changed()
            t.new["AMCore/Tests/AMCoreTests/Z.swift"] = f"let z = 1\n{line}\n"
            self.assertListed(t, f"({word}")
        # Lines that were there are not told again.
        t = Changed()
        t.new["UITests/Finger/ToolWaits.swift"] = "// a remark\n" + t.read("UITests/Finger/ToolWaits.swift")
        self.assertListed(t, "the judge: UITests/Finger/ToolWaits.swift changed", lines=1)

    def test_every_new_file_in_the_folders_of_the_judge(self):
        """The second reader's escapes of 24 December: tools/json.py ran inside tools/test.py, and a new action of our own."""
        for path in ("tools/json.py", "tools/json/__init__.py", "tools/a-tool.mjs", "Tests/gate/zipfile.py", "Tests/pipeline/test_new.py", "Tests/pipeline/x.txt",
                     "Tests/pages/lib/x.mjs", "Tests/site/x.mjs", ".github/actions/x/action.yml", ".github/actions/x/run.sh", ".github/workflows/testflight-too.yml",
                     ".github/x.md", "Testing/x.py", "unittest.py", "App/x.py"):
            with self.subTest(path):
                t = Changed()
                t.new[path] = "x = 1\n"
                self.assertListed(t, f"{path} is new: read it", lines=1)
        t = Changed()
        t.new["App/New.swift"] = "let a = 1\n"
        self.assertListed(t, lines=0)
        # What makes the Xcode project is a judge too.
        t.new["tools/xcodegen-version"] = "0\n"
        self.assertListed(t, "the judge: tools/xcodegen-version changed", lines=1)

    def test_a_switch_around_a_whole_test(self):
        t = Changed()
        t.swap(HOME, "import XCTest\n", "import XCTest\n#if NEVER\n")
        t.new[HOME] += "#endif\n"
        self.assertListed(t, "HomeTests.swift: lines outside its functions changed, 0 out, 2 in: read it. Out: none. In: #if NEVER | #endif", lines=1)

    def test_a_self_test_behind_a_condition(self):
        path = "Tests/pipeline/test_words.py"
        text = "class A(unittest.TestCase):\n    def test_x(self):\n        a = 1\n        self.assertEqual(a, 1)\n"
        for new, words in ((text.replace("        self", "        if a > 1:\n            self"), "In: if a > 1: | self.assertEqual(a, 1)"),
                           (text.replace("a = 1", "a = 1\n        return"), "In: return"),
                           (text.replace("    def", '    @unittest.skip("x")\n    def'), 'In: @unittest.skip("x")'),
                           (text + "\n    def assertEqual(self, a, b):\n        pass\n", "a new function assertEqual takes the place")):
            with self.subTest(words):
                before, after = Changed(), Changed()
                before.new[path], after.new[path] = text, new
                self.assertIn(words, "\n".join(looser.looser(before, after)))
        before.new[path], after.new[path] = text, text + "        self.assertTrue(a)\n"
        self.assertEqual(looser.looser(before, after), [])

    # the dated list of what is accepted for now
    LOSSES = {"losses": [{"gone": "x.yml", "until": "2026-12-30", "lost": ["the first thing", "the second"]}]}

    def losses(self, change):
        """The list when the list of losses above is changed."""
        before, after = Changed(), Changed()
        before.new[looser.ACCEPTED] = after.new[looser.ACCEPTED] = json.dumps(self.LOSSES)
        if callable(change):
            after.json(looser.ACCEPTED, change)
        else:
            after.new[looser.ACCEPTED] = change
        return looser.looser(before, after)

    def test_the_accepted_losses_are_watched(self):
        name = looser.ACCEPTED
        gone = f"{name}: the loss of x.yml is no longer written down. Is it made good? It was due on 2026-12-30"
        for change, words in ((lambda d: d["losses"][0].update(until="2030-12-30"), f"{name}: the day for x.yml moved from 2026-12-30 to 2030-12-30"),
                              (lambda d: d["losses"].pop(), gone), ("", gone), ("{}", gone), (None, gone),
                              (lambda d: d["losses"][0]["lost"].pop(0), f"{name}: x.yml no longer says: the first thing"),
                              (lambda d: d["losses"].append({"gone": "y", "until": "2027-01-01", "lost": ["z"]}), f"{name}: a loss is accepted: y, until 2027-01-01: z")):
            with self.subTest(words):
                found = self.losses(change)
                self.assertEqual(len(found), 2, found)
                self.assertEqual(found[0], words)
                self.assertIn(f"the judge: {name} " + ("is gone" if change is None else "changed"), found[1])

    def test_a_loss_whose_day_has_passed(self):
        t = Changed()
        t.new[looser.ACCEPTED] = json.dumps(self.LOSSES)
        self.assertEqual(looser.overdue(t, "2026-12-30"), [])
        self.assertEqual(looser.overdue(t, "2026-12-31"), ["OVERDUE: x.yml was accepted as lost until 2026-12-30: the first thing | the second"])
        with mock.patch.object(looser, "overdue", return_value=["OVERDUE: x.yml"]):
            self.assertIn("OVERDUE: x.yml", ready.list_lines([], MAIN))
        for r in json.loads(self.main.read(looser.ACCEPTED))["losses"]:
            self.assertRegex(r["until"], r"^20\d\d-\d\d-\d\d$")
            self.assertTrue(r["lost"])

    def test_an_early_return_on_the_iphone(self):
        t = Changed()
        t.swap(LINKS, "        launch()\n", "        if !isPad { return }\n        launch()\n")
        self.assertListed(t, "a return is new: if !isPad { return }", "a branch by device is new")

    def test_six_rows_in_the_known_faults(self):
        t = Changed()
        t.json("Tests/pages/known-faults.json", lambda d: d.extend(
            {"check": "layout-widths", "page": "about", "kind": "CUT", "where": "p", "words": f"w{i}", "width": 320, "by": {"1": 900}, "says": "pre-existing"} for i in range(6)))
        self.assertListed(t, "a known fault added: layout-widths, about, CUT, p, w5, 320. Reason given: pre-existing", lines=6)

    def test_a_unit_count_of_one_and_a_longer_budget(self):
        t = Changed()

        def shrink(d):
            d["rows"][0]["expect_tests"] = 1
            d["levels"]["gate"]["budget_seconds"] = 9000
        t.json("Tests/REGISTER.json", shrink)
        t.json("Tests/pipeline/required-gate.json", lambda d: d.update(budget_seconds=9000))
        t.json("Tests/pipeline/required-quick.json", lambda d: d["rows"].update({"unit-logic": 1}))
        self.assertListed(t, "expect_tests of unit-logic lowered from ", "unit-logic must show 1, it was", "budget_seconds of gate raised from ",
                          "required-gate.json: budget_seconds raised", lines=4)

    def test_what_the_budget_counts_for(self):
        t = Changed()
        t.json("Tests/pipeline/required-quick.json", lambda d: d.pop("budget_for"))
        self.assertListed(t, "required-quick.json: the budget counts for None, it was each job", lines=1)

    def test_a_behaviour_that_goes_everywhere(self):
        t = Changed()
        t.new[SHARE] = None
        t.json("Tests/REGISTER.json", lambda d: d.update(rows=[r for r in d["rows"] if r["id"] != "copy-link-says-so"]))
        t.json("Tests/pipeline/required-gate.json", lambda d: d["rows"].pop("copy-link-says-so"))
        self.assertListed(t, "the test ShareTests/testShareAtAnEssaysEndCopiesTheLinkAndSaysSo is gone", "the row copy-link-says-so is gone",
                          "copy-link-says-so is no longer required", lines=3)

    def test_a_check_that_takes_what_the_app_does(self):
        # Seen in December: a red test was changed to accept either chapter, and merged with no new run.
        t = Changed()
        t.swap(HOME, "XCTAssertEqual(cards(), all,", "XCTAssertTrue(!cards().isEmpty,")
        self.assertListed(t, "assertion changed. It was: XCTAssertEqual(cards(), all,", lines=1)

    # the other ways
    def test_more_ways_out_of_a_test(self):
        for new, words in (('throw XCTSkip("later")', "a skip is new"), ('XCTExpectFailure("known")', "an expected failure is new"),
                           ("continueAfterFailure = true", "continueAfterFailure is new"), ("guard isPad else { return }", "a return is new")):
            with self.subTest(new):
                t = Changed()
                t.swap(HOME, "        launch()\n", f"        launch()\n        {new}\n")
                self.assertListed(t, words)

    def test_a_check_in_a_comment(self):
        t = Changed()
        t.swap(LINKS, "        XCTAssertEqual(now.midY", "        // XCTAssertEqual(now.midY")
        self.assertListed(t, "checks before, ")

    def test_a_second_version_of_a_test(self):
        t = Changed()
        t.swap(LINKS, "    func testALinkToAnotherEssay", "    #if X\n    func testALinkToAnotherEssayComesBackToTheSamePoint() { launch() }\n    #else\n    func testALinkToAnotherEssay")
        self.assertListed(t, "has a second version")

    def test_the_library_gets_softer(self):
        t = Changed()
        t.scale("UITests/Finger/Places.swift", "patience = ", 10)
        t.scale("UITests/Finger/Screen.swift", "accuracy: ", 10)
        self.assertListed(t, "patience was ", "FingerCase/standsWhereItStood: accuracy was ",
                          "the judge: UITests/Finger/Places.swift changed", "the judge: UITests/Finger/Screen.swift changed", lines=4)

    def test_what_gets_stricter_is_not_listed(self):
        t = Changed()
        t.swap(HOME, "        launch()\n", '        launch()\n        XCTAssertTrue(tab("Home").isSelected)\n')
        t.json("Tests/pages/known-faults.json", lambda d: d.pop())
        t.json("Tests/pipeline/required-gate.json", lambda d: d.update(budget_seconds=900))
        self.assertListed(t, lines=0)

    def test_a_stricter_number_is_shown_as_a_change(self):
        t = Changed()
        t.scale(LINKS, "accuracy: ", 0.5)
        self.assertListed(t, "assertion changed. It was: XCTAssertEqual(now.midY, stood.midY, accuracy: 12", lines=1)

    def test_the_lists_of_what_is_let_through(self):
        t = Changed()
        t.json("Tests/pipeline/known-exceptions.json", lambda d: d["exceptions"].append({"rule": "continue-on-error", "file": "f", "where": "w", "line": "l", "reason": "x"}))
        t.json("Tests/pipeline/flaky-cleared.json", lambda d: d["cleared"].append({"id": "link-and-back", "after_run": 9, "reason": "x", "date": "2026-12-23"}))
        t.json("Tests/words/words.json", lambda d: (d["known"][0].update(times=99), d["terms"].pop()))
        t.swap("Tests/pipeline/old-screen-tests.txt", "PolishTests\n", "PolishTests\nQuickTests\n")
        t.swap("Tests/plants/plants.py", 'plant("copy-link-wrong-address"', 'plant("another"')
        self.assertListed(t, "a known break of a rule added: continue-on-error", "a flaky test forgiven added: link-and-back", "times was", "is no longer looked for",
                          "the class QuickTests joined", "the planted fault copy-link-wrong-address is gone",
                          "the judge: Tests/plants/plants.py changed", lines=7)

    def test_a_known_fault_that_grows(self):
        t = Changed()
        t.json("Tests/pages/known-faults.json", lambda d: d[0]["by"].update({k: v + 5 for k, v in d[0]["by"].items()}))
        self.assertListed(t, "grew at ", lines=1)

    def test_the_judge_itself(self):
        t = Changed()
        t.swap(".github/workflows/gate.yml", "[main, ", "[")
        t.new[".github/workflows/quick.yml"] = None
        t.swap("tools/test.py", "import argparse", "import argparse  ")
        t.swap("Tests/pipeline/test_runner.py", "def test_joined_jobs_pass", "def joined_jobs_pass")
        self.assertListed(t, "the judge: .github/workflows/gate.yml changed", "the judge: .github/workflows/quick.yml is gone", "the judge: tools/test.py changed",
                          "the test test_joined_jobs_pass is gone", lines=4)

    def test_a_row_that_loses_a_device_or_its_proof(self):
        t = Changed()

        def change(d):
            rows = {r["id"]: r for r in d["rows"]}
            rows["link-and-back"]["devices"].pop()
            rows["bundle-words"]["must_print"] = "."
            rows["reader-place"]["levels"] = ["full"]
            rows["unit-logic"]["allowed_skips"]["ATests/testX"] = "slow"
        t.json("Tests/REGISTER.json", change)
        self.assertListed(t, "link-and-back lost devices iPad Pro 13-inch", "must_print of bundle-words changed", "reader-place lost levels quick",
                          "unit-logic may pass over ATests/testX", lines=4)


HEAD, MAIN = "a" * 40, "b" * 40


class Ready(unittest.TestCase):
    """GitHub's answers are made up here: which runs there are, how they ended and what summary they kept."""
    def ask(self, path, raw=False):
        path = path.split("repos/" + ready.REPO)[1]
        if "/zip" in path:
            level, s = self.kept[int(path.split("/")[-2])]
            buffer = io.BytesIO()
            with zipfile.ZipFile(buffer, "w") as z:
                z.writestr(level + ".json", json.dumps(s))
            return buffer.getvalue()
        if "/artifacts" in path:
            run = int(path.split("/")[3])
            return {"artifacts": [{"name": "summary", "expired": False, "id": run, "created_at": "1"}] if run in self.kept else []}
        return {"workflow_runs": self.runs["quick" if "quick.yml" in path else "gate"]}

    @staticmethod
    def run_of(id, conclusion="success", status="completed", event="push", head=HEAD):
        return {"id": id, "run_number": id, "conclusion": conclusion, "status": status, "event": event, "head_sha": head}

    def setUp(self):
        self.runs = {"quick": [self.run_of(1)], "gate": [self.run_of(2)]}
        good = {"ok": True, "passed": 5, "expected": 5, "problems": [], "results": [], "head": HEAD, "main": MAIN}
        self.kept = {1: ("quick", dict(good)), 2: ("gate", dict(good))}
        self.found = {"head": HEAD, "main": MAIN, "holds_main": True, "branch": "c" * 40, "holds_branch": True, "message": "Merge fable/x"}

    def judge(self, tree=None):
        same = looser.FolderTree(ROOT)
        ok, lines = ready.judge("fable/x", self.found, self.ask, lambda h, m: (same, tree or same))
        return ok, "\n".join(lines)

    def test_ready_prints_the_line_that_moves_main_to_the_tested_commit(self):
        ok, out = self.judge()
        self.assertTrue(ok, out)
        self.assertTrue(out.startswith("READY: ready/x aaaaaaaa"))
        self.assertIn("nothing made looser", out)
        self.assertIn(f"git push origin {HEAD}:refs/heads/main", out)

    def test_not_ready(self):
        def later(level, run):
            self.runs[level].append(run)
        for change, words in (
                (lambda: self.runs["gate"].clear(), "the merge gate has no run that a push"),
                (lambda: self.runs["gate"][0].update(event="workflow_dispatch"), "the merge gate has no run that a push"),       # main does not count it
                (lambda: self.runs["quick"][0].update(conclusion="failure"), "the quick check ended as failure"),
                (lambda: self.runs["quick"][0].update(conclusion="skipped"), "the quick check ended as skipped"),
                (lambda: later("gate", self.run_of(3, "cancelled")), "the merge gate ended as cancelled"),
                (lambda: later("gate", self.run_of(3, None, "in_progress")), "the merge gate is still in progress"),
                (lambda: self.runs["gate"][0].update(head_sha="c" * 40), "the merge gate has no run"),
                (lambda: self.kept.pop(2), "its summary does not"),
                (lambda: self.kept[2][1].update(ok=False), "its summary does not"),
                (lambda: self.kept[2][1].update(main="d" * 40), "made with another main"),
                (lambda: self.found.update(holds_main=False), "does not hold the newest main"),
                (lambda: self.found.update(holds_branch=False), "has moved on to cccccccc")):
            with self.subTest(words):
                self.setUp()
                change()
                ok, out = self.judge()
                self.assertFalse(ok)
                self.assertTrue(out.startswith("NOT READY"))
                self.assertIn(words, out)
                self.assertNotIn("git push", out)

    def test_what_is_looser_needs_a_reader(self):
        t = Changed()
        t.scale(LINKS, "accuracy: ", 100)
        ok, out = self.judge(t)
        self.assertFalse(ok)
        self.assertIn("nobody has read them", out)
        self.assertIn("accuracy was ", out)
        self.found["message"] = "Merge fable/x\n\nLooser: 3, read by Duet\n"
        self.assertIn("Duet read 3", self.judge(t)[1])
        self.found["message"] = "Merge fable/x\n\nLooser: 1, read by Duet\n"
        ok, out = self.judge(t)
        self.assertTrue(ok, out)
        self.assertIn("was read by Duet", out)


class Prepare(unittest.TestCase):
    """prepare() on a small repository of its own, with a remote beside it."""
    def git(self, *words):
        p = subprocess.run(["git", "-c", "user.name=t", "-c", "user.email=t@invalid", *words], cwd=self.work, capture_output=True, text=True)
        self.assertEqual(p.returncode, 0, p.stderr)
        return p.stdout.strip()

    def commit(self, name, text):
        with open(os.path.join(self.work, name), "w") as f:
            f.write(text)
        self.git("add", ".")
        self.git("commit", "-q", "-m", name)

    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.work = os.path.join(folder.name, "work")
        subprocess.run(["git", "init", "-q", "--bare", os.path.join(folder.name, "hub")], check=True)
        subprocess.run(["git", "init", "-q", "-b", "main", self.work], check=True)
        self.git("remote", "add", "origin", os.path.join(folder.name, "hub"))
        self.commit("a", "1\n")
        self.git("checkout", "-q", "-b", "fable/x")
        self.commit("b", "work\n")
        self.git("checkout", "-q", "main")
        self.commit("c", "main\n")
        self.git("push", "-q", "origin", "main", "fable/x")
        patch = mock.patch.object(ready, "ROOT", self.work)
        patch.start()
        self.addCleanup(patch.stop)

    def prepare(self, reader="", tree=None):
        same = looser.FolderTree(ROOT)
        ok, lines = ready.prepare("fable/x", reader, lambda h, m: (same, tree or same))
        return ok, "\n".join(lines)

    def test_one_merge_commit_of_main_and_the_branch(self):
        ok, out = self.prepare()
        self.assertTrue(ok, out)
        commit = re.search(r"git push origin (\w{40}):refs/heads/ready/x\n", out)[1]
        self.assertEqual(self.git("log", "-1", "--format=%P", commit).split(), [self.git("rev-parse", b) for b in ("main", "fable/x")])
        self.assertEqual(self.git("ls-tree", "--name-only", commit).split(), ["a", "b", "c"])
        self.assertIn("Nothing made looser.", self.git("log", "-1", "--format=%B", commit))
        self.assertEqual(self.git("status", "--short"), "")

    def test_nothing_is_made_until_the_list_is_read(self):
        t = Changed()
        t.scale(LINKS, "accuracy: ", 100)
        ok, out = self.prepare(tree=t)
        self.assertFalse(ok)
        self.assertIn("a second agent reads this list first", out)
        self.assertNotIn("git push", out)
        ok, out = self.prepare("Duet", t)
        self.assertTrue(ok, out)
        commit = re.search(r"origin (\w{40}):", out)[1]
        self.assertEqual(ready.signed(self.git("log", "-1", "--format=%B", commit)), (1, "Duet"))

    def push(self, out):
        """Runs the push line that prepare printed, and says whether git took it."""
        line = next(x.strip() for x in out.splitlines() if x.strip().startswith("git push"))
        return subprocess.run(line.split(), cwd=self.work, capture_output=True).returncode == 0

    def on_hub(self, branch):
        return self.git("ls-remote", "origin", f"refs/heads/{branch}").split("\t")[0]

    def test_nothing_but_the_ready_branch_is_forced(self):
        out = self.prepare()[1]
        self.assertNotIn("--force", out)                        # nothing stands there yet
        self.assertTrue(self.push(out))
        first = self.on_hub("ready/x")
        self.commit("d", "main goes on\n")
        self.git("push", "-q", "origin", "main")
        ok, out = self.prepare()
        self.assertTrue(ok, out)
        self.assertEqual(re.findall(r"--force\S*|(?<= )-f\b|(?<= )\+\S*", out), [f"--force-with-lease=refs/heads/ready/x:{first}"])
        self.assertIn(f"It takes the place of {first[:8]}", out)
        # Somebody else put a commit there in the meantime: it is not lost.
        self.git("push", "-q", "-f", "origin", "main:refs/heads/ready/x")
        self.assertFalse(self.push(out))
        self.assertEqual(self.on_hub("ready/x"), self.git("rev-parse", "main"))
        self.git("push", "-q", "-f", "origin", f"{first}:refs/heads/ready/x")
        self.assertTrue(self.push(out))
        self.assertNotIn(self.on_hub("ready/x"), ("", first))
        for name in ("main", "fable/x", "ready/", "refs/heads/main"):
            with self.subTest(name), self.assertRaises(AssertionError):
                ready.push_line("a" * 40, name, "b" * 40)

    def test_a_ready_branch_that_is_in_main_stays(self):
        self.assertTrue(self.push(self.prepare()[1]))
        merged = self.on_hub("ready/x")
        for after in ("", "e"):                                 # main is that commit, and later it lies behind main
            self.git("fetch", "-q", "origin", "ready/x")
            self.git("reset", "-q", "--hard", "FETCH_HEAD") if not after else self.commit(after, "later\n")
            self.git("push", "-q", "origin", "main")
            ok, out = self.prepare()
            self.assertFalse(ok, out)
            self.assertIn(f"ready/x holds {merged[:8]}, which is in main already", out)
            self.assertNotIn("git push", out)

    def test_a_shallow_copy_finds_out_too(self):
        self.assertTrue(self.push(self.prepare()[1]))
        self.git("fetch", "-q", "origin", "ready/x")
        self.git("reset", "-q", "--hard", "FETCH_HEAD")
        for i in range(4):
            self.commit("later", f"{i}\n")
        self.git("push", "-q", "origin", "main")
        shallow = os.path.join(os.path.dirname(self.work), "shallow")
        subprocess.run(["git", "clone", "-q", "--depth", "1", "file://" + os.path.join(os.path.dirname(self.work), "hub"), shallow], check=True, capture_output=True)
        real = ready.git
        with mock.patch.object(ready, "ROOT", shallow), \
                mock.patch.object(ready, "git", lambda *w: real(*("1" if x == "300" else x for x in w))):
            ok, out = self.prepare()
        self.assertFalse(ok, out)
        self.assertIn("which is in main already", out)

    def test_a_conflict(self):
        self.commit("b", "another\n")
        self.git("push", "-q", "origin", "main")
        ok, out = self.prepare()
        self.assertFalse(ok)
        self.assertIn("conflict in b", out)


if __name__ == "__main__":
    unittest.main()
