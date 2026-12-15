// Step 4 reader-layer fixer: search landings as the app times them (F14, F15). The app sends "find" as soon as reader.js
// says "ready" (DOMContentLoaded), before the page's pictures have come; IMGDELAY slows the pictures as a phone's first
// open can. Measures the matched line's place and its mark at 1, 3 and 6 s. CASES: page|regexp of the line, comma list.
import * as L from './lib.mjs';
import { PAGES, DEVICES } from './config.mjs';
import fs from 'node:fs';
const D = L.D;
const idx = JSON.parse(fs.readFileSync(L.SITE + 'search-index.json', 'utf8'));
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
const CASES = (process.env.CASES || '3|^On that measure the toddler wins;2b|^Personhood bill, not passed;3|slow outer loop').split(';').map(s => s.split('|'));
const out = [];
for (const did of (process.env.DEVS || 'p393,p375,c1024').split(',')) {
  const d = DEVICES.find(x => x.id === did);
  for (const [pid, re] of CASES) {
    const p = PAGES.find(x => x.id === pid), sp = idx.pieces.find(x => x.u === p.path);
    const s = frags(sp).find(x => new RegExp(re).test(x.text));
    if (!s) { console.log('no line', pid, re); continue; }
    const wd = words(s.frag);
    const ctx = await L.context(b, { w: d.w, h: d.h, kind: d.kind }, null);
    const page = await ctx.newPage();
    await page.addInitScript({ content: L.readerInit() });
    await page.goto(p.url + (wd || !s.frag ? '' : '#' + s.frag), { waitUntil: 'commit' });
    await page.waitForFunction(() => window.__am && window.__am.some(m => m.type === 'ready'), null, { timeout: 20000, polling: 10 });
    await page.evaluate(({ e, wd }) => { window.__amReceive(Object.assign({ v: 1, type: 'env' }, e)); if (wd) window.__amReceive({ v: 1, type: 'find', words: wd.w, prefix: wd.pc, within: wd.within }); },
      { e: { text: 1, textMax: 1.35, insets: { top: d.top, bottom: d.bottom, side: 0 } }, wd });
    const r = { dev: did, page: pid, line: s.text.slice(0, 60), frag: s.frag.slice(0, 100), at: {} };
    for (const t of [1000, 3000, 6000]) {
      await page.waitForTimeout(t === 1000 ? 1000 : t === 3000 ? 2000 : 3000);
      r.at[t] = await page.evaluate(({ sentence, top, bottom }) => {
        const head = sentence.replace(/\s+/g, ' ').trim().split(' ').slice(0, 4).join(' ');
        const tw = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT); let n, best = null;
        while ((n = tw.nextNode())) {
          const k = n.textContent.replace(/\s+/g, ' ').indexOf(head.split(' ')[0]); if (k < 0) continue;
          const blk = n.parentElement && n.parentElement.closest('p, li, h1, h2, h3, h4, blockquote, figcaption, dd, dt, td, th, div');
          if (!blk || !blk.textContent.replace(/\s+/g, ' ').includes(head) || !blk.getClientRects().length) continue;
          const g = document.createRange(); g.selectNodeContents(n); const q = g.getBoundingClientRect(); if (!q.height) continue;
          best = { y: Math.round(q.top), onScreen: q.top >= top - 2 && q.top < innerHeight - bottom - 10 }; if (best.onScreen) break;
        }
        const m = document.querySelector('[data-am-tint]');
        return { sy: Math.round(scrollY), line: best, marked: !!(m && m.textContent.replace(/\s+/g, ' ').includes(head)) };
      }, { sentence: s.text, top: d.top, bottom: d.bottom });
    }
    out.push(r);
    console.log(did, pid, JSON.stringify(r.line), JSON.stringify(r.at));
    await ctx.close();
  }
}
fs.writeFileSync(D + 'data-searchprobe.json', JSON.stringify(out, null, 1));
await b.close();
