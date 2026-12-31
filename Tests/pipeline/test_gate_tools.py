"""The tools of the gate's jobs: the joined tree, the questions to GitHub, the build for Apple, the pictures."""
import contextlib
import importlib.util
import io
import json
import os
import plistlib
import re
import subprocess
import sys
import tempfile
import unittest
import zipfile
from unittest import mock

import scan_log

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def tool(name):
    spec = importlib.util.spec_from_file_location(name, os.path.join(ROOT, "Tests", "gate", name + ".py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


join_main, ask_github, release_build, pictures, stalls, crashes = (tool(n) for n in ("join_main", "ask_github", "release_build", "pictures", "stalls", "crashes"))


class Folder(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = folder.name

    def put(self, path, data):
        full = os.path.join(self.root, path)
        os.makedirs(os.path.dirname(full), exist_ok=True)
        with open(full, "wb") as f:
            f.write(data if isinstance(data, bytes) else data.encode())
        return full


class JoinMain(Folder):
    def git(self, *words, cwd=None):
        p = subprocess.run(["git", "-c", "user.name=t", "-c", "user.email=t@invalid", "-c", "commit.gpgsign=false", *words], cwd=cwd or self.repo, capture_output=True, text=True)
        self.assertEqual(p.returncode, 0, p.stderr)
        return p.stdout.strip()

    def commit(self, name, text):
        self.put("repo/" + name, text)
        self.git("add", ".")
        self.git("commit", "-q", "-m", name)
        return self.git("rev-parse", "HEAD")

    def setUp(self):
        super().setUp()
        self.repo = os.path.join(self.root, "repo")
        os.makedirs(self.repo)
        self.git("init", "-q", "-b", "main")
        self.git("config", "uploadpack.allowFilter", "true")
        self.git("config", "uploadpack.allowAnySHA1InWant", "true")
        self.first = self.commit("a", "1\n")
        self.git("checkout", "-q", "-b", "work")
        self.head = self.commit("b", "work\n")
        self.git("checkout", "-q", "main")
        self.url = "file://" + self.repo
        self.n = 0

    def plan(self, ref, name=""):
        self.n += 1
        return join_main.plan(ref, os.path.join(self.root, f"plan{self.n}"), self.url, name)

    def test_a_ready_commit_must_hold_the_newest_main(self):
        self.assertEqual(self.plan(self.head, "ready/work"), (self.head, self.first, False, []))
        self.commit("c", "main\n")
        with self.assertRaisesRegex(join_main.Refused, "main has moved to"):
            self.plan(self.head, "ready/work")

    def test_a_branch_that_holds_main_is_tested_as_it_is(self):
        self.assertEqual(self.plan("work"), (self.head, self.first, False, []))
        self.assertEqual(self.plan(self.head), (self.head, self.first, False, []))

    def test_a_branch_behind_main_is_joined_and_a_commit_of_main_is_not(self):
        newest = self.commit("c", "main\n")
        self.assertEqual(self.plan("work"), (self.head, newest, True, []))
        self.assertEqual(self.plan(self.first), (self.first, newest, False, []))
        copy = os.path.join(self.root, "copy")
        self.git("clone", "-q", "--depth", "1", "-b", "work", self.url, copy)
        join_main.join(newest, copy, self.url)
        self.assertTrue(os.path.exists(os.path.join(copy, "b")) and os.path.exists(os.path.join(copy, "c")))

    def test_a_conflict_names_the_file(self):
        newest = self.commit("b", "another\n")
        head, main, needed, conflicts = self.plan("work")
        self.assertEqual([x for x in conflicts if x], ["b"])
        copy = os.path.join(self.root, "copy")
        self.git("clone", "-q", "--depth", "1", "-b", "work", self.url, copy)
        with self.assertRaises(join_main.Refused):
            join_main.join(newest, copy, self.url)

    def test_what_is_no_commit_of_this_repository_is_refused(self):
        self.git("checkout", "-q", "--detach")
        stray = self.commit("d", "a stranger's\n")
        self.git("checkout", "-q", "main")
        for ref in ("refs/pull/1/head", "--upload-pack=x", "a..b", "$(id)", "a b", "", "nosuch", self.head[:8], stray):
            with self.subTest(ref):
                with self.assertRaises(join_main.Refused):
                    self.plan(ref)

    def test_the_trouble_reaches_the_summary(self):
        out = os.path.join(self.root, "out.txt")
        with mock.patch.dict(os.environ, {"GITHUB_OUTPUT": out, "RUNNER_TEMP": self.root}), contextlib.redirect_stdout(io.StringIO()) as said, \
                mock.patch.object(join_main, "plan", return_value=("a" * 40, "b" * 40, True, ["App/A.swift"])):
            self.assertEqual(join_main.main(["--plan", "work", "work"]), 1)
        with open(out) as f:
            self.assertIn("trouble=The branch does not join the newest main (bbbbbbbb) without a conflict in App/A.swift", f.read())
        self.assertIn("::error::", said.getvalue())


def zipped(**files):
    buffer = io.BytesIO()
    with zipfile.ZipFile(buffer, "w") as z:
        for name, data in files.items():
            z.writestr(name.replace("__", "."), data)
    return buffer.getvalue()


class AskGithub(unittest.TestCase):
    def test_a_job_that_no_machine_took(self):
        answer = {"jobs": [{"name": "Screen tests", "conclusion": "cancelled", "runner_name": "", "status": "completed", "steps": []},
                           {"name": "Merge gate", "conclusion": None, "runner_name": "x", "status": "in_progress"}]}
        self.assertEqual(ask_github.jobs("o/r", 1, lambda p: answer), [{"name": "Screen tests", "conclusion": "cancelled", "runner": False, "steps": []}])


class ScanRun(unittest.TestCase):
    PATH = ("/" + "Users/someone/work").encode()

    def scan(self, logs, artifacts=None, jobs=None):
        jobs = jobs or [{"id": i, "name": f"job{i}", "status": "completed", "conclusion": "cancelled", "runner_name": "am-mac"} for i in logs]

        def ask(path):
            if path.endswith("/logs"):
                return logs[int(path.split("/")[-2])]
            if path.endswith("/zip"):
                return artifacts[path.split("/")[-2]]
            if "/jobs" in path:
                self.assertIn("filter=all", path)               # the attempts before a rerun too
                return json.dumps({"jobs": jobs}).encode()
            return json.dumps({"artifacts": [{"id": a, "name": a, "expired": False} for a in artifacts or {}]}).encode()
        with contextlib.redirect_stdout(io.StringIO()):
            return scan_log.scan_run(1, ask)

    def test_a_cancelled_job_is_searched(self):
        self.assertEqual(self.scan({1: b"fine\n"})[1], [])
        bad = self.scan({1: b"fine\n", 2: b"fine\nin " + self.PATH + b"\n"})[1]
        self.assertEqual(bad, ["job 'job2' (cancelled) line 2: a home folder path"])

    def test_every_uploaded_file_is_searched_and_its_name(self):
        self.assertEqual(self.scan({1: b"x"}, {"a": zipped(p__png=b"\x89PNG" + self.PATH)})[1], ["artifact a (a), p.png line 2: a home folder path"])
        self.assertEqual(len(self.scan({1: b"x"}, {"a": b"no zip"})[1]), 1)

    def test_a_log_that_cannot_be_read_is_no_pass(self):
        self.assertIn("was not searched", self.scan({1: None})[1][0])
        waiting = [{"id": 1, "name": "mac", "status": "completed", "conclusion": "cancelled", "runner_name": ""}]
        self.assertEqual(self.scan({1: None}, jobs=waiting)[1], [])          # no machine took it: there is nothing to read

    def test_other_marks(self):
        self.assertEqual(scan_log.scan_bytes(b"Machine name: 'am-mac-2'\n/" + b"Users/runner/work"), [])
        self.assertEqual(scan_log.scan_bytes(b"Machine name: 'am-mac-3'\n"), [])
        for name in (b"am-mac-4", b"am-mac-33", b"somebodys-mac"):
            self.assertNotEqual(scan_log.scan_bytes(b"Machine name: '" + name + b"'\n"), [], name)
        self.assertEqual(len(scan_log.scan_bytes(b"Machine name: 'Somebodys-Mac'\nat /private/var/" + b"folders/x")), 2)


class ReleaseBuild(Folder):
    PROGRAM = b"\xcf\xfa\xed\xfe" + b"\0" * 20

    def app(self, main=b"code", icon="Gloss", pad="Gloss"):
        app = os.path.join(self.root, "A.app")
        self.put("A.app/ArtificialMinds", self.PROGRAM + main)
        self.put("A.app/" + release_build.WIDGET + "/TodaysPictureWidget", self.PROGRAM)
        self.put("A.app/Info.plist", plistlib.dumps({key: {"CFBundlePrimaryIcon": {"CFBundleIconName": name}} if name else {}
                                                        for key, name in (("CFBundleIcons", icon), ("CFBundleIcons~ipad", pad))}))
        self.put("A.app/" + release_build.WIDGET + "/Info.plist", plistlib.dumps({"NSExtension": {"NSExtensionPointIdentifier": "w"}}))
        self.put("A.app/Assets.car", b"x")
        for name in ("posters.json", "Assets.car"):
            self.put("A.app/" + release_build.WIDGET + "/" + name, b"x")
        return app

    def look(self, app):
        with contextlib.redirect_stdout(io.StringIO()) as out:
            return release_build.main(["--app", app]), out.getvalue()

    def test_a_good_app(self):
        status, out = self.look(self.app())
        self.assertEqual((status, out.count("PASS ")), (0, 2), out)

    def test_a_test_switch_that_ships(self):
        status, out = self.look(self.app(b"..-uiTesting" + b"Offline.."))
        self.assertEqual(status, 1)
        self.assertIn("ArtificialMinds holds the test switch -uiTestingOffline", out)

    def test_no_icon_and_no_program(self):
        self.assertIn("names no icon for the iPhone", self.look(self.app(icon=None))[1])
        status, out = self.look(self.app(pad=None))
        self.assertEqual((status, out.count("names no icon")), (1, 1), out)
        self.assertIn("names no icon for the iPad", out)
        status, out = self.look(self.app(icon="AppIcon"))
        self.assertEqual(status, 1)
        self.assertIn("the app's icon for the iPhone is AppIcon, not Gloss", out)
        app = self.app()
        os.remove(os.path.join(app, "Assets.car"))
        os.remove(os.path.join(app, release_build.WIDGET, "TodaysPictureWidget"))
        status, out = self.look(app)
        self.assertEqual(status, 1)
        self.assertIn("no Assets.car", out)
        self.assertIn("1 program(s) found", out)
        app = self.app()
        os.remove(os.path.join(app, release_build.WIDGET, "Assets.car"))
        status, out = self.look(app)
        self.assertEqual(status, 1)
        self.assertIn("the widget has no Assets.car", out)

    @unittest.skipUnless(sys.platform != "win32", "it needs a shell script")
    def test_a_build_that_fails_says_why_and_no_path(self):
        self.put("bin/xcodebuild", f"#!/bin/sh\necho '{self.root}/App/A.swift:3: error: no such thing'\nexit 65\n")
        os.chmod(os.path.join(self.root, "bin", "xcodebuild"), 0o755)
        with mock.patch.dict(os.environ, {"PATH": os.path.join(self.root, "bin") + os.pathsep + os.environ["PATH"], "GITHUB_WORKSPACE": self.root}), \
                mock.patch.object(release_build, "ROOT", self.root), contextlib.redirect_stdout(io.StringIO()) as out:
            self.assertEqual(release_build.main([]), 1)
        self.assertIn("FAIL WS/App/A.swift:3: error: no such thing", out.getvalue())
        self.assertNotIn(self.root, out.getvalue())


class TestsOnTheOwnersMac(unittest.TestCase):
    """A unit test that runs on the owner's Mac leaves no folder there."""
    MAKES = re.compile(r"\b(?:let|var) (\w+) = (?:tempDir\(\)|FileManager\.default\.temporaryDirectory\b)")

    def left(self, text, classes):
        """The lines that make a folder in the temporary folder and are not followed by the line that removes it."""
        out, lines, owner = [], text.splitlines(), ""
        for line, after in zip(lines, lines[1:] + [""]):
            m = re.match(r"(?:final )?(?:class|extension|struct|enum) (\w+)", line)
            owner = m[1] if m else owner
            if owner in classes and re.search(r"\btempDir\(\)|\btemporaryDirectory\b", line):
                m = self.MAKES.search(line)
                if not m or after.strip() != f"defer {{ try? FileManager.default.removeItem(at: {m[1]}) }}":
                    out.append(line.strip())
        return out

    def test_they_remove_the_folders_they_make(self):
        root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
        with open(os.path.join(root, "Tests", "tree", "checks.json"), encoding="utf-8") as f:
            classes = {c["run"][2] for c in json.load(f)["checks"] if c["run"][1:2] == ["Tests/gate/apple_pictures.py"]}
        self.assertEqual(classes, {"ImageResponseTests", "DeepMutationStoreTests"})
        seen, folder = "", os.path.join(root, "AMCore", "Tests", "AMCoreTests")
        for name in sorted(os.listdir(folder)):
            if name.endswith(".swift"):
                with open(os.path.join(folder, name), encoding="utf-8") as f:
                    text = f.read()
                seen += text
                self.assertEqual(self.left(text, classes), [], name)
        for c in classes:
            self.assertIn(f"class {c}:", seen)

    def test_a_folder_that_stays_is_found(self):
        good = "final class A: X {\n    let root = tempDir()\n    defer { try? FileManager.default.removeItem(at: root) }\n}\n"
        self.assertEqual(self.left(good, {"A"}), [])
        self.assertEqual(self.left(good.replace("at: root", "at: other"), {"A"}), ["let root = tempDir()"])
        self.assertEqual(self.left("class A: X {\n    let s = try S(root: tempDir())\n}\n", {"A"}), ["let s = try S(root: tempDir())"])


class KnownRunners(unittest.TestCase):
    KNOWN = ("am-mac", "am-mac-2", "am-mac-3")

    def test_the_gate_starts_on_the_owners_three_runners_and_on_no_other(self):
        with open(os.path.join(ROOT, ".github", "workflows", "mac.yml"), encoding="utf-8") as f:
            guards = [x.strip() for x in f if x.strip().startswith('case "$RUNNER_NAME"')]
        self.assertEqual(len(guards), 1, "the Mac job has one guard, before it fetches anything")
        for name in (*self.KNOWN, "am-mac-4", "am-mac-33", "am-mac-", "xam-mac", "somebodys-mac", ""):
            with self.subTest(name):
                p = subprocess.run(["bash", "-c", guards[0] + "\necho on"], capture_output=True, text=True, env={**os.environ, "RUNNER_NAME": name})
                known = name in self.KNOWN
                self.assertEqual((p.returncode, p.stdout), (0, "on\n") if known else (1, "GATE STOP: unknown runner\n"))


class Stalls(unittest.TestCase):
    LOG = ["Test Case '-[ArtificialMindsUITests.ATests testOne]' started.", "    t =     1.00s Tap", "Test Case '-[ArtificialMindsUITests.ATests testOne]' passed (2.0 seconds).",
           "Test Case '-[ArtificialMindsUITests.BTests testTwo]' started.", "noise", "    t =    19.22s Wait for the app to idle"]

    def test_the_test_that_runs_and_its_own_steps_alone(self):
        self.assertEqual(stalls.now_running(self.LOG), ("BTests/testTwo", ["    t =    19.22s Wait for the app to idle"]))
        self.assertEqual(stalls.now_running(self.LOG[:3]), ("", []))

    def test_the_app_and_the_test_tool_are_told_apart(self):
        listed = "PID\tStatus\tLabel\n812\t0\tUIKitApplication:org.artificial-minds.app[1a2b][rb-legacy]\n813\t0\tUIKitApplication:org.artificial-minds.app.uitests.xctrunner[3c][rb-legacy]\n-\t0\tUIKitApplication:com.apple.Preferences[1][rb-legacy]\n"
        self.assertEqual(stalls.processes(listed), {"the app": "812", "the test tool": "813"})

    def test_the_main_thread_alone_and_no_path(self):
        report = "Path: /somewhere/App\nCall graph:\n    90 Thread_1   DispatchQueue_1: com.apple.main-thread  (serial)\n    + 90 start  (in dyld) + 6992  [0x18f]\n    90 Thread_2\n    + 90 other\n\nBinary Images:\n /somewhere/App\n"
        self.assertEqual(stalls.main_thread(report), ["90 Thread_1   DispatchQueue_1: com.apple.main-thread  (serial)", "    + 90 start  (in dyld) + 6992"])


class Crashes(Folder):
    HOME = "/" + "Users/somebody"

    def report(self, name, sim, when=200, **more):
        body = {"procPath": f"{self.HOME}/Devices/{sim}/ArtificialMinds.app/ArtificialMinds", "faultingThread": 1,
                "exception": {"type": "EXC_BAD_ACCESS", "signal": "SIGSEGV", "subtype": "KERN_INVALID_ADDRESS at 0x40", "codes": "0x1, 0x40"},
                "termination": {"indicator": "Segmentation fault: 11", "byProc": "exc handler"}, "asi": {"lib": [self.HOME + "/a note"]},
                "usedImages": [{"name": "libobjc.A.dylib", "path": self.HOME + "/libobjc.A.dylib"}],
                "threads": [{"frames": [{"symbol": "the_main_thread", "imageIndex": 0}]},
                            {"queue": "am.queue", "frames": [{"symbol": "objc_msgSend", "imageIndex": 0}, {"imageIndex": 0},
                                                            {"symbol": "static KeepPass.finish(_:index:)", "sourceFile": self.HOME + "/KeepPass.swift"}]}], **more}
        self.put(name, (json.dumps({"app_name": "ArtificialMinds"}) + "\n" + json.dumps(body)).encode())
        os.utime(os.path.join(self.root, name), (when, when))

    def told(self):
        self.put("sims.txt", b"1 AAAA-1\n2 BBBB-2\n")
        with contextlib.redirect_stdout(io.StringIO()) as out:
            crashes.main(os.path.join(self.root, "sims.txt"), "100", self.root)
        return out.getvalue()

    def test_the_kind_the_codes_and_the_functions_and_no_path(self):
        self.report("ArtificialMinds-1.ips", "BBBB-2")
        said = self.told()
        self.assertEqual(said, "GATE the app crashed on simulator 2: EXC_BAD_ACCESS, SIGSEGV, KERN_INVALID_ADDRESS 0x40, 0x1 0x40, "
                               "on thread 1 (am.queue): objc_msgSend < ? in libobjc.A.dylib < static KeepPass.finish(_:index:)\n")
        self.report("ArtificialMinds-1.ips", "BBBB-2", exception={"type": self.HOME, "codes": "0x1 " + self.HOME}, usedImages=[], threads=[{"name": self.HOME}], faultingThread=0)
        self.assertNotIn("/", self.told())

    def test_what_is_no_name_of_a_function_a_queue_or_a_module_stays_out(self):
        odd = ["somebody@example.com", "Somebodys-MacBook.local", "0A1B2C3D-0A1B-0A1B-0A1B-0A1B2C3D4E5F", "Holiday Photos", self.HOME + "/Holiday Photos/x"]
        for word in odd:
            self.report("ArtificialMinds-1.ips", "AAAA-1", exception={k: word for k in ("type", "signal", "subtype", "codes")}, termination={"namespace": word, "code": 1, "indicator": word},
                        usedImages=[{"name": word}], faultingThread=0, threads=[{"queue": word, "frames": [{"symbol": word}, {"imageIndex": 0}, {"symbol": "f(_:) in " + word}]}])
            said = self.told()
            for part in re.findall(r"[A-Za-z0-9]{4,}", word):
                self.assertNotIn(part, said.partition(": ")[2], word)
            self.assertIn("f(_:) in ?", said)

    def test_the_names_that_real_reports_have_come_through_whole(self):
        real = ["closure #1 in closure #1 in _assertionFailure(_:_:file:line:flags:)", "static AppModel.aCrashMadeOnPurpose(_:)", "-[NSString commonPrefixWithString:options:]",
                "partial apply for closure #6 in AppModel.start()", "__52-[AXBinaryMonitor _processLoadedImagesMatchingName:]_block_invoke", "CFRetain", "_pthread_wqthread",
                "thunk for @escaping @callee_guaranteed @Sendable () -> ()", "specialized Slice.withContiguousStorageIfAvailable<A>(_:)", "WebCore::Page::go(int, unsigned long) const",
                "completeTaskWithClosure(swift::AsyncContext*, swift::SwiftError*)"]
        self.assertEqual([crashes.function(x) for x in real], real)
        for queue in ("com.apple.main-thread", "com.apple.root.utility-qos.cooperative", "AXBinaryMonitorQueue", "am.stall-watch"):
            self.assertEqual(crashes.shaped(crashes.QUEUE, queue, 80), queue)
        self.assertIn("FRONTBOARD 0x8badf00d", crashes.told({"termination": {"namespace": "FRONTBOARD", "code": 0x8badf00d}}))

    def test_only_a_crash_of_this_job(self):
        self.report("ArtificialMinds-1.ips", "CCCC-3")                  # another job's simulator, or the owner's own
        self.report("ArtificialMinds-2.ips", "AAAA-1", when=50)         # before this job
        self.report("SomethingElse-3.ips", "AAAA-1")
        self.assertEqual(self.told(), "")

    def test_a_report_that_cannot_be_read_and_many(self):
        self.put("ArtificialMinds-1.ips", b"AAAA-1\n{half")
        self.assertEqual(self.told(), "GATE the app crashed on simulator ?: its report cannot be read\n")
        self.put("ArtificialMinds-1.ips", b"AAAA-1\n" + b"[" * 200000)                   # nested so deep that reading it fails
        self.assertEqual(self.told(), "GATE the app crashed on simulator ?: its report cannot be read\n")
        for n in range(2, 10):
            self.report(f"ArtificialMinds-{n}.ips", "AAAA-1")
        self.assertEqual(len(self.told().splitlines()), crashes.MOST + 1)


class Pictures(Folder):
    def test_a_failed_test_keeps_its_picture_unless_it_is_private(self):
        def screen(name, **more):
            return {"id": name.lower(), "says": name, "tests": [{"level": "full", "kind": "screen", "test": "UITests/Behaviours/A/" + name, "places": ["iPhone SE"], **more}]}
        names = ("testOpen", "testShareSheet", "testForm")
        self.put("Tests/tree/app/a.json", json.dumps({"product": "app", "area": "A", "behaviours": [screen("testOpen"), screen("testShareSheet"), screen("testForm", pictures=False)]}))
        self.put("Tests/tree/checks.json", '{"levels": {}, "checks": []}')
        self.put("Tests/tree/GATE.txt", "")
        cases = [{"nodeType": "Test Case", "nodeIdentifier": f"A/{n}()", "result": "Failed"} for n in names]
        self.put("results.json", json.dumps({"testNodes": cases}))
        self.put("from/manifest.json", json.dumps([{"testIdentifier": c["nodeIdentifier"], "attachments": [{"exportedFileName": "p.png"}]} for c in cases]))
        self.put("from/p.png", b"x")
        with contextlib.redirect_stdout(io.StringIO()):
            pictures.main(os.path.join(self.root, "from"), os.path.join(self.root, "results.json"), os.path.join(self.root, "out"), self.root)
        self.assertEqual([f.split("-")[0] for f in os.listdir(os.path.join(self.root, "out"))], ["A_testOpen_"])


if __name__ == "__main__":
    unittest.main()
