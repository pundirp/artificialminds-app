"""The "looser than main" list: each way in which a branch once weakened a test, or could, shows in it. And ready.py."""
import importlib.util
import io
import json
import os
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

    def test_a_known_fault_of_the_website_that_reaches_further(self):
        t = Changed()
        t.json("Tests/site/known-faults.json", lambda d: d.append({**d[0], "key": "CUT another", "says": "waits"}))
        t.json("Tests/site/waiting.json", lambda d: d.append({"page": "*", "where": "main", "until": "x", "test": "site-menu"}))
        self.assertListed(t, "a known fault of the website added: ", "words of the website that may stay out of sight added: *, main", lines=2)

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
        commit = re.search(r"git push -f origin (\w{40}):refs/heads/ready/x\n", out)[1]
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

    def test_a_conflict(self):
        self.commit("b", "another\n")
        self.git("push", "-q", "origin", "main")
        ok, out = self.prepare()
        self.assertFalse(ok)
        self.assertIn("conflict in b", out)


if __name__ == "__main__":
    unittest.main()
