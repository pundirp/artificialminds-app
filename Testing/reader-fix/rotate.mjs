// A width change in the middle of a page (sitting-13 reader.js keeps the place by content on resize).
// Cases: phone portrait -> landscape -> portrait; iPad portrait -> landscape; iPad Contents column closed/opened (c1024 <-> i1024).
// sitting-14: the insets follow the new bar after a turn (ReaderView re-measures for 1 s).
import * as L from './lib.mjs';
import { PAGES, DEVICES } from './config.mjs';
import fs from 'node:fs';
const D = L.D;
fs.mkdirSync(D + 'shots/rotate', { recursive: true });
const dv = (id) => DEVICES.find(x => x.id === id);
const CASES = [
  ['phone-turn', ['p390', 'l844', 'p390']],
  ['phone-land-first', ['l844', 'p390']],
  ['ipad-turn', ['i1024', 'i1366', 'i1024']],
  ['column', ['c1024', 'i1024', 'c1024']],
  ['fold', ['foldP', 'foldL', 'foldP']],
];
const b = await L.browser();
const out = [];
const at = (page, line) => page.evaluate((line) => {
  // the block at the reading line, found as reader.js blockAt finds it (innermost block that spans the line, else the next)
  const root = document.querySelector('[data-piece] main, main') || (document.querySelectorAll('article').length === 1 ? document.querySelector('article') : document.body);
  const list = root.querySelectorAll('p, li, h1, h2, h3, h4, h5, h6, blockquote, figure, figcaption, pre, table, td, th, dt, dd');
  let best = null;
  for (const e of list) { const r = e.getBoundingClientRect(); if (!r.height) continue; if (r.top <= line && r.bottom > line) { best = e; if (!e.querySelector('p, li, h1, h2, h3, h4, blockquote, figure, figcaption, pre, table, td, th, dt, dd')) break; } if (r.top > line) { best = best || e; break; } }
  const r = best ? best.getBoundingClientRect() : null;
  return { sy: Math.round(scrollY), docH: document.documentElement.scrollHeight, tag: best ? best.tagName : null, txt: best ? best.textContent.replace(/\s+/g, ' ').trim().slice(0, 70) : '', btop: r ? Math.round(r.top) : null };
}, line);
for (const p of PAGES.filter(p => p.kind !== 'experiment' && (!process.env.ONLY || process.env.ONLY.split(',').includes(p.id)))) {
  for (const [name, seq] of CASES) {
    const d0 = dv(seq[0]);
    const ctx = await L.context(b, { w: d0.w, h: d0.h, kind: d0.kind }, null);
    const page = await L.open(ctx, p.url, 'reader', { text: 1, textMax: 1.35, insets: { top: d0.top, bottom: d0.bottom, side: 0 } }, null, { settle: 400 });
    const line = d0.top + 16;  // readingLine stays at the loaded inset + 16
    // a reader in the middle: scroll like a person (wheel), so the scroll handler keeps the place

    const H = await page.evaluate(() => document.documentElement.scrollHeight);
    const targetY = Math.round(H * 0.42);
    await page.evaluate((y) => scrollTo({ top: y - 200, behavior: 'instant' }), targetY);
    await page.waitForTimeout(200);
    // Step 4: main's reader.js keeps the place only for the reader's own scrolling (touch, wheel, key), so each step is
    // preceded by a wheel event, as a person's scroll would be (a bare scrollTo is not a place the reader chose).
    for (let k = 1; k <= 10; k++) { await page.evaluate((y) => { dispatchEvent(new WheelEvent('wheel', { deltaY: 20 })); scrollTo({ top: y, behavior: 'instant' }); }, targetY - 200 + k * 20); await page.waitForTimeout(16); }
    await page.waitForTimeout(500);
    const steps = [await at(page, line)];
    for (let i = 1; i < seq.length; i++) {
      const d = dv(seq[i]);
      // step 4 fixer: when the page's resize event comes, counted from the size change (WebKit can send it late)
      const t0 = await page.evaluate(() => { window.__rz = []; if (!window.__rzOn) { window.__rzOn = 1; addEventListener('resize', () => window.__rz.push(performance.now())); } return performance.now(); });
      await page.setViewportSize({ width: d.w, height: d.h });
      // sitting-14: ReaderView measures the bar again for 1 s after a turn and sends the new insets
      await page.waitForTimeout(120);
      await page.evaluate((i) => window.__amReceive(Object.assign({ v: 1, type: 'insets', side: 0 }, i)), { top: d.top, bottom: d.bottom });
      await page.waitForTimeout(1500);
      const s = await at(page, d.top + 16);
      s.resizeAfterMs = await page.evaluate((t0) => window.__rz.length ? Math.round(window.__rz[0] - t0) : -1, t0);
      // is the first block still in view below the real bar of the new size?
      s.firstStillInView = await page.evaluate(({ txt, top, bottom }) => {
        const all = document.querySelectorAll('p, li, h1, h2, h3, h4, blockquote, figure, figcaption, td, dd, pre, table');
        for (const e of all) if (e.textContent.replace(/\s+/g, ' ').trim().slice(0, 70) === txt) { const r = e.getBoundingClientRect(); return { top: Math.round(r.top), bottom: Math.round(r.bottom), inView: r.bottom > top && r.top < innerHeight - bottom }; }
        return null;
      }, { txt: steps[0].txt, top: d.top, bottom: d.bottom });
      steps.push(s);
      if (i === seq.length - 1 || name === 'phone-land-first') { await L.band(page, d.top); await page.screenshot({ path: `${D}shots/rotate/${p.id}__${name}__${i}.png` }); await L.unband(page); }
    }
    // landscape first, then portrait: the top of the page against the portrait bar
    let topCheck = null;
    if (name === 'phone-land-first') {
      await page.evaluate(() => scrollTo({ top: 0, behavior: 'instant' })); await page.waitForTimeout(300);
      const d = dv(seq[seq.length - 1]);
      topCheck = await page.evaluate((top) => { const h = [...document.querySelectorAll('h1')].find(e => e.getBoundingClientRect().height > 0); const r = h ? h.getBoundingClientRect() : null; return { h1Top: r ? Math.round(r.top) : null, h1Bottom: r ? Math.round(r.bottom) : null, txt: h ? h.textContent.trim().slice(0, 40) : '', barTop: top }; }, d.top);
      await L.band(page, d.top); await page.screenshot({ path: `${D}shots/rotate/${p.id}__${name}__top.png` }); await L.unband(page);
    }
    const same = steps.every(s => s.txt === steps[0].txt);
    out.push({ page: p.id, case: name, seq, same, steps, topCheck });
    console.log(p.id, name, same ? 'same' : 'MOVED', steps.map(s => s.txt.slice(0, 25) + (s.firstStillInView ? (s.firstStillInView.inView ? '[in]' : '[OUT]') : '') + (s.resizeAfterMs !== undefined ? '{rz ' + s.resizeAfterMs + 'ms}' : '')).join(' -> '), topCheck ? JSON.stringify(topCheck) : '');
    await ctx.close();
  }
}
fs.writeFileSync(D + 'data-rotate.json', JSON.stringify(out, null, 1));
await b.close();
