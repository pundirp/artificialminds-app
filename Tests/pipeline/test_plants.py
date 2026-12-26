"""The tool that plants faults can say no. That each fault still fits the code is a rule of check_rules.py."""
import contextlib
import importlib.util
import io
import json
import os
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
spec = importlib.util.spec_from_file_location("plant", os.path.join(ROOT, "tools", "plant.py"))
plant = importlib.util.module_from_spec(spec)
spec.loader.exec_module(plant)


class Plants(unittest.TestCase):
    def test_a_fault_that_no_longer_fits_is_named(self):
        broken = {**plant.book.PLANTS["browser-words"], "edits": [("Tests/README.md", "words that stand nowhere", "x")]}
        with mock.patch.dict(plant.book.PLANTS, {"browser-words": broken}):
            self.assertIn("this stands 0 time(s) and not 1", " ".join(plant.faults()))
        with mock.patch.dict(plant.book.PLANTS):
            del plant.book.PLANTS["browser-words"]
            self.assertIn("visible-words: it has no planted fault", " ".join(plant.faults()))

    def test_every_planted_fault_says_what_its_test_must_say(self):
        # Without words any failure counts as caught, also that of a fault which no longer compiles.
        self.assertEqual([name for name, p in plant.book.PLANTS.items() if len(p["says"].strip()) < 4], [])

    def test_a_name_that_is_not_there_stops(self):
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(plant.main(["no-such-fault"]), 2)

    def judged(self, name, case):
        p = plant.book.PLANTS[name]
        with tempfile.TemporaryDirectory() as folder:
            for short in ("se", "ipad"):
                nodes = [{"nodeType": "Test Case", "nodeIdentifier": p["of"] + "()", **case}] if case else []
                with open(os.path.join(folder, f"screen-{short}-round1.json"), "w") as f:
                    json.dump({"testNodes": nodes}, f)
            with contextlib.redirect_stdout(io.StringIO()) as out:
                return plant.judge(folder, [name], os.path.join(folder, "out")), out.getvalue()

    def test_the_verdict_on_a_screen_test(self):
        def failed(words):
            return {"result": "Failed", "children": [{"nodeType": "Failure Message", "name": words}]}
        name = "copy-link-says-nothing"
        self.assertEqual(self.judged(name, failed("the row says Link copied"))[0], 0)
        status, out = self.judged(name, failed("the app did not come up"))
        self.assertEqual(status, 1)
        self.assertIn("It should say", out)
        status, out = self.judged(name, {"result": "Passed"})
        self.assertEqual(status, 1)
        self.assertIn("passed with the fault in the app", out)
        self.assertEqual(self.judged(name, None)[0], 1)

    def test_a_test_has_one_fault_in_each_round(self):
        for (n, short), some in plant.rounds(plant.chosen(["all"])).items():
            self.assertIn(short, ("se", "ipad"))
            tests = [p["of"] for p in some]
            self.assertEqual(len(tests), len(set(tests)), (n, short))


if __name__ == "__main__":
    unittest.main()
