"""Group the sweep's measurements into candidate findings. Prints a compact summary; writes data-summary.json."""
import json, glob, re, collections, difflib, os
import sys
D = os.environ.get('OUT', '/home/claude/step4/webkit/work/out/')
runs = [json.load(open(f)) for f in sorted(glob.glob(D + 'data/*.json'))]
cfg = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'config.mjs')).read()
devs = re.findall(r"\['(\w+)', '(phone|ipad)', (\d+), (\d+), (\d+), (\d+), '([^']+)'", cfg)
DEV = {d[0]: dict(kind=d[1], w=int(d[2]), h=int(d[3]), top=int(d[4]), bottom=int(d[5]), label=d[6]) for d in devs}
EXP = {'mirror-search','human-or-machine','grammar-trap','stitched-movie','where-the-light-begins'}
summary = collections.defaultdict(lambda: collections.defaultdict(list))
def add(cat, key, where): summary[cat][key].append(where)

for r in runs:
    pg, dv = r['page'], r['dev']
    for t, s in r['states'].items():
        w = f'{dv}/{t}'
        if s['docSW'] > s['vw'] + 1: add('page-overflow', pg, f"{w}:{s['docSW']}>{s['vw']}")
        if isinstance(s.get('panX'), int) and s['panX'] > 0: add('page-pans-sideways', pg, f"{w}:scrollX {s['panX']}")
        for o in s['off']:
            if o['h'] <= 2: continue
            add('off-viewport', f"{pg} | {o['sel']} | {o['txt'][:30]}", f"{w}:L{o['l']}R{o['r']}")
        for c in s['clipped']:
            if c.get('kind') == 'x' and c['cw'] <= 2: continue
            if c.get('kind') == 'y' and c['ch'] <= 2: continue
            add('clipped-' + c.get('kind', '?'), f"{pg} | {c['sel']}", f"{w}:{c.get('sw', c.get('sh'))}>{c.get('cw', c.get('ch'))}")
        for c in s['scrollers']:
            add('h-scroller', f"{pg} | {c['sel']}", f"{w}:{c['sw']}>{c['cw']}")
        for o in s.get('overlaps', []):
            if o['iy'] <= 2: continue
            add('overlap', f"{pg} | {o['a']} [{o['at']}] x {o['b']} [{o['bt']}]", f"{w}@y{o['y']}")
        for f in s['fixed']:
            add('fixed', f"{pg} | {f['sel']} {f['pos']} | {f['txt'][:20]}", f"{w}:y{f['y']}h{f['h']}")
        for tp in s['tapsSmall']:
            add('tap-small', f"{pg} | {re.sub(r'#[-\w]+', '#id', tp['sel'])} | {tp['tag']}", f"{w}:{tp['w']}x{tp['h']}")
        for c in s.get('chrome', []):
            add('chrome-visible', f"{pg} | {c['sel']} | {c['txt'][:30]}", f"{w}:y{c['y']}")
        for c in s.get('homeLinks', []):
            add('home-link-visible', f"{pg} | {c['sel']} | {c['txt'][:30]}", f"{w}:y{c['y']}")
        for c in s.get('scrollers', []):
            if 'am-wide' in c['sel']: add('am-wide-scroller', f"{pg} | {c['sel']}", f"{w}:{c['sw']}>{c['cw']}")
        for o in s.get('off', []):
            if 'am-wide' in o['sel']: add('am-wide-content-offscreen', f"{pg} | {o['sel']}", f"{w}:L{o['l']}R{o['r']}")
        for st in s.get('stickyUnderBar', []):
            add('sticky-under-bar', f"{pg} | {st['tag']}.{st['cls']} {st['pos']} | {st['txt'][:20]}", f"{w}:y{st['y']}h{st['h']}")
        e = s.get('end')
        if e and DEV.get(dv) and r['page'] not in EXP:
            gap = e['docH'] - e['lastTextBottom']
            if gap < DEV[dv]['bottom']: add('end-under-bottom-inset', f"{pg}", f"{w}:gap{gap}<{DEV[dv]['bottom']} '{e['lastTxt'][:25]}'")
        if DEV.get(dv) and r['page'] not in EXP and s['firstContentY'] < DEV[dv]['top'] + 10:
            add('first-content-in-bar-or-fade', pg, f"{w}:first{s['firstContentY']}<top{DEV[dv]['top']}+10")
        if s['fontsBad']: add('font-error', pg, w + ':' + ','.join(s['fontsBad']))
        if s['brokenImg']: add('broken-img', pg, w + ':' + ','.join(s['brokenImg']))
    lg = r.get('log', {})
    for m in lg.get('missing', []): add('missing-file', f"{pg} | {m}", dv)
    for m in lg.get('errors', []): add('page-error', f"{pg} | {m[:120]}", dv)
    for m in lg.get('console', []): add('console-error', f"{pg} | {m[:120]}", dv)
    for m in lg.get('failed', []): add('request-failed', f"{pg} | {m[:120]}", dv)

    if r.get('web'):
        for c in r['web'].get('chrome', []): pass
        for c in r['web']['scrollers']: add('web-h-scroller', f"{pg} | {c['sel']}", f"{dv}:{c['sw']}>{c['cw']}")
        if r['web']['docSW'] > r['web']['vw'] + 1: add('web-page-overflow', pg, f"{dv}:{r['web']['docSW']}>{r['web']['vw']}")
    # the top of the page: reader against the website, h1-relative positions
    d = r['states'].get('d'); wv = r.get('web')
    if d and wv and d['top'].get('h1') and wv['top'].get('h1'):
        ah, wh = d['top']['h1'], wv['top']['h1']
        add('top-h1', pg, f"{dv}: app y{ah['y']} x{ah['x']} w{ah['w']} | web y{wh['y']} x{wh['x']} w{wh['w']} | inset {DEV[dv]['top']} | first content app {d['firstContentY']} web {wv['firstContentY']}")
        wb = {b['sel']: b for b in wv['top'].get('blocks', [])}
        for b in d['top'].get('blocks', []):
            o = wb.get(b['sel'])
            if not o: continue
            dy = (b['y'] - ah['y']) - (o['y'] - wh['y']); dx = b['x'] - o['x']
            if abs(dx) > 1 or abs(b['w'] - o['w']) > 1: add('top-x-diff', f"{pg} | {b['sel']}", f"{dv}: dx{dx} dw{b['w'] - o['w']}")
            if abs(dy) > 1 and b['y'] > ah['y']: add('top-y-diff-after-h1', f"{pg} | {b['sel']} | {b['txt'][:25]}", f"{dv}: {dy:+d}")
            if b['y'] < ah['y'] and abs(dy) > 1: add('top-y-diff-before-h1', f"{pg} | {b['sel']}", f"{dv}: {dy:+d}")
    # words
    if d and wv and 'text' in d and 'text' in wv:
        norm = lambda t: [l.strip() for l in re.split(r'\n+', t) if l.strip()]
        a, b = norm(wv['text']), norm(d['text'])
        sm = difflib.SequenceMatcher(None, a, b, autojunk=False)
        for op, i1, i2, j1, j2 in sm.get_opcodes():
            if op == 'equal': continue
            add('words', f"{pg} | {op} | web: {' / '.join(a[i1:i2])[:160]} || app: {' / '.join(b[j1:j2])[:160]}", dv)

out = {c: {k: v for k, v in sorted(m.items())} for c, m in summary.items()}
json.dump(out, open(D + 'data-summary.json', 'w'), indent=0)
for c, m in out.items():
    print(f'== {c}: {len(m)} keys')
    for k, v in list(m.items())[:int(os.environ.get('N', 12))]:
        print('  ', k[:230], '::', len(v), '::', ' '.join(v[:6])[:260])
