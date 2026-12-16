// Re-checks for sweep-1 findings that need their own steps: F01 (6a top), F04/P01 (moved line), F05 (page 7 main),
// F09 (in-page links against the bar), P03 (About/Privacy links).
import * as L from './lib.mjs';
import { PAGES, DEVICES, TEXT } from './config.mjs';
import fs from 'node:fs';
const D = L.D;
fs.mkdirSync(D + 'shots/verify', { recursive: true });
const b = await L.browser();
const out = { f01: [], f05: null, f09: [], p03: [] };
const env = (d) => ({ text: 1, textMax: 1.35, insets: { top: d.top, bottom: d.bottom, side: 0 } });
const pg = (id) => PAGES.find(x => x.id === id);
// F01: 6a's title and line at every size and text
if (!process.env.SKIP01) for (const d of DEVICES) {
  const ctx = await L.context(b, { w: d.w, h: d.h, kind: d.kind }, null);
  const page = await L.open(ctx, pg('6a').url, 'reader', env(d), null, { settle: 400 });
  for (const t of TEXT) {
    await page.evaluate((f) => window.__amReceive({ v: 1, type: 'text', factor: f }), t.f);
    await page.evaluate(() => scrollTo({ top: 0, behavior: 'instant' })); await page.waitForTimeout(250);
    const m = await page.evaluate((top) => {
      const h = document.querySelector('h1'), fr = document.querySelector('.hero-frame'), shot = document.querySelector('.hero-shot'), img = shot && shot.querySelector('img'), line = document.querySelector('.am-belongs');
      const R = (e) => { if (!e) return null; const r = e.getBoundingClientRect(); return { t: Math.round(r.top), b: Math.round(r.bottom), l: Math.round(r.left), r: Math.round(r.right), w: Math.round(r.width) }; };
      const hr = R(h), frr = R(fr), ir = R(img), lr = R(line), sr = R(shot);
      // how much of the title is cut by the frame (overflow hidden) and how much sits under the bar
      const cutTop = hr && frr ? Math.max(0, frr.t - hr.t) : 0, cutBottom = hr && frr ? Math.max(0, hr.b - frr.b) : 0;
      const underBar = hr ? Math.max(0, top + 10 - hr.t) : 0;
      const lineOnPic = lr && ir ? Math.max(0, Math.min(lr.b, ir.b) - Math.max(lr.t, ir.t)) : 0;
      const shotScroll = shot ? { sw: shot.scrollWidth, cw: shot.clientWidth, ox: getComputedStyle(shot).overflowX, amWide: shot.classList.contains('am-wide') } : null;
      return { h1: hr, frame: frr, img: ir, shot: sr, line: lr, cutTop, cutBottom, underBar, lineOnPic, shotScroll, homeInLine: line ? /Artificial Minds\s*$/.test(line.textContent.trim()) || !!line.querySelector('a[href$="index.html"]') : null, lineTxt: line ? line.textContent.trim() : null };
    }, d.top);
    out.f01.push({ dev: d.id, text: t.id, ...m });
    if ((m.cutTop > 0 || m.cutBottom > 0 || m.underBar > 0) && ['p320', 'p390', 'i1024', 'l568'].includes(d.id)) { await L.band(page, d.top); await page.screenshot({ scale: 'css', path: `${D}shots/verify/6a-top__${d.id}__${t.id}.png` }); await L.unband(page); }
  }
  console.log('S6W verify', 'f01', d.id, out.f01.filter(x => x.dev === d.id).map(x => `${x.text}: cut ${x.cutTop}/${x.cutBottom} under ${x.underBar} lineOnPic ${x.lineOnPic} shot ${x.shotScroll && x.shotScroll.amWide ? 'WIDE ' + x.shotScroll.sw + '>' + x.shotScroll.cw : '-'}`).join(' | '));
  await ctx.close();
}
// F05: page 7: headings in ready, place messages on scroll, find inside a card
{
  const d = DEVICES.find(x => x.id === 'p390');
  const ctx = await L.context(b, { w: d.w, h: d.h, kind: d.kind }, null);
  const page = await L.open(ctx, pg('7').url, 'reader', env(d), null, { settle: 400 });
  for (let k = 1; k < 8; k++) { await page.evaluate((y) => scrollTo({ top: y, behavior: 'instant' }), k * 900); await page.waitForTimeout(60); }
  await page.waitForTimeout(400);
  out.f05 = await page.evaluate(() => { const r = window.__am.find(m => m.type === 'ready'); const pl = window.__am.filter(m => m.type === 'place'); return { headings: r ? r.headings.length : null, places: pl.length, lastPlace: pl.length ? pl[pl.length - 1].quote : null }; });
  await page.evaluate(() => window.__amReceive({ v: 1, type: 'find', words: ['Klara', 'and', 'the', 'Sun'], prefix: 0 }));
  await page.waitForTimeout(100);
  out.f05.find = await page.evaluate(() => { const t = document.querySelector('[data-am-tint]'); return t ? t.tagName + ':' + t.textContent.trim().slice(0, 60) : null; });
  console.log('S6W verify', 'f05', JSON.stringify(out.f05));
  await ctx.close();
}
// F09: in-page links (not footnote marks) against the bar, phone and iPad
for (const did of ['p393', 'c1024']) {
  const d = DEVICES.find(x => x.id === did);
  for (const p of PAGES.filter(p => p.kind !== 'experiment')) {
    const ctx = await L.context(b, { w: d.w, h: d.h, kind: d.kind }, null);
    const page = await L.open(ctx, p.url, 'reader', env(d), null, { settle: 400 });
    const links = await page.evaluate(() => {
      const ls = [...document.querySelectorAll('a[href^="#"]')].filter(a => { const r = a.getBoundingClientRect(); return r.width > 0 && r.height > 0 && !a.closest('sup') && a.getAttribute('role') !== 'doc-noteref' && a.getAttribute('href').length > 1; });
      ls.forEach((a, i) => a.setAttribute('data-v-id', i));
      return ls.map((a, i) => ({ i, href: a.getAttribute('href'), y: Math.round(a.getBoundingClientRect().top + scrollY) }));
    });
    const tgtY = await page.evaluate((ls) => ls.map(l => { const t = document.getElementById(decodeURIComponent(l.href.slice(1))); return t ? Math.round(t.getBoundingClientRect().top + scrollY) : null; }), links);
    links.forEach((l, i) => { l.ty = tgtY[i]; l.up = l.ty != null && l.ty < l.y; });
    const ups = links.filter(l => l.up), downs = links.filter(l => !l.up && l.ty != null);
    const pick = [...ups.filter((_, i) => i % Math.max(1, Math.floor(ups.length / 5)) === 0).slice(0, 5), ...downs.filter((_, i) => i % Math.max(1, Math.floor(downs.length / 3)) === 0).slice(0, 3)];
    for (const l of pick) {
      await page.evaluate((i) => { const a = document.querySelector(`[data-v-id="${i}"]`); a.scrollIntoView({ block: 'center', behavior: 'instant' }); }, l.i);
      await page.waitForTimeout(150);
      await page.evaluate((i) => document.querySelector(`[data-v-id="${i}"]`).click(), l.i);
      await page.waitForTimeout(1300);
      const r = await page.evaluate((href) => { const t = document.getElementById(decodeURIComponent(href.slice(1))); const q = t.getBoundingClientRect(); return { top: Math.round(q.top), visible: q.height > 0, sp: getComputedStyle(document.documentElement).scrollPaddingTop }; }, l.href);
      const rec = { page: p.id, dev: did, href: l.href, up: l.up, ...r, barTop: d.top, verdict: r.top < d.top ? 'UNDER-BAR' : r.top < d.top + 10 ? 'IN-FADE' : r.top > d.h - d.bottom ? 'BELOW' : 'ok' };
      out.f09.push(rec);
      if (rec.verdict !== 'ok' && out.f09.filter(x => x.verdict !== 'ok' && x.page === p.id).length <= 1) { await L.band(page, d.top); await page.screenshot({ scale: 'css', path: `${D}shots/verify/link__${p.id}__${did}__${l.href.slice(1, 30).replace(/[^\w-]/g, '_')}.png` }); await L.unband(page); }
    }
    console.log('S6W verify', 'f09', did, p.id, links.length, 'links', ups.length, 'up;', out.f09.filter(x => x.page === p.id && x.dev === did).map(x => x.verdict + (x.up ? '^' : 'v') + x.top).join(' '));
    await ctx.close();
  }
}
// P03: About and Privacy, the links in their end lines
for (const id of ['about', 'privacy']) {
  const d = DEVICES.find(x => x.id === 'p390');
  for (const mode of ['reader', 'web']) {
    const ctx = await L.context(b, { w: d.w, h: d.h, kind: d.kind }, null);
    const page = await L.open(ctx, pg(id).url, mode, env(d), null, { settle: 300 });
    const links = await page.evaluate(() => [...document.querySelectorAll('.endlink a, footer a, p:last-of-type a')].filter(a => a.getBoundingClientRect().height > 0).map(a => a.textContent.trim().replace(/\s+/g, ' ').slice(0, 40) + ' -> ' + a.getAttribute('href')));
    out.p03.push({ page: id, mode, links });
    console.log('S6W verify', 'p03', id, mode, links.join(' | '));
    await ctx.close();
  }
}
// Brief 3.13: the privacy policy's section on the app; the toddler essay's second chapter title; page 5's figures with no
// thin grey frame (a border or a shadow on a figure, a picture or its box), in the reader at p390.
{
  const d = DEVICES.find(x => x.id === 'p390');
  out.c13 = {};
  for (const id of ['privacy', '3', '5']) {
    const ctx = await L.context(b, { w: d.w, h: d.h, kind: d.kind }, null);
    const page = await L.open(ctx, pg(id).url, 'reader', env(d), null, { settle: 400 });
    out.c13[id] = await page.evaluate(() => {
      const heads = (window.__am.find(m => m.type === 'ready') || {}).headings || [];
      const h2 = [...document.querySelectorAll('h2, h3')].filter(h => h.getClientRects().length).map(h => h.textContent.replace(/\s+/g, ' ').trim()).slice(0, 40);
      const frames = [];
      for (const e of document.querySelectorAll('figure, figure *, img, picture, svg')) {
        if (e.closest('svg') && e.tagName.toLowerCase() !== 'svg') continue;
        const cs = getComputedStyle(e), r = e.getBoundingClientRect(); if (r.width < 40 || r.height < 40) continue;
        const bw = ['Top', 'Right', 'Bottom', 'Left'].map(k => parseFloat(cs['border' + k + 'Width']) && cs['border' + k + 'Style'] !== 'none' ? cs['border' + k + 'Color'] : null).filter(Boolean);
        const sh = cs.boxShadow && cs.boxShadow !== 'none' ? cs.boxShadow : null;
        const ol = parseFloat(cs.outlineWidth) && cs.outlineStyle !== 'none' ? cs.outlineColor : null;
        if (bw.length || sh || ol) frames.push({ tag: e.tagName + '.' + String(e.className && e.className.baseVal !== undefined ? e.className.baseVal : e.className).slice(0, 24), id: (e.closest('figure') || {}).id || '', border: bw[0] || null, sides: bw.length, shadow: sh && sh.slice(0, 60), outline: ol, y: Math.round(r.top + scrollY) });
      }
      return { heads: heads.map(h => h.text), h2, frames: frames.slice(0, 40), framesN: frames.length, appSection: /The app for iPhone and iPad/.test(document.body.innerText) };
    });
    console.log('S6W verify c13', id, JSON.stringify({ heads: out.c13[id].heads.slice(0, 4), appSection: out.c13[id].appSection, framesN: out.c13[id].framesN, frames: out.c13[id].frames.slice(0, 12) }));
    await ctx.close();
  }
}
fs.writeFileSync(D + 'data-verify.json', JSON.stringify(out, null, 1));
await b.close();
