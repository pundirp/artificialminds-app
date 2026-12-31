"""The tests of the website's own tools: what test.py and issue.py decide, and which pages are played, with no browser and no network.  python3 Tests/site/test_own.py"""
import contextlib
import io
import json
import os
import re
import subprocess
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import issue
import test as site

FAULT = {"page": "a.html", "says": "words are cut by 9 points", "id": "site-layout", "key": "CUT", "widths": [375]}


class Tools(unittest.TestCase):
    def setUp(self):
        t = tempfile.TemporaryDirectory()
        self.addCleanup(t.cleanup)
        self.d, site.OUT = t.name, os.path.join(t.name, "out")
        os.environ.pop("GITHUB_STEP_SUMMARY", None)

    def put(self, path, words="x"):
        site.put(os.path.join(self.d, path), words)
        return os.path.join(self.d, path)

    def run_(self, *args):
        out = io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(io.StringIO()):
            code = site.main(list(args))
        return code, out.getvalue()

    # ---- before a publish
    def test_the_site_to_be(self):
        for f in ("base/index.html", "base/a.html", "base/b.html", "over/a.html"):
            self.put(f)
        base, over, to = (os.path.join(self.d, x) for x in ("base", "over", "to"))
        with self.assertRaisesRegex(site.Stop, "nothing changed"):
            site.build(base, over, None, to)
        self.put("over/a.html", "new")
        self.assertEqual(site.build(base, over, self.put("gone.txt", "b.html\n"), to), 2)
        self.assertEqual((site.text(to + "/a.html"), os.path.exists(to + "/b.html"), site.text(base + "/a.html")), ("new", False, "x"))
        self.put("over/A.html")
        with self.assertRaisesRegex(site.Stop, "capitals"):
            site.build(base, over, None, to + "2")
        with self.assertRaisesRegex(site.Stop, "not in the site"):
            site.build(base, base, self.put("gone.txt", "c.html"), to + "3")
        self.assertEqual(self.run_("prepublish", "--base", over, "--overlay", over)[0], 2)

    # ---- what the run after a publish has to do
    def test_look(self):
        repo = os.path.join(self.d, "repo")
        git = lambda *a: subprocess.run(["git", "-c", "user.name=t", "-c", "user.email=t@example.com", "-C", repo, *a], check=True, capture_output=True, text=True).stdout.strip()

        def publish(f, message):
            self.put("repo/" + f, message)
            git("add", "-A")
            git("commit", "-qm", message)
            return git("rev-parse", "HEAD")

        def look(*more, **state):
            at = self.put("state.json", json.dumps({"tests": "t", **state}))
            code, out = self.run_("look", "--repo", repo, "--state", at, "--tests", "t", *more)
            return code, *(dict(x.split("=") for x in out.split())[k] for k in ("go", "old"))
        os.makedirs(repo)
        git("init", "-q")
        one = publish("index.html", "one")
        self.assertEqual(look(), (0, "true", ""))
        self.assertEqual(look(tested=one, passed=one, state="passed"), (0, "false", ""))
        publish("stats/data.json", "the numbers of the day")
        self.assertEqual(look(tested=one, passed=one, state="passed")[1], "false")
        self.assertEqual(look(tested=one, passed="", state="failed")[1], "false")
        self.assertEqual(look(tested=one, passed=one, state="lost")[1], "true")
        self.assertEqual(look(tested=one, passed=one, state="passed", tests="older")[1], "true")
        two = publish("a.html", "two")
        self.assertEqual(look(tested=one, passed=one, state="passed"), (0, "true", one))
        publish("a.html", "three")
        self.assertEqual(look(tested=two, passed=one, state="failed"), (0, "true", one))
        self.assertEqual(self.run_("look", "--repo", repo, "--commit", "f" * 40)[0], 2)

    # ---- one result from all machines
    def join(self, drop=None, tests=None, **more):
        for e in site.NAMES:
            if e != drop:
                self.put(f"parts/{e}/{e}.json", json.dumps({"engine": e, "part": 1, "parts": 1, "visits": 1, "seconds": 60, "planned": list(site.tree()) if tests is None else tests,
                                                           "faults": [], "known": [], "met": [], "rows": [], "changes": [], **(more if e == "webkit" else {})}))
        code, out = self.run_("join", os.path.join(self.d, "parts"), "--commit", "c" * 40, "--state", self.put("old.json", '{"passed": "p", "lost": 1}'))
        return code, json.loads(site.text(site.OUT + "/state.json")), out

    def test_join(self):
        change = {"page": "a.html", "says": "now 2 (was: 1)", "width": 375, "engine": "webkit"}
        for want, passed, words, how in (("passed", "c" * 40, "PASS", {}), ("failed", "p", "words are cut", {"faults": [{**FAULT, "engine": "webkit"}]}),
                                         ("lost", "p", "Firefox: 0 machine", {"drop": "firefox"}), ("lost", "p", "did not run", {"tests": ["site-links"]}),
                                         ("lost", "p", "is not installed", {"error": "the browser webkit is not installed"}),
                                         ("passed", "c" * 40, "now 2", {"changes": [change]}), ("passed", "c" * 40, "made a second time", {"stuck": [change]})):
            with self.subTest(want=want, how=how):
                code, state, out = self.join(**how)
                self.assertEqual((state["state"], state["passed"], code), (want, passed, 0 if want == "passed" else 1))
                self.assertIn(words, out)
                self.assertEqual(state["lost"], 2 if want == "lost" else 0)
            for e in site.NAMES:
                f = os.path.join(self.d, "parts", e, e + ".json")
                if os.path.exists(f):
                    os.remove(f)

    def test_one_fault_in_two_browsers_is_one_line(self):
        two = site.lines([{**FAULT, "engine": "webkit"}, {**FAULT, "engine": "chromium"}, {**FAULT, "engine": "webkit", "says": "another"}, {**FAULT, "engine": "webkit", "page": "b.html"}])
        self.assertEqual([x.split(":")[0] for x in two], ["a.html", "b.html", "a.html"])
        self.assertIn("Safari's engine at 375, Chrome's engine at 375", two[0])

    # ---- which pages the short test plays, when the menu alone is other
    def test_pages_with_a_new_menu(self):
        old, new = ("<!-- site-menu begin --><nav>%s</nav><!-- site-menu end -->" % x for x in ('<a class="row">1</a>', '<a class="row">2</a><p class="%s"></p>'))
        page = lambda menu, words="", style="": f'<style>/* site-menu begin */a{{}}{style}/* site-menu end */</style><img src="a.webp"><p>words{words}</p>{menu}'
        for i, p in enumerate(("index", "b", "c", "d", "e", "f", "g")):
            self.put(f"old/{p}.html", page(old) + "-" * i)
            self.put(f"new/{p}.html", page(new % ("line" if p in "bcde" else "cards"), "." if p == "e" else "", "b{}") + "-" * i)
        self.put("new/f.html", page(old).replace("a.webp", "b.webp") + "-----")
        self.put("old/f.html", page(old).replace("a.webp", "b.webp") + "-----")
        for f in ("old/a.webp", "new/a.webp", "old/b.webp"):
            self.put(f)
        self.put("new/b.webp", "another picture")

        def changed():
            code = "import(process.argv[1]).then((m) => console.log(JSON.stringify(m.changed(m.readSite(process.argv[2]), m.readSite(process.argv[3]), ['d.html']))))"
            lib = "file://" + os.path.join(os.path.dirname(os.path.abspath(__file__)), "lib/site.mjs")
            return json.loads(subprocess.run(["node", "-e", code, lib, self.d + "/old", self.d + "/new"], check=True, capture_output=True, text=True).stdout)
        is_ = changed()
        self.assertEqual({g["parts"]: (g["pages"], g["whole"]) for g in is_["menu"]}, {"line": (["b.html", "c.html", "d.html"], ["d.html", "c.html"]), "cards": (["g.html", "index.html"], ["g.html", "index.html"])})
        self.assertEqual((is_["own"], is_["alike"]), (["e.html", "f.html"], []))          # one point outside the signs, and a picture that is another
        # Another script between the signs of one page, or its lines in another order: that page is walked too.
        whole = lambda: {p for g in changed()["menu"] for p in g["whole"]}
        self.assertNotIn("b.html", whole())
        b = site.text(self.d + "/new/b.html")
        self.put("new/b.html", b.replace("<nav>", "<script>addEventListener('keydown', (e) => e.preventDefault(), true)</script><nav>"))
        self.assertIn("b.html", whole())
        self.put("new/b.html", b)
        for f in "bcd":
            self.put(f"new/{f}.html", site.text(f"{self.d}/new/{f}.html").replace("<nav>", "\nx=1;\ny=2;\n<nav>"))
        self.put("new/b.html", b.replace("<nav>", "\ny=2;\nx=1;\n<nav>"))
        self.assertIn("b.html", whole())
        # The same new line at another place, a file that the page named in vain until now, and two lines outside the signs that change places.
        for f in "bcd":
            for d in ("old", "new"):
                had = site.text(f"{self.d}/{d}/{f}.html").replace("\nx=1;\ny=2;\n", "").replace("\ny=2;\nx=1;\n", "")
                self.put(f"{d}/{f}.html", had.replace("<nav>", "\n%sq;\nr;\n<nav>" % ("x=1;\n" if d == "new" else "")))
        self.assertNotIn("b.html", whole())
        self.put("new/b.html", site.text(self.d + "/new/b.html").replace("x=1;\nq;\n", "q;\nx=1;\n"))
        self.assertIn("b.html", whole())
        for d in ("old", "new"):          # "fresh" is a picture of the new menu alone, and "late" stood on the page before
            self.put(f"{d}/h.html", site.text(f"{self.d}/{d}/index.html").replace("a.webp", "late.webp"))
        for p, name in (("h", "late"), ("g", "fresh")):
            self.put(f"new/{p}.html", site.text(f"{self.d}/new/{p}.html").replace("<nav>", f'<nav><img src="{name}.webp">'))
            self.put(f"new/{name}.webp")
        self.assertIn("h.html", changed()["own"])
        self.assertNotIn("g.html", changed()["own"])
        for i in range(7):
            for d in ("old", "new"):
                self.put(f"{d}/many{i}.html", f"<p>one{i}</p>\n<p>two{i}</p>\n<p>three</p>" + ("\n<i>new on all</i>" if d == "new" else ""))
        self.assertEqual(len(changed()["alike"]), 7)
        self.put("new/many3.html", "<p>two3</p>\n<p>one3</p>\n<p>three</p>\n<i>new on all</i>")
        self.assertIn("many3.html", changed()["own"])
        self.put("new/a.webp", "another picture")
        self.assertEqual(changed()["menu"], [])

    # A second function of the same name takes the place of the first without a word. On 31 December 2026 that made the look at open boxes blind.
    def test_no_name_twice_in_a_class(self):
        def twice(words):
            seen, found = set(), []
            for line in words.split("\n"):
                if re.match(r"(export )?(default )?class \w", line):
                    seen = set()
                m = re.match(r"  (?:static )?(?:async )?(\*|get |set )?([\w$#]+)\(.*\{", line)
                if m and m[2] not in ("if", "for", "while", "switch"):
                    name = (m[1] or "").replace("*", "") + m[2]
                    found += [name] * (name in seen)
                    seen.add(name)
            return found
        self.assertEqual(twice("class A {\n  get last() { return 1; }\n  set last(v) { x; }\n  async whole(what) { x; }\n  whole(name) { y; }\n}"), ["whole"])
        here, classes = os.path.dirname(os.path.abspath(__file__)), 0
        for d in ("", "crawl", "lib"):
            for f in sorted(os.listdir(os.path.join(here, d))):
                if f.endswith((".mjs", ".js")):
                    with open(os.path.join(here, d, f), encoding="utf-8") as o:
                        words = o.read()
                    if re.search(r"^(export )?(default )?class \w", words, re.M):
                        classes += 1
                        self.assertEqual(twice(words), [], f + ": a class has two functions of this name, and the first is lost")
        self.assertGreater(classes, 1)

    # ---- the one issue
    def test_issue(self):
        calls, there = [], []

        def gh(*args, data=None):
            calls.append((args, data))
            return "\n".join(json.dumps(i) for i in there) if "--paginate" in args else '{"number": 7}'
        issue.gh, os.environ["GITHUB_REPOSITORY"] = gh, "o/r"

        def tell(state, lost=0, *more):
            calls.clear()
            with contextlib.redirect_stdout(io.StringIO()):
                issue.main([self.put("s.json", json.dumps({"state": state, "tested": "c" * 40, "lost": lost})), self.put("i.md", "- @someone sees a fault"), "--run", "https://example.com/1", *more])
            return [(a[1], a[2].split("/", 3)[3], (d or {}).get("state")) for a, d in calls if a[0] == "-X"]
        self.assertEqual(tell("failed"), [("POST", "issues", None)])
        self.assertNotIn("@someone", calls[-1][1]["body"])
        self.assertEqual(tell("lost", 1), [])
        self.assertEqual(tell("lost", 1, "--now"), [("POST", "issues", None)])
        there[:] = [{"number": 3, "body": issue.MARK}, {"number": 4, "body": issue.MARK}, {"number": 5, "body": "another"}]
        self.assertEqual([x[0:2] for x in tell("failed")], [("PATCH", "issues/3"), ("POST", "issues/4/comments"), ("PATCH", "issues/4")])
        self.assertEqual([x for x in tell("passed") if x[2]], [("PATCH", "issues/3", "closed"), ("PATCH", "issues/4", "closed")])


if __name__ == "__main__":
    unittest.main()
