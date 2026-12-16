// Contents jumps (ReaderView: ContentsSheet / column -> SiteWebView.updateUIView sends goto {heading id, tint}).
// Every Contents entry of every essay (Starter/app.json chapters + appendix) at DEVS; where the heading lands against the bar.
import * as L from './lib.mjs';
import { PAGES, DEVICES } from './config.mjs';
import fs from 'node:fs';
const D = L.D;
const app = JSON.parse(fs.readFileSync(L.REPO_DIR + 'Starter/app.json', 'utf8'));
const devs = (process.env.DEVS || 'p390,l852,c820,c1024,c1366').split(',');
fs.mkdirSync(D + 'shots/jumps', { recursive: true });
let b = await L.browser();
const out = [];
for (const p of PAGES.filter(p => p.kind !== 'experiment' && (!process.env.ONLY || process.env.ONLY.split(',').includes(p.id)))) {
  const piece = app.pieces.find(x => x.url === p.url);
  const entries = piece ? [...(piece.chapters || []), ...(piece.appendix || [])] : [];
  for (const did of devs) try {
    const d = DEVICES.find(x => x.id === did);
    const ctx = await L.context(b, { w: d.w, h: d.h, kind: d.kind }, null);
    const page = await L.open(ctx, p.url, 'reader', { text: 1, textMax: 1.35, insets: { top: d.top, bottom: d.bottom, side: 0 } }, null, { settle: 400 });
    const ready = await page.evaluate(() => (window.__am.find(m => m.type === 'ready') || {}).headings || []);
    let n = 0;
    // jump in reverse order too (upward jumps are the case F09 was about)
    const order = [...entries, ...[...entries].reverse().slice(1)];
    for (const e of order) {
      const id = e.id || e.anchor || (e.url || '').split('#')[1];
      const before = await page.evaluate(() => window.__am.length);
      await page.evaluate((id) => window.__amReceive({ v: 1, type: 'goto', steps: [{ kind: 'heading', id }], tint: true }), id);
      await page.waitForTimeout(150);
      const tint = await page.evaluate(() => { const t = document.querySelector('[data-am-tint]'); return t ? t.tagName + ':' + t.textContent.trim().slice(0, 40) : null; });
      await page.waitForTimeout(700);
      const r = await page.evaluate(({ id, before }) => {
        const slug = (t) => (t || '').toLowerCase().replace(/[\u2018\u2019']/g, '').replace(/[^a-z0-9]+/g, '-').replace(/^-+|-+$/g, '');
        let el = document.getElementById(id), bySlug = false;
        if (!el) { const want = slug(id); for (const h of document.querySelectorAll('h1, h2, h3, h4')) { const s2 = slug(h.textContent); if (s2 && (s2 === want || s2.indexOf(want) === 0 || want.indexOf(s2) === 0) && h.getClientRects().length) { el = h; bySlug = true; break; } } }
        if (!el) return { missing: true };
        const rr = el.getBoundingClientRect();
        const bars = window.__am.slice(before).filter(m => m.type === 'bars').map(m => m.dir || (m.tap ? 'tap' : '?'));
        return { top: Math.round(rr.top), bottom: Math.round(rr.bottom), visible: rr.height > 0, sy: Math.round(scrollY), bars, bySlug, txt: el.textContent.trim().slice(0, 50) };
      }, { id, before });
      const rec = { page: p.id, dev: did, id, title: e.title || e.t || '', inReady: ready.some(h => h.id === id), tint, ...r, barTop: d.top };
      rec.verdict = r.missing ? 'MISSING' : !r.visible ? 'HIDDEN' : r.top < d.top ? 'UNDER-BAR' : r.top < d.top + 10 ? 'IN-FADE' : r.top > d.h - d.bottom - 20 ? 'BELOW' : 'ok';
      if (rec.verdict !== 'ok' && n++ < 3) { await L.band(page, d.top); await page.screenshot({ scale: 'css', path: `${D}shots/jumps/${p.id}__${did}__${id}.png` }); await L.unband(page); }
      out.push(rec);
    }
    console.log('S6W jumps', p.id, did, entries.length, out.filter(x => x.page === p.id && x.dev === did && x.verdict !== 'ok').map(x => x.verdict + ':' + x.id).slice(0, 6).join(' '));
    await ctx.close();
  } catch (e) { console.log('S6W', 'jumps fail', p.id, did, String(e.message).slice(0, 300)); out.push({ page: p.id, dev: did, fatal: String(e.message).slice(0, 200) }); try { await b.close(); } catch (e2) {} b = await L.browser(); }
}
fs.writeFileSync(D + 'data-jumps.json', JSON.stringify(out, null, 1));
await b.close();
