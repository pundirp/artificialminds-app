// Which text does not follow the reader's text size? font-size of every visible text element at factor 1 and 1.35.
import * as L from './lib.mjs';
import { PAGES, DEVICES } from './config.mjs';
import fs from 'node:fs';
const b = await L.browser();
const d = DEVICES.find(x => x.id === 'p390');
const out = {};
for (const p of PAGES.filter(p => p.kind !== 'experiment')) {
  const log = { blocked: [], missing: [], console: [], errors: [], failed: [] };
  const ctx = await L.context(b, { w: d.w, h: d.h, kind: d.kind }, log);
  const page = await L.open(ctx, p.url, 'reader', { text: 1, textMax: 1.35, insets: { top: d.top, bottom: d.bottom, side: 0 } }, log, { settle: 300 });
  const sizes = async () => page.evaluate(() => {
    const m = [];
    const w = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
    let n, i = 0;
    while ((n = w.nextNode())) {
      if (!n.textContent.trim()) continue;
      const e = n.parentElement; if (!e) continue;
      const r = e.getBoundingClientRect(); if (r.width < 1 || r.height < 1) continue;
      if (e.closest('svg')) { m.push([i++, 'svg', e.closest('svg').getBoundingClientRect().width, e.textContent.trim().slice(0, 30)]); continue; }
      const s = getComputedStyle(e); if (s.visibility === 'hidden') continue;
      const sel = e.tagName.toLowerCase() + (e.className && typeof e.className === 'string' ? '.' + e.className.trim().split(/\s+/)[0] : '') + ' in ' + (e.parentElement ? e.parentElement.tagName.toLowerCase() + (typeof e.parentElement.className === 'string' && e.parentElement.className ? '.' + e.parentElement.className.trim().split(/\s+/)[0] : '') : '');
      m.push([i++, sel, parseFloat(s.fontSize), e.textContent.trim().slice(0, 30)]);
    }
    return m;
  });
  const a = await sizes();
  await page.evaluate(() => window.__amReceive({ v: 1, type: 'text', factor: 1.35 }));
  await page.waitForTimeout(200);
  const c = await sizes();
  const fixed = {};
  let total = 0, scaled = 0, svgN = 0;
  for (let i = 0; i < Math.min(a.length, c.length); i++) {
    if (a[i][1] === 'svg') { svgN++; continue; }
    total++;
    if (c[i][2] > a[i][2] * 1.2) scaled++;
    else { const k = a[i][1]; fixed[k] = fixed[k] || { n: 0, px: a[i][2], ex: a[i][3] }; fixed[k].n++; }
  }
  out[p.id] = { total, scaled, svgText: svgN, fixed };
  console.log('S6W textscale', p.id, total, scaled, svgN, Object.keys(fixed).length);
  await ctx.close();
}
fs.writeFileSync(L.D + 'data-textscale.json', JSON.stringify(out, null, 1));
await b.close();
