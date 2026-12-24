"""The log scan finds a home folder path and a killed step's line, and never repeats them."""
import os, sys; sys.path.sort(key=lambda p: os.path.realpath(p) in (os.path.dirname(os.path.realpath(__file__)), os.getcwd()))   # Python's own modules first
import contextlib
import io
import tempfile
import unittest

import scan_log

PATH = "/" + "Users/someone/work"


class ScanLog(unittest.TestCase):
    def run_on(self, *contents):
        with tempfile.TemporaryDirectory() as d:
            paths = []
            for i, c in enumerate(contents):
                paths.append(os.path.join(d, f"{i}.log"))
                with open(paths[-1], "wb") as f:
                    f.write(c)
            out = io.StringIO()
            with contextlib.redirect_stdout(out):
                status = scan_log.main(paths)
        return status, out.getvalue()

    def test_a_clean_log_passes(self):
        self.assertEqual(self.run_on(b"Test Case passed\nall good\n")[0], 0)

    def test_a_home_folder_path_fails_and_is_not_repeated(self):
        status, out = self.run_on(b"fine\n", b"fine\nbuilt in " + PATH.encode() + b"\n")
        self.assertEqual(status, 1)
        self.assertIn("1.log line 2", out)
        self.assertNotIn("someone", out)

    def test_a_killed_step_fails(self):
        self.assertEqual(self.run_on(b"x: line 4: 123 Alarm clock: 14\n")[0], 1)

    def test_bytes_that_are_not_text_do_not_hide_a_path(self):
        self.assertEqual(self.run_on(b"\xff\xfe\x00 " + PATH.encode() + b"\n")[0], 1)

    def test_an_empty_or_missing_log_fails(self):
        self.assertEqual(self.run_on(b"")[0], 1)
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(scan_log.main(["no-such-file.log"]), 1)
            self.assertEqual(scan_log.main([]), 2)


if __name__ == "__main__":
    unittest.main()
