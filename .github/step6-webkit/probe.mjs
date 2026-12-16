// node probe.mjs <json list of {page,dev,text}>: for each reader state, whether the page itself can be moved sideways
// (scrollTo left 400, then scrollX), and the visible things whose box runs past the screen's left or right edge
// outside any box that scrolls by itself (so they are cut by the page's edge).
import * as L from './lib.mjs';
import { PAGES, DEVICES, TEXT } from './config.mjs';
import fs from 'node:fs';
const list = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
const b = await L.browser();
const out = [];
for (const e of list) {
  const p = PAGES.find(x => x.id === e.page), d = DEVICES.find(x => x.id === e.dev);
  const exp = p.kind === 'experiment';
  const log = { blocked: [], missing: [], console: [], errors: [], failed: [] };
  try {
    const ctx = await L.context(b, { w: d.w, h: exp ? d.h - d.top - (d.bottom > 16 ? d.bottom - 16 : 0) : d.h, kind: d.kind }, log);
    const f = (TEXT.find(t => t.id === (e.text || 'd')) || { f: 1 }).f;
    const mode = e.web ? 'web' : (exp ? 'experiment' : 'reader');
    const page = await L.open(ctx, p.url, mode, { text: f, textMax: 1.35, insets: { top: d.top, bottom: d.bottom, side: 0 } }, log, { settle: 700, factor: f });
    if (mode === 'reader') await page.evaluate((f) => window.__amReceive({ v: 1, type: 'text', factor: f }), f);
    // the plain page at a larger text: its root font size only, as setRoot does (no fitWide, no reader rules)
    if (mode === 'web' && f !== 1) await page.evaluate((f) => { const r = document.documentElement; r.style.fontSize = ''; r.style.fontSize = (parseFloat(getComputedStyle(r).fontSize) * f) + 'px'; }, f);
    await page.waitForTimeout(500);
    const r = await page.evaluate(() => {
      const vw = innerWidth;
      const ox = getComputedStyle(document.documentElement).overflowX + '/' + getComputedStyle(document.body).overflowX;
      scrollTo({ left: 400, top: scrollY, behavior: 'instant' });
      const panX = scrollX; scrollTo({ left: 0, top: scrollY, behavior: 'instant' });
      const sel = (el) => { const parts = []; let n = el; for (let i = 0; i < 4 && n && n.nodeType === 1 && n !== document.body; i++, n = n.parentElement) parts.unshift(n.tagName.toLowerCase() + (n.id ? '#' + n.id : '') + (n.classList.length ? '.' + [...n.classList].slice(0, 2).join('.') : '')); return parts.join('>'); };
      const inScroller = (el) => { for (let n = el.parentElement; n && n !== document.body && n !== document.documentElement; n = n.parentElement) { const s = getComputedStyle(n); if (/(auto|scroll|hidden|clip)/.test(s.overflowX) || (s.clipPath && s.clipPath !== 'none')) return true; } return false; };
      const cut = [];
      for (const el of document.body.querySelectorAll('*')) {
        if (el.children.length && !/^(svg|img|button|a|text)$/i.test(el.tagName)) {
          // leaves only, plus whole pictures and controls
          if ([...el.childNodes].every(c => c.nodeType !== 3 || !c.textContent.trim())) continue;
        }
        const rr = el.getBoundingClientRect();
        if (!rr.width || !rr.height) continue;
        const cs = getComputedStyle(el);
        if (cs.visibility === 'hidden' || +cs.opacity === 0 || cs.position === 'fixed') continue;
        if (rr.right <= vw + 1 && rr.left >= -1) continue;
        if (inScroller(el)) continue;
        cut.push({ sel: sel(el), txt: (el.textContent || el.getAttribute('aria-label') || '').replace(/\s+/g, ' ').trim().slice(0, 50), l: Math.round(rr.left), r: Math.round(rr.right), y: Math.round(rr.top + scrollY) });
        if (cut.length >= 12) break;
      }
      return { vw, docSW: document.documentElement.scrollWidth, ox, panX, cut };
    });
    out.push({ ...e, ...r, errors: log.errors.slice(0, 3) });
    console.log('S6W probe', e.page, e.dev, e.text, e.web ? 'web' : 'app', 'pan', r.panX, 'ox', r.ox, 'cut', r.cut.length, JSON.stringify(r.cut.slice(0, 3)));
    await ctx.close();
  } catch (err) { console.log('S6W', 'probe fail', e.page, e.dev, String(err.message).slice(0, 200)); out.push({ ...e, fatal: String(err.message).slice(0, 200) }); }
}
fs.writeFileSync(L.D + 'data-probe' + (process.env.SUFFIX || '') + '.json', JSON.stringify(out, null, 1));
await b.close();
