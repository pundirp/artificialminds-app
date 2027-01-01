// Every page of the bundle, at 24 places down it, as a reader leaves it and comes back to it on an iPhone SE.
//   The same page: it comes back where the block at the kept path says and nowhere else, at the size of the letters it was
//     left in and at the largest. MAIN below is how the app did that until 24 December 2026, before the search for the words
//     on a changed page was made better. That change must never show on a page that stayed as it was.
//     Three places more stand in each part of the appendix: it is closed when the reader comes back, and opens there.
//   A page under another hash, so without the path: it comes back less than a screen from where it was left.
//   A place of an earlier build, which names no part of the page, in the Law and in A Likely Story, on a phone and a small
//     iPad, when the update has reworded the very words the reader was at: less than two screens away, and less than one
//     for the places in OLD, whose words stand elsewhere on the page too.
//   A page that is busy for longer than a reader's scroll counts as theirs, and then stands still (STILL): the place comes all the
//     same. A scroll is told once, and one that goes on is told on the way too. A place the app put back does not come back as the reader's own at their first touch, and after a
//     tap alone the page's own movement is not theirs.
//   A page whose drawings move as they come into sight (PINS) is read once with motion on, as most readers have it. Every other look at a page is
//     with Reduce Motion, where that script does nothing. When all has moved, no paragraph, card or picture stands elsewhere than without motion, and a place comes back to it.
//   node Tests/pages/kept-places.mjs [page id ...]       exits 1 when it finds a fault
// The experiments keep no place in the app. They are read here all the same, with the reader's script put on them.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { launch, open, openPart, setText, site } from './lib/harness.mjs';

const window_ = { name: 'iPhone SE', width: 375, height: 667, top: 64, bottom: 16 }, PLACES = 24;

// How far the page would be scrolled for a place, by its path: reader.js byPath and scrollToEl of 24 December 2026.
const MAIN = `function main(p) {
  var m = document.querySelector('[data-piece] main, main'), a = document.querySelectorAll('article');
  var el = m || (a.length === 1 ? a[0] : document.body);
  for (var i = 0; i < p.path.length && el; i++) el = el.children[p.path[i]];
  if (!el) return null;
  for (var n = el; n; n = n.parentElement) if (n.tagName === 'DETAILS') n.open = true;
  var r = el.getBoundingClientRect(), end = document.documentElement.scrollHeight - innerHeight;
  return Math.min(end, Math.max(0, scrollY + r.top + p.fraction * r.height - ${window_.top + 16}));
}`;

// The steps the app sends for a kept place: RestoreStep.messages in AMCore.
export function steps(p, same) {
  const stood = { progress: p.progress, depth: p.path.length, ...(p.anchor ? { anchor: p.anchor } : {}), ...(p.headingId ? { heading: p.headingId } : {}) };
  return [
    ...(same && p.path.length ? [{ kind: 'path', path: p.path, fraction: p.fraction }] : []),
    { kind: 'key', key: p.key, fraction: p.fraction, ...stood },
    ...(p.quote ? [{ kind: 'quote', quote: p.quote, fraction: p.fraction, ...stood }] : []),
    ...(p.anchor ? [{ kind: 'anchor', id: p.anchor, fraction: p.anchorFraction }] : []),
    ...(p.headingId ? [{ kind: 'heading', id: p.headingId, progress: p.progress }] : []),
    ...(p.progress > 0 ? [{ kind: 'progress', progress: p.progress }] : []), { kind: 'top' }];
}

const SIZES = [window_, { name: 'small iPad', width: 820, height: 1180, top: 64, bottom: 16 }];
const OLD = {
  'artificial-minds-and-the-law': [['h3', 'Tennessee']],
  'a-likely-story': [['p', 'One summer blizzard'], ['#contents *', 'In summary']],
};

// The page whose drawings kept WebKit busy for up to 1.7 s, and the time the reader's script gives a touch, with a little more.
const STILL = 'same-camera-new-lens', BUSY = 2700;

// The page with the pins of the nine witness cards, 31 December 2026: a pin lies over each card's own one until it has moved.
const PINS = { page: 'who-killed-aldous-finch', card: '.placard', over: '.thread-pin', waits: '.waiting' };

// The folds of the page as its file has them: the harness opens them all.
const FOLD = `document.querySelectorAll('details').forEach(function (d) { d.open = d.hasAttribute('data-was-open'); });`;
const MARK = `document.addEventListener('DOMContentLoaded', function () { document.querySelectorAll('details[open]').forEach(function (d) { d.setAttribute('data-was-open', ''); }); });`;

export async function openPage(browser, s, target, size = window_) {
  const wrapped = { newContext: async (o) => { const c = await browser.newContext(o); await c.addInitScript({ content: MARK }); return c; } };
  const o = await open(wrapped, s, { ...target, kind: 'page' }, size, 1);
  await o.page.evaluate(FOLD);
  return o;
}

// Puts the reader at a block with these words and returns the place that is sent.
const stopAt = (o, [selector, words]) => o.page.evaluate(async ([selector, words, line]) => {
  const e = [...document.querySelectorAll(selector)].find((x) => x.getClientRects().length && x.textContent.trim().startsWith(words));
  if (!e) return null;
  window.__am.length = 0;
  dispatchEvent(new Event('touchstart'));
  scrollTo({ top: scrollY + e.getBoundingClientRect().top - line + 3, behavior: 'instant' });
  for (let t = 0; t < 60; t++) {
    await new Promise((f) => setTimeout(f, 50));
    const sent = window.__am.filter((m) => m.type === 'place').pop();
    if (sent) return { ...sent, y: scrollY };
  }
  return null;
}, [selector, words, window_.top + 16]);

// Comes back to a page whose words at the place are others, and makes it as it was again.
async function reworded(o, p) {
  await o.page.evaluate((path) => {
    const m = document.querySelector('[data-piece] main, main'), a = document.querySelectorAll('article');
    let e = m || (a.length === 1 ? a[0] : document.body), n;
    for (const i of path) e = e.children[i];
    const w = document.createTreeWalker(e, NodeFilter.SHOW_TEXT);
    while ((n = w.nextNode()) && !n.data.trim());
    window.__was = [n, n.data];
    n.data = 'Zq ' + n.data;
  }, p.path);
  const back = await comeBack(o, { ...p, anchor: null, anchorFraction: null }, false);
  await o.page.evaluate((fold) => { window.__was[0].data = window.__was[1]; (0, eval)(fold); }, FOLD);
  return back.y;
}

// Goes down the page and returns the places the reader's script sends, each with how far down it was.
export async function leave(o) {
  const places = [];
  for (let k = 0; k < PLACES; k++) {
    places.push(await o.page.evaluate(async ([k, n]) => {
      const end = document.documentElement.scrollHeight - innerHeight, y = Math.round(Math.min(end, 150 + (end - 150) * k / n));
      if (k && y === Math.round(scrollY)) return 'short';           // a page of one screen has one place
      window.__am.length = 0;
      dispatchEvent(new Event('touchstart'));
      scrollTo({ top: y, behavior: 'instant' });
      for (let t = 0; t < 60; t++) {
        await new Promise((f) => setTimeout(f, 50));
        const sent = window.__am.filter((m) => m.type === 'place').pop();
        if (sent) return { ...sent, y: scrollY };
      }
      return null;
    }, [k, PLACES]));
  }
  return places;
}

// The same in the appendix: each part opened by its row and read at three places.
async function leaveParts(o) {
  const places = [];
  // An experiment has its appendix on its last screen alone, and is read here at its first.
  const shown = await o.page.evaluate(() => { const e = document.querySelector('.apx2-row'); return !!e && e.checkVisibility(); });
  for (let k = 0, n = shown ? await openPart(o, -1) : 0; k < n; k++) {
    await openPart(o, k);
    for (const share of [.15, .5, .85]) places.push(await o.page.evaluate(async ([k, share, line]) => {
      const p = APX2M.parts[k], from = p.row.getBoundingClientRect().bottom + scrollY, to = Math.max(...p.blocks.map((b) => b.getBoundingClientRect().bottom)) + scrollY;
      window.__am.length = 0;
      dispatchEvent(new Event('touchstart'));
      scrollTo({ top: Math.round(from + (to - from) * share) - line, behavior: 'instant' });
      for (let t = 0; t < 60; t++) {
        await new Promise((f) => setTimeout(f, 50));
        const sent = window.__am.filter((m) => m.type === 'place').pop();
        if (sent) return { ...sent, y: scrollY, part: p.row.id };
      }
      return null;
    }, [k, share, window_.top + 16]));
    await openPart(o, -1);
  }
  return places;
}

// What the reader's script says of places when the page is busy after a scroll, after a scroll like any other, when the page moves by
// itself after a tap and is busy, and at a touch on a page that moved a little after the app had put it back. The answers that are wrong.
export async function still(o, p) {
  const told = (what, wait) => o.page.evaluate(async ([what, wait, busy, m]) => {
    const rest = (ms) => new Promise((f) => setTimeout(f, ms)), touch = () => (what === 'wheel' ? ['wheel'] : ['touchstart', what === 'tap' ? 'touchend' : 'touchmove']).forEach((t) => dispatchEvent(new Event(t)));
    await rest(3000);                                                 // nothing of the step before is on its way
    if (what === 'put back') { window.__amReceive(m); await rest(3000); scrollBy({ top: 40, behavior: 'instant' }); await rest(3000); }
    window.__am.length = 0;
    touch();
    if (what !== 'put back') scrollTo({ top: scrollY > 3000 ? 1500 : 6000, behavior: 'instant' });
    if (what !== 'scroll' && what !== 'put back') for (const end = performance.now() + busy; performance.now() < end;);
    await rest(wait);
    return window.__am.filter((x) => x.type === 'place').length;
  }, [what, wait, BUSY, { v: 1, type: 'goto', restore: true, steps: steps(p, true), canonFilter: p.canonFilter }]);
  const wrong = [];
  for (let k = 0; k < 2; k++) if (!await told('busy', 1500)) wrong.push('the place is lost when the page is busy after a scroll and then stands still');
  if (!await told('wheel', 1500)) wrong.push('the place is lost when the page is busy after a wheel and then stands still');
  const once = await told('scroll', 1500), tap = await told('tap', 1500), back = await told('put back', 1500);
  const way = await o.page.evaluate(async () => {
    const rest = (ms) => new Promise((f) => setTimeout(f, ms)), places = (moving) => window.__am.filter((x) => x.type === 'place' && !!x.moving === moving).length;
    await rest(3000);
    window.__am.length = 0;
    ['touchstart', 'touchmove'].forEach((t) => dispatchEvent(new Event(t)));
    const down = scrollY < 9000 ? 40 : -40;
    for (let k = 0; k < 40; k++) { scrollBy({ top: down, behavior: 'instant' }); await rest(40); }
    const moving = places(true);
    await rest(600);
    return [moving, places(false)];
  });
  if (way[0] < 2) wrong.push(`a page that moves for a second and a half tells its place ${way[0]} times on the way`);
  if (way[1] !== 1) wrong.push(`and ${way[1]} times once it stands`);
  if (once !== 1) wrong.push(`one scroll is told ${once} times`);
  if (tap) wrong.push('after a tap alone the page has moved by itself, and the place is sent as the reader\'s own');
  if (back) wrong.push('a touch sends the place that the app had put back, as if the reader had scrolled there');
  return wrong;
}

// The page of PINS with motion on: what stays over a card, what moved a box or a word, and a place that does not come back.
export async function pins(browser, s, target, place) {
  const wrong = [], watch = `window.__over = 0; window.__acts = new Map(); const animate = Element.prototype.animate; Element.prototype.animate = function () { const c = this.closest('${PINS.card}'); if (c) window.__acts.set(c, (window.__acts.get(c) || 0) + 1); return animate.apply(this, arguments); }; new MutationObserver((r) => r.forEach((x) => x.addedNodes.forEach((n) => { if (n.matches && n.matches('${PINS.over}')) window.__over++; }))).observe(document, { childList: true, subtree: true });`;
  const watched = { newContext: async (o) => { const c = await browser.newContext(o); await c.addInitScript({ content: watch }); return c; } };
  const all = await Promise.all(['reduce', 'no-preference'].map((motion) => open(watched, s, { ...target, kind: 'page' }, window_, 1, motion)));
  const [calm, moves] = await Promise.all(all.map(async (o) => ({
    left: await o.page.evaluate(async ({ card, over, waits }) => {
      const cards = [...document.querySelectorAll(card)], left = [], tall = document.documentElement.scrollHeight;
      for (const [i, c] of cards.entries()) {
        scrollTo({ top: scrollY + c.getBoundingClientRect().top - innerHeight / 3, behavior: 'instant' });
        for (let t = 0; t < 60 && (c.querySelector(over) || c.matches(waits)); t++) await new Promise((f) => setTimeout(f, 50));
        if (c.querySelector(over) || c.matches(waits)) left.push(i + 1);
      }
      const acts = () => cards.map((c) => window.__acts.get(c) || 0), once = acts();
      for (const c of [...cards].reverse()) { scrollTo({ top: scrollY + c.getBoundingClientRect().top - innerHeight / 3, behavior: 'instant' }); await new Promise((f) => setTimeout(f, 100)); }
      return { left, cards: cards.length, over: window.__over, grew: document.documentElement.scrollHeight - tall, once, twice: acts() };
    }, PINS),
    boxes: await o.page.evaluate(() => [...document.querySelectorAll('h1, h2, h3, p, li, figure, img, div')].map((e) => { const r = e.getBoundingClientRect(); return [r.left, r.top + scrollY, r.width, r.height].map(Math.round).join(' '); })),
    back: await comeBack(o, place, true), notes: o.notes,
  })));
  if (moves.left.over !== moves.left.cards || !moves.left.cards) wrong.push(`${moves.left.over} of ${moves.left.cards} cards got a pin`);
  const none = moves.left.once.map((n, i) => (n ? 0 : i + 1)).filter(Boolean), again = moves.left.once.map((n, i) => (moves.left.twice[i] > n ? i + 1 : 0)).filter(Boolean);
  if (none.length) wrong.push(`the pin of card ${none.join(', ')} came and went without moving`);
  if (again.length) wrong.push(`the pin of card ${again.join(', ')} moves again when the reader comes back`);
  if (calm.left.over) wrong.push(`with Reduce Motion ${calm.left.over} cards got a pin`);
  if (moves.left.left.length) wrong.push(`the pin still lies over card ${moves.left.left.join(', ')} after 3 seconds in sight`);
  if (moves.left.grew) wrong.push(`the page got ${moves.left.grew} points longer as the pins moved`);
  const other = moves.boxes.filter((b, i) => b !== calm.boxes[i]).length;
  if (other || moves.boxes.length !== calm.boxes.length) wrong.push(`${other} paragraphs, cards and pictures of ${calm.boxes.length} stand elsewhere than without motion`);
  if (Math.abs(moves.back.y - moves.back.main) > 1 || Math.abs(moves.back.y - calm.back.y) > 1) wrong.push(`a place comes back at ${Math.round(moves.back.y)} and not at ${Math.round(calm.back.y)}`);
  const failed = moves.notes.filter((n) => n.startsWith('SCRIPT'));
  if (failed.length) wrong.push(`a script failed: ${failed[0]}`);
  await Promise.all(all.map((o) => o.close()));
  return wrong;
}

export const comeBack = (o, p, same) => o.page.evaluate(({ m, p, MAIN }) => {
  window.__amReceive(m);
  const y = scrollY;
  return { y, main: (0, eval)('(' + MAIN + ')')(p) };
}, { m: { v: 1, type: 'goto', restore: true, steps: steps(p, same), canonFilter: p.canonFilter }, p, MAIN });

export async function run({ root, only, browser: given }) {
  const started = Date.now(), s = site(root), faults = [];
  const pages = only ? s.pages.filter((p) => only.includes(p.id)) : s.pages;
  if (only && pages.length !== only.length) throw new Error('--pages names a page that is not in the bundle');
  const weight = (p) => fs.statSync(path.join(root, s.files[p.url])).size, jobs = [...pages].sort((a, b) => weight(b) - weight(a));
  const browser = given || await launch();
  let looked = 0, old = 0;
  async function one(target) {
    const left = await openPage(browser, s, target), sent = [...await leave(left), ...await leaveParts(left)], places = sent.filter((p) => p && p !== 'short');
    await left.close();
    const back = await openPage(browser, s, target);
    const wrong = (p, what) => faults.push(`FAIL kept-places ${target.id} left at ${Math.round(p.y)} '${p.quote.slice(0, 24)}': ${what}`);
    const lost = sent.filter((p) => !p).length;
    if (lost) faults.push(`FAIL kept-places ${target.id}: ${lost} of ${sent.length} places were not kept`);
    for (const p of places) if (p.part && !p.inBack) wrong(p, `a place in ${p.part} counts as one of the essay's own text`);
    for (const factor of [1, 1.35]) {
      if (factor > 1) await setText(back, { ...target, kind: 'page' }, factor);
      for (const p of places) {
        await openPart(back, -1);
        const same = await comeBack(back, p, true), open = await back.page.evaluate(() => document.querySelector('.apx2-open')?.id);
        if (open !== p.part) wrong(p, `at size ${factor} ${open || 'no part of the appendix'} stands open, and it was ${p.part || 'none'}`);
        looked++;
        if (same.main === null) wrong(p, `at size ${factor} the kept path leads nowhere on the same page`);
        else if (Math.abs(same.y - same.main) > 1) wrong(p, `at size ${factor} the same page comes back at ${Math.round(same.y)} and not at ${Math.round(same.main)}`);
        if (factor > 1) continue;
        const other = await comeBack(back, p, false);
        if (Math.abs(other.y - same.y) > window_.height) wrong(p, `under another hash the page comes back at ${Math.round(other.y)}`);
      }
    }
    if (target.id === STILL) for (const what of await still(back, places[3])) faults.push(`FAIL kept-places ${target.id}: ${what}`);
    await back.close();
    if (target.id === PINS.page) for (const what of await pins(browser, s, target, places[Math.floor(places.length / 2)])) faults.push(`FAIL kept-places ${target.id}, with motion: ${what}`);
    for (const size of OLD[target.id] ? SIZES : []) {
      const o = await openPage(browser, s, target, size);
      const there = [];
      for (const at of OLD[target.id]) there.push(await stopAt(o, at));
      if (there.some((p) => !p)) faults.push(`FAIL kept-places ${target.id}: the words of OLD are not on the page at ${size.width}`);
      const down = (await leave(o)).filter((p) => p && p !== 'short' && p.quote);
      for (const [places, most] of [[there.filter(Boolean), 1], [down, 2]]) for (const p of places) {
        const y = await reworded(o, p);
        old++;
        if (Math.abs(y - p.y) > most * size.height) wrong(p, `a place of an earlier build, ${size.width} wide, its words changed, comes back at ${Math.round(y)}`);
      }
      await o.close();
    }
  }
  await Promise.all(Array.from({ length: Math.min(4, os.cpus().length) }, async () => { while (jobs.length) await one(jobs.shift()); }));
  if (!given) await browser.close();
  return { ok: !faults.length, lines: faults, summary: `${pages.length} pages, ${looked} places, ${old} of an earlier build, ${faults.length} fault(s), ${Math.round((Date.now() - started) / 1000)} s` };
}

const root = path.resolve(fileURLToPath(new URL('../..', import.meta.url))), ids = process.argv.slice(2);
try {
  const r = await run({ root, only: ids.length ? ids : null });
  r.lines.forEach((l) => console.log(l));
  console.log(`${r.ok ? 'PASS' : 'FAIL'} kept-places: ${r.summary}`);
  process.exitCode = r.ok ? 0 : 1;
} catch (e) {
  // The check itself could not run. That is a failure, never a skip.
  console.log(`FAIL kept-places: it could not run. ${String(e.message).replaceAll(root + path.sep, '')}`);
  process.exitCode = 1;
}
