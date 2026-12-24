"""The planted faults still fit the code, every row has one, and the tool that plants them can say no."""
import os, sys; sys.path.sort(key=lambda p: os.path.realpath(p) in (os.path.dirname(os.path.realpath(__file__)), os.getcwd()))   # Python's own modules first
import contextlib
import importlib.util
import io
import json
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
spec = importlib.util.spec_from_file_location("plant", os.path.join(ROOT, "tools", "plant.py"))
plant = importlib.util.module_from_spec(spec)
spec.loader.exec_module(plant)


class Plants(unittest.TestCase):
    def test_every_planted_fault_fits_and_every_row_has_one(self):
        # When this fails, the code moved. Give the fault its new place in Tests/plants/plants.py: the same bug, where the
        # behaviour lives now. A row with no planted fault has never been seen to fail.
        self.assertEqual(plant.faults(), [])

    def test_a_fault_that_no_longer_fits_is_named(self):
        broken = {**plant.book.PLANTS["browser-words"], "edits": [("Tests/README.md", "words that stand nowhere", "x")]}
        with mock.patch.dict(plant.book.PLANTS, {"browser-words": broken}):
            self.assertIn("this stands 0 time(s) and not 1", " ".join(plant.faults()))
        with mock.patch.dict(plant.book.PLANTS):
            del plant.book.PLANTS["browser-words"]
            self.assertIn("visible-words: a row of the quick check or the gate with no planted fault", " ".join(plant.faults()))

    def test_every_planted_fault_says_what_its_test_must_say(self):
        # Without words any failure counts as caught, also that of a fault which no longer compiles.
        self.assertEqual([name for name, p in plant.book.PLANTS.items() if len(p["says"].strip()) < 4], [])

    def test_a_name_that_is_not_there_stops(self):
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(plant.main(["no-such-fault"]), 2)

    def judged(self, name, case):
        p = plant.book.PLANTS[name]
        test = plant.row_of(p)["tests"][0]
        with tempfile.TemporaryDirectory() as folder:
            for short in p["devices"]:
                nodes = [{"nodeType": "Test Case", "nodeIdentifier": test + "()", **case}] if case else []
                with open(os.path.join(folder, f"screen-{short}-round1.json"), "w") as f:
                    json.dump({"testNodes": nodes}, f)
            with contextlib.redirect_stdout(io.StringIO()) as out:
                return plant.judge(folder, [name], os.path.join(folder, "out")), out.getvalue()

    def test_the_verdict_on_a_screen_test(self):
        def failed(words):
            return {"result": "Failed", "children": [{"nodeType": "Failure Message", "name": words}]}
        name = "copy-link-wrong-address"
        self.assertEqual(self.judged(name, failed("the copied link is the essay's address"))[0], 0)
        status, out = self.judged(name, failed("the app did not come up"))
        self.assertEqual(status, 1)
        self.assertIn("It should say", out)
        status, out = self.judged(name, {"result": "Passed"})
        self.assertEqual(status, 1)
        self.assertIn("passed with the fault in the app", out)
        self.assertEqual(self.judged(name, None)[0], 1)

    def test_a_change_that_is_no_fault_must_leave_the_test_green(self):
        name = "menu-first-row-moves"
        self.assertEqual(self.judged(name, {"result": "Passed"})[0], 0)
        status, out = self.judged(name, {"result": "Failed", "children": [{"nodeType": "Failure Message", "name": "it is covered"}]})
        self.assertEqual(status, 1)
        self.assertIn("a false alarm", out)
        self.assertEqual(self.judged(name, None)[0], 1)
        # It is not the fault that a row of the gate must have.
        row = plant.book.PLANTS[name]["row"]
        with mock.patch.dict(plant.book.PLANTS):
            for other in [k for k, p in plant.book.PLANTS.items() if p["row"] == row and not p["passes"]]:
                del plant.book.PLANTS[other]
            self.assertIn(f"{row}: a row of the quick check or the gate with no planted fault", " ".join(plant.faults()))

    def test_a_test_has_one_fault_in_each_round(self):
        for (n, short), some in plant.rounds(plant.chosen(["all"])).items():
            tests = [plant.row_of(p)["tests"][0] for p in some]
            self.assertEqual(len(tests), len(set(tests)), (n, short))


if __name__ == "__main__":
    unittest.main()
