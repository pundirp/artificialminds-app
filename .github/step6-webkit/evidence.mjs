// node evidence.mjs '<json list of {name,page,dev,text,sel?,y?,h?,full?,web?}>' : cropped pictures of the reader at a state.
import * as L from './lib.mjs';
import { PAGES, DEVICES, TEXT } from './config.mjs';
import fs from 'node:fs';
const list = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
fs.mkdirSync(L.D + 'evidence', { recursive: true });
const b = await L.browser();
for (const e of list) {
  const p = PAGES.find(x => x.id === e.page), d = DEVICES.find(x => x.id === e.dev);
  const exp = p.kind === 'experiment';
  const log = { blocked: [], missing: [], console: [], errors: [], failed: [] };
  const ctx = await L.context(b, { w: e.w || d.w, h: exp ? d.h - d.top - (d.bottom > 16 ? d.bottom - 16 : 0) : d.h, kind: d.kind, reduce: e.reduce }, log);
  const f = (TEXT.find(t => t.id === (e.text || 'd')) || { f: 1 }).f;
  const page = await L.open(ctx, p.url, e.web ? 'web' : (exp ? 'experiment' : 'reader'), { text: f, textMax: 1.35, insets: { top: d.top, bottom: d.bottom, side: 0 } }, log, { settle: 700, factor: f });
  if (!e.web && !exp) await page.evaluate((f) => window.__amReceive({ v: 1, type: 'text', factor: f }), f);
  // the plain page (no reader layer) at a larger text: only its root font size grows, as the reader's setRoot does, so
  // what breaks here is the page's own (the reader's fitWide and its rules are absent)
  if (e.web && f !== 1) await page.evaluate((f) => { const r = document.documentElement; r.style.fontSize = ''; r.style.fontSize = (parseFloat(getComputedStyle(r).fontSize) * f) + 'px'; }, f);
  await page.waitForTimeout(300);
  let y = e.y ?? 0;
  if (e.sel) y = await page.evaluate((s) => { const el = document.querySelector(s); if (!el) return 0; el.scrollIntoView({ block: 'start', behavior: 'instant' }); return scrollY + el.getBoundingClientRect().top; }, e.sel);
  if (e.pre) await page.evaluate(e.pre);
  await page.evaluate(([y, off]) => scrollTo({ top: Math.max(0, y - off), behavior: 'instant' }), [y, e.off ?? (d.top + 40)]);
  if (e.sx) await page.evaluate(([s, x]) => { const el = document.querySelector(s); if (el) el.scrollLeft = x; }, e.sx);
  await page.waitForTimeout(400);
  // Step 6: an optional measure (a function body run in the page; its result is logged beside the picture)
  let meas = null;
  if (e.measure) meas = await page.evaluate(e.measure).catch(err => 'measure error ' + String(err.message).slice(0, 80));
  if (!e.web && !exp && !e.full) await L.band(page, d.top);
  const path = `${L.D}evidence/${e.name}${e.web ? '__web' : ''}.png`;
  if (e.full) await page.screenshot({ scale: 'css', path, fullPage: true });
  else await page.screenshot({ scale: 'css', path, clip: e.clip || undefined });
  console.log('S6W evidence', e.name + (e.web ? '__web' : ''), 'y', Math.round(y), log.errors.length ? log.errors : '', meas ? 'measure ' + JSON.stringify(meas).slice(0, 1500) : '');
  await ctx.close();
}
await b.close();
