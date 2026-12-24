"""Tests/pages/install.py: what the page checks need arrives, or the run fails and says that it was the install."""
import os, sys; sys.path.sort(key=lambda p: os.path.realpath(p) in (os.path.dirname(os.path.realpath(__file__)), os.getcwd()))   # Python's own modules first
import importlib.util
import io
import json
import subprocess
import tempfile
import time
import unittest
from contextlib import redirect_stdout
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
spec = importlib.util.spec_from_file_location("install", os.path.join(ROOT, "Tests", "pages", "install.py"))
install = importlib.util.module_from_spec(spec)
spec.loader.exec_module(install)

SIMULATED = """NOTE: This is only a simulation!
Inst gcc-14 [14.2.0-4ubuntu2~24.04.1] (14.2.0-4ubuntu2~24.04.2 Ubuntu:24.04/noble-updates [amd64]) []
Inst libwoff1 (1.0.2-2build1 Ubuntu:24.04/noble [amd64])
Inst libgtk-4-1 (4.14.5+ds-0ubuntu0.5 Ubuntu:24.04/noble-updates [amd64])
Conf libwoff1 (1.0.2-2build1 Ubuntu:24.04/noble [amd64])
"""


class Install(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.folder = folder.name
        for name, value in (("FAILED", os.path.join(self.folder, "results", "install-failed.json")), ("KEPT", os.path.join(self.folder, "kept")),
                            ("ENDS", time.time() + 600)):
            p = mock.patch.object(install, name, value)
            p.start()
            self.addCleanup(p.stop)

    def quietly(self, work, *more):
        out = io.StringIO()
        with redirect_stdout(out):
            result = work(*more)
        return result, out.getvalue()

    def test_what_the_machine_has_is_not_upgraded(self):
        self.assertEqual(install.new_packages(SIMULATED), (["libwoff1=1.0.2-2build1", "libgtk-4-1=4.14.5+ds-0ubuntu0.5"], 1))

    def test_an_install_that_fails_fails_the_job_and_says_so(self):
        summary = os.path.join(self.folder, "summary.md")
        with mock.patch.object(install, "run", side_effect=install.Failed("npm was stopped after its limit of 60 s")), \
                mock.patch.dict(os.environ, {"GITHUB_STEP_SUMMARY": summary, "GITHUB_JOB": "sizes", "GITHUB_RUN_ATTEMPT": "2"}):
            status, out = self.quietly(install.main)
        self.assertEqual(status, 1)
        words = "install failed, tests did not run: not a fault in the app or the tests"
        self.assertIn(f"::error::{words}. Playwright: npm was stopped", out)
        self.assertEqual(out.count("::notice::Playwright, try "), 3)
        with open(summary) as f:
            self.assertIn(words, f.read())
        with open(install.FAILED) as f:
            self.assertEqual({k: v for k, v in json.load(f).items() if k != "why"}, {"words": words, "job": "sizes", "attempt": 2})

    def test_the_last_try_counts_and_each_asks_its_server(self):
        asked = []

        def fetch(folder, names, server, limit):
            asked.append(server)
            raise install.Failed("slow")
        mirrors = os.path.join(self.folder, "mirrors.txt")
        with open(mirrors, "w") as f:
            f.write("http://near.example/ubuntu/\tpriority:1\nhttps://archive.ubuntu.com/ubuntu/\tpriority:2\n")
        with mock.patch.object(install, "NEAREST", mirrors), mock.patch.object(install, "fetch", fetch), mock.patch.object(install, "wanted", lambda folder: ["libwoff1"]):
            with self.assertRaisesRegex(install.Failed, "the system files: slow"):
                self.quietly(install.system_files)
        self.assertEqual(asked, ["near.example", "archive.ubuntu.com", "near.example"])
        with mock.patch.object(install, "NEAREST", os.path.join(self.folder, "none")):
            self.assertEqual(len({server for server, _ in install.servers()}), 2)

    def test_a_command_that_hangs_is_stopped_with_its_helpers(self):
        began, marker = time.time(), os.path.join(self.folder, "alive")
        with self.assertRaisesRegex(install.Failed, "sh was stopped after its limit of 1 s"):
            install.run(["sh", "-c", f"(sleep 3; touch {marker}) & sleep 60"], 1)
        self.assertLess(time.time() - began, 3)
        time.sleep(3)
        self.assertFalse(os.path.exists(marker), "a helper of the command lived on")

    def test_the_limit_of_it_all_cuts_the_limit_of_a_part(self):
        with mock.patch.object(install, "ENDS", time.time()), self.assertRaisesRegex(install.Failed, "limit of 1 s"):
            install.run(["sleep", "30"], 500)

    def test_a_command_that_fails_gives_its_last_words(self):
        with self.assertRaisesRegex(install.Failed, "sh ended with 3: no room left"):
            install.run(["sh", "-c", "echo no room left; exit 3"], 5)

    def test_the_kept_files_must_fit_this_machine(self):
        note = {"wanted": ["libwoff1", "libdrm2", "fonts-unifont"], "came": ["libwoff1", "libfoo"]}
        self.assertEqual(install.lacking(note, {"libdrm2", "fonts-unifont"}), [])
        self.assertEqual(install.lacking(note, {"libdrm2"}), ["fonts-unifont"])
        with self.assertRaisesRegex(install.Failed, "nothing is kept"):
            install.put_in_place()
        os.makedirs(install.KEPT)
        with open(os.path.join(install.KEPT, "packages.json"), "w") as f:
            json.dump(note, f)
        with mock.patch.object(install, "installed", lambda: {"libdrm2"}), self.assertRaisesRegex(install.Failed, "lacks what an earlier one had: fonts-unifont"):
            install.put_in_place()

    def test_it_ends_as_an_install_ends(self):
        # Without these three lists every page opens five times as slowly, and nothing says why.
        os.makedirs(install.KEPT)
        with open(os.path.join(install.KEPT, "packages.json"), "w") as f:
            json.dump({"wanted": ["libwoff1"], "came": ["libwoff1"]}, f)
        ran = []

        def run(command, limit, cwd=None, env=None):
            ran.append(" ".join(command))
            return ""
        with mock.patch.object(install, "run", run), mock.patch.object(install, "installed", set):
            self.quietly(install.put_in_place)
        order = [next(i for i, x in enumerate(ran) if word in x) for word in ("--skip-old-files", "ldconfig", "glib-compile-schemas", "gio-querymodules", "fc-cache", "starts.mjs")]
        self.assertEqual(order, sorted(order), ran)

    def test_a_webkit_that_does_not_start_fails_the_install(self):
        def run(command, limit, cwd=None, env=None):
            if command[0] == "node":
                raise install.Failed("node ended with 1: error while loading shared libraries")
            return ""
        with mock.patch.object(install, "run", run), mock.patch.object(install, "put_in_place", install.starts), \
                mock.patch.object(install, "wanted", lambda folder: []), mock.patch.object(install, "fetch", lambda *a: ([], [])), \
                mock.patch.object(install, "keep", lambda *a: None):
            status, out = self.quietly(install.main)
        self.assertEqual(status, 1)
        self.assertIn("error while loading shared libraries", out)

    def test_the_step_leaves_the_last_word_to_the_file(self):
        for name in ("quick.yml", "gate.yml"):
            with open(os.path.join(ROOT, ".github", "workflows", name)) as f:
                step = f.read().split("- name: Playwright, WebKit and its system files\n")[1].split("run:")[0]
            self.assertGreaterEqual(int(step.split("timeout-minutes:")[1].split()[0]) * 60, install.LONGEST + 60, name)

    def test_the_one_summary_names_it_and_stays_red(self):
        parts = os.path.join(self.folder, "parts", "quick-pages", "test-results")
        os.makedirs(parts)
        for attempt, there in ((1, True), (2, False)):
            with open(os.path.join(parts, "install-failed.json"), "w") as f:
                json.dump({"words": install.WORDS, "why": "the system files: slow", "job": "pages", "attempt": attempt}, f)
            p = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "test.py"), "quick", "--combine", os.path.join(self.folder, "parts"), "--out",
                                os.path.join(self.folder, "out")], capture_output=True, text=True, env={**os.environ, "GITHUB_RUN_ATTEMPT": "1", "GITHUB_STEP_SUMMARY": ""})
            self.assertEqual(p.returncode, 1, p.stdout)
            self.assertEqual(f"What stopped it: {install.WORDS}. Job pages: the system files: slow" in p.stdout, there, p.stdout)


if __name__ == "__main__":
    unittest.main()
