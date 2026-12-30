// The appendix of each essay that has one, as the app shows it: closed under the essay as a list of rows, with the website's own
// fold. In WebKit with the app's layer on the page, on an iPhone SE and on an iPad, by a finger's tap:
//   closed    every part stands behind its row, 44 points high or more, on the text's column, and the list is short
//   open      a tap opens the part in place inside its frame, alone, and the row stays under the finger
//   the bar   the website's slim bar hangs from the foot of the app's bar and follows it, clear of a small window's
//             own buttons, and its X brings the row back
//   Contents  each chapter and each numbered section lands with its top under the app's bar and is the one marked
//   the ways  a row of Contents, a search result and a link in the essay open the part and land clear of the bars, and
//             "Back to the essay" returns to the line; a number that opens a note leaves the page alone
//   the place an open part changes neither the essay's place nor its share, and a turn keeps the line. A look into
//             the appendix from the middle of the essay moves no place and finishes nothing, also once the part is closed,
//             by the word "Appendix" too, and with turns in the middle of a swipe. Who reads on to the end finishes the essay
//   Escape    closes the part first, and goes back only when none is open
//   the end   one red square stands after the essay's last word. Three dots become it, it gives once as they meet and stands still at
//             1.9 seconds, with its foot on the line. The essay on Aldous Finch, which has no appendix, ends so too
//   the press a tap that is over at once still shows: the words of a closed row and of Share this article, and the face of a button, give and come back.
//             An open row closes without it, and nothing stays pressed. So does a tap on a row or a button that keeps the page busy for 0.4 seconds
//   node Tests/pages/appendix.mjs [page id ...]       exits 1 when it finds a fault
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { contents, launch, open, setText, site } from './lib/harness.mjs';

const SIZES = [{ name: 'iPhone SE', width: 375, height: 667, top: 64, bottom: 16, clock: 20, scale: 1 }, { name: 'iPad', width: 1024, height: 1290, top: 86, bottom: 36, clock: 42, scale: 1 }];
const MARK = /<p[^>]* class="[^"]*am-last/;
const root = path.resolve(fileURLToPath(new URL('../..', import.meta.url))), only = process.argv.slice(2);

// Runs in the page once: what the steps below ask of it.
const HELP = () => {
  const wait = (ms) => new Promise((f) => setTimeout(f, ms)), frames = async () => { for (let i = 0; i < 2; i++) await new Promise((f) => requestAnimationFrame(f)); };
  const parts = () => APX2M.parts, top = (e) => e.getBoundingClientRect().top, finger = () => dispatchEvent(new WheelEvent('wheel'));      // the reader's own scroll begins
  const place = () => window.__am.filter((m) => m.type === 'place').pop();
  // Until the page has stood still for three looks: a busy machine draws a frame late.
  async function rest() { let y = NaN, h = 0, n = 0; for (let i = 0; i < 80 && n < 3; i++) { await frames(); await wait(15); const Y = scrollY, H = document.documentElement.scrollHeight; n = Y === y && H === h ? n + 1 : 0; y = Y; h = H; } await wait(160); }
  // The block a reader sees at a height of the screen, and whether the words of an element are uncovered there.
  const blockAt = (y) => document.elementsFromPoint(innerWidth / 2, y).map((e) => e.closest('p, li, td, dt, dd, h3, h4')).find((e) => e && !e.closest('[data-apx2-ui]'));
  function clear(e) { const w = document.createTreeWalker(e, NodeFilter.SHOW_TEXT), g = document.createRange(); let n; while ((n = w.nextNode()) && !n.data.trim()); g.selectNodeContents(n); const r = g.getClientRects()[0], on = document.elementFromPoint(r.left + Math.min(4, r.width / 2), r.top + r.height / 2); return !!on && (e.contains(on) || on.contains(e)); }
  function state() {
    const bar = document.querySelector('.apx2-bar'), b = bar.getBoundingClientRect(), frame = document.querySelector('.apx2-box'), f = frame.getBoundingClientRect();
    return { open: parts().filter((p) => p.btn.getAttribute('aria-expanded') === 'true').map((p) => p.row.id), drawn: parts().filter((p) => p.blocks.some((e) => e.getBoundingClientRect().height > 0)).map((p) => p.row.id),
      rows: parts().map((p) => { const r = p.btn.getBoundingClientRect(); return { top: r.top, high: r.height, left: r.left, right: r.right, size: parseFloat(getComputedStyle(p.btn).fontSize), red: getComputedStyle(p.btn.querySelector('.apx2-x')).color }; }),
      bar: bar.hidden ? null : { top: b.top, bottom: b.bottom, words: Math.min(...[...bar.querySelectorAll('.apx2-bl, .apx2-bt')].filter((e) => e.offsetWidth).map((e) => e.getBoundingClientRect().left)), cross: bar.querySelector('.apx2-x').getBoundingClientRect().right },
      column: (({ left, right }) => ({ left, right }))(document.querySelector('nav.cr').getBoundingClientRect()), head: (() => { const g = document.createRange(); g.selectNodeContents(document.querySelector('[data-apx2-head]') || document.querySelector('.apx2-zh')); const r = g.getBoundingClientRect(); return { left: r.left, gap: top(parts()[0].row) - r.bottom }; })(), frame: frame.hidden ? null : { left: f.left, right: f.right, top: f.top, bottom: f.bottom }, y: scrollY, wide: document.documentElement.clientWidth, high: innerHeight };
  }
  // A swipe that is still gliding when the window changes: the page then has a place to work out, and the new layout stands at the
  // old offset. The glide goes on until the new width is there, so that this moment comes every time. T.glided is how far it went.
  async function glide() { const wide = document.documentElement.clientWidth, y = scrollY; finger(); scrollBy(0, 4); (function on() { if (document.documentElement.clientWidth === wide) { scrollBy(0, 2); T.glided = scrollY - y; requestAnimationFrame(on); } })(); for (let i = 0; i < 3; i++) await frames(); }
  const said = () => { const all = window.__am.filter((m) => m.type === 'place').map((m) => [m.inBack, m.atEnd]); window.__am.length = 0; return all; };
  window.T = { wait, frames, parts, top, finger, place, rest, blockAt, clear, state, glide, said };
};

// The end mark at moments of its own time: the script's clock is stopped and set by hand. One tap, and then the boxes of the square's three
// parts and of the whole square, in shares of the square at rest, from its middle and its foot.
const END = async (moments) => {
  const marks = document.querySelectorAll('.am-ink-end'), b = marks[0], p = b && b.closest('p');
  if (!b) return { marks: 0 };
  const real = [performance.now, requestAnimationFrame, cancelAnimationFrame];
  let now = 0, id = 0, waits = new Map();
  performance.now = () => now; window.requestAnimationFrame = (f) => { waits.set(++id, f); return id; }; window.cancelAnimationFrame = (i) => waits.delete(i);
  b.scrollIntoView({ block: 'center', behavior: 'instant' });
  await new Promise((f) => setTimeout(f, 150));
  const paper = getComputedStyle(p, '::after').content, home = b.getBoundingClientRect();
  const seen = () => [...b.querySelectorAll('rect')].filter((r) => r.style.opacity !== '0').map((r) => { const q = r.getBoundingClientRect(); return { x: (q.left + q.width / 2 - home.left) / home.width, foot: (q.bottom - home.top) / home.height, wide: q.width / home.width, high: q.height / home.height }; });
  b.click();
  const at = moments.map((t) => { now = t; const all = [...waits.values()]; waits.clear(); all.forEach((f) => f(t)); return seen(); });
  performance.now = real[0]; window.requestAnimationFrame = real[1]; window.cancelAnimationFrame = real[2];
  waits.forEach((f) => requestAnimationFrame(f));      // the page's own scripts asked for some of them
  return { marks: marks.length, paper, at };
};
async function ending(page, fault) {
  // The page was opened with Reduce Motion, where the square stands alone. It hears of the change at once.
  const still = await page.evaluate(() => { const b = document.querySelector('.am-ink-end'), p = document.querySelector('p.am-last'); return [!!b && b.getClientRects().length, getComputedStyle(p, '::after').content !== 'none']; });
  if (still[0] || !still[1]) fault(`with Reduce Motion the end mark is not the square alone: ${still}`);
  await page.emulateMedia({ reducedMotion: 'no-preference' });
  const r = await page.evaluate(END, [0, 1100, 1696, 1796, 1900, 2600]);
  if (r.marks !== 1 || r.paper !== 'none') return fault(`the essay ends in ${r.marks} moving marks, and beside them ${r.paper}`);
  const [, three, low, tall, rest, later] = r.at, near = (a, b) => Math.abs(a - b) < .02, is = (all, wide, high) => all.length === 1 && near(all[0].x, .5) && near(all[0].foot, 1) && near(all[0].wide, wide) && near(all[0].high, high);
  if (three.length !== 3 || !(three[1].x - three[0].x > .8 && three[2].x - three[1].x > .8)) fault(`at 1.1 seconds the end mark has no three dots: ${JSON.stringify(three)}`);
  if (!is(low, 1.21, .79)) fault(`as the dots meet the square does not give: ${JSON.stringify(low)}, and not 1.21 wide and .79 high on its foot`);
  if (!is(tall, .925, 1.075)) fault(`the square does not spring back: ${JSON.stringify(tall)}, and not .925 wide and 1.075 high on its foot`);
  if (!is(rest, 1, 1) || !is(later, 1, 1)) fault(`at 1.9 seconds the square is not at rest: ${JSON.stringify(rest)}, and later ${JSON.stringify(later)}`);
}

// A finger that is gone at once, on the first of these: how far down its words or its face went, how it stood after that, and what it did.
// Beside that, in ms after the finger came: when the press began and ended (the class am-held), when the first picture came, and the
// longest time without one. So a red line tells a press that never came from one that no picture showed.
async function press(page, selector, busy = 0) {
  const e = page.locator(selector).first();
  await e.evaluate(async (e, busy) => {
    e.scrollIntoView({ block: 'center', behavior: 'instant' }); await T.rest();
    window.__am.length = 0;
    if (busy) addEventListener('click', () => { const t = performance.now(); while (performance.now() - t < busy); }, { once: true });
    const words = e.querySelector('.am-press'), film = window.__film = { least: 1, opened: e.getAttribute('aria-expanded'), on: true, press: [], drawn: [] };
    addEventListener('pointerdown', () => { film.came = performance.now(); }, { capture: true, once: true });
    film.eye = new MutationObserver(() => { if (e.classList.contains('am-held') === !(film.press.length % 2)) film.press.push(performance.now()); });
    film.eye.observe(e, { attributes: true, attributeFilter: ['class'] });
    (function look() {
      const m = words ? getComputedStyle(words).transform : e.style.getPropertyValue('--am-face-motion'), all = /\(([^)]*)\)/.exec(m);
      const now = all ? +all[1].split(',')[words ? 0 : 1] : 1;
      film.least = Math.min(film.least, now); film.now = now; film.held = document.querySelectorAll('.am-held').length;
      if (film.came) film.drawn.push(performance.now());
      if (film.on) requestAnimationFrame(look);
    })();
  }, busy);
  await e.tap();
  await page.waitForTimeout(900 + busy);
  return e.evaluate(async (e) => { await T.frames(); const f = window.__film, at = (t) => Math.max(0, Math.round(t - f.came)), all = [0, ...f.drawn.map(at)]; f.on = false; f.eye.disconnect(); return { least: f.least, now: f.now, held: f.held, press: f.press.map(at), first: all[1], gap: Math.max(...all.slice(1).map((t, i) => t - all[i])), was: f.opened, is: e.getAttribute('aria-expanded'), told: window.__am.map((m) => m.type) }; });
}
async function presses(page, fault) {
  await page.emulateMedia({ reducedMotion: 'no-preference' });
  const gives = (r, what) => {
    if (r.now !== 1 || r.held) fault(`${what} stays pressed after a short tap: ${JSON.stringify(r)}`);
    if (r.least < .95) return;
    if (!r.press.length) fault(`a short tap on ${what} brings no press: ${JSON.stringify(r)}`);
    else fault(`a short tap on ${what} is not seen: its press stood from ${r.press[0]} to ${r.press[1]} ms after the finger came, and the first picture came at ${r.first} ms: ${JSON.stringify(r)}`);
  };
  const row = await press(page, '.apx2-rowbtn'), again = await press(page, '.apx2-rowbtn'), share = await press(page, '.sp-endbtn');
  gives(row, 'a closed row'); gives(share, 'Share this article');
  if (row.is !== 'true' || again.is !== 'false') fault(`two taps on a row leave it ${row.is} and then ${again.is}`);
  if (again.least !== 1 || again.held || again.press.length) fault(`an open row that closes is pressed: ${JSON.stringify(again)}`);
  gives(await press(page, '.apx2-rowbtn', 400), 'a closed row, the page busy,');
  if (share.told.filter((t) => t === 'shareArticle').length !== 1) fault(`a tap on Share this article told the app ${share.told}`);
  if (await page.locator('.am-soft:visible').count()) { gives(await press(page, '.am-soft:visible'), 'a button'); gives(await press(page, '.am-soft:visible', 400), 'a button, the page busy,'); buttons++; }
}
let buttons = 0;

async function essay(browser, s, target, size, fault, rows) {
  const o = await open(browser, s, target, size, 1), page = o.page, line = size.top + 16;
  const says = (ok, words) => { if (!ok) fault(words); }, near = (a, b, by) => Math.abs(a - b) <= by;
  const ids = (target.piece.appendix || []).filter((a) => a.title !== 'Appendix').map((a) => a.id);
  await page.evaluate(HELP);
  const look = async () => { await page.evaluate(() => T.rest()); return page.evaluate(() => T.state()); };
  const send = (m) => page.evaluate((m) => { window.__am.length = 0; window.__amReceive({ v: 1, ...m }); }, m);

  // Closed.
  const all = await page.evaluate(() => ({ stamped: document.querySelectorAll('[data-apx2-part]').length, parts: window.APX2M ? APX2M.parts.length : 0 }));
  if (!all.stamped || all.parts !== all.stamped) { fault(`the appendix stands open: ${all.parts} of its ${all.stamped} parts have a row`); await o.close(); return 0; }
  const n = all.parts;
  await page.evaluate(() => { T.finger(); scrollTo(0, scrollY + T.top(T.parts()[0].row) - innerHeight * .4); });
  const shut = await look(), list = await page.evaluate(() => T.top(document.querySelector('nav.cr')) - T.top(T.parts()[0].row));
  says(!shut.open.length && !shut.drawn.length && !shut.frame && !shut.bar, `parts stand open when the page opens: ${shut.open.concat(shut.drawn)}`);
  says(shut.rows.every((r) => r.high >= 44), `a row is ${Math.min(...shut.rows.map((r) => r.high))} points high`);
  // Contents, the cards under the essay and its text share one column. The page was opened at this width.
  const lined = (s, when) => {
    says(s.rows.every((r) => near(r.left, s.column.left, 2) && near(r.right, s.column.right, 2)) && near(s.head.left, s.column.left, 4), `${when} the list stands at ${JSON.stringify(s.rows.map((r) => [Math.round(r.left), Math.round(r.right)]))}, its heading at ${Math.round(s.head.left)}, and the column goes from ${Math.round(s.column.left)} to ${Math.round(s.column.right)}`);
    const em = s.rows[0].size;
    says(s.head.gap > .8 * em && s.head.gap < 1.4 * em, `${when} the first row stands ${Math.round(s.head.gap)} points under its heading`);
  };
  lined(shut, 'closed,');
  says(list < 100 * n + 130, `the closed list of ${n} is ${Math.round(list)} points long`);
  const own = await page.evaluate(() => { const p = T.place(); return p && { back: p.inBack, chapter: p.headingId, progress: p.progress }; });
  says(own && !own.back && !ids.includes(own.chapter), `at the closed list the place is ${JSON.stringify(own)}`);

  // The word "Appendix" leads to the heading over the parts: a tap on it in the essay's own list of contents, and its address.
  // Each is a look, also after a little scroll at the list.
  const over = (target.piece.appendix || []).find((a) => a.title === 'Appendix' && !ids.includes(a.id));
  const upThere = () => page.evaluate(async () => { T.finger(); scrollTo(0, 2500); await T.rest(); T.said(); });
  const looked = async (what) => {
    const said = await page.evaluate(async () => {
      await T.rest();
      const at = T.top(document.querySelector('[data-apx2-head]')), all = T.said();
      T.finger(); scrollBy(0, -30); await T.rest();
      return { at: Math.round(at), all: all.concat(T.said()) };
    });
    says(said.at >= size.top - 1 && said.at < size.height * .4 && said.all.length > 1 && said.all.every(([back, end]) => back && !end), `${what} has its heading at ${said.at} and the places ${JSON.stringify(said.all)}: [in the back, at the end]`);
  };
  if (over) {
    await upThere();
    await send({ type: 'goto', steps: [{ kind: 'heading', id: over.id }], chosen: true });
    await looked('the address of the appendix');
    const word = page.locator(`a[href="#${over.id}"]`);
    if (await word.count()) {
      await upThere();
      await word.first().evaluate(async (a) => { a.scrollIntoView({ block: 'center', behavior: 'instant' }); await T.rest(); T.said(); });
      await word.first().tap();
      await looked('a tap on the word Appendix in the essay');
    }
  }

  // Each row of Contents before the appendix, from the last to the first, so that none is reached by the one before it.
  for (const c of contents(target.piece).reverse()) {
    await send({ type: 'goto', steps: [{ kind: 'heading', id: c.id }], tint: true });
    const at = await page.evaluate(async (id) => {
      await T.rest();
      const e = document.getElementById(id), h = e && (e.matches('h2, h3') ? e : e.querySelector('h2, h3')), p = T.place();
      return { on: document.querySelectorAll(`[id="${CSS.escape(id)}"]`).length, top: e && Math.round(T.top(e)), words: h && Math.round(T.top(h)), clear: !!h && T.clear(h), mark: p && p.headingId, back: p && p.inBack };
    }, c.id);
    says(at.on === 1 && near(at.top, line, 3) && at.clear && at.words < size.height * .5 && at.mark === c.id && !at.back, `${c.num || ''} '${c.title}' of Contents lands ${JSON.stringify(at)}, the reading line is ${line}`);
    rows.push(c.id);
  }

  for (let k = 0; k < n; k++) {
    const row = page.locator('.apx2-rowbtn').nth(k), id = await page.evaluate((k) => T.parts()[k].row.id, k), at = `part ${id.slice(5).toUpperCase()}: `;
    // A finger opens it, while the part before it stands open.
    const before = await page.evaluate(async (k) => { T.finger(); scrollTo(0, 2500); await T.rest(); T.finger(); scrollTo(0, scrollY + T.top(T.parts()[k].row) - innerHeight * .45); return T.rest().then(() => T.state()); }, k);
    await row.tap();
    const on = await look();
    says(on.open.join() === id && on.drawn.join() === id, `${at}after a tap these are open: ${on.open}, and drawn: ${on.drawn}`);
    says(near(on.rows[k].top, before.rows[k].top, 1.5), `${at}the row went from ${Math.round(before.rows[k].top)} to ${Math.round(on.rows[k].top)} as it opened`);
    says(on.rows[k].red === 'rgb(195, 38, 28)', `${at}its X is ${on.rows[k].red}`);
    const last = await page.evaluate((k) => Math.max(...T.parts()[k].blocks.map((b) => b.getBoundingClientRect().bottom)), k);
    says(on.frame && near(on.frame.top, on.rows[k].top, 2) && on.frame.bottom >= last && on.frame.bottom < last + 60 && on.frame.left >= 0 && on.frame.right <= on.wide, `${at}the frame ${JSON.stringify(on.frame)} does not hold the part that ends at ${Math.round(last)}`);
    // Down inside it: the slim bar, first under the app's bar and then under the clock.
    const long = last - on.rows[k].top;
    await page.evaluate((by) => { T.finger(); scrollBy(0, by); }, on.rows[k].top + Math.min(long * .45, 1800));
    const deep = await look(), inside = await page.evaluate(() => T.place());
    says(inside && inside.inBack && (!ids.length || inside.headingId === ids[k]), `${at}inside it the place is ${JSON.stringify(inside && [inside.headingId, inside.inBack])}`);
    says(!deep.bar || near(deep.bar.top, size.top, 1), `${at}the slim bar stands at ${deep.bar && deep.bar.top}, the app's bar ends at ${size.top}`);
    says(deep.bar || long < 500, `${at}no slim bar stands over a part ${Math.round(long)} points long`);
    await send({ type: 'bar', up: false, height: size.top - size.clock, corner: 64 });
    const away = await look();
    says(!away.bar || away.bar.words >= 64, `${at}the slim bar's words start at ${away.bar && Math.round(away.bar.words)}, and a small window's buttons end at 64`);
    says(!away.bar || near(away.bar.top, size.clock, 1), `${at}with the app's bar away the slim bar stands at ${away.bar && away.bar.top}, the clock ends at ${size.clock}`);
    await send({ type: 'bar', up: true });
    await page.evaluate(() => T.rest());
    if (deep.bar) await page.locator('.apx2-bar .apx2-xb').tap(); else await page.evaluate((k) => T.parts()[k].btn.click(), k);
    const gone = await look(), after = await page.evaluate(() => T.place());
    says(!gone.open.length && !gone.drawn.length && !gone.frame && !gone.bar, `${at}after its X these are open: ${gone.open.concat(gone.drawn)}`);
    says(gone.rows[k].top >= size.top && gone.rows[k].top < gone.high - 44, `${at}its row stands at ${Math.round(gone.rows[k].top)} after its X`);
    says(after && !after.inBack && !ids.includes(after.headingId), `${at}after its X the place is ${JSON.stringify(after && [after.headingId, after.inBack])}`);

    // By its row in Contents, from far up the essay.
    if (ids[k]) {
      await page.evaluate(() => { T.finger(); scrollTo(0, 2500); return T.rest(); });
      await send({ type: 'goto', steps: [{ kind: 'heading', id: ids[k] }], tint: true });
      const there = await look(), kept = await page.evaluate(() => ({ p: T.place(), on: document.activeElement.closest('.apx2-row')?.id }));
      says(kept.p?.inBack && !kept.p.atEnd, `${at}Contents from the middle of the essay has the place ${JSON.stringify([kept.p?.inBack, kept.p?.atEnd])}`);
      says(there.open.join() === id && near(there.rows[k].top, line, 3) && kept.p?.headingId === ids[k] && kept.on === id, `${at}Contents lands with its row at ${Math.round(there.rows[k].top)}, ${there.open || 'none'} open, and marks ${kept.p?.headingId}`);
    }
    // A look and its end: down in the part, its X, a little scroll at the list. No place of the essay, and not its end. Back in the
    // essay the place is the reader's again.
    if (ids[k]) {
      const said = await page.evaluate(async (k) => {
        const out = [], since = () => { out.push(...window.__am.filter((m) => m.type === 'place').map((m) => [m.inBack, m.atEnd])); window.__am.length = 0; };
        T.finger(); scrollBy(0, 300); await T.rest(); since();
        T.parts()[k].btn.click(); await T.rest(); since();
        T.finger(); scrollBy(0, -40); await T.rest(); since();
        T.finger(); scrollBy(0, -2 * innerHeight); await T.rest();
        return { look: out, back: T.place() };
      }, k);
      says(said.look.length > 1 && said.look.every(([back, end]) => back && !end), `${at}a look by Contents has the places ${JSON.stringify(said.look)}: [in the back, at the end]`);
      says(said.back && !said.back.inBack && !said.back.atEnd, `${at}two screens up in the essay again the place is ${JSON.stringify(said.back && [said.back.inBack, said.back.atEnd])}`);
    }
    // By a search result, with the part closed again: a sentence two thirds down.
    const found = await page.evaluate(async (k) => {
      const now = T.parts().find((p) => p.open);
      if (now) now.btn.click();
      T.finger(); scrollTo(0, 2500); await T.rest();
      const lines = T.parts()[k].blocks.flatMap((b) => [b, ...b.querySelectorAll('p, li, td, dt, dd')]).filter((e) => e.matches('p, li, td, dt, dd') && !e.querySelector('p, li') && e.textContent.trim().split(/\s+/).length > 7);
      const e = lines[Math.floor(lines.length * .66)], named = T.parts()[k].cars.find((c) => c.id) || T.parts()[k].H;
      document.querySelectorAll('[data-am-tint]').forEach((x) => x.removeAttribute('data-am-tint'));
      window.__amReceive({ v: 1, type: 'find', words: e.textContent.trim().split(/\s+/).slice(0, 7), prefix: 0, within: named.id });
      await T.rest();
      return { words: e.textContent.trim().slice(0, 30), top: Math.round(T.top(e)), tint: e.hasAttribute('data-am-tint'), clear: T.clear(e), open: T.parts().filter((p) => p.open).map((p) => p.row.id).join() };
    }, k);
    says(found.open === id && found.tint && found.clear && found.top >= size.top && found.top < size.height * .4, `${at}a search for '${found.words}' lands ${JSON.stringify(found)}`);
    // A result whose words are not on the page lands at the part, which is a look too.
    const lost = await page.evaluate(async (k) => {
      const now = T.parts().find((p) => p.open), named = T.parts()[k].cars.find((c) => c.id) || T.parts()[k].H;
      if (now) now.btn.click();
      T.finger(); scrollTo(0, 2500); await T.rest();
      window.__am.length = 0;
      window.__amReceive({ v: 1, type: 'find', words: ['zq', 'zqx', 'zqy', 'zqz'], prefix: 0, within: named.id });
      await T.rest();
      const open = T.parts()[k].open && T.top(T.parts()[k].row) < innerHeight * .4;
      T.parts()[k].btn.click(); await T.rest();
      return { open, said: window.__am.filter((m) => m.type === 'place').map((m) => [m.inBack, m.atEnd]) };
    }, k);
    says(lost.open && lost.said.length > 0 && lost.said.every(([back, end]) => back && !end), `${at}a result whose words are gone, and its X, have the places ${JSON.stringify(lost)}: [in the back, at the end]`);
    // By a link in the essay, and back to the line.
    const link = await page.evaluate(async (k) => {
      const now = T.parts().find((p) => p.open);
      if (now) now.btn.click();
      const a = [...document.querySelectorAll('a[href^="#"]')].find((a) => a.getClientRects().length && !a.closest('sup') && !APX2M.partOf(a) && APX2M.partOf(document.getElementById(decodeURIComponent(a.hash.slice(1)))) === T.parts()[k]);
      if (!a) return null;
      a.scrollIntoView({ block: 'center', behavior: 'instant' }); await T.rest();
      a.setAttribute('data-test-link', '');
      return scrollY;
    }, k);
    if (link !== null) {
      await page.locator('[data-test-link]').tap();
      const there = await look();
      says(there.open.join() === id && near(there.rows[k].top, line, 3), `${at}a link in the essay lands with its row at ${Math.round(there.rows[k].top)}, ${there.open || 'none'} open`);
      await page.locator('.apx2-open .apx2-back').tap();
      const home = await look();
      says(!home.open.length && near(home.y, link, 1.5), `${at}Back to the essay leads to ${home.y}, the link stood at ${link}, open: ${home.open || 'none'}`);
      const mine = await page.evaluate(() => ({ back: T.place().inBack, end: T.top(T.parts()[0].row) <= innerHeight }));
      says(!mine.back || mine.end, `${at}after Back to the essay the place is still the appendix's`);
      await page.evaluate(() => document.querySelector('[data-test-link]').removeAttribute('data-test-link'));
    }
  }

  // Turned in the middle of a swipe, once to a wider and once to a narrower page: no layout in between is a place of the reader's.
  // Far down the essay itself, and then in a look at its last part, which its X closes.
  const other = size.width < 700 ? { width: size.height, height: size.width } : { width: 516, height: size.height };
  const there = async () => {
    const went = [];
    for (const to of [other, { width: size.width, height: size.height }]) {
      await page.evaluate(() => { T.glided = 0; return T.glide(); });
      await page.setViewportSize(to);
      await page.evaluate(() => T.rest());
      went.push(await page.evaluate(() => T.glided));
    }
    return { went, said: await page.evaluate(() => T.said()) };
  };
  const deep = await page.evaluate(async () => {
    const now = T.parts().find((p) => p.open);
    if (now) now.btn.click();
    T.finger(); scrollTo(0, (scrollY + T.top(T.parts()[0].row)) * .8); await T.rest(); T.said();
    return Math.round(T.top(T.parts()[0].row) - innerHeight);
  });
  const mid = await there();
  says(mid.went.every((d) => d >= 12) && mid.said.length > 1 && mid.said.every(([back, end]) => !back && !end), `a turn there and back in a swipe, ${deep} points before the essay's end, has the places ${JSON.stringify(mid)}: [in the back, at the end]`);
  const last = ids.length - 1;
  if (last >= 0) {
    await send({ type: 'goto', steps: [{ kind: 'heading', id: ids[last] }], tint: true });
    await page.evaluate(async () => { await T.rest(); T.finger(); scrollBy(0, 200); await T.rest(); });
    const turned = await there(), shut = await page.evaluate(async (k) => {
      const open = T.parts()[k].open;
      T.parts()[k].btn.click(); await T.rest();
      const all = T.said();
      // Back up in the essay by the reader's own scroll, and from there on to its end.
      T.finger(); scrollBy(0, -2 * innerHeight); await T.rest();
      const up = T.said().pop();
      T.finger(); scrollTo(0, scrollY + T.top(T.parts()[0].row) - innerHeight * .6); await T.rest();
      return { open, all, up, end: T.said().pop() };
    }, last);
    // With that part open again by Contents, back up in the essay by the reader's own scroll, and then a throw that comes to rest deep in the open
    // part, too fast for a place on its way. The one at its rest is the part's, and says that the essay's end was passed (PlaceBook goes by it).
    await send({ type: 'goto', steps: [{ kind: 'heading', id: ids[last] }], tint: true });
    const thrown = await page.evaluate(async (k) => {
      await T.rest(); T.finger(); scrollBy(0, T.top(T.parts()[0].row) - 2 * innerHeight); await T.rest();
      const up = T.said().pop();
      T.finger(); scrollBy(0, T.top(T.parts()[k].row) + 300); await T.rest();
      const all = T.said();
      T.parts()[k].btn.click(); await T.rest(); T.said();
      return { open: T.parts()[k].open, up, all };
    }, last);
    says(!thrown.open && String(thrown.up) === 'false,false' && thrown.all.length > 0 && thrown.all.every(([back, end]) => back && end), `a throw from the essay into its open last part has the places ${JSON.stringify(thrown)}: [in the back, at the end]`);
    // The same end, seen for the first time in a swipe that the turn cuts short: read to the end all the same.
    await page.evaluate(async () => { T.finger(); scrollBy(0, -2 * innerHeight); await T.rest(); T.said(); scrollTo(0, scrollY + T.top(T.parts()[0].row) - innerHeight * .8); T.glided = 0; await T.glide(); });
    const waiting = await page.evaluate(() => T.said().length);
    await page.setViewportSize(other);
    const cut = await page.evaluate(async () => { await T.rest(); return T.said()[0]; });
    await page.setViewportSize({ width: size.width, height: size.height });
    await page.evaluate(() => T.rest());
    says(!waiting && String(cut) === 'false,true', `a turn in the swipe that reaches the essay's end has the place ${cut}, ${waiting} before it: [in the back, at the end]`);
    says(turned.went.every((d) => d >= 12) && turned.said.length > 1 && shut.open && shut.all.length > 0 && turned.said.concat(shut.all).every(([back, end]) => back && !end), `a look at the last part, turned there and back in a swipe, and its X, have the places ${JSON.stringify([turned, shut])}: [in the back, at the end]`);
    says(String(shut.up) === 'false,false' && String(shut.end) === 'false,true', `after that look the essay two screens up has the place ${shut.up}, and its end ${shut.end}: [in the back, at the end]`);
  }

  // An open part leaves the essay's place and its share alone.
  const share = await page.evaluate(async () => {
    const out = [], end = T.top(T.parts()[0].row) + scrollY;
    for (const part of [null, T.parts()[T.parts().length - 1]]) {
      if (part) part.btn.click();
      window.__am.length = 0; T.finger(); scrollTo(0, 0); await T.rest(); scrollTo(0, Math.round(end * .6)); await T.rest();
      const p = T.place(); out.push([p.progress, p.inBack, p.quote]);
    }
    return out;
  });
  says(near(share[0][0], share[1][0], .004) && !share[1][1] && share[0][2] === share[1][2], `the essay's place changes when a part is open: ${JSON.stringify(share)}`);
  // A turn inside the open part keeps the line, and the frame goes with its part. So does a larger text.
  const stood = await page.evaluate(async (line) => { const p = T.parts()[T.parts().length - 1], h = p.blocks[p.blocks.length - 1].getBoundingClientRect().bottom - T.top(p.row); T.finger(); scrollTo(0, scrollY + T.top(p.row) + h * .5); await T.rest(); for (let y = line + 70; y < innerHeight * .6 && !window.__at; y += 12) window.__at = T.blockAt(y); return window.__at ? window.__at.textContent.trim().slice(0, 30) : ''; }, line);
  const still = async (what, high) => {
    await page.waitForTimeout(2100);
    const now = await look(), k = n - 1, to = await page.evaluate(() => { const r = window.__at.getBoundingClientRect(); return [r.top, r.bottom]; });
    says(now.open.length === 1 && to[1] > size.top && to[0] < high * .7, `${what} moves '${stood}' to ${Math.round(to[0])}`);
    says(now.frame && near(now.frame.top, now.rows[k].top, 2) && now.frame.right <= now.wide, `${what} leaves the frame at ${JSON.stringify(now.frame)}, its row at ${Math.round(now.rows[k].top)}`);
    lined(now, `after ${what}`);
    if (now.bar && now.wide > 1000) says(near(now.bar.words, now.column.left, 3) && near(now.bar.cross, now.column.right, 5), `${what} leaves the slim bar's words from ${Math.round(now.bar.words)} to ${Math.round(now.bar.cross)}, the column goes from ${Math.round(now.column.left)} to ${Math.round(now.column.right)}`);
    return now;
  };
  if (!stood) fault('no words stand in the middle of the open part'); else {
    await page.setViewportSize({ width: size.height, height: size.width });
    const upright = await still('a turn', size.width);
    await page.evaluate(() => T.finger());
    await setText(o, target, 1.35);
    const large = await still('a larger text', size.width);
    says(near(large.rows[0].size / upright.rows[0].size, 1.35, .02), `at 135 percent the rows' letters are ${large.rows[0].size} points, ${upright.rows[0].size} before`);
  }

  // Escape: the page's own key, and the app's, which can bring the same press a second time.
  const keys = () => page.evaluate(() => window.__am.filter((m) => m.type === 'key').length);
  await page.evaluate(() => { window.__am.length = 0; addEventListener('keydown', () => setTimeout(() => { window.__twice = window.__amEscape(); }), { once: true }); });
  await page.keyboard.press('Escape');
  const first = await look(), twice = await page.evaluate(() => window.__twice);
  says(!first.open.length && twice && await keys() === 0, `Escape leaves ${first.open.length} open and asks the app to go back ${await keys()} times; the same press a second time: ${twice}`);
  await page.waitForTimeout(450);
  await page.locator('.apx2-rowbtn').first().tap();
  await look();
  const asked = await page.evaluate(async () => { const a = [window.__amEscape(), window.__amEscape(), T.parts().filter((p) => p.open).length]; await T.wait(450); a.push(window.__amEscape()); return a; });
  says(asked.join() === 'true,true,0,false', `the app's Escape is answered ${asked}, and not true,true,0,false`);
  await page.keyboard.press('Escape');
  says(await keys() === 1, 'with every part closed Escape no longer goes back');

  // A number that opens the app's note does not open the sources under it.
  const note = await page.evaluate(async () => {
    const a = [...document.querySelectorAll('sup a[href^="#"]')].find((a) => a.getClientRects().length && APX2M.partOf(document.getElementById(a.hash.slice(1))));
    if (!a) return null;
    a.scrollIntoView({ block: 'center', behavior: 'instant' }); await T.rest();
    window.__am.length = 0; const y = scrollY; a.click(); await T.rest();
    return { note: window.__am.some((m) => m.type === 'note'), open: T.parts().filter((p) => p.open).length, moved: scrollY - y };
  });
  says(!note || (note.note && !note.open && !note.moved), `a source's number: ${JSON.stringify(note)}`);
  if (MARK.test(s.read(target))) await ending(page, fault);
  await presses(page, fault);
  for (const w of o.notes) fault(w);
  await o.close();
  return n;
}

try {
  const started = Date.now(), s = site(root), faults = [];
  const pages = s.pages.filter((p) => p.piece && p.piece.kind === 'essay' && /data-apx2-part=/.test(s.read(p)) && (!only.length || only.includes(p.id)));
  const marked = s.pages.filter((p) => MARK.test(s.read(p)) && (!only.length || only.includes(p.id)));
  if (!only.every((id) => pages.concat(marked).some((p) => p.id === id))) throw new Error('a page was named that has neither an appendix nor an end mark, or is not in the bundle');
  const jobs = pages.flatMap((p) => SIZES.map((size) => [p, size])), browser = await launch();
  if (!only.length && marked.length < 9) faults.push(`FAULT appendix: ${marked.length} essays have an end mark, and nine had one`);
  for (const p of marked) if (!pages.includes(p)) jobs.push([p, SIZES[0]]);
  const rows = [];
  let parts = 0;
  await Promise.all(Array.from({ length: Math.max(2, Math.min(4, os.availableParallelism())) }, async () => {
    for (let job; (job = jobs.shift());) {
      const [p, size] = job, fault = (words) => faults.push(`FAULT appendix ${p.id}, ${size.width} wide: ${words}`);
      try {
        if (pages.includes(p)) { const n = await essay(browser, s, p, size, fault, rows); parts += n; }
        else { const o = await open(browser, s, p, size, 1); await ending(o.page, fault); o.notes.forEach(fault); await o.close(); }
      } catch (e) { fault('it could not be tried: ' + String(e.message).split('\n')[0].slice(0, 300)); }
    }
  }));
  await browser.close();
  if (!only.length && !buttons) faults.push('FAULT appendix: no page has a button to press, and A Likely Story had 14');
  faults.forEach((f) => console.log(f));
  console.log(`${faults.length ? 'FAIL' : 'PASS'} appendix: ${pages.length} essays, ${SIZES.length} windows, ${parts} parts opened, ${rows.length} rows of Contents, ${faults.length} fault(s), ${marked.length} end marks, ${Math.round((Date.now() - started) / 1000)} s`);
  process.exitCode = faults.length ? 1 : 0;
} catch (e) {
  // The check itself could not run. That is a failure, never a skip.
  console.log(`FAIL appendix: it could not run. ${String(e.message).replaceAll(root + path.sep, '')}`);
  process.exitCode = 1;
}
