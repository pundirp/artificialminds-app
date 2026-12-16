"""Step 6 webkit: gathers one job's (or all jobs') results into two staging folders.
  python3 publish.py <results folder> <data stage> <shots stage> <device label> <cap>
data stage: the analysis (if sweep data is there), every data-*.json, a digest of the sweep (no page text), the logs.
shots stage: every picture as a JPEG at most 600 px wide, contact sheets of the sweep's page tops and ends and of the
Canon verdict cards, and index.tsv (file, test, label, device, text size). At most <cap> pictures.
Only pictures go to the shots branch; the data goes to the tester's own branch (see the workflow)."""
import sys, os, json, glob, shutil, subprocess
from PIL import Image, ImageDraw
src, dd, sd, dev_label, cap = sys.argv[1].rstrip('/') + '/', sys.argv[2].rstrip('/') + '/', sys.argv[3].rstrip('/') + '/', sys.argv[4], int(sys.argv[5])
here = os.path.dirname(os.path.abspath(__file__))
os.makedirs(dd + 'data', exist_ok=True); os.makedirs(dd + 'logs', exist_ok=True); os.makedirs(sd, exist_ok=True)

# 1. analysis of the sweep (per-page files under data/)
if glob.glob(src + 'data/*.json'):
    env = dict(os.environ, OUT=src, N='80')
    r = subprocess.run([sys.executable, os.path.join(here, 'analyze.py')], env=env, capture_output=True, text=True)
    open(dd + 'summary.txt', 'w').write(r.stdout + ('\nSTDERR\n' + r.stderr[-3000:] if r.returncode else ''))
    if os.path.exists(src + 'data-summary.json'): shutil.copy(src + 'data-summary.json', dd + 'data/')
    keep = ['vw', 'docSW', 'docH', 'panX', 'offN', 'off', 'clippedN', 'clipped', 'scrollers', 'top', 'belongs', 'firstContentY', 'end', 'fontsBad', 'brokenImg', 'chrome', 'homeLinks', 'tapsSmallN', 'tapsSmall', 'stickyUnderBar', 'overlapsN', 'fontUse', 'fixed']
    dig = {}
    for f in sorted(glob.glob(src + 'data/*.json')):
        d = json.load(open(f))
        k = d['page'] + '__' + d['dev']
        st = {t: {kk: (s.get(kk)[:10] if isinstance(s.get(kk), list) else s.get(kk)) for kk in keep} for t, s in d['states'].items()}
        for t, s in d['states'].items():
            st[t]['overlaps'] = (s.get('overlaps') or [])[:8]
        lg = d.get('log', {})
        dig[k] = {'states': st, 'notBundled': sorted(set(lg.get('notBundled', []))), 'blocked': sorted(set(lg.get('blocked', [])))[:10], 'errors': lg.get('errors', [])[:5], 'console': lg.get('console', [])[:5], 'failed': lg.get('failed', [])[:5],
                  'web': ({kk: d['web'].get(kk) for kk in ['vw', 'docSW', 'firstContentY', 'top', 'offN', 'off', 'clippedN', 'clipped']} if d.get('web') else None)}
    json.dump(dig, open(dd + 'data/sweep-digest.json', 'w'), separators=(',', ':'))
for f in glob.glob(src + 'data-*.json'):
    if not f.endswith('data-summary.json'): shutil.copy(f, dd + 'data/')
for f in glob.glob(src + '*.log'):
    shutil.copy(f, dd + 'logs/')

# 2. pictures
n = 0
index = []
def put(im, name, label, size='-'):
    global n
    if n >= cap: return
    im = im.convert('RGB')
    if im.width > 600: im = im.resize((600, round(im.height * 600 / im.width)), Image.LANCZOS)
    if im.height > 6000: im = im.crop((0, 0, im.width, 6000))
    os.makedirs(os.path.dirname(sd + name), exist_ok=True)
    im.save(sd + name, quality=72)
    index.append((name, label.split('__')[0], label, dev_label, size)); n += 1

def sheet(cells_rows, cols, W):
    """rows of (label, [image or None per column]) -> one picture; a red band between rows, the label in white."""
    rows = [(lab, [c.resize((W, round(c.height * W / c.width)), Image.LANCZOS) if c else None for c in cs]) for lab, cs in cells_rows]
    H = [max([c.height for c in cs if c] or [20]) for _, cs in rows]
    sh = Image.new('RGB', (cols * (W + 4) + 4, sum(h + 16 for h in H)), (190, 0, 0))
    dr = ImageDraw.Draw(sh); y = 0
    for (lab, cs), h in zip(rows, H):
        dr.text((4, y + 2), lab, fill='white'); y += 14
        for j, c in enumerate(cs):
            if c: sh.paste(c, (4 + j * (W + 4), y))
        y += h + 2
    return sh

def load(p):
    try: return Image.open(p)
    except Exception: return None

# 2a. contact sheets of the sweep (tops, ends): per device, 6 pages a sheet, columns plain page d | reader d | reader xxxl
PAGES = ['2a', '2b', '3', '4', '5', '6a', '6b', '7', '8', '9', '10', 'about', 'privacy', 'mirror-search', 'human-or-machine', 'grammar-trap', 'stitched-movie', 'where-the-light-begins']
for kind in ['top', 'end']:
    devs = sorted({os.path.basename(p).split('__')[1] for p in glob.glob(src + f'shots/{kind}/*.png')})
    for dev in devs:
        for k in range(0, len(PAGES), 6):
            rows = []
            for pg in PAGES[k:k + 6]:
                cs = [load(src + f'shots/{kind}/{pg}__{dev}__{t}.png') for t in ['d__web', 'd__app', 'xxxl__app']]
                if any(cs): rows.append((f'{pg} {dev}  web d | app d | app xxxl', cs))
            if rows: put(sheet(rows, 3, 196), f'sheets/{kind}__{dev}__{k // 6 + 1}.jpg', f'sheet-{kind}__{dev}__pages {k + 1}-{k + 6}')
# 2b. Canon verdict cards: 4 devices a sheet, columns xs | d | xxxl
cv = sorted(glob.glob(src + 'shots/special/canon-verdicts__*.png'))
if cv:
    devs = []
    for p in cv:
        d = os.path.basename(p).split('__')[1]
        if d not in devs: devs.append(d)
    for k in range(0, len(devs), 4):
        rows = [(f'{d}  xs | d | xxxl', [load(src + f'shots/special/canon-verdicts__{d}__{t}.png') for t in ['xs', 'd', 'xxxl']]) for d in devs[k:k + 4]]
        put(sheet(rows, 3, 196), f'sheets/canon-verdicts__{k // 4 + 1}.jpg', f'sheet-canon-verdicts__{" ".join(devs[k:k + 4])}')
# 2c. every other picture as it is (scaled)
for p in sorted(glob.glob(src + 'evidence/*.png') + glob.glob(src + 'shots/*/*.png')):
    sub = p[len(src):].split('/')[-2]
    if sub in ('top', 'end'): continue
    if sub == 'special' and os.path.basename(p).startswith('canon-verdicts__'): continue
    b = os.path.basename(p)[:-4]
    parts = b.split('__')
    size = next((x for x in parts if x in ('xs', 'd', 'xxxl')), '-')
    im = load(p)
    if im: put(im, f'{sub}/{b}.jpg', b, size)
with open(sd + 'index.tsv', 'a') as f:
    for row in index: f.write('\t'.join(row) + '\n')
tot = sum(os.path.getsize(os.path.join(a, x)) for a, _, fs in os.walk(sd) for x in fs)
print(f'S6W publish {n} pictures, {round(tot / 1e6, 1)} MB, cap {cap}')
