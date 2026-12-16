// Landing on a line from search (sitting-13): SearchEngine.swift builds the link (with the index's own landings x / xh),
// SearchView.openPage sets it as the fragment, SiteWebView loads #id fragments as the URL's fragment and turns text links
// into reader.js find(words, prefixCount). DEV=p393|c1024.
// Step 4: the link is still built as SearchEngine/SearchView did at 3336efd (the kit's model); the find and restore side
// (SiteWebView.restore, reader.js find) is main's.
import * as L from './lib.mjs';
import { PAGES, DEVICES } from './config.mjs';
import fs from 'node:fs';
const D = L.D;
const idx = JSON.parse(fs.readFileSync(L.REPO_DIR + 'Starter/search-index.json', 'utf8'));   // the app's own index (Starter/)
const enc = (s) => Array.from(new TextEncoder().encode(s)).map(c => {
  const ch = String.fromCharCode(c);
  return /[A-Za-z0-9_.!~*'()]/.test(ch) && c < 128 ? ch : '%' + c.toString(16).toUpperCase().padStart(2, '0');
}).join('');
function directive(text, k, pre) {
  const w = text.split(' ');
  const part = k < 0 ? w.slice(Math.min(1, w.length), Math.min(w.length, 1 - k)) : w.slice(0, k);
  return ':~:text=' + (pre ? enc(pre) + '-,' : '') + enc(part.join(' '));
}
function landing(x, words) {           // SearchIndex.Landing.link
  if (x === undefined || x === null) return null;
  if (typeof x === 'string') return x;
  if (!x.length) return '';
  const [id = '', prefix = '', first = 0, last = 0] = x;
  const w = words.split(' ');
  let out = id + ':~:text=' + (prefix ? enc(prefix) + '-,' : '');
  out += enc(w.slice(0, Math.max(0, first)).join(' '));
  if (last > 0) out += ',' + enc(w.slice(Math.max(0, w.length - Math.min(last, w.length))).join(' '));
  return out;
}
function frags(p) {
  const a = p.a || [];
  const heads = (p.h || []).map((h, i) => {
    const near = h[3] >= 0 && h[3] < a.length ? a[h[3]] : ''; const words = (h[1] || '').startsWith(':~:');
    const xl = p.xh ? landing(i < p.xh.length ? p.xh[i] : '', h[0]) : null;
    return { t: h[0], a: h[1] || '', link: xl !== null ? xl : (words ? near + h[1] : (h[1] ? h[1] : near)) };
  });
  const idOf = (x) => (!x || x.startsWith(':~:')) ? '' : x;
  const chOf = []; let cur = null; (p.h || []).forEach((h, i) => { if (h[2] === 1) cur = i; chOf.push(cur); });
  const chLink = (p.s || []).map(s => { const hi = s[1]; const ci = hi >= 0 && hi < chOf.length ? chOf[hi] : null; return ci == null ? '' : heads[ci].link; });
  return (p.s || []).map((s, i) => {
    const [text, heading, k = 0, anchor = -1, pre = ''] = s;
    const h = heading >= 0 && heading < heads.length ? heads[heading] : null;
    const headId = h ? idOf(h.a) : '';
    const idAnchor = anchor >= 0 && anchor < a.length ? a[anchor] : headId;
    let frag = '', kind = '';
    const xl = p.x ? landing(i < p.x.length ? p.x[i] : '', text) : null;
    if (xl !== null) { frag = xl; kind = typeof p.x[i] === 'string' ? (p.x[i] ? 'x-literal' : 'x-empty') : 'x-range'; }
    else if (p.k === 'pictures' && h) { frag = h.a; kind = 'pic'; }
    else if (k !== 0) { frag = idAnchor + directive(text, k, pre); if (!idAnchor && h && h.a.startsWith(':~:text=')) frag += '&' + h.a.slice(3); kind = 'directive'; }
    else if (idAnchor) { frag = idAnchor; kind = 'id'; }
    else if (h) { frag = h.link; kind = 'head'; }
    // main 3336efd SearchView.openPage: no text directive -> (empty: the chapter's link) + first 8 words, punctuation kept, all signs encoded
    if (!frag.includes(':~:text=')) {
      if (!frag && chLink[i] && !chLink[i].includes(':~:')) frag = chLink[i];
      const ws = text.split(/\s+/).filter(Boolean).slice(0, 8);
      const e = ws.map(w => Array.from(w).map(ch => /[\p{L}\p{N}]/u.test(ch) ? ch : Array.from(new TextEncoder().encode(ch)).map(c => '%' + c.toString(16).toUpperCase().padStart(2, '0')).join('')).join('')).join('%20');
      if (e) { frag += ':~:text=' + e; kind += '+words'; }
    }
    return { i, text, frag, kind };
  });
}
// SiteWebView.restore() at sitting-13: the first directive only; prefix count sent with the words
function words(f) {
  const r = f.indexOf(':~:text=');
  if (r < 0) return null;
  const first = f.slice(r + 8).split('&')[0];
  const parts = first.split(',').filter(x => x.length);
  const prefixP = parts.find(x => x.endsWith('-'));
  const prefix = prefixP ? prefixP.slice(0, -1) : '';
  const start = parts.find(x => !x.endsWith('-') && !x.startsWith('-')) || '';
  const dec = (x) => { let v = x; for (let i = 0; i < 2; i++) { let d; try { d = decodeURIComponent(v); } catch (e) { break; } if (d === v) break; v = d; } return v; };
  const w = [prefix, start].filter(Boolean).map(dec).join(' ').split(' ').filter(x => x.length);
  const pc = prefix ? dec(prefix).split(' ').filter(x => x.length).length : 0;
  const within = f.slice(0, r).replace(/^#+|#+$/g, '');
  return { w, pc, within };
}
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
    const tinted = await page.evaluate(() => { const e = document.querySelector('[data-am-tint]'); if (!e) return null; const r = e.getBoundingClientRect(); return { tag: e.tagName, txt: e.textContent.replace(/\s+/g, ' ').trim().slice(0, 300), len: e.textContent.length, h: Math.round(r.height) }; });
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
    const r = { withinTop, within: wd && wd.within, page: p.id, dev: d.id, i: s.i, kind: s.kind, sentence: s.text.slice(0, 90), frag: s.frag.slice(0, 140), words: wd && wd.w, tinted: tinted && tinted.txt.slice(0, 90), tintTag: tinted && tinted.tag, tintLen: tinted && tinted.len, tintH: tinted && tinted.h, tintOK, tintBg, where, w03, w65, top: d.top };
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
