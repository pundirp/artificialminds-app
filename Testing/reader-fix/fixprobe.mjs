// Step 4 reader-layer fixer: before/after measures for F6, F7, F8, F10, F11, F12. ONLY=f6,f7,... limits the parts.
// Run with REPO=<checkout> (main for before, the fix branch for after); writes OUT/data-fixprobe.json.
import * as L from './lib.mjs';
import { PAGES, DEVICES } from './config.mjs';
import fs from 'node:fs';
const D = L.D; fs.mkdirSync(D + 'shots/fix', { recursive: true });
const dv = (id) => DEVICES.find(x => x.id === id), pg = (id) => PAGES.find(x => x.id === id);
const parts = (process.env.ONLY || 'f6,f7,f8,f10,f11,f12,fw').split(',');
const env = (d) => ({ text: 1, textMax: 1.35, insets: { top: d.top, bottom: d.bottom, side: 0 } });
const TX = { xs: 14 / 17, d: 1, m: 1.18, xxxl: 1.35 };
// TEXTS=d,m,xxxl and ALLDEV=1 widen the F7, F8, F10 and F12 measures (step 5: the site's own fixes, every size).
const TEXTS = (process.env.TEXTS || 'd,xxxl').split(',');
const devs = (list) => process.env.ALLDEV ? DEVICES.map(x => x.id) : list;
const b = await L.browser();
const out = {};
const shots = !!process.env.SHOTS;
// MODE=web (step 5): the plain website, no reader layer, at the same window, its root size times the factor (as the
// reader sets it), to tell a fault of the site from one the reader makes.
const WEB = process.env.MODE === 'web';
async function reader(did, id, tx) {
  const d = dv(did);
  const ctx = await L.context(b, { w: d.w, h: d.h, kind: d.kind }, null);
  const page = await L.open(ctx, pg(id).url, WEB ? 'web' : 'reader', env(d), null, { settle: 500 });
  // IOWAN=<installed family> (step 5): stand in that family for Iowan Old Style, the iPhone's serif in these figures
  if (process.env.IOWAN) { await page.addStyleTag({ content: "@font-face{font-family:'Iowan Old Style';src:local('" + process.env.IOWAN + "')}" }); await page.evaluate(() => document.fonts.ready); await page.waitForTimeout(200); }
  if (tx !== 'd') {
    if (WEB) await page.evaluate((f) => { const r = document.documentElement; r.style.fontSize = ''; r.style.fontSize = (parseFloat(getComputedStyle(r).fontSize) * f) + 'px'; }, TX[tx]);
    else await page.evaluate((f) => window.__amReceive({ v: 1, type: 'text', factor: f }), TX[tx]);
    await page.waitForTimeout(500);
  }
  return { d, ctx, page };
}
// F6: Escape on 7's book pop-up; and the app's own Escape (__amEscape) with and without a pop-up
if (parts.includes('f6')) {
  out.f6 = [];
  for (const did of ['p390', 'i1024']) {
    const { d, ctx, page } = await reader(did, '7', 'd');
    const card = page.locator('article.card').nth(4);
    await card.scrollIntoViewIfNeeded(); await card.click(); await page.waitForTimeout(800);
    const isOpen = () => page.evaluate(() => document.getElementById('modal').classList.contains('open'));
    const r = { dev: did, openedByTap: await isOpen() };
    let n = await page.evaluate(() => window.__am.length);
    await page.keyboard.press('Escape'); await page.waitForTimeout(400);
    r.pageEscape = { closed: !(await isOpen()), msgs: await page.evaluate((n) => window.__am.slice(n).filter(m => m.type === 'key').map(m => 'key:' + m.key), n) };
    // the app's key command path: the app asks the page first (SiteWebView.Coordinator.escape)
    await card.click(); await page.waitForTimeout(800);
    n = await page.evaluate(() => window.__am.length);
    r.appEscapeOpen = { hasHook: await page.evaluate(() => typeof window.__amEscape === 'function'), used: await page.evaluate(() => window.__amEscape ? window.__amEscape() : false) };
    await page.waitForTimeout(300);
    r.appEscapeOpen.closed = !(await isOpen());
    r.appEscapeOpen.msgs = await page.evaluate((n) => window.__am.slice(n).filter(m => m.type === 'key').map(m => 'key:' + m.key), n);
    r.appEscapeNone = { used: await page.evaluate(() => window.__amEscape ? window.__amEscape() : false) };
    // no pop-up: the page's Escape still asks the app to go back
    n = await page.evaluate(() => window.__am.length);
    await page.keyboard.press('Escape'); await page.waitForTimeout(300);
    r.pageEscapeNone = await page.evaluate((n) => window.__am.slice(n).filter(m => m.type === 'key').map(m => 'key:' + m.key), n);
    await ctx.close();
    // page 5's clip box: Escape closes it, nothing posted; __amEscape closes it too
    const c5 = await reader(did, '5', 'd');
    const openClip = () => c5.page.evaluate(() => { const a = document.querySelector('a[href="#clip-box"]'); a.scrollIntoView({ block: 'center', behavior: 'instant' }); a.click(); });
    const clipOpen = () => c5.page.evaluate(() => !document.getElementById('clip-box').hidden);
    await openClip(); await c5.page.waitForTimeout(800);
    n = await c5.page.evaluate(() => window.__am.length);
    await c5.page.keyboard.press('Escape'); await c5.page.waitForTimeout(400);
    r.clipPageEscape = { closed: !(await clipOpen()), msgs: await c5.page.evaluate((n) => window.__am.slice(n).filter(m => m.type === 'key').length, n) };
    await openClip(); await c5.page.waitForTimeout(800);
    r.clipAppEscape = { used: await c5.page.evaluate(() => window.__amEscape ? window.__amEscape() : false) };
    await c5.page.waitForTimeout(300); r.clipAppEscape.closed = !(await clipOpen());
    await c5.ctx.close();
    out.f6.push(r); console.log('f6', JSON.stringify(r));
  }
}
// F7: 7's verdict cards inside the book pop-up
if (parts.includes('f7')) {
  out.f7 = [];
  for (const did of devs((process.env.F7DEV || 'p320,p375,p390,p430,duoC,l852,l667,m320,m375,c744,c820,c1024,c1366,i1024,i1366,foldP').split(','))) for (const tx of TEXTS) {
    const { d, ctx, page } = await reader(did, '7', tx);
    const card = page.locator('article.card').nth(4);
    await card.scrollIntoViewIfNeeded(); await card.click(); await page.waitForTimeout(900);
    await page.evaluate(() => { const s = document.getElementById('secVerdicts'); s.scrollIntoView({ block: 'center', behavior: 'instant' }); });
    await page.waitForTimeout(300);
    const m = await page.evaluate(({ top, bottom }) => {
      const vw = document.documentElement.clientWidth, close = document.getElementById('modalClose').getBoundingClientRect();
      const vs = [...document.querySelectorAll('#modalVerdicts .verdict')];
      const bad = [];
      for (const v of vs) {
        const r = v.getBoundingClientRect();
        if (r.right > vw + 1 || r.left < -1) bad.push('card off screen ' + Math.round(r.left) + '-' + Math.round(r.right));
        for (const e of v.querySelectorAll('*')) { const q = e.getBoundingClientRect(); if (q.width && (q.right > r.right + 1 || q.left < r.left - 1)) bad.push('cut ' + e.tagName + '.' + e.className + ' ' + Math.round(q.left) + '-' + Math.round(q.right) + ' in ' + Math.round(r.left) + '-' + Math.round(r.right)); }
        if (r.width < 150) bad.push('narrow ' + Math.round(r.width));
        const nm = v.querySelector('.verdict-elder').getBoundingClientRect();
        if (nm.bottom > close.top && nm.top < close.bottom && nm.right > close.left && nm.left < close.right) bad.push('Close over name');
      }
      const dlg = document.querySelector('#modal .modal-dialog');
      const m = document.getElementById('modal');
      m.scrollTop = 1e6; dlg.scrollTop = 1e6;
      const last = vs[vs.length - 1].getBoundingClientRect();
      return { n: vs.length, widths: vs.map(v => Math.round(v.getBoundingClientRect().width)), bad: [...new Set(bad)].slice(0, 6), lastBottom: Math.round(last.bottom), limit: innerHeight - bottom + 16, ih: innerHeight };
    }, { top: d.top, bottom: d.bottom });
    if (shots && tx === 'xxxl') { await page.evaluate(() => { const s = document.getElementById('secVerdicts'); s.scrollIntoView({ block: 'start', behavior: 'instant' }); }); await page.waitForTimeout(200); await L.band(page, d.top); await page.screenshot({ path: `${D}shots/fix/f7__${did}__${tx}.png` }); }
    out.f7.push({ dev: did, text: tx, ...m }); console.log('f7', did, tx, JSON.stringify(m));
    await ctx.close();
  }
}
// F8: page 5's clipping sheet at the largest text
if (parts.includes('f8')) {
  out.f8 = [];
  for (const did of devs(['i1024', 'i1133', 'i1180', 'c1366', 'i1366', 'c1180', 'i820', 'p390'])) for (const tx of TEXTS) {
    const { d, ctx, page } = await reader(did, '5', tx);
    const m = await page.evaluate(() => {
      const f = document.getElementById('fig-clipping'); f.scrollIntoView({ block: 'start', behavior: 'instant' });
      const cs = getComputedStyle(f), fr = f.getBoundingClientRect();
      const inner = { l: fr.left + parseFloat(cs.borderLeftWidth), r: fr.right - parseFloat(cs.borderRightWidth) };
      const say = f.querySelector('.clip-say'), sr = say.getBoundingClientRect();
      // words past the paper's inner edge
      const g = document.createRange(); g.selectNodeContents(say);
      let past = 0; for (const q of g.getClientRects()) if (q.right > inner.r + 1) past++;
      const lines = new Set([...g.getClientRects()].map(q => Math.round(q.top))).size;
      return { sayW: Math.round(sr.width), lines, wordsPast: past, panel: getComputedStyle(f.querySelector('.clip-panel')).display, docSW: document.documentElement.scrollWidth, vw: innerWidth };
    });
    if (shots && tx === 'xxxl' && did === 'i1024') { await page.evaluate(() => { const f = document.getElementById('fig-clipping'); scrollBy({ top: f.getBoundingClientRect().top - 100, behavior: 'instant' }); }); await page.waitForTimeout(200); await page.screenshot({ path: `${D}shots/fix/f8__${did}__${tx}.png` }); }
    out.f8.push({ dev: did, text: tx, ...m }); console.log('f8', did, tx, JSON.stringify(m));
    await ctx.close();
  }
}
// F10: 6a's title against the bar and its frame
if (parts.includes('f10')) {
  out.f10 = [];
  for (const d of DEVICES) for (const tx of TEXTS) {
    const ctx = await L.context(b, { w: d.w, h: d.h, kind: d.kind }, null);
    const page = await L.open(ctx, pg('6a').url, 'reader', env(d), null, { settle: 400 });
    if (tx !== 'd') { await page.evaluate((f) => window.__amReceive({ v: 1, type: 'text', factor: f }), TX[tx]); }
    await page.evaluate(() => scrollTo({ top: 0, behavior: 'instant' })); await page.waitForTimeout(400);
    const m = await page.evaluate((top) => {
      const h = document.querySelector('h1'), fr = document.querySelector('.hero-frame'), plate = document.querySelector('.hero-plate'), img = document.querySelector('.hero-shot img');
      const hr = h.getBoundingClientRect(), frr = fr.getBoundingClientRect(), pr = plate.getBoundingClientRect(), ir = img.getBoundingClientRect();
      const spans = [...plate.querySelectorAll('span')].flatMap(e => [...e.getClientRects()]);
      const sideCut = Math.max(0, ...spans.map(q => Math.round(Math.max(q.right - innerWidth, -q.left))));
      return { sideCut, cutTop: Math.max(0, Math.round(frr.top - hr.top)), plateCut: Math.max(0, Math.round(frr.top - pr.top)), underBar: Math.max(0, Math.round(top - hr.top)), frameH: Math.round(frr.height), plateOverHouse: Math.max(0, Math.round(pr.bottom - (ir.top + ir.height * .5))) };
    }, d.top);
    if (shots && (m.cutTop || m.underBar || m.sideCut) || (shots && ['p320', 'l667'].includes(d.id))) { await L.band(page, d.top); await page.screenshot({ path: `${D}shots/fix/f10__${d.id}__${tx}.png` }); }
    out.f10.push({ dev: d.id, text: tx, ...m });
    if (m.cutTop || m.underBar || m.plateCut || m.sideCut || process.env.ALL) console.log('f10', d.id, tx, JSON.stringify(m));
    await ctx.close();
  }
  console.log('f10 cut states:', out.f10.filter(x => x.cutTop || x.underBar || x.plateCut || x.sideCut).length, 'of', out.f10.length);
}
// F11: the experiments' companion line: the space below it
if (parts.includes('f11')) {
  out.f11 = [];
  for (const p of PAGES.filter(p => p.kind === 'experiment')) for (const did of ['p390', 'i1024']) for (const tx of ['d', 'xxxl']) {
    const d = dv(did);
    const ctx = await L.context(b, { w: d.w, h: d.h - d.top, kind: d.kind }, null);
    const page = await L.open(ctx, p.url, 'experiment', null, null, { settle: 600, factor: TX[tx] });
    const m = await page.evaluate(() => {
      const e = document.querySelector('.am-belongs'); if (!e) return null;
      let nx = e.nextElementSibling; while (nx && !nx.getClientRects().length) nx = nx.nextElementSibling;
      const r = e.getBoundingClientRect(), nr = nx ? nx.getBoundingClientRect() : null;
      const rules = [...document.querySelectorAll('style')].filter(s => s.textContent.includes('.am-belongs')).map(s => s.sheet ? s.sheet.cssRules.length : -1);
      return { mb: getComputedStyle(e).marginBottom, gap: nr ? Math.round(nr.top - r.bottom) : null, rules };
    });
    out.f11.push({ page: p.id, dev: did, text: tx, ...m }); console.log('f11', p.id, did, tx, JSON.stringify(m));
    await ctx.close();
  }
}
// F12: 6b's "GPT-2 small, as downloaded" treemap
if (parts.includes('f12')) {
  out.f12 = [];
  for (const did of devs(['p320', 'p375', 'p390', 'p430', 'm320', 'm375', 'duoC', 'l667', 'l852', 'c744', 'c1024', 'i1024', 'i1366'])) for (const tx of TEXTS) {
    const { d, ctx, page } = await reader(did, '6b', tx);
    const m = await page.evaluate(() => {
      const box = document.querySelector('.pm-box'); box.scrollIntoView({ block: 'center', behavior: 'instant' });
      const vw = document.documentElement.clientWidth, bad = [];
      for (const r of box.querySelectorAll('.tm-r')) if (r.scrollHeight > r.clientHeight + 1 || r.scrollWidth > r.clientWidth + 1) bad.push('cut in ' + r.className.split(' ')[1] + ' ' + r.scrollHeight + '>' + r.clientHeight);
      for (const o of box.querySelectorAll('.tm-out')) { const q = o.getBoundingClientRect(); if (q.left < -1 || q.right > vw + 1) bad.push('label off screen ' + Math.round(q.left) + '-' + Math.round(q.right)); }
      const os = [...box.querySelectorAll('.tm-out')].map(o => o.getBoundingClientRect());
      if (os.length === 2 && os[0].bottom > os[1].top + 1 && os[0].right > os[1].left && os[1].right > os[0].left) bad.push('labels overlap');
      const tot = box.querySelector('.tm-total').getBoundingClientRect();
      if (os.some(q => q.bottom > tot.top + 1)) bad.push('label over total');
      return { bad, font: getComputedStyle(box.querySelector('.tm-name')).fontSize };
    });
    if (shots && tx === 'xxxl' && did === 'p320') { await page.waitForTimeout(200); await page.screenshot({ path: `${D}shots/fix/f12__${did}__${tx}.png` }); }
    out.f12.push({ dev: did, text: tx, ...m }); console.log('f12', did, tx, JSON.stringify(m));
    await ctx.close();
  }
}
// FW (step 5): what fitWide still catches. Each essay at every size at the larger text: the boxes it marks .am-wide
// (they scroll sideways inside themselves), and whether the page is wider than the screen.
if (parts.includes('fw')) {
  out.fw = [];
  const ids = (process.env.FWPAGES || '2a,2b,3,4,5,6a,6b,7,8,9,10,about,privacy').split(',');
  for (const id of ids) for (const d of DEVICES) for (const tx of TEXTS.filter(t => t !== 'd')) {
    const { ctx, page } = await reader(d.id, id, tx);
    await page.waitForTimeout(300);
    const m = await page.evaluate(() => {
      const ws = [...document.querySelectorAll('.am-wide')].map(e => (e.tagName.toLowerCase() + (e.id ? '#' + e.id : '') + (e.className && typeof e.className === 'string' ? '.' + e.className.trim().split(/\s+/).filter(c => !/^am-wide/.test(c)).slice(0, 2).join('.') : '')) + ' ' + Math.round(e.scrollWidth - e.clientWidth));
      return { wide: ws, docSW: document.documentElement.scrollWidth, vw: document.documentElement.clientWidth };
    });
    out.fw.push({ page: id, dev: d.id, text: tx, ...m });
    if (m.wide.length) console.log('fw', id, d.id, tx, JSON.stringify(m.wide));
    await ctx.close();
  }
  const n = out.fw.filter(x => x.wide.length).length;
  console.log('fw states with a box marked:', n, 'of', out.fw.length, '; boxes:', out.fw.reduce((a, x) => a + x.wide.length, 0));
}
fs.writeFileSync(D + 'data-fixprobe' + (process.env.ONLY ? '-' + parts.join('-') : '') + '.json', JSON.stringify(out, null, 1));
await b.close();
