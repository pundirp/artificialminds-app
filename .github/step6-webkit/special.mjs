// Step 6 special checks: the Canon book pop-up with the elders' verdict cards at EVERY size and every text size
// (brief 3.9 and Part I), Escape as a keyboard key in the page and as the app's own key command (reader.js __amEscape),
// the toddler essay's Figure 9, the experiments' card row and their companion line. ONLY=canon,fig9,exp limits the parts.
// CANON_DEVS / CANON_TEXT narrow the canon part (the macOS confirmation job).
import * as L from './lib.mjs';
import { PAGES, DEVICES, TEXT } from './config.mjs';
import fs from 'node:fs';
const D = L.D;
fs.mkdirSync(D + 'shots/special', { recursive: true });
const dv = (id) => DEVICES.find(x => x.id === id);
const pg = (id) => PAGES.find(x => x.id === id);
const parts = (process.env.ONLY || 'canon,fig9,exp').split(',');
const b = await L.browser();
const out = { canon: [], canonWeb: [], fig9: [], expnav: [], belongs: [] };
const newLog = () => ({ notBundled: [], blocked: [], missing: [], console: [], errors: [], failed: [] });
const env = (d) => ({ text: 1, textMax: 1.35, insets: { top: d.top, bottom: d.bottom, side: 0 } });
const modalState = (page, d) => page.evaluate(({ top, bottom }) => {
  const m = document.getElementById('modal'), c = document.getElementById('modalClose');
  const ms = getComputedStyle(m), mr = m.getBoundingClientRect(), cr = c.getBoundingClientRect();
  const open = ms.display !== 'none' && ms.visibility !== 'hidden' && +ms.opacity > 0 && mr.height > 0;
  return { open, sy: Math.round(scrollY), closeTop: Math.round(cr.top) };
}, { top: d.top, bottom: d.bottom });

// 1. Canon: open a book card; verdict cards, portraits, Close, Escape, a tap outside, the place after
async function canonRun(did, tx, offline) {
  const d = dv(did), log = newLog();
  const ctx = await L.context(b, { w: d.w, h: d.h, kind: d.kind, offline }, log);
  const page = await L.open(ctx, pg('7').url, 'reader', env(d), log, { settle: 500 });
  const fx = TEXT.find(t => t.id === tx).f;
  if (fx !== 1) { await page.evaluate((f) => window.__amReceive({ v: 1, type: 'text', factor: f }), fx); await page.waitForTimeout(400); }
  const card = page.locator('article.card').nth(4);
  await card.scrollIntoViewIfNeeded();
  await page.waitForTimeout(300);
  const y0 = await page.evaluate(() => Math.round(scrollY));
  const cardTxt = await card.evaluate(e => e.innerText.replace(/\s+/g, ' ').trim().slice(0, 60));
  const n0 = await page.evaluate(() => window.__am.length);
  await card.click();
  await page.waitForTimeout(1200);
  const st = await page.evaluate(({ top, bottom }) => {
    const m = document.getElementById('modal'), c = document.getElementById('modalClose');
    const ms = getComputedStyle(m), mr = m.getBoundingClientRect(), cr = c.getBoundingClientRect();
    const hit = document.elementFromPoint(cr.left + cr.width / 2, cr.top + cr.height / 2);
    const dlg = m.querySelector('.modal-dialog'), dr = dlg.getBoundingClientRect();
    const vw = document.documentElement.clientWidth;
    const verdicts = [...m.querySelectorAll('#modalVerdicts .verdict')].map(v => {
      const im = v.querySelector('img.verdict-face'), r = v.getBoundingClientRect(), ir = im ? im.getBoundingClientRect() : null;
      const name = v.querySelector('.verdict-elder');
      return { elder: name ? name.textContent : null, img: im ? { loaded: im.complete && im.naturalWidth > 0, src: (im.currentSrc || im.src).replace(/^https:\/\/artificial-minds\.org/, ''), w: Math.round(ir.width), h: Math.round(ir.height), nat: im.naturalWidth + 'x' + im.naturalHeight } : null,
        x: Math.round(r.left), right: Math.round(r.right), w: Math.round(r.width), h: Math.round(r.height), sw: v.scrollWidth, cw: v.clientWidth, words: (v.querySelector('p') || {}).textContent ? v.querySelector('p').textContent.length : 0,
        // any piece of the card that runs past the card's own box (text cut by the card, S4-webkit-03)
        spill: [...v.querySelectorAll('*')].filter(e => { const q = e.getBoundingClientRect(); return q.width > 0 && (q.right > r.right + 1 || q.left < r.left - 1); }).map(e => e.tagName + '.' + String(e.className).slice(0, 16) + ':' + Math.round(e.getBoundingClientRect().right - r.right)).slice(0, 4),
        nameLines: name ? new Set([...(() => { const g = document.createRange(); g.selectNodeContents(name); return g.getClientRects(); })()].map(q => Math.round(q.top))).size : null };
    });
    const wide = [...m.querySelectorAll('*')].filter(e => { const q = e.getBoundingClientRect(); return q.width > 0 && q.height > 0 && (q.right > vw + 1 || q.left < -1) && getComputedStyle(e).visibility !== 'hidden'; }).map(e => e.tagName + '.' + String(e.className).slice(0, 20) + ':' + Math.round(e.getBoundingClientRect().left) + '-' + Math.round(e.getBoundingClientRect().right)).slice(0, 6);
    const sec = document.getElementById('secVerdicts');
    return { open: ms.display !== 'none' && ms.visibility !== 'hidden' && +ms.opacity > 0 && mr.height > 0,
      modal: { top: Math.round(mr.top), h: Math.round(mr.height), padTop: ms.paddingTop, overflowY: ms.overflowY, sh: m.scrollHeight, ch: m.clientHeight },
      dialog: { top: Math.round(dr.top), bottom: Math.round(dr.bottom), left: Math.round(dr.left), right: Math.round(dr.right), h: Math.round(dr.height), sh: dlg.scrollHeight, ch: dlg.clientHeight, sw: dlg.scrollWidth, cw: dlg.clientWidth, overflowY: getComputedStyle(dlg).overflowY },
      close: { x: Math.round(cr.left), y: Math.round(cr.top), w: Math.round(cr.width), h: Math.round(cr.height), hitIsClose: hit === c || c.contains(hit), clearOfBar: cr.top >= top, gapToBar: Math.round(cr.top - top) },
      verdicts, verdictsShown: sec ? getComputedStyle(sec).display !== 'none' : null, wide, vw,
      title: (document.getElementById('modalTitle') || {}).textContent, bodyOverflow: document.body.style.overflow };
  }, { top: d.top, bottom: d.bottom });
  st.msgsOnOpen = await page.evaluate((n0) => window.__am.slice(n0).map(m => m.type + (m.tap ? ':tap' : m.dir ? ':' + m.dir : '')), n0);
  const tag = `${did}__${tx}${offline ? '__offline' : ''}`;
  await L.band(page, d.top);
  if (SHOT12.includes(did) && tx !== 'xs') await page.screenshot({ scale: 'css', path: `${D}shots/special/canon-modal__${tag}.png` });
  // the verdict cards in view inside the pop-up
  await page.evaluate(() => { const s = document.getElementById('secVerdicts'); if (s) s.scrollIntoView({ block: 'center', behavior: 'instant' }); });
  await page.waitForTimeout(400);
  st.verdictsInView = await page.evaluate(({ top, bottom }) => [...document.querySelectorAll('#modalVerdicts .verdict')].map(v => { const r = v.getBoundingClientRect(); return { top: Math.round(r.top), bottom: Math.round(r.bottom), visible: r.bottom > top && r.top < innerHeight - bottom }; }), { top: d.top, bottom: d.bottom });
  st.closeWhileScrolled = await page.evaluate((top) => { const r = document.getElementById('modalClose').getBoundingClientRect(); return { y: Math.round(r.top), clearOfBar: r.top >= top, onScreen: r.bottom > 0 && r.top < innerHeight }; }, d.top);
  await page.screenshot({ scale: 'css', path: `${D}shots/special/canon-verdicts__${tag}.png` });
  await L.unband(page);
  if (offline) { out.canon.push({ dev: did, text: tx, offline, top: d.top, card: cardTxt, ...st, notBundled: [...new Set(log.notBundled)], errors: log.errors }); console.log('S6W', 'canon', tag, JSON.stringify({ open: st.open, verdicts: st.verdicts.map(v => v.img && v.img.loaded) })); await ctx.close(); return; }
  // a tap inside the pop-up (not on a link): does the page tell the app?
  const n1 = await page.evaluate(() => window.__am.length);
  await page.evaluate(() => { const t = document.querySelector('#modal .modal-dialog p, #modal .modal-dialog h2, #modal .modal-dialog'); t.click(); });
  st.tapInModal = await page.evaluate((n1) => window.__am.slice(n1).map(m => m.type + (m.tap ? ':tap' : '')), n1);
  // the pop-up's end: is the last line above the bottom inset?
  st.dialogEnd = await page.evaluate(({ bottom }) => { const m = document.getElementById('modal'); m.scrollTop = 1e6; const dlg = m.querySelector('.modal-dialog'); dlg.scrollTop = 1e6; const r = dlg.getBoundingClientRect(); return { bottom: Math.round(r.bottom), limit: innerHeight - bottom, mScroll: m.scrollHeight > m.clientHeight, dScroll: dlg.scrollHeight > dlg.clientHeight }; }, { bottom: d.bottom });
  if (SHOT12.includes(did) && tx === 'd') { await L.band(page, d.top); await page.screenshot({ scale: 'css', path: `${D}shots/special/canon-modal-end__${tag}.png` }); await L.unband(page); }
  // Close, as a finger: a real click at Close's centre
  await page.evaluate(() => { const m = document.getElementById('modal'); m.scrollTop = 0; m.querySelector('.modal-dialog').scrollTop = 0; });
  await page.waitForTimeout(200);
  const cb = await page.locator('#modalClose').boundingBox();
  if (cb) await page.mouse.click(cb.x + cb.width / 2, cb.y + cb.height / 2); else st.closeErr = 'no box';
  await page.waitForTimeout(500);
  const afterClose = await modalState(page, d);
  st.closedAfter = !afterClose.open; st.yAfterClose = afterClose.sy; st.y0 = y0;
  st.bodyOverflowAfter = await page.evaluate(() => document.body.style.overflow);

  // Escape 1, a key the page gets (WebKit's view holds the keys): the pop-up closes, and the reader must NOT be told to
  // go back (reader.js posts key:escape only when no pop-up was open, S4-webkit-02).
  await card.click().catch(() => {}); await page.waitForTimeout(700);
  const n2 = await page.evaluate(() => window.__am.length);
  await page.keyboard.press('Escape'); await page.waitForTimeout(500);
  const afterEsc = await modalState(page, d);
  st.escCloses = !afterEsc.open; st.yAfterEsc = afterEsc.sy;
  st.msgsOnEscape = await page.evaluate((n2) => window.__am.slice(n2).map(m => m.type + (m.key ? ':' + m.key : '')), n2);
  // Escape 2, the app's own key command: SiteWebView asks window.__amEscape() first; true means the page used the key
  // (the app stays), false means the app goes back.
  await card.click().catch(() => {}); await page.waitForTimeout(700);
  const n3 = await page.evaluate(() => window.__am.length);
  st.amEscapeOpen = await page.evaluate(() => window.__amEscape ? window.__amEscape() : 'missing'); await page.waitForTimeout(500);
  const afterAm = await modalState(page, d);
  st.amEscapeCloses = !afterAm.open; st.yAfterAmEscape = afterAm.sy;
  st.msgsOnAmEscape = await page.evaluate((n3) => window.__am.slice(n3).map(m => m.type + (m.key ? ':' + m.key : '')), n3);
  // Escape 3, with no pop-up open: the app's key command gets false (it goes back), and a key in the page posts key:escape.
  st.amEscapeNoPopup = await page.evaluate(() => window.__amEscape ? window.__amEscape() : 'missing');
  const n4 = await page.evaluate(() => window.__am.length);
  await page.keyboard.press('Escape'); await page.waitForTimeout(300);
  st.msgsOnEscapeNoPopup = await page.evaluate((n4) => window.__am.slice(n4).map(m => m.type + (m.key ? ':' + m.key : '')), n4);
  // a tap on the veil outside the book (where there is room)
  await card.click().catch(() => {}); await page.waitForTimeout(700);
  const outside = await page.evaluate(({ top }) => { const r = document.querySelector('#modal .modal-dialog').getBoundingClientRect(); const pts = [[8, Math.max(top + 8, r.top - 8)], [8, innerHeight - 8], [innerWidth - 8, innerHeight - 8]]; for (const [x, y] of pts) { if (x < r.left || x > r.right || y < r.top || y > r.bottom) return [x, y]; } return null; }, { top: d.top });
  if (outside) { await page.mouse.click(outside[0], outside[1]); await page.waitForTimeout(500); const a = await modalState(page, d); st.outsideCloses = !a.open; st.yAfterOutside = a.sy; } else st.outsideCloses = 'no room outside';
  out.canon.push({ dev: did, text: tx, offline: false, top: d.top, card: cardTxt, ...st, notBundled: [...new Set(log.notBundled)], errors: log.errors });
  console.log('S6W canon', tag, JSON.stringify({ open: st.open, close: st.close, verdicts: st.verdicts.map(v => (v.img && v.img.loaded) + '/' + v.w + '/' + v.right + (v.spill.length ? '/SPILL' : '')), vw: st.vw, closed: st.closedAfter, y: [y0, st.yAfterClose, st.yAfterEsc, st.yAfterAmEscape], esc: st.escCloses, escMsgs: st.msgsOnEscape, am: [st.amEscapeOpen, st.amEscapeCloses, st.msgsOnAmEscape, st.amEscapeNoPopup, st.msgsOnEscapeNoPopup], wide: st.wide, end: st.dialogEnd }));
  await ctx.close();
}
const SHOT12 = ['p320', 'p375', 'p390', 'p430', 'duoC', 'l852', 'm320', 'c744', 'c820', 'c1024', 'i1024', 'i1366'];
if (parts.includes('canon')) {
  const cdevs = process.env.CANON_DEVS ? process.env.CANON_DEVS.split(',') : DEVICES.map(x => x.id);
  const ctext = (process.env.CANON_TEXT || 'xs,d,xxxl').split(',');
  for (const did of cdevs) for (const tx of ctext) {
    try { await canonRun(did, tx, false); } catch (e) { console.log('S6W', 'canon fail', did, tx, e.message.slice(0, 200)); out.canon.push({ dev: did, text: tx, fatal: e.message.slice(0, 200) }); }
  }
  for (const did of ['p390', 'i1024']) { try { await canonRun(did, 'd', true); } catch (e) { console.log('S6W', 'canon offline fail', did, e.message.slice(0, 200)); } }
  // the website's own pop-up, for the look
  for (const did of ['p390', 'c1024', 'i1024']) {
    const d = dv(did), log = newLog();
    const ctx = await L.context(b, { w: d.w, h: d.h, kind: d.kind }, log);
    const page = await L.open(ctx, pg('7').url, 'web', null, log, { settle: 500 });
    const card = page.locator('article.card').nth(4);
    await card.scrollIntoViewIfNeeded(); await page.waitForTimeout(300); await card.click(); await page.waitForTimeout(1200);
    await page.screenshot({ scale: 'css', path: `${D}shots/special/canon-modal__${did}__web.png` });
    await page.evaluate(() => { const s = document.getElementById('secVerdicts'); if (s) s.scrollIntoView({ block: 'center', behavior: 'instant' }); });
    await page.waitForTimeout(400);
    await page.screenshot({ scale: 'css', path: `${D}shots/special/canon-verdicts__${did}__web.png` });
    out.canonWeb.push({ dev: did, faces: await page.evaluate(() => [...document.querySelectorAll('#modalVerdicts img.verdict-face')].map(i => i.complete && i.naturalWidth > 0)) });
    await ctx.close();
  }
}

// 2. Toddler essay Figure 9 (#fig-loops, redrawn at site b0ae0ab), reader at default and largest text, and the website
if (parts.includes('fig9')) {
  for (const did of ['p320', 'p375', 'p390', 'p430', 'duoC', 'l568', 'l852', 'foldP', 'm320', 'c744', 'c820', 'c1024', 'i1024', 'i1366']) {
    for (const mode of ['reader', 'web']) {
      for (const tx of mode === 'reader' ? ['d', 'xxxl'] : ['d']) {
        const d = dv(did), log = newLog();
        const ctx = await L.context(b, { w: d.w, h: d.h, kind: d.kind }, log);
        const page = await L.open(ctx, pg('3').url, mode, env(d), log, { settle: 500 });
        if (tx === 'xxxl') { await page.evaluate(() => window.__amReceive({ v: 1, type: 'text', factor: 1.35 })); await page.waitForTimeout(400); }
        const fig = await page.evaluate(() => {
          const f = document.getElementById('fig-loops') || [...document.querySelectorAll('figure')].find(f => /Figure\s*9\./.test(f.textContent));
          if (!f) return null;
          f.scrollIntoView({ block: 'start', behavior: 'instant' });
          const vw = document.documentElement.clientWidth;
          const R = (e) => { if (!e) return null; const r = e.getBoundingClientRect(); return { l: Math.round(r.left), r: Math.round(r.right), t: Math.round(r.top), b: Math.round(r.bottom), w: Math.round(r.width), h: Math.round(r.height) }; };
          const img = f.querySelector('img, svg'), frame = f.querySelector('.plate-frame'), cap = f.querySelector('figcaption'), take = f.querySelector('.fig-take');
          const ir = R(img), fr = R(frame);
          const over = [...f.querySelectorAll('*')].filter(e => { const q = e.getBoundingClientRect(); return q.width > 0 && (q.right > vw + 1 || q.left < -1); }).map(e => e.tagName + '.' + String(e.className).slice(0, 20)).slice(0, 5);
          const clipAnc = []; for (let a = img; a && a !== document.body; a = a.parentElement) { const s = getComputedStyle(a); if (/hidden|clip/.test(s.overflow + s.overflowX + s.overflowY)) { const q = a.getBoundingClientRect(); if (ir && (ir.l < q.left - 1 || ir.r > q.right + 1 || ir.t < q.top - 1 || ir.b > q.bottom + 1)) clipAnc.push(a.tagName + '.' + String(a.className).slice(0, 20)); } }
          const scrollers = [...f.querySelectorAll('*'), f].filter(e => /auto|scroll/.test(getComputedStyle(e).overflowX) && e.scrollWidth > e.clientWidth + 2).map(e => e.className + ':' + e.scrollWidth + '>' + e.clientWidth);
          return { id: f.id, vw, docSW: document.documentElement.scrollWidth, fig: R(f), img: ir, frame: fr, nat: img && img.naturalWidth ? img.naturalWidth + 'x' + img.naturalHeight : null, loaded: img && img.tagName === 'IMG' ? img.complete && img.naturalWidth > 0 : null,
            scale: img && img.naturalWidth ? +(ir.w / img.naturalWidth).toFixed(3) : null, cap: R(cap), capFont: cap ? getComputedStyle(cap).fontSize : null, take: take ? take.textContent.trim() : null, takeFont: take ? getComputedStyle(take).fontSize : null,
            over, clipAnc, scrollers, amWide: !!f.querySelector('.am-wide') || f.classList.contains('am-wide'), capText: cap ? cap.innerText.replace(/\s+/g, ' ').trim() : null };
        });
        if (fig) {
          await page.evaluate(() => scrollBy({ top: -120, behavior: 'instant' }));
          await page.waitForTimeout(300);
          if (mode === 'reader') await L.band(page, d.top);
          if (mode === 'reader' && tx === 'd') await page.screenshot({ scale: 'css', path: `${D}shots/special/fig9__${did}__${mode}__${tx}.png` });
          if (mode === 'reader') await L.unband(page);
          if (tx === 'xxxl' || mode === 'web') await page.locator('#fig-loops').screenshot({ scale: 'css', path: `${D}shots/special/fig9el__${did}__${mode}__${tx}.png` }).catch(e => console.log('S6W', 'el shot', e.message.slice(0, 80)));
        }
        out.fig9.push({ dev: did, mode, text: tx, fig, errors: log.errors, notBundled: [...new Set(log.notBundled)] });
        console.log('S6W', 'fig9', did, mode, tx, fig && JSON.stringify({ ...fig, capText: (fig.capText || '').length }));
        await ctx.close();
      }
    }
  }
}

// 3. The experiments: their card row, and the companion line under the title (its space below, main against the rule's intent)
if (parts.includes('exp')) {
  for (const p of PAGES.filter(p => p.kind === 'experiment')) {
    for (const did of ['p320', 'p390', 'c820', 'i1024']) {
      for (const tx of ['d', 'xxxl']) {
        if (tx === 'xxxl' && did !== 'p390' && did !== 'c820') continue;
        const d = dv(did), log = newLog();
        const vh = d.h - d.top - (d.bottom > 16 ? d.bottom - 16 : 0);
        const ctx = await L.context(b, { w: d.w, h: vh, kind: d.kind }, log);
        const page = await L.open(ctx, p.url, 'experiment', null, log, { settle: 600, factor: tx === 'xxxl' ? 1.35 : 1 });
        // the companion line: the margin below it as the app sets it, and the gap to what follows
        const bl = await page.evaluate(() => {
          const e = document.querySelector('.am-belongs'); if (!e) return null;
          let nx = e.nextElementSibling; while (nx && !nx.getClientRects().length) nx = nx.nextElementSibling;
          const r = e.getBoundingClientRect(), nr = nx ? nx.getBoundingClientRect() : null;
          const sheets = [...document.querySelectorAll('style')].filter(s => s.textContent.includes('.am-belongs'));
          const rules = sheets.map(s => s.sheet ? [...s.sheet.cssRules].map(r => r.selectorText) : []);
          return { text: e.innerText.trim(), mb: getComputedStyle(e).marginBottom, mt: getComputedStyle(e).marginTop, h: Math.round(r.height), top: Math.round(r.top + scrollY), next: nx ? nx.tagName + '.' + String(nx.className).slice(0, 30) : null, gap: nr ? Math.round(nr.top - r.bottom) : null, rules, link: e.querySelector('a') ? Math.round(e.querySelector('a').getBoundingClientRect().height) : null };
        });
        // the same with the rule the app's style means to add (.am-belongs { margin-bottom: .9em }), for comparison
        let blIntended = null;
        if (bl) {
          await page.screenshot({ scale: 'css', path: `${D}shots/special/exptop__${p.id}__${did}__${tx}.png` });
          blIntended = await page.evaluate(() => { const s = document.createElement('style'); s.id = '__intended'; s.textContent = '.am-belongs { margin-bottom: .9em !important; }'; document.head.appendChild(s); const e = document.querySelector('.am-belongs'); let nx = e.nextElementSibling; while (nx && !nx.getClientRects().length) nx = nx.nextElementSibling; const r = e.getBoundingClientRect(), nr = nx ? nx.getBoundingClientRect() : null; return { mb: getComputedStyle(e).marginBottom, gap: nr ? Math.round(nr.top - r.bottom) : null }; });
          await page.evaluate(() => document.getElementById('__intended').remove());
        }
        out.belongs.push({ page: p.id, dev: did, text: tx, ...bl, intended: blIntended });
        console.log('S6W', 'belongs', p.id, did, tx, JSON.stringify(bl && { text: bl.text, mb: bl.mb, gap: bl.gap, next: bl.next, rules: bl.rules }), JSON.stringify(blIntended));
        if (tx !== 'd') { await ctx.close(); continue; }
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
        await page.screenshot({ scale: 'css', path: `${D}shots/special/expnav__${p.id}__${did}.png` });
        if (st && st.scrollsSideways) { await page.evaluate(() => { document.querySelector('nav.expnav ol').scrollLeft = 1e5; }); await page.waitForTimeout(300); await page.screenshot({ scale: 'css', path: `${D}shots/special/expnav__${p.id}__${did}__end.png` }); }
        const chrome = await page.evaluate(() => [...document.querySelectorAll('.menu-open, #site-menu, .site-menu, #share-panel, .m2-share, .sp-end, .runhead, .topnav')].filter(e => { const r = e.getBoundingClientRect(); const s = getComputedStyle(e); return r.width > 0 && r.height > 0 && s.visibility !== 'hidden' && s.display !== 'none'; }).map(e => e.tagName + '.' + String(e.className).slice(0, 30) + '#' + e.id + '@' + Math.round(e.getBoundingClientRect().top + scrollY)));
        out.expnav.push({ page: p.id, dev: did, ...st, chrome, errors: log.errors });
        console.log('S6W', 'expnav', p.id, did, JSON.stringify({ ...st, cards: st && st.cards.length }), chrome.join(' '));
        await ctx.close();
      }
    }
  }
}
fs.writeFileSync(D + 'data-special' + (process.env.SUFFIX || (process.env.ONLY ? '-' + parts.join('-') : '')) + '.json', JSON.stringify(out, null, 1));
await b.close();
