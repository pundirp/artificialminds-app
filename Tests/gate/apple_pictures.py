#!/usr/bin/env python3
"""The unit tests that need Apple's own systems, on macOS. Linux has another picture decoder and no iCloud backup.

  python3 Tests/gate/apple_pictures.py ImageResponseTests         the pictures
  python3 Tests/gate/apple_pictures.py DeepMutationStoreTests     the store, which stays out of the iCloud backup

testPublishedPrivacyAVIF... is written for macOS alone, and testTheStoreIsExcludedFromBackup skips itself on Linux. Each
has a row in the gate that asks for its own "passed" line. The program prints the result of each test and the errors,
filtered. Swift builds inside this copy of the repository. The tests make folders in the system's temporary
folder, and each removes its own: test_gate_tools.py holds them to that.
"""
import os, sys; sys.path[:] = [p for p in sys.path if __name__ != "__main__" or os.path.realpath(p) not in (os.path.dirname(os.path.realpath(__file__)), os.getcwd())]   # Python's own modules alone
import importlib.util
import re
import subprocess

if "scrub" not in sys.modules:                  # by its path: nothing else can stand in for it
    spec = importlib.util.spec_from_file_location("scrub", os.path.join(os.path.dirname(os.path.abspath(__file__)), "scrub.py"))
    sys.modules["scrub"] = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(sys.modules["scrub"])
scrub = sys.modules["scrub"]

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def main(name):
    keep = os.path.join(ROOT, ".gate", "swiftpm")
    p = subprocess.run(["nice", "-n", "10", "swift", "test", "--filter", name, "--cache-path", keep + "/cache", "--config-path", keep + "/config",
                        "--security-path", keep + "/security"], cwd=os.path.join(ROOT, "AMCore"), stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    lines = p.stdout.decode("utf-8", "replace").splitlines()
    said = [x.strip() for x in lines if re.match(r"Test Case .* (passed|failed|skipped)", x) or "error:" in x]
    for secret, word in scrub.names():
        said = [x.replace(secret, word) for x in said]
    print("\n".join(said[:60]))
    if p.returncode or not said:
        print(f"FAIL {name} ended with {p.returncode}")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(*sys.argv[1:]))
