// Step 6 fixer (S6-webkit-01): every line of the app's search index through reader.js find itself, at one width.
// One page load per page; between lines the landing is undone (a wheel event stops holdLanding's put-backs, the page
// goes to its top, the tint is taken off). The link and the words come from searchfrag.mjs (the tester's model of
// SearchEngine, SearchView.openPage and SiteWebView.restore).
// A line counts as "landed" when an element is marked, has a box, is in view between the bar and the bottom inset,
// and its text holds the line's words. DEV=p393 | c1024. Output: data-searchrun-<dev>.json and a count per page.
import * as L from './lib.mjs';
import { PAGES, DEVICES } from './config.mjs';
import { frags, words } from './searchfrag.mjs';
import fs from 'node:fs';
const D = L.D;
fs.mkdirSync(D, { recursive: true });
const idx = JSON.parse(fs.readFileSync(L.REPO_DIR + 'Starter/search-index.json', 'utf8'));
const b = await L.browser();
const d = DEVICES.find(x => x.id === (process.env.DEV || 'p393'));
const out = [];
const total = {};
for (const p of PAGES.filter(p => p.kind !== 'experiment' && (!process.env.ONLY || process.env.ONLY.split(',').includes(p.id)))) {
  const sp = idx.pieces.find(x => x.u === p.path);
  if (!sp) continue;
  const lines = frags(sp).map(s => ({ i: s.i, text: s.text, kind: s.kind, wd: words(s.frag) }));
  const log = { blocked: [], missing: [], console: [], errors: [], failed: [] };
  const ctx = await L.context(b, { w: d.w, h: d.h, kind: d.kind }, log);
  const page = await L.open(ctx, p.url, 'reader', { text: 1, textMax: 1.35, insets: { top: d.top, bottom: d.bottom, side: 0 } }, log, { settle: 800 });
  const before = await page.evaluate(() => { let n = 0; for (const e of document.body.querySelectorAll('*')) if (!e.getClientRects().length) n++; return n; });
  const count = {};
  for (const l of lines) {
    let r;
    if (!l.wd) r = { res: 'nofrag' };
    else r = await page.evaluate(async ({ wd, top, bottom }) => {
      dispatchEvent(new WheelEvent('wheel', { deltaY: 1 }));
      for (const e of document.querySelectorAll('[data-am-tint]')) e.removeAttribute('data-am-tint');
      scrollTo({ top: 0, behavior: 'instant' });
      await new Promise(r => setTimeout(r, 20));
      const ws = wd.w.map(x => String(x).toLowerCase().replace(/[‘’]/g, "'").replace(/[“”]/g, '"'));
      const start = ws.slice(wd.pc || 0).join(' ');
      const one = ws.length - (wd.pc || 0) < 2;
      window.__amReceive({ v: 1, type: 'find', words: wd.w, prefix: wd.pc, within: wd.within });
      await new Promise(r => setTimeout(r, 40));
      const t = document.querySelector('[data-am-tint]');
      const norm = (s) => s.replace(/\s+/g, ' ').replace(/[‘’]/g, "'").replace(/[“”]/g, '"').toLowerCase();
      if (!t) return { res: scrollY < 2 ? (one && !wd.within && !(wd.pc > 0) ? 'oneword' : 'top-none') : 'moved-unmarked', sy: Math.round(scrollY) };
      const rc = t.getBoundingClientRect();
      const shown = t.getClientRects().length > 0 && rc.width > 0 && rc.height > 0 && getComputedStyle(t).visibility !== 'hidden';
      const inView = shown && rc.bottom > top + 1 && rc.top < innerHeight - bottom;
      const tx = norm(t.textContent);
      const holds = tx.indexOf(start) >= 0 || ws.slice(wd.pc || 0).every(w => tx.indexOf(w) >= 0);
      const desc = t.tagName.toLowerCase() + (t.id ? '#' + t.id : '') + (t.classList[0] ? '.' + t.classList[0] : '');
      let res = shown && inView && holds ? 'landed' : (!shown ? 'marked-hidden' : !inView ? 'marked-out' : 'marked-other');
      if (res === 'marked-other') {
        // the words are on the page only where the reader cannot see them (an answer shown after a press): the mark
        // is the shown element nearest to them
        const vis = (e) => { if (!e.getClientRects().length) return false; for (let a = e; a; a = a.parentElement) if (getComputedStyle(a).visibility === 'hidden') return false; return true; };
        let seenCopy = false;
        for (const e of document.body.querySelectorAll('*')) { if (/^(SCRIPT|STYLE)$/.test(e.tagName)) continue; let own = ''; for (const n of e.childNodes) if (n.nodeType === 3) own += n.textContent; if (own.trim() && vis(e) && norm(e.textContent).indexOf(start) >= 0 && vis(e)) { const r2 = e.getBoundingClientRect(); if (r2.width && r2.height) { seenCopy = true; break; } } }
        if (!seenCopy) res = 'marked-near-hidden';
      }
      return { res, el: desc, top: Math.round(rc.top), h: Math.round(rc.height) };
    }, { wd: l.wd, top: d.top, bottom: d.bottom });
    count[r.res] = (count[r.res] || 0) + 1; total[r.res] = (total[r.res] || 0) + 1;
    out.push(Object.assign({ page: p.id, i: l.i, kind: l.kind, text: l.text.slice(0, 100) }, r));
  }
  // the page itself is not changed by the landings, except details a landing opened (allowed, the site's own control)
  const after = await page.evaluate(() => { let n = 0; for (const e of document.body.querySelectorAll('*')) if (!e.getClientRects().length) n++; return n; });
  console.log('S6F searchrun', d.id, p.id, lines.length, JSON.stringify(count), 'boxless', before, after);
  await ctx.close();
}
console.log('S6F searchrun TOTAL', d.id, JSON.stringify(total));
fs.writeFileSync(`${D}data-searchrun-${d.id}.json`, JSON.stringify(out, null, 1));
await b.close();
