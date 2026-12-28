// The work of layout-widths.mjs. Every page of the bundle opens in WebKit with the app's own layer on it and its rectangles
// are measured (measure.js); no pictures are compared. A page opens at its own text size, and the larger sizes are then set
// on the open page, as Settings does it: the largest in every window, all of them in a window with `every`. At each size the
// parts of the appendix are opened one after the other, and each is measured by itself.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { heldBack, launch, open, openPart, setText, site } from './harness.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const MEASURE = fs.readFileSync(path.join(HERE, 'measure.js'), 'utf8');
// What belongs on one edge, as [what, points beside it]: an essay's ending on its last heading, the rows of its appendix on both edges of that ending, the Canon's in the middle of the page, and in
// the experiments the links on the title or the text, and the film's strip on its label, 8 points or more inside its sheet.
const EDGES = () => {
  const seen = (q) => [...document.querySelectorAll(q)].filter((e) => e.getClientRects().length), box = (q) => seen(q)[0]?.getBoundingClientRect(), out = [];
  const same = (q, on) => { const a = box(q), b = box(on); out.push([q, a && b ? Math.abs(a.left - b.left) : 99]); };
  const end = box('nav.cr'), head = seen('h2').filter((e) => !e.closest('details, figure, nav, .modal, #site-menu, #share-panel')).pop();
  if (end && location.pathname.includes('ai-future-canon')) out.push(['nav.cr', Math.abs(end.left + end.right - document.documentElement.clientWidth) / 2]);
  else if (end) out.push(['nav.cr', head ? Math.abs(end.left - head.getBoundingClientRect().left) : 99]);
  // The rows of the appendix are as wide as that column, at both ends.
  const row = box('.apx2-row');
  if (row) out.push(['.apx2-row', end ? Math.max(Math.abs(row.left - end.left), Math.abs(row.right - end.right)) : 99]);
  if (location.pathname.includes('/c08-')) { same('.am-belongs', 'h1'); same('.expnav', 'h1'); }
  if (location.pathname.includes('/c09-')) {
    same('.tb-track', '.tb-row .label');
    const track = box('.tb-track'), sheet = box('.tb-sheet');
    out.push(['.tb-sheet', track && sheet ? 9.5 - Math.min(track.left - sheet.left, sheet.right - track.right) : 99]);        // 8 points of room, and the 1.5 that are let go
  }
  if (location.pathname.includes('/c03-')) {
    const was = document.body.classList.contains('revealed');
    document.body.classList.add('revealed'); same('.expnav', '.after'); document.body.classList.toggle('revealed', was);
  }
  return out;
};
// No link of a page leaves the app with the owner's number at Amazon, and the sentence about earning by it is not there. Looked at on
// the page as it is, on links that come or change while it is open (the list the unit tests of LinkRouter read too), and in every book of the
// Canon. [what is wrong, its words] for each fault. The address itself is never printed: the log is public.
const SHOPS = async (list) => {
  const out = [], tick = () => new Promise((f) => setTimeout(f, 0));
  const named = (a) => { const u = new URL(a.href, document.baseURI); return /(^|\.)(amazon|amzn)\./.test(u.hostname) && (/ref=/.test(u.pathname) || [...u.searchParams.keys()].some((k) => /^(tag|ref_?|link.*|asc.*|creative.*|camp)$/i.test(k))); };
  const look = (where) => document.querySelectorAll('a[href]').forEach((a) => { if (named(a)) out.push([where, a.textContent.trim()]); });
  look('a link of the page');
  for (const e of document.querySelectorAll('p, li, footer')) {
    if (/amazon associate|qualifying purchases/i.test(e.textContent)) out.push(['the sentence about earning', 'Amazon Associate']);
  }
  const box = document.body.appendChild(document.createElement('div')), old = box.appendChild(document.createElement('a'));
  for (const [i, [from, to]] of list.entries()) {
    box.insertAdjacentHTML('beforeend', `<p><a>${i}</a></p>`);
    const late = box.lastChild.firstChild;
    late.remove(); late.href = from; box.lastChild.append(late); old.href = from;
    await tick();
    for (const [a, how] of [[late, 'that came late'], [old, 'with a new address']]) if (a.getAttribute('href') !== to) out.push(['a link ' + how, 'row ' + (i + 1) + ' of shop-links.json']);
  }
  box.remove();
  const books = location.pathname.includes('ai-future-canon') ? [...document.querySelectorAll('.card[data-id]')] : [];
  let plain = 0;
  for (const b of books) {
    b.click();
    await tick();
    const buy = document.getElementById('modalBuy');
    if (/^https:\/\/www\.amazon\.com\/(dp\/[0-9X]{10}|s\?k=[^&]+)$/.test(buy.href)) plain++; else out.push(['a book of the Canon', b.querySelector('.book-title')?.textContent || b.dataset.id]);
    document.getElementById('modalClose').click();
    for (let i = 0; i < 100 && document.querySelector('#modal.open'); i++) await new Promise((f) => setTimeout(f, 20));
  }
  return { faults: out, books: books.length, plain };
};
const percent = (f) => Math.round(f * 100) + '%';

export async function layout(check, windows, { root, out, only }) {
  const started = Date.now(), s = site(root), offered = s.layer.sizes;
  const sizes = (window) => window.every ? offered : [1, offered[offered.length - 1]];
  const pages = only ? s.pages.filter((p) => only.includes(p.id)) : s.pages;
  if (only && pages.length !== only.length) throw new Error('--pages names a page that is not in the bundle. It has: ' + s.pages.map((p) => p.id).join(', '));
  // The app's layer is read before the browser starts: if a part of it cannot be found, the check says so once.
  for (const p of pages) p.kind === 'experiment' ? s.layer.experiment : s.layer.essay;
  // The longest pages first, so that no worker is left alone with one at the end.
  const weight = (p) => fs.statSync(path.join(root, s.files[p.url])).size;
  const jobs = [...pages].sort((a, b) => weight(b) - weight(a)).flatMap((page) => windows.map((window) => ({ page, window })));
  const planned = jobs.reduce((n, j) => n + sizes(j.window).length, 0), faults = [], seconds = {};
  let measured = 0, texts = 0, opened = 0, books = 0;
  const shops = JSON.parse(fs.readFileSync(path.join(root, 'AMCore/Tests/AMCoreTests/Fixtures/shop-links.json'), 'utf8')).links;
  const known = JSON.parse(fs.readFileSync(path.join(HERE, '../known-faults.json'), 'utf8')).filter((k) => k.check === check);
  fs.mkdirSync(out, { recursive: true });
  const shot = new Set();

  async function look(o, page, window, factor, base) {
    const r = await o.page.evaluate(MEASURE);
    if (!r.texts) r.faults.push({ kind: 'EMPTY', where: 'the page', words: 'no words were drawn', by: 0 });
    for (const n of o.notes.splice(0)) r.faults.push({ kind: n.split(' ')[0], where: 'the page', words: n.slice(n.indexOf(' ') + 1), by: 0 });
    // A drawing's labels stand on places set for the site's own letters, so they never grow with the text.
    if (base) r.labels.forEach(([words, size, where], i) => {
      if (base[i] && base[i][0] === words && base[i][1] && size > base[i][1] + .12) r.faults.push({ kind: 'GREW', where, words, by: Math.round((size - base[i][1]) * 10) / 10 });
    });
    // At its top a page begins under the app's bar: the room for it is the app's (Contract/reader.css), and no style of
    // the site may take it away. An experiment stands under a bar of the system's and needs none.
    if (page.kind !== 'experiment' && !base) {
      const top = await o.page.evaluate(() => {
        const h = [...document.querySelectorAll('h1')].find((e) => e.getBoundingClientRect().height > 0), g = document.createRange();
        if (!h || scrollY) return null;
        g.selectNodeContents(h);
        return g.getBoundingClientRect().top;
      });
      if (top === null) r.faults.push({ kind: 'BAR', where: 'h1', words: 'the page has no title at its top', by: 0 });
      else if (top < window.top) r.faults.push({ kind: 'BAR', where: 'h1', words: 'the title begins behind the bar', by: Math.round(window.top - top) });
    }
    // The site sizes the lettering of these drawings to match the captions. It may stand smaller where the column is
    // narrow, never larger.
    for (const f of await o.page.evaluate(() => [...document.querySelectorAll('figure svg.ff')].map((v) => {
      const t = v.querySelector('text'), c = v.closest('figure').querySelector('figcaption'), size = (e) => parseFloat(getComputedStyle(e).fontSize);
      return t && c ? { words: t.textContent.trim(), by: size(t) * v.getScreenCTM().a - size(c) } : { words: 'no lettering or no caption', by: 99 };
    }))) if (f.by > 1) r.faults.push({ kind: 'LETTERS', where: 'svg.ff', words: f.words, by: Math.round(f.by * 10) / 10 });
    if (page.at.endsWith('/c01-mirror-search.html')) {
      const b = await o.page.evaluate(() => {
        const e = document.querySelector('#p-intro.on #begin'), q = e && e.getBoundingClientRect();
        return q ? { top: q.top, over: q.bottom - innerHeight, hit: e.contains(document.elementFromPoint(q.x + q.width / 2, q.y + q.height / 2)) } : null;
      });
      if (!b) r.faults.push({ kind: 'BEGIN', where: '#begin', words: 'the Begin button is not on the page', by: 0 });
      else if (b.top < 0 || b.over > 1 || !b.hit) r.faults.push({ kind: 'BEGIN', where: '#begin', words: 'Begin cannot be pressed without a scroll', by: Math.round(b.over) });
    }
    for (const [where, by] of await o.page.evaluate(EDGES)) if (by > 1.5) r.faults.push({ kind: 'EDGE', where, words: 'its left edge', by: Math.round(by) });
    for (const f of r.faults) {
      const entry = { page: page.id, window: window.name, width: window.width, factor, ...f };
      faults.push(entry);
      const key = page.id + f.kind + f.where;
      if (f.box && !shot.has(key) && shot.size < 60) { shot.add(key); entry.shot = await picture(o.page, page, window, factor, f, shot.size); }
    }
    measured++; texts += r.texts;
    return r.labels;
  }

  // The parts of the appendix, each open while it is measured, with its frame inside the window.
  async function parts(o, page, window, factor, bases) {
    const n = await openPart(o, -1), labels = [];
    for (let k = 0; k < n; k++) {
      await openPart(o, k);
      const r = await o.page.evaluate(`(() => { const p = APX2M.parts[${k}]; window.__measureOnly = [p.row, ...p.blocks]; const r = ${MEASURE.replace(/^(\/\/.*\n)+/, '').trim()}; delete window.__measureOnly;
        const f = document.querySelector('.apx2-box').getBoundingClientRect(), by = Math.max(-f.left, f.right - document.documentElement.clientWidth);
        if (!p.open || r.texts < 4) r.faults.push({ kind: 'EMPTY', where: '#' + p.row.id, words: 'the open part draws no words', by: 0 });
        if (by > 0) r.faults.push({ kind: 'BOX', where: '.apx2-box', words: 'the frame round an open part', by });
        return r; })()`);
      const base = bases && bases[k];
      if (base) r.labels.forEach(([words, size, where], i) => {
        if (base[i] && base[i][0] === words && base[i][1] && size > base[i][1] + .12) r.faults.push({ kind: 'GREW', where, words, by: Math.round((size - base[i][1]) * 10) / 10 });
      });
      for (const f of r.faults) {
        const entry = { page: page.id, window: window.name, width: window.width, factor, ...f }, key = page.id + f.kind + f.where;
        faults.push(entry);
        if (f.box && !shot.has(key) && shot.size < 60) { shot.add(key); entry.shot = await picture(o.page, page, window, factor, f, shot.size); }
      }
      labels.push(r.labels); texts += r.texts; opened++;
    }
    await openPart(o, -1);
    return labels;
  }

  // A picture of the fault with the words' box drawn in red.
  async function picture(p, page, window, factor, f, n) {
    const file = `${check}-${String(n).padStart(2, '0')}-${page.id}-${window.width}-${percent(factor).slice(0, -1)}-${f.kind}.png`;
    await p.evaluate(([x, y, w, h]) => {
      const d = document.createElement('div');
      d.id = 'page-test-mark'; d.style.cssText = `position:absolute;left:${x - 2}px;top:${y - 2}px;width:${w}px;height:${h}px;outline:2px solid #d00;z-index:2147483647;pointer-events:none`;
      document.documentElement.append(d); scrollTo(0, Math.max(0, y - innerHeight / 2));
    }, f.box);
    await p.screenshot({ path: path.join(out, file) });
    await p.evaluate(() => { document.getElementById('page-test-mark').remove(); scrollTo(0, 0); });
    return file;
  }

  async function work(browser) {
    for (let job; (job = jobs.shift());) {
      const { page, window } = job, t = Date.now();
      // A known UNSTEADY page rests at a chance layout under Reduce Motion, so its faults there come and go. The cause is
      // the same in every run: it is looked for under Reduce Motion in the row's window, and the page is measured with ordinary
      // motion in all its windows. When the cause is gone, the row fails the check, and without the row the page is as all others.
      const motion = known.some((k) => k.kind === 'UNSTEADY' && k.page === page.id) ? 'no-preference' : 'reduce';
      const unsteady = known.find((k) => k.kind === 'UNSTEADY' && k.page === page.id && k.width === window.width);
      if (unsteady) {
        let o = null;
        try {
          o = await open(browser, s, page, window, 1);
          const by = await heldBack(o, unsteady.where);
          if (by < 0) throw new Error('the page has no ' + unsteady.where);
          if (by > 0) faults.push({ page: page.id, window: window.name, width: window.width, factor: 1, kind: 'UNSTEADY', where: unsteady.where, words: unsteady.words, by });
        } catch (e) {
          faults.push({ page: page.id, window: window.name, width: window.width, factor: 1, kind: 'FAILED', where: 'the page', words: String(e.message).split('\n')[0].slice(0, 300), by: 0 });
        } finally { if (o) await o.close(); }
      }
      let o = null, factor = 1;
      try {
        o = await open(browser, s, page, window, 1, motion);
        const base = await look(o, page, window, 1, null), bases = await parts(o, page, window, 1, null);
        for (factor of sizes(window).slice(1)) {
          await setText(o, page, factor);
          await look(o, page, window, factor, base);
          await parts(o, page, window, factor, bases);
        }
        if (window === windows[0]) {
          const r = await o.page.evaluate(SHOPS, shops);
          books += r.plain;
          if (page.at.includes('ai-future-canon') && !r.books) r.faults.push(['the Canon', 'no book was found on it']);
          for (const [where, words] of r.faults) faults.push({ page: page.id, window: window.name, width: window.width, factor: 1, kind: 'SHOP', where, words, by: 0 });
        }
      } catch (e) {
        faults.push({ page: page.id, window: window.name, width: window.width, factor, kind: 'FAILED', where: 'the page', words: String(e.message).split('\n')[0].slice(0, 300), by: 0 });
      } finally { if (o) await o.close(); }
      seconds[page.id] = (seconds[page.id] || 0) + (Date.now() - t) / 1000;
    }
  }

  const workers = Math.max(1, Math.min(4, os.availableParallelism())), browser = await launch();
  try { await Promise.all(Array.from({ length: workers }, () => work(browser))); } finally { await browser.close(); }

  // One line for one kind of fault in one part of a page, with its windows and sizes, its worst number and an example.
  const groups = new Map();
  // Faults that known-faults.json already holds are printed as KNOWN and do not fail the check: the same words in the same
  // part of the same page, at a width and a text size the row names, and no worse than its number there ("by": points, or
  // lines for a broken word). A row answers for one fault at each size, so a second one like it is new. One that is cured
  // fails the check, so that its row goes.
  const SLACK = 1.5;      // points a known fault may grow: the same machine measures the same, another one may round
  const same = (k, f) => k.page === f.page && k.kind === f.kind && k.where === f.where && k.words === f.words && k.width === f.width && String(f.factor) in k.by && f.by <= k.by[f.factor] + (k.kind === 'BROKEN' ? 0 : SLACK);
  const old = new Map();
  for (const f of faults) {
    const k = known.find((x) => same(x, f) && !(old.get(x) || new Set()).has(f.factor)), group = [f.page, f.kind, f.where.split(' > ')[0]].join('|');
    if (k) { old.set(k, (old.get(k) || new Set()).add(f.factor)); continue; }
    const g = groups.get(group) || { ...f, at: new Set(), all: new Set() };
    if (f.by > g.by) Object.assign(g, { where: f.where, words: f.words, by: f.by, shot: f.shot || g.shot });
    g.at.add(`${f.width} pt ${percent(f.factor)}`); g.all.add(f.where + f.words); g.shot = g.shot || f.shot; groups.set(group, g);
  }
  const order = Object.keys(SAYS), ranked = [...groups.values()].sort((a, b) => order.indexOf(a.kind) - order.indexOf(b.kind));
  const lines = ranked.slice(0, 40).map((g) => {
    const at = [...g.at];
    return `FAULT ${g.page}: ${SAYS[g.kind](g)} [${g.kind} ${g.where} "${g.words}"${g.all.size > 1 ? ` and ${g.all.size - 1} more there` : ''}] at ${at.slice(0, 6).join(', ')}${at.length > 6 ? ` and ${at.length - 6} more` : ''}${g.shot ? ' (' + g.shot + ')' : ''}`;
  });
  if (ranked.length > 40) lines.push(`FAULT and ${ranked.length - 40} more; all of them are in ${check}.json`);
  for (const k of known) {
    if (!/^\d{4}-\d\d-\d\d$/.test(k.date || '') || !k.seen || !Object.values(k.by || {}).length || Object.values(k.by).some((x) => typeof x !== 'number')) lines.push(`FAULT known-faults.json: the row of ${k.page} [${k.kind} ${k.where} "${k.words}"] needs its date, where it was seen and its size in points`);
    if (!pages.some((p) => p.id === k.page)) { if (!only) lines.push(`FAULT known-faults.json names the page ${k.page}, which is not in the bundle`); continue; }
    const seen = old.get(k), sizes = Object.keys(k.by).map(Number), gone = sizes.filter((f) => !seen || !seen.has(f));
    if (gone.length) lines.push(`FAULT ${k.page}: the known fault [${k.kind} ${k.where} "${k.words}"] is not there at ${k.width} pt ${gone.map(percent).join(', ')}. It is cured or it has grown: if it is cured, take it out of known-faults.json.`);
    else lines.unshift(`KNOWN ${k.page}: ${k.says} [${k.kind} ${k.where} "${k.words}"] at ${k.width} pt ${sizes.map((f) => `${percent(f)} by ${k.by[f]}`).join(', ')}. Since ${k.date}, ${k.seen}`);
  }
  if (measured < planned) lines.push(`FAULT ${planned - measured} of ${planned} measurements were not made; the reasons stand above.`);
  fs.writeFileSync(path.join(out, check + '.json'), JSON.stringify({ check, planned, measured, texts, seconds, faults }, null, 1));
  return {
    ok: !lines.some((l) => l.startsWith('FAULT')), lines,
    summary: `${pages.length} pages${only ? ' (a part, chosen by hand)' : ''}, ${windows.length} windows (${windows.map((w) => w.width).join(', ')}), text ${offered.map(percent).join(', ')}: ${measured} of ${planned} measured, ${opened} parts of the appendix opened, ${texts} pieces of text, ${groups.size} places with a fault, ${old.size} known, ${books} books with a plain link, ${Math.round((Date.now() - started) / 1000)} s with ${workers} at a time`,
  };
}

const SAYS = {
  SIDEWAYS: (g) => `a part of the page runs ${g.by} points past the side of the window`,
  OFFSCREEN: (g) => `words run ${g.by} points past the side of the window`,
  BOX: (g) => `a control or table stands ${g.by} points past the side of the window`,
  CUT: (g) => `words are cut by ${g.by} points`,
  OVER: (g) => `words are printed over other words, ${g.by} points of them`,
  BROKEN: (g) => `a word is broken over ${g.by} lines`,
  SPILL: (g) => `words run ${g.by} points out of their button`,
  GREW: (g) => `a drawing's label grew by ${g.by} points`,
  LETTERS: (g) => `the lettering of a drawing is ${g.by} points larger than its caption`,
  BEGIN: () => 'the first button is out of reach',
  BAR: (g) => `the page begins ${g.by} points too high, behind the app's bar`,
  EDGE: (g) => `a part stands ${g.by} points beside the edge it belongs on`,
  EMPTY: () => 'nothing is drawn',
  MISSING: () => 'a file the page asks for is not in the bundle',
  SCRIPT: () => 'a script stopped with an error',
  UNSTEADY: (g) => `under Reduce Motion a new height is held back by ${g.by} points, so the layout comes to rest by chance`,
  SHOP: () => "the owner's number at Amazon, or the sentence about earning by it, is in the app",
  RESTLESS: () => 'the layout never came to rest',
  FAILED: () => 'could not be measured',
};
