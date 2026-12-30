#!/usr/bin/env python3
"""Builds the small sites the follow-the-site UI test serves (UITests/FollowTheSiteUITests.swift).

  python3 Testing/follow-site/make-sites.py OUT

From the app's own copy of the site (Pages/ with its manifest, Starter/app.json, Starter/search-index.json) it writes:
  OUT/a         version A: the site exactly as the app ships it.
  OUT/b         version B: one essay's words changed (10, with a word found nowhere else), a new essay with its card
                and menu drawing (11), an essay removed (4), About changed (listed in the schema 1.1 top-level
                "files"), an experiment's title changed, a picture replaced under the same name (10's lora-art/hero.webp, listed in 10's "files"), a
                new gallery picture, and the search words of version B.
  OUT/bad-html  version B's files, with app.json an HTML error page answered with 200.
  OUT/bad-half  version B's files, with app.json half-built (three pieces).
  OUT/expect.json  what the test checks: the new word, titles, byte counts.

The words written here are test fixtures, served only to a simulator by the test server on 127.0.0.1. Standard
library only. No network.
"""
import hashlib
import json
import os
import shutil
import sys
from urllib.parse import urlsplit, unquote

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SITE = "https://artificial-minds.org/"
WORD = "zephyrquill"
NEW_SENTENCE = f"Version B of this page: {WORD.capitalize()} lanterns hum in the test."
ABOUT_SENTENCE = "Version B of About, served by the test server."
NEW_TITLE = "Follow Site Test Essay"
NEW_TEXT = "This essay exists only in version B."
PICTURE_TITLE = "Follow Site Test Picture"
EXPERIMENT_TITLE = "Follow Site Test Experiment"


def sha(b):
    return hashlib.sha256(b).hexdigest()


def path_of(address):
    return unquote(urlsplit(address).path).lstrip("/")


def write(folder, address_or_path, data):
    p = os.path.join(folder, path_of(address_or_path) if "://" in address_or_path else address_or_path)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "wb") as f:
        f.write(data)


def read(folder, address):
    with open(os.path.join(folder, path_of(address)), "rb") as f:
        return f.read()


def after_h1(page, html):
    s = page.decode("utf-8")
    i = s.index("</h1>") + len("</h1>")
    return (s[:i] + html + s[i:]).encode("utf-8")


def main():
    out = sys.argv[1]
    if os.path.exists(out):
        shutil.rmtree(out)
    a = os.path.join(out, "a")
    pages = os.path.join(ROOT, "Pages")
    with open(os.path.join(pages, "manifest.json")) as f:
        manifest = json.load(f)["pages"]
    for address, v in manifest.items():
        with open(os.path.join(pages, v["name"]), "rb") as f:
            write(a, address, f.read())
    with open(os.path.join(ROOT, "Starter", "app.json"), "rb") as f:
        app_a = f.read()
    with open(os.path.join(ROOT, "Starter", "search-index.json"), "rb") as f:
        search_a = f.read()
    write(a, "app.json", app_a)
    write(a, "search-index.json", search_a)

    b = os.path.join(out, "b")
    shutil.copytree(a, b)
    index = json.loads(app_a)
    pieces = index["pieces"]
    p10 = next(p for p in pieces if p["id"] == "10")

    # 1. Essay 10's words changed.
    page10 = after_h1(read(a, p10["url"]), f'<p class="follow-site-test">{NEW_SENTENCE}</p>')
    write(b, p10["url"], page10)
    p10["hash"], p10["bytes"] = sha(page10), len(page10)

    # 2. A picture replaced under the same name, listed with its new hash.
    hero = SITE + "lora-fine-tuning/lora-art/hero.webp"
    new_hero = read(a, SITE + "lora-fine-tuning/lora-art/candle-sun.webp")
    assert new_hero != read(a, hero)
    write(b, hero, new_hero)
    p10["files"] = [{"url": hero, "hash": sha(new_hero), "bytes": len(new_hero)}]

    # 3. A new essay with its card and its menu drawing.
    new_url = SITE + "follow-site-test/follow-site-test.html"
    new_page = ("<!DOCTYPE html><html lang=\"en\"><head><meta charset=\"utf-8\"><title>" + NEW_TITLE + "</title></head>"
                "<body><main><article><header class=\"hero-text\"><h1>" + NEW_TITLE + "</h1></header>"
                "<p>" + NEW_TEXT + "</p></article></main></body></html>").encode("utf-8")
    write(b, new_url, new_page)
    card = SITE + "follow-site-test/card.webp"
    write(b, card, read(a, SITE + "lora-fine-tuning/lora-art/cameras.webp"))
    write(b, SITE + "img/menu/p11.webp", read(a, SITE + "img/menu/p10.webp"))
    new_piece = {"id": "11", "kind": "essay", "url": new_url, "title": NEW_TITLE, "status": "live",
                 "date": "2026-12-18", "modified": "2026-12-18", "project": "11", "description": NEW_TEXT,
                 "card": {"url": card, "width": 700, "height": 402, "alt": "", "line": NEW_TEXT},
                 "hash": sha(new_page), "bytes": len(new_page), "chapters": [], "experiments": []}
    pieces.append(new_piece)

    # 4. An essay removed (4, A Likely Story, left out of the list).
    removed = next(p for p in pieces if p["id"] == "4")
    index["pieces"] = [p for p in pieces if p["id"] != "4"]

    # An experiment with another title (its page is as it was).
    next(p for p in pieces if p["id"] == "grammar-trap")["title"] = EXPERIMENT_TITLE

    # 5. About changed, listed in schema 1.1's top-level files.
    about = SITE + "about/about.html"
    new_about = after_h1(read(a, about), f'<p class="follow-site-test">{ABOUT_SENTENCE}</p>')
    write(b, about, new_about)
    index["schema"] = "1.1"
    index["files"] = [{"url": about, "hash": sha(new_about), "bytes": len(new_about)}]

    # 6. A new gallery picture.
    pic = dict(index["pictures"][0])
    pic["id"] = "follow-site-test-picture"
    pic["title"] = PICTURE_TITLE
    pic["url"] = SITE + "stillpoint/collection.html#follow-site-test-picture"
    index["pictures"].append(pic)

    app_b = json.dumps(index, ensure_ascii=False, indent=1).encode("utf-8")
    write(b, "app.json", app_b)

    # 7. The search words of version B: the new sentence in essay 10's lines.
    search = json.loads(search_a)
    entry = next(p for p in search["pieces"] if p["u"] == path_of(p10["url"]))
    line = list(entry["s"][0])
    line[0] = NEW_SENTENCE
    entry["s"].append(line)
    write(b, "search-index.json", json.dumps(search, ensure_ascii=False, separators=(",", ":")).encode("utf-8"))

    for name, body in [("bad-html", b"<!DOCTYPE html><html><head><title>Site not found</title></head><body>404</body></html>"),
                       ("bad-half", json.dumps(dict(index, pieces=index["pieces"][:3]), ensure_ascii=False).encode("utf-8"))]:
        shutil.copytree(b, os.path.join(out, name))
        write(os.path.join(out, name), "app.json", body)

    def version(name, change, base=a):          # scratch: other lists over the same files
        shutil.copytree(base, os.path.join(out, name))
        i = json.loads(app_a if base == a else app_b)
        change(i)
        write(os.path.join(out, name), "app.json", json.dumps(i, ensure_ascii=False, indent=1).encode("utf-8"))

    def named(i, title):
        out_ = {"Older List": "9", "Equal List": "8", "Newer List": "7", "No Date List": "6b", "Bad Date List": "5"}[title]
        i["pieces"] = [p for p in i["pieces"] if p["id"] != out_]

    def older(i): i["generated"] = "2026-12-01T07:00:00Z"; named(i, "Older List")
    def equal(i): named(i, "Equal List")
    def newer(i): i["generated"] = "2026-12-30T07:00:00Z"; named(i, "Newer List")
    def nodate(i): i.pop("generated", None); named(i, "No Date List")
    def baddate(i): i["generated"] = "yesterday"; named(i, "Bad Date List")
    def few(i): i["pieces"] = [p for p in i["pieces"] if p["id"] not in ("5", "8", "9", "6b")]
    def above(i): i["pictures"].insert(2, dict(pic))
    for f in (older, equal, newer, nodate, baddate, few, above):
        version(f.__name__, f)

    expect = {"word": WORD, "newSentence": NEW_SENTENCE, "aboutSentence": ABOUT_SENTENCE, "newTitle": NEW_TITLE,
              "newText": NEW_TEXT, "pictureTitle": PICTURE_TITLE, "experimentTitle": EXPERIMENT_TITLE, "removedTitle": removed["title"],
              "essayTitle": p10["title"], "heroBytesA": len(read(a, hero)), "heroBytesB": len(new_hero),
              "picturesA": len(json.loads(app_a)["pictures"]), "picturesB": len(index["pictures"])}
    with open(os.path.join(out, "expect.json"), "w") as f:
        json.dump(expect, f, indent=1)
    print(json.dumps(expect, indent=1))


if __name__ == "__main__":
    main()
