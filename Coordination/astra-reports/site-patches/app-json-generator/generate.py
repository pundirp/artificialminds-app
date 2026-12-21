#!/usr/bin/env python3
"""Build the offline index from published files. Never contacts a server."""
import argparse, datetime, hashlib, tempfile
from pathlib import Path
from urllib.parse import quote, unquote, urlsplit, urljoin

# DOM and word mapping adapted from the app's tools/sync-index-words.py.
import html, json, os, re, sys, urllib.parse
from html.parser import HTMLParser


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


def fragment(href):
    return urllib.parse.urlsplit(href).fragment


def absolute(href, base):
    return address(href, base)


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
        ch = li.find("ol", "ch")
        if ch is not None:
            for item in [k for k in ch.kids if isinstance(k, Node) and k.tag == "li"]:
                cn, link = item.find("span", "cn"), item.find("a")
                e["chapters"].append({"num": cn.text() if cn else "", "title": link.text(),
                                      "id": fragment(link.attrs["href"])})
        ap = li.find("p", "appx")
        if ap is not None:
            for link in ap.find_all("a"):
                e["appendix"].append({"title": link.text(), "id": fragment(link.attrs["href"])})
        for sub in li.find_all("span", "tx"):
            link = sub.find("a")
            if link is None:
                continue
            sl = sub.find("span", "sl")
            row = sub.parent
            ic = row.find("span", "ic") if row is not None else None
            img = ic.find("img") if ic is not None else None
            e["subs"][absolute(link.attrs["href"], url)] = {
                "title": words("".join(k if isinstance(k, str) else k.raw_text() for k in link.kids)),
                "line": sl.text() if sl is not None else None,
                "pic_alt": words(img.attrs.get("alt", "")) if img is not None else None}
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
        out[absolute(a.attrs["href"], essay_url)] = {"label": no.text(), "title": t.text(),
                                                     "line": o.text() if o is not None else None}
    return out


# ---------------------------------------------------------------- the mapping

def expected_words(index, site):
    """For every piece: {(piece id, field path): (words, source)}. A value of None means the source holds no words."""
    smap = site_map(site)
    want = {}
    by_id = {p["id"]: p for p in index["pieces"]}

    def put(pid, path, value, source):
        want[(pid, path)] = (value, source)

    for p in index["pieces"]:
        pid, url, kind = p["id"], p["url"], p["kind"]
        doc = page(site, url, f"piece {pid}")
        put(pid, "description", meta(doc, "description", url), "page: <meta name=\"description\">")
        put(pid, "image.alt", meta(doc, "og:image:alt", url), "page: <meta property=\"og:image:alt\">")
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
            put(pid, "card.alt", s["pic_alt"], "site map: experiment drawing alt")
            cards = experiment_cards(site, parent["url"])
            if url not in cards:
                stop(f"piece {pid}: {parent['url']} has no experiment card for {url}")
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
        put(pid, "chapters", e["chapters"], "site map: <ol class=\"ch\">")
        put(pid, "appendix", e["appendix"], "site map: <p class=\"appx\">")
        if "gallery" in p:
            g = e["subs"].get(p["gallery"]["url"])
            if g is None:
                stop(f"piece {pid}: the site map lists no link to {p['gallery']['url']}")
            put(pid, "gallery.title", g["title"], "site map: link to the second page")
    return want



MAP = SITE + "site-map/site-map.html"
COLLECTION = SITE + "stillpoint/collection.html"
DATA = SITE + "stillpoint/data.js"
EXPERIMENT_IDS = {"c03-two-reports": "human-or-machine",
                  "c08-where-light-begins": "where-the-light-begins"}


def digest(data):
    return {"hash": hashlib.sha256(data).hexdigest(), "bytes": len(data)}


def address(value, base=SITE):
    u = urlsplit(urljoin(base, value))
    path = unquote(u.path, errors="strict")
    if (u.scheme != "https" or u.netloc != "artificial-minds.org" or
            not path.startswith("/") or ".." in path.split("/") or "\\" in path):
        stop("invalid site path: " + value)
    return SITE + quote(path.lstrip("/"), safe="/-._~")


class Folder:
    def __init__(self, root):
        self.root = Path(root).resolve(strict=True)
        self.snapshot = {}

    def read(self, url):
        rel = unquote(address(url)[len(SITE):])
        path = self.root / rel
        if (not path.is_file() or path.resolve() != path or
                any(x.startswith(".") for x in path.relative_to(self.root).parts)):
            stop("missing or unsafe file: " + rel)
        data = path.read_bytes()
        actual = digest(data)
        if self.snapshot.setdefault(rel, actual) != actual:
            stop("stale hash: " + rel)
        return data

    def record(self, url):
        url = address(url)
        return dict(url=url, **digest(self.read(url)))


def images(img):
    return dict(url=address(img.attrs["src"], MAP), width=int(img.attrs["width"]),
                height=int(img.attrs["height"]))


def piece(site, pid, kind, url, img, project, status, parent=None):
    doc = page(site, url, pid)
    if status not in ("live", "withdrawn", "held"):
        stop("bad status: " + pid)
    p = dict(site.record(url), id=pid, kind=kind, project=project,
             lang="en", status=status, card=images(img))
    fields = {m.attrs.get("property"): m.attrs.get("content") for m in doc.find_all("meta")}
    for key, field in [("date","published"), ("modified","modified")]:
        value = fields.get("article:" + field + "_time") or (parent or {}).get(key)
        if value:
            p[key] = value[:10]
    p["image"] = dict(url=address(fields["og:image"], url),
                      width=int(fields["og:image:width"]), height=int(fields["og:image:height"]))
    if parent:
        p["partOf"] = parent["id"]
    return p


def gallery(site, index):
    raw = site.read(DATA)
    index["gallery"] = dict(url=COLLECTION, data=DATA, **digest(raw))
    def array(name):
        start = re.search(r'(?m)^\s*(?:window\.)?' + name + r'\s*=\s*', raw.decode())
        if not start:
            stop("missing gallery array: " + name)
        arr = json.JSONDecoder().raw_decode(raw.decode(), start.end())[0]
        if not isinstance(arr, list):
            stop("invalid gallery array")
        return arr
    index["retired"] = array("GALLERY_RETIRED")
    for pic in array("GALLERY"):
        row = dict(id=pic["id"], title=pic["title"], maker=pic["artist"],
                   file=address(pic["src"], DATA), width=pic["w"], height=pic["h"],
                   url=COLLECTION+"#"+quote(pic["id"], safe=""), note=pic.get("note",""),
                   colour=pic["lc"], sizes={k: address(v, DATA) for k,v in pic["widths"].items()})
        if "was" in pic:
            row["was"] = pic["was"]
        index["pictures"].append(row)


def assemble(site):
    index = dict(schema="1.1", site=SITE, pieces=[], moved=[], pictures=[], files=[],
                 generated=datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"))
    projects = {}
    for li in page(site, MAP, "map").find_all("li", "proj"):
        pid = li.attrs["id"].removeprefix("p")
        if pid in projects:
            stop("duplicate map item " + pid)
        projects[pid] = li
    home = page(site, SITE+"index.html", "home")
    order = {}
    for link in home.find_all("a"):
        pid = link.attrs.get("data-id")
        if pid and "href" in link.attrs and re.fullmatch(r"\d+[a-z]*", pid):
            order[pid] = address(link.attrs["href"])
    if not order or order.keys() - projects.keys():
        stop("home and site map disagree")
    groups = {}
    for pid in dict.fromkeys([*order, *projects]):
        li = projects[pid]
        url = absolute(li.find("h2","pt").find("a").attrs["href"], MAP)
        if pid in order and address(url) != order[pid]:
            stop("different home link for " + pid)
        status = li.attrs.get("data-status", "live")
        if pid not in order and status == "live":
            stop("live piece missing on home: " + pid)
        project = re.match(r"\d+",pid)[0]
        kind = "gallery" if url == SITE+"stillpoint/stillpoint.html" else "essay"
        p = piece(site,pid,kind,url,li.find("div","pic").find("img"),project,status)
        index["pieces"].append(p)
        leader = groups.setdefault(project,pid)
        if leader != pid:
            p["partOf"] = leader
        if kind == "gallery":
            p["gallery"] = site.record(COLLECTION)
            continue
        cards = experiment_cards(site,url)
        p["experiments"] = []
        for sub in li.find_all("span","tx"):
            a = sub.find("a")
            if not a:
                continue
            link = absolute(a.attrs["href"], MAP)
            if link not in cards:
                continue
            stem = Path(urlsplit(link).path).stem
            eid = a.attrs.get("data-id") or EXPERIMENT_IDS.get(stem, re.sub(r"^c\d+-","",stem))
            icon = sub.parent.find("span","ic").find("img")
            index["pieces"].append(piece(site,eid,"experiment",link,icon,project,
                                         a.attrs.get("data-status",status),p))
            p["experiments"].append(eid)
        if len(p["experiments"]) != len(cards):
            stop("unmapped experiment on " + pid)
    by_id = {p["id"]:p for p in index["pieces"]}
    for (pid,key),(value,_) in expected_words(index,site).items():
        if value is not None:
            dest = by_id[pid]
            parts = key.split(".")
            for part in parts[:-1]:
                dest = dest[part]
            dest[parts[-1]] = value
    for p in index["pieces"]:
        for c in p.get("chapters",[]) + p.get("appendix",[]):
            c["id"] = expected_id(c,c)
    gallery(site,index)
    for file in sorted(site.root.rglob("*")):
        rel = file.relative_to(site.root)
        if (rel.parts[0] in ("stats","site-map","app.json") or
                any(x.startswith(".") for x in rel.parts) or not file.is_file()):
            continue
        url = SITE + quote(rel.as_posix(), safe="/-._~")
        if file.suffix.lower() == ".html":
            doc = parse(site.read(url))
            redirect = next((m for m in doc.find_all("meta")
                             if m.attrs.get("http-equiv","").lower()=="refresh"),None)
            if redirect:
                new = address(re.split(r"(?i)url\s*=",redirect.attrs["content"],1)[1].strip(" '\""),url)
                site.read(new)
                index["moved"].append(dict(old=url,new=new))
                for p in index["pieces"]:
                    if p["url"] == new:
                        p.setdefault("was",[]).append(url)
                continue
        index["files"].append(site.record(url))
    return index


def shown(index):
    return {str(p["id"]) for p in index["pieces"] if p.get("status","live") == "live"}


def validate(site,index,previous=None):
    if index["site"] != SITE or index["schema"] != "1.1":
        stop("wrong site or schema")
    for key in ("pieces","pictures"):
        ids = [str(x["id"]) for x in index[key]]
        if not all(ids) or len(ids) != len(set(ids)):
            stop("empty or duplicate id in " + key)
    live = shown(index)
    if not live:
        stop("no live pieces")
    if previous:
        old = shown(previous)
        if len(old-live)*2 > len(old):
            stop("more than half of the previous live pieces would disappear")
    def check(row,field="url"):
        raw = site.read(row[field])
        if digest(raw) != {k:row[k] for k in ("hash","bytes")}:
            stop("stale hash or size: " + row[field])
    files = set()
    for row in index["files"]:
        key = address(row["url"])
        if key in files:
            stop("duplicate file: " + key)
        files.add(key)
        check(row)
    def require(url):
        if address(url) not in files:
            stop("missing from files: " + url)
    for path in ("about/about.html","privacy/privacy.html","search-index.json","design/fonts/fonts.css"):
        require(path)
    check(index["gallery"],"data")
    for p in index["pieces"]:
        check(p)
        require(p["card"]["url"])
        require(p["image"]["url"])
        if "gallery" in p:
            check(p["gallery"])
        for row in p.get("files",[]):
            check(row)
    for pic in index["pictures"]:
        require(pic["file"])
        for url in pic["sizes"].values():
            require(url)


def build(folder, previous=None, check_only=False):
    site = Folder(folder)
    target = site.root / "app.json"
    if target.is_symlink():
        stop("output must not be a symlink")
    existing = target.read_bytes() if target.exists() else None
    old = json.loads(Path(previous).read_bytes()) if previous else (
        json.loads(existing) if existing is not None else None)
    index = assemble(site)
    if existing is not None and (check_only or previous is None):
        validate(Folder(folder),json.loads(existing),old)
    if check_only:
        if existing is None:
            stop("app.json is missing")
        saved = json.loads(existing)
        if dict(saved,generated=index["generated"]) != index:
            stop("app.json metadata or file list is stale")
    payload = (json.dumps(index,ensure_ascii=False,indent=1)+"\n").encode()
    validate(Folder(folder),json.loads(payload),old)
    if not check_only:
        fd, name = tempfile.mkstemp(dir=site.root,prefix=".app-json-")
        try:
            with os.fdopen(fd,"wb") as f:
                f.write(payload)
                f.flush()
                os.fsync(f.fileno())
            # Re-read all inputs after serialization, including the source map.
            for rel, expected in site.snapshot.items():
                if digest((site.root/rel).read_bytes()) != expected:
                    stop("stale hash during generation: " + rel)
            if (target.read_bytes() if target.exists() else None) != existing:
                stop("another writer changed app.json")
            os.chmod(name,0o644)
            os.replace(name,target)
        finally:
            Path(name).unlink(missing_ok=True)
    return index


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("folder",type=Path)
    cli.add_argument("--previous",type=Path,help="last published index for a changed site")
    cli.add_argument("--check",action="store_true",help="validate without writing")
    args = cli.parse_args()
    try:
        idx = build(args.folder,args.previous,args.check)
    except (Stop,OSError,ValueError,KeyError,TypeError,AttributeError,IndexError) as exc:
        sys.exit("FAIL: " + str(exc))
    print("OK",len(idx["pieces"]),"pieces,",len(idx["pictures"]),"pictures,",len(idx["files"]),"files")

