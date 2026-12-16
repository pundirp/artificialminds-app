import json, os, sys, urllib.parse, hashlib
repo, site = sys.argv[1], sys.argv[2]
a = json.load(open(os.path.join(repo, 'Starter/app.json')))
js = open(os.path.join(site, 'stillpoint/data.js')).read()
g = json.JSONDecoder().raw_decode(js[js.index("["):])[0]
pics = a['pictures']
print('app.json pictures', len(pics), 'site data.js', len(g))
ids = [p['id'] for p in pics]
print('duplicate ids', len(ids) - len(set(ids)))
titles = [p['title'] for p in pics]
print('duplicate titles', [t for t in set(titles) if titles.count(t) > 1])
files = [p['file'] for p in pics]
print('duplicate files', len(files) - len(set(files)))
print('order equal', ids == [x['id'] for x in g])
bad = 0
for p, x in zip(pics, g):
    for k1, k2 in (('title','title'),('maker','artist'),('note','note'),('width','w'),('height','h')):
        if p.get(k1) != x.get(k2):
            bad += 1; print('FIELD', p['id'], k1, repr(p.get(k1))[:60], repr(x.get(k2))[:60])
    src = 'https://artificial-minds.org/stillpoint/' + urllib.parse.quote(x['src'])
    if p['file'] != src: bad += 1; print('FILE', p['id'], p['file'], src)
    if not os.path.exists(os.path.join(site, 'stillpoint', x['src'])): print('SITE FILE MISSING', x['src'])
print('field mismatches', bad)
# small copies in Starter/files
fm = json.load(open(os.path.join(repo, 'Starter/files/manifest.json')))['files']
have = 0; miss = []
for p in pics:
    cand = [p['file']] + list(p.get('sizes', {}).values())
    hit = [c for c in cand if c in fm]
    if hit:
        have += 1
        f = os.path.join(repo, 'Starter/files', fm[hit[0]])
        if not os.path.exists(f): miss.append((p['id'], 'file missing on disk'))
    else:
        # look by id substring
        alt = [k for k in fm if p['id'] in k or os.path.basename(urllib.parse.unquote(p['file'])).rsplit('.',1)[0] in urllib.parse.unquote(k)]
        miss.append((p['id'], alt[:2]))
print('pictures with a bundled copy', have, 'without', len(miss))
for m in miss[:10]: print('  ', m)
print('Starter/files manifest entries', len(fm))
