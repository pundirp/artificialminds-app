#!/usr/bin/env python3
"""Keeps the pictures of failed tries alone, each named by its test, from what `xcresulttool export attachments` wrote.

  python3 Tests/gate/pictures.py EXPORTED RESULTS.json OUT

No text file and no path is copied. RESULTS.json is what `xcresulttool get test-results tests` said. A row of the
register with "pictures": false keeps none: its test opens a share sheet or the page with the message form. A suite of older
tests names such tests in "no_pictures".
"""
import json
import os
import re
import shutil
import sys


def failed(node, out):
    """The tests with a failed try, by the name Xcode gives them."""
    if node.get("nodeType") == "Test Case":
        if '"Failed"' in json.dumps(node):
            out.add(node.get("nodeIdentifier"))
        return
    for child in node.get("children") or []:
        failed(child, out)


def private(root):
    with open(os.path.join(root, "Tests", "REGISTER.json"), encoding="utf-8") as f:
        rows = json.load(f)["rows"]
    return {t for r in rows for t in (r["tests"] if r.get("pictures") is False else r.get("no_pictures", []))}


def main(exported, results, out, root=os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))):
    bad, none = set(), private(root)
    try:
        with open(results) as f:
            failed({"children": json.load(f).get("testNodes")}, bad)
        with open(os.path.join(exported, "manifest.json")) as f:
            tests = json.load(f)
    except (OSError, ValueError):
        print("GATE no pictures to keep")
        return
    os.makedirs(out, exist_ok=True)
    kept = 0
    for test in tests:
        if test.get("testIdentifier") not in bad or re.sub(r"\(\)$", "", test["testIdentifier"]) in none:
            continue
        name = re.sub(r"\W+", "_", test["testIdentifier"])[-80:]
        for a in test.get("attachments", []):
            file = a.get("exportedFileName", "")
            if file.lower().endswith((".png", ".jpg", ".jpeg", ".heic")) and kept < 60:
                kept += 1
                shutil.copy(os.path.join(exported, file), os.path.join(out, f"{name}-{kept:02d}{os.path.splitext(file)[1]}"))
    print(f"GATE pictures of failed tries kept: {kept}")


if __name__ == "__main__":
    main(*sys.argv[1:4])
