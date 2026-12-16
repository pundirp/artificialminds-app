// Step 6 fixer (D2-08): a turn in the middle of a page, at many places, from the tester's rotate.mjs (step 6).
// Changes from rotate.mjs: (1) the block at the reading line is marked (data-s6) and that very element is looked for
// after each turn, so two blocks with the same words cannot be mixed up; (2) after the size change the script waits
// for the page's own resize event (up to 8 s; WebKit sends it from a rendering update, which a loaded runner can hold
// back for seconds) before it sends the insets and waits the usual 1.5 s; the delay is logged; (3) the scroll events
// and animation frames the page saw before the turn are logged (a cold start sends none: D2-08's cause).
// Env: ONLY (pages), FRACS (places, fractions of the page's height), CASESONLY, SUFFIX. Verdict per case: HELD when
// the marked block is in view (between the bar and the bottom inset) after every step, else LOST.
import * as L from './lib.mjs';
import { PAGES, DEVICES } from './config.mjs';
import fs from 'node:fs';
const D = L.D;
fs.mkdirSync(D + 'shots/turns', { recursive: true });
const dv = (id) => DEVICES.find(x => x.id === id);
const CASES = [
  ['phone-turn', ['p390', 'l844', 'p390']],
  ['ipad-turn', ['i1024', 'i1366', 'i1024']],
  ['column', ['c1024', 'i1024', 'c1024']],
].filter(c => !process.env.CASESONLY || process.env.CASESONLY.split(',').includes(c[0]));
const FRACS = (process.env.FRACS || '0.42').split(',').map(Number);
const probe = `window.__sc = 0; window.__raf = 0; window.__rz = []; addEventListener('scroll', function () { window.__sc++; }, { passive: true }); addEventListener('resize', function () { window.__rz.push(performance.now()); }); (function f() { window.__raf++; requestAnimationFrame(f); })();`;
const b = await L.browser();
const out = [];
const mark = (page, line) => page.evaluate((line) => {
  // the block at the reading line, as reader.js blockAt finds it (innermost block that spans the line, else the next)
  const root = document.querySelector('[data-piece] main, main') || (document.querySelectorAll('article').length === 1 ? document.querySelector('article') : document.body);
  const B = 'p, li, h1, h2, h3, h4, h5, h6, blockquote, figure, figcaption, pre, table, td, th, dt, dd';
  let best = null;
  for (const e of root.querySelectorAll(B)) { const r = e.getBoundingClientRect(); if (!r.height) continue; if (r.top <= line && r.bottom > line) { best = e; if (!e.querySelector(B)) break; } if (r.top > line) { best = best || e; break; } }
  for (const e of document.querySelectorAll('[data-s6]')) e.removeAttribute('data-s6');
  if (best) best.setAttribute('data-s6', '');
  return { sy: Math.round(scrollY), txt: best ? best.textContent.replace(/\s+/g, ' ').trim().slice(0, 50) : '', h: best ? Math.round(best.getBoundingClientRect().height) : 0 };
}, line);
const where = (page, top, bottom) => page.evaluate(({ top, bottom }) => {
  const e = document.querySelector('[data-s6]'); if (!e) return null;
  const r = e.getBoundingClientRect();
  return { sy: Math.round(scrollY), top: Math.round(r.top), bottom: Math.round(r.bottom), inView: r.bottom > top && r.top < innerHeight - bottom };
}, { top, bottom });
const lastPlace = (page) => page.evaluate(() => { const m = (window.__am || []).filter(x => x.type === 'place').pop(); return m ? (m.quote || '').slice(0, 30) : null; });
for (const p of PAGES.filter(p => p.kind !== 'experiment' && (!process.env.ONLY || process.env.ONLY.split(',').includes(p.id)))) {
  for (const frac of FRACS) for (const [name, seq] of CASES) {
    const d0 = dv(seq[0]);
    const ctx = await L.context(b, { w: d0.w, h: d0.h, kind: d0.kind }, null);
    await ctx.addInitScript({ content: probe });
    const page = await L.open(ctx, p.url, 'reader', { text: 1, textMax: 1.35, insets: { top: d0.top, bottom: d0.bottom, side: 0 } }, null, { settle: 400 });
    const line = d0.top + 16;
    const H = await page.evaluate(() => document.documentElement.scrollHeight);
    const targetY = Math.round(H * frac);
    await page.evaluate((y) => scrollTo({ top: y - 200, behavior: 'instant' }), targetY);
    await page.waitForTimeout(200);
    // as rotate.mjs: a wheel event before each step, as a person's scroll would have
    for (let k = 1; k <= 10; k++) { await page.evaluate((y) => { dispatchEvent(new WheelEvent('wheel', { deltaY: 20 })); scrollTo({ top: y, behavior: 'instant' }); }, targetY - 200 + k * 20); await page.waitForTimeout(16); }
    await page.waitForTimeout(500);
    const start = await mark(page, line);
    start.events = await page.evaluate(() => ({ scroll: window.__sc, frames: window.__raf }));
    start.posted = await lastPlace(page);
    const steps = [];
    for (let i = 1; i < seq.length; i++) {
      const d = dv(seq[i]);
      const n0 = await page.evaluate(() => window.__rz.length);
      const t0 = Date.now();
      await page.setViewportSize({ width: d.w, height: d.h });
      let rzMs = -1;
      for (let k = 0; k < 160; k++) { if (await page.evaluate((n0) => window.__rz.length > n0, n0)) { rzMs = Date.now() - t0; break; } await page.waitForTimeout(50); }
      await page.waitForTimeout(Math.max(0, 120 - (Date.now() - t0)));
      // ReaderView measures the bar again after a turn and sends the new insets
      await page.evaluate((i) => window.__amReceive(Object.assign({ v: 1, type: 'insets', side: 0 }, i)), { top: d.top, bottom: d.bottom });
      await page.waitForTimeout(1500);
      const s = await where(page, d.top, d.bottom);
      s.rzMs = rzMs; s.posted = await lastPlace(page);
      steps.push(s);
    }
    const held = steps.every(s => s && s.inView);
    if (!held) { const d = dv(seq[seq.length - 1]); await L.band(page, d.top); await page.screenshot({ scale: 'css', path: `${D}shots/turns/${p.id}__${name}__${Math.round(frac * 100)}.png` }); await L.unband(page); }
    out.push({ page: p.id, frac, case: name, held, start, steps });
    console.log('S6F turn', p.id, frac, name, held ? 'HELD' : 'LOST', JSON.stringify(start.txt.slice(0, 30)), 'sy' + start.sy, 'ev' + JSON.stringify(start.events), 'posted:' + JSON.stringify(start.posted), steps.map(s => (s.inView ? 'in' : 'OUT') + '@' + s.top + ' sy' + s.sy + ' rz' + s.rzMs + 'ms').join(' -> '));
    await ctx.close();
  }
}
fs.writeFileSync(D + 'data-turns' + (process.env.SUFFIX || '') + '.json', JSON.stringify(out, null, 1));
await b.close();
