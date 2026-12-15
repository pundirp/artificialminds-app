// The app offline: only the bundled Pages/ files load; everything else fails (as SchemeHandler without network).
import * as L from './lib.mjs';
import { PAGES, DEVICES } from './config.mjs';
const b = await L.browser();
const d = DEVICES.find(x => x.id === 'p390');
for (const [pg, sel, name] of [['9', '#n5', 'O_9_figure_offline'], ['7', null, 'O_7_top_offline'], ['10', null, 'O_10_top_offline'], ['about', '.globe, img[src*=globe], figure', 'O_about_offline'], ['stitched-movie', 'img[src*=room], .room, canvas', 'O_c09_offline']]) {
  const p = PAGES.find(x => x.id === pg), exp = p.kind === 'experiment';
  const ctx = await L.context(b, { w: d.w, h: exp ? d.h - d.top - 34 : d.h, kind: d.kind }, null);
  await ctx.route('**/*', (route, req) => { const u = new URL(req.url()); return route.fallback(); });
  const log = { notBundled: [], blocked: [], missing: [] };
  // second route on top: abort anything not in the bundle
  await ctx.unrouteAll(); 
  const L2 = await import('./lib.mjs');
  await ctx.close();
  const c2 = await L2.context(b, { w: d.w, h: exp ? d.h - d.top - 34 : d.h, kind: d.kind, offline: true }, log);
  const page = await L2.open(c2, p.url, exp ? 'experiment' : 'reader', { text: 1, textMax: 1.35, insets: { top: d.top, bottom: d.bottom, side: 0 } }, null, { settle: 800 });
  if (sel) await page.evaluate((s) => { const e = document.querySelector(s); if (e) scrollTo({ top: e.getBoundingClientRect().top + scrollY - 150, behavior: 'instant' }); }, sel);
  await page.waitForTimeout(600);
  await page.screenshot({ path: `/home/claude/blind/d4/evidence/${name}.png` });
  console.log(name, log.notBundled.length);
  await c2.close();
}
await b.close();
