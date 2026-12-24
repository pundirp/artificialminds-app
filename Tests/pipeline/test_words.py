"""The words that make no sense in the app: a new one fails, a known one is printed, and one that is gone must leave the list."""
import os, sys; sys.path.sort(key=lambda p: os.path.realpath(p) in (os.path.dirname(os.path.realpath(__file__)), os.getcwd()))   # Python's own modules first
import importlib.util
import json
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
spec = importlib.util.spec_from_file_location("check_words", os.path.join(ROOT, "Tests", "words", "check_words.py"))
check_words = importlib.util.module_from_spec(spec)
spec.loader.exec_module(check_words)


class Words(unittest.TestCase):
    def faults(self, page="", swift="", index=None, known=()):
        with tempfile.TemporaryDirectory() as root:
            with open(os.path.join(ROOT, "Tests", "words", "words.json"), encoding="utf-8") as f:
                terms = json.load(f)["terms"]
            for path, text in {"Tests/words/words.json": json.dumps({"terms": terms, "known": list(known)}), "App/A.swift": swift,
                               "Starter/app.json": json.dumps(index or {}), "Pages/p.html": page,
                               "Pages/manifest.json": json.dumps({"pages": {"https://example.org/a.html": {"name": "p.html"}}})}.items():
                os.makedirs(os.path.dirname(os.path.join(root, path)), exist_ok=True)
                with open(os.path.join(root, path), "w", encoding="utf-8") as f:
                    f.write(text)
            return check_words.check(root)[0]

    def test_words_of_a_computer(self):
        for text in ("It stays in this browser tab.", "Click any book.", "Move the mouse over it with the mouse.", "Hover to read.", "Tap the gear."):
            with self.subTest(text):
                self.assertEqual(len(self.faults(page=f"<p>{text}</p>")), 1)
                self.assertEqual(len(self.faults(swift=f'Text("{text}")\n')), 1)
                self.assertEqual(len(self.faults(index={"card": text})), 1)

    def test_words_that_are_right(self):
        self.assertEqual(self.faults(page="<p>A cat-and-mouse game. A mouse has 70 million neurons. A zero-click attack.</p>"), [])
        self.assertEqual(self.faults(page="<script>x('click me')</script><style>a:hover{}</style><noscript>Click here</noscript><!-- click -->"), [])
        self.assertEqual(self.faults(swift='// "click"\nmodel.trace("clock click")\n'), [])

    def test_words_that_are_spoken(self):
        self.assertEqual(len(self.faults(page='<img alt="Click the drawing">')), 1)

    def test_a_known_word_grows_goes_and_needs_a_reason(self):
        row = {"place": "a.html", "term": "click", "times": 1, "why": "the owner's words", "date": "2026-12-23"}
        self.assertEqual(self.faults(page="click", known=[row]), [])
        self.assertEqual(len(self.faults(page="click click", known=[row])), 1)
        self.assertIn("bring the known row down", self.faults(page="", known=[row])[0])
        self.assertEqual(len(self.faults(page="click", known=[{**row, "why": ""}])), 1)
        self.assertIn("does not show", self.faults(known=[{**row, "place": "b.html"}])[0])


if __name__ == "__main__":
    unittest.main()
