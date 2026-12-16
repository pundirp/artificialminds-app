// Step 6 fixer (S6-webkit-03): 7's search line inside a card synopsis the page clamps to three lines. Where it lands,
// what is marked, and whether the line's own words are inside the clamped (hidden) part. DEV=p393 | c1024.
import * as L from './lib.mjs';
import { DEVICES } from './config.mjs';
import { frags, words } from './searchfrag.mjs';
import fs from 'node:fs';
const idx = JSON.parse(fs.readFileSync(L.REPO_DIR + 'Starter/search-index.json', 'utf8'));
const sp = idx.pieces.find(x => x.u === 'AI-future-canon/ai-future-canon.html');
const want = process.env.LINE || 'Mitchell doubts the hype and the doom in equal measure.';
const f = frags(sp).find(s => s.text === want);
const wd = words(f.frag);
const b = await L.browser();
for (const id of (process.env.DEVS || 'p393,c1024').split(',')) {
  const d = DEVICES.find(x => x.id === id);
  const ctx = await L.context(b, { w: d.w, h: d.h, kind: d.kind }, null);
  const page = await L.open(ctx, 'https://artificial-minds.org/' + sp.u, 'reader', { text: 1, textMax: 1.35, insets: { top: d.top, bottom: d.bottom, side: 0 } }, null, { settle: 600, findWords: wd.w, prefixCount: wd.pc, within: wd.within });
  await page.waitForTimeout(1000);
  const r = await page.evaluate(({ want, top, bottom }) => {
    const t = document.querySelector('[data-am-tint]');
    const desc = (e) => e ? e.tagName.toLowerCase() + (typeof e.className === 'string' && e.className ? '.' + e.className.trim().split(/\s+/).join('.') : '') : null;
    const rc = t && t.getBoundingClientRect();
    // the line's own words: a range over the text node(s) holding it
    let lineRect = null, clampEl = null;
    const w = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT); let n;
    while ((n = w.nextNode())) { const i = n.textContent.indexOf(want.slice(0, 30)); if (i >= 0) { const g = document.createRange(); g.setStart(n, i); g.setEnd(n, Math.min(n.textContent.length, i + want.length)); const rr = g.getBoundingClientRect(); if (rr.height) { lineRect = { top: Math.round(rr.top), bottom: Math.round(rr.bottom) }; for (let a = n.parentElement; a; a = a.parentElement) { const cs = getComputedStyle(a); if (cs.webkitLineClamp && cs.webkitLineClamp !== 'none' || cs.overflow === 'hidden') { const ar = a.getBoundingClientRect(); clampEl = { el: desc(a), clamp: cs.webkitLineClamp, top: Math.round(ar.top), bottom: Math.round(ar.bottom) }; break; } } break; } } }
    return { tint: desc(t), tintTop: rc && Math.round(rc.top), tintBottom: rc && Math.round(rc.bottom), inView: !!rc && rc.bottom > top && rc.top < innerHeight - bottom, lineRect, clampEl, lineVisible: !!(lineRect && clampEl && lineRect.top < clampEl.bottom - 2) };
  }, { want, top: d.top, bottom: d.bottom });
  console.log('S6F s03', id, JSON.stringify(r));
  await page.screenshot({ scale: 'css', path: L.D + `s03_${id}.png` });
  await ctx.close();
}
await b.close();
