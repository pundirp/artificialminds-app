// Page 5's full-size clip dialog (a site pop-up like page 7's): where its Close sits against the app's bar.
import * as L from './lib.mjs';
import { PAGES, DEVICES } from './config.mjs';
import fs0 from 'node:fs';
fs0.mkdirSync(L.D + 'shots/special', { recursive: true });
const b = await L.browser();
const out = [];
for (const did of ['p320', 'p390', 'p430', 'l852', 'c820', 'c1024', 'i1366']) {
  const d = DEVICES.find(x => x.id === did);
  const ctx = await L.context(b, { w: d.w, h: d.h, kind: d.kind }, null);
  const page = await L.open(ctx, PAGES.find(p => p.id === '5').url, 'reader', { text: 1, textMax: 1.35, insets: { top: d.top, bottom: d.bottom, side: 0 } }, null, { settle: 500 });
  await page.evaluate(() => { const a = document.querySelector('a[href="#clip-box"]'); a.scrollIntoView({ block: 'center', behavior: 'instant' }); a.click(); });
  await page.waitForTimeout(1200);
  const r = await page.evaluate((top) => { const c = document.querySelector('.clip-close'), box = document.getElementById('clip-box'); const q = c.getBoundingClientRect(); const bs = getComputedStyle(box); const hit = document.elementFromPoint(q.left + q.width / 2, q.top + q.height / 2); return { open: !box.hidden && bs.display !== 'none', boxPos: bs.position, boxTop: Math.round(box.getBoundingClientRect().top), close: { x: Math.round(q.left), y: Math.round(q.top), w: Math.round(q.width), h: Math.round(q.height) }, clear: q.top >= top, hit: hit === c }; }, d.top);
  await L.band(page, d.top);
  await page.screenshot({ scale: 'css', path: `${L.D}shots/special/clipbox__${did}.png` });
  // Escape: the page closes its view itself; does it also tell the app to go back?
  const n0 = await page.evaluate(() => window.__am.length);
  await page.keyboard.press('Escape'); await page.waitForTimeout(500);
  r.escClosed = await page.evaluate(() => { const box = document.getElementById('clip-box'); return box.hidden || getComputedStyle(box).display === 'none'; });
  r.escMsgs = await page.evaluate((n0) => window.__am.slice(n0).map(m => m.type + (m.key ? ':' + m.key : '')), n0);
  console.log('S6W clipbox', did, d.top, JSON.stringify(r));
  out.push({ dev: did, top: d.top, ...r });
  await ctx.close();
}
(await import('node:fs')).writeFileSync(L.D + 'data-clipbox.json', JSON.stringify(out, null, 1));
await b.close();
