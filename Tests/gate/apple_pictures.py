#!/usr/bin/env python3
"""The unit tests of pictures, on macOS, where Apple's own decoder judges them. Linux has another one.

  python3 Tests/gate/apple_pictures.py

One of them (testPublishedPrivacyAVIF...) is written for macOS alone, so no simulator and no Linux machine runs it. It
prints the result of each test and the errors, filtered. All that Swift writes stays in this copy of the repository.
"""
import os
import re
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import scrub

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def main():
    keep = os.path.join(ROOT, ".gate", "swiftpm")
    p = subprocess.run(["swift", "test", "--filter", "ImageResponseTests", "--cache-path", keep + "/cache", "--config-path", keep + "/config",
                        "--security-path", keep + "/security"], cwd=os.path.join(ROOT, "AMCore"), stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    lines = p.stdout.decode("utf-8", "replace").splitlines()
    said = [x.strip() for x in lines if re.match(r"Test Case .* (passed|failed|skipped)", x) or "error:" in x]
    for name, word in scrub.names():
        said = [x.replace(name, word) for x in said]
    print("\n".join(said[:60]))
    if p.returncode or not said:
        print(f"FAIL the picture tests ended with {p.returncode}")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
