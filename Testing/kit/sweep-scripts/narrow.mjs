// Text squeezed to a letter or a word per line: elements with words whose box is narrower than 40 pt and taller than 150.
import * as L from './lib.mjs';
import { PAGES, DEVICES, TEXT } from './config.mjs';
import fs from 'node:fs';
const b = await L.browser();
const out = [];
const devs = (process.env.DEVS || 'p320,m320,p375,duoC,p390,c744,m375').split(',');
for (const p of PAGES) for (const did of devs) {
  const d = DEVICES.find(x => x.id === did), exp = p.kind === 'experiment';
  for (const t of TEXT.filter(t => t.id !== 'xs')) {
    const ctx = await L.context(b, { w: d.w, h: exp ? d.h - d.top - 34 : d.h, kind: d.kind }, null);
    const page = await L.open(ctx, p.url, exp ? 'experiment' : 'reader', { text: t.f, textMax: 1.35, insets: { top: d.top, bottom: d.bottom, side: 0 } }, null, { settle: 300, factor: t.f });
    if (!exp) { await page.evaluate((f) => window.__amReceive({ v: 1, type: 'text', factor: f }), t.f); await page.waitForTimeout(300); }
    const hits = await page.evaluate(() => {
      const res = [];
      for (const e of document.body.querySelectorAll('h1,h2,h3,h4,p,span,a,li,div,strong,em,b,i,td,dd,figcaption,button,label')) {
        const own = [...e.childNodes].filter(n => n.nodeType === 3 && n.textContent.trim().length > 12);
        if (!own.length) continue;
        const r = e.getBoundingClientRect(); const s = getComputedStyle(e);
        if (r.width === 0 || s.visibility === 'hidden') continue;
        let hid = false; for (let a = e; a; a = a.parentElement) { const q = getComputedStyle(a); if (+q.opacity === 0 || q.display === 'none') { hid = true; break; } } if (hid) continue;
        const rg = document.createRange(); rg.selectNodeContents(own[0]); const lines = new Set([...rg.getClientRects()].map(x => Math.round(x.top))).size;
        const words = own[0].textContent.trim().split(/\s+/).length;
        if (lines > 3 && lines >= words * 1.5) res.push({ txt: own[0].textContent.trim().slice(0, 40), w: Math.round(r.width), lines, words, y: Math.round(r.top + scrollY), cls: e.tagName + '.' + String(e.className).slice(0, 30) });
      }
      return res.slice(0, 10);
    });
    if (hits.length) { out.push({ page: p.id, dev: did, text: t.id, hits }); console.log(p.id, did, t.id, JSON.stringify(hits.slice(0, 3))); }
    await ctx.close();
  }
}
fs.writeFileSync('/home/claude/blind/d4/data-narrow.json', JSON.stringify(out, null, 1));
await b.close();
