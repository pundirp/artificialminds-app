// Each article at the four text sizes Settings offers, in the reader's own layer in WebKit on Linux: words cut at the
// screen's side with no way to scroll to them, and words printed over other words. A fault already there at 100 percent
// is the site's own; the ones to look at are new at a larger size.
// Usage, from the repository root: SITE=<site clone> REPO=. OUT=<folder> node tools/fable-corners/reader-sizes.mjs OUT.json [article ids]
import fs from 'node:fs';
import { browser, context, open } from '../../Testing/reader-fix/lib.mjs';
const index = JSON.parse(fs.readFileSync('Starter/app.json', 'utf8')), ids = process.argv.slice(3);
const devices = [{ id: 'se', kind: 'phone', w: 375, h: 667, top: 68, bottom: 16 }, { id: 'pro', kind: 'phone', w: 402, h: 874, top: 110, bottom: 50 }, { id: 'ipad', kind: 'ipad', w: 725, h: 1376, top: 80, bottom: 36 }];
const out = {}, b = await browser();
for (const p of index.pieces.filter(p => p.kind === 'essay' && (!ids.length || ids.includes(p.id)))) for (const d of devices) {
  let base = new Set();
  for (const f of [1, 1.1, 1.2, 1.35]) {
    const c = await context(b, d, null);
    const page = await open(c, p.url, 'reader', { text: f, textMax: 1.35, insets: { top: d.top, bottom: d.bottom, side: 0 }, reduceMotion: true, assistive: false, platform: 'ios' }, null);
    await page.evaluate(m => window.__amReceive(m), { v: 1, type: 'ending', links: [], chapters: p.chapters.map(c => c.id), sections: (p.appendix || []).map(a => ({ id: a.id, title: a.title })) });
    await page.evaluate(async () => { document.querySelectorAll('details').forEach(x => x.open = true); for (let y = 0; y < document.documentElement.scrollHeight; y += innerHeight) { scrollTo(0, y); await new Promise(f => setTimeout(f, 15)); } scrollTo(0, 0); });
    await page.waitForTimeout(300);
    const r = await page.evaluate(() => {
      const W = document.documentElement.clientWidth, words = [], w = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT), cut = [], over = [];
      const seen = e => { for (let x = e; x && x !== document.body; x = x.parentElement) { const s = getComputedStyle(x); if (s.visibility !== 'visible' || +s.opacity < .1 || s.display === 'none') return false; if (s.clipPath !== 'none' || s.clip !== 'auto') return false; } return true; };
      const scrolls = e => { for (let x = e; x && x !== document.body; x = x.parentElement) { const s = getComputedStyle(x); if (/auto|scroll/.test(s.overflowX) && x.scrollWidth > x.clientWidth + 1) return true; } return false; };
      const fig = e => { const x = e.closest('figure[id], [id]'); return x ? x.id : ''; };
      for (let n; (n = w.nextNode());) {
        const t = n.data.trim(), e = n.parentElement;
        if (t.length < 2 || !e || e.closest('script, style, [hidden], #am-ending, .modal, [aria-hidden="true"]') || !seen(e)) continue;
        const g = document.createRange(); g.selectNodeContents(n);
        for (const q of g.getClientRects()) {
          if (q.width < 3 || q.height < 4) continue;
          if ((q.right > W + 2 || q.left < -2) && !scrolls(e)) cut.push([fig(e), t.slice(0, 40), Math.round(q.right - W)]);
          words.push({ e, t, l: q.left, r: q.right, a: q.top + scrollY, z: q.bottom + scrollY });
        }
      }
      words.sort((x, y) => x.a - y.a);
      for (let i = 0; i < words.length; i++) for (let j = i + 1; j < words.length && words[j].a < words[i].z; j++) {
        const x = words[i], y = words[j];
        if (x.e === y.e || x.e.contains(y.e) || y.e.contains(x.e)) continue;
        const ow = Math.min(x.r, y.r) - Math.max(x.l, y.l), oh = Math.min(x.z, y.z) - Math.max(x.a, y.a);
        if (ow > 4 && oh > .45 * Math.min(x.z - x.a, y.z - y.a)) over.push([fig(x.e), x.t.slice(0, 32), y.t.slice(0, 32)]);
      }
      return { cut, over };
    });
    const key = (k, x) => k + '|' + x[0] + '|' + x[1] + (k === 'over' ? '|' + x[2] : '');
    const all = [...r.cut.map(x => ['cut', x]), ...r.over.map(x => ['over', x])], uniq = new Map(all.map(([k, x]) => [key(k, x), x]));
    const fresh = [...uniq].filter(([k]) => !base.has(k));
    if (f === 1) base = new Set(uniq.keys());
    out[`${p.id} ${d.id} ${f}`] = fresh.map(([k, x]) => k + (x[2] > 0 ? '|' + x[2] : ''));
    console.log(p.id, d.id, f, f === 1 ? 'own' : 'new', fresh.length, fresh.slice(0, 6).map(([k]) => k).join(' ;; ').slice(0, 520));
    await c.close();
  }
}
await b.close();
fs.writeFileSync(process.argv[2], JSON.stringify(out, null, 1));
