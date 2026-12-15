// What changed on the site: Canon book pop-up, toddler Figure 11, the experiments' card row ("The five experiments").
import * as L from './lib.mjs';
import { PAGES, DEVICES } from './config.mjs';
import fs from 'node:fs';
const D = '/home/claude/blind/d4/';
fs.mkdirSync(D + 'shots/special', { recursive: true });
const dv = (id) => DEVICES.find(x => x.id === id);
const pg = (id) => PAGES.find(x => x.id === id);
const b = await L.browser();
const out = { canon: [], fig11: [], expnav: [] };
const newLog = () => ({ blocked: [], missing: [], console: [], errors: [], failed: [] });
const env = (d) => ({ text: 1, textMax: 1.35, insets: { top: d.top, bottom: d.bottom, side: 0 } });

// 1. Canon: open a book card, where is Close, can the reader get out
for (const did of ['p320', 'p390', 'p430', 'l852', 'c820', 'c1024', 'i1366']) {
  for (const tx of ['d', 'xxxl']) {
    if (tx === 'xxxl' && !['p390', 'c1024'].includes(did)) continue;
    const d = dv(did), log = newLog();
    const ctx = await L.context(b, { w: d.w, h: d.h, kind: d.kind }, log);
    const page = await L.open(ctx, pg('7').url, 'reader', env(d), log, { settle: 500 });
    if (tx === 'xxxl') await page.evaluate(() => window.__amReceive({ v: 1, type: 'text', factor: 1.35 }));
    const card = page.locator('article.card').nth(4);
    await card.scrollIntoViewIfNeeded();
    await page.waitForTimeout(300);
    const n0 = await page.evaluate(() => window.__am.length);
    await card.click();
    await page.waitForTimeout(700);
    const st = await page.evaluate(({ top, bottom }) => {
      const m = document.getElementById('modal'), c = document.getElementById('modalClose');
      const ms = getComputedStyle(m), mr = m.getBoundingClientRect(), cr = c.getBoundingClientRect();
      const hit = document.elementFromPoint(cr.left + cr.width / 2, cr.top + cr.height / 2);
      const dlg = m.querySelector('.modal-dialog'), dr = dlg.getBoundingClientRect();
      return { open: ms.display !== 'none' && ms.visibility !== 'hidden' && +ms.opacity > 0 && mr.height > 0, modal: { top: Math.round(mr.top), h: Math.round(mr.height), padTop: ms.paddingTop, pos: ms.position, overflowY: ms.overflowY },
        dialog: { top: Math.round(dr.top), bottom: Math.round(dr.bottom), h: Math.round(dr.height), sh: dlg.scrollHeight },
        close: { x: Math.round(cr.left), y: Math.round(cr.top), w: Math.round(cr.width), h: Math.round(cr.height), hitIsClose: hit === c || c.contains(hit), clearOfBar: cr.top >= top },
        bodyOverflow: getComputedStyle(document.body).overflow, htmlOverflow: getComputedStyle(document.documentElement).overflow, vh: innerHeight, bottomInset: bottom };
    }, { top: d.top, bottom: d.bottom });
    st.barsMsgs = await page.evaluate((n0) => window.__am.slice(n0).filter(m => m.type === 'bars'), n0);
    await L.band(page, d.top);
    await page.screenshot({ path: `${D}shots/special/canon-modal__${did}__${tx}.png` });
    await L.unband(page);
    // a tap inside the pop-up (not on a link): does the page tell the app (bars come back)?
    const n1 = await page.evaluate(() => window.__am.length);
    await page.evaluate(() => { const t = document.querySelector('#modal .modal-dialog p, #modal .modal-dialog h2, #modal .modal-dialog'); t.click(); });
    st.tapInModal = await page.evaluate((n1) => window.__am.slice(n1).map(m => m.type + (m.tap ? ':tap' : '')), n1);
    // the dialog's end: scroll the pop-up to its end, is the last line above the bottom inset?
    st.dialogEnd = await page.evaluate(({ bottom }) => { const m = document.getElementById('modal'); m.scrollTop = 1e6; const dlg = m.querySelector('.modal-dialog'); dlg.scrollTop = 1e6; const r = dlg.getBoundingClientRect(); return { bottom: Math.round(r.bottom), limit: innerHeight - bottom, mScroll: m.scrollHeight > m.clientHeight, dScroll: dlg.scrollHeight > dlg.clientHeight }; }, { bottom: d.bottom });
    await page.screenshot({ path: `${D}shots/special/canon-modal-end__${did}__${tx}.png` });
    // Close works?
    if (st.close.hitIsClose) { await page.click('#modalClose', { force: false, timeout: 3000 }).catch(e => st.closeErr = e.message.slice(0, 80)); }
    else await page.evaluate(() => document.getElementById('modalClose').click());
    await page.waitForTimeout(500);
    st.closedAfter = await page.evaluate(() => { const m = document.getElementById('modal'); const s = getComputedStyle(m); return s.display === 'none' || s.visibility === 'hidden' || +s.opacity === 0 || !m.classList.contains('open') && m.getBoundingClientRect().height === 0; });
    // Escape (hardware keyboard on iPad)
    await card.click().catch(() => {}); await page.waitForTimeout(400);
    await page.keyboard.press('Escape'); await page.waitForTimeout(400);
    st.escCloses = await page.evaluate(() => { const m = document.getElementById('modal'); const s = getComputedStyle(m); return s.display === 'none' || s.visibility === 'hidden' || +s.opacity === 0; });
    out.canon.push({ dev: did, text: tx, top: d.top, ...st, errors: log.errors });
    console.log('canon', did, tx, JSON.stringify(st).slice(0, 400));
    await ctx.close();
  }
}

// 2. Toddler essay Figure 11, app and website
for (const did of ['p320', 'p390', 'c820', 'c1024', 'i1024']) {
  for (const mode of ['reader', 'web']) {
    for (const tx of mode === 'reader' ? ['d', 'xxxl'] : ['d']) {
      const d = dv(did), log = newLog();
      const ctx = await L.context(b, { w: d.w, h: d.h, kind: d.kind }, log);
      const page = await L.open(ctx, pg('3').url, mode, env(d), log, { settle: 500 });
      if (tx === 'xxxl') { await page.evaluate(() => window.__amReceive({ v: 1, type: 'text', factor: 1.35 })); await page.waitForTimeout(300); }
      const fig = await page.evaluate(() => {
        const f = [...document.querySelectorAll('figure')].find(f => /Figure\s*11\b/.test(f.textContent));
        if (!f) return null;
        f.id = f.id || '__fig11'; f.scrollIntoView({ block: 'start', behavior: 'instant' });
        const r = f.getBoundingClientRect();
        const over = [...f.querySelectorAll('*')].filter(e => { const q = e.getBoundingClientRect(); return q.width > 0 && (q.right > document.documentElement.clientWidth + 1 || q.left < -1); }).length;
        const clipped = [...f.querySelectorAll('*')].filter(e => { const s = getComputedStyle(e); return (s.overflow.includes('hidden') || s.overflow.includes('clip')) && (e.scrollHeight > e.clientHeight + 2 || e.scrollWidth > e.clientWidth + 2) && e.clientHeight > 0; }).map(e => e.className).slice(0, 5);
        const scrollers = [...f.querySelectorAll('*')].filter(e => /auto|scroll/.test(getComputedStyle(e).overflowX) && e.scrollWidth > e.clientWidth + 2).map(e => e.className + ':' + e.scrollWidth + '>' + e.clientWidth);
        return { id: f.id, w: Math.round(r.width), h: Math.round(r.height), x: Math.round(r.left), over, clipped, scrollers, cls: f.className, amWide: !!f.querySelector('.am-wide') || f.classList.contains('am-wide'), text: f.innerText.replace(/\s+/g, ' ').slice(0, 2000) };
      });
      if (fig) {
        await page.evaluate(() => scrollBy({ top: -120, behavior: 'instant' }));
        await page.waitForTimeout(300);
        if (mode === 'reader') await L.band(page, d.top);
        await page.screenshot({ path: `${D}shots/special/fig11__${did}__${mode}__${tx}.png`, fullPage: false });
      }
      out.fig11.push({ dev: did, mode, text: tx, fig });
      console.log('fig11', did, mode, tx, fig && JSON.stringify({ ...fig, text: fig.text.length }));
      await ctx.close();
    }
  }
}

// 3. The experiments' card row
for (const p of PAGES.filter(p => p.kind === 'experiment')) {
  for (const did of ['p320', 'p390', 'c820', 'i1024']) {
    const d = dv(did), log = newLog();
    const vh = d.h - d.top - (d.bottom > 16 ? d.bottom - 16 : 0);
    const ctx = await L.context(b, { w: d.w, h: vh, kind: d.kind }, log);
    const page = await L.open(ctx, p.url, 'experiment', null, log, { settle: 600 });
    const st = await page.evaluate(() => {
      const nav = document.querySelector('nav.expnav'); if (!nav) return null;
      nav.scrollIntoView({ block: 'center', behavior: 'instant' });
      const ol = nav.querySelector('ol'); const s = getComputedStyle(ol);
      const here = nav.querySelector('.xc-here'); const hr = here ? here.getBoundingClientRect() : null;
      const cards = [...nav.querySelectorAll('.xc')].map(c => { const r = c.getBoundingClientRect(); return { t: c.innerText.replace(/\s+/g, ' ').trim().slice(0, 40), x: Math.round(r.left), w: Math.round(r.width), h: Math.round(r.height), a: c.tagName }; });
      const before = ol.scrollLeft; ol.scrollLeft = 1e5; const after = ol.scrollLeft; ol.scrollLeft = 0;
      const imgs = [...nav.querySelectorAll('img')].map(i => i.complete && i.naturalWidth > 0);
      return { ox: s.overflowX, sw: ol.scrollWidth, cw: ol.clientWidth, scrollsSideways: after > before, maxScroll: after, here: hr ? { x: Math.round(hr.left), right: Math.round(hr.right), visible: hr.right <= innerWidth && hr.left >= 0, txt: here.innerText.replace(/\s+/g, ' ').trim() } : null, cards, imgsLoaded: imgs.filter(Boolean).length + '/' + imgs.length, docSW: document.documentElement.scrollWidth, vw: innerWidth, title: (nav.querySelector('.t') || {}).textContent };
    });
    await page.waitForTimeout(600);
    await page.screenshot({ path: `${D}shots/special/expnav__${p.id}__${did}.png` });
    if (st && st.scrollsSideways) { await page.evaluate(() => { document.querySelector('nav.expnav ol').scrollLeft = 1e5; }); await page.waitForTimeout(300); await page.screenshot({ path: `${D}shots/special/expnav__${p.id}__${did}__end.png` }); }
    // the visible site chrome in the experiment (menu button, share)
    const chrome = await page.evaluate(() => [...document.querySelectorAll('.menu-open, #site-menu, .site-menu, #share-panel, .m2-share, .sp-end, .runhead, .topnav')].filter(e => { const r = e.getBoundingClientRect(); const s = getComputedStyle(e); return r.width > 0 && r.height > 0 && s.visibility !== 'hidden' && s.display !== 'none'; }).map(e => e.tagName + '.' + String(e.className).slice(0, 30) + '#' + e.id + '@' + Math.round(e.getBoundingClientRect().top + scrollY)));
    out.expnav.push({ page: p.id, dev: did, ...st, chrome, errors: log.errors });
    console.log('expnav', p.id, did, JSON.stringify({ ...st, cards: st && st.cards.length }), chrome.join(' '));
    await ctx.close();
  }
}
fs.writeFileSync(D + 'data-special.json', JSON.stringify(out, null, 1));
await b.close();
