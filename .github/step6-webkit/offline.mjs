// The app offline: only the bundled Pages/ files load; everything else fails (as the scheme handler without network).
// Step 4: every page the reader opens, scrolled to its end so lazy pictures ask for their files; the Canon pop-up with
// its elders' portraits is checked offline in special.mjs.
import * as L from './lib.mjs';
import { PAGES, DEVICES } from './config.mjs';
import fs from 'node:fs';
fs.mkdirSync(L.D + 'evidence', { recursive: true });
fs.mkdirSync(L.D + 'shots/offline', { recursive: true });
const b = await L.browser();
const d = DEVICES.find(x => x.id === 'p390');
const SHOTS = { '9': '#n5', '7': null, '10': null, 'about': '.globe, img[src*=globe], figure', 'stitched-movie': 'img[src*=room], .room, canvas', '3': '#fig-loops' };
const out = [];
for (const p of PAGES) {
  const exp = p.kind === 'experiment';
  const log = { notBundled: [], blocked: [], missing: [], console: [], errors: [], failed: [] };
  const ctx = await L.context(b, { w: d.w, h: exp ? d.h - d.top - 34 : d.h, kind: d.kind, offline: true }, log);
  const page = await L.open(ctx, p.url, exp ? 'experiment' : 'reader', { text: 1, textMax: 1.35, insets: { top: d.top, bottom: d.bottom, side: 0 } }, log, { settle: 800 });
  // walk down the page so lazy pictures load (or fail)
  await page.evaluate(async () => { const H = document.documentElement.scrollHeight; for (let y = 0; y < H; y += Math.round(innerHeight * 0.8)) { scrollTo({ top: y, behavior: 'instant' }); await new Promise(r => setTimeout(r, 60)); } scrollTo({ top: 0, behavior: 'instant' }); });
  await page.waitForTimeout(800);
  const broken = await page.evaluate(() => Array.from(document.images).filter(i => i.complete && i.naturalWidth === 0 && (i.currentSrc || i.src) && i.getBoundingClientRect().width > 0).map(i => (i.currentSrc || i.src).replace(/^https:\/\/artificial-minds\.org/, '').slice(0, 100)));
  const rec = { page: p.id, notBundled: [...new Set(log.notBundled)], broken, errors: log.errors.slice(0, 5) };
  out.push(rec);
  if (p.id in SHOTS) {
    const sel = SHOTS[p.id];
    if (sel) await page.evaluate((s) => { const e = document.querySelector(s); if (e) scrollTo({ top: e.getBoundingClientRect().top + scrollY - 150, behavior: 'instant' }); }, sel);
    await page.waitForTimeout(600);
    await page.screenshot({ scale: 'css', path: `${L.D}shots/offline/O_${p.id}_offline.png` });
  }
  console.log('S6W offline', 'offline', p.id, 'not bundled', rec.notBundled.length, 'broken', broken.length, broken.slice(0, 3).join(' '));
  await ctx.close();
}
fs.writeFileSync(L.D + 'data-offline.json', JSON.stringify(out, null, 1));
await b.close();
