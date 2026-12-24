#!/usr/bin/env python3
"""Checks that each privacy manifest declares exactly the required-reason API categories its target's code uses.

Apple refuses an upload whose code uses a required-reason API that its privacy manifest does not declare
(https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api). The symbol lists
below are Apple's, from the five categories of NSPrivacyAccessedAPIType as read on 15 December 2026 (rejection audit
R01: a systemUptime call came in with no declaration).

How it works: for each shipping target it reads the target's Swift, C and Objective-C sources (the lists mirror
project.yml), drops comments (string literals and their interpolations stay, so a call inside "\\(...)" counts), and
looks for every symbol on Apple's lists. Code under #if DEBUG counts as well: the check is strict on purpose, so a
symbol must be declared or removed. Then it compares the categories found with the categories the target's
PrivacyInfo.xcprivacy declares, and checks every declared reason against Apple's codes for that category. Any
difference fails with exit status 1 and says which file and line, or which category, is wrong.

Usage: python3 tools/check-privacy.py   (from the repository root; Python 3 standard library only)
"""
import os, sys; sys.path[:] = [p for p in sys.path if __name__ != "__main__" or os.path.realpath(p) not in (os.path.dirname(os.path.realpath(__file__)), os.getcwd())]   # Python's own modules alone
import plistlib
import re

# Shipping targets: the manifest, and the code compiled into that target (project.yml, targets ArtificialMinds and
# TodaysPictureWidget; both link the AMCore package).
TARGETS = {
    "app": ("App/Resources/PrivacyInfo.xcprivacy", ["App", "Widget/TodayViews.swift", "AMCore/Sources"]),
    "widget": ("Widget/PrivacyInfo.xcprivacy", ["Widget", "AMCore/Sources"]),
}

# Apple's symbols per category. getattrlist and its relatives are in two categories.
GETATTR = r"\b(getattrlist|getattrlistbulk|fgetattrlist|getattrlistat)\b"
CATEGORIES = {
    "NSPrivacyAccessedAPICategoryFileTimestamp": [
        r"\b(creationDate|modificationDate|fileModificationDate|contentModificationDate|contentModificationDateKey|creationDateKey)\b",
        r"\b(NSFileCreationDate|NSFileModificationDate|NSURLContentModificationDateKey|NSURLCreationDateKey)\b",
        GETATTR,
        r"\b(fstat|fstatat|lstat)\b",
        r"\bstat\s*\(",
    ],
    "NSPrivacyAccessedAPICategorySystemBootTime": [
        r"\b(systemUptime|mach_absolute_time)\b",
    ],
    "NSPrivacyAccessedAPICategoryDiskSpace": [
        r"\b(volumeAvailableCapacity\w*|volumeTotalCapacity\w*|systemFreeSize|systemSize)\b",
        r"\b(NSFileSystemFreeSize|NSFileSystemSize|NSURLVolumeAvailableCapacity\w*|NSURLVolumeTotalCapacityKey)\b",
        r"\b(statfs|statvfs|fstatfs|fstatvfs)\b",
        GETATTR,
    ],
    "NSPrivacyAccessedAPICategoryActiveKeyboards": [
        r"\bactiveInputModes\b",
    ],
    "NSPrivacyAccessedAPICategoryUserDefaults": [
        r"\b(UserDefaults|NSUserDefaults)\b",
        r"@AppStorage\b",
    ],
}
# Apple's approved reason codes per category.
REASONS = {
    "NSPrivacyAccessedAPICategoryFileTimestamp": {"DDA9.1", "C617.1", "3B52.1", "0A2A.1"},
    "NSPrivacyAccessedAPICategorySystemBootTime": {"35F9.1", "8FFB.1", "3D61.1"},
    "NSPrivacyAccessedAPICategoryDiskSpace": {"85F4.1", "E174.1", "7D9E.1", "B728.1"},
    "NSPrivacyAccessedAPICategoryActiveKeyboards": {"3EC4.1", "54BD.1"},
    "NSPrivacyAccessedAPICategoryUserDefaults": {"CA92.1", "1C8F.1", "C56D.1", "AC6B.1"},
}
EXTENSIONS = (".swift", ".m", ".mm", ".c", ".h", ".cpp")


def strip_comments(src):
    """The source with // and /* */ comments blanked (newlines kept). Strings stay; their interpolations are code."""
    out, i, n = [], 0, len(src)
    # A stack of contexts: "code" (with the paren depth of an interpolation) or a string ('"' or '"""').
    stack = [["code", 0]]
    while i < n:
        top = stack[-1]
        c = src[i]
        if top[0] == "code":
            if src.startswith("//", i):
                j = src.find("\n", i)
                j = n if j < 0 else j
                out.append(" " * (j - i)); i = j; continue
            if src.startswith("/*", i):
                depth, j = 1, i + 2
                while j < n and depth:
                    if src.startswith("/*", j): depth += 1; j += 2
                    elif src.startswith("*/", j): depth -= 1; j += 2
                    else: j += 1
                out.append(re.sub(r"[^\n]", " ", src[i:j])); i = j; continue
            if src.startswith('"""', i):
                stack.append(['"""', 0]); out.append('"""'); i += 3; continue
            if c == '"':
                stack.append(['"', 0]); out.append(c); i += 1; continue
            if len(stack) > 1:
                if c == "(":
                    top[1] += 1
                elif c == ")":
                    if top[1] == 0:
                        stack.pop(); out.append(c); i += 1; continue
                    top[1] -= 1
            out.append(c); i += 1; continue
        # Inside a string.
        if c == "\\" and i + 1 < n:
            if src[i + 1] == "(":
                stack.append(["code", 0]); out.append("\\("); i += 2; continue
            out.append(src[i:i + 2]); i += 2; continue
        if top[0] == '"""' and src.startswith('"""', i):
            stack.pop(); out.append('"""'); i += 3; continue
        if top[0] == '"' and c == '"':
            stack.pop(); out.append(c); i += 1; continue
        if top[0] == '"' and c == "\n":   # an unclosed one-line string: give up on it
            stack.pop()
        out.append(c); i += 1
    return "".join(out)


def files(paths):
    for p in paths:
        if os.path.isfile(p):
            yield p
        for root, _, names in os.walk(p):
            for name in sorted(names):
                if name.endswith(EXTENSIONS):
                    yield os.path.join(root, name)


def uses(paths):
    """{category: [(file, line, symbol)]} for every required-reason symbol in the code."""
    found = {}
    for f in files(paths):
        code = strip_comments(open(f, encoding="utf-8").read())
        for no, line in enumerate(code.split("\n"), 1):
            for cat, pats in CATEGORIES.items():
                for pat in pats:
                    for m in re.finditer(pat, line):
                        found.setdefault(cat, []).append((f, no, m.group(0).strip()))
    return found


def declared(manifest):
    with open(manifest, "rb") as fh:
        d = plistlib.load(fh)
    out = {}
    for e in d.get("NSPrivacyAccessedAPITypes", []):
        out.setdefault(e.get("NSPrivacyAccessedAPIType", ""), []).extend(e.get("NSPrivacyAccessedAPITypeReasons", []))
    return out


def main():
    os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    # The test of the comment stripper itself: a symbol in a comment is ignored, one in an interpolation is not.
    probe = 'let a = 1 // systemUptime\n/* mach_absolute_time */ let s = "x \\(ProcessInfo.processInfo.systemUptime) // y"'
    assert "systemUptime" in strip_comments(probe).split("\n")[1] and "mach_absolute_time" not in strip_comments(probe)
    bad = []
    for name, (manifest, paths) in TARGETS.items():
        for p in paths:
            if not os.path.exists(p):
                bad.append(f"{name}: source path {p} is missing; update TARGETS in tools/check-privacy.py")
        used = uses(paths)
        decl = declared(manifest)
        print(f"== {name}: {manifest}")
        for cat in sorted(set(used) | set(decl)):
            where = used.get(cat, [])
            print(f"  {cat}: declared {decl.get(cat, 'no')}, used at {len(where)} place(s)")
            for f, no, sym in where:
                print(f"    {f}:{no}  {sym}")
            if where and cat not in decl:
                bad.append(f"{name}: {cat} is used ({where[0][0]}:{where[0][1]} {where[0][2]}) but {manifest} does not declare it")
            if cat in decl and not where:
                bad.append(f"{name}: {manifest} declares {cat}, but the target's code does not use it")
            if cat in decl:
                if cat not in REASONS:
                    bad.append(f"{name}: {cat} is not one of Apple's categories")
                elif not decl[cat] or set(decl[cat]) - REASONS[cat]:
                    bad.append(f"{name}: {cat} needs one or more of {sorted(REASONS[cat])}, has {decl[cat]}")
    if bad:
        for b in bad:
            print(f"::error::{b}")
        sys.exit(1)
    print("Privacy manifests declare exactly the required-reason APIs the shipping code uses.")


if __name__ == "__main__":
    main()
