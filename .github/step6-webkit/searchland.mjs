// Landing on a line from search (sitting-13): SearchEngine.swift builds the link (with the index's own landings x / xh),
// SearchView.openPage sets it as the fragment, SiteWebView loads #id fragments as the URL's fragment and turns text links
// into reader.js find(words, prefixCount). DEV=p393|c1024.
// Step 6: the link model (searchfrag.mjs) was checked against main a7b615f (SearchEngine rule 11, SearchView.openPage,
// SiteWebView.restore): unchanged.
import * as L from './lib.mjs';
import { PAGES, DEVICES } from './config.mjs';
import fs from 'node:fs';
import { frags, words } from './searchfrag.mjs';
const D = L.D;
const idx = JSON.parse(fs.readFileSync(L.REPO_DIR + 'Starter/search-index.json', 'utf8'));   // the app's own index (Starter/)
const b = await L.browser();
const d = DEVICES.find(x => x.id === (process.env.DEV || 'p393'));
const results = [];
// Step 4: no older sweep's file here; lines are picked by spreading over each page's lines (PER per page, about 100 per width).
const PREV = [];
const PER = +(process.env.PER || 8);
fs.mkdirSync(D + 'shots/search', { recursive: true });
for (const p of PAGES.filter(p => p.kind !== 'experiment' && (!process.env.ONLY || process.env.ONLY.split(',').includes(p.id)))) {
  const sp = idx.pieces.find(x => x.u === p.path);
  if (!sp) { results.push({ page: p.id, err: 'not in search index' }); continue; }
  const all = frags(sp);
  const range = all;
  const lit = all.filter(x => x.kind === 'x-literal');
  const emp = all.filter(x => x.kind === 'x-empty' && x.i > 15);
  const spread = (arr, n) => arr.length ? [...new Set(Array.from({ length: n }, (_, j) => arr[Math.floor(j * (arr.length - 1) / Math.max(1, n - 1))]))] : [];
  const prev = PREV.filter(x => x.page === p.id).map(x => x.i); let picks = [...new Set([...spread(all, PER), ...all.filter(x => prev.includes(x.i))])];
  if (process.env.MATCH) { const re = new RegExp(process.env.MATCH); picks = all.filter(x => re.test(x.text)).slice(0, 12); }
  for (const s of picks) {
    const wd = words(s.frag);
    const log = { blocked: [], missing: [], console: [], errors: [], failed: [] };
    const ctx = await L.context(b, { w: d.w, h: d.h, kind: d.kind }, log);
    const url = p.url + (wd || !s.frag ? '' : '#' + s.frag);
    const page = await L.open(ctx, url, 'reader', { text: 1, textMax: 1.35, insets: { top: d.top, bottom: d.bottom, side: 0 } }, log, wd ? { findWords: wd.w, prefixCount: wd.pc, within: wd.within, settle: 50 } : { settle: 50 });
    const tinted = await page.evaluate(() => { const e = document.querySelector('[data-am-tint]'); if (!e) return null; const r = e.getBoundingClientRect(); return { shown: !!e.getClientRects().length, tag: e.tagName, txt: e.textContent.replace(/\s+/g, ' ').trim().slice(0, 300), len: e.textContent.length, h: Math.round(r.height) }; });
    const whereAt = () => page.evaluate(({ sentence, top, bottom }) => {
      const norm = (s) => s.replace(/\s+/g, ' ').trim();
      const head = norm(sentence).split(' ').slice(0, 6).join(' ');
      // the line where the sentence starts: search text nodes of the article
      const tw = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
      let n, best = null;
      const first = head.split(' ').slice(0, 3).join(' ');
      while ((n = tw.nextNode())) {
        const t = norm(n.textContent);
        const el = n.parentElement; if (!el) continue;
        const blk = el.closest('p, li, h1, h2, h3, h4, blockquote, figcaption, dd, dt, td, th, pre, div, span');
        if (!blk || !norm(blk.textContent).includes(head)) continue;
        if (!el.getClientRects().length) continue;
        const k = n.textContent.indexOf(head.split(' ')[0]);
        if (k < 0) continue;
        const r = document.createRange(); r.setStart(n, k); r.setEnd(n, Math.min(n.length, k + head.split(' ')[0].length));
        const rr = r.getBoundingClientRect(); if (!rr.height) continue;
        const cand = { lineTop: Math.round(rr.top), lineBottom: Math.round(rr.bottom) };
        cand.ok = cand.lineTop >= top && cand.lineBottom <= innerHeight - bottom;
        if (!best || (cand.ok && !best.ok) || (!best.ok && Math.abs(cand.lineTop - innerHeight / 2) < Math.abs(best.lineTop - innerHeight / 2))) best = cand;
      }
      const sy = Math.round(scrollY);
      if (!best) return { found: false, sy };
      return Object.assign(best, { found: true, sy, clear: best.lineTop >= top && best.lineBottom <= innerHeight - bottom });
    }, { sentence: s.text, top: d.top, bottom: d.bottom });
    // brief 3.10: the line stays in view while the pictures load. Where it is at 0.3 s, 2 s and 6.5 s after the find.
    const w03 = await whereAt();
    const tintBg = await page.evaluate(() => { const e = document.querySelector('[data-am-tint]'); return e ? getComputedStyle(e).backgroundColor : null; });
    await page.waitForTimeout(1700);
    const where = await whereAt();
    await page.waitForTimeout(4500);
    const w65 = await whereAt();

    const withinTop = wd && wd.within ? await page.evaluate((id) => { const e = document.getElementById(id); return e ? Math.round(e.getBoundingClientRect().top) : null; }, wd.within) : null;
    const head6 = s.text.replace(/\s+/g, ' ').split(' ').slice(0, 5).join(' ');
    const tintOK = tinted ? tinted.txt.includes(head6) : false;
    const r = { withinTop, within: wd && wd.within, page: p.id, dev: d.id, i: s.i, kind: s.kind, sentence: s.text.slice(0, 90), frag: s.frag.slice(0, 140), words: wd && wd.w, tinted: tinted && tinted.txt.slice(0, 90), tintTag: tinted && tinted.tag, tintLen: tinted && tinted.len, tintH: tinted && tinted.h, tintShown: tinted && tinted.shown, tintOK, tintBg, where, w03, w65, top: d.top };
    results.push(r);
    if (!(where.found && where.clear) || (wd && !tintOK)) {
      await L.band(page, d.top);
      await page.screenshot({ scale: 'css', path: `${D}shots/search/${p.id}__${d.id}__${s.i}.png` }).catch(() => {});
    }
    console.log('S6W searchland', p.id, s.kind, tintOK ? 'MARK' : '----', where.found ? `line@${w03.lineTop}/${where.lineTop}/${w65.lineTop} ${where.clear ? 'clear' : 'NOT-CLEAR'}${w65.clear ? '' : ' LOST@6.5s'}` : 'nf', '|', s.text.slice(0, 50));
    await ctx.close();
  }
}
fs.writeFileSync(`${D}data-search-${d.id}${process.env.SUFFIX || ""}.json`, JSON.stringify(results, null, 1));
await b.close();
