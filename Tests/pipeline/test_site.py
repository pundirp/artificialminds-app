"""The website's levels: a fault, a lost browser, a lost test and a test with no row all end in a failure."""
import contextlib
import importlib.util
import io
import json
import os
import re
import subprocess
import tempfile
import textwrap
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
        clean = {k: v for k, v in os.environ.items() if k not in ("GITHUB_STEP_SUMMARY", "AM_JOB_STARTED")}
        patch = mock.patch.dict(os.environ, clean, clear=True)
        patch.start()
        self.addCleanup(patch.stop)

    def put(self, path, text):
        path = os.path.join(self.root, path)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as f:
            f.write(text)

    def combine(self, parts, rows=None, *args):
        self.put("Tests/REGISTER.json", json.dumps({"levels": {"quick": {}, "gate": {}, "full": {}},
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
        self.assertEqual(self.note([{"engine": "webkit", "error": "it died", "all": [], "planned": []}, *clean[1:]])[0], "untested")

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
        os.chmod(os.path.join(folder, "bin", "gh"), 0o755)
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

    def test_a_failed_commit_stays_red_and_a_passed_one_ends_green(self):
        mark = {"site-mark.md": "words are cut\n"}
        code, out, _ = self.step("Say so", {"GITHUB_EVENT_NAME": "schedule", "PASSED": "", "FAILED": "true"}, mark)
        self.assertEqual(code, 1, out)
        self.assertIn("words are cut", out)
        code, out, read = self.step("Say so", {"GITHUB_EVENT_NAME": "schedule", "PASSED": "true", "FAILED": ""}, {})
        self.assertEqual((code, read("out")), (0, "go=false\n"), out)
        for event, failed in (("schedule", ""), ("workflow_dispatch", "true")):
            code, out, read = self.step("Say so", {"GITHUB_EVENT_NAME": event, "PASSED": "", "FAILED": failed}, mark)
            self.assertEqual((code, read("out")), (0, "go=true\n"), out)

    def test_a_failed_run_opens_one_issue_and_then_updates_it(self):
        name, files = "Open the issue of this commit, or bring it up to date", {"result/website/issue.md": "words are cut\n"}
        code, out, read = self.step(name, {"HAVE": ""}, files)
        self.assertEqual(code, 0, out)
        self.assertIn("repos/o/r/issues -f title=Website commit aaaaaaaaaaaa fails its tests", read("asked"))
        self.assertNotIn("PATCH", read("asked"))
        self.assertIn("words are cut", read("body.md"))
        code, out, read = self.step(name, {"HAVE": "7\n"}, files)
        self.assertEqual(code, 0, out)
        self.assertIn("-X PATCH repos/o/r/issues/7", read("asked"))
        self.assertEqual(len(read("asked").splitlines()), 2)
        code, out, read = self.step(name, {"HAVE": ""}, {"x": ""})
        self.assertEqual(code, 0, out)
        self.assertIn("ended before the results were joined", read("body.md"))

    def test_the_rules_find_a_token_that_may_write_more(self):
        self.put("Tests/site/a.mjs", "")
        with open(os.path.join(ROOT, ".github", "workflows", "site.yml"), encoding="utf-8") as f:
            text = f.read()
        for wrong in (text.replace("contents: read", "contents: write"), text + "\npermissions: write-all\n"):
            self.put(".github/workflows/site.yml", wrong)
            self.assertEqual([x[2] for x in rules.site_workflow(self.root)], ["its token may write issues in one job and nothing else"])


if __name__ == "__main__":
    unittest.main()
