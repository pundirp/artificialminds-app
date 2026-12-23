# Chooses one section and one sentence of each article from the index and the search index, and writes V3Data.swift.
import json, re
s = json.load(open('Starter/search-index.json'))['pieces']; a = json.load(open('Starter/app.json'))['pieces']
low = "\n".join(l[0].lower() for p in s for l in p['s'])
rows = []
n = 0
for p in a:
    if p.get('kind') not in ('essay', 'gallery'): continue
    n += 1
    path = p['url'].split('.org/')[1]
    if n == 1: continue
    q = next(x for x in s if x['u'] == path)
    ch = [c for c in p['chapters']]; c = ch[len(ch) // 2]
    apx = [c for c in p.get('appendix', []) if c['title'] != 'Appendix']
    best = None; L = q['s']
    mid = int(len(L) * 0.45)
    for k in sorted(range(len(L)), key=lambda k: abs(k - mid)):
        t = L[k][0]; w = t.split()
        if L[k][2] != 4 or not 10 <= len(w) <= 26 or low.count(t.lower()) != 1: continue
        for i in range(1, len(w) - 4):
            ph = w[i:i + 4]
            if all(re.fullmatch(r"[A-Za-z]+", x) for x in ph) and sum(len(x) > 5 for x in ph) >= 3 and len(" ".join(ph)) > 18 and low.count(" ".join(ph).lower()) == 1:
                best = (" ".join(ph), t, q['x'][k][0] if isinstance(q['x'][k], list) else q['x'][k]); break
        if best: break
    rows.append((n, p['id'], path, c['id'], c['title'], apx[-1]['id'] if apx else '', best[0], best[1]))
    print(rows[-1], best[2])
q = lambda t: json.dumps(t, ensure_ascii=False)
open('UITests/V3/V3Data.swift', 'w').write("// Written by .github/v3/pick.py\nstruct V3Article { var n: Int; var id, path, section, sectionTitle, last, phrase, sentence: String }\nlet v3Articles: [V3Article] = [\n"
  + "".join("    V3Article(n: %d, id: %s),\n" % (r[0], ", ".join(k + (": " if k else "") + q(v) for k, v in zip(("", "path", "section", "sectionTitle", "last", "phrase", "sentence"), r[1:]))) for r in rows) + "]\n")
