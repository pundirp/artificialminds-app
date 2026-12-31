#!/usr/bin/env python3
"""Sets the words in Starter/app.json that a reader sees from the website's own files (step 5, 15 December 2026).

No tool made these fields: bundle-pages.py and refresh-hashes.py set only hash and bytes, and gallery-from-site.py the
picture records, so the cards' lines, a description, a subtitle and two chapter titles kept older wording after the
pages were refreshed from site commit aa3ec31. The words are the owner's and live on the website; this tool copies
them, verbatim, from where the website holds them. It writes no word of its own.

Where each field comes from (the table is FIELDS below; NOTES.md, sitting of step 5, has it too):

  piece.title                essay, gallery: the site map's <h2 class="pt"> for the piece's address
                             experiment: the site map's link to the experiment in its essay's "Experiments" list
  piece.card.line            the site map's <p class="blurb"> (the home page's card line; also search-index "b")
  piece.card.alt             the site map's picture for the piece (<div class="pic"> img alt; an experiment: its
                             drawing on the essay page's experiment card)
  piece.subtitle             essay, gallery: the page's <title>, the words after the piece's own title (and after
                             "by Pundir" and a colon); no words left means the piece has no subtitle
                             experiment: the site map's <span class="sl"> beside the experiment's link
  piece.label                experiment: the essay page's experiment card (<span class="no">, "Experiment 4")
  piece.description          the page's <meta name="description">
  piece.modified             the page's <meta property="article:modified_time">, when it is later than the index's. Most
                             pages still name a day before their last change (31 December 2026), and an earlier day would
                             take "Updated" in Latest away. An older one is listed for the website and changes nothing
  piece.date                 never written: the index has the exact day of some, the page the month alone. When its month
                             is not that of the page's <meta property="article:published_time">, the tool stops
  piece.image.alt            the page's <meta property="og:image:alt">
  piece.chapters[]           the site map's "Chapters" group: each <li>'s <span class="cn"> to num, its link's
                             words to title; the link's #fragment must equal the chapter's id. A chapter of the
                             index that the group leaves out stays while the site's search index has its heading,
                             and takes its words from there. A row set one step in (class "in": essay 9's twelve
                             networks) keeps an empty num. Where the site map prints no number and the page's own
                             Contents does (the Law, article 12), the page's number is taken
  piece.chapters[].sections[]
                             the numbered links under a chapter in the page's own Contents (<nav data-am-toc>), with
                             the page's numbers, words and ids, for every essay whose Contents has them. A chapter
                             that the index lists by itself (essay 9's networks) is no section
  piece.appendix[]           the site map's "Appendix" group: the letter in <span class="cn">, ". " and the link's
                             words to title; #fragment = id. The index's first entry, "Appendix", is the heading
                             over them: its id is that heading's in the search index, else the first part's
  piece.gallery.title        the site map's link to the gallery's second page (The Collection)
  pictures[] title, maker, note
                             stillpoint/data.js, through tools/gallery-from-site.py (checked here, not written)

Words are copied as the HTML parser gives them: character references decoded (&amp; &rsquo; &#8209; ...), runs of
white space (space, tab, line break, and the no-break space U+00A0) made one plain space, and the ends trimmed. <br>
counts as white space. Typographic characters stay as the site writes them: curly quotes (U+2018, U+2019, U+201C,
U+201D), the non-breaking hyphen U+2011, dashes and the middle dot are kept, never straightened. Nothing is shortened.

Rules:
- Only a field that Starter/app.json already has is written. A source on the site for a field the index lacks is
  listed, not added. A field the index has and the site has no source for is listed for the owner, never filled.
- A source that the mapping needs and cannot find stops the tool (exit 1) with the piece and the field: a missing
  page, a missing site map entry, a missing <title> or meta, a chapter list of another length or other ids.
- Nothing else in the file changes: the tool re-reads what it wrote and compares every other value.

Usage, from the repository root:
  tools/sync-index-words.py SITE_DIR             rewrite Starter/app.json from a copy of the site (a clone)
  tools/sync-index-words.py SITE_DIR --dry-run   print what would change, write nothing
  tools/sync-index-words.py SITE_DIR --structure also take appendix parts the site added, took out or moved (a change
                                                 of structure, made on purpose; without this the tool stops)
  tools/sync-index-words.py --check-bundle       the drift check (CI, Linux): no network, no site copy. Reads the
                                                 bundled pages through Pages/manifest.json and the site's search
                                                 index as bundled in Starter/search-index.json, and fails when a
                                                 word in Starter/app.json differs from them. The site map is not
                                                 bundled, so here titles, card lines and chapter titles are checked
                                                 against the search index ("t", "b", "h") and the essay page's
                                                 experiment cards, which carry the same words.
Standard library only.
"""
import html, json, os, re, sys, urllib.parse
from html.parser import HTMLParser

INDEX = "Starter/app.json"
SITE = "https://artificial-minds.org/"


# ---------------------------------------------------------------- a small DOM

VOID = {"area", "base", "br", "col", "embed", "hr", "img", "input", "link", "meta", "param", "source", "track", "wbr"}


class Node:
    __slots__ = ("tag", "attrs", "kids", "parent")

    def __init__(self, tag, attrs, parent):
        self.tag, self.attrs, self.kids, self.parent = tag, attrs, [], parent

    def classes(self):
        return (self.attrs.get("class") or "").split()

    def walk(self):
        for k in self.kids:
            if isinstance(k, Node):
                yield k
                yield from k.walk()

    def find_all(self, tag=None, cls=None):
        return [n for n in self.walk() if (tag is None or n.tag == tag) and (cls is None or cls in n.classes())]

    def find(self, tag=None, cls=None):
        hits = self.find_all(tag, cls)
        return hits[0] if hits else None

    def raw_text(self):
        out = []
        for k in self.kids:
            if isinstance(k, Node):
                out.append(" " if k.tag == "br" else k.raw_text())
            else:
                out.append(k)
        return "".join(out)

    def text(self):
        return words(self.raw_text())


class Tree(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.root = Node("#root", {}, None)
        self.cur = self.root

    def handle_starttag(self, tag, attrs):
        n = Node(tag, {k: (v or "") for k, v in attrs}, self.cur)
        self.cur.kids.append(n)
        if tag not in VOID:
            self.cur = n

    def handle_startendtag(self, tag, attrs):
        self.cur.kids.append(Node(tag, {k: (v or "") for k, v in attrs}, self.cur))

    def handle_endtag(self, tag):
        n = self.cur
        while n is not self.root and n.tag != tag:
            n = n.parent
        if n is not self.root:
            self.cur = n.parent

    def handle_data(self, data):
        self.cur.kids.append(data)


def parse(raw):
    t = Tree()
    t.feed(raw.decode("utf-8"))
    t.close()
    return t.root


def words(s):
    """The site's words as the index keeps them: entities decoded by the parser, white space (with U+00A0) made one
    plain space, ends trimmed. Nothing else changes."""
    return re.sub(r"[ \t\r\n\f ]+", " ", html.unescape(s)).strip()


# ---------------------------------------------------------------- reading a copy of the site

class Stop(Exception):
    pass


def stop(why):
    raise Stop(why)


class SiteDir:
    """A copy of the site on disk (a clone of pundirp/artificialminds)."""

    def __init__(self, root):
        self.root = root
        if not os.path.isfile(os.path.join(root, "index.html")):
            stop(f"{root} is not a copy of the site (no index.html)")

    def read(self, url):
        path = urllib.parse.unquote(url[len(SITE):] if url.startswith(SITE) else url)
        p = os.path.join(self.root, path)
        return open(p, "rb").read() if os.path.isfile(p) else None


class Bundle:
    """The pages as the app bundles them: Pages/manifest.json maps each address to its file in Pages/, and the site's
    search index is Starter/search-index.json (the same bytes; step 5 checked them against the site)."""

    def __init__(self):
        self.pages = json.load(open("Pages/manifest.json"))["pages"]

    def read(self, url):
        url = url if url.startswith(SITE) else SITE + url
        if url == SITE + "search-index.json":
            return open("Starter/search-index.json", "rb").read()
        e = self.pages.get(url)
        return open(os.path.join("Pages", e["name"]), "rb").read() if e else None


def page(site, url, what):
    raw = site.read(url)
    if raw is None:
        stop(f"{what}: {url} is not in the site copy")
    return parse(raw)


def meta(doc, key, url):
    for n in doc.find_all("meta"):
        if n.attrs.get("name") == key or n.attrs.get("property") == key:
            return words(n.attrs.get("content", ""))
    stop(f"{url}: no <meta {key}>")


def dates(p, doc):
    """The day a piece was last changed: the page's when it is later than the index's. And whether the page's day is older. Days are written
    2026-12-22, or 2026-12 when the month alone is known, and so compare as words do."""
    url, have = p["url"], p.get("modified") or ""
    said, came = meta(doc, "article:modified_time", url), meta(doc, "article:published_time", url)
    for day in (said, came):
        if not re.fullmatch(r"\d{4}-\d\d(-\d\d)?", day):
            stop(f"{url}: {day!r} is no day as the index writes them")
    if (p.get("date") or "")[:7] != came[:7]:
        stop(f"piece {p['id']}: the index says it came out in {p.get('date')}, and the page says {came}")
    return max(have, said), said < have


def head_title(doc, url):
    for n in doc.find_all("title"):
        if not any(a.tag == "svg" for a in ancestors(n)):
            return n.text()
    stop(f"{url}: no <title>")


def ancestors(n):
    n = n.parent
    while n is not None:
        yield n
        n = n.parent


def subtitle_from_title(full, title):
    """The words of the page's <title> after the piece's own title: "A Talking Machine of Your Own, by Pundir: how LLMs
    work, run locally" gives "how LLMs work, run locally". None when the <title> does not begin with the title or holds
    nothing more. The case of the title may differ ("Who learns faster, ..."), the words after it are kept as written."""
    if not full.lower().startswith(title.lower()):
        return None
    rest = full[len(title):]
    rest = re.sub(r"^,?\s*by Pundir", "", rest)
    rest = re.sub(r"^\s*:?\s*", "", rest)
    return rest or None


def fragment(href):
    return urllib.parse.urlsplit(href).fragment


def absolute(href, base):
    return urllib.parse.urldefrag(urllib.parse.urljoin(base, href))[0]


# ---------------------------------------------------------------- the site map

def site_map(site):
    url = SITE + "site-map/site-map.html"
    doc = page(site, url, "site map")
    entries = {}
    for li in doc.find_all("li", "proj"):
        h2 = li.find("h2", "pt")
        a = h2.find("a") if h2 else None
        if a is None:
            stop(f"site map: entry {li.attrs.get('id')} has no title link")
        addr = absolute(a.attrs["href"], url)
        e = {"title": a.text(), "blurb": None, "pic_alt": None, "chapters": [], "appendix": [], "subs": {}}
        b = li.find("p", "blurb")
        if b is not None:
            e["blurb"] = b.text()
        pic = li.find("div", "pic")
        if pic is not None and pic.find("img") is not None:
            e["pic_alt"] = words(pic.find("img").attrs.get("alt", ""))
        for grp in li.find_all("div", "grp"):   # since 22 December 2026: named groups of links, each with its label
            lbl = grp.find("p", "lbl")
            name = lbl.text() if lbl is not None else ""
            if name not in ("Chapters", "Appendix"):
                continue
            for item in grp.find_all("li"):
                cn, link = item.find("span", "cn"), item.find("a")
                num, title, at = cn.text() if cn else "", link.text(), fragment(link.attrs["href"])
                if "in" in item.classes():
                    num = ""   # a chapter inside another (essay 9's networks): no number, which is how the app knows it
                if name == "Chapters":
                    e["chapters"].append({"num": num, "title": title, "id": at})
                else:
                    e["appendix"].append({"title": f"{num}. {title}" if num else title, "id": at})
        for sub in li.find_all("span", "tx"):
            link = sub.find("a")
            if link is None:
                continue
            sl = sub.find("span", "sl")
            e["subs"][absolute(link.attrs["href"], url)] = {
                "title": words("".join(k if isinstance(k, str) else k.raw_text() for k in link.kids)),
                "line": sl.text() if sl is not None else None}
        entries[addr] = e
    if not entries:
        stop("site map: no <li class=\"proj\"> entries")
    return entries


def experiment_cards(site, essay_url):
    """The essay page's experiment cards: address to {label, title, line}."""
    doc = page(site, essay_url, "experiment cards")
    out = {}
    for a in doc.find_all("a", "card"):
        no, t, o = a.find("span", "no"), a.find("span", "t"), a.find("span", "o")
        if no is None or t is None:
            continue
        img = a.find("img")
        out[absolute(a.attrs["href"], essay_url)] = {"label": no.text(), "title": t.text(),
                                                     "line": o.text() if o is not None else None,
                                                     "alt": words(img.attrs.get("alt", "")) if img is not None else None}
    return out


# ---------------------------------------------------------------- the page's own Contents

def own_contents(doc):
    """What the page's Contents prints: {id: number} for each link with a number before it, and {chapter id: its numbered
    sections}. Both are empty for a page that has no Contents of its own (6a, 7)."""
    nav = next((n for n in doc.find_all("nav") if "data-am-toc" in n.attrs), None) or doc.find("nav", "contents")
    numbers, sections = {}, {}
    for li in nav.find_all("li") if nav else []:
        first = [n for n in li.walk() if n.tag in ("span", "a") and next(a for a in ancestors(n) if a.tag == "li") is li]
        link = next((n for n in first if n.tag == "a"), None)
        if link is None:
            continue
        at, num = fragment(link.attrs.get("href", "")), first[0].text() if first[0].tag == "span" else ""
        num = num if re.fullmatch(r"\d+(\.\d+)*|[IVX]+", num) else ""
        if num:
            numbers[at] = num
        over = next((a for a in ancestors(li) if a.tag == "li"), None)
        if over is not None and num:
            chapter = next(n for n in over.walk() if n.tag == "a")
            sections.setdefault(fragment(chapter.attrs["href"]), []).append({"num": num, "title": link.text(), "id": at})
    return numbers, sections


def numbered(chapters, doc):
    """The chapters with the numbers that the page prints, and the numbered sections that its Contents lists under them. A
    network of essay 9 keeps no number: the app knows it by that."""
    numbers, sections = own_contents(doc)
    ids = {n.attrs["id"] for n in doc.walk() if n.attrs.get("id")}
    listed = {c["id"] for c in chapters}
    out = []
    for c in chapters:
        c = dict(c, num=c["num"] or ("" if re.fullmatch(r"n\d+", c["id"]) else numbers.get(c["id"], "")))
        c.pop("sections", None)
        own = [s for s in sections.get(c["id"], []) if s["id"] not in listed]
        for s in own:
            if s["id"] not in ids:
                stop(f"section {s['num']} {s['title']!r}: nothing on the page has the id {s['id']!r}, to which its Contents leads")
        if own:
            c["sections"] = own
        out.append(c)
    return out


# ---------------------------------------------------------------- the mapping

def expected_words(index, site):
    """For every piece: {(piece id, field path): (words, source)}. A value of None means the source holds no words."""
    smap = site_map(site)
    heads = search_headings(site)
    want = {}
    by_id = {p["id"]: p for p in index["pieces"]}

    def put(pid, path, value, source):
        want[(pid, path)] = (value, source)

    for p in index["pieces"]:
        pid, url, kind = p["id"], p["url"], p["kind"]
        doc = page(site, url, f"piece {pid}")
        put(pid, "description", meta(doc, "description", url), "page: <meta name=\"description\">")
        put(pid, "image.alt", meta(doc, "og:image:alt", url), "page: <meta property=\"og:image:alt\">")
        put(pid, "modified", dates(p, doc)[0], "page: <meta property=\"article:modified_time\">")
        if kind == "experiment":
            parent = by_id.get(p.get("partOf"))
            if parent is None:
                stop(f"piece {pid}: partOf {p.get('partOf')!r} names no piece")
            e = smap.get(parent["url"])
            if e is None or url not in e["subs"]:
                stop(f"piece {pid}: the site map lists no link to {url} under {parent['url']}")
            s = e["subs"][url]
            put(pid, "title", s["title"], "site map: experiment link")
            put(pid, "subtitle", s["line"], "site map: <span class=\"sl\">")
            cards = experiment_cards(site, parent["url"])
            if url not in cards:
                stop(f"piece {pid}: {parent['url']} has no experiment card for {url}")
            put(pid, "card.alt", cards[url]["alt"], "essay page: experiment card img alt")
            put(pid, "label", cards[url]["label"], "essay page: experiment card <span class=\"no\">")
            continue
        e = smap.get(url)
        if e is None:
            stop(f"piece {pid}: the site map has no entry for {url}")
        put(pid, "title", e["title"], "site map: <h2 class=\"pt\">")
        put(pid, "card.line", e["blurb"], "site map: <p class=\"blurb\">")
        put(pid, "card.alt", e["pic_alt"], "site map: <div class=\"pic\"> img alt")
        sub = subtitle_from_title(head_title(doc, url), e["title"])
        put(pid, "subtitle", sub, "page: <title> after the piece's title")
        have = p.get("chapters") or []
        put(pid, "chapters", numbered(with_kept_chapters(have, e["chapters"], heads.get(url, [])), doc),
            "site map: the Chapters group, and the page's own Contents")
        put(pid, "appendix", with_appendix_heading(p.get("appendix") or [], e["appendix"], heads.get(url, [])),
            "site map: the Appendix group")
        if "gallery" in p:
            g = e["subs"].get(p["gallery"]["url"])
            if g is None:
                stop(f"piece {pid}: the site map lists no link to {p['gallery']['url']}")
            put(pid, "gallery.title", g["title"], "site map: link to the second page")
    return want


def search_headings(site):
    """Address to [(words, id)] of the page's headings, from the site's own search index."""
    raw = site.read(SITE + "search-index.json")
    if raw is None:
        stop("search-index.json is not in the site copy")
    return {SITE + e["u"]: [(words(h[0]), h[1]) for h in e.get("h", [])] for e in json.loads(raw)["pieces"]}


def with_kept_chapters(have, new, heads):
    """The site map's chapters, and in their places the index's own that the site map leaves out while the page still
    has them."""
    listed = {c["id"]: c for c in new}
    by_id = {}
    for t, i in heads:
        by_id.setdefault(i, t)
    if not {c["id"] for c in new} <= {c["id"] for c in have}:
        return new
    return [listed.get(c["id"]) or {"num": c.get("num", ""), "title": by_id[c["id"]], "id": c["id"]}
            for c in have if c["id"] in listed or c["id"] in by_id]


def with_appendix_heading(have, new, heads):
    """The index opens its appendix entries with the heading over them; the site map gives the parts alone."""
    if not new or not have or have[0]["title"] != "Appendix":
        return new
    at = next((i for t, i in heads if t == "Appendix"), new[0]["id"])
    return [{"title": "Appendix", "id": at}] + new


# ---------------------------------------------------------------- applying it

def get(p, path):
    o = p
    for k in path.split("."):
        if not isinstance(o, dict) or k not in o:
            return None
        o = o[k]
    return o


def set_(p, path, value):
    o = p
    keys = path.split(".")
    for k in keys[:-1]:
        o = o[k]
    o[keys[-1]] = value


def apply(index, want, structure=False):
    changes, unsourced, not_in_index = [], [], []
    compared = 0
    for p in index["pieces"]:
        pid = p["id"]
        for path in ("title", "label", "subtitle", "description", "modified", "card.line", "card.alt", "image.alt",
                     "gallery.title", "chapters", "appendix"):
            have = get(p, path)
            key = (pid, path)
            if key not in want:
                if have not in (None, [], ""):
                    unsourced.append((pid, path, have))
                continue
            new, source = want[key]
            if path in ("chapters", "appendix"):
                have = have or []
                if not have and not new:
                    continue
                if structure and path == "appendix" and [c["id"] for c in have] != [c["id"] for c in new]:
                    changes.append((pid, path, [c["title"] for c in have], [c["title"] for c in new], source))
                    set_(p, path, [{k: c[k] for k in ("title", "id")} for c in new])
                    compared += 2 * len(new)
                    continue
                if [c["id"] for c in have] != [expected_id(n, h) for h, n in zip(have, new)] or len(have) != len(new):
                    stop(f"piece {pid}: {path} ids differ from the site map ({[c['id'] for c in have]} against "
                         f"{[c['id'] for c in new]}); a chapter added, taken out or moved is a change of structure, "
                         "made on purpose (an appendix: --structure)")
                compared += 2 * len(have)
                for i, (h, n) in enumerate(zip(have, new)):
                    if n["id"].startswith(":~:text=") and slug(n["title"]) != h["id"]:
                        changes.append((pid, f"{path}[{i}].id", h["id"], slug(n["title"]), source + ", the title's slug"))
                        h["id"] = slug(n["title"])
                    if h.get("sections") != n.get("sections"):
                        changes.append((pid, f"{path}[{i}]", h.get("sections"), n.get("sections"), source))
                        h.pop("sections", None)
                        if n.get("sections"):
                            h["sections"] = n["sections"]
                    for f in ("num", "title"):
                        if f not in h:
                            if n.get(f):
                                not_in_index.append((pid, f"{path}[{i}].{f}", n[f]))
                            continue
                        if h[f] != n[f]:
                            changes.append((pid, f"{path}[{i}].{f}", h[f], n[f], source))
                            h[f] = n[f]
                continue
            if have is None:
                if new not in (None, ""):
                    not_in_index.append((pid, path, new))
                continue
            if new is None:
                stop(f"piece {pid}: {path} is {have!r} in the index, and its source ({source}) holds no words")
            compared += 1
            if have != new:
                changes.append((pid, path, have, new, source))
                set_(p, path, new)
    return changes, unsourced, not_in_index, compared


def slug(title):
    """The id the app gives a heading the site map reaches by a text fragment (6a, 7: the page's headings carry no id;
    the reader finds them by this slug, Contract/reader.js headingBySlug): lower case, apostrophes dropped, every other
    run of characters that are not letters or digits made one hyphen."""
    s = re.sub(r"[\u2018\u2019']", "", title.lower())
    return re.sub(r"[^a-z0-9]+", "-", s).strip("-")


def expected_id(new, have):
    """The site map's #fragment; for a text fragment, the slug of the title the index has now (so a reworded title is
    a change of words, and its id follows it)."""
    return slug(have["title"]) if new["id"].startswith(":~:text=") else new["id"]


def same_except(a, b, allowed, here=""):
    """True when a and b differ only at the paths in allowed."""
    if here in allowed:
        return True
    if type(a) is not type(b):
        return False
    if isinstance(a, dict):
        return list(a) == list(b) and all(same_except(a[k], b[k], allowed, f"{here}.{k}" if here else k) for k in a)
    if isinstance(a, list):
        return len(a) == len(b) and all(same_except(x, y, allowed, f"{here}[{i}]") for i, (x, y) in enumerate(zip(a, b)))
    return a == b


def pictures_check(index, site):
    """The gallery's words (title, maker, note) against stillpoint/data.js; gallery-from-site.py writes them."""
    raw = site.read(SITE + "stillpoint/data.js")
    if raw is None:
        return ["stillpoint/data.js is not bundled, so the pictures' title, maker and note are checked only by a run "
                "on a site copy (and by tools/gallery-from-site.py)"], []
    text = raw.decode("utf-8")
    start = text.index("window.GALLERY = ") + len("window.GALLERY = ")
    gallery = {o["id"]: o for o in json.loads(text[start:text.index("];", start) + 1])}
    notes, diffs = [], []
    for p in index.get("pictures", []):
        o = gallery.get(p["id"])
        if o is None:
            diffs.append(f"picture {p['id']}: not in data.js")
            continue
        for field, live in (("title", o["title"]), ("maker", o.get("artist")), ("note", o.get("note", ""))):
            if p.get(field, "" if field == "note" else None) != live:
                diffs.append(f"picture {p['id']}.{field}: index {p.get(field)!r}, data.js {live!r}")
    return notes, diffs


# ---------------------------------------------------------------- the drift check on the bundle

def check_bundle(index):
    """No site map in the bundle: each word is checked against the bundled pages and the bundled search index."""
    site = Bundle()
    search = json.loads(site.read("search-index.json"))
    by_url = {SITE + e["u"]: e for e in search["pieces"]}
    by_id = {p["id"]: p for p in index["pieces"]}
    bad, checked = [], 0

    def expect(pid, path, have, new, source):
        nonlocal checked
        checked += 1
        if have != new:
            bad.append(f"{pid} {path}: index {have!r}\n      {source}: {new!r}")

    cards, notes = {}, []
    for p in index["pieces"]:
        pid, url = p["id"], p["url"]
        raw = site.read(url)
        doc = parse(raw) if raw is not None else None
        if doc is None:
            # The gallery's pages are not bundled (the gallery is drawn natively); only the search index speaks for it.
            notes.append(f"{pid}: {url} is not bundled, so its description, share picture's alt and subtitle are "
                         "checked only by a run on a site copy")
        if doc is not None and "description" in p:
            expect(pid, "description", p["description"], meta(doc, "description", url), "page meta description")
        if doc is not None:
            expect(pid, "modified", p.get("modified"), dates(p, doc)[0], "page article:modified_time")
        if doc is not None and "image" in p and "alt" in p["image"]:
            expect(pid, "image.alt", p["image"]["alt"], meta(doc, "og:image:alt", url), "page og:image:alt")
        if "gallery" in p:
            g = by_url.get(p["gallery"]["url"])
            if g is None:
                bad.append(f"{pid}: the bundled search index has no entry for {p['gallery']['url']}")
            else:
                expect(pid, "gallery.title", p["gallery"].get("title"), words(g["t"]), "search index t")
        s = by_url.get(url)
        if s is None:
            bad.append(f"{pid}: the bundled search index has no entry for {url}")
            continue
        expect(pid, "title", p["title"], words(s["t"]), "search index t")
        if p["kind"] == "experiment":
            parent = by_id[p["partOf"]]["url"]
            if parent not in cards:
                cards[parent] = experiment_cards(site, parent)
            c = cards[parent].get(url)
            if c is None:
                bad.append(f"{pid}: {parent} has no experiment card for {url}")
                continue
            expect(pid, "title", p["title"], c["title"], "essay page experiment card")
            if "label" in p:
                expect(pid, "label", p["label"], c["label"], "essay page experiment card")
                expect(pid, "label", p["label"], words(s.get("l", "")), "search index l")
            if "subtitle" in p:
                expect(pid, "subtitle", p["subtitle"], c["line"], "essay page experiment card line")
            continue
        if "card" in p and "line" in p["card"]:
            expect(pid, "card.line", p["card"]["line"], words(s.get("b", "")), "search index b")
        if doc is not None and "subtitle" in p:
            expect(pid, "subtitle", p.get("subtitle"), subtitle_from_title(head_title(doc, url), p["title"]),
                   "page <title> after the title")
        heads = [words(h[0]) for h in s.get("h", [])]
        top = [words(h[0]) for h in s.get("h", []) if h[2] == 1]
        at = 0
        for i, c in enumerate(p.get("chapters", [])):
            # Each chapter title is a top heading of the page in the search index, in the index's order.
            checked += 1
            if c["title"] in top[at:]:
                at = top.index(c["title"], at) + 1
            else:
                bad.append(f"{pid} chapters[{i}].title: {c['title']!r} is not the next chapter heading in the bundled "
                           f"search index ({top})")
        # Wherever the page's own Contents prints a number, the index has it, and none where the page prints none.
        if doc is not None and own_contents(doc)[0]:
            have = p.get("chapters", [])
            for i, (c, n) in enumerate(zip(have, numbered([dict(c, num="") for c in have], doc))):
                expect(pid, f"chapters[{i}].num", c.get("num", ""), n["num"], "page's own Contents")
                expect(pid, f"chapters[{i}].sections", c.get("sections"), n.get("sections"), "page's own Contents")
        for i, c in enumerate(p.get("appendix", [])):
            checked += 1
            if c["title"] not in heads and c["title"] != "Appendix":
                bad.append(f"{pid} appendix[{i}].title: {c['title']!r} is not a heading in the bundled search index")
    return bad, checked, notes


# ---------------------------------------------------------------- main

def main(argv):
    if not os.path.isfile(INDEX):
        print(f"STOPPED: run from the repository root ({INDEX} not found)")
        return 1
    raw = open(INDEX, "rb").read()
    index = json.loads(raw)
    if json.dumps(index, ensure_ascii=False, indent=1).encode() != raw:
        print(f"STOPPED: {INDEX} is not in the form the tools write (json.dump, ensure_ascii=False, indent=1); "
              "a rewrite would change more than its words")
        return 1
    try:
        if "--check-bundle" in argv:
            bad, checked, notes = check_bundle(index)
            pic_notes, pic = pictures_check(index, Bundle())
            bad += pic
            notes += pic_notes
            if bad:
                print(f"FAILED: {len(bad)} word(s) in {INDEX} differ from the bundled pages and search index.")
                for b in bad:
                    print("  " + b)
                print("FIX: run tools/sync-index-words.py on the site copy the pages were bundled from, and commit "
                      "Starter/app.json with Pages/.")
                return 1
            print(f"OK: {checked} words in {INDEX} equal their sources in the bundled pages and search index.")
            for n in notes:
                print("  not covered: " + n)
            return 0
        args = [a for a in argv if not a.startswith("--")]
        if len(args) != 1:
            print(__doc__)
            return 2
        site = SiteDir(args[0])
        want = expected_words(index, site)
        before = json.loads(raw)
        changes, unsourced, not_in_index, compared = apply(index, want, "--structure" in argv)
        _, pic = pictures_check(index, site)
        behind = [f"{p['id']}: {meta(doc, 'article:modified_time', p['url'])}, and {p['modified']} here" for p in before["pieces"]
                  for doc in [page(site, p["url"], p["id"])] if dates(p, doc)[1]]
    except Stop as e:
        print(f"STOPPED: {e}")
        return 1

    pos = {p["id"]: i for i, p in enumerate(index["pieces"])}
    allowed = {f"pieces[{pos[pid]}].{path}" for pid, path, *_ in changes}
    if not same_except(before, index, allowed):
        print("STOPPED: the rewrite would change more than the listed words (a bug in this tool)")
        return 1

    print(f"{compared} fields compared with their sources in {args[0]}; "
          f"{len(index.get('pictures', []))} pictures' title, maker and note compared with stillpoint/data.js.")
    print(f"{len(changes)} field(s) changed:")
    for pid, path, old, new, source in changes:
        print(f"  {pid} {path}  [{source}]\n    old: {old}\n    new: {new}")
    print(f"{len(unsourced)} field(s) with words and no source on the site (left alone, for the owner):")
    for pid, path, have in unsourced:
        print(f"  {pid} {path}: {have!r}")
    print(f"{len(not_in_index)} source(s) on the site for a field the index does not have (not added):")
    for pid, path, new in not_in_index:
        print(f"  {pid} {path}: {new!r}")
    print(f"{len(behind)} page(s) name an older day of their last change than the index (for the website, nothing changed here):")
    for d in behind:
        print("  " + d)
    if pic:
        print(f"{len(pic)} picture word(s) differ from data.js (tools/gallery-from-site.py refreshes them on purpose):")
        for d in pic:
            print("  " + d)
    if "--dry-run" in argv:
        print("dry run: nothing written")
        return 0
    out = json.dumps(index, ensure_ascii=False, indent=1).encode()
    if out != raw:
        open(INDEX, "wb").write(out)
        print(f"wrote {INDEX} ({len(out)} bytes)")
    else:
        print(f"{INDEX} unchanged")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
