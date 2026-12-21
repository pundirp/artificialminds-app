"""Materialize the app's synthetic A and B as site folders before generating either index."""
import json, re, shutil, sys
from pathlib import Path
from generate import build

def prepare(folder, site):
    expect = json.loads((folder/"expect.json").read_text())
    for name in ("a", "b"):
        root = folder/name
        (root/"app.json").unlink()
        # Keep the test's own hero, essay and search bytes. Supply absent publishing inputs.
        for f in site.rglob("*"):
            rel = f.relative_to(site)
            if not f.is_file() or any(p.startswith(".") for p in rel.parts) or f.name == "app.json":
                continue
            target = root/rel
            if not target.exists():
                target.parent.mkdir(parents=True,exist_ok=True)
                shutil.copyfile(f,target)
        if name == "b":
            path = "follow-site-test/follow-site-test.html"
            title, line = expect["newTitle"], expect["newText"]
            home = root/"index.html"
            h = re.sub(r'<a data-id="4".*?</a>',"",home.read_text(),flags=re.S)
            home.write_text(h.replace("</body>",f'<a data-id="11" href="{path}">{title}</a></body>'))
            sm = root/"site-map/site-map.html"
            txt = re.sub(r'<li class="proj" id="p4">.*?(?=<li class="proj[^"]*" id="p5">)',"",sm.read_text(),flags=re.S)
            sm.write_text(txt.replace("</body>",f'''<li class="proj" id="p11">
              <div class="pic"><img src="../follow-site-test/card.webp" width="700" height="402" alt=""></div>
              <h2 class="pt"><a href="../{path}">{title}</a></h2><p class="blurb">{line}</p></li></body>'''))
            doc = root/path
            doc.write_text(doc.read_text().replace("</head>",f'''<meta name="description" content="{line}">
              <meta property="article:published_time" content="2026-12-18">
              <meta property="article:modified_time" content="2026-12-18">
              <meta property="og:image" content="/follow-site-test/card.webp">
              <meta property="og:image:width" content="700"><meta property="og:image:height" content="402">
              <meta property="og:image:alt" content=""></head>'''))
            data = root/"stillpoint/data.js"
            source = data.read_text()
            start = source.index("[")
            pics,n = json.JSONDecoder().raw_decode(source,start)
            pics.append(dict(pics[0],id="follow-site-test-picture",title=expect["pictureTitle"]))
            data.write_text(source[:start]+json.dumps(pics)+source[n:])
        idx = build(root, folder/"a/app.json" if name=="b" else None)
        assert len(idx["pictures"]) == expect["pictures"+name.upper()]
        assert ("11" in {p["id"] for p in idx["pieces"]}) == (name=="b")
        print("Generated",name,len(idx["pieces"]),len(idx["pictures"]),len(idx["files"]))

if __name__ == "__main__":
    prepare(Path(sys.argv[1]),Path(sys.argv[2]))
