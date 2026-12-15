"""Gathers a run's results into a small folder of the branch (the runner's artifacts cannot be fetched from the tester's
workspace): the analysis, compact data, the logs, and the pictures at a small size.
python3 publish.py <all results folder> <target folder>"""
import sys, os, json, glob, shutil, subprocess
from PIL import Image, ImageDraw
src, dst = sys.argv[1].rstrip('/') + '/', sys.argv[2].rstrip('/') + '/'
here = os.path.dirname(os.path.abspath(__file__))
shutil.rmtree(dst, ignore_errors=True)
os.makedirs(dst + 'data', exist_ok=True); os.makedirs(dst + 'logs', exist_ok=True)

# 1. the analysis of the sweep
env = dict(os.environ, OUT=src, N='60')
r = subprocess.run([sys.executable, os.path.join(here, 'analyze.py')], env=env, capture_output=True, text=True)
open(dst + 'summary.txt', 'w').write(r.stdout + ('\nSTDERR\n' + r.stderr[-3000:] if r.returncode else ''))
if os.path.exists(src + 'data-summary.json'): shutil.copy(src + 'data-summary.json', dst + 'data/')

# 2. compact data: every data-*.json, and a digest of the sweep's per-page files (no page text)
for f in glob.glob(src + 'data-*.json'):
    if not f.endswith('data-summary.json'): shutil.copy(f, dst + 'data/')
keep = ['vw', 'docSW', 'docH', 'panX', 'offN', 'off', 'clippedN', 'clipped', 'scrollers', 'top', 'belongs', 'firstContentY', 'end', 'fontsBad', 'brokenImg', 'chrome', 'homeLinks', 'tapsSmallN', 'stickyUnderBar', 'overlapsN', 'fontUse']
dig = {}
for f in sorted(glob.glob(src + 'data/*.json')):
    d = json.load(open(f))
    k = d['page'] + '__' + d['dev']
    st = {t: {kk: (s.get(kk)[:8] if isinstance(s.get(kk), list) else s.get(kk)) for kk in keep} for t, s in d['states'].items()}
    for t, s in d['states'].items():
        st[t]['overlaps'] = (s.get('overlaps') or [])[:5]
    lg = d.get('log', {})
    dig[k] = {'states': st, 'notBundled': sorted(set(lg.get('notBundled', []))), 'errors': lg.get('errors', [])[:5], 'console': lg.get('console', [])[:5], 'failed': lg.get('failed', [])[:5], 'missing': lg.get('missing', [])[:5],
              'web': ({kk: d['web'].get(kk) for kk in ['vw', 'docSW', 'firstContentY', 'top']} if d.get('web') else None)}
json.dump(dig, open(dst + 'data/sweep-digest.json', 'w'), separators=(',', ':'))
for f in glob.glob(src + '*.log') + glob.glob(src + 'fatal.log'):
    shutil.copy(f, dst + 'logs/')

# 3. pictures: special, offline, search, verify, jumps, rotate at most 640 wide
def small(p, out, W=560, q=65):
    im = Image.open(p).convert('RGB')
    if im.width > W: im = im.resize((W, round(im.height * W / im.width)), Image.LANCZOS)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    im.save(out, quality=q)
n = 0
for sub in ['special', 'offline', 'search', 'verify', 'jumps', 'rotate']:
    for p in glob.glob(src + 'shots/' + sub + '/*.jpg') + glob.glob(src + 'shots/' + sub + '/*.png'):
        small(p, dst + 'shots/' + sub + '/' + os.path.basename(p).rsplit('.', 1)[0] + '.jpg'); n += 1
for p in glob.glob(src + 'evidence/*.*'):
    small(p, dst + 'evidence/' + os.path.basename(p).rsplit('.', 1)[0] + '.jpg', W=900, q=80); n += 1

# 4. contact sheets of the page tops and ends: per device, rows of pages, columns website | app | app largest text
def sheet(kind, dev, W=200):
    pages = ['2a', '2b', '3', '4', '5', '6a', '6b', '7', '8', '9', '10', 'about', 'privacy', 'mirror-search', 'human-or-machine', 'grammar-trap', 'stitched-movie', 'where-the-light-begins']
    rows = []
    for pg in pages:
        cells = []
        for k in ['d__web', 'd__app', 'xxxl__app']:
            f = src + f'shots/{kind}/{pg}__{dev}__{k}.jpg'
            if os.path.exists(f):
                im = Image.open(f).convert('RGB'); cells.append((k, im.resize((W, round(im.height * W / im.width)), Image.LANCZOS)))
        if cells: rows.append((pg, cells))
    if not rows: return
    H = max(im.height for _, c in rows for _, im in c)
    sh = Image.new('RGB', (70 + 3 * (W + 6), len(rows) * (H + 6)), (200, 0, 0))
    dr = ImageDraw.Draw(sh)
    for i, (pg, cells) in enumerate(rows):
        dr.text((4, i * (H + 6) + 4), pg, fill='white')
        for k, im in cells:
            j = ['d__web', 'd__app', 'xxxl__app'].index(k)
            sh.paste(im, (70 + j * (W + 6), i * (H + 6)))
    os.makedirs(dst + 'sheets', exist_ok=True)
    sh.save(dst + f'sheets/{kind}__{dev}.jpg', quality=58)
for dev in ['p320', 'p390', 'p430', 'duoC', 'foldP', 'i820', 'c820', 'i1024', 'c1024']:
    for kind in ['top', 'end']: sheet(kind, dev)
tot = sum(os.path.getsize(os.path.join(a, f)) for a, _, fs in os.walk(dst) for f in fs)
print('published', n, 'pictures;', round(tot / 1e6, 1), 'MB in', dst)
