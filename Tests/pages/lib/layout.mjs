// The work of layout-widths.mjs. Every page of the bundle opens in WebKit with the app's own layer on it and its rectangles
// are measured (measure.js); no pictures are compared. A page opens at its own text size, and the larger sizes are then set
// on the open page, as Settings does it: the largest in every window, all of them in a window with `every`. At each size the
// parts of the appendix are opened one after the other, and each is measured by itself. An experiment is played to its last screen
// (experiments.mjs), and each screen on the way is measured at its own size and at the largest.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { ROW, SCREENS } from './experiments.mjs';
import { heldBack, launch, open, openPart, setText, site } from './harness.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const MEASURE = fs.readFileSync(path.join(HERE, 'measure.js'), 'utf8');
// What belongs on one edge, as [what, points beside it]: an essay's ending on its last heading, the rows of its appendix on both edges of that ending, the Canon's in the middle of the page, and in
// the experiments the link to the essay on the name. The row of five has its own rule.
const EDGES = () => {
  const seen = (q) => [...document.querySelectorAll(q)].filter((e) => e.getClientRects().length), box = (q) => seen(q)[0]?.getBoundingClientRect(), out = [];
  const same = (q, on) => { const a = box(q), b = box(on); out.push([q, a && b ? Math.abs(a.left - b.left) : 99]); };
  const end = box('nav.cr'), head = seen('h2').filter((e) => !e.closest('details, figure, nav, .modal, #site-menu, #share-panel')).pop();
  if (end && location.pathname.includes('ai-future-canon')) out.push(['nav.cr', Math.abs(end.left + end.right - document.documentElement.clientWidth) / 2]);
  else if (end) out.push(['nav.cr', head ? Math.abs(end.left - head.getBoundingClientRect().left) : 99]);
  // The rows of the appendix are as wide as that column, at both ends.
  const row = box('.apx2-row');
  if (row && !document.querySelector('main.frame')) out.push(['.apx2-row', end ? Math.max(Math.abs(row.left - end.left), Math.abs(row.right - end.right)) : 99]);
  if (box('.exphead') && box('.am-belongs')) same('.am-belongs', '.exphead');
  // The row of five: on the buttons over it at the end of an experiment, and in the essay on both edges of its Contents, whose row it stands under.
  const five = seen('.five li'), toc = !document.querySelector('main.frame') && box('nav.contents');
  if (five.length && !toc) same('.five', '.end');
  else if (five.length || /\/can-artificial-minds-feel\.html$/.test(location.pathname)) { const at = five.map((e) => e.getBoundingClientRect()), under = Math.min(...at.map((r) => r.top)) - toc.bottom;
    out.push(['.five', five.length === 5 && under > 0 && under < 120 ? Math.max(Math.abs(Math.min(...at.map((r) => r.left)) - toc.left), Math.abs(Math.max(...at.map((r) => r.right)) - toc.right)) : 99]); }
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
  const screensIn = ({ page, window }) => (window.play && SCREENS[page.id]) || [];
  const planned = jobs.reduce((n, j) => n + sizes(j.window).length + screensIn(j).length * 2, 0), faults = [], seconds = {};
  let measured = 0, texts = 0, opened = 0, books = 0, screens = 0;
  const shops = JSON.parse(fs.readFileSync(path.join(root, 'AMCore/Tests/AMCoreTests/Fixtures/shop-links.json'), 'utf8')).links;
  const search = Object.groupBy(JSON.parse(fs.readFileSync(path.join(root, 'Starter/search-index.json'), 'utf8')).pieces, (p) => p.id);
  const known = JSON.parse(fs.readFileSync(path.join(HERE, '../known-faults.json'), 'utf8')).filter((k) => k.check === check);
  fs.mkdirSync(out, { recursive: true });
  const shot = new Set();

  async function look(o, page, window, factor, base, screen) {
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
    if (page.kind === 'experiment') {
      // What a reader touches first is in sight at once: Start, the first red word, the knob of the black line. With the largest text in
      // the two lowest windows it may take a scroll.
      const b = screen || (factor > 1.2 && window.height < 500) ? undefined : await o.page.evaluate(() => {
        const e = ['#first .am-soft', '#start', '.tile', '#black .knob'].map((q) => document.querySelector(q)).find((x) => x && x.checkVisibility()), q = e && e.getBoundingClientRect();
        return q ? { top: q.top, over: q.bottom - innerHeight } : null;
      });
      if (b === null) r.faults.push({ kind: 'BEGIN', where: 'the first screen', words: 'nothing to begin with is on the page', by: 0 });
      else if (b && (b.top < 0 || b.over > 1)) r.faults.push({ kind: 'BEGIN', where: 'the first screen', words: 'what a reader touches first is out of sight', by: Math.round(b.over) });
      // Search opens an experiment as a new reader finds it, so each of its lines has to stand on the first screen.
      if (!screen && factor === 1) {
        const lines = search[page.id].flatMap((p) => [...p.h, ...p.s]).map(([words]) => words);
        if (!lines.length) r.faults.push({ kind: 'SEARCH', where: 'search-index.json', words: 'no line of it', by: 0 });
        for (const words of await o.page.evaluate((lines) => { const flat = (s) => s.replace(/\s+/g, ' '), has = flat(document.body.innerText); return lines.filter((l) => !has.includes(flat(l))); }, lines)) r.faults.push({ kind: 'SEARCH', where: 'the first screen', words, by: 0 });
      }
      const row = await o.page.evaluate(ROW, window.bottom);
      const way = SCREENS[page.id] || [], runs = screen && screen !== way[way.length - 1].name;      // every screen on the way but the last
      if (runs && row === null) r.faults.push({ kind: 'ROWLESS', where: '.ways', words: 'no last row of buttons', by: 0 });
      else if (row > 1) r.faults.push({ kind: 'ROW', where: '.ways', words: 'the last row of buttons', by: Math.round(row) });
    }
    for (const [where, by] of await o.page.evaluate(EDGES)) if (by > 1.5) r.faults.push({ kind: 'EDGE', where, words: 'its left edge', by: Math.round(by) });
    for (const f of r.faults) {
      const entry = { page: page.id, window: window.name, width: window.width, factor, ...f, ...(screen && { screen }) };
      faults.push(entry);
      const key = page.id + (screen || '') + f.kind + f.where;
      if (f.box && !shot.has(key) && shot.size < 60) { shot.add(key); entry.shot = await picture(o.page, page, window, factor, f, shot.size); }
    }
    measured++; texts += r.texts;
    return r.labels;
  }

  // The parts of the appendix, each open while it is measured, with its frame inside the window.
  async function parts(o, page, window, factor, bases, screen) {
    // An experiment keeps its appendix for its last screen.
    const n = await o.page.evaluate(() => { const e = document.querySelector('.apx2-row'); return !e || e.checkVisibility(); }) ? await openPart(o, -1) : 0, labels = [];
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
        const entry = { page: page.id, window: window.name, width: window.width, factor, ...f, ...(screen && { screen }) }, key = page.id + f.kind + f.where;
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
        for (const { name, there, go } of screensIn(job)) {
          await setText(o, page, factor = 1);
          await go(o.page);
          await setText(o, page, 1);      // changes nothing, and waits until the page is at rest
          if (!await o.page.locator(there).first().isVisible()) throw new Error(`${name} does not come: ${there} is not to be seen`);
          const first = await look(o, page, window, 1, null, name), opened = await parts(o, page, window, 1, null, name);
          // At its own size and at the largest: each step in between would take as long again.
          for (factor of offered.slice(-1)) { await setText(o, page, factor); await look(o, page, window, factor, first, name); await parts(o, page, window, factor, opened, name); }
          screens++;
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
    const k = known.find((x) => same(x, f) && !(old.get(x) || new Set()).has(f.factor)), group = [f.page, f.screen, f.kind, f.where.split(' > ')[0]].join('|');
    if (k) { old.set(k, (old.get(k) || new Set()).add(f.factor)); continue; }
    const g = groups.get(group) || { ...f, at: new Set(), all: new Set() };
    if (f.by > g.by) Object.assign(g, { where: f.where, words: f.words, by: f.by, shot: f.shot || g.shot });
    g.at.add(`${f.width} pt ${percent(f.factor)}`); g.all.add(f.where + f.words); g.shot = g.shot || f.shot; groups.set(group, g);
  }
  const order = Object.keys(SAYS), ranked = [...groups.values()].sort((a, b) => order.indexOf(a.kind) - order.indexOf(b.kind));
  const lines = ranked.slice(0, 40).map((g) => {
    const at = [...g.at];
    return `FAULT ${g.page}${g.screen ? ', ' + g.screen : ''}: ${SAYS[g.kind](g)} [${g.kind} ${g.where} "${g.words}"${g.all.size > 1 ? ` and ${g.all.size - 1} more there` : ''}] at ${at.slice(0, 6).join(', ')}${at.length > 6 ? ` and ${at.length - 6} more` : ''}${g.shot ? ' (' + g.shot + ')' : ''}`;
  });
  if (ranked.length > 40) lines.push(`FAULT and ${ranked.length - 40} more; all of them are in ${check}.json`);
  for (const k of known) {
    if (!/^\d{4}-\d\d-\d\d$/.test(k.date || '') || !k.seen || !Object.values(k.by || {}).length || Object.values(k.by).some((x) => typeof x !== 'number')) lines.push(`FAULT known-faults.json: the row of ${k.page} [${k.kind} ${k.where} "${k.words}"] needs its date, where it was seen and its size in points`);
    if (!pages.some((p) => p.id === k.page)) { if (!only) lines.push(`FAULT known-faults.json names the page ${k.page}, which is not in the bundle`); continue; }
    const seen = old.get(k), sizes = Object.keys(k.by).map(Number), gone = sizes.filter((f) => !seen || !seen.has(f));
    if (gone.length) lines.push(`FAULT ${k.page}: the known fault [${k.kind} ${k.where} "${k.words}"] is not there at ${k.width} pt ${gone.map(percent).join(', ')}. It is cured or it has grown: if it is cured, take it out of known-faults.json.`);
    else lines.unshift(`KNOWN ${k.page}: ${k.says} [${k.kind} ${k.where} "${k.words}"] at ${k.width} pt ${sizes.map((f) => `${percent(f)} by ${k.by[f]}`).join(', ')}. Since ${k.date}, ${k.seen}`);
  }
  // An experiment that this check cannot play would be measured at its first screen alone, and nobody would hear of it.
  for (const p of pages) if (p.kind === 'experiment' && !(SCREENS[p.id] || []).length) lines.push(`FAULT ${p.id}: this check does not know the way through this experiment. Give it a row in Tests/pages/lib/experiments.mjs.`);
  if (!only) for (const id of Object.keys(SCREENS)) if (!pages.some((p) => p.id === id && p.kind === 'experiment')) lines.push(`FAULT Tests/pages/lib/experiments.mjs knows the way through ${id}, which is no experiment of the bundle`);
  if (measured < planned) lines.push(`FAULT ${planned - measured} of ${planned} measurements were not made; the reasons stand above.`);
  fs.writeFileSync(path.join(out, check + '.json'), JSON.stringify({ check, planned, measured, texts, seconds, faults }, null, 1));
  return {
    ok: !lines.some((l) => l.startsWith('FAULT')), lines,
    summary: `${pages.length} pages${only ? ' (a part, chosen by hand)' : ''}, ${windows.length} windows (${windows.map((w) => w.width).join(', ')}), text ${offered.map(percent).join(', ')}: ${measured} of ${planned} measured, ${screens} screens of the experiments played, ${opened} parts of the appendix opened, ${texts} pieces of text, ${groups.size} places with a fault, ${old.size} known, ${books} books with a plain link, ${Math.round((Date.now() - started) / 1000)} s with ${workers} at a time`,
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
  BEGIN: () => 'the first thing to touch is out of sight',
  ROW: (g) => `the last row of a running experiment stands ${g.by} points too low for the home indicator`,
  BAR: (g) => `the page begins ${g.by} points too high, behind the app's bar`,
  SEARCH: (g) => `Search finds a line that its reader does not see: "${g.words}"`,
  ROWLESS: () => 'an experiment that is being played does not say that it runs, so the app cannot keep its last buttons above the home indicator',
  EDGE: (g) => `a part stands ${g.by} points beside the edge it belongs on`,
  EMPTY: () => 'nothing is drawn',
  MISSING: () => 'a file the page asks for is not in the bundle',
  SCRIPT: () => 'a script stopped with an error',
  UNSTEADY: (g) => `under Reduce Motion a new height is held back by ${g.by} points, so the layout comes to rest by chance`,
  SHOP: () => "the owner's number at Amazon, or the sentence about earning by it, is in the app",
  RESTLESS: () => 'the layout never came to rest',
  FAILED: () => 'could not be measured',
};
