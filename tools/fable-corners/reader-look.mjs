// The reader's own view of each article in WebKit on Linux: folds, their contents, the page's height, and stretches
// with nothing drawn that are taller than one screen. Uses the harness in Testing/reader-fix (reader.js, reader.css).
// Usage, from the repository root: SITE=<site clone> REPO=. OUT=<folder> node tools/fable-corners/reader-look.mjs OUT.json
import fs from 'node:fs';
import { browser, context, open } from '../../Testing/reader-fix/lib.mjs';
const index = JSON.parse(fs.readFileSync('Starter/app.json', 'utf8'));
const devices = [{ id: 'se', kind: 'phone', w: 375, h: 667, top: 68, bottom: 16 }, { id: 'ipad', kind: 'ipad', w: 725, h: 1376, top: 80, bottom: 36 }];
const out = {}, b = await browser();
for (const d of devices.filter(d => !process.env.ONLY || d.id === process.env.ONLY)) for (const p of index.pieces.filter(p => p.kind === 'essay')) {
  const log = { blocked: [], missing: [], console: [], errors: [], failed: [] };
  const c = await context(b, d, log);
  const page = await open(c, p.url, 'reader', { text: 1, textMax: 1.35, insets: { top: d.top, bottom: d.bottom, side: 0 }, reduceMotion: false, assistive: false, platform: 'ios' }, log);
  await page.evaluate(m => window.__amReceive(m), { v: 1, type: 'ending', links: [{ url: '/x', title: 'One', art: '' }], chapters: p.chapters.map(c => c.id), sections: (p.appendix || []).map(a => ({ id: a.id, title: a.title })) });
  await page.waitForTimeout(500);
  const r = await page.evaluate(async () => {
    const H = () => document.documentElement.scrollHeight;
    for (let y = 0; y < H(); y += innerHeight) { scrollTo(0, y); await new Promise(f => setTimeout(f, 30)); }
    scrollTo(0, 0); await new Promise(f => setTimeout(f, 200));
    const folds = [...document.querySelectorAll('details')].filter(x => x.getClientRects().length && !x.closest('#am-ending')).map(x => {
      const s = x.querySelector('summary'), h0 = x.getBoundingClientRect().height, was = x.open; x.open = !was; const h1 = x.getBoundingClientRect().height; x.open = was;
      return { cls: x.className, open: was, words: (s ? s.textContent : '').replace(/\s+/g, ' ').trim().slice(0, 120), y: Math.round(s.getBoundingClientRect().top + scrollY), h: Math.round(h0), other: Math.round(h1) };
    });
    // Where anything is drawn: words, pictures, boxes with a border or a colour.
    const marks = [], w = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
    for (let n; (n = w.nextNode());) { if (!n.data.trim()) continue; const e = n.parentElement; if (!e || getComputedStyle(e).visibility !== 'visible' || +getComputedStyle(e).opacity < .05) continue; const g = document.createRange(); g.selectNodeContents(n); for (const q of g.getClientRects()) if (q.height > 1) marks.push([q.top, q.bottom]); }
    for (const e of document.querySelectorAll('img, svg, canvas, hr, video')) { if (e.ownerSVGElement) continue; const q = e.getBoundingClientRect(); if (q.height > 1 && getComputedStyle(e).visibility === 'visible') marks.push([q.top, q.bottom]); }
    marks.sort((a, b) => a[0] - b[0]);
    let end = 0; const gaps = [];
    for (const [a, z] of marks) { if (a - end > innerHeight * .6) gaps.push([Math.round(end), Math.round(a)]); end = Math.max(end, z); }
    if (H() - end > innerHeight * .6) gaps.push([Math.round(end), H()]);
    const e = document.getElementById('am-ending');
    return { height: H(), ending: e ? Math.round(e.getBoundingClientRect().top + scrollY) : null, folds, gaps };
  });
  out[d.id + ' ' + p.id] = r;
  console.log(d.id, p.id, 'height', r.height, 'ending at', r.ending, 'gaps', JSON.stringify(r.gaps), 'errors', JSON.stringify(log.errors));
  for (const f of r.folds) console.log('     ', f.cls || 'details', f.open ? 'OPEN' : 'closed', f.h + '->' + f.other, 'at', f.y, '|', f.words);
  await c.close();
}
await b.close();
fs.writeFileSync(process.argv[2], JSON.stringify(out, null, 1));
