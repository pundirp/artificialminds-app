// Step 6 fixer (D2-13): the end of every reader page. Lists each footer (what it still shows, its rule) and every
// rule drawn in the page's last 400 px (borders and hr), before and after a change. DEV=p390.
import * as L from './lib.mjs';
import { PAGES, DEVICES } from './config.mjs';
import fs from 'node:fs';
const D = L.D; fs.mkdirSync(D + 'shots/end', { recursive: true });
const d = DEVICES.find(x => x.id === (process.env.DEV || 'p390'));
const b = await L.browser();
const out = [];
for (const p of PAGES.filter(p => !process.env.ONLY || process.env.ONLY.split(',').includes(p.id))) {
  const ctx = await L.context(b, { w: d.w, h: d.h, kind: d.kind }, null);
  const page = await L.open(ctx, p.url, p.kind === 'experiment' ? 'experiment' : 'reader', { text: 1, textMax: 1.35, insets: { top: d.top, bottom: d.bottom, side: 0 } }, null, { settle: 600 });
  await page.evaluate(() => scrollTo({ top: document.documentElement.scrollHeight, behavior: 'instant' }));
  await page.waitForTimeout(300);
  const r = await page.evaluate((ALL) => {
    const desc = (e) => e.tagName.toLowerCase() + (e.id ? '#' + e.id : '') + (typeof e.className === 'string' && e.className ? '.' + e.className.trim().split(/\s+/)[0] : '');
    const H = document.documentElement.scrollHeight;
    const rules = [];
    for (const e of document.body.querySelectorAll('*')) {
      if (!e.getClientRects().length) continue;
      const cs = getComputedStyle(e); if (cs.visibility === 'hidden') continue;
      const rc = e.getBoundingClientRect(); const top = rc.top + scrollY, bot = rc.bottom + scrollY;
      if (!ALL && bot < H - 400) continue;
      const sides = ['Top', 'Bottom'].filter(s => parseFloat(cs['border' + s + 'Width']) > 0 && cs['border' + s + 'Style'] !== 'none' && cs['border' + s + 'Color'] !== 'rgba(0, 0, 0, 0)');
      if (sides.length || e.tagName === 'HR') rules.push({ el: desc(e), sides: e.tagName === 'HR' ? ['hr'] : sides, y: Math.round(sides[0] === 'Bottom' ? bot : top), w: Math.round(rc.width) });
    }
    const feet = [...document.querySelectorAll('footer')].map(f => ({ el: desc(f), box: f.getClientRects().length > 0, text: (f.innerText || '').trim().slice(0, 60), pics: [...f.querySelectorAll('img, svg, video, canvas')].filter(x => x.getClientRects().length).length }));
    const lastText = (() => { let y = 0, t = ''; const w = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT); let n; while ((n = w.nextNode())) { if (!n.textContent.trim()) continue; const g = document.createRange(); g.selectNodeContents(n); const rc = g.getBoundingClientRect(); if (rc.height && rc.bottom + scrollY > y && getComputedStyle(n.parentElement).visibility !== 'hidden') { y = rc.bottom + scrollY; t = n.textContent.trim().slice(0, 40); } } return { y: Math.round(y), t }; })();
    return { H, rules, feet, lastText };
  }, !!process.env.ALL);
  const lone = r.rules.filter(x => x.y > r.lastText.y + 1);
  out.push(Object.assign({ page: p.id }, r, { rulesBelowLastText: lone }));
  console.log('S6F end', p.id, 'lastText', r.lastText.y, JSON.stringify(r.lastText.t), 'rules below it:', JSON.stringify(lone), 'footers:', JSON.stringify(r.feet));
  await page.screenshot({ scale: 'css', path: `${D}shots/end/${p.id}_end_${d.id}.png` });
  await ctx.close();
}
fs.writeFileSync(D + 'data-end' + (process.env.ALL ? '-all' : '') + '.json', JSON.stringify(out, null, 1));
await b.close();
