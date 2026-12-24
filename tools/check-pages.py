#!/usr/bin/env python3
"""Checks a copy of the website's pages for what the app's reader layer looks for.

The app shows the site's own pages and adds a thin layer to them (Contract/reader.css, Contract/reader.js, and the CSS
in App/Reader/SiteWebView.swift). The layer finds its way by class names, ids and a few marks. When the site renames
one, the page still shows, but a feature of the app quietly stops working, with no error on either side. Once the app
follows app.json, a site change reaches every installed app at once, so the site's publish step runs this check first.

Usage:
  python3 tools/check-pages.py SITE_FOLDER [--index app.json] [--baseline tools/page-hooks.json] [--write-baseline]
  python3 tools/check-pages.py Pages --index Starter/app.json      (the pages bundled in the app)

SITE_FOLDER is either the published site (pages at their own paths, app.json at its top) or the app's Pages/ folder
(files named by manifest.json). The pages checked are the pieces in app.json (essays, experiments) and About and the
privacy policy.

What it reports, for each page:
  - the general hooks every essay should carry: the site's bar (header.am-band) or a running head (.runhead, nav.topnav or p.backnav), an h1 and its
    date line (.dateline, time, .date or .when beside it), the end mark [data-end], heading ids, and whether each
    Contents id in app.json is on the page;
  - the hooks of the seven app-side patches for site faults, and of the pop-up and full-size views (.modal,
    .clip-box, .clip-close), on the pages that have them.

With --baseline, a hook a page had in the baseline and has lost is a FAIL and the exit status is 1: the site renamed
something the app relies on. A hook gained, or one a page never had, is a note. --write-baseline writes the current
state as the new baseline. Standard library only. No network.
"""
import os, sys; sys.path[:] = [p for p in sys.path if __name__ != "__main__" or os.path.realpath(p) not in (os.path.dirname(os.path.realpath(__file__)), os.getcwd())]   # Python's own modules alone
import argparse
import json
from html.parser import HTMLParser
from urllib.parse import urlsplit, unquote

SITE = "https://artificial-minds.org/"
VOID = {"area", "base", "br", "col", "embed", "hr", "img", "input", "link", "meta", "param", "source", "track", "wbr"}


class Node:
    __slots__ = ("tag", "attrs", "parent", "children", "text")

    def __init__(self, tag, attrs, parent):
        self.tag, self.attrs, self.parent, self.children, self.text = tag, attrs, parent, [], []

    @property
    def classes(self):
        return (self.attrs.get("class") or "").split()

    def all(self):
        for c in self.children:
            yield c
            yield from c.all()

    def ancestors(self):
        p = self.parent
        while p is not None:
            yield p
            p = p.parent

    def words(self):
        out = list(self.text)
        for c in self.children:
            out.append(c.words())
        return " ".join(w for w in out if w).strip()


class Tree(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.root = Node("#root", {}, None)
        self.cur = self.root

    def handle_starttag(self, tag, attrs):
        n = Node(tag, {k: (v if v is not None else "") for k, v in attrs}, self.cur)
        self.cur.children.append(n)
        if tag not in VOID:
            self.cur = n

    def handle_startendtag(self, tag, attrs):
        self.cur.children.append(Node(tag, {k: (v if v is not None else "") for k, v in attrs}, self.cur))

    def handle_endtag(self, tag):
        n = self.cur
        while n is not None and n.tag != tag:
            n = n.parent
        if n is not None and n.parent is not None:
            self.cur = n.parent

    def handle_data(self, data):
        if data.strip():
            self.cur.text.append(data.strip())


def parse(html):
    t = Tree()
    t.feed(html)
    t.close()
    return t.root


def simple(node, sel):
    """One compound selector: tag, .class, #id, [attr] or [attr="v"], combined (no spaces)."""
    import re
    m = re.fullmatch(r'([a-z0-9]*)((?:[.#][\w-]+|\[[\w-]+(?:="[^"]*")?\])*)', sel)
    if not m:
        raise ValueError(sel)
    tag, rest = m.group(1), m.group(2)
    if tag and node.tag != tag:
        return False
    for kind, name, val in re.findall(r'([.#\[])([\w-]+)(?:="([^"]*)")?\]?', rest):
        if kind == "." and name not in node.classes:
            return False
        if kind == "#" and node.attrs.get("id") != name:
            return False
        if kind == "[":
            if name not in node.attrs:
                return False
            if val and node.attrs[name] != val:
                return False
    return True


def matches(node, selector):
    """A selector list (a, b) of compound selectors, optionally with one descendant step ("a b")."""
    for part in selector.split(","):
        steps = part.split()
        if not steps:
            continue
        if not simple(node, steps[-1]):
            continue
        if len(steps) == 1 or any(simple(a, steps[0]) for a in node.ancestors()):
            return True
    return False


def find(root, selector):
    return [n for n in root.all() if matches(n, selector)]


def closest(node, selector):
    for n in [node, *node.ancestors()]:
        if matches(n, selector):
            return n
    return None


def slug(t):
    import re
    t = (t or "").lower().replace("\u2018", "").replace("\u2019", "").replace("'", "")
    return re.sub(r"^-+|-+$", "", re.sub(r"[^a-z0-9]+", "-", t))


# The seven app-side patches (reports/site-refresh-proof.md, section 3) and the other selectors the layer styles. Each
# hook names the selector, what in the app relies on it, and where the rule is.
PATCH_HOOKS = [
    ("patch2 .shelf-head", ".shelf-head", "page 7's book cards stack at a large text size", "Contract/reader.css"),
    ("patch2 .shelf-title-wrap", ".shelf-title-wrap", "same", "Contract/reader.css"),
    ("patch2 .gcard", ".gcard", "page 9's network cards stack at a large text size", "Contract/reader.css"),
    ("patch2 .g-art", ".gcard .g-art", "same", "Contract/reader.css"),
    ("patch3 .choices", ".choices", "c03's buttons wrap at a larger text size", "App/Reader/SiteWebView.swift"),
    ("patch5 .modal", ".modal", "Escape reaches the pop-up; the pop-up sits under the app's bar", "Contract/reader.js, reader.css"),
    ("patch5 .modal-dialog", ".modal .modal-dialog", "the pop-up's height", "Contract/reader.css"),
    ("patch6 header.chapter[id]", "header.chapter[id]", "page 3's chapters, whose header stands before the text", "Contract/reader.js chapterAfter"),
    ("end nav.cr", "nav.cr", "the site's Continue reading, shown as the site has it; the article's end", "Contract/reader.css"),
    ("end appendix parts", "[data-apx2-part]", "the mark that lets the site fold its appendix; taken off, so it stays open", "Contract/reader.js"),
    ("clip .clip-box", ".clip-box", "page 5's full-size view below the app's bar", "Contract/reader.css"),
    ("clip .clip-close", ".clip-close", "same, its Close button", "Contract/reader.css"),
]


def check_page(html, piece):
    root = parse(html)
    out = {}
    # Since 22 December 2026 the site's bar is one band at the top of every page (header.am-band); the running head
    # stays only where it says what the page belongs to (page 7).
    rh = find(root, "header.am-band, .runhead, nav.topnav, p.backnav")
    out["runhead"] = bool(rh)
    h1s = [h for h in find(root, "h1") if not closest(h, "nav, #site-menu, #site-menu-all")]
    out["h1"] = bool(h1s)
    if h1s:
        h1 = h1s[0]
        head = closest(h1, ".hero-text, .page-head, .hero-plate, header, .hero") or h1.parent
        out["dateline"] = bool(find(head, ".dateline, time, .date, .when"))
    else:
        out["dateline"] = False
    out["data-end"] = bool(find(root, "[data-end]"))
    ids = {n.attrs.get("id") for n in root.all() if n.attrs.get("id")}
    out["heading ids"] = len(find(root, "h1[id], h2[id], h3[id]"))
    # Contents: each chapter id in app.json is on the page, or found by its words (patch 4, headingBySlug).
    chapters = (piece or {}).get("chapters", []) + (piece or {}).get("appendix", [])
    missing, by_words = [], []
    headings = [(h, slug(h.words())) for h in find(root, "h1, h2, h3, h4")]
    for c in chapters:
        cid = c.get("id")
        if not cid or cid in ids:
            continue
        want = slug(cid)
        if want and any(s and (s == want or s.startswith(want) or want.startswith(s)) for _, s in headings):
            by_words.append(cid)
        else:
            missing.append(cid)
    out["contents ids"] = f"{len(chapters) - len(missing) - len(by_words)} of {len(chapters)}"
    out["patch4 found by words"] = by_words
    out["contents id nowhere"] = missing
    imgs = find(root, "img")
    out["patch7 img without size"] = sum(1 for i in imgs if not (i.attrs.get("width") and i.attrs.get("height")))
    out["patches"] = sorted(name for name, sel, _, _ in PATCH_HOOKS if find(root, sel))
    return out


def load_pages(folder, index_path):
    """Returns [(address, label, html, piece)] for every page the app shows."""
    manifest_path = os.path.join(folder, "manifest.json")
    manifest = None
    if os.path.exists(manifest_path):
        with open(manifest_path) as f:
            manifest = json.load(f).get("pages")
    index_path = index_path or os.path.join(folder, "app.json")
    with open(index_path, encoding="utf-8") as f:
        index = json.load(f)
    site = index.get("site") or SITE
    pages = []
    for p in index.get("pieces", []):
        if p.get("kind") in ("essay", "experiment") and p.get("status", "live") == "live":
            pages.append((absolute(p["url"], site), p.get("id"), p))
    for path in ("about/about.html", "privacy/privacy.html"):
        pages.append((SITE + path, path.split("/")[0], None))
    out = []
    for address, label, piece in pages:
        if manifest is not None:
            entry = manifest.get(address)
            file = os.path.join(folder, entry["name"]) if entry else None
        else:
            file = os.path.join(folder, unquote(urlsplit(address).path).lstrip("/"))
        if not file or not os.path.exists(file):
            out.append((address, label, None, piece))
            continue
        with open(file, encoding="utf-8", errors="replace") as f:
            out.append((address, label, f.read(), piece))
    return out


def absolute(url, site):
    from urllib.parse import urljoin
    return urljoin(site, url)


GENERAL = ["runhead", "h1", "dateline", "data-end"]
GENERAL_WHY = {
    "runhead": "the site's bar or running head, hidden by the app; tidyTop moves the line that says what the page belongs to. Required",
    "h1": "the companion line and the cover title are placed by it. Required",
    "dateline": "the companion line goes after it; without it, after the h1 or its header. Optional",
    "data-end": "the end of the text for the reading place; without it, the end of the article. Optional, w6 contract",
}


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("folder")
    ap.add_argument("--index", help="app.json to read (default: FOLDER/app.json)")
    ap.add_argument("--baseline", help="a JSON file of hooks per page; a hook lost since then is a FAIL")
    ap.add_argument("--write-baseline", action="store_true", help="write the current hooks to --baseline")
    a = ap.parse_args()

    state = {}
    print("page | runhead | h1 | dateline | data-end | heading ids | contents ids | found by words (patch 4) | img without size (patch 7) | patch hooks")
    for address, label, html, piece in load_pages(a.folder, a.index):
        name = urlsplit(address).path.lstrip("/")
        if html is None:
            print(f"{label} {name} | PAGE MISSING")
            state[name] = {"missing": True}
            continue
        r = check_page(html, piece)
        yes = lambda k: "yes" if r[k] else "NO"
        print(f"{label} {name} | {yes('runhead')} | {yes('h1')} | {yes('dateline')} | {yes('data-end')} | {r['heading ids']} | "
              f"{r['contents ids']}{' (nowhere: ' + ', '.join(r['contents id nowhere']) + ')' if r['contents id nowhere'] else ''} | "
              f"{', '.join(r['patch4 found by words']) or '-'} | {r['patch7 img without size']} | {', '.join(r['patches']) or '-'}")
        state[name] = {"hooks": sorted([k for k in GENERAL if r[k]] + r["patches"] + (["heading ids"] if r["heading ids"] else [])),
                       "contents nowhere": r["contents id nowhere"]}

    print()
    print("Lacking, by hook:")
    for k in GENERAL:
        lack = [n for n, s in state.items() if not s.get("missing") and k not in s["hooks"]]
        print(f"  {k} ({GENERAL_WHY[k]}): {len(lack)} page(s){': ' + ', '.join(lack) if lack else ''}")
    for name, sel, why, where in PATCH_HOOKS:
        have = [n for n, s in state.items() if name in s.get("hooks", [])]
        print(f"  {name} ({why}; {where}): on {', '.join(have) if have else 'no page'}")

    status = 0
    for n, s in state.items():
        if s.get("missing"):
            print(f"FAIL {n}: the page named in app.json is not in the folder")
            status = 1
        elif s["contents nowhere"]:
            print(f"FAIL {n}: Contents ids in app.json with no heading on the page: {', '.join(s['contents nowhere'])}")
            status = 1
    if a.baseline and a.write_baseline:
        with open(a.baseline, "w") as f:
            json.dump({n: s.get("hooks", []) for n, s in sorted(state.items())}, f, indent=1, sort_keys=True)
            f.write("\n")
        print(f"baseline written: {a.baseline}")
    elif a.baseline:
        with open(a.baseline) as f:
            base = json.load(f)
        for n, hooks in sorted(base.items()):
            now = set(state.get(n, {}).get("hooks", []))
            if n not in state:
                print(f"note {n}: in the baseline, not among the pages now (removed or renamed)")
                continue
            for h in sorted(set(hooks) - now):
                print(f"FAIL {n}: lost {h}; the app relies on it (see the table above)")
                status = 1
            for h in sorted(now - set(hooks)):
                print(f"note {n}: gained {h}")
        for n in sorted(set(state) - set(base)):
            print(f"note {n}: a new page; it has {', '.join(state[n].get('hooks', [])) or 'none of the hooks'}")
    print("OK" if status == 0 else "STOPPED: fix the pages above, or agree the change with the app first")
    return status


if __name__ == "__main__":
    sys.exit(main())
