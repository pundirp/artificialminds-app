#!/usr/bin/env python3
"""The pages bundled in the app (Pages/ and Starter/) are complete and agree with each other.

Usage, from the repository root:
  python3 Tests/link/check_bundle.py                 the quick check: the bundle against itself, no network
  python3 Tests/link/check_bundle.py --site CLONE    also against a copy of the public website (link-drift)
  python3 Tests/link/check_bundle.py --json OUT      also writes every finding to a file

What it looks at:
  0. Pages/manifest.json and the files beside it agree, and each live piece in Starter/app.json has its page.
  1. Every link and every #anchor inside the bundle leads somewhere.
  2. Every file a page or a stylesheet names is in the bundle.
  3. Which outside hosts a page would ask for on load (a note: the app blocks them).
  4. Each piece has its card picture, its search entry and its Continue reading.
  5. The article numbers agree in the index, on Home, in the Menu and in Search.
  6. The old addresses lead to live pieces.
  7. Each picture of the gallery has the widget's four posters, made from the picture and the title as they are (Widget/README.md).
  8. With --site: each bundled file and the links file equal the site's own copy.

Prints one line per finding: "FAIL <check> <page>: <what>" or "note ...". Exit status 1 when there is a FAIL.
Taken from tools/fable-corners/check-bundle.py of the corners round (December 2026). Standard library only.
"""
import argparse, collections, hashlib, json, os, re, sys
from html.parser import HTMLParser
from urllib.parse import urljoin, urlsplit, unquote

SITE = "https://artificial-minds.org/"
OWN = {"artificial-minds.org", "www.artificial-minds.org", "pundirp.github.io"}
READER_PAGES = {"about/about.html", "privacy/privacy.html"}     # LinkRouter.readerPages
HOME = {"", "index.html", "404.html"}
SHORT = {"amzn.to", "amzn.eu", "amzn.asia", "a.co"}
# What the reader hides (SiteWebView.chromeCSS, reader.css): a link in here is never tapped in the app.
HIDDEN = {"id": {"site-menu", "site-menu-all", "share-panel", "write-h", "msg", "e-form", "done"},
          "class": {"site-menu", "menu-open", "menu-fallback", "runhead", "topnav", "backnav"}}
VOID = set("area base br col embed hr img input link meta param source track wbr".split())
out, results = [], {}


def say(kind, check, page, text):
    out.append(kind)
    results.setdefault(check, []).append({"kind": kind, "page": page, "text": text})
    print(f"{kind} {check} {page}: {text}")


class Page(HTMLParser):
    def __init__(self, html):
        super().__init__(convert_charrefs=True)
        self.ids, self.dupes, self.links, self.files, self.stack, self.refresh = set(), [], [], [], [], None
        self.css, self.instyle, self.inscript = [], False, False
        self.feed(html)
        self.close()

    def handle_starttag(self, tag, attrs):
        a = {k: (v or "") for k, v in attrs}
        if a.get("id"):
            if a["id"] in self.ids: self.dupes.append(a["id"])
            self.ids.add(a["id"])
        if tag == "a" and a.get("name"): self.ids.add(a["name"])
        hidden = bool(self.stack and self.stack[-1][1]) or a.get("id") in HIDDEN["id"] \
            or bool(HIDDEN["class"] & set(a.get("class", "").split())) or "data-site-chrome" in a
        if tag not in VOID: self.stack.append((tag, hidden))
        if tag in ("a", "area") and "href" in a: self.links.append((a["href"], hidden))
        if tag == "meta" and a.get("http-equiv", "").lower() == "refresh": self.refresh = a.get("content")
        for k in ("src", "poster", "data-src", "data-full", "data-layers"):
            # A number that opens into its digits holds them in data-full too (the site, 24 December 2026): no file.
            if a.get(k) and tag != "a" and not (k == "data-full" and a[k].isdigit()): self.files.append((a[k], tag, hidden, "tap" if k == "data-full" else "load"))
        for k in ("srcset", "imagesrcset"):
            for c in a.get(k, "").split(","):
                if c.strip(): self.files.append((c.split()[0], tag, hidden, "load"))
        if tag in ("image", "use"):
            h = a.get("href") or a.get("xlink:href")
            if h and not h.startswith("#"): self.files.append((h, tag, hidden, "load"))
        if tag == "link" and a.get("href"):
            rel = set(a.get("rel", "").lower().split())
            if rel & {"stylesheet", "preload", "icon", "modulepreload", "apple-touch-icon", "preconnect", "dns-prefetch", "manifest", "prefetch"}:
                self.files.append((a["href"], "link " + " ".join(sorted(rel)), hidden, "load"))
        if a.get("style"): self.css.append(a["style"])
        self.instyle = tag == "style"

    def handle_endtag(self, tag):
        self.instyle = False
        for i in range(len(self.stack) - 1, -1, -1):
            if self.stack[i][0] == tag:
                del self.stack[i:]
                break

    def handle_data(self, d):
        if self.instyle: self.css.append(d)


POSTERS = {"small": (468, 468), "medium": (1050, 468), "large": (1038, 1092), "wide": (1554, 720)}     # pixels


def sha(path):
    with open(path, "rb") as f: return hashlib.sha256(f.read()).hexdigest()


def jpeg_size(path):
    with open(path, "rb") as f: d = f.read()
    i = 2
    while d[:2] == b"\xff\xd8" and i + 9 < len(d) and d[i] == 0xFF:
        if 0xC0 <= d[i + 1] <= 0xC3: return int.from_bytes(d[i + 7:i + 9], "big"), int.from_bytes(d[i + 5:i + 7], "big")
        i += 2 + int.from_bytes(d[i + 2:i + 4], "big")
    return None


def check_posters(index):
    """Each picture of the gallery has its four posters, and each poster has its picture. Returns how many were looked at."""
    bad = lambda i, text: say("FAIL", "posters", i, text)
    try:
        with open("WidgetPosters/posters.json", encoding="utf-8") as f: made = json.load(f)
        entries, order = made["pictures"], made["order"]
        with open("Starter/files/manifest.json") as f: small = json.load(f)["files"]
    except (OSError, ValueError, KeyError, TypeError) as e:
        bad("WidgetPosters/", f"posters.json or the manifest of Starter/files cannot be read ({type(e).__name__})"); return 0
    gone = {r["id"] if isinstance(r, dict) else r for r in index.get("retired", [])}
    shown = [p for p in index["pictures"] if not p.get("retired") and p["id"] not in gone]
    files, looked = {"posters.json"}, 0
    for p in shown:
        i, e = p["id"], entries.get(p["id"])
        if not e: bad(i, "has no posters"); continue
        if e.get("title") != p["title"]: bad(i, f"the posters say \"{e.get('title')}\", the gallery says \"{p['title']}\"")
        copy = os.path.join("Starter/files", small.get(p.get("sizes", {}).get("600"), "none"))
        if not os.path.isfile(copy): bad(i, "its 600-pixel copy is not in Starter/files, so nobody can tell whether the posters are of this picture")
        elif sha(copy) != e.get("picture_600_sha256"): bad(i, "the picture is another file now than the one its posters were made from")
        for size, pixels in POSTERS.items():
            name = (e.get(size) or {}).get("file")
            path = os.path.join("WidgetPosters", str(name))
            if name != f"{i}-{size}.jpg" or not os.path.isfile(path): bad(i, f"no {size} poster"); continue
            files.add(name); looked += 1
            if sha(path) != e[size].get("sha256"): bad(i, f"the {size} poster is not the file that was approved")
            elif jpeg_size(path) != pixels: bad(i, f"the {size} poster is not {pixels[0]} x {pixels[1]} pixels")
    ids = {p["id"] for p in shown}
    for i in sorted(set(entries) - ids): bad(i, "has posters and is not in the gallery")
    if set(order) != set(entries): bad("WidgetPosters/posters.json", "its order does not name the pictures that it has")
    for f in sorted(set(os.listdir("WidgetPosters")) - files):
        if f[0] != "." and not any(f.startswith(i + "-") for i in ids if i not in entries): bad(f, "is in WidgetPosters and belongs to no picture of the gallery")
    if not shown: bad("Starter/app.json", "names no picture: nothing was checked")
    return looked


def key(u):
    p = urlsplit(u)
    return unquote(p.path).lstrip("/")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--site")
    ap.add_argument("--json")
    o = ap.parse_args()
    index = json.load(open("Starter/app.json", encoding="utf-8"))
    manifest = json.load(open("Pages/manifest.json"))["pages"]
    bundle = {key(a): v for a, v in manifest.items()}
    pieces = [p for p in index["pieces"] if p.get("status", "live") == "live"]
    by = {key(p["url"]): p for p in pieces}
    was = {key(w): p for p in pieces for w in p.get("was", [])}
    moved = {key(m["old"]): key(m["new"]) for m in index["moved"]}
    pictures = {p["id"] for p in index["pictures"]} | {w for p in index["pictures"] for w in p.get("was", [])}
    gallery = key(index["gallery"]["url"])

    # 0. The manifest and the files agree.
    for a, v in manifest.items():
        f = os.path.join("Pages", v["name"])
        if not os.path.isfile(f): say("FAIL", "manifest", key(a), "named in the manifest, no such file"); continue
        if hashlib.sha256(open(f, "rb").read()).hexdigest() != v["hash"]: say("FAIL", "manifest", key(a), "hash differs from the file")
    extra = set(os.listdir("Pages")) - {v["name"] for v in manifest.values()} - {"manifest.json"}
    for f in sorted(extra): say("FAIL", "manifest", f, "in Pages/ but not in the manifest")

    pages = {}
    for p, v in bundle.items():
        if v["name"].endswith(".html"):
            pages[p] = Page(open("Pages/" + v["name"], encoding="utf-8", errors="replace").read())
    ids = {p: g.ids for p, g in pages.items()}
    for p, x in by.items():
        if p not in pages: say("FAIL", "pieces", p, "live in app.json, no bundled page")
        elif x.get("hash") != bundle[p]["hash"]: say("FAIL", "pieces", p, "app.json's hash is not the bundled page's")
        elif x.get("bytes") != os.path.getsize("Pages/" + bundle[p]["name"]): say("FAIL", "pieces", p, "app.json's bytes differ")

    # The list's own date (tools/list-date.py): it is that of the site commit whose pages these are, and the list has not changed since it was set.
    # An installed app compares it with the list that the website may publish one day, and takes the later one.
    stamp = json.load(open("tools/list-date.json"))
    rest = hashlib.sha256(json.dumps({k: v for k, v in index.items() if k != "generated"}, ensure_ascii=False, sort_keys=True).encode()).hexdigest()
    if index["generated"] != stamp["generated"] or rest != stamp["list"]: say("FAIL", "list", "Starter/app.json", "changed since its date was set: run tools/list-date.py last")
    if stamp["commit"] != open("Tests/site/pinned.txt").read().strip(): say("FAIL", "list", "Starter/app.json", "its date is that of another site commit than Tests/site/pinned.txt names")

    # 1. Links and anchors.
    outside = collections.defaultdict(set)
    old_links, n = [], 0
    for p, g in sorted(pages.items()):
        for href, hid in g.links:
            n += 1
            tag = (" (hidden in the app)" if hid else "")
            u = urljoin(SITE + p, href.strip()); s = urlsplit(u)
            if s.scheme not in ("http", "https"):
                if s.scheme not in ("mailto", "tel"): say("note" if s.scheme == "javascript" else "FAIL", "links", p, f"scheme {s.scheme}: {href[:80]}")
                continue
            if s.hostname not in OWN:
                if s.hostname in SHORT and not hid: say("FAIL", "links", p, f"{s.hostname}: a short address can hide an affiliate's number from the app, which sends none out. The page needs the long one")
                outside[u].add(p); continue
            t = key(u); frag = u.split("#", 1)[1] if "#" in u else ""
            bad = "note" if hid else "FAIL"
            if s.hostname != "artificial-minds.org": say(bad, "links", p, f"own page under another host: {href}{tag}")
            if t in moved or t in was:
                to = moved.get(t) or key(was[t]["url"])
                old_links.append((p, t, to)); t = to
            if t == gallery:
                if frag and unquote(frag) not in pictures: say(bad, "anchors", p, f"no picture #{frag} in the gallery{tag}")
                continue
            if t in HOME or t == "site-map/site-map.html" or t in by and by[t]["kind"] == "gallery": continue
            if t not in pages:
                kind = "not a bundled page; the app opens it outside" if not (t in by or t in READER_PAGES) else "the app opens it in the reader and no copy is bundled"
                there = " (on the site)" if o.site and os.path.isfile(os.path.join(o.site, t)) else " (NOT on the site either)" if o.site else ""
                say(bad, "links", p, f"{href} -> {t}: {kind}{there}{tag}"); continue
            if frag and not frag.startswith(":~:"):
                i = frag.split(":~:")[0]
                if i and i not in ids[t] and unquote(i) not in ids[t] and i != "top":
                    if t == "about/about.html" and i == "write-h": continue
                    say(bad, "anchors", p, f"{href} -> no id \"{i}\" on {t}{tag}")
    print(f"checked {n} links on {len(pages)} pages; {len(outside)} outside addresses, all opened only by a tap")
    results["outside links"] = {u: sorted(v) for u, v in sorted(outside.items())}

    # 2. Files each page names; 3. outside hosts on load.
    onload, icons = collections.defaultdict(set), collections.defaultdict(list)
    def file(p, base, ref, tag, hidden=False, when="load"):
        ref = ref.strip()
        if not ref or ref.startswith(("data:", "#", "blob:", "about:")): return
        u = urljoin(base, ref); s = urlsplit(u)
        if s.hostname not in OWN:
            if s.hostname: onload[(u, tag, when)].add(p)
            return
        if key(u) not in bundle:
            there = "" if not o.site else ", on the site" if os.path.isfile(os.path.join(o.site, key(u))) else ", NOT on the site either"
            icon = "icon" in tag
            if icon: icons[ref].append(p); return
            say("note" if hidden or icon else "FAIL", "files", p, f"<{tag}> names {ref}, not in the bundle{there}" + (" (hidden in the app)" if hidden else ""))
    URL = re.compile(r'url\(\s*["\']?([^"\')]+)["\']?\s*\)')
    done = set()
    for p, g in sorted(pages.items()):
        for ref, tag, hid, when in g.files:
            if (p, ref) in done: continue
            done.add((p, ref)); file(p, SITE + p, ref, tag, hid, when)
        for c in g.css:
            c = re.sub(r"/\*.*?\*/|@supports[^{]*\{", "", c, flags=re.S)     # a test in @supports loads nothing
            for ref in set(URL.findall(c)) | set(re.findall(r'@import\s+["\']([^"\']+)', c)): file(p, SITE + p, ref, "style")
    for f, v in bundle.items():
        if v["name"].endswith(".css"):
            c = re.sub(r"/\*.*?\*/", "", open("Pages/" + v["name"], encoding="utf-8").read(), flags=re.S)
            for ref in set(URL.findall(c)) | set(re.findall(r'@import\s+["\']([^"\']+)', c)): file(f, SITE + f, ref, "css")
    for ref, ps in icons.items(): say("note", "files", f"{len(ps)} pages", f"the page icon {ref} is not in the bundle; the app shows no page icon")
    for (u, tag, when), ps in sorted(onload.items()):
        say("note", "outside", ", ".join(sorted(ps)) if len(ps) < 4 else f"{len(ps)} pages", f"<{tag}> {u} asked for on {when}; the app's rule list blocks it")
    results["outside on load"] = {f"{u} ({tag}, {when})": sorted(v) for (u, tag, when), v in onload.items()}

    # 4. Each piece's art, search entry and Continue reading.
    art = json.load(open("Starter/home-art.json", encoding="utf-8"))
    cards = {key(c["address"]): c for c in art["cards"]}
    starter = set(os.listdir("Starter/files"))
    name = lambda u: hashlib.sha256((SITE + key(u)).encode()).hexdigest()[:20]
    have = lambda u: key(u) in bundle or any(f.startswith(name(u)) for f in starter)
    search = json.load(open("Starter/search-index.json", encoding="utf-8"))
    entries = {}
    for q in search["pieces"]:
        entries[key(urljoin(SITE, q.get("u", "")))] = q
    # The site's own cards at an article's end: every other article, once.
    def cards_at_end(k):
        path = os.path.join("Pages", hashlib.sha256((SITE + k).encode()).hexdigest()[:20] + ".html")
        if not os.path.exists(path): return []
        nav = re.search(r'<nav class="cr[ "].*?</nav>', open(path, encoding="utf-8").read(), re.S)
        return [key(urljoin(SITE + k, h)) for h in re.findall(r'<a href="([^"]+)"', nav.group(0))] if nav else []
    table = {key(p["url"]): cards_at_end(key(p["url"])) for p in pieces if p["kind"] == "essay"}
    results["continue-reading cards"] = table
    shown = [p for p in pieces if p["kind"] in ("essay", "gallery")]
    for p in pieces:
        k = key(p["url"])
        if p["kind"] != "experiment":
            if k not in cards: say("FAIL", "card art", k, "no card in home-art.json")
            else:
                for q in cards[k]["pics"]:
                    if not have(q["url"]): say("FAIL", "card art", k, f"picture not in the app: {q['url']}")
        if not (p.get("card") or {}).get("url"): say("FAIL", "card art", k, "no card picture in app.json")
        elif not have(p["card"]["url"]): say("FAIL", "card art", k, f"app.json's card picture is not in the app: {p['card']['url']}")
        if k not in entries: say("FAIL", "search entry", k, "no entry in search-index.json")
        for c in p.get("chapters", []) + p.get("appendix", []):
            if k in ids and c["id"] not in ids[k]: say("note", "contents", k, f"Contents id \"{c['id']}\" is not on the page (found by its words, or not at all)")
    for k, v in table.items():
        want = {key(p["url"]) for p in shown} - {k}
        if not v: say("FAIL", "continue reading", k, "the page has no Continue reading cards")
        for t in sorted(want - set(v)): say("FAIL", "continue reading", k, f"no card for {t}")
        for t in sorted(set(v) - want): say("FAIL", "continue reading", k, f"a card leads to {t}, no other live article")
        if len(v) != len(set(v)): say("FAIL", "continue reading", k, "a card stands twice")
    for k in sorted(set(cards) - set(by)): say("FAIL", "card art", k, "a card for no live piece")
    for k, q in sorted(entries.items()):
        if k not in by and k not in pages: say("note", "search entry", k, "searched, but not a bundled page")

    # 5. The same number wherever an article's number is shown.
    order = [key(p["url"]) for p in shown]
    want = {k: str(i + 1) for i, k in enumerate(order)}
    print("menu and Home order:", "; ".join(f"{i+1} {k.split('/')[-1]}" for i, k in enumerate(order)))
    for i, c in enumerate(art["cards"]):
        if str(c["n"]) != want.get(key(c["address"])): say("FAIL", "numbers", key(c["address"]), f"home-art says {c['n']}, the Menu says {want.get(key(c['address']))}")
    for p in shown:
        k = key(p["url"])
        if p.get("project") != want[k]: say("FAIL", "numbers", k, f"app.json project {p.get('project')}, the Menu says {want[k]}")
        num = str(entries.get(k, {}).get("n", ""))
        if num != want[k]: say("FAIL", "numbers", k, f"Search shows {num or 'nothing'}, the Menu shows {want[k]}")

    # 6. The four old addresses.
    for t, to in sorted(moved.items()):
        if to not in by: say("FAIL", "old addresses", t, f"moves to {to}, no live piece")
        if t in pages: say("note", "old addresses", t, "the redirect page itself is bundled")
        if o.site:
            f = os.path.join(o.site, t)
            r = Page(open(f, encoding="utf-8").read()).refresh if os.path.isfile(f) else None
            if not r or key(r.split("url=")[-1]) != to: say("FAIL", "old addresses", t, f"the site sends it to {r}, the app to {to}")
            else: print(f"ok old address {t} -> {to}, as the site does")
    if o.site:
        for root, _, fs in os.walk(o.site):
            for f in fs:
                if not f.endswith(".html"): continue
                rel = os.path.relpath(os.path.join(root, f), o.site)
                if rel in moved: continue
                r = Page(open(os.path.join(root, f), encoding="utf-8", errors="replace").read()).refresh
                if r: say("FAIL", "old addresses", rel, f"a redirect page of the site the app does not know ({r})")
    for p, t, to in old_links: print(f"note link to an old address on {p}: {t} (the app opens {to})")

    # 7. The widget's posters.
    print(f"checked {check_posters(index)} posters of the widget")

    # 8. The bundle against the site.
    if o.site:
        same = 0
        for f, v in sorted(bundle.items()):
            q = os.path.join(o.site, f)
            if not os.path.isfile(q): say("FAIL", "against the site", f, "bundled, gone from the site"); continue
            a, b = open("Pages/" + v["name"], "rb").read(), open(q, "rb").read()
            if a == b: same += 1; continue
            if v["name"].endswith((".html", ".css", ".json", ".js")):
                import difflib
                d = [x for x in difflib.unified_diff(a.decode("utf-8", "replace").splitlines(), b.decode("utf-8", "replace").splitlines(), lineterm="", n=0) if x[:1] in "+-" and x[:3] not in ("+++", "---")]
                say("FAIL", "against the site", f, f"{len(a)} bytes here, {len(b)} on the site, {len(d)} changed lines")
            else: say("FAIL", "against the site", f, f"{len(a)} bytes here, {len(b)} on the site")
        print(f"{same} of {len(bundle)} bundled files are the site's own bytes")
        live = {os.path.relpath(os.path.join(r, f), o.site) for r, _, fs in os.walk(o.site) for f in fs if f.endswith(".html")}
        for f in sorted(live - set(pages) - set(moved)): print("note page of the site not bundled:", f)
        for f, g in (("search-index.json", "Starter/search-index.json"),):
            a, b = open(g, "rb").read(), open(os.path.join(o.site, f), "rb").read()
            print(f"{f}: " + ("the site's own bytes" if a == b else f"{len(a)} bytes here, {len(b)} on the site"))
        for g in [x["gallery"] for x in index["pieces"] if x.get("gallery")]:      # not bundled: the app draws the Gallery itself
            d = open(os.path.join(o.site, key(g["url"])), "rb").read()
            if (hashlib.sha256(d).hexdigest(), len(d)) != (g.get("hash"), g.get("bytes")): say("FAIL", "against the site", key(g["url"]), "app.json's hash or bytes are not the site's")
        links, theirs = "Website/apple-app-site-association", os.path.join(o.site, ".well-known/apple-app-site-association")
        if not os.path.isfile(theirs): say("FAIL", "against the site", links, "the site has no links file")
        elif open(links, "rb").read() != open(theirs, "rb").read(): say("FAIL", "against the site", links, "differs from the site's copy")
    if not pages or not n: say("FAIL", "manifest", "Pages/", "no page or no link was read: nothing was checked")
    c = collections.Counter(out)
    print(f"RESULT {c['FAIL']} FAIL, {c['note']} notes")
    if o.json: json.dump(results, open(o.json, "w"), indent=1, ensure_ascii=False)
    if any(r["kind"] == "FAIL" for r in results.get("posters", [])): print("FIX: Widget/README.md, When the gallery changes")
    return 1 if c["FAIL"] else 0


sys.exit(main())
