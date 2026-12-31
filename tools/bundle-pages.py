#!/usr/bin/env python3
"""Bundles every page the app opens (each live essay and experiment, About and Privacy) with the files it loads
(pictures at every srcset size, style sheets and the fonts they name) into Pages/, so the first open of any
piece is drawn from the app itself, with no wait on the network (sitting 14: The Mirror Search and 6b took 8 to 9 s
on a first open; testers A14, B-23, C-02). The app serves these files read-only from its bundle (Fetcher's bundle
tier); they are never copied into the store, so the keep loop cannot drop them and they cost no space twice.

Also sets each piece's `hash` and `bytes` in Starter/app.json to the bundled page's bytes: the app serves a bundled
page only when its hash is the one the index gives.

Source: a local copy of the website (default /home/claude/web2/site-new, which must be synced with the live site),
else the live site. Usage (from the repository root): tools/bundle-pages.py [site folder]
Writes Pages/manifest.json: {"made": ..., "pages": {"<address>": {"name": "<file>", "hash": "<sha256>"}}}
"""
import html as markup, hashlib, json, os, re, shutil, sys, urllib.parse, urllib.request

SITE = "https://artificial-minds.org/"
SRC = sys.argv[1] if len(sys.argv) > 1 else "/home/claude/web2/site-new"
OUT = "Pages"
EXTRA = [SITE + "about/about.html", SITE + "privacy/privacy.html", SITE + "stillpoint/stillpoint.html"]

index = json.load(open("Starter/app.json"))
# The app asks for an essay's menu drawing by the piece's id (img/menu/p2b.webp, App/Support/SiteCards.swift). Since
# 22 December 2026 the site names the drawings by the article's number, 1 to 12, so its p3.webp is another piece's.
# Under the address the app asks for, the bundle holds the drawing of that piece. Pages use these files in the site's
# own menu alone, which the reader hides. tools/bundle-cards.py has the same rule.
DRAWINGS = {"img/menu/p%s.webp" % p["id"]: "img/menu/p%s.webp" % p["project"]
            for p in index["pieces"] if p.get("kind") in ("essay", "gallery")}

def get(url):
    path = urllib.parse.unquote(urllib.parse.urlparse(url).path).lstrip("/")
    if path in DRAWINGS:
        path = DRAWINGS[path]; url = SITE + path
    local = os.path.join(SRC, path)
    if os.path.isfile(local):
        return open(local, "rb").read()
    if os.path.isdir(SRC): raise FileNotFoundError(path)
    req = urllib.request.Request(url.replace(" ", "%20"), headers={"User-Agent": "artificial-minds-app-bundle"})
    with urllib.request.urlopen(req, timeout=60) as r:
        print("from the live site:", url, file=sys.stderr)
        return r.read()

def ext_of(url):
    return os.path.splitext(urllib.parse.urlparse(url).path)[1].lower() or ".html"

def clean(u):
    return u.split("#")[0]

shutil.rmtree(OUT, ignore_errors=True)
os.makedirs(OUT)
pages = {}

def keep(address, data):
    name = hashlib.sha256(address.encode()).hexdigest()[:20] + ext_of(address)
    open(os.path.join(OUT, name), "wb").write(data)
    pages[address] = {"name": name, "hash": hashlib.sha256(data).hexdigest()}

def page_files(page, html):
    urls = set()
    for m in re.finditer(r'\s(?:src|data-full|data-layers|data-src|poster)\s*=\s*"([^"]+)"', html):
        if not m.group(1).isdigit():   # a number that opens into its digits also uses data-full (24 December 2026)
            urls.add(m.group(1))
    for m in re.finditer(r'srcset\s*=\s*"([^"]+)"', html):
        urls.update(c.strip().split()[0] for c in m.group(1).split(",") if c.strip())
    for m in re.finditer(r'<link\b[^>]*>', html):
        tag = m.group(0)
        if re.search(r'rel="(stylesheet|preload|icon)"', tag):
            h = re.search(r'href="([^"]+)"', tag)
            if h: urls.add(h.group(1))
    for m in re.finditer(r'url\(\s*["\']?([^"\')]+)["\']?\s*\)', html):   # inline styles
        urls.add(m.group(1))
    out = []
    for u in urls:
        if u.startswith("data:") or u.startswith("#"): continue
        if "'+" in u or "+'" in u: continue   # put together by a script (Where the Light Begins): the crawl below finds the files
        a = clean(urllib.parse.urljoin(page, u))
        if a.startswith(SITE) and "zgo" not in a: out.append(a)
    return sorted(set(out))

# The front page's drawing on its share card, which no bundled page loads (App/Support/SharePanel.swift).
keep(SITE + "img/menu/pbrain.webp", get(SITE + "img/menu/pbrain.webp"))

todo = [p["url"] for p in index["pieces"]
        if p.get("status", "live") == "live" and p.get("kind") in ("essay", "experiment")] + EXTRA
missing = []
for page in todo:
    data = get(page)
    keep(page, data)
    for a in page_files(page, data.decode("utf-8", "replace")):
        if a in pages: continue
        try:
            d = get(a)
        except Exception as e:
            missing.append(a); continue
        keep(a, d)
        if a.endswith(".css"):
            for f in re.findall(r'url\(\s*["\']?([^"\')]+)["\']?\s*\)', d.decode("utf-8", "replace")):
                if f.startswith("data:"): continue
                fa = clean(urllib.parse.urljoin(a, f))
                if fa.startswith(SITE) and fa not in pages:
                    try: keep(fa, get(fa))
                    except Exception: missing.append(fa)

# Everything the pages ask for when shown (scripts, style sheets and SVG <image> load pictures too): crawled in WebKit
# (tools/crawl-pages.mjs). A file a page asks for that the site copy does not have stops the tool (sweep D4, N4-01).
PW = os.environ.get("PLAYWRIGHT_INDEX", "/usr/local/lib/python3.13/dist-packages/playwright/driver/package/index.js")
# On a Mac without Playwright the same local sweep can run in system WebKit.
# AM_WEBKIT_REQUESTS (a list made by another browser engine works too) is a JSON array of paths requested from the local snapshot.
requests = os.environ.get("AM_WEBKIT_REQUESTS")
if requests:
    asked = json.load(open(requests))
    required = {urllib.parse.unquote(urllib.parse.urlparse(u).path) for u in todo}
    if not os.path.isdir(SRC) or not required.issubset(asked):
        sys.exit("Incomplete local WebKit sweep")
    for path in asked:
        if not path.startswith("/") or ".." in path.split("/"):
            sys.exit("Invalid request path")
elif os.path.isdir(SRC) and os.path.exists(PW):
    import subprocess, tempfile, socket
    port = 8700 + os.getpid() % 200
    server = subprocess.Popen([sys.executable, "-m", "http.server", str(port), "--bind", "127.0.0.1"], cwd=SRC,
                              stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    try:
        import time; time.sleep(1)
        tmp = tempfile.mkdtemp()
        rel = [urllib.parse.unquote(urllib.parse.urlparse(u).path).lstrip("/") for u in todo]
        json.dump(rel, open(os.path.join(tmp, "pages.json"), "w"))
        subprocess.run(["node", "tools/crawl-pages.mjs", PW, "http://127.0.0.1:%d/" % port, os.path.join(tmp, "pages.json"),
                        os.path.join(tmp, "out.json")], check=True)
        asked = json.load(open(os.path.join(tmp, "out.json")))
    finally:
        server.terminate()
if requests or (os.path.isdir(SRC) and os.path.exists(PW)):
    added = 0
    for path in asked:
        a = SITE + urllib.parse.quote(path.lstrip("/"), safe="/")
        if a in pages or a.endswith("/") or path.endswith(".ico") and "favicon" in path: continue
        local = os.path.join(SRC, path.lstrip("/"))
        if not os.path.isfile(local):
            missing.append(a); continue
        keep(a, get(a)); added += 1
    print("crawl:", len(asked), "files asked for;", added, "added")
    # Every size of a picture set whose one size a page asked for: which size WebKit picks depends on the screen, and
    # one width and density more than the crawl tried may pick another (sweep D4: 7's hero layers at 1024).
    sizes = 0
    for a in list(pages):
        path = urllib.parse.unquote(urllib.parse.urlparse(a).path).lstrip("/")
        m = re.match(r"(.*?)-(\d{2,4})(w?)\.(webp|jpg|jpeg|png|avif)$", path)
        if not m: continue
        folder = os.path.join(SRC, os.path.dirname(path))
        stem = os.path.basename(m.group(1))
        for name in os.listdir(folder) if os.path.isdir(folder) else []:
            if re.match(re.escape(stem) + r"-\d{2,4}w?\.(webp|jpg|jpeg|png|avif)$", name):
                b = SITE + urllib.parse.quote(os.path.join(os.path.dirname(path), name), safe="/")
                if b not in pages: keep(b, open(os.path.join(folder, name), "rb").read()); sizes += 1
    print("other sizes of picture sets:", sizes)
else:
    sys.exit("bundle-pages: the crawl needs the site copy and Playwright (PLAYWRIGHT_INDEX)")

# The app's own cards draw these: every essay's menu drawing, under the address the app asks for.
for path in DRAWINGS:
    if SITE + path not in pages: keep(SITE + path, get(SITE + path))

# The existing native Gallery disclosure uses only published words from this page.
intro = get(SITE + "stillpoint/stillpoint.html").decode("utf-8")
def plain(fragment):
    return " ".join(markup.unescape(re.sub(r"<[^>]+>", "", fragment)).split())
def element(cls):
    return re.search(r'<p class="' + cls + r'">(.*?)</p>', intro, re.S).group(1)
body = re.search(r'<section class="text">(.*?)</section>', intro, re.S).group(1)
body = re.sub(r'<span class="tip"[^>]*>(?:<span>[^<]*</span>)+</span>', '', body)
paragraphs = [plain(t) for t in re.findall(r'<p>(.*?)</p>', body, re.S)]
if len(paragraphs) != 2 or not all(paragraphs):
    sys.exit("Still Point introduction changed shape")
epigraph, credit = element("epi").split('<span class="by">')
with open("Starter/stillpoint-intro.json", "w") as out:
    json.dump(dict(kicker=plain(element("kick")), epigraph=plain(epigraph),
                   credit=plain(credit), paragraphs=paragraphs), out, ensure_ascii=False, indent=2)

# The index's hash and size of each page are the bundled bytes'.
n = 0
for p in index["pieces"]:
    b = pages.get(p["url"])
    if b:
        p["hash"] = b["hash"]; p["bytes"] = os.path.getsize(os.path.join(OUT, b["name"])); n += 1
    g = p.get("gallery")
    if g and "hash" in g:   # the Gallery's own page, which the app draws itself: not bundled, and its hash stayed at that of 22 December for nine days
        d = get(g["url"]); g["hash"] = hashlib.sha256(d).hexdigest(); g["bytes"] = len(d); n += 1
json.dump(index, open("Starter/app.json", "w"), ensure_ascii=False, indent=1)

json.dump({"made": "tools/bundle-pages.py from " + ("the site copy" if os.path.isdir(SRC) else "the live site"),
           "pages": pages}, open(os.path.join(OUT, "manifest.json"), "w"), indent=0, sort_keys=True)
total = sum(os.path.getsize(os.path.join(OUT, v["name"])) for v in pages.values())
print(len(pages), "files,", round(total / 1e6, 1), "MB;", len(todo), "pages;", n, "index hashes set")
real = [m for m in sorted(set(missing)) if not re.search(r"[ ,]|/a\.png$", m)]
for m in sorted(set(missing)): print("not found:", m, file=sys.stderr)
if real: sys.exit("bundle-pages: %d files the pages ask for are not on the site copy" % len(real))
