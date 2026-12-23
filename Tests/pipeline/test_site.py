"""The website's levels: a fault, a lost browser, a lost test and a test with no row all end in a failure."""
import contextlib
import importlib.util
import io
import json
import os
import re
import subprocess
import sys
import tempfile
import textwrap
import time
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def load(name, *path):
    spec = importlib.util.spec_from_file_location(name, os.path.join(ROOT, *path))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


runner, rules = load("runner", "tools", "test.py"), load("check_rules", "Tests", "pipeline", "check_rules.py")
ENGINES = ("webkit", "chromium", "firefox")


def row(id, **more):
    return {"id": id, "name": id, "area": "Website", "levels": ["site-quick", "site-full"], "devices": [], "kind": "site",
            "tests": [f"Tests/site/a.mjs#{id}"], **more}


def result(engine, **more):
    return {"engine": engine, "version": "1", "pages": 1, "jobs": 1, "seconds": 1, "all": ["site-a", "site-b"],
            "planned": ["site-a", "site-b"], "did": {"site-a": 1, "site-b": 1}, "each": {}, "faults": [], "known": [],
            "cured": [], "notes": [], "questions": [], "remarks": [], **more}


FAULT = {"id": "site-a", "page": "about/about.html", "says": "words are cut", "key": "CUT", "widths": [375], "engine": "webkit"}


class Site(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = folder.name
        clean = {k: v for k, v in os.environ.items() if k not in ("GITHUB_STEP_SUMMARY", "AM_JOB_STARTED", "GITHUB_ACTIONS")}
        patch = mock.patch.dict(os.environ, clean, clear=True)
        patch.start()
        self.addCleanup(patch.stop)

    def put(self, path, text):
        path = os.path.join(self.root, path)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as f:
            f.write(text)

    def combine(self, parts, rows=None, *args, levels=None):
        self.put("Tests/REGISTER.json", json.dumps({"levels": levels or {"quick": {}, "gate": {}, "full": {}},
                                                    "rows": rows or [row("site-a"), row("site-b")]}))
        with open(os.path.join(ROOT, "Tests", "site", "level.py"), encoding="utf-8") as f:
            self.put("Tests/site/level.py", f.read())
        for p in parts:
            self.put(f"parts/{p['engine']}-{p.get('part', 1)}/{p['engine']}.json", json.dumps(p))
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            status = runner.main(["site", "--combine", os.path.join(self.root, "parts"), *args], root=self.root)
        return status, out.getvalue()

    def test_three_clean_browsers_pass(self):
        status, out = self.combine([result(e) for e in ENGINES])
        self.assertEqual(status, 0, out)
        self.assertIn("2 to run, 2 ran, 2 passed", out)

    def test_a_fault_in_one_browser_fails_and_is_told(self):
        status, out = self.combine([result("webkit", faults=[FAULT]), result("chromium"), result("firefox")])
        self.assertEqual(status, 1)
        self.assertIn("about/about.html, 375, webkit: words are cut", out)

    def test_a_known_fault_is_told_and_passes(self):
        status, out = self.combine([result("webkit", known=[{**FAULT, "known": "since 2026-12-23: waits"}]), result("chromium"),
                                    result("firefox")])
        self.assertEqual(status, 0, out)
        self.assertIn("known: about/about.html, 375, webkit", out)

    def test_a_browser_that_left_no_result_fails(self):
        status, out = self.combine([result("webkit"), result("chromium")])
        self.assertEqual(status, 1)
        self.assertIn("Firefox (firefox) left no result", out)

    def test_two_machines_share_a_browser_and_one_that_is_silent_fails(self):
        rest = [result("chromium"), result("firefox")]
        one = result("webkit", part=1, of=2, planned=["site-a"], did={"site-a": 1})
        two = result("webkit", part=2, of=2, planned=["site-b"], did={"site-b": 1})
        self.assertEqual(self.combine([one, two, *rest])[0], 0)
        os.remove(os.path.join(self.root, "parts", "webkit-2", "webkit.json"))
        status, out = self.combine([one, *rest])
        self.assertEqual(status, 1)
        self.assertIn("ran on 2 machines and results came from 1", out)

    def test_a_browser_that_is_not_installed_fails(self):
        status, out = self.combine([result("webkit"), result("chromium"),
                                    {"engine": "firefox", "error": "the browser firefox is not installed", "all": [], "planned": []}])
        self.assertEqual(status, 1)
        self.assertIn("firefox is not installed", out)

    def test_a_test_that_looked_at_nothing_fails(self):
        status, out = self.combine([result("webkit", did={"site-a": 1}), result("chromium"), result("firefox")])
        self.assertEqual(status, 1)
        self.assertIn("it looked at nothing in Safari's engine", out)

    def test_a_row_whose_test_did_not_run_fails(self):
        parts = [result(e, planned=["site-a"], all=["site-a"]) for e in ENGINES]
        for level in ("full", "quick"):
            status, out = self.combine(parts, None, "--level", level)
            self.assertEqual(status, 1, level)
            self.assertIn("site-b: missing", out)

    def test_quick_leaves_out_what_belongs_to_other_pages_and_says_so(self):
        status, out = self.combine([result(e, planned=["site-a"]) for e in ENGINES[:2]], None, "--level", "quick")
        self.assertEqual(status, 0, out)
        self.assertIn("1 tests belong to pages that did not change", out)

    def test_a_row_for_some_browsers_is_asked_of_those_alone(self):
        rows = [row("site-a"), row("site-b", engines=["chromium"])]
        parts = [result("webkit", planned=["site-a"]), result("chromium"), result("firefox", planned=["site-a"])]
        self.assertEqual(self.combine(parts, rows)[0], 0)
        status, out = self.combine([result(e, planned=["site-a"]) for e in ENGINES], rows)
        self.assertEqual(status, 1)
        self.assertIn("site-b", out)
        status, out = self.combine(parts)                 # and a row for all three is not content with one
        self.assertEqual(status, 1)
        self.assertIn("it was not planned in Safari's engine", out)

    def test_the_budget_counts_on_github_and_not_on_a_persons_computer(self):
        slow = [result(e, began=time.time() - 5000) for e in ENGINES]
        levels = {"quick": {}, "gate": {}, "full": {}, "site-full": {"budget_seconds": 900}}
        for there, status in ((False, 0), (True, 1)):
            self.put("Tests/REGISTER.json", "")
            with mock.patch.dict(os.environ, {"GITHUB_ACTIONS": "true"} if there else {}):
                self.assertEqual(self.combine(slow, None, levels=levels)[0], status)

    def test_a_test_with_no_row_fails(self):
        status, out = self.combine([result(e) for e in ENGINES], [row("site-a")])
        self.assertEqual(status, 1)
        self.assertIn("no row in Tests/REGISTER.json: site-b", out)

    def test_a_folder_that_is_not_the_site_stops(self):
        self.combine([])
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            status = runner.main(["site", "--site", self.root], root=self.root)
        self.assertEqual(status, 2)
        self.assertIn("a copy of the website", out.getvalue())

    def test_the_rules_find_a_test_without_a_row_and_a_row_without_a_test(self):
        self.put("Tests/REGISTER.json", json.dumps({"rows": [row("site-a"), row("site-gone")]}))
        self.put("Tests/site/a.mjs", "test('site-a', {}, f);\ntest('site-new', {}, f);\n")
        breaks = [f"{where}: {what}" for _, where, what in rules.site_tests(self.root)]
        self.assertEqual(breaks, ["site-new: this test has no row in Tests/REGISTER.json", "site-gone: its test is not in the tree"])

    def test_the_rules_find_a_browser_taken_out_of_the_workflow(self):
        self.put("Tests/site/a.mjs", "")
        with open(os.path.join(ROOT, ".github", "workflows", "site.yml"), encoding="utf-8") as f:
            text = f.read()
        self.put(".github/workflows/site.yml", text)
        self.assertEqual(list(rules.site_workflow(self.root)), [])
        self.put(".github/workflows/site.yml", text.replace("[webkit, chromium, firefox]", "[chromium]"))
        self.assertEqual([x[2] for x in rules.site_workflow(self.root)], ["it does not run in the three browsers"])

    def note(self, parts):
        out = os.path.join(self.root, "artifacts", "test-results")
        self.combine(parts)
        with open(os.path.join(out, "site-state.txt"), encoding="utf-8") as f, open(os.path.join(out, "issue.md"), encoding="utf-8") as g:
            return f.read().strip(), g.read()

    def test_a_commit_is_noted_as_passed_failed_or_untested(self):
        clean = [result(e) for e in ENGINES]
        self.assertEqual(self.note(clean)[0], "passed")
        state, text = self.note([result("webkit", faults=[{**FAULT, "says": "words are cut @someone"}]), *clean[1:]])
        self.assertEqual(state, "failed")
        self.assertIn("about/about.html, 375, webkit: words are cut", text)
        self.assertNotIn("@someone", text)
        self.assertEqual(self.note([{"engine": "webkit", "error": "it died", "all": [], "planned": []}, *clean[1:]])[0], "lost")

    def step(self, name, env, files):
        """Runs a step of site.yml in a folder of its own, with a gh that writes down what it is asked."""
        with open(os.path.join(ROOT, ".github", "workflows", "site.yml"), encoding="utf-8") as f:
            text = f.read()
        script = textwrap.dedent(re.search(r"- name: " + name + r"\n.*?run: \|\n((?: {10}[^\n]*\n|\n)+)", text, re.S)[1])
        folder = tempfile.mkdtemp(dir=self.root)
        for path, words in {**files, "bin/gh": "#!/bin/bash\necho \"$@\" >> \"$PWD/asked\"\n[[ \"$*\" == *--paginate* ]] && echo -n \"$HAVE\"\nexit 0\n"}.items():
            os.makedirs(os.path.dirname(os.path.join(folder, path)), exist_ok=True)
            with open(os.path.join(folder, path), "w", encoding="utf-8") as f:
                f.write(words)
        for tool in os.listdir(os.path.join(folder, "bin")):
            os.chmod(os.path.join(folder, "bin", tool), 0o755)
        env = {"PATH": os.path.join(folder, "bin") + ":" + os.environ["PATH"], "GITHUB_STEP_SUMMARY": folder + "/sum",
               "GITHUB_OUTPUT": folder + "/out", "GITHUB_REPOSITORY": "o/r", "COMMIT": "a" * 40, "RUN": "the-run", **env}
        p = subprocess.run(["bash", "-e", "-o", "pipefail", "-c", script], cwd=folder, env=env, capture_output=True, text=True)

        def read(name):
            path = os.path.join(folder, name)
            if not os.path.exists(path):
                return ""
            with open(path, encoding="utf-8") as f:
                return f.read()
        return p.returncode, p.stdout + p.stderr, read

    def test_a_push_tests_the_pinned_commit_and_the_timer_the_newest(self):
        pin, new, git = "c" * 40, "d" * 40, "#!/bin/bash\necho \"$NEW HEAD\" | tr ' ' '\\t'\n"

        def picked(event, typed="", pinned=pin + "\n"):
            code, out, read = self.step("The commit of the website to test", {"GITHUB_EVENT_NAME": event, "TYPED": typed, "TESTS": "t", "NEW": new, "SITE": "x"},
                                        {"Tests/site/pinned.txt": pinned, "bin/git": git})
            return read("out").split("\n")[0].removeprefix("commit=") if code == 0 else "stopped"
        self.assertEqual(picked("push"), pin)
        self.assertEqual(picked("schedule"), new)
        self.assertEqual(picked("workflow_dispatch"), new)
        self.assertEqual(picked("workflow_dispatch", "e" * 40), "e" * 40)
        self.assertEqual(picked("workflow_dispatch", "main; ls"), "stopped")
        self.assertEqual(picked("push", pinned=""), "stopped")

    def test_a_failed_commit_stays_red_and_a_passed_one_ends_green(self):
        mark = {"site-mark.md": "words are cut\n"}
        code, out, _ = self.step("Say so", {"GITHUB_EVENT_NAME": "schedule", "PASSED": "", "FAILED": "true"}, mark)
        self.assertEqual(code, 1, out)
        self.assertIn("words are cut", out)
        code, out, read = self.step("Say so", {"GITHUB_EVENT_NAME": "schedule", "PASSED": "true", "FAILED": ""}, {})
        self.assertEqual((code, read("out")), (0, "go=false\n"), out)
        code, out, _ = self.step("Say so", {"GITHUB_EVENT_NAME": "schedule", "PASSED": "true", "FAILED": "true"}, mark)
        self.assertEqual(code, 1, "a commit with both notes must stay red: " + out)
        self.assertIn("Another run of the same commit passed", out)
        for event, failed in (("schedule", ""), ("workflow_dispatch", "true")):
            code, out, read = self.step("Say so", {"GITHUB_EVENT_NAME": event, "PASSED": "", "FAILED": failed}, mark)
            self.assertEqual((code, read("out")), (0, "go=true\n"), out)

    def issue(self, state, issues, commit="b" * 40, faults="words are cut @someone\n"):
        """Runs issue.py against a stand-in for GitHub that holds a list of issues, and gives back that list."""
        folder = tempfile.mkdtemp(dir=self.root)
        store = os.path.join(folder, "store.json")
        with open(store, "w", encoding="utf-8") as f:
            json.dump(issues, f)
        with open(os.path.join(folder, "issue.md"), "w", encoding="utf-8") as f:
            f.write(faults)
        os.makedirs(os.path.join(folder, "bin"))
        with open(os.path.join(folder, "bin", "gh"), "w", encoding="utf-8") as f:
            f.write(f"#!{sys.executable}\nSTORE = {store!r}\n" + textwrap.dedent("""
                import json, sys
                a, all = sys.argv[2:], json.load(open(STORE))
                if a[0] == "--paginate":
                    [print(json.dumps({"number": i["number"], "body": i["body"]})) for i in all if i["state"] == "open"]
                else:
                    data, last = json.load(sys.stdin), a[2].split("/")
                    if last[-1] == "issues":
                        all.append({"number": len(all) + 1, "state": "open", "comments": [], **data}); print(json.dumps(all[-1]))
                    elif last[-1] == "comments":
                        all[int(last[-2]) - 1]["comments"].append(data["body"])
                    else:
                        all[int(last[-1]) - 1].update(data)
                json.dump(all, open(STORE, "w"))
                """))
        for tool in os.listdir(os.path.join(folder, "bin")):
            os.chmod(os.path.join(folder, "bin", tool), 0o755)
        env = {"PATH": os.path.join(folder, "bin") + ":" + os.environ["PATH"], "GITHUB_REPOSITORY": "o/r"}
        p = subprocess.run([sys.executable, os.path.join(ROOT, "Tests", "site", "issue.py"), state, "--commit", commit, "--run",
                            "the-run", "--faults", os.path.join(folder, "issue.md")], env=env, capture_output=True, text=True)
        self.assertEqual(p.returncode, 0, p.stdout + p.stderr)
        with open(store, encoding="utf-8") as f:
            return json.load(f)

    def test_a_lasting_fault_has_one_issue_which_closes_when_a_commit_passes(self):
        other = {"number": 1, "state": "open", "body": "somebody's own issue", "comments": []}
        issues = self.issue("failed", [other])
        self.assertEqual(len(issues), 2)
        self.assertIn("words are cut", issues[1]["body"])
        self.assertNotIn("@someone", issues[1]["body"])
        for commit in ("c" * 40, "d" * 40):               # two more commits of the website, both red
            issues = self.issue("failed", issues, commit)
        self.assertEqual([i["state"] for i in issues], ["open", "open"])
        self.assertIn("Now: website commit dddddddddddd", issues[1]["body"])
        self.assertRegex(issues[1]["body"], "Red since .* website commit bbbbbbbbbbbb")
        issues = self.issue("passed", issues, "e" * 40)
        self.assertEqual([i["state"] for i in issues], ["open", "closed"])
        self.assertIn("eeeeeeeeeeee of the website passes", issues[1]["comments"][-1])
        self.assertEqual(self.issue("passed", issues), issues)                       # a green day says nothing twice
        issues = self.issue("failed", issues, "f" * 40)                              # the next fault has an issue of its own
        self.assertEqual([i["state"] for i in issues], ["open", "closed", "open"])

    def test_a_second_open_issue_is_closed_as_a_double(self):
        issues = self.issue("failed", [])
        issues.append({**issues[0], "number": 2})
        issues = self.issue("untested", issues)
        self.assertEqual([i["state"] for i in issues], ["open", "closed"])
        self.assertEqual(issues[0]["title"], "The website could not be tested")

    def lay(self, over, deleted=None):
        """The site to be, from a small published site with `over` laid on it: (what changed, the folder)."""
        pre = load("prepublish", "Tests", "site", "prepublish.py")
        page = "<p>{}</p><!-- site-menu begin (stamped) -->{}<!-- site-menu end -->"
        base, overlay, to = (tempfile.mkdtemp(dir=self.root) for _ in range(3))
        for folder, files in ((base, {"index.html": page.format("home", "menu"), "a/b.html": page.format("b", "menu"), "a/s.css": "p{}", ".git/HEAD": "x"}), (overlay, over)):
            for f, words in files.items():
                os.makedirs(os.path.dirname(os.path.join(folder, f)), exist_ok=True)
                with open(os.path.join(folder, f), "w", encoding="utf-8") as g:
                    g.write(words)
        gone = None
        if deleted is not None:
            gone = os.path.join(self.root, "deleted.txt")
            with open(gone, "w", encoding="utf-8") as g:
                g.write(deleted)
        return pre, page, lambda: pre.build(base, overlay, gone, to), to

    def test_before_a_publish_the_changed_files_lie_over_the_published_site(self):
        _, page, build, to = self.lay({})
        same = {"a/b.html": page.format("b", "menu")}
        menu = {"a/b.html": page.format("b", "another menu")}
        words = {"a/b.html": page.format("other words", "menu"), "new.html": "new"}
        self.assertEqual(self.lay({**same, **words})[2](), ["a/b.html", "new.html"])
        self.assertEqual(self.lay(menu)[2](), ["S a/b.html"])                       # stamped alone
        pre, _, build, to = self.lay(words, "a/s.css\n")
        self.assertEqual(build(), ["a/b.html", "new.html", "D a/s.css"])
        self.assertFalse(os.path.exists(os.path.join(to, "a", "s.css")) or os.path.exists(os.path.join(to, ".git")))
        for over, gone, says in ((same, None, "nothing changed"), ({}, None, "nothing changed"), (words, "a/none.css", "not in the site"),
                                 (words, "../../secret", "not in the site"), ({"A/B.html": "x"}, None, "capitals")):
            pre, _, build, _ = self.lay(over, gone)
            with self.assertRaisesRegex(pre.Stop, says):
                build()

    def test_before_a_publish_the_summary_is_short_and_says_pass_or_fail_first(self):
        pre = self.lay({})[0]
        many = [result(e, faults=[{**FAULT, "page": f"p{i}.html", "engine": e} for i in range(30)]) for e in ENGINES[:2]]
        lines = pre.faults_of(many)
        self.assertEqual(len(lines), 30)
        self.assertEqual(lines[0], "p0.html, 375, Safari's engine and Chrome's engine: words are cut")
        a = mock.Mock(out=self.root, base="nowhere", overlay="nowhere", deleted=None)
        for check, code, first in (((1, ["FAIL: 30 faults.", *lines]), 1, "FAIL"), ((0, ["PASS: 1 changed file(s)"]), 0, "PASS"), (pre.Stop("no browser"), 2, "FAIL: the test could not run: no browser")):
            out = io.StringIO()
            with mock.patch.object(pre, "check", side_effect=[check]), contextlib.redirect_stdout(out):
                self.assertEqual(pre.run(a, self.root), code)
            said = out.getvalue().splitlines()
            self.assertTrue(said[0].startswith(first), said[0])
            self.assertLessEqual(len(said), 15)
            self.assertRegex(said[-1], r"It took \d+ seconds")

    def test_the_known_faults_that_let_more_through_are_named(self):
        diff = load("known_faults_diff", "Tests", "site", "known_faults_diff.py")
        one = {"id": "site-a", "page": "a.html", "key": "CUT", "widths": [375], "engines": ["webkit"], "date": "2026-12-23", "says": "cut", "by": 4}
        key, wide, words = lambda r: (r["id"], r["key"], r.get("by")), ("widths", "engines"), lambda r: r["says"]
        look = lambda old, new: list(diff.compare(old, new, key, wide, words))
        self.assertEqual(look([one], [one]), [])
        self.assertEqual(look([], [one]), [(True, "ADDED    cut")])
        self.assertEqual(look([one], []), [(False, "removed  cut")])
        self.assertEqual(look([one], [{**one, "widths": [375, 768]}]), [(True, "WIDENED  cut: widths 768")])
        self.assertTrue(any(x for x, _ in look([one], [{**one, "by": 40}])))                   # a larger size is a new row

    def test_the_rules_find_a_token_that_may_write_more(self):
        self.put("Tests/site/a.mjs", "")
        with open(os.path.join(ROOT, ".github", "workflows", "site.yml"), encoding="utf-8") as f:
            text = f.read()
        for wrong in (text.replace("contents: read", "contents: write", 1), text + "\npermissions: write-all\n"):
            self.put(".github/workflows/site.yml", wrong)
            self.assertEqual([x[2] for x in rules.site_workflow(self.root)], ["its token may write issues in one job and nothing else"])


if __name__ == "__main__":
    unittest.main()
