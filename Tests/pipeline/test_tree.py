"""The tree's own rules, each broken once on a small tree, and the two commands that help a person find a test."""
import json
import os
import re
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "Tests", "tree"))
import tree


def behaviour(id, *tests, **more):
    return {"id": id, "says": f"What {id} says.", "tests": list(tests), **more}


def test(level="full", kind="screen", name="UITests/Behaviours/ATests/testOne", **more):
    return {"level": level, "kind": kind, "test": name, **({"places": ["iPhone SE"]} if kind == "screen" else {}), **more}


UNIT = {"id": "unit", "says": "Unit tests.", "level": "quick", "kind": "unit", "run": ["swift", "test"]}
CHECK = {"id": "check", "says": "A check.", "level": "quick", "kind": "check", "run": ["python3", "tools/check-a.py"]}


class Tree(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = folder.name
        self.put("UITests/Behaviours/ATests.swift", "final class ATests: FingerCase {\n    func testOne() { }\n    @MainActor func testTwo() { }\n    func helper() { }\n}\n")
        self.put("AMCore/Tests/AMCoreTests/U.swift", "final class RankTests: XCTestCase {\n    func testRank() throws { }\n}\n")
        self.put("tools/check-a.py", "")

    def put(self, path, text):
        os.makedirs(os.path.dirname(os.path.join(self.root, path)), exist_ok=True)
        with open(os.path.join(self.root, path), "w") as f:
            f.write(text if isinstance(text, str) else json.dumps(text))

    def faults(self, *behaviours, gate="", checks=(UNIT, CHECK), **area):
        self.put("Tests/tree/app/a.json", {"product": "app", "area": "A", "behaviours": list(behaviours), **area})
        self.put("Tests/tree/checks.json", {"levels": {}, "checks": list(checks)})
        self.put("Tests/tree/GATE.txt", "# the list\n" + gate)
        return "\n".join(tree.faults(self.root))

    MARK = {"why": "a mend", "at": ["iPhone SE"], "says": "too high"}
    TWO = behaviour("two", test(name="UITests/Behaviours/ATests/testTwo"))

    def test_a_good_tree(self):
        self.assertEqual(self.faults(behaviour("one", test("gate"), test("quick", "unit", "AMCoreTests/RankTests")), self.TWO,
                                     behaviour("three", why_none="nobody can see it"), behaviour("four", test("quick", "check", "tools/check-a.py")), gate="one\n"), "")

    def test_each_rule_broken_once(self):
        one = behaviour("one", test())
        for words, broken in (
                ("one: the id is used 2 times", [one, behaviour("one", why_none="x"), self.TWO]),
                ("small letters", [behaviour("One", test()), self.TWO]),
                ("one: it has no test and no why_none", [behaviour("one"), self.TWO]),
                ("one: 2 tests at the level full", [behaviour("one", *self.TWO["tests"], test())]),
                ("it hangs under one and two", [one, behaviour("two", test()), behaviour("three", *self.TWO["tests"])]),
                ("ATests/testTwo hangs under no behaviour", [one]),
                ("testNone is not in UITests/", [behaviour("one", test(name="UITests/Behaviours/ATests/testNone"))]),
                ("NoTests is not in AMCore", [behaviour("one", test("quick", "unit", "AMCoreTests/NoTests"))]),
                ("tools/none.py is not there", [behaviour("one", test("quick", "check", "tools/none.py"))]),
                ("nothing runs AMCore/Tests/AMCoreTests/U.swift", [behaviour("one", test("quick", "check", "AMCore/Tests/AMCoreTests/U.swift"))]),
                ("one: it has a test in the gate and is not in GATE.txt", [behaviour("one", test("gate"))]),
                ("no place is called iPhone 4", [behaviour("one", test(places=["iPhone 4"]))]),
                ("no place is called iPhone SE, upside down", [behaviour("one", test(places=["iPhone SE, upside down"]))]),
                ("the gate has an iPhone SE and an iPad Pro 13-inch, not iPad mini", [behaviour("one", test("gate", places=["iPad mini"]))]),
                ("a screen test names its places", [behaviour("one", test(places=[]))]),
                ("the level often", [behaviour("one", test("often"))]),
                ("a test of the full run alone may wait", [behaviour("one", {**test("gate"), "waiting": self.MARK})]),
                ("and gives why, at which places", [behaviour("one", {**test(), "waiting": "a mend"})]),
                ("and what it says there", [behaviour("one", {**test(), "waiting": {**self.MARK, "says": ""}})]),
                ("it waits at iPad mini, and does not run there", [behaviour("one", {**test(), "waiting": {**self.MARK, "at": ["iPad mini"]}})])):
            with self.subTest(words):
                self.assertIn(words, self.faults(*broken))

    def test_the_gate_is_a_list_of_twenty(self):
        self.assertIn("one: it is in GATE.txt and has no test in the gate", self.faults(behaviour("one", test()), self.TWO, gate="one\n"))
        self.assertIn("GATE.txt holds 21 behaviours and has room for 20", self.faults(self.TWO, gate="".join(f"b{i}\n" for i in range(21))))

    def test_no_test_file_and_no_unit_class_is_left_out(self):
        self.put("tools/test-b.js", "")
        self.assertIn("tools/test-b.js: this test has no line", self.faults())
        self.assertIn("RankTests: 0 unit rows", self.faults(checks=[{**UNIT, "classes": "Search"}]))
        os.remove(os.path.join(self.root, "tools/check-a.py"))
        self.assertIn("check: its test tools/check-a.py is not there", self.faults())

    def test_what_cannot_be_read_stops(self):
        for text in ("{", '{"product": "app"}', {"product": "app", "area": "A", "behaviours": [{"id": "x"}]}):
            with self.subTest(text):
                self.faults()
                self.put("Tests/tree/app/a.json", text)
                self.assertRaises(tree.Bad, tree.faults, self.root)

    def test_the_rows_of_a_level_and_the_names_of_places(self):
        self.faults(behaviour("one", test("gate"), test(name="UITests/Behaviours/ATests/testTwo", places=["iPad mini, turned"])), gate="one\n")
        whole = tree.load(self.root)
        self.assertEqual([(r["id"], r["test"]) for r in tree.rows(whole, "gate")], [("one", "ATests/testOne")])
        self.assertEqual([r["id"] for r in tree.rows(whole, "full")], ["one (gate)", "one (full)"])
        self.faults(behaviour("one", test("gate"), test(places=["iPhone SE", "iPad mini"])), self.TWO, gate="one\n")      # one test, more places
        self.assertEqual([(r["id"], r["places"]) for r in tree.rows(tree.load(self.root), "full")], [("one", ["iPhone SE", "iPad mini"]), ("two", ["iPhone SE"])])
        self.assertEqual(tree.faults(self.root), [])
        self.assertEqual(tree.short("iPad mini, turned"), "mini-turned")
        self.assertEqual([r["id"] for r in tree.rows(whole, "quick")], ["unit", "check"])

    def test_words_find_the_nearest_behaviour(self):
        self.put("Tests/tree/app/a.json", {"product": "app", "area": "Search", "behaviours": [
            {"id": "result-opens", "says": "A search result opens at its line.", "tests": [test()]}, {"id": "menu-opens", "says": "The Menu opens.", "tests": []}]})
        self.put("Tests/tree/checks.json", {"levels": {}, "checks": []})
        self.put("Tests/tree/GATE.txt", "")
        whole = tree.load(self.root)
        self.assertTrue(tree.where(whole, "searching for results")[0].startswith("result-opens"))
        self.assertIn("Nothing in the tree is near", tree.where(whole, "octopus")[-1])
        self.assertTrue(tree.where(whole, "rank", root=self.root)[0].startswith("RankTests/testRank  [unit test]"))


class ThisRepository(unittest.TestCase):
    def test_a_unit_test_that_linux_leaves_out_runs_on_the_mac(self):
        # testTheStoreIsExcludedFromBackup once ran nowhere: Linux skipped it, and nothing else asked for it.
        checks = tree.load(ROOT)["checks"]
        for c in checks:
            for name in {**c.get("allowed_skips", {}), **c.get("not_on_linux", {})}:
                self.assertTrue([x for x in checks if x["kind"] == "build" and re.search(rf"\b{name.split('/')[1]}\b", x["must_print"])], name)


if __name__ == "__main__":
    unittest.main()
