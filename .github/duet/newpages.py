"""The app's own copies of the pages, brought to the site's commit that is walked, for this walk alone (nothing is committed).
Every address of Pages/manifest.json whose file differs on the site is replaced, as tools/bundle-pages.py keeps it; files that
a new page names and the app lacks are added. Usage: newpages.py SITE_FOLDER, from the top of the repository."""
import hashlib, json, os, re, sys, urllib.parse
S = "https://artificial-minds.org/"; src = sys.argv[1]; M = json.load(open("Pages/manifest.json")); P = M["pages"]; new = []; added = gone = 0
at = lambda a: os.path.join(src, urllib.parse.unquote(urllib.parse.urlparse(a).path).lstrip("/"))
def keep(a, d, name): open("Pages/" + name, "wb").write(d); P[a] = {"name": name, "hash": hashlib.sha256(d).hexdigest()}
for a, v in list(P.items()):
    if not os.path.isfile(at(a)): gone += 1; continue
    d = open(at(a), "rb").read()
    if hashlib.sha256(d).hexdigest() != v["hash"] and "/img/menu/p" not in a: keep(a, d, v["name"]); new.append(a)
for a in [x for x in P if x.endswith(".html")]:
    h = open("Pages/" + P[a]["name"], encoding="utf-8", errors="replace").read()
    U = set(re.findall(r'\s(?:src|data-full|data-layers|data-src|poster)\s*=\s*"([^"]+)"', h)) | {c.strip().split()[0] for m in re.findall(r'srcset\s*=\s*"([^"]+)"', h) for c in m.split(",") if c.strip()}
    for u in U:
        b = urllib.parse.urljoin(a, u).split("#")[0]
        if b.startswith(S) and b not in P and os.path.isfile(at(b)): keep(b, open(at(b), "rb").read(), hashlib.sha256(b.encode()).hexdigest()[:20] + os.path.splitext(urllib.parse.urlparse(b).path)[1].lower()); added += 1
json.dump(M, open("Pages/manifest.json", "w"), ensure_ascii=False)
print("DUET pages in the app:", len(P), "files,", len([x for x in new if x.endswith(".html")]), "pages and", len([x for x in new if not x.endswith(".html")]), "other files replaced,", added, "added,", gone, "not on the site")
for x in new:
    if x.endswith(".html"): print("DUET   new", x[len(S):])
