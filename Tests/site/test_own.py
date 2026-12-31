"""The tests of the website's own tools: what test.py and issue.py decide, and which pages are played, with no browser and no network.  python3 Tests/site/test_own.py"""
import ast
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

SKIPS = 11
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

    # A second function, key or table of the same name takes the place of the first without a word. On 31 December 2026 that made the look at open boxes blind.
    TWICE = r"""
      const { parse } = require('node:module').createRequire(process.argv[1])('acorn'), fs = require('node:fs'), found = [];
      const file = (name, text) => {
        const twice = (list, what) => { const had = new Set(); for (const k of list) { if (had.has(k)) found.push(`${name}: ${what} ${k}`); had.add(k); } }, key = (p) => p.computed ? null : (p.static ? 'static ' : '') + (/^[gs]et$/.test(p.kind) ? p.kind + ' ' : '') + (p.key.type === 'PrivateIdentifier' ? '#' : '') + (p.key.name ?? p.key.value);
        const look = (n) => {
          if (!n || typeof n !== 'object') return; if (Array.isArray(n)) return n.forEach(look);
          if (n.type === 'ClassBody') twice(n.body.filter((p) => p.key).map(key).filter((k) => k !== null), 'the class has twice');
          if (n.type === 'ObjectExpression') twice(n.properties.filter((p) => p.type === 'Property').map(key).filter((k) => k !== null), 'an object has twice the key');
          if (n.type === 'Program' || n.type === 'BlockStatement') { twice(n.body.filter((x) => x.type === 'FunctionDeclaration').map((x) => x.id.name), 'a script has twice the function'); }
          // A table that is filled twice under one name in brackets, as HINTS['index.html'] = ... . To give a name another value is right.
          if (n.type === 'Program') twice(n.body.filter((x) => x.type === 'ExpressionStatement').flatMap((x) => x.expression.type === 'SequenceExpression' ? x.expression.expressions : [x.expression]).filter((x) => x.type === 'AssignmentExpression' && x.operator === '=' && x.left.type === 'MemberExpression' && x.left.computed).map((x) => text.slice(x.left.start, x.left.end)), 'a script fills twice');
          for (const k in n) if (k !== 'type' && typeof n[k] === 'object') look(n[k]);
        };
        look(parse(text, { ecmaVersion: 'latest', sourceType: name.endsWith('.mjs') ? 'module' : 'script' }));
      };
      for (const f of process.argv.slice(2)) file(f, fs.readFileSync(f, 'utf8'));
      console.log(JSON.stringify(found));"""

    def test_no_name_twice(self):
        here = os.path.dirname(os.path.abspath(__file__))

        def twice(*files):
            return json.loads(subprocess.check_output(["node", "-e", self.TWICE, os.path.join(here, "../pages/package.json"), *files], text=True))
        for words, says in (("class A { get last() {} set last(v) {} async whole(what) {} whole(name) {} }", "whole"), ("const a = { b: 1, 'b': 2 };", "key b"), ("(() => { function c() {} function c() {} })();", "function c"), ("const H = {}; H['x'] = 1; H['x'] = 2;", "H['x']"), ("class A { get last() {} set last(v) {} #run() {} run() {} } const a = { get b() {}, set b(v) {} }; let c = 1; c = 2; c = 3; a.b = 1; a.b = 2;", None)):
            found = twice(self.put("a.js", words))
            self.assertEqual(len(found), 1 if says else 0, (words, found))
            self.assertIn(says or "", "".join(found))
        files = [os.path.join(here, d, f) for d in ("", "crawl", "lib") for f in sorted(os.listdir(os.path.join(here, d))) if f.endswith((".mjs", ".js"))]
        self.assertGreater(len(files), 15)
        self.assertEqual(twice(*files), [], "the second takes the place of the first")

        def lost(words):
            out = []
            for n in ast.walk(ast.parse(words)):
                names = [x.name for x in getattr(n, "body", []) if isinstance(x, (ast.FunctionDef, ast.ClassDef)) and x.name != "_"] if isinstance(getattr(n, "body", None), list) else []
                out += [x for x in set(names) if names.count(x) > 1]
            return out
        self.assertEqual(lost("class T:\n    def test_a(self): pass\n    def test_a(self): pass"), ["test_a"])
        for f in sorted(os.listdir(here)):
            if f.endswith(".py"):
                with open(os.path.join(here, f), encoding="utf-8") as o:
                    self.assertEqual(lost(o.read()), [], f)

    # What the runner notes on a visit may not take the place of a function of the reader, and a trial that loses files is no answer.
    def test_no_note_over_a_function(self):
        here = os.path.dirname(os.path.abspath(__file__))
        code = "import(process.argv[1]).then(({ Reader }) => { const t = (job) => { try { new Reader({ engine: 'webkit' }, { width: 375, ...job }); return ''; } catch (e) { return e.message; } }; console.log(JSON.stringify([t({}), t({ again: true })])); })"
        fine, over = json.loads(subprocess.check_output(["node", "-e", code, os.path.join(here, "lib/reader.mjs")], text=True))
        self.assertEqual(fine, "")
        self.assertIn('"again"', over)
        os.environ["SITE_LOSE"] = "once"
        self.addCleanup(os.environ.pop, "SITE_LOSE", None)
        for args in (["whole", "--site", self.d], ["prepublish", "--base", self.d, "--overlay", self.d]):
            code, out = self.run_(*args)
            self.assertEqual(code, 2, args)
            self.assertIn("SITE_LOSE", out)

    # Each line of `skip` in crawl/pages.mjs is a control that no test of the walk presses. One more is a decision and has a line in DECISIONS.md.
    def test_what_the_walk_leaves_alone(self):
        with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "crawl/pages.mjs"), encoding="utf-8") as o:
            self.assertLessEqual(len(re.findall(r"\{ what: ", o.read())), SKIPS)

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
