#!/usr/bin/env python3
"""Writes Starter/reading-minutes.json: how many minutes each essay takes, for Home's open card ("September 2026 · 22 min").

The words of the bundled page (Pages/) before its appendix, at 230 words a minute, rounded. The appendix starts at the
first id under `appendix` in Starter/app.json. Scripts, styles, drawings made of SVG, the site menu and the footer are not
counted. A page with no essay in it (the gallery, the experiments) gets no number. When app.json gives a piece `minutes`,
the app shows that one and this file only fills the gaps.

Run it after tools/bundle-pages.py. Usage: python3 tools/reading-minutes.py [--check]
--check writes nothing and stops (exit 1) when the file does not match the pages.
"""
import json, os, re, sys
from html.parser import HTMLParser

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(HERE, "Starter", "reading-minutes.json")
PER_MINUTE = 230
SKIP = {"script", "style", "svg", "template", "noscript", "nav", "footer", "head", "title"}
VOID = {"area", "base", "br", "col", "embed", "hr", "img", "input", "link", "meta", "source", "track", "wbr"}
INLINE = {"a", "abbr", "b", "bdi", "cite", "code", "dfn", "em", "i", "mark", "q", "s", "small", "span", "strong", "sub",
          "sup", "u", "var", "wbr"}


class Words(HTMLParser):
    def __init__(self, stop):
        super().__init__(convert_charrefs=True)
        self.stop, self.done, self.skipping, self.text = stop, False, [], []

    def handle_starttag(self, tag, attrs):
        if dict(attrs).get("id") == self.stop and self.stop:
            self.done = True
        if tag not in INLINE:
            self.text.append(" ")
        if tag in SKIP or (self.skipping and tag == self.skipping[-1]):
            if tag not in VOID:
                self.skipping.append(tag)

    def handle_endtag(self, tag):
        if self.skipping and tag == self.skipping[-1]:
            self.skipping.pop()
        if tag not in INLINE:
            self.text.append(" ")

    def handle_startendtag(self, tag, attrs):
        if tag not in INLINE:
            self.text.append(" ")

    def handle_data(self, data):
        if not self.done and not self.skipping:
            self.text.append(data)


def words(html, stop):
    html = re.sub(r"<!--\s*site-menu begin\s*-->.*?<!--\s*site-menu end\s*-->", " ", html, flags=re.S)
    p = Words(stop)
    p.feed(html)
    p.close()
    return sum(1 for w in "".join(p.text).split() if re.search(r"\w", w))


def main():
    index = json.load(open(os.path.join(HERE, "Starter", "app.json"), encoding="utf-8"))
    pages = json.load(open(os.path.join(HERE, "Pages", "manifest.json"), encoding="utf-8"))["pages"]
    minutes = {}
    for p in index["pieces"]:
        if p["kind"] != "essay" or p.get("status", "live") != "live" or p["url"] not in pages:
            continue
        stop = (p.get("appendix") or [{}])[0].get("id")
        html = open(os.path.join(HERE, "Pages", pages[p["url"]]["name"]), encoding="utf-8").read()
        if stop and not re.search(r"""\bid=["']?%s["'\s>]""" % re.escape(stop), html):
            sys.exit("STOPPED: %s has no element with the id %s" % (p["url"], stop))
        n = words(html, stop)
        minutes[p["url"]] = max(1, int(n / PER_MINUTE + 0.5))
        print("%-4s %6d words %3d min" % (p["id"], n, minutes[p["url"]]))
    text = json.dumps({"made": "tools/reading-minutes.py from Pages/", "minutes": minutes}, indent=1, sort_keys=True) + "\n"
    if "--check" in sys.argv:
        if not os.path.exists(OUT) or open(OUT, encoding="utf-8").read() != text:
            sys.exit("STOPPED: Starter/reading-minutes.json is out of date. Run python3 tools/reading-minutes.py")
        print("Starter/reading-minutes.json matches the pages")
    else:
        open(OUT, "w", encoding="utf-8").write(text)


main()
