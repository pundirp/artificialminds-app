import json, hashlib, os, sys
repo, site = sys.argv[1], sys.argv[2]
m = json.load(open(os.path.join(repo, 'Pages/manifest.json')))['pages']
ok = diff = missing_site = missing_file = 0
diffs = []
for url, v in m.items():
    rel = url.split('https://artificial-minds.org/', 1)[1]
    rel = rel.split('?')[0].split('#')[0]
    if rel == '' or rel.endswith('/'):
        rel += 'index.html'
    p = os.path.join(site, rel)
    f = os.path.join(repo, 'Pages', v['name'])
    if not os.path.exists(f):
        missing_file += 1; diffs.append(('NOFILE', url)); continue
    b = open(f, 'rb').read()
    if hashlib.sha256(b).hexdigest() != v['hash']:
        diffs.append(('HASHMISMATCH', url))
    if not os.path.exists(p):
        missing_site += 1; diffs.append(('NOTONSITE', url)); continue
    if open(p, 'rb').read() == b: ok += 1
    else: diff += 1; diffs.append(('DIFF', url))
print('ok', ok, 'diff', diff, 'notonsite', missing_site, 'nofile', missing_file)
for d in diffs: print(*d)
