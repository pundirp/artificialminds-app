import json, re, sys
s = json.load(open(sys.argv[1] + '/Starter/search-index.json'))
alltext = {p['u']: ' '.join(x[0] for x in p['s']) for p in s['pieces']}
def norm(t): return re.sub(r'\s+', ' ', re.sub(r'[^\w\s]', ' ', t.lower())).strip()
nall = {u: norm(t) for u, t in alltext.items()}
out = []
for p in s['pieces']:
    u = p['u']
    if u.count('/') != 1 or '/c0' in u or u.startswith(('about', 'privacy', 'stillpoint')): continue
    sents = p['s']; n = len(sents)
    for off in range(0, n // 4):
        for sign in (1, -1):
            i = n // 2 + sign * off
            t = sents[i][0]
            w = t.split()
            if len(w) < 9 or any(c.isdigit() for c in t) or '"' in t or '“' in t: continue
            for st in range(2, len(w) - 6):
                ph = ' '.join(w[st:st + 5]).strip('.,;:!?()’‘')
                if not re.fullmatch(r"[A-Za-z ,']+", ph): continue
                np_ = norm(ph)
                hits = [x for x, t2 in nall.items() if np_ in t2]
                if hits == [u]:
                    out.append((u, i, n, ph, t)); break
            if out and out[-1][0] == u: break
        if out and out[-1][0] == u: break
for o in out: print('%s\t%d/%d\t%s\t%s' % (o[0], o[1], o[2], o[3], o[4][:140]))
