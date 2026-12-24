#!/usr/bin/env python3
"""Looks for words that make no sense in the iPhone and iPad app, or that are retired, in what the app shows.

  python3 Tests/words/check_words.py [--root FOLDER]

The words, each with its reason, and the places where they are known to stand are in Tests/words/words.json. It reads the
strings in the app's own code, Starter/app.json, and the text, the picture descriptions and the names for VoiceOver in the
bundled pages. A sentence that a page's script puts together while it runs is not seen. Python 3 standard library only.
"""
import os, sys; sys.path[:] = [p for p in sys.path if __name__ != "__main__" or os.path.realpath(p) not in (os.path.dirname(os.path.realpath(__file__)), os.getcwd())]   # Python's own modules alone
import argparse
import html.parser
import json
import re

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
APP = ("App", "Widget", "AMCore/Sources")       # most of the app's words stand in AMCore, in Words.swift
SPOKEN = ("alt", "aria-label", "title", "placeholder")


class Text(html.parser.HTMLParser):
    """What a page shows or says. What is inside a script, a style or a part that only shows with scripts off is left out."""
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.out, self.silent = [], 0

    def handle_starttag(self, tag, attrs):
        if tag in ("script", "style", "noscript", "template"):
            self.silent += 1
        self.out += [" | " + v + " | " for k, v in attrs if k in SPOKEN and v]

    def handle_startendtag(self, tag, attrs):
        self.out += [" | " + v + " | " for k, v in attrs if k in SPOKEN and v]

    def handle_endtag(self, tag):
        if tag in ("script", "style", "noscript", "template"):
            self.silent = max(0, self.silent - 1)

    def handle_data(self, data):
        if not self.silent:
            self.out.append(data)


def page_text(text):
    p = Text()
    p.feed(text)
    p.close()
    return re.sub(r"\s+", " ", "".join(p.out))


def swift_strings(text):
    """The strings of a Swift file, without the comments and without what goes to the tests' trace."""
    lines = [re.sub(r"(^|\s)//.*$", "", x) for x in text.splitlines()]
    return " | ".join(m[1] for x in lines if "trace(" not in x for m in re.finditer(r'"((?:[^"\\]|\\.)*)"', x))


def strings_of(value):
    if isinstance(value, dict):
        return [s for k, v in value.items() if k not in ("url", "hash") for s in strings_of(v)]
    if isinstance(value, list):
        return [s for v in value for s in strings_of(v)]
    return [value] if isinstance(value, str) else []


def shown(root):
    """[(place, text)]: a place is a file of the app, or the page's address without the site's name."""
    out = []
    for folder in APP:
        for base, _, files in os.walk(os.path.join(root, folder)):
            for name in sorted(files):
                if name.endswith(".swift"):
                    path = os.path.join(base, name)
                    with open(path, encoding="utf-8") as f:
                        out.append((os.path.relpath(path, root).replace(os.sep, "/"), swift_strings(f.read())))
    with open(os.path.join(root, "Starter", "app.json"), encoding="utf-8") as f:
        out.append(("Starter/app.json", " | ".join(strings_of(json.load(f)))))
    with open(os.path.join(root, "Pages", "manifest.json"), encoding="utf-8") as f:
        pages = json.load(f)["pages"]
    for url, page in sorted(pages.items()):
        if page["name"].endswith(".html"):
            with open(os.path.join(root, "Pages", page["name"]), encoding="utf-8", errors="replace") as f:
                out.append((url.split("/", 3)[-1], page_text(f.read())))
    return out


def check(root):
    """(faults, known, how much was read)"""
    with open(os.path.join(root, "Tests", "words", "words.json"), encoding="utf-8") as f:
        d = json.load(f)
    faults, known, places = [], [], shown(root)
    for t in d["terms"]:
        if not t.get("why", "").strip():
            faults.append(f"words.json: the term {t['id']} gives no reason")
    left = {(k["place"], k["term"]): k for k in d["known"]}
    for k in d["known"]:
        if not k.get("why", "").strip() or not re.fullmatch(r"\d{4}-\d\d-\d\d", k.get("date", "")):
            faults.append(f"words.json: the known row for {k['term']} in {k['place']} needs a reason and a date")
    if len(left) != len(d["known"]):
        faults.append("words.json: a place and a term have two known rows, make them one")
    for place, text in places:
        for t in d["terms"]:
            seen = list(re.finditer(t["pattern"], text, re.I))
            k = left.pop((place, t["id"]), None)
            allowed = k["times"] if k else 0
            said = "'..." + text[max(0, seen[-1].start() - 40):seen[-1].end() + 30].strip() + "...'" if seen else ""
            if len(seen) > allowed:
                faults.append(f"{place}: {t['id']} stands there {len(seen)} time(s), {allowed} known: {said}. {t['why']}")
            elif len(seen) < allowed:
                faults.append(f"{place}: {t['id']} stands there {len(seen)} time(s) and words.json knows {allowed}: bring the known row down")
            elif k:
                known.append(f"{place}: {t['id']}, {allowed} time(s). {k['why']}")
    faults += [f"words.json: a known row for {term} in {place}, which the app does not show" for place, term in left]
    return faults, known, len(places), len(d["terms"])


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--root", default=ROOT)
    a = ap.parse_args(argv)
    faults, known, places, terms = check(a.root)
    for k in known:
        print("KNOWN " + k)
    for f in faults:
        print("FAIL " + f)
    if faults:
        print(f"{len(faults)} place(s) to look at")
        return 1
    print(f"OK: {terms} terms looked for in {places} files and pages")
    return 0


if __name__ == "__main__":
    sys.exit(main())
