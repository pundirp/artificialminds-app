// F9: many starting places on one page; each: scroll like a person, turn, measure the kept block's position.
import * as L from './lib.mjs';
import { PAGES, DEVICES } from './config.mjs';
import fs from 'node:fs';
const dv = (id) => DEVICES.find(x => x.id === id);
const pid = process.env.PAGE || '2a';
const CASES = (process.env.CASES || 'p390>l844,i1024>i1366').split(',').map(s => s.split('>'));
const N = +(process.env.N || 16);
const b = await L.browser();
const res = [];
for (const [a, z] of CASES) {
  const d0 = dv(a), d1 = dv(z);
  const ctx = await L.context(b, { w: d0.w, h: d0.h, kind: d0.kind }, null);
  const page = await L.open(ctx, PAGES.find(p => p.id === pid).url, 'reader', { text: 1, textMax: 1.35, insets: { top: d0.top, bottom: d0.bottom, side: 0 } }, null, { settle: 400 });
  for (let i = 1; i <= N; i++) {
    await page.setViewportSize({ width: d0.w, height: d0.h }); await page.waitForTimeout(150);
    await page.evaluate((i) => window.__amReceive({ v: 1, type: 'insets', top: i.top, bottom: i.bottom, side: 0 }), d0);
    await page.waitForTimeout(+(process.env.WAIT || 1800));
    const H = await page.evaluate(() => document.documentElement.scrollHeight);
    const y = Math.round(H * i / (N + 2));
    for (let k = 1; k <= 10; k++) { await page.evaluate((y) => { dispatchEvent(new WheelEvent('wheel', { deltaY: 20 })); scrollTo({ top: y, behavior: 'instant' }); }, y - 200 + k * 20); await page.waitForTimeout(16); }
    await page.waitForTimeout(500);
    const before = await page.evaluate((line) => { const e = document.elementFromPoint(innerWidth / 2, line + 4); const el = e && e.closest('p,li,h1,h2,h3,h4,figure,figcaption,blockquote,td,dd,div'); window.__probe = el; return { sy: Math.round(scrollY), t: el ? el.textContent.replace(/\s+/g, ' ').trim().slice(0, 40) : null, top: el ? Math.round(el.getBoundingClientRect().top) : null }; }, d0.top + 16);
    await page.setViewportSize({ width: d1.w, height: d1.h }); await page.waitForTimeout(120);
    await page.evaluate((i) => window.__amReceive({ v: 1, type: 'insets', top: i.top, bottom: i.bottom, side: 0 }), d1);
    await page.waitForTimeout(+(process.env.WAIT || 1800));
    const after = await page.evaluate(({ top, bottom }) => { const el = window.__probe; if (!el) return null; const r = el.getBoundingClientRect(); return { sy: Math.round(scrollY), top: Math.round(r.top), bottom: Math.round(r.bottom), inView: r.bottom > top && r.top < innerHeight - bottom }; }, d1);
    res.push({ case: a + '>' + z, i, before, after });
    console.log(a + '>' + z, i, before.sy, JSON.stringify(before.t), '->', after && after.sy, after && after.top, after && after.inView ? 'in' : 'OUT');
  }
  await ctx.close();
}
fs.writeFileSync(L.D + `data-rot2-${pid}.json`, JSON.stringify(res, null, 1));
await b.close();
