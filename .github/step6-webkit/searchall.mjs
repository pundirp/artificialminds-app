// Every line of the app's search index, against reader.js find's own matching (by measure, one page load per page).
// For each line: the fragment SearchView.openPage builds (the frags() model of searchland.mjs), the words
// SiteWebView.restore sends, and what find would do with them: 'mark' (a block found and shown), 'hidden' (the block
// found has no box: the landing shows nothing), 'scope' (no block, the page goes to the named block, nothing marked),
// 'none' (no block and no named block: the page stays at its top). For 'none', where the words are on the page.
// DEV=p393. The matching below is copied from main's Contract/reader.js find (BLOCKS, norm, phrase/start/all words,
// the scope, chapterAfter); it is re-read from the file to check it has not changed.
import * as L from './lib.mjs';
import { PAGES, DEVICES } from './config.mjs';
import { frags, words } from './searchfrag.mjs';
import fs from 'node:fs';
const D = L.D;
const idx = JSON.parse(fs.readFileSync(L.REPO_DIR + 'Starter/search-index.json', 'utf8'));
const rjs = fs.readFileSync(L.REPO_DIR + 'Contract/reader.js', 'utf8');
const BL = (rjs.match(/var BLOCKS = '([^']+)'/) || [])[1];
console.log('S6W searchall BLOCKS', BL);
const b = await L.browser();
const d = DEVICES.find(x => x.id === (process.env.DEV || 'p393'));
const out = [];
for (const p of PAGES.filter(p => p.kind !== 'experiment')) {
  const sp = idx.pieces.find(x => x.u === p.path);
  if (!sp) continue;
  const lines = frags(sp).map(s => ({ i: s.i, text: s.text, kind: s.kind, wd: words(s.frag) }));
  const log = { blocked: [], missing: [], console: [], errors: [], failed: [] };
  const ctx = await L.context(b, { w: d.w, h: d.h, kind: d.kind }, log);
  const page = await L.open(ctx, p.url, 'reader', { text: 1, textMax: 1.35, insets: { top: d.top, bottom: d.bottom, side: 0 } }, log, { settle: 600 });
  const res = await page.evaluate(({ lines, BLOCKS }) => {
    const article = () => { const m = document.querySelector('[data-piece] main, main'); if (m) return m; const a = document.querySelectorAll('article'); return a.length === 1 ? a[0] : document.body; };
    const slug = (t) => (t || '').toLowerCase().replace(/[‘’']/g, '').replace(/[^a-z0-9]+/g, '-').replace(/^-+|-+$/g, '');
    const headingBySlug = (id) => { const want = slug(id); if (!want) return null; for (const h of document.querySelectorAll('h1, h2, h3, h4')) { const s = slug(h.textContent); if (s && (s === want || s.indexOf(want) === 0 || want.indexOf(s) === 0) && h.getClientRects().length) return h; } return null; };
    const NC = new Map();   // the text does not change during the measure: worked out once per element
    const norm = (b) => { let v = NC.get(b); if (v === undefined) { v = b.textContent.replace(/\s+/g, ' ').replace(/[‘’]/g, "'").replace(/[“”]/g, '"').toLowerCase(); NC.set(b, v); } return v; };
    const ALLB = Array.from(article().querySelectorAll(BLOCKS));
    const findDeepest = (test) => { let hit = null; for (const e of ALLB) { if (!test(e)) continue; if (hit && hit.contains(e)) { hit = e; continue; } if (!hit) hit = e; } return hit; };
    const chapterAfter = (start, test) => {
      const FOLLOW = Node.DOCUMENT_POSITION_FOLLOWING; let end = null;
      const kind = start.tagName.toLowerCase() + (start.classList[0] ? '.' + start.classList[0].replace(/[^\w-]/g, '') : '');
      for (const s of article().querySelectorAll(kind)) if (!end && (start.compareDocumentPosition(s) & FOLLOW) && !start.contains(s)) end = s;
      let hit = null;
      for (const b of ALLB) {
        if (!(start.compareDocumentPosition(b) & FOLLOW) || start.contains(b)) continue;
        if (end && !(b.compareDocumentPosition(end) & FOLLOW)) break;
        if (hit && !hit.contains(b)) break;
        if (test(b)) hit = b;
      }
      return hit;
    };
    const desc = (e) => e ? e.tagName.toLowerCase() + (e.id ? '#' + e.id : '') + (e.classList[0] ? '.' + e.classList[0] : '') : null;
    const shown = (e) => { const r = e.getBoundingClientRect(); return !!(e.getClientRects().length && r.width > 0 && r.height > 0); };
    const allText = norm(document.body);
    return lines.map(l => {
      if (!l.wd) return { i: l.i, res: 'nofrag' };
      const { w, pc, within } = l.wd;
      let ws = w.map(x => String(x).toLowerCase().replace(/[‘’]/g, "'").replace(/[“”]/g, '"'));
      const phrase = ws.join(' '), start = ws.slice(pc || 0).join(' ');
      let scope = within ? (document.getElementById(within) || headingBySlug(within)) : null;
      if (scope && /^h[1-6]$/i.test(scope.tagName)) scope = scope.closest('section, article') || null;
      const deep = (test) => { if (!scope) return findDeepest(test); let hit = test(scope) ? scope : null; for (const e of scope.querySelectorAll(BLOCKS)) if (test(e) && (!hit || hit.contains(e))) hit = e; return hit || chapterAfter(scope, test); };
      const one = ws.length - (pc || 0) < 2;
      if (one && !scope && !(pc > 0)) return { i: l.i, res: 'oneword' };
      const el = deep(b => norm(b).indexOf(phrase) >= 0) || (start && start !== phrase ? deep(b => norm(b).indexOf(start) >= 0) : null) || (one && !scope ? null : deep(b => { const t = norm(b); return ws.slice(pc || 0).every(x => t.indexOf(x) >= 0); }));
      if (!el) {
        let where = null;
        if (allText.indexOf(start) >= 0) {   // the innermost element that holds the words
          let best = null; for (const e of document.body.querySelectorAll('*')) if (norm(e).indexOf(start) >= 0) best = e;
          where = best ? { el: desc(best), parent: desc(best.parentElement), shown: shown(best) } : null;
        }
        return { i: l.i, res: scope ? 'scope' : 'none', inPage: allText.indexOf(start) >= 0, where };
      }
      const d0 = el.closest('details');
      const hiddenNow = !shown(el) && !(d0 && !d0.open);
      return { i: l.i, res: hiddenNow ? 'hidden' : 'mark', el: desc(el), parent: desc(el.parentElement), details: !!d0, h: Math.round(el.getBoundingClientRect().height) };
    });
  }, { lines, BLOCKS: BL });
  const count = {};
  res.forEach((r, k) => { count[r.res] = (count[r.res] || 0) + 1; Object.assign(r, { page: p.id, text: lines[k].text.slice(0, 90), kind: lines[k].kind }); out.push(r); });
  console.log('S6W searchall', p.id, lines.length, JSON.stringify(count));
  for (const r of res.filter(r => r.res === 'none' || r.res === 'hidden' || (r.res === 'scope' && r.inPage))) console.log('S6W searchall  ', p.id, r.i, r.res, r.el || '', r.where ? JSON.stringify(r.where) : '', '|', r.text.slice(0, 60));
  await ctx.close();
}
fs.writeFileSync(`${D}data-searchall-${d.id}.json`, JSON.stringify(out, null, 1));
await b.close();
