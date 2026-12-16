import json, os, sys, re, urllib.parse
from html.parser import HTMLParser
repo = sys.argv[1]
m = json.load(open(os.path.join(repo, 'Pages/manifest.json')))['pages']
keys = {u.split('#')[0] for u in m}
pages = {u: v['name'] for u, v in m.items() if u.endswith('.html')}
class P(HTMLParser):
    def __init__(s):
        super().__init__(convert_charrefs=True); s.res = []; s.ctl = []; s.inscript = False; s.inlinecss = []
        s.tag_stack = []
    def handle_starttag(s, t, at):
        d = dict(at)
        for k in ('src', 'poster', 'data-src'):
            if d.get(k): s.res.append((t, d[k]))
        for k in ('srcset', 'data-srcset'):
            if d.get(k):
                for part in d[k].split(','):
                    u = part.strip().split(' ')[0]
                    if u: s.res.append((t + '[srcset]', u))
        if t == 'link' and d.get('href') and ('stylesheet' in (d.get('rel') or '') or 'preload' in (d.get('rel') or '') or 'icon' in (d.get('rel') or '')):
            s.res.append(('link:' + (d.get('rel') or ''), d['href']))
        if d.get('style') and 'url(' in d['style']: s.inlinecss.append(d['style'])
        if t in ('button', 'input', 'select', 'textarea', 'summary', 'details') or 'data-interactive' in d or d.get('role') in ('button', 'slider', 'tab'):
            s.ctl.append((t, d.get('type', ''), d.get('id', ''), (d.get('class') or '')[:30], d.get('aria-label', '')[:40]))
        if t == 'style': s.inscript = 'style'
    def handle_endtag(s, t):
        if t == 'style': s.inscript = False
    def handle_data(s, data):
        if s.inscript == 'style': s.inlinecss.append(data)
def css_urls(text):
    return [u.strip('\'" ') for u in re.findall(r'url\(([^)]+)\)', text)]
missing = []
report = []
for u, n in sorted(pages.items()):
    p = P(); p.feed(open(os.path.join(repo, 'Pages', n), encoding='utf-8').read())
    res = list(p.res)
    for c in p.inlinecss: res += [('css', x) for x in css_urls(c)]
    # external stylesheets
    for t, r in list(res):
        if t.startswith('link:') and 'stylesheet' in t:
            full = urllib.parse.urljoin(u, r)
            if full in m:
                css = open(os.path.join(repo, 'Pages', m[full]['name']), encoding='utf-8', errors='replace').read()
                for x in css_urls(css):
                    if not x.startswith('data:'): res.append(('css@' + r, urllib.parse.urljoin(full, x)))
    own = outside = 0; miss = []
    for t, r in res:
        if r.startswith('data:') or r.startswith('#'): continue
        full = urllib.parse.urljoin(u, r).split('#')[0]
        if not full.startswith('https://artificial-minds.org/'):
            outside += 1; miss.append(('OUTSIDE', t, full)); continue
        own += 1
        if full not in keys and urllib.parse.unquote(full) not in keys and full.split('?')[0] not in keys:
            miss.append(('MISSING', t, full))
    from collections import Counter
    cc = Counter(c[0] for c in p.ctl)
    report.append((u.split('.org/')[1], own, outside, len([x for x in miss if x[0]=='MISSING']), dict(cc)))
    missing += [(u.split('.org/')[1],) + x for x in miss]
for r in report: print(*r, sep='\t')
print('--- missing or outside resources:', len(missing))
for x in missing[:60]: print(*x, sep='\t')
