#!/usr/bin/env python3
"""Fills Starter/files/ with what a first launch needs to show something with no connection (App Review audit,
item 6): Home's own pictures (Starter/home-art.json), a small copy of every gallery picture made here at 600 px
(the website's own small sizes are not published yet), and the newest essay with the files its page loads.
Writes Starter/files/manifest.json: {"files": {"<address>": "<file name>"}}. The app puts each file into its store
under that address on its first launch (Fetcher.seed in AMCore).
Usage: tools/bundle-files.py   (from the repository root; reads the live site)
"""
import hashlib, io, json, os, re, sys, urllib.parse, urllib.request
from PIL import Image

SITE = "https://artificial-minds.org/"
OUT = "Starter/files"
os.makedirs(OUT, exist_ok=True)
manifest = {}

def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "artificial-minds-app-bundle"})
    with urllib.request.urlopen(req, timeout=60) as r:
        return r.read()

def keep(address, data, ext):
    name = hashlib.sha256(address.encode()).hexdigest()[:20] + ext
    open(os.path.join(OUT, name), "wb").write(data)
    manifest[address] = name

def ext_of(url):
    e = os.path.splitext(urllib.parse.urlparse(url).path)[1].lower()
    return e or ".html"

# 1. Home's own pictures.
art = json.load(open("Starter/home-art.json"))
for card in art["cards"]:
    for p in card["pics"]:
        keep(p["url"], get(p["url"]), ext_of(p["url"]))

# 2. A 600 px copy of every gallery picture, kept under the address of the picture's smallest size.
index = json.load(open("Starter/app.json"))
for pic in index.get("pictures", []):
    if pic.get("retired"):
        continue
    sizes = pic.get("sizes") or {}
    small = sizes[min(sizes, key=int)] if sizes else pic["file"]
    if sizes:   # the site's own small copy, published since 11 December 2026 (sweep D-P04)
        try:
            keep(small, get(small.replace(" ", "%20")), ".jpg")
        except Exception as e:
            sys.exit(f"STOPPED: the site did not give the small picture {small} ({e}). Starter/files is not complete: run this tool again")
        continue
    im = Image.open(io.BytesIO(get(pic["file"].replace(" ", "%20")))).convert("RGB")
    im.thumbnail((600, 600))
    b = io.BytesIO(); im.save(b, "JPEG", quality=78)
    keep(small, b.getvalue(), ".jpg")

# 3. The newest essay and the files its page loads (pictures, style sheets and the fonts they name).
essays = [p for p in index["pieces"] if p.get("kind") == "essay" and p.get("status", "live") == "live" and p.get("date")]
newest = max(essays, key=lambda p: p["date"])
page = newest["url"]
html = get(page).decode("utf-8")
keep(page, html.encode("utf-8"), ".html")
urls = set()
for m in re.finditer(r'\s(?:src|data-full|data-layers)\s*=\s*"([^"]+)"', html):
    if not m.group(1).isdigit(): urls.add(m.group(1))
for m in re.finditer(r'srcset\s*=\s*"([^"]+)"', html):
    urls.update(c.strip().split()[0] for c in m.group(1).split(",") if c.strip())
for m in re.finditer(r'<link\b[^>]*rel="stylesheet"[^>]*href="([^"]+)"', html):
    urls.add(m.group(1))
for u in sorted(urls):
    a = urllib.parse.urljoin(page, u)
    if not a.startswith(SITE) or a.endswith(".js") and "zgo" in a:
        continue
    try:
        data = get(a)
    except Exception as e:
        print("skipped", a, e, file=sys.stderr); continue
    keep(a, data, ext_of(a))
    if a.endswith(".css"):
        for f in re.findall(r'url\(\s*["\']?([^"\')]+)["\']?\s*\)', data.decode("utf-8", "replace")):
            if f and not f.startswith("data:"):
                fa = urllib.parse.urljoin(a, f)
                if fa.startswith(SITE):
                    keep(fa, get(fa), ext_of(fa))

json.dump({"made": "tools/bundle-files.py from the live site", "essay": page, "files": manifest},
          open(os.path.join(OUT, "manifest.json"), "w"), indent=0)
total = sum(os.path.getsize(os.path.join(OUT, n)) for n in manifest.values())
print(len(manifest), "files,", round(total / 1e6, 1), "MB; essay", page)
