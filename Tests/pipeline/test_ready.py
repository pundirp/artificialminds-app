"""ready.py: main takes a tested commit alone, no test gets in unasked, and a changed test is read by a second agent."""
import importlib.util
import io
import json
import os
import re
import shutil
import subprocess
import tempfile
import unittest
import zipfile
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
spec = importlib.util.spec_from_file_location("ready", os.path.join(ROOT, "tools", "ready.py"))
ready = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ready)
HEAD, MAIN = "a" * 40, "b" * 40


class Repository(unittest.TestCase):
    """A small repository of its own, with a remote beside it."""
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


class Refusals(Repository):
    """What a branch may not do to the tree, on a real commit: each refusal once, and once the way that is allowed."""
    SAYS = "2026-12-25 | a fixer | {} | {} | because\n"

    def setUp(self):
        super().setUp()
        self.tests = {"testOne": "gate", "testTwo": "full"}
        self.save(self.write)
        self.main = self.git("rev-parse", "HEAD")

    def put(self, path, text, more=False):
        os.makedirs(os.path.dirname(os.path.join(self.work, path)), exist_ok=True)
        with open(os.path.join(self.work, path), "a" if more else "w") as f:
            f.write(text)

    def write(self, extra=(), gate=("one",), budget=960):
        """A tree of one area: a behaviour for each test, named one, two, and so on."""
        def b(name, level, **more):
            return {"id": name[4:].lower(), "says": name, "tests": [{"level": level, "kind": "screen", "test": "UITests/Behaviours/ATests/" + name, "places": ["iPhone SE"]}], **more}
        self.put("UITests/Behaviours/ATests.swift", "final class ATests: FingerCase {\n" + "".join(f"    func {n}() {{ }}\n" for n in self.tests) + "}\n")
        self.put("Tests/tree/app/a.json", json.dumps({"product": "app", "area": "A", "behaviours": [b(n, l) for n, l in self.tests.items()] + list(extra)}))
        self.put("Tests/tree/checks.json", json.dumps({"levels": {"gate": {"budget_seconds": budget}}, "checks": []}))
        self.put("Tests/tree/GATE.txt", "".join(g + "\n" for g in gate))
        if not os.path.exists(os.path.join(self.work, ready.DECISIONS)):
            self.put(ready.DECISIONS, "# Decisions\n")

    def text(self, path):
        with open(os.path.join(self.work, path)) as f:
            return f.read()

    def save(self, *does):
        for do in does:
            do()
        self.git("add", ".")
        self.git("commit", "-q", "--allow-empty", "-m", "x")

    def changed(self):
        self.save()
        return ready.tests_changed(self.git("rev-parse", "HEAD"), self.main)

    def says(self, *lines):
        self.put(ready.DECISIONS, "".join(self.SAYS.format(*x) for x in lines), more=True)

    def test_a_stronger_test_is_read_and_not_refused(self):
        self.assertEqual(self.changed(), ([], []))
        self.put("UITests/Behaviours/ATests.swift", "// stronger\n", more=True)
        self.assertEqual(self.changed(), ([], ["M UITests/Behaviours/ATests.swift"]))

    def test_a_test_with_no_behaviour(self):
        self.put("UITests/Behaviours/BTests.swift", "final class BTests: FingerCase {\n    func testMore() { }\n}\n")
        self.assertIn("BTests/testMore hangs under no behaviour", " ".join(self.changed()[0]))

    def test_a_second_test_at_one_level(self):
        self.put("UITests/Behaviours/BTests.swift", "final class BTests: FingerCase {\n    func testMore() { }\n}\n")
        with open(os.path.join(self.work, "Tests/tree/app/a.json")) as f:
            area = json.load(f)
        area["behaviours"][1]["tests"].append({**area["behaviours"][1]["tests"][0], "test": "UITests/Behaviours/BTests/testMore"})
        self.put("Tests/tree/app/a.json", json.dumps(area))
        self.assertIn("two: 2 tests at the level full", " ".join(self.changed()[0]))

    def test_a_gate_test_that_is_not_on_the_list(self):
        self.tests["testTwo"] = "gate"
        self.write()
        self.assertIn("two: it has a test in the gate and is not in GATE.txt", " ".join(self.changed()[0]))

    def test_the_gate_changes_with_a_decision_alone(self):
        self.tests = {"testOne": "full", "testTwo": "gate"}
        self.write(gate=("two",))
        no = " ".join(self.changed()[0])
        self.assertIn("one left the gate, and no new line", no)
        self.assertIn("two entered the gate, and no new line", no)
        self.says(("two", "NEW"))                                       # it does not speak of the gate
        self.assertEqual(len(self.changed()[0]), 2)
        self.says(("one", "OUT of the gate"), ("two", "NEW in the gate"))
        self.assertEqual(self.changed()[0], [])

    def test_a_new_behaviour_needs_a_line_and_one_may_wait(self):
        self.tests.update(testThree="full", testFour="full")
        self.write()
        self.assertIn("three is a new behaviour, and no new line", " ".join(self.changed()[0]))
        self.says(("three", "WAITING"), ("four", "NEW"))
        self.assertEqual(self.changed()[0], [])
        self.says(("four", "WAITING"))
        self.assertIn("2 tests wait for the steward", " ".join(self.changed()[0]))

    def test_a_larger_budget_is_the_owners(self):
        self.write(budget=1200)
        self.assertIn("the gate level's budget_seconds grew from 960 to 1200, and no new line", " ".join(self.changed()[0]))
        self.says(("gate", "budget, owner approved"))
        self.assertEqual(self.changed()[0], [])
        self.write(budget=900)
        self.assertEqual(self.changed()[0], [])

    def test_what_went_stands_first_in_the_list(self):
        del self.tests["testTwo"]
        self.write()
        self.assertIn("two is no behaviour any more, and no new line", " ".join(self.changed()[0]))
        self.says(("two", "OUT"))
        no, read = self.changed()
        self.assertEqual((no, read[:2]), ([], ["GONE: ATests/testTwo", "GONE: UITests/Behaviours/ATests/testTwo on iPhone SE"]))

    def test_a_mark_that_excuses_a_red_test_is_named_with_its_reason(self):
        self.put("Tests/tree/app/a.json", self.text("Tests/tree/app/a.json").replace(
            '"places": ["iPhone SE"]}]}]', '"places": ["iPhone SE"], "waiting": {"why": "the app waits", "at": ["iPhone SE"], "says": "too high"}}]}]'))
        no, read = self.changed()
        self.assertIn("two may be red now, and no new line", " ".join(no))
        self.assertEqual(read[0], "MAY BE RED: UITests/Behaviours/ATests/testTwo on iPhone SE, when it says 'too high'. The reason given: the app waits")
        self.says(("two", "a mark"))
        self.assertEqual(self.changed()[0], [])

    def test_what_a_check_must_show_and_what_the_app_tells_the_tests(self):
        def check(**more):
            self.put("Tests/tree/checks.json", json.dumps({"levels": {"gate": {"budget_seconds": 960, "flaky_limit": 2, **more.pop("gate", {})}}, "checks": [
                {"id": "c", "says": "c", "level": "quick", "kind": "check", "run": ["true"], **more}]}))
        check(must_print="^PASS", at_least=9)
        self.save()
        self.main = self.git("rev-parse", "HEAD")
        check(must_print="", gate={"flaky_limit": 20})
        self.put("App/Support/TestSwitch.swift", "enum TestSwitch { static let uiTesting = true }\n")
        self.put("App/A.swift", "let words = 1\n")
        self.put("tools/install-xcodegen.sh", "true\n")
        no, read = self.changed()
        self.assertEqual(len(no), 1, no)
        self.assertIn("flaky_limit grew from 2 to 20, and no new line", no[0])
        self.assertTrue(read[0].startswith("OTHER PROOF: the check c had to show ('^PASS', 9, [])"), read)
        self.assertIn("App/Support/TestSwitch.swift: what the app tells the tests", read)
        self.assertIn("A tools/install-xcodegen.sh", read)
        self.assertNotIn("App/A.swift", " ".join(read))

    def test_a_tree_that_cannot_be_read(self):
        self.put("Tests/tree/checks.json", "{")
        self.assertIn("cannot be read", self.changed()[0][0])

    def test_the_first_merge_has_nothing_to_compare_with(self):
        self.main = self.git("rev-parse", "HEAD~1")
        self.assertEqual(self.changed()[0], [])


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

    def judge(self, read=(), refused=()):
        ok, lines = ready.judge("fable/x", self.found, self.ask, lambda h, m: (refused, read))
        return ok, "\n".join(lines)

    def test_ready_prints_the_line_that_moves_main_to_the_tested_commit(self):
        ok, out = self.judge()
        self.assertTrue(ok, out)
        self.assertTrue(out.startswith("READY: ready/x aaaaaaaa"))
        self.assertIn("No file of the tests changed", out)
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

    def test_what_changed_in_the_tests_needs_a_reader(self):
        read = ["GONE: ATests/testOne", "M Tests/a.py"]
        ok, out = self.judge(read)
        self.assertFalse(ok)
        self.assertIn("nobody has read them", out)
        self.assertIn("GONE: ATests/testOne", out)
        self.found["message"] = "Merge fable/x\n\nTests changed: 3, read by Duet\n"
        self.assertIn("Duet read 3", self.judge(read)[1])
        self.found["message"] = "Merge fable/x\n\nTests changed: 2, read by Duet\n"
        ok, out = self.judge(read)
        self.assertTrue(ok, out)
        self.assertIn("were read by Duet", out)
        self.assertIn("REFUSED: x", self.judge(read, ["x"])[1])


class Prepare(Repository):
    """prepare() on that repository."""
    def prepare(self, reader="", read=(), refused=()):
        ok, lines = ready.prepare("fable/x", reader, lambda h, m: (refused, read))
        return ok, "\n".join(lines)

    def test_one_merge_commit_of_main_and_the_branch(self):
        ok, out = self.prepare()
        self.assertTrue(ok, out)
        commit = re.search(r"git push origin (\w{40}):refs/heads/ready/x\n", out)[1]
        self.assertEqual(self.git("log", "-1", "--format=%P", commit).split(), [self.git("rev-parse", b) for b in ("main", "fable/x")])
        self.assertEqual(self.git("ls-tree", "--name-only", commit).split(), ["a", "b", "c"])
        self.assertIn("No file of the tests changed.", self.git("log", "-1", "--format=%B", commit))
        self.assertEqual(self.git("status", "--short"), "")

    def test_nothing_is_made_until_the_changes_are_read(self):
        ok, out = self.prepare(read=["M Tests/a.py"])
        self.assertFalse(ok)
        self.assertIn("a second agent reads this list first", out)
        self.assertIn("M Tests/a.py", out)
        self.assertNotIn("git push", out)
        ok, out = self.prepare("Duet", ["M Tests/a.py"])
        self.assertTrue(ok, out)
        commit = re.search(r"origin (\w{40}):", out)[1]
        self.assertEqual(ready.signed(self.git("log", "-1", "--format=%B", commit)), (1, "Duet"))

    def test_a_refusal_holds_for_a_reader_too(self):
        ok, out = self.prepare("Duet", ["M Tests/a.py"], ["x: 2 tests at the level full"])
        self.assertFalse(ok)
        self.assertIn("REFUSED: x: 2 tests at the level full", out)
        self.assertNotIn("git push", out)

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
