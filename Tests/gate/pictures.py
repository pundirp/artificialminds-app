#!/usr/bin/env python3
"""Keeps the pictures of failed tries alone, each named by its test, from what `xcresulttool export attachments` wrote.

  python3 Tests/gate/pictures.py EXPORTED RESULTS.json OUT

No text file and no path is copied. RESULTS.json is what `xcresulttool get test-results tests` said. A screen
test with "pictures": false in the tree keeps none, nor does one whose name says that it opens a private screen.
"""
import json
import os
import re
import shutil
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "tree"))
import tree


def failed(node, out):
    """The tests with a failed try, by the name Xcode gives them."""
    if node.get("nodeType") == "Test Case":
        if '"Failed"' in json.dumps(node):
            out.add(node.get("nodeIdentifier"))
        return
    for child in node.get("children") or []:
        failed(child, out)


# These screens can show a person's name or message: the share sheet and the page with the message form.
PRIVATE = re.compile(r"Share|Copy|Message|About|HoldsStill")


def private(root):
    whole = tree.load(root)
    return {r["test"] for level in ("gate", "full") for r in tree.rows(whole, level) if r["kind"] == "screen" and (r.get("pictures") is False or PRIVATE.search(r["test"]))}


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
        mine = test.get("testIdentifier", "").startswith("TryM12Tests/")      # scratch: every picture of the tester's own tries
        if not mine and (test.get("testIdentifier") not in bad or re.sub(r"\(\)$", "", test["testIdentifier"]) in none):
            continue
        name = re.sub(r"\W+", "_", test["testIdentifier"])[-80:]
        for a in test.get("attachments", []):
            file = a.get("exportedFileName", "")
            tail = "-" + re.sub(r"\W+", "-", a.get("suggestedHumanReadableName", ""))[:60] if mine else ""
            if file.lower().endswith((".png", ".jpg", ".jpeg", ".heic")) and kept < (400 if mine else 60):
                kept += 1
                shutil.copy(os.path.join(exported, file), os.path.join(out, f"{name}-{kept:02d}{tail}{os.path.splitext(file)[1]}"))
    print(f"GATE pictures of failed tries kept: {kept}")


if __name__ == "__main__":
    main(*sys.argv[1:4])
