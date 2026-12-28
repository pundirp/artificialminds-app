#!/usr/bin/env python3
"""Tests build_app_json.py on a copy of the published site:  python3 test_build_app_json.py SITE_FOLDER

It checks that the same folder gives the same bytes, that the folder's own files are left as they were, that known facts of
the site stand in the file, and that every planted fault stops the tool with a line that names it and leaves no app.json.
"""
import hashlib, json, os, re, shutil, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from make_states import State, CAM, home_card, map_entry, renumber  # noqa: E402

FEEL = "can-artificial-minds-feel/can-artificial-minds-feel.html"
LAW = "artificial-minds-and-the-law/artificial-minds-and-the-law.html"


def run(folder, *more):
    r = subprocess.run([sys.executable, "-I", os.path.join(HERE, "build_app_json.py"), folder, "--generated", "2026-12-29T10:00:00Z", *more],
                       capture_output=True, text=True)
    return r.returncode, (r.stdout + r.stderr).strip()


def cut(s, p, part=0.5):
    t = s.read(p)
    s.put(p, t[: int(len(t) * part)])


def lose_map_entry(s):
    m = s.read("site-map/site-map.html")
    i, j = map_entry(m, LAW)
    s.put("site-map/site-map.html", m[:i] + m[j:])


def lose_home_card(s):
    h = s.read("index.html")
    i, j = home_card(h, 3)
    s.put("index.html", h[:i] + h[j:])
    renumber(s)


def twice(s):
    t = s.read("stillpoint/data.js")
    s.put("stillpoint/data.js", t.replace('"id": "nearer-now"', '"id": "where-the-music-sits"', 1))


FAULTS = {
    "a page is missing": (lambda s: s.drop(CAM), "same-camera-new-lens.html is not in the folder"),
    "a page is half written": (lambda s: cut(s, CAM), "half written"),
    "a page is empty": (lambda s: s.put(CAM, b""), "is empty"),
    "a page has no description": (lambda s: s.sub(CAM, '<meta name="description"', '<meta name="was-description"'), "has no <meta> description"),
    "a page has no date": (lambda s: s.sub(CAM, "article:published_time", "article:was_time"), "has no <meta> article:published_time"),
    "a date is no date": (lambda s: s.sub(CAM, 'published_time" content="2026-11-30', 'published_time" content="30 Nov 2026'), "is not a date"),
    "the share picture is missing": (lambda s: s.drop("og/same-camera-new-lens-2026-12-01.jpg"), "og/same-camera-new-lens-2026-12-01.jpg is not in the folder"),
    "the home card's picture is missing": (lambda s: s.drop("img/home/27-lora-camera-700.webp"), "27-lora-camera-700.webp is not in the folder"),
    "the home card's picture is not a picture": (lambda s: s.put("img/home/27-lora-camera-700.webp", b"no picture at all, only words"), "the size of img/home/27-lora-camera-700.webp cannot be read"),
    "the site map lacks a piece": (lose_map_entry, "the site map does not list it"),
    "the home page lacks a piece": (lose_home_card, "the home page has no card for it"),
    "home and map differ in a title": (lambda s: s.sub("index.html", '<span class="tt">Artificial Minds and the Law<', '<span class="tt">Artificial Minds and Laws<'), "the home page says"),
    "the search index has an old title": (lambda s: s.search(lambda ps: [p.update(t="An Old Title") for p in ps if p["u"] == LAW]), "search-index.json says 'An Old Title'"),
    "the search index lacks a page": (lambda s: s.search(lambda ps: ps.remove(next(p for p in ps if p["u"] == LAW))), "not in search-index.json"),
    "the search index is half written": (lambda s: cut(s, "search-index.json"), "search-index.json cannot be read as JSON"),
    "a chapter leads nowhere": (lambda s: s.sub("site-map/site-map.html", "same-camera-new-lens.html#s2", "same-camera-new-lens.html#s22"), "nothing on the page has the id 's22'"),
    "a section leads nowhere": (lambda s: s.sub(LAW, 'href="#ch6b">Can', 'href="#ch66">Can'), "nothing on the page has the id 'ch66', to which the page's own Contents entry"),
    "the Law's Contents has no sections": (lambda s: s.put(LAW, re.sub(r'<span class="subnum[^>]*>[^<]*</span>', "", s.read(LAW))), "has no numbered sections"),
    "an experiment has no card": (lambda s: s.sub(FEEL, '<a class="card" href="c05-grammar-trap.html"', '<a class="cart" href="c05-grammar-trap.html"'), "has no card for the experiment"),
    "a gallery picture is missing": (lambda s: s.drop("stillpoint/_img/Opus 4.8/nearer-now-600w.jpg"), "nearer-now-600w.jpg is not in the folder"),
    "two pictures have one id": (twice, "two pictures have the id"),
    "a picture says a wrong size": (lambda s: s.sub("stillpoint/data.js", '"w": 1460', '"w": 1461'), "and its file is"),
    "the gallery's list is half written": (lambda s: cut(s, "stillpoint/data.js"), "stillpoint/data.js"),
    "a moved page leads nowhere": (lambda s: s.sub("why-so-much-data/why-so-much-data.html", "url=https://artificial-minds.org/why-so-much-data/who-", "url=https://artificial-minds.org/why-so-much-data/what-"), "is not in the folder"),
    "the privacy policy is missing": (lambda s: s.drop("privacy/privacy.html"), "privacy/privacy.html is not in the folder"),
    "the feed is half written": (lambda s: cut(s, "feed.xml"), "feed.xml is half written"),
    "not the site at all": (lambda s: s.drop("index.html"), "is not the published site"),
}


def digest(folder):
    h = hashlib.sha256()
    for d, dirs, names in sorted(os.walk(folder)):
        for n in sorted(names):
            with open(os.path.join(d, n), "rb") as f:
                h.update(n.encode() + f.read())
    return h.hexdigest()


def main():
    given, bad = sys.argv[1], []
    tmp = tempfile.mkdtemp()
    site = os.path.join(tmp, "site")   # hard links want one disk
    shutil.copytree(given, site, ignore=shutil.ignore_patterns(".git"))
    if os.path.exists(site + "/app.json"):
        os.remove(site + "/app.json")
    before = digest(site)

    def check(what, ok, said=""):
        print(("ok    " if ok else "WRONG ") + what + (f"  [{said}]" if said else ""))
        if not ok:
            bad.append(what)
    outs = []
    for n in (1, 2):
        code, said = run(site, "--out", f"{tmp}/{n}.json")
        check(f"writes the file, time {n}", code == 0, said.splitlines()[0].replace(tmp, ""))
        with open(f"{tmp}/{n}.json", "rb") as f:
            outs.append(f.read())
    check("the same folder gives the same bytes", outs[0] == outs[1])
    check("the folder is left as it was", digest(site) == before)
    j = json.loads(outs[0])
    p = {x["id"]: x for x in j["pieces"]}
    check("no piece without a title, a line and a hash", all(x["title"] and x["hash"] and (x["kind"] == "experiment" or x["card"]["line"]) for x in p.values()))
    check("an article's chapters", [c["id"] for c in p["10"]["chapters"]] == ["s1", "s2", "s3", "s4", "conclusion"])
    check("the numbers that a page prints and the site map does not", [[c["num"] for c in p[i]["chapters"]] for i in ("10", "2b")] == [["1", "2", "3", "4", ""], ["1", "2", "3", "4", "5", ""]])
    check("the Law's sections, one step in", [[c["num"] for c in x.get("sections", [])] for x in p["2b"]["chapters"]] ==
          [["1.1", "1.2"], ["2.1", "2.2", "2.3", "2.4", "2.5"], ["3.1", "3.2", "3.3", "3.4"], ["4.1", "4.2", "4.3"], ["5.1", "5.2"], []])
    check("and no other article's", not any("sections" in c for x in p.values() if x["id"] != "2b" for c in x.get("chapters", [])))
    check("an experiment's label, line and parent", (p["mirror-search"]["label"], p["mirror-search"]["partOf"]) == ("Experiment 1", "2a"))
    check("no file of another site", not re.search(r'"url": "(?!https://artificial-minds\.org/)', outs[0].decode()))
    check("app.json does not list itself", not any(f["url"].endswith("/app.json") for f in j["files"]))

    # An essay is taken off, and the live file still has it: it stays in the list, last, as withdrawn, and stays so in the next file.
    from make_states import gone
    s = State(site, tmp, "off")
    gone(s)
    code, said = run(s.d, "--previous", f"{tmp}/1.json")
    with open(s.d + "/app.json", "rb") as f:
        first = f.read()
    q = json.loads(first)["pieces"]
    check("an essay that is taken off is marked as withdrawn", (code, q[-1]["id"], q[-1]["status"], "hash" in q[-1], len(q)) == (0, "8", "withdrawn", False, len(p)), said.splitlines()[1])
    shutil.copy(s.d + "/app.json", f"{tmp}/live.json")
    code, said = run(s.d, "--previous", f"{tmp}/live.json")
    with open(s.d + "/app.json", "rb") as f:
        check("and it stays so in the next file", f.read() == first)
    code, said = run(site, "--previous", f"{tmp}/live.json", "--out", f"{tmp}/back.json")
    with open(f"{tmp}/back.json", "rb") as f:
        check("an essay that comes back is live again", f.read() == outs[0])
    with open(f"{tmp}/live.json", "wb") as f:
        f.write(first[:5000])
    code, said = run(site, "--previous", f"{tmp}/live.json", "--out", f"{tmp}/no.json")
    check("stops when the live file is half written", code == 1 and said.startswith("STOPPED: ") and not os.path.exists(f"{tmp}/no.json"), said.replace(tmp, ""))
    shutil.rmtree(s.d)

    def fault(item):
        n, (what, (plant, says)) = item
        s = State(site, tmp, f"f{n}")
        plant(s)
        code, said = run(s.d)
        ok = code == 1 and says in said and said.startswith("STOPPED: ") and "\n" not in said and not os.path.exists(s.d + "/app.json")
        shutil.rmtree(s.d)
        return "stops when " + what, ok, said.replace(tmp, "")[:170]
    with ThreadPoolExecutor(4) as pool:
        for r in pool.map(fault, enumerate(FAULTS.items())):
            check(*r)
    shutil.rmtree(tmp)
    print(f"{len(bad)} wrong" if bad else "all right")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
