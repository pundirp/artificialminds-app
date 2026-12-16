import json, os, sys, re, urllib.parse
from html.parser import HTMLParser
repo = sys.argv[1]
m = json.load(open(os.path.join(repo, 'Pages/manifest.json')))['pages']
a = json.load(open(os.path.join(repo, 'Starter/app.json')))
SITE = 'https://artificial-minds.org/'
bundled = {u.split('#')[0] for u in m}
pieces = {p['url']: p for p in a['pieces']}
moved = {x['old']: x['new'] for x in a['moved']}
pages = {u: v['name'] for u, v in m.items() if u.endswith('.html')}
class P(HTMLParser):
    def __init__(s):
        super().__init__(convert_charrefs=True); s.links = []; s.ids = set(); s.cur = None; s.txt = ''; s.stack = []
    def handle_starttag(s, t, at):
        d = dict(at)
        if t not in ('br','img','meta','link','input','hr','source','wbr','col','area','base','embed','param','track'):
            s.stack.append((t, d.get('id') or '', (d.get('class') or '').split(' ')[0]))
        if d.get('id'): s.ids.add(d['id'])
        if d.get('name') and t == 'a': s.ids.add(d['name'])
        if t == 'a' and d.get('href') is not None:
            ctx = [x for x in s.stack[:-1] if x[0] in ('nav','header','footer','aside') or x[1] or x[2]]
            s.cur = [d['href'], '', '/'.join((x[0] + ('#' + x[1] if x[1] else '') + ('.' + x[2] if x[2] else '')) for x in ctx[-3:])]; s.links.append(s.cur)
    def handle_endtag(s, t):
        if t == 'a': s.cur = None
        for i in range(len(s.stack) - 1, -1, -1):
            if s.stack[i][0] == t: del s.stack[i:]; break
    def handle_data(s, d):
        if s.cur is not None: s.cur[1] += d
parsed = {}
for u, n in pages.items():
    p = P(); p.feed(open(os.path.join(repo, 'Pages', n), encoding='utf-8').read()); parsed[u] = p
def kind(src, href):
    if href.startswith('mailto:'): return 'mail', href
    if href.startswith('tel:'): return 'tel', href
    if href.startswith('javascript:'): return 'javascript', href
    full = urllib.parse.urljoin(src, href)
    base, _, frag = full.partition('#')
    if not full.startswith(SITE):
        return ('outside' if full.startswith('http') else 'other'), full
    if base == src: return ('same-page-anchor' if frag else 'same-page'), full
    if base in moved: base2 = moved[base]
    else: base2 = base
    path = base2[len(SITE):]
    if path.startswith('stillpoint/'): return 'gallery', full
    if path.startswith('about/'): return 'about', full
    if path.startswith('privacy/'): return 'privacy', full
    p = pieces.get(base2)
    if p:
        k = p['kind']
        if k == 'essay': return ('essay-chapter' if frag else 'essay'), full
        if k == 'experiment': return 'experiment', full
        return k, full
    if base2 in bundled:
        return 'bundled-file', full
    return 'site-not-bundled', full
rows = []
for u, p in parsed.items():
    for href, text, tgt in p.links:
        k, full = kind(u, href)
        status = ''
        base, _, frag = full.partition('#')
        if k in ('same-page-anchor', 'essay-chapter', 'experiment', 'essay', 'about', 'privacy') and frag:
            tgtpage = moved.get(base, base)
            if tgtpage in parsed and frag not in parsed[tgtpage].ids: status = 'MISSING-ANCHOR'
        if k in ('essay', 'essay-chapter', 'experiment', 'about', 'privacy'):
            if moved.get(base, base) not in pages: status = 'NOT-BUNDLED'
            if base in moved: status = (status + ' MOVED-ADDRESS').strip()
        rows.append((k, u[len(SITE):], full, ' '.join(text.split())[:60], tgt, status))
from collections import Counter
c = Counter(r[0] for r in rows)
print('total links', len(rows)); print(dict(sorted(c.items())))
for r in sorted(rows): print('\t'.join(r))
