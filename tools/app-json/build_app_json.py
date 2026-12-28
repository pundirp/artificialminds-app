#!/usr/bin/env python3
"""Writes app.json, the one file by which every installed copy of the Artificial Minds app follows the website.

    python3 build_app_json.py SITE_FOLDER                     writes SITE_FOLDER/app.json
    python3 build_app_json.py SITE_FOLDER --out FILE          writes it somewhere else
    python3 build_app_json.py SITE_FOLDER --previous LIVE     also reads the app.json that is live now, for a piece that is taken off
    python3 build_app_json.py SITE_FOLDER --generated 2026-12-28T10:00:00Z    a given time instead of the clock's

SITE_FOLDER is the website exactly as it will be published, after every other step has written its files. The tool only
reads that folder, and the live file where one is named. It uses no network and nothing but Python's standard library. The
same folder gives the same bytes, but for the time in "generated".

A piece of the live file that the site no longer has is written once more, last in the list and with the status "withdrawn".
A reader who has it open at that moment keeps the page. Without the live file it is left out, and the page that was open
turns white (seen on an iPad with the app of 28 December 2026).

Every word that a reader sees is copied from the site. Where each field comes from:

  the list and its order    the cards of index.html (li.col); an essay's experiments follow it in the order of the site map
  title, card.line          the site map's entry (h2.pt, p.blurb). The home page must say the same, or the tool stops
  subtitle                  an article: the words of the page's <title> after its own title. An experiment: the line beside
                            its link in the site map
  description               the page's <meta name="description">
  image                     the page's og:image, with its width, height and alt
  card                      an article: the picture of its home card at its smallest size. A card drawn in layers has no one
                            picture, so there it is the site map's. An experiment: the picture of its card on the essay's page
  label                     the experiment's card on the essay's page ("Experiment 4")
  date, modified            the page's article:published_time and article:modified_time. Where the page names only the month
                            and feed.xml has the day, the feed's day is taken, because Latest is ordered by it
  chapters, appendix        the site map's groups "Chapters" and "Appendix". Where the site map prints no number for a chapter,
                            the number is the one in the page's own Contents
  chapters[].sections       the numbered links under a chapter in the page's own Contents, for the pages in SECTIONS alone
  was, moved                the pages that only send a reader on (<meta http-equiv="refresh">)
  gallery, pictures,        stillpoint/data.js
  retired
  hash, bytes               the file's own bytes in the folder
  files                     every other file that a page or a screen of the app can load

Three facts are nowhere on the site. Two stand below in LASTING: the short id by which the app has known each of the first
seventeen pieces since its first build, and for a few of them the day of the month. The third is SECTIONS, the articles whose
Contents in the app shows the sections too. Nothing has to be added to either. A new piece gets the id that the site's own search index gives its page, and keeps it as long as its address stays.

The tool stops, writes nothing and says why in one line when something is missing, when two places on the site disagree, or
when a chapter leads nowhere. Exit status 0: written. 1: stopped. 2: wrong arguments.
"""
import datetime, hashlib, html, json, os, posixpath, re, struct, sys, urllib.parse
from html.parser import HTMLParser

SITE = "https://artificial-minds.org/"

# address: (id in the app, the day it was first published where the page and the feed do not have it)
LASTING = {
    "stillpoint/stillpoint.html": ("1", None),
    "can-artificial-minds-feel/can-artificial-minds-feel.html": ("2a", None),
    "can-artificial-minds-feel/c01-mirror-search.html": ("mirror-search", None),
    "can-artificial-minds-feel/c03-two-reports.html": ("human-or-machine", None),
    "can-artificial-minds-feel/c05-grammar-trap.html": ("grammar-trap", None),
    "can-artificial-minds-feel/c09-stitched-movie.html": ("stitched-movie", None),
    "can-artificial-minds-feel/c08-where-light-begins.html": ("where-the-light-begins", None),
    "artificial-minds-and-the-law/artificial-minds-and-the-law.html": ("2b", None),
    "why-so-much-data/who-learns-faster-a-toddler-or-a-chatbot.html": ("3", None),
    "did-ai-write-this/a-likely-story.html": ("4", "2026-09-15"),
    "artificial-mind-of-your-own/a-talking-machine-of-your-own.html": ("5", None),
    "A-Salon-of-Witnesses/who-killed-aldous-finch.html": ("6a", "2026-07-30"),
    "A-Salon-of-Witnesses/how-attention-works-in-a-transformer.html": ("6b", None),
    "AI-future-canon/ai-future-canon.html": ("7", None),
    "feeding-an-ai-agent-the-facts/your-order-is-on-the-truck.html": ("8", None),
    "folding-a-protein-folding-a-shirt/folding-a-protein-folding-a-shirt.html": ("9", None),
    "lora-fine-tuning/same-camera-new-lens.html": ("10", None),
}

# The articles whose Contents in the app shows the numbered sections under each chapter, as the app's own index has them.
SECTIONS = {"artificial-minds-and-the-law/artificial-minds-and-the-law.html"}

GALLERY, COLLECTION, DATA = "stillpoint/stillpoint.html", "stillpoint/collection.html", "stillpoint/data.js"
# What a page or a screen of the app can load. The folders and files left out are never shown in the app.
KINDS = {".html", ".css", ".js", ".webp", ".jpg", ".jpeg", ".png", ".gif", ".svg", ".avif", ".woff2", ".woff", ".mp4", ".webm"}
NOT_SHOWN = ("stats/", "site-map/", "scripts/", "app/")


class Stop(Exception):
    pass


def stop(why):
    raise Stop(why)


# ------------------------------------------------------------------ a page as a tree

VOID = {"area", "base", "br", "col", "embed", "hr", "img", "input", "link", "meta", "param", "source", "track", "wbr"}


class Node:
    __slots__ = ("tag", "attrs", "kids", "parent")

    def __init__(self, tag, attrs, parent):
        self.tag, self.attrs, self.kids, self.parent = tag, attrs, [], parent

    def walk(self):
        for k in self.kids:
            if isinstance(k, Node):
                yield k
                yield from k.walk()

    def all(self, tag=None, cls=None):
        return [n for n in self.walk() if (tag is None or n.tag == tag) and (cls is None or cls in n.attrs.get("class", "").split())]

    def one(self, tag=None, cls=None):
        for n in self.walk():
            if (tag is None or n.tag == tag) and (cls is None or cls in n.attrs.get("class", "").split()):
                return n
        return None

    def raw(self):
        return "".join(k if isinstance(k, str) else " " if k.tag == "br" else k.raw() for k in self.kids)

    def text(self):
        return words(self.raw())


class Tree(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.root = self.cur = Node("#root", {}, None)

    def handle_starttag(self, tag, attrs):
        n = Node(tag, {k: v or "" for k, v in attrs}, self.cur)
        self.cur.kids.append(n)
        if tag not in VOID:
            self.cur = n

    def handle_startendtag(self, tag, attrs):
        self.cur.kids.append(Node(tag, {k: v or "" for k, v in attrs}, self.cur))

    def handle_endtag(self, tag):
        n = self.cur
        while n is not self.root and n.tag != tag:
            n = n.parent
        if n is not self.root:
            self.cur = n.parent

    def handle_data(self, data):
        self.cur.kids.append(data)


def words(s):
    """Runs of white space, the no-break space among them, become one plain space. Every other character stays as written."""
    return re.sub(r"[ \t\r\n\f\u00a0]+", " ", s).strip()


# ------------------------------------------------------------------ the folder

class Site:
    def __init__(self, root):
        self.root, self.trees = root, {}
        if not os.path.isfile(os.path.join(root, "index.html")):
            stop(f"{root} has no index.html, so it is not the published site")

    def bytes(self, path, why):
        p = os.path.join(self.root, path)
        if not os.path.isfile(p):
            stop(f"{path} is not in the folder ({why})")
        with open(p, "rb") as f:
            data = f.read()
        return data or stop(f"{path} is empty ({why})")

    def text(self, path, why):
        try:
            return self.bytes(path, why).decode("utf-8")
        except UnicodeDecodeError:
            stop(f"{path} is not UTF-8 text ({why})")

    def page(self, path, why):
        if path not in self.trees:
            raw = self.text(path, why)
            if "</html>" not in raw[-4000:].lower():
                stop(f"{path} does not end with </html>, so it is half written ({why})")
            t = Tree()
            t.feed(raw)
            t.close()
            self.trees[path] = t.root
        return self.trees[path]

    def json(self, path, why):
        try:
            return json.loads(self.text(path, why))
        except ValueError as e:
            stop(f"{path} cannot be read as JSON: {e}")

    def size(self, path, why):
        """Width and height of a picture in pixels, read from the file itself."""
        b = self.bytes(path, why)
        if b[:4] == b"RIFF" and b[8:12] == b"WEBP":
            if b[12:16] == b"VP8X":
                return 1 + int.from_bytes(b[24:27], "little"), 1 + int.from_bytes(b[27:30], "little")
            if b[12:16] == b"VP8 ":
                w, h = struct.unpack("<HH", b[26:30])
                return w & 0x3FFF, h & 0x3FFF
            if b[12:16] == b"VP8L":
                n = int.from_bytes(b[21:25], "little")
                return (n & 0x3FFF) + 1, (n >> 14 & 0x3FFF) + 1
        if b[:8] == b"\x89PNG\r\n\x1a\n":
            return struct.unpack(">II", b[16:24])
        if b[:2] == b"\xff\xd8":
            i = 2
            while i + 9 < len(b) and b[i] == 0xFF:
                if b[i + 1] in (0xC0, 0xC1, 0xC2):
                    h, w = struct.unpack(">HH", b[i + 5:i + 9])
                    return w, h
                i += 2 + int.from_bytes(b[i + 2:i + 4], "big")
        stop(f"the size of {path} cannot be read ({why})")


def address(path):
    return SITE + urllib.parse.quote(path)


def path_of(href, base):
    """The file in the folder that a link on the page `base` leads to, and the fragment. None for another site."""
    u = urllib.parse.urlsplit(urllib.parse.urljoin(SITE + urllib.parse.quote(base), href.strip()))
    if f"{u.scheme}://{u.netloc}/" != SITE:
        return None, ""
    p = urllib.parse.unquote(u.path).lstrip("/")
    return (p or "index.html"), urllib.parse.unquote(u.fragment)


def meta(site, path, key):
    for n in site.page(path, "a page of the list").all("meta"):
        if key in (n.attrs.get("name"), n.attrs.get("property")) and words(n.attrs.get("content", "")):
            return words(n.attrs["content"])
    stop(f"{path} has no <meta> {key}")


def checksum(site, path, why):
    b = site.bytes(path, why)
    return {"hash": hashlib.sha256(b).hexdigest(), "bytes": len(b)}


# ------------------------------------------------------------------ the site's own lists

def home_cards(site):
    """The cards of the home page, in order: address, title, line, picture (None for a card drawn in layers)."""
    out = []
    for n, li in enumerate(site.page("index.html", "the home page").all("li", "col"), 1):
        t = li.one("p", "title")
        a = t.one("a") if t else None
        tt = a.one("span", "tt") if a else None
        line = li.one("p", "blurb")
        if tt is None or line is None:
            stop(f"index.html: card {n} has no title link or no line under it")
        path, _ = path_of(a.attrs.get("href", ""), "index.html")
        if path is None:
            stop(f"index.html: card {n} leads to another site")
        if li.attrs.get("data-n") != str(n):
            stop(f"index.html: card {n} says it is number {li.attrs.get('data-n')!r}")
        art = li.one("span", "art")
        img = art.one("img") if art else None
        if img is None:
            stop(f"index.html: card {n} ({tt.text()}) has no picture")
        layers = any(c.startswith("fx-") and c != "fx-img" for c in img.attrs.get("class", "").split())
        out.append({"path": path, "title": tt.text(), "line": line.text(), "number": str(n),
                    "picture": None if layers else smallest(img)})
    if not out:
        stop("index.html has no cards (li.col)")
    return out


def smallest(img):
    """The address of a picture's smallest size, from its srcset, else its src."""
    sizes = []
    for part in img.attrs.get("srcset", "").split(","):
        m = re.fullmatch(r"\s*(\S+)\s+(\d+)w\s*", part)
        if m:
            sizes.append((int(m[2]), m[1]))
    return min(sizes)[1] if sizes else img.attrs.get("src", "")


def site_map(site):
    """The site map's entries by address."""
    base = "site-map/site-map.html"
    out = {}
    for li in site.page(base, "the site map").all("li", "proj"):
        h2 = li.one("h2", "pt")
        a, blurb = (h2.one("a") if h2 else None), li.one("p", "blurb")
        if a is None or blurb is None:
            stop(f"{base}: entry {li.attrs.get('id')} has no title link or no line")
        pic = li.one("div", "pic")
        img = pic.one("img") if pic else None
        e = {"title": a.text(), "line": blurb.text(), "picture": img.attrs.get("src") if img else None,
             "alt": words(img.attrs.get("alt", "")) if img else "", "chapters": [], "appendix": [], "experiments": [], "links": {}}
        path, _ = path_of(a.attrs.get("href", ""), base)
        for grp in li.all("div", "grp"):
            lbl = grp.one("p", "lbl")
            name = lbl.text() if lbl else ""
            for item in grp.all("li"):
                cn, link, sl = item.one("span", "cn"), item.one("a"), item.one("span", "sl")
                if link is None:
                    continue
                num, title = (cn.text() if cn else ""), words("".join(k if isinstance(k, str) else k.raw() for k in link.kids))
                to, frag = path_of(link.attrs.get("href", ""), base)
                if name in ("Chapters", "Appendix"):
                    if to != path:
                        stop(f"{base}: the {name.lower()} entry {title!r} of {path} leads to another page")
                    inner = "in" in item.attrs.get("class", "").split()   # a row set one step in keeps an empty number
                    e[name.lower()].append((("" if inner else num), title, frag))
                elif name == "Experiments":
                    e["experiments"].append((to, title, sl.text() if sl else None))
                else:
                    e["links"][to] = title
        out[path] = e
    return out


def experiment_cards(site, essay):
    """The cards of an essay's own experiments, by address: label, title, line, picture, alt."""
    out = {}
    for a in site.page(essay, "an essay with experiments").all("a", "card"):
        no, t, img = a.one("span", "no"), a.one("span", "t"), a.one("img")
        if no is None or t is None:
            continue
        to, _ = path_of(a.attrs.get("href", ""), essay)
        out[to] = {"label": no.text(), "title": t.text(), "picture": img.attrs.get("src") if img else None,
                   "alt": words(img.attrs.get("alt", "")) if img else ""}
    return out


def feed_days(site):
    """The day each page was first published, from feed.xml."""
    x = site.text("feed.xml", "the feed")
    if not x.rstrip().endswith("</feed>"):
        stop("feed.xml is half written")
    out = {}
    for e in re.findall(r"<entry>(.*?)</entry>", x, re.S):
        i, d = re.search(r"<id>([^<]+)</id>", e), re.search(r"<published>(\d{4}-\d\d-\d\d)", e)
        if i and d:
            out[path_of(html.unescape(i[1]), "index.html")[0]] = d[1]
    return out


def redirects(site):
    """Pages that only send a reader on: [(old, new)] with every step of a chain followed to its end."""
    to = {}
    for path in published(site):
        if not path.endswith(".html"):
            continue
        head = site.text(path, "a published page")[:6000]
        m = re.search(r'<meta\s+http-equiv="refresh"\s+content="\s*\d+\s*;\s*url=([^"]+)"', head, re.I)
        if m:
            new, _ = path_of(html.unescape(m[1]), path)
            if new is None:
                stop(f"{path} sends a reader to another site")
            to[path] = new
    out = []
    for old in sorted(to):
        new, seen = to[old], {old}
        while new in to:
            if new in seen:
                stop(f"{old} sends a reader round in a circle")
            seen.add(new)
            new = to[new]
        site.bytes(new, f"{old} sends a reader there")
        out.append((old, new))
    return out


def published(site):
    out = []
    for d, dirs, names in os.walk(site.root):
        dirs[:] = sorted(x for x in dirs if not x.startswith("."))
        rel = os.path.relpath(d, site.root).replace(os.sep, "/")
        out += [posixpath.normpath(posixpath.join(rel, n)) for n in sorted(names) if not n.startswith(".")]
    return out


# ------------------------------------------------------------------ one piece

def subtitle(site, path, title):
    for n in site.page(path, "a page of the list").all("title"):
        a = n.parent
        while a is not None and a.tag != "svg":
            a = a.parent
        if a is None:
            full = n.text()
            if not full.lower().startswith(title.lower()):
                return None
            rest = re.sub(r"^,?\s*by Pundir", "", full[len(title):])
            return re.sub(r"^\s*:?\s*", "", rest) or None
    stop(f"{path} has no <title>")


def slug(title):
    """The id the app's reader finds a heading by where the page gives it none (Contract/reader.js, headingBySlug)."""
    return re.sub(r"[^a-z0-9]+", "-", re.sub("[\u2018\u2019']", "", title.lower())).strip("-")


def own_contents(page):
    """What the page's own Contents prints: {id: number} for each link with a number before it, and {chapter's id: [(number,
    title, id) of each numbered link one step in]}. Both are empty for a page without a Contents."""
    nav = next((n for n in page.all("nav") if "data-am-toc" in n.attrs), None) or page.one("nav", "contents")
    numbers, under = {}, {}

    def rows(node, chapter):
        for li in (k for k in node.kids if isinstance(k, Node)):
            if li.tag != "li":
                rows(li, chapter)
                continue
            first = [n for n in li.walk() if n.tag in ("span", "a")]
            link = next((n for n in first if n.tag == "a"), None)
            if link is None:
                continue
            num = first[0].text() if first[0].tag == "span" else ""
            to = urllib.parse.unquote(link.attrs.get("href", "").partition("#")[2])
            if re.fullmatch(r"\d+(\.\d+)*|[IVX]+", num):
                numbers[to] = num
                if chapter:
                    under.setdefault(chapter, []).append((num, link.text(), to))
            rows(li, to)
    if nav:
        rows(nav, None)
    return numbers, under


def contents(site, path, e, heads_listed):
    """Chapters and appendix as the app wants them, with every one of them found on the page."""
    page = site.page(path, "an article")
    ids = {n.attrs["id"] for n in page.walk() if n.attrs.get("id")}
    heads = {slug(n.text()) for n in page.walk() if n.tag in ("h1", "h2", "h3", "h4")}

    def place(title, frag, what):
        if frag.startswith(":~:text="):
            if slug(title) not in heads:
                stop(f"{path}: no heading reads {title!r}, which the site map lists under {what}")
            return slug(title)
        if frag not in ids:
            stop(f"{path}: nothing on the page has the id {frag!r}, to which the {"page's own" if what == "Contents" else "site map's"} {what} entry {title!r} leads")
        return frag

    chapters = [{"num": n, "title": t, "id": place(t, f, "Chapters")} for n, t, f in e["chapters"]]
    numbers, under = own_contents(page)
    for c in chapters:
        if not c["num"] and not re.fullmatch(r"n\d+", c["id"]):   # a network of essay 9 keeps none: the app knows it by that
            c["num"] = numbers.get(c["id"], "")
        if path in SECTIONS and c["id"] in under:
            c["sections"] = [{"num": n, "title": t, "id": place(t, f, "Contents")} for n, t, f in under[c["id"]]]
    if path in SECTIONS and not any("sections" in c for c in chapters):
        stop(f"{path}: the page's own Contents has no numbered sections under its chapters, and the app shows them")
    appendix = [{"title": f"{n}. {t}" if n else t, "id": place(t, f, "Appendix")} for n, t, f in e["appendix"]]
    if appendix:   # the app opens the list with the heading over the parts, whose id the search index has
        over = next((h[1] for h in heads_listed if words(h[0]) == "Appendix"), None)
        appendix.insert(0, {"title": "Appendix", "id": place("Appendix", over, "Appendix") if over else appendix[0]["id"]})
    return chapters, appendix


def dates(site, path, days):
    known = re.compile(r"\d{4}(-(0[1-9]|1[0-2])(-(0[1-9]|[12]\d|3[01]))?)?")
    first, last = (re.sub(r"T.*", "", meta(site, path, "article:" + k)) for k in ("published_time", "modified_time"))
    for d in (first, last):
        if not known.fullmatch(d):
            stop(f"{path}: {d!r} is not a date (YYYY-MM-DD or YYYY-MM)")
    if len(first) == 7:
        for day in (LASTING.get(path, (None, None))[1], days.get(path)):
            if day and day.startswith(first) and not day.endswith("-01"):   # a month alone stands in the feed as its first day
                first = day
                break
    return first, last


def picture(site, src, base, alt, why):
    p, _ = path_of(src or "", base)
    if not src or p is None:
        stop(f"{base}: no picture ({why})")
    w, h = site.size(p, why)
    return {"url": address(p), "width": w, "height": h, "alt": alt}


def piece(site, path, kind, pid, title, sub, card, number, days, was, extra):
    first, last = dates(site, path, days)
    og, _ = path_of(meta(site, path, "og:image"), path)
    if og is None:
        stop(f"{path}: its og:image is on another site")
    site.bytes(og, f"the share picture of {path}")
    p = {"id": pid, "kind": kind, "title": title, "url": address(path), "date": first, "modified": last,
         "description": meta(site, path, "description")}
    if sub:
        p["subtitle"] = sub
    p["card"] = card
    p["image"] = {"url": address(og), "width": int(meta(site, path, "og:image:width")),
                  "height": int(meta(site, path, "og:image:height")), "alt": meta(site, path, "og:image:alt")}
    p["project"] = number
    p.update({k: v for k, v in extra.items() if k in ("partOf", "label")})
    p.update({"status": "live", "lang": "en"})
    p.update(checksum(site, path, "a page of the list"))
    old = [address(o) for o, n in was if n == path]
    if old:
        p["was"] = old
    p.update({k: v for k, v in extra.items() if k not in ("partOf", "label") and v})
    return p


# ------------------------------------------------------------------ the gallery

def gallery_data(site):
    text = site.text(DATA, "the gallery's list")

    def value(name):
        m = re.search(r"window\." + name + r"\s*=\s*", text)
        if not m:
            stop(f"{DATA} has no window.{name}")
        try:
            return json.JSONDecoder().raw_decode(text, m.end())[0]
        except ValueError as e:
            stop(f"{DATA}: window.{name} cannot be read: {e}")
    return value("GALLERY"), value("GALLERY_RETIRED")


def gallery(site):
    shown, retired = gallery_data(site)
    out, seen = [], set()
    for o in shown:
        for k in ("id", "src", "title", "artist", "w", "h", "lc"):
            if not o.get(k):
                stop(f"{DATA}: the picture {o.get('id') or o.get('title')!r} has no {k}")
        if o["id"] in seen:
            stop(f"{DATA}: two pictures have the id {o['id']!r}")
        seen.add(o["id"])

        def file(rel):
            p = posixpath.normpath(posixpath.join("stillpoint", rel))
            site.bytes(p, f"the picture {o['id']!r}")
            return p
        full = file(o["src"])
        if site.size(full, "a gallery picture") != (o["w"], o["h"]):
            stop(f"{DATA}: {o['id']!r} says {o['w']} by {o['h']}, and its file is {' by '.join(map(str, site.size(full, 'a picture')))}")
        r = {"id": o["id"], "title": words(o["title"]), "maker": words(o["artist"]), "note": words(o.get("note") or "")}
        r.update({"file": address(full), "width": o["w"], "height": o["h"],
                  "sizes": {k: address(file(v)) for k, v in sorted((o.get("widths") or {}).items(), key=lambda kv: int(kv[0]))},
                  "colour": o["lc"], "url": address(COLLECTION) + "#" + urllib.parse.quote(o["id"])})
        if o.get("was"):
            r["was"] = o["was"]
        out.append(r)
    if not out:
        stop(f"{DATA} lists no picture")
    both = [i for i in retired if i in seen]
    if both:
        stop(f"{DATA}: {both[0]!r} is shown and retired at once")
    return out, retired


# ------------------------------------------------------------------ all of it

def build(site, now):
    cards, smap, days, moves = home_cards(site), site_map(site), feed_days(site), redirects(site)
    names = {}
    for s in site.json("search-index.json", "the search index")["pieces"]:
        names[path_of(s["u"], "index.html")[0]] = s
    pictures, retired = gallery(site)

    def lasting(path):
        if path in LASTING:
            return LASTING[path][0]
        for old, new in moves:   # a piece that moved keeps its id
            if new == path and old in LASTING:
                return LASTING[old][0]
        s = names.get(path) or stop(f"{path} is not in search-index.json, so it has no id yet")
        return s["id"]

    def said(path, title):
        s = names.get(path) or stop(f"{path} is on the home page or the site map, and not in search-index.json")
        if words(s["t"]) != title:
            stop(f"{path}: the site map says {title!r}, search-index.json says {words(s['t'])!r}")

    listed = {c["path"] for c in cards}
    for path in smap:
        if path not in listed:
            stop(f"the site map lists {path}, and the home page has no card for it")
    pieces = []
    for c in cards:
        path = c["path"]
        e = smap.get(path) or stop(f"the home page has a card for {path}, and the site map does not list it")
        for k in ("title", "line"):
            if c[k] != e[k]:
                stop(f"{path}: the home page says {c[k]!r}, the site map says {e[k]!r}")
        said(path, e["title"])
        pid, extra = lasting(path), {}
        if path == GALLERY:
            extra["gallery"] = {"url": address(COLLECTION), "title": e["links"].get(COLLECTION) or stop(f"the site map does not list {COLLECTION}"),
                                **checksum(site, COLLECTION, "the gallery's second page")}
        else:
            extra["chapters"], extra["appendix"] = contents(site, path, e, names[path].get("h") or [])
            extra["experiments"] = [lasting(p) for p, _, _ in e["experiments"]]
        pic = picture(site, c["picture"], "index.html", e["alt"], "its home card") if c["picture"] else \
            picture(site, e["picture"], "site-map/site-map.html", e["alt"], "its picture on the site map")
        pic["line"] = e["line"]
        pieces.append(piece(site, path, "gallery" if path == GALLERY else "essay", pid, e["title"],
                            subtitle(site, path, e["title"]), pic, c["number"], days, moves, extra))
        own = experiment_cards(site, path) if e["experiments"] else {}
        for p, title, line in e["experiments"]:
            x = own.get(p) or stop(f"{path} has no card for the experiment {p}, which the site map lists")
            if x["title"] != title:
                stop(f"{p}: the site map says {title!r}, the essay's card says {x['title']!r}")
            said(p, title)
            pieces.append(piece(site, p, "experiment", lasting(p), title, line,
                                picture(site, x["picture"], path, x["alt"], f"the card of {p}"), c["number"], days, moves,
                                {"partOf": pid, "label": x["label"]}))

    ids = [p["id"] for p in pieces]
    for i in ids:
        if ids.count(i) > 1:
            stop(f"two pieces have the id {i!r}")
    data = checksum(site, DATA, "the gallery's list")
    named = {p["url"] for p in pieces} | {address(COLLECTION), address(DATA)}
    gone = {address(o) for o, _ in moves}
    files = []
    for path in published(site):
        u = address(path)
        if os.path.splitext(path)[1].lower() not in KINDS or path.startswith(NOT_SHOWN) or "/" not in path or u in named or u in gone:
            continue
        files.append({"url": u, **checksum(site, path, "a file of the site")})
    for must in ("about/about.html", "privacy/privacy.html", "design/fonts/fonts.css"):
        if address(must) not in {f["url"] for f in files}:
            stop(f"{must} is not in the folder, and the app shows it")
    return {"schema": "1.1", "generated": now, "site": SITE, "pieces": pieces,
            "moved": [{"old": address(o), "new": address(n)} for o, n in moves],
            "gallery": {"url": address(COLLECTION), "data": address(DATA), **data},
            "pictures": pictures, "retired": retired, "files": files}


def live_pieces(path):
    """The pieces of the app.json that is live now."""
    try:
        with open(path, "rb") as f:
            j = json.loads(f.read())
        out = [p for p in j["pieces"] if p["id"] and p["url"].startswith(SITE) and p["kind"] and p["title"]]
    except (OSError, ValueError, KeyError, TypeError, AttributeError):
        stop(f"{path} is not a whole app.json, so it cannot say which pieces were live")
    return out or stop(f"{path} lists no piece")


def withdrawn(index, before):
    """What the live file has and the site has no more: the words and the address, and no hash of a file that is gone."""
    here = {p["id"] for p in index["pieces"]} | {p["url"] for p in index["pieces"]}
    moved = {m["old"] for m in index["moved"]}
    keep = ("id", "kind", "title", "subtitle", "url", "date", "modified", "description", "project", "lang", "label")
    return [{**{k: p[k] for k in keep if k in p}, "status": "withdrawn"} for p in before
            if p["id"] not in here and p["url"] not in here and p["url"] not in moved]


def remarks(site, index):
    """Not faults: things worth a look before the file goes live."""
    out = []
    links = site.root + "/.well-known/apple-app-site-association"
    if os.path.isfile(links):
        with open(links, encoding="utf-8") as f:
            text = f.read()
        for p in index["pieces"]:
            if p["status"] == "live" and '"/' + urllib.parse.unquote(p["url"][len(SITE):]) + '"' not in text:
                out.append(f"{p['url'][len(SITE):]} has no line in .well-known/apple-app-site-association, so a link to it opens Safari and not the app")
    for p in index["pieces"]:
        if p["kind"] == "essay" and p["status"] == "live" and urllib.parse.unquote(p["url"][len(SITE):]) not in LASTING and "was" not in p \
                and not os.path.isfile(f"{site.root}/img/menu/p{p['id']}.webp"):
            out.append(f"the app's Menu looks for img/menu/p{p['id']}.webp, the drawing of the new essay {p['title']!r}, and shows the card's picture without it")
    return out


def main(argv):
    args, opts = [], {"--out": None, "--generated": None, "--previous": None}
    it = iter(argv)
    for a in it:
        if a in opts:
            opts[a] = next(it, None)
            if opts[a] is None:
                args = []
                break
        else:
            args.append(a)
    if len(args) != 1 or args[0].startswith("-"):
        print(__doc__)
        return 2
    now = opts["--generated"] or datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    try:
        if not re.fullmatch(r"\d{4}-\d\d-\d\dT\d\d:\d\d:\d\dZ", now):
            stop(f"{now!r} is not a time like 2026-12-28T10:00:00Z")
        site = Site(args[0].rstrip("/") or "/")
        index = build(site, now)
        out = opts["--out"] or os.path.join(site.root, "app.json")
        off = withdrawn(index, live_pieces(opts["--previous"])) if opts["--previous"] else []
        index["pieces"] += off
        data = (json.dumps(index, ensure_ascii=False, indent=1) + "\n").encode("utf-8")
        part = out + ".part"   # never half a file at the real name
        with open(part, "wb") as f:
            f.write(data)
        os.replace(part, out)
    except Stop as e:
        print(f"STOPPED: {e}")
        return 1
    except OSError as e:
        print(f"STOPPED: {e.strerror}: {e.filename}")
        return 1
    kinds = [p["kind"] for p in index["pieces"] if p["status"] == "live"]
    print(f"wrote {out}: {len(data)} bytes, {kinds.count('essay')} essays, {kinds.count('experiment')} experiments, "
          f"{len(index['pictures'])} pictures, {len(index['moved'])} moved pages, {len(index['files'])} other files")
    for p in off:
        print(f"LOOK: {p['title']!r} is no longer on the site and is marked as withdrawn")
    for r in remarks(site, index):
        print("LOOK: " + r)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
