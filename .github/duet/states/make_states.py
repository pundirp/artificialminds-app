#!/usr/bin/env python3
"""Makes the states of the site for a rehearsal of the launch day, each with the app.json that build_app_json.py writes for it.

    python3 make_states.py SITE_FOLDER OUT_FOLDER [name ...]

SITE_FOLDER is a copy of the published site. It is only read: the states share its files by hard links, and a file that a
state changes is written anew. The words that are added here are for a test. They are served to simulators and nowhere else.

  first     the site as it is                     starter   the same with the app's own Starter/app.json
  word      a word changed in an essay (10) and in About
  essay     a new essay, as card 3 of the home page          exper     a new experiment under essay 2a
  pics      three new pictures, one taken out     gone      an essay (8) taken off the site
  moved     an essay (4) with another address     all       word, essay, exper and pics together
  half      word, its app.json cut in the middle  empty     word, its app.json empty
  dead      essay, its new page not there         errpage   word, its app.json an HTML page
"""
import json, os, re, shutil, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
WORD = "zephyrquill"
NEW_ESSAY = "A Test of the Launch"
NEW_EXPERIMENT = "The Launch Test"
PICTURES = ["First Launch Test Picture", "Second Launch Test Picture", "Third Launch Test Picture"]


class State:
    def __init__(self, site, out, name):
        self.d = os.path.join(out, name)
        if os.path.exists(self.d):
            shutil.rmtree(self.d)
        for folder, dirs, files in os.walk(site):
            dirs[:] = [x for x in dirs if x != ".git"]
            to = os.path.join(self.d, os.path.relpath(folder, site))
            os.makedirs(to, exist_ok=True)
            for f in files:
                os.link(os.path.join(folder, f), os.path.join(to, f))

    def read(self, p):
        with open(os.path.join(self.d, p), encoding="utf-8") as f:
            return f.read()

    def put(self, p, s):
        q = os.path.join(self.d, p)
        os.makedirs(os.path.dirname(q), exist_ok=True)
        if os.path.exists(q):
            os.remove(q)       # the link alone, never the site's own file
        with open(q, "wb") as f:
            f.write(s if isinstance(s, bytes) else s.encode("utf-8"))

    def copy(self, a, b):
        with open(os.path.join(self.d, a), "rb") as f:
            self.put(b, f.read())

    def drop(self, p):
        os.remove(os.path.join(self.d, p))

    def sub(self, p, a, b, count=1):
        s = self.read(p)
        assert a in s, (p, a[:80])
        self.put(p, s.replace(a, b, count) if count else s.replace(a, b))

    def search(self, change):
        s = json.loads(self.read("search-index.json"))
        change(s["pieces"])
        self.put("search-index.json", json.dumps(s, ensure_ascii=False, separators=(",", ":")))

    def stamp(self, p, day="2026-12-29"):
        self.put(p, re.sub(r'(article:modified_time" content=")[^"]*', r"\g<1>" + day, self.read(p), count=1))


CAM, NEW = "lora-fine-tuning/same-camera-new-lens.html", "a-test-of-the-launch/a-test-of-the-launch.html"
SENTENCE = "LoRA uses a small adapter to change how an AI model answers."


def renumber(s):
    """The cards of the home page and the entries of the site map count again from 1."""
    h, n = s.read("index.html"), 0

    def card(m):
        nonlocal n
        n += 1
        return re.sub(r'data-n="\d+"', f'data-n="{n}"', re.sub(r'id="col-\d+"', f'id="col-{n}"', m[0]))
    s.put("index.html", re.sub(r'<li class="col" [^>]*>', card, h))


def item(text, start, end):
    i = text.index(start)
    return i, text.index(end, i) + len(end)


def home_card(h, n):
    i, _ = item(h, f'<li class="col" id="col-{n}"', ">")
    j = h.index('<span class="f-line" aria-hidden="true"></span>\n    </li>', i) + len('<span class="f-line" aria-hidden="true"></span>\n    </li>\n')
    return i, j


def map_entry(m, href):
    k = m.index(f'<h2 class="pt"><a href="../{href}"')
    i = m.rindex('<li class="proj', 0, k)
    j = m.find('<li class="proj', k)
    return i, (m.index("</ol>\n</nav>", k) if j < 0 else j)


def word(s):
    """The first sentence of a paragraph of essay 10, and About."""
    new = f"{WORD.capitalize()} lamps were lit for this test. "
    e = next(p for p in json.loads(s.read("search-index.json"))["pieces"] if p["u"] == CAM)
    page = s.read(CAM)
    first = next(x[0] for x in e["s"][2:] if len(x[0]) > 60 and page.count(x[0]) == 1)
    s.put(CAM, page.replace(first, new + first))

    def change(ps):
        e = next(p for p in ps if p["u"] == CAM)
        line = next(x for x in e["s"] if x[0] == first)
        line[0] = new + line[0]
    s.search(change)
    s.stamp(CAM)
    about = s.read("about/about.html")
    i = about.index("</h1>") + 5
    s.put("about/about.html", about[:i] + "<p>About was changed for this test.</p>" + about[i:])


def essay(s):
    for f in sorted(os.listdir(os.path.join(s.d, "lora-fine-tuning/lora-art"))):
        s.copy("lora-fine-tuning/lora-art/" + f, "a-test-of-the-launch/lora-art/" + f)
    p = s.read(CAM).replace("lora-fine-tuning/same-camera-new-lens", "a-test-of-the-launch/a-test-of-the-launch")
    p = re.sub(r"<title>[^<]*</title>", f"<title>{NEW_ESSAY}, by Pundir: how a new essay arrives</title>", p, count=1)
    p = re.sub(r'(<meta name="description" content=")[^"]*', rf"\g<1>This essay is here for a test of the launch and nothing else.", p, count=1)
    p = re.sub(r"(<h1[^>]*>).*?(</h1>)", rf"\g<1>{NEW_ESSAY}\g<2>", p, count=1, flags=re.S)
    p = re.sub(r'(article:published_time" content=")[^"]*', r"\g<1>2026-12-29", p, count=1)
    s.put(NEW, p)
    s.stamp(NEW)
    s.copy("img/home/26-folding-arm-shirt-700.webp", "img/home/30-launch-test-700.webp")
    s.copy("img/home/closed/26-folding-arm-shirt-band.webp", "img/home/closed/30-launch-test-band.webp")
    line = "This essay is here for a test of the launch and nothing else."
    h = s.read("index.html")
    i, j = home_card(h, 11)
    c = h[i:j].replace("folding-a-protein-folding-a-shirt/folding-a-protein-folding-a-shirt.html", NEW).replace("26-folding-arm-shirt", "30-launch-test")
    c = c.replace("img/home/30-launch-test-full.webp", "img/home/26-folding-arm-shirt-full.webp")
    c = re.sub(r'(<span class="tt"[^>]*>).*?(</span></a></p>)', rf"\g<1>{NEW_ESSAY}\g<2>", c, flags=re.S)
    c = re.sub(r'(<p class="blurb">).*?(</p>)', rf"\g<1>{line}\g<2>", c, flags=re.S)
    k = home_card(h, 3)[0]
    s.put("index.html", h[:k] + c + "    " + h[k:])
    renumber(s)
    m = s.read("site-map/site-map.html")
    i, j = map_entry(m, CAM)
    e = m[i:j].replace(CAM, NEW)
    e = re.sub(r'(<h2 class="pt"><a [^>]*>).*?(</a></h2>)', rf"\g<1>{NEW_ESSAY}\g<2>", e, flags=re.S)
    e = re.sub(r'(<p class="blurb">).*?(</p>)', rf"\g<1>{line}\g<2>", e, flags=re.S)
    k = map_entry(m, "artificial-minds-and-the-law/artificial-minds-and-the-law.html")[0]
    s.put("site-map/site-map.html", m[:k] + e + m[k:])

    def change(ps):
        n = json.loads(json.dumps(next(p for p in ps if p["u"] == CAM)))
        n.update(id="a-test-of-the-launch", t=NEW_ESSAY, u=NEW, b=line)
        n["s"][0][0] = "Marrowlight is a word that only the new essay has."
        ps.insert(6, n)
    s.search(change)


def exper(s):
    d = "can-artificial-minds-feel/"
    p = s.read(d + "c01-mirror-search.html").replace("c01-mirror-search", "c10-launch-test")
    p = re.sub(r'(<meta name="description" content=")[^"]*', r"\g<1>An experiment that is here for a test of the launch.", p, count=1)
    p = re.sub(r"(<h1[^>]*>).*?(</h1>)", rf"\g<1>{NEW_EXPERIMENT}\g<2>", p, count=1, flags=re.S)
    p = re.sub(r"<title>[^<]*</title>", f"<title>{NEW_EXPERIMENT}</title>", p, count=1)
    s.put(d + "c10-launch-test.html", p)
    s.stamp(d + "c10-launch-test.html")
    for x in (".webp", "-card.webp"):
        s.copy(d + "sketch-02-human-or-machine" + x, d + "sketch-07-launch-test" + x)
    e = d + "can-artificial-minds-feel.html"
    t = s.read(e)
    i, j = item(t, '<a class="card" href="c08-where-light-begins.html">', "</a>")
    c = t[i:j].replace("c08-where-light-begins", "c10-launch-test").replace("sketch-05-where-light-begins", "sketch-07-launch-test")
    c = re.sub(r'(<span class="no-n[^>]*>)\d', r"\g<1>6", c)
    c = re.sub(r'(<span class="t [^>]*>)[^<]*', rf"\g<1>{NEW_EXPERIMENT}", c)
    c = re.sub(r'(<span class="o [^>]*>)[^<]*', r"\g<1>See whether a sixth one arrives.", c)
    s.put(e, t[:j] + "\n" + c + t[j:])
    s.stamp(e)
    m = s.read("site-map/site-map.html")
    k = m.index('href="../can-artificial-minds-feel/c08-where-light-begins.html"')
    i, j = m.rindex("<li>", 0, k), m.index("</li>", k) + 5
    r = m[i:j].replace("c08-where-light-begins", "c10-launch-test").replace("Where the Light Begins", NEW_EXPERIMENT)
    r = re.sub(r'(<span class="sl">)[^<]*', r"\g<1>See whether a sixth one arrives.", r)
    r = re.sub(r'(<span class="cn"[^>]*>)5', r"\g<1>6", r)
    s.put("site-map/site-map.html", m[:j] + "\n      " + r + m[j:])

    def change(ps):
        at = next(i for i, p in enumerate(ps) if p["id"] == "c08-where-light-begins")
        n = json.loads(json.dumps(next(p for p in ps if p["id"] == "c01-mirror-search")))
        n.update(id="c10-launch-test", t=NEW_EXPERIMENT, u=d + "c10-launch-test.html", l="Experiment 6")
        n["s"][0][0] = "Lanternfold is a word that only the new experiment has."
        ps.insert(at + 1, n)
    s.search(change)


def shuffled(items, seed=20260101):
    """Today's pictures in the app's own order (AMCore, TodaysPicture.shuffled)."""
    a, st, M = list(items), seed, 0xFFFFFFFF
    for i in range(len(a) - 1, 0, -1):
        st = (st + 0x6D2B79F5) & M
        t = ((st ^ (st >> 15)) * (1 | st)) & M
        t = ((t + (((t ^ (t >> 7)) * (61 | t)) & M)) & M) ^ t
        j = int((t ^ (t >> 14)) / 4294967296 * (i + 1))
        a[i], a[j] = a[j], a[i]
    return a


def today(ids):
    import datetime
    o = shuffled(ids)
    return o[(datetime.date.today() - datetime.date(2026, 1, 1)).days % len(o)]


def pics(s):
    """Three new pictures at the front, and today's own picture taken out."""
    t = s.read("stillpoint/data.js")
    m = re.search(r"window\.GALLERY\s*=\s*", t)
    g, end = json.JSONDecoder().raw_decode(t, m.end())
    out = today([o["id"] for o in g])
    new = []
    for n, (title, o) in enumerate(zip(PICTURES, (g[20], g[40], g[60])), 1):
        q = json.loads(json.dumps(o))
        q.update(id=f"launch-test-{n}", title=title, note="A picture for a test of the launch.")
        for k, v in [("src", o["src"])] + list(o["widths"].items()):
            f = f"_img/Launch Test/launch-test-{n}" + ("" if k == "src" else f"-{k}w") + os.path.splitext(v)[1]
            s.copy("stillpoint/" + v, "stillpoint/" + f)
            if k == "src":
                q["src"] = f
            else:
                q["widths"][k] = f
        new.append(q)
    g = new + [o for o in g if o["id"] != out]
    t = t[:m.end()] + json.dumps(g, ensure_ascii=False) + t[end:]
    t = t.replace("window.GALLERY_RETIRED = [", f'window.GALLERY_RETIRED = ["{out}", ')
    s.put("stillpoint/data.js", t)
    print(f"  taken out: {out}")

    def change(ps):
        e = next(p for p in ps if p["id"] == "collection")
        at = next((i for i, h in enumerate(e["h"]) if h[1] == out), None)
        if at is not None:
            e["h"][at][0], e["h"][at][1] = PICTURES[0], "launch-test-1"
            for x in (e["x"], e["xh"]):
                for i, v in enumerate(x):
                    if v == out:
                        x[i] = "launch-test-1"
                    elif isinstance(v, list) and v and v[0] == out:
                        v[0] = "launch-test-1"
    s.search(change)


def gone(s):
    p = "feeding-an-ai-agent-the-facts/your-order-is-on-the-truck.html"
    h = s.read("index.html")
    i, j = home_card(h, 10)
    s.put("index.html", h[:i] + h[j:].lstrip())
    renumber(s)
    m = s.read("site-map/site-map.html")
    i, j = map_entry(m, p)
    s.put("site-map/site-map.html", m[:i] + m[j:])
    s.search(lambda ps: ps.remove(next(x for x in ps if x["u"] == p)))
    s.drop(p)
    s.drop("feeding-an-ai-agent-the-facts/feeding-an-ai-agent-the-facts.html")


def moved(s):
    a, b = "did-ai-write-this/a-likely-story.html", "did-ai-write-this/a-very-likely-story.html"
    s.copy(a, b)
    s.sub(b, "a-likely-story.html", "a-very-likely-story.html", 0)
    r = s.read("did-ai-write-this/did-ai-write-this.html").replace("a-likely-story.html", "a-very-likely-story.html")
    s.put("did-ai-write-this/did-ai-write-this.html", r)
    s.put(a, r)
    for f in ("index.html", "site-map/site-map.html", "search-index.json", "feed.xml", "sitemap.xml"):
        s.sub(f, "a-likely-story.html", "a-very-likely-story.html", 0)


MAKE = {"first": [], "word": [word], "essay": [essay], "exper": [exper], "pics": [pics], "gone": [gone], "off": [gone], "moved": [moved],
        "all": [word, exper, pics, essay], "starter": [], "half": [word], "empty": [word], "errpage": [word], "dead": [essay]}


def main():
    site, out = sys.argv[1:3]
    for name in sys.argv[3:] or MAKE:
        s = State(site, out, name)
        for f in MAKE[name]:
            f(s)
        r = subprocess.run([sys.executable, os.path.join(HERE, "build_app_json.py"), s.d, "--generated", "2026-12-29T10:00:00Z",
                            *(["--previous", os.path.join(out, "first", "app.json")] if name == "off" else [])], capture_output=True, text=True)
        print(f"{name}: " + r.stdout.strip().replace(s.d + "/", ""))
        if r.returncode:
            return 1
        j = os.path.join(s.d, "app.json")
        with open(j, "rb") as f:
            b = f.read()
        if name == "starter" and os.environ.get("STARTER"):   # the very file the app was built with
            with open(os.environ["STARTER"], "rb") as f:
                s.put("app.json", f.read())
        if name == "half":
            s.put("app.json", b[: len(b) // 2])
        if name == "empty":
            s.put("app.json", b"")
        if name == "errpage":
            s.put("app.json", b"<!DOCTYPE html><html><head><title>Site not found</title></head><body>404</body></html>")
        if name == "dead":
            s.drop(NEW)
    return 0


if __name__ == "__main__":
    sys.exit(main())
