// One visit of one page at one width: what holds for every page, whatever it is about.
import { code } from './lib/reader.mjs';
import { THREE } from './crawl/pages.mjs';
import { FIXED } from './files-more.mjs';
import { ADDRESS, inside } from './lib/site.mjs';
import { COMPUTER, PHONE, test } from './lib/tests.mjs';

const MEASURE = code('../../pages/lib/measure.js'), LOOK = `(() => { const FACES = ${JSON.stringify(FIXED.typefaces)}; const seen = ${code('look.js')}; return seen; })()`, UNSEEN = code('unseen.js');
const SAYS = {
  SIDEWAYS: (f) => `a part of the page runs ${f.by} points past the side of the window, so the page slides sideways`,
  OFFSCREEN: (f) => `words run ${f.by} points past the side of the window`,
  BOX: (f) => `a control or table stands ${f.by} points past the side of the window`,
  CUT: (f) => `words are cut by ${f.by} points`,
  OVER: (f) => `words are printed over other words, ${f.by} points of them`,
  BROKEN: (f) => `a word is broken over ${f.by} lines`,
  SPILL: (f) => `words run ${f.by} points out of their button`,
  EMPTY: () => 'an empty frame stands where a picture belongs',
  LOST: () => 'a picture did not load, so its place is empty',
  STRETCHED: (f) => `a picture is pulled out of its shape by ${f.by} percent`,
  'NO-ALT': () => 'a picture has no words for a reader who cannot see it, and is not marked as decoration',
  'NO-NAME': () => 'a screen reader has no name to say for this control or drawing',
  SKIPPED: () => 'a heading skips a level, so the outline a screen reader reads has a hole',
  'NO-H1': () => 'the page has no main heading',
  FAINT: (f) => `words are too pale to read well: contrast ${f.by} to 1, ${f.need} is needed (${f.colour})${f.more ? `, in ${f.more + 1} places` : ''}`,
  ODD: () => 'the page shows words that a script left behind',
  TINY: (f) => `words stand ${f.by} points high, too small to read`,
  INKLESS: () => 'words in a drawing have the colour of the ground behind them, so nobody sees them',
  FACE: (f) => `words are set in "${f.by}", which is not the typeface of the site for them`,
  CRAMPED: (f) => `the lines of a paragraph are pressed together: ${f.by} times the size of the letters`,
  HELD: () => 'the page is longer than the window and a finger cannot scroll it',
  JOINED: () => 'there is no space between one paragraph and the next',
  'NO-COPY': () => 'the words of the page cannot be selected or copied',
  MARKS: (f) => `a finger that rests on the button marks its word${f.by > 1 ? `, and so on ${f.by} buttons` : ''}`,
  WIDE: () => 'the lines of the text are longer than 110 letters',
  TURNED: () => 'a picture stands upside down, on its side or mirrored',
  PURPLE: () => 'purple stands on the page',
};
// A date in the words changes every day, and the fault does not.
const undated = (s) => s.replace(/\b(?:January|February|March|April|May|June|July|August|September|October|November|December|Jan|Feb|Mar|Apr|Jun|Jul|Aug|Sep|Oct|Nov|Dec)\b/g, 'MONTH').replace(/\b[AP]M\b/g, 'TIME').replace(/\d+/g, '#');
export const report = async (t, id, f) => t.fault(`${SAYS[f.kind](f)} [${f.where} "${f.words}"]`, { id, key: f.kind === 'FAINT' ? `FAINT ${f.where} ${f.colour} "${undated(f.words)}", ${f.more + 1} place(s)` : `${f.kind} ${f.where} "${f.words}"`, by: f.by, box: f.box });

// Three things stand where no eye meets them, and the measuring takes them out: the back of a card that has not been turned,
// the inside of a closed card on the front page, and a link far to the left that only the Tab key brings in. Words that run
// from the foot to the top (the closed cards again) are out too: measure.js reads lines that lie flat. measure.js passes over everything of the class am-hide, so they wear it while it looks.
export async function measure(t) {
  await t.rest();
  await t.p.evaluate(() => {
    // What a closed list holds has a place on the page for the measuring, and none for the eye.
    for (const e of document.querySelectorAll('details:not([open]) > :not(summary)')) if (!e.classList.contains('am-hide')) { e.classList.add('am-hide'); e.setAttribute('data-site-hid', ''); }
    // Two lines end in dots because they are meant to, and run on behind them: the first words of a card in the two lists of Human or Machine, and
    // the title in the slim bar of an open appendix. Their boxes have to stand in the window. Any other line with dots is measured whole.
    for (const e of document.querySelectorAll('.pile .bit,.apx2-bt')) { const s = getComputedStyle(e), r = e.getBoundingClientRect(); if (s.textOverflow === 'ellipsis' && s.overflowX === 'hidden' && e.scrollWidth > e.clientWidth && r.left >= 0 && r.right <= innerWidth && !e.classList.contains('am-hide')) { e.classList.add('am-hide'); e.setAttribute('data-site-hid', ''); } }
    for (const e of document.querySelectorAll('[aria-hidden=true],.col:not(.is-open) > .col-in > .panel,.c-text,a,.skip')) {
      const s = getComputedStyle(e);
      if (!e.classList.contains('am-hide') && (e.matches('.panel') || s.writingMode !== 'horizontal-tb' || s.backfaceVisibility === 'hidden' || (s.position === 'absolute' && e.getBoundingClientRect().right < -200))) { e.classList.add('am-hide'); e.setAttribute('data-site-hid', ''); }
    }
  });
  const r = await t.p.evaluate(MEASURE);
  await t.p.evaluate(() => document.querySelectorAll('[data-site-hid]').forEach((e) => { e.classList.remove('am-hide'); e.removeAttribute('data-site-hid'); }));
  return r;
}

async function layout(t) {
  const r = await measure(t);
  t.did('site-layout', r.texts);
  for (const f of r.faults) if (SAYS[f.kind]) await report(t, 'site-layout', f);
}

// A figure that is wider than the page says so and can be scrolled, and one that fits says nothing.
async function wide(t) {
  // A note belongs to the wide box nearest to it.
  const list = await t.p.evaluate(() => [...document.querySelectorAll('.scroll-note')].map((note) => {
    let s = null;
    for (let up = note.parentElement, k = 0; up && !s && k < 2; up = up.parentElement, k++) s = [...up.querySelectorAll('*')].find((e) => /auto|scroll/.test(getComputedStyle(e).overflowX) && e.checkVisibility());
    const wide = !!s && s.scrollWidth > s.clientWidth + 1; if (s) s.scrollLeft = 9999; const moved = !!s && s.scrollLeft > 0; if (s) s.scrollLeft = 0;
    return { wide, moved, note: note.checkVisibility(), words: note.parentElement.textContent.replace(/\s+/g, ' ').trim().slice(0, 40) };
  }));
  for (const f of list) { await t.expect(f.wide === f.note, f.wide ? `a figure is wider than the page and no note says to scroll it: ${f.words}` : `a note says to scroll a figure that fits: ${f.words}`, { id: 'site-layout' }); if (f.wide) await t.expect(f.moved, `a figure that is wider than the page cannot be scrolled: ${f.words}`, { id: 'site-layout' }); }
}

// A screen that shows later on the way: its layout, and the look of its words and pictures, as site-loads has them for the first one.
export async function looks(t) {
  await layout(t); const seen = await t.p.evaluate(LOOK);
  for (const [list, id] of [['pictures', 'site-pictures'], ['names', 'site-names'], ['headings', 'site-headings'], ['contrast', 'site-contrast'], ['odd', 'site-contrast'], ['type', 'site-layout']]) for (const f of seen[list]) if (f.kind !== 'LOST') await report(t, id, f);
}

// The letters that stand in the page against the letters a reader sees, with scripts on.
export async function hiddenText(t, id = 'site-hidden-text') {
  const r = await t.p.evaluate(`(${UNSEEN})()`);
  t.did(id, r.seen);
  for (const x of r.lost.filter((y) => y.letters >= 12).slice(0, 8)) await t.fault(x.letters === 9999 ? `something over the page ${x.why} [${x.where} "${x.words}"]` : `${x.letters} of the page's ${r.letters} letters cannot be seen: this part ${x.why} [${x.where} "${x.words}"]`, { id, key: `UNSEEN ${x.why.replace(/\d+ percent/, '')} ${x.where} "${x.words.slice(0, 40)}"`, by: x.letters === 9999 ? undefined : x.letters, box: x.box });
}

// ---- the cards. Under the mouse and with the keyboard the picture of a card rises out of a paper pocket. A script finds the cards by the names of
// their lists, and it says nothing where it finds none: on 30 December 2026 the five at the end of the experiments stood still for ten hours. So here a
// card is what a reader sees, a framed link with a picture on the pink ground, and each page has a number that must be there at least.
const FIND = (menu) => {
  const pink = (c) => { const [r, g, b, a = 1] = c.match(/[\d.]+/g).map(Number); return a > .5 && r > 245 && r - g >= 4 && r - g < 20 && g > 230 && Math.abs(g - b) < 8; }, box = (e) => e.getBoundingClientRect(), drawn = (e) => [...e.querySelectorAll('*')].filter((x) => x.getClientRects().length).length;
  const list = [...document.querySelectorAll('a[href]')].filter((e) => {
    const img = e.querySelector('img'), s = getComputedStyle(e); if (!img || !!e.closest('#am-mini') !== menu || !e.checkVisibility() || !img.checkVisibility() || parseFloat(s.borderTopWidth) < .5 || s.borderTopStyle === 'none' || parseFloat(s.borderTopLeftRadius) < 6 || box(e).width < 60) return false;
    for (let a = img.parentElement; a && a !== e.parentElement; a = a.parentElement) if (pink(getComputedStyle(a).backgroundColor)) return true; return false;
  });
  const at = (e) => box(e.querySelector('img')).top - box(e).top, rest = list.map((e) => [at(e), drawn(e)]);
  window.siteTestCards = { list, up: (i) => at(list[i]) < rest[i][0] - 2 && drawn(list[i]) > rest[i][1], still: (i) => Math.abs(at(list[i]) - rest[i][0]) < .6 && drawn(list[i]) === rest[i][1] };
  // The list nearest around each card: the script knows the cards by their lists, so a list rises or stands still as a whole.
  const lists = [], near = (e) => e.closest('ol,ul') || e.parentElement; return list.map((e) => { const l = near(e); if (!lists.includes(l)) lists.push(l); return { name: e.textContent.replace(/\s+/g, ' ').trim().slice(0, 40), list: lists.indexOf(l) }; });
};
export async function cards(t, least, where, menu = false) {
  // The mouse still lies where the last press was, and a card may have come under it. It has to be down again before its place is taken.
  if (!t.touch) await t.p.mouse.move(3, await t.p.evaluate(() => innerHeight) - 3);
  await t.rest(); for (let last = '', same = 0, k = 0; same < 3 && k < 40; k++) { const now = await t.p.evaluate(() => [...document.querySelectorAll('a[href] img')].map((i) => { const a = i.closest('a'); return Math.round((i.getBoundingClientRect().top - a.getBoundingClientRect().top) * 10) + '.' + [...a.querySelectorAll('*')].filter((x) => x.getClientRects().length).length; }).join()); same = now === last ? same + 1 : 0; last = now; await t.pause(120); }
  const found = await t.p.evaluate(FIND, menu), names = found.map((x) => x.name); t.did('site-cards', names.length);
  // A new essay is in no list here, and has its cards under Continue reading like the others.
  if (!menu && !names.length && await t.p.evaluate(() => [...document.querySelectorAll('h2,h3')].some((h) => h.checkVisibility() && /^\s*continue reading\s*$/i.test(h.textContent)))) await t.fault('the page has the heading Continue reading, and no card was found there', { id: 'site-cards', key: 'CARDS never' });
  if (process.env.SITE_SHOW) console.log(`${names.length} cards ${where}: ${t.page} ${t.engine} ${t.width}`);
  await t.expect(names.length >= least, `${names.length} cards with a picture stand ${where}, and ${least} are meant`, { id: 'site-cards', key: `FEW ${where}` });
  if (t.width < 1000 || !names.length) return;
  // The first, the middle and the last of each list. On two pages the mouse goes to every card.
  const three = [...new Set(found.map((x) => x.list))].flatMap((l) => { const of = [...names.keys()].filter((i) => found[i].list === l); return [...new Set([of[0], of[of.length >> 1], of.at(-1)])]; }), all = EACH.includes(t.page) ? [...names.keys()] : three;
  const go = (i) => t.p.evaluate((i) => { const e = siteTestCards.list[i]; e.scrollIntoView({ block: 'center', behavior: 'instant' }); const r = e.getBoundingClientRect(); return [r.left + r.width / 2, r.top + r.height * .7]; }, i), is = (how, i) => t.until(([how, i]) => window.siteTestCards[how](i), [how, i], 2500);
  const away = async () => { await t.p.evaluate(() => document.activeElement?.blur()); await t.p.mouse.move(3, await t.p.evaluate(() => innerHeight) - 3); }, bad = { lift: [], down: [], key: [], move: [] };
  const calm = await t.p.evaluate(() => matchMedia('(prefers-reduced-motion: reduce)').matches);
  const quiet = async () => { for (const i of three) { await t.p.mouse.move(...await go(i)); await t.pause(450); if (!await t.p.evaluate((i) => window.siteTestCards.still(i), i)) bad.move.push(names[i]); } await away(); };
  if (!calm) {
    for (const [k, i] of all.entries()) { await t.p.mouse.move(...await go(i), { steps: 2 }); if (!await is('up', i)) bad.lift.push(names[i]); if (k && !await is('still', all[k - 1])) bad.down.push(names[all[k - 1]]); if (bad.lift.length > 4) break; }
    await away(); if (!bad.lift.length && !await is('still', all.at(-1))) bad.down.push(names[all.at(-1)]);
    // The same for a reader with a keyboard.
    if (!bad.lift.length) { await t.key('Tab', 120); for (const i of three) { await t.p.evaluate((i) => { document.documentElement.removeAttribute('data-ptr'); window.siteTestCards.list[i].focus(); }, i); if (!await is('up', i)) bad.key.push(names[i]); if (bad.key.length > 4) break; } await away(); await is('still', three.at(-1)); }
    await t.p.emulateMedia({ reducedMotion: 'reduce' });
  }
  await quiet(); if (!calm) await t.p.emulateMedia({ reducedMotion: 'no-preference' });
  for (const [k, says] of [['lift', 'does not rise under the mouse'], ['down', 'does not go down again when the mouse has left it'], ['key', 'does not rise for the keyboard'], ['move', 'moves for a reader who asked for less motion']]) for (const n of bad[k].slice(0, 5)) await t.fault(`the card "${n}" ${where} ${says}`, { id: 'site-cards', key: `${k} ${where} "${n}"` });
}
// How many cards a page has at least, once Load more was pressed: eleven articles at its end. Two pages have cards in the text as well. The menu has
// seventeen, and sixteen where the page itself is one of them. The experiments show their four on the last screen: site-experiments goes there.
const LEAST = { 'can-artificial-minds-feel/can-artificial-minds-feel.html': 20, 'folding-a-protein-folding-a-shirt/folding-a-protein-folding-a-shirt.html': 23 }, EACH = [THREE[1], 'can-artificial-minds-feel/can-artificial-minds-feel.html'];
async function pageCards(t) {
  const more = t.p.locator('button:visible').filter({ hasText: /^\s*Load more/ }).first(); if (await more.count()) { await t.press(more); await t.pause(500); }
  await cards(t, LEAST[t.page] || (await t.at('.cr-list').count() ? 11 : 0), 'on the page');
}
async function menuCards(t) {
  const more = t.at('#am-mini .am-more'); if (await more.isVisible()) await t.press(more);
  const line = t.at('#am-mini button[aria-expanded="false"]'); if (await line.count() && await line.isVisible()) { await t.press(line); await t.pause(400); }
  await cards(t, await t.at('#am-mini [aria-current=page]').count() ? 16 : 17, 'in the menu', true);
}

// The open menu, on every page: each word stays in its card, no card lies on another or runs out of the panel, each picture is there, and the end
// can be reached. A line that folds, as Experiments, opens what it holds and closes it again.
const FULL = async () => {
  const m = document.getElementById('am-mini'), box = (e) => e.getBoundingClientRect(), name = (e) => e.textContent.replace(/\s+/g, ' ').trim().slice(0, 40), bad = new Set(), range = document.createRange(), p = box(m); let read = 0;
  const items = [...m.querySelectorAll('li > *, button')].filter((e) => e.checkVisibility()), cards = items.filter((e) => e.localName !== 'button'); if (!cards.length) return { read, bad: ['it is empty'] };
  if (m.scrollWidth > m.clientWidth + 1) bad.add('it slides sideways');
  for (const e of items) {
    const r = box(e), walk = document.createTreeWalker(e, NodeFilter.SHOW_TEXT); if (r.left < p.left - 1 || r.right > p.right + 1) bad.add(`"${name(e)}" runs out of it`);
    for (let n; (n = walk.nextNode());) { if (!n.data.trim() || !n.parentElement.checkVisibility() || box(n.parentElement).width < 2) continue; read++; range.selectNodeContents(n); for (const q of range.getClientRects()) if (q.width > 1 && (q.left < r.left - 1 || q.right > r.right + 1 || q.bottom > r.bottom + 4)) bad.add(`a word runs out of its card "${name(e)}"`); }
  }
  cards.forEach((e, i) => { const a = box(e); for (const f of cards.slice(i + 1)) { const b = box(f); if (Math.min(a.right, b.right) - Math.max(a.left, b.left) > 2 && Math.min(a.bottom, b.bottom) - Math.max(a.top, b.top) > 2) bad.add(`"${name(e)}" and "${name(f)}" lie on each other`); } });
  const go = (y) => { m.scrollTo({ top: y, behavior: 'instant' }); return new Promise((f) => requestAnimationFrame(() => requestAnimationFrame(f))); }, at = m.scrollTop;
  await go(1e6); const low = items.reduce((a, b) => (box(b).bottom > box(a).bottom ? b : a)); if (box(low).bottom > Math.min(p.bottom, innerHeight) + 1) bad.add(`its end, "${name(low)}", cannot be reached`);
  for (const i of [...m.querySelectorAll('img')].filter((x) => x.checkVisibility())) { i.scrollIntoView({ block: 'nearest', behavior: 'instant' }); for (let k = 0; k < 60 && !(i.complete && i.naturalWidth); k++) await new Promise((f) => setTimeout(f, 100)); if (!i.naturalWidth) bad.add(`the picture ${(i.currentSrc || i.src).split('/').pop()} does not come`); }
  await go(at); return { read, bad: [...bad] };
};
// The articles in the menu of a window of any width. Three stand in the row on a tablet and four on a small computer. From 1200 on nobody counts them:
// the row holds as many as fit, and no card is wider than LARGEST, the width that it has in the menu of an article in a wide window (228.9 points, the
// owner's word of 30 December 2026). Nor are there more cards than that takes. Load more is there as long as an article is out of sight, and brings
// all of them. The cards of the experiments are the smaller ones.
const LARGEST = 230;
const ROW = () => {
  const m = document.getElementById('am-mini'), box = (e) => e.getBoundingClientRect(), panel = m.querySelector('.am-mini-in'), list = m.querySelector('.amv-list'), all = [...list.children], gap = parseFloat(getComputedStyle(list).columnGap) || 0, r = all.filter((e) => e.getClientRects().length).map((e) => box(e.firstElementChild)), five = [...m.querySelectorAll('.five li > *')].filter((e) => e.checkVisibility()).map((e) => box(e).width);
  return { all: all.length, on: r.length, rows: new Set(r.map((x) => Math.round(x.top))).size, card: Math.max(...r.map((x) => x.width)), least: Math.min(...r.map((x) => x.width)), room: box(panel).right - parseFloat(getComputedStyle(panel).paddingRight) - Math.max(...r.map((x) => x.right)) - gap, gap, more: m.querySelector('.am-more')?.checkVisibility() || false, five: Math.max(0, ...five), folds: [...m.querySelectorAll('button[aria-expanded=false][aria-controls]')].some((e) => e.checkVisibility()) };
};
// The windows, and how many articles stand there where that is fixed. The widest is for the front page alone: all articles fit there.
const WIDE = [[768, 1024, 3], [1024, 768, 4], [1512, 900], [1920, 1080], [2560, 1300]], WIDEST = [3440, 1440], ANY = [THREE[0], THREE[1], THREE[2], 'stillpoint/collection.html', 'site-map/site-map.html'];
async function wideMenu(t) {
  const back = t.p.viewportSize();
  for (const [width, height, many] of t.page === THREE[0] ? [...WIDE, WIDEST] : WIDE) {
    await t.p.setViewportSize({ width, height }); await t.band(); await t.press('.am-burger'); await t.rest(); await t.pause(300);
    const w = await t.p.evaluate(ROW), tell = (ok, says, key) => t.expect(ok, `in a window ${width} wide the menu ${says}`, { id: 'site-layout', key: `WIDE ${width} ${key}` });
    await tell(w.rows === 1, `has its articles in ${w.rows} rows before anybody presses Load more`, 'rows');
    if (many) await tell(w.on === many, `shows ${w.on} articles in its row, and ${many} are meant`, 'many');
    await tell(w.on === w.all || w.room < w.least, `has room for one more article beside the ${w.on} that it shows`, 'room');
    await tell(w.more === w.on < w.all, w.more ? 'shows all articles, and Load more as well' : `shows ${w.on} of ${w.all} articles, and no Load more`, 'more');
    await tell(w.five > 0 || w.folds, 'has no card of an experiment, and no line that opens them', 'no five');
    if (w.five && width > 900) await tell(w.five <= .8 * w.card, `has cards of experiments ${Math.round(w.five)} points wide beside articles of ${Math.round(w.card)}`, 'five');
    if (width >= 1200) await tell(w.card <= LARGEST, `has cards ${Math.round(w.card)} points wide, and ${LARGEST} is the largest`, 'card');
    if (width >= 1200 && w.on > 6 && w.on < w.all) await tell((w.on * w.card + w.gap) / (w.on - 1) > LARGEST - 2, `has ${w.on} cards of ${Math.round(w.card)} points, and one fewer would do`, 'small');
    if (w.more) { await t.press('#am-mini .am-more'); await t.rest(); const m = await t.p.evaluate(ROW); await tell(m.on === m.all && !m.more && Math.abs(m.card - w.card) < 1.5, `does not show all ${m.all} articles in the same size after Load more`, 'all'); }
    const f = await t.p.evaluate(FULL); for (const x of f.bad.slice(0, 4)) await tell(false, `is open: ${x}`, x);
    await tell(f.read > 0, 'is open, and none of its words was looked at', 'NEVER'); await t.key('Escape', 400);
    if (process.env.SITE_SHOW) console.log(`the menu of ${t.page} at ${width}: ${JSON.stringify(w)}`);
  }
  await t.p.setViewportSize(back); await t.band();
}
async function menu(t) {
  const look = async (when) => { await t.rest(); const f = await t.p.evaluate(FULL); await t.expect(f.read > 0, `the menu is open${when}, and none of its words was looked at`, { id: 'site-layout', key: 'MENU never' }); for (const x of f.bad.slice(0, 6)) await t.fault(`the menu is open${when}: ${x}`, { id: 'site-layout', key: `MENU ${x}` }); };
  await look('');
  if (t.phone) { const w = await t.p.evaluate(ROW); await t.expect(w.on === 4 && w.rows === 2, `the menu on a phone shows ${w.on} articles in ${w.rows} rows, and two rows of two are meant`, { id: 'site-layout', key: 'PHONE rows' }); }
  // Every button but Load more is a line that folds. It says what it holds, or nobody could tell whether it does its work.
  const lines = await t.p.evaluate(() => { const m = document.getElementById('am-mini'), all = [...m.querySelectorAll('button:not(.am-more)')], held = (b) => b.hasAttribute('aria-expanded') && b.getAttribute('aria-controls') || ''; return { ids: all.map(held).filter((i) => i && document.getElementById(i)), lost: all.filter((b) => !document.getElementById(held(b))).map((b) => b.textContent.trim().slice(0, 40)), shut: [...m.querySelectorAll('section')].filter((s) => ![...s.querySelectorAll('a')].some((a) => a.checkVisibility()) && !all.some((b) => s.contains(document.getElementById(held(b))))).map((s) => s.textContent.replace(/\s+/g, ' ').trim().slice(0, 40)) }; });
  for (const x of lines.lost) await t.fault(`the button "${x}" in the menu does not say what it opens, or that is not there`, { id: 'site-layout', key: `LINE ${x} lost` });
  for (const x of lines.shut) await t.fault(`a part of the menu shows none of its links, and no line opens it: "${x}"`, { id: 'site-layout', key: `PART ${x}` });
  for (const id of lines.ids) {
    const line = `#am-mini button[aria-controls="${id}"]`, is = (on) => t.until(([q, id, on]) => document.querySelector(q).getAttribute('aria-expanded') === String(on) && document.getElementById(id).checkVisibility() === on, [line, id, on], 3000), name = await t.words(line);
    await t.expect(await is(false), `the line ${name} in the menu is open before anybody presses it`, { id: 'site-layout', key: `LINE ${name} first` });
    await t.press(line); if (!await t.expect(await is(true), `the line ${name} in the menu was pressed, and what it holds does not show`, { id: 'site-layout', key: `LINE ${name} opens` })) continue;
    await look(` with ${name}`); await t.pause(300); await t.press(line); await t.expect(await is(false), `the line ${name} in the menu does not close again`, { id: 'site-layout', key: `LINE ${name} closes` });
  }
}

// The buttons of the bar answer at once, on every page, and Copy link copies the address of this page.
async function hands(t) {
  const has = await t.p.evaluate(() => {
    const w = window.siteTestBar = { copied: null }; try { Object.defineProperty(navigator, 'clipboard', { configurable: true, value: { writeText: (x) => { w.copied = x; return Promise.resolve(); } } }); } catch { /* then nothing is copied, and that is told */ }
    addEventListener('click', () => { w.at ??= performance.now(); }, true);
    const l = ['am-mini', 'share-panel'].filter((i) => document.getElementById(i)); for (const i of l) document.getElementById(i).addEventListener('beforetoggle', (e) => { if (e.newState === 'open') w[i] ??= performance.now() - w.at; }); return l;
  });
  for (const [id, button, name] of [['am-mini', '.am-burger', 'Menu'], ['share-panel', '.am-band-share', 'Share']]) if (has.includes(id)) {
    await t.p.evaluate(() => { delete window.siteTestBar.at; }); await t.band(); await t.press(button);
    const ms = await t.until((i) => window.siteTestBar[i] !== undefined, id, 1500) ? await t.p.evaluate((i) => window.siteTestBar[i], id) : Infinity;
    if (!await t.expect(ms < 1000, `${name} was pressed and ${ms === Infinity ? 'nothing opens' : `it opens only after ${Math.round(ms / 100) / 10} seconds`}`, { key: `SLOW ${name}` })) return;
    if (id === 'share-panel') { await t.press('#share-panel .sp-copy'); const own = ADDRESS + (t.page === 'index.html' ? '' : t.page), is = await t.p.evaluate(() => window.siteTestBar.copied); await t.expect(is === own, `Copy link copies ${is ? is.slice(0, 120) : 'nothing'}, and the page is ${own}`, { key: 'COPY' }); }
    if (id === 'am-mini' && [PHONE, COMPUTER].includes(`${t.engine} ${t.width}`)) await menu(t);
    if (id === 'am-mini') await menuCards(t);
    await t.key('Escape', 400);
    if (id === 'am-mini' && `${t.engine} ${t.width}` === COMPUTER && ANY.includes(t.page)) await wideMenu(t);
  }
}

// What looks like a fault and is the point of a figure: the white words of a hidden attack in Your Order Is on the Truck.
const BY_DESIGN = [['FAINT', '.hidden-line'], ['FAINT', '#fig-hidden-line > .hl-nw']];

// Two engines at two widths, and Firefox once: layout is where the engines differ.
const ALSO = ['site-layout', 'site-pictures', 'site-names', 'site-headings', 'site-contrast', 'site-way-back', 'site-hidden-text', 'site-cards'];
// Where cards must stand on the page: the foot of each essay. The menu's are counted in two windows, and the experiments show theirs at the end.
const HAVE_CARDS = ['stillpoint/collection.html', 'can-artificial-minds-feel/can-artificial-minds-feel.html', 'artificial-minds-and-the-law/artificial-minds-and-the-law.html', 'why-so-much-data/who-learns-faster-a-toddler-or-a-chatbot.html', 'artificial-mind-of-your-own/a-talking-machine-of-your-own.html', 'did-ai-write-this/a-likely-story.html',
  'A-Salon-of-Witnesses/who-killed-aldous-finch.html', 'A-Salon-of-Witnesses/how-attention-works-in-a-transformer.html', 'feeding-an-ai-agent-the-facts/your-order-is-on-the-truck.html', 'folding-a-protein-folding-a-shirt/folding-a-protein-folding-a-shirt.html', 'AI-future-canon/ai-future-canon.html', THREE[1]];
test('site-loads', { pages: (s) => s.pages, on: [PHONE, 'webkit 1280', 'chromium 375', COMPUTER, 'firefox 1280'], also: ALSO, must: { 'site-cards': HAVE_CARDS, 'site-pictures': ['index.html', ...HAVE_CARDS] } }, async (t) => {
  await t.open();
  const thrown = await t.readThrough(); if (thrown) await t.fault(`a reader who scrolls down is thrown back by ${thrown} points`, { key: 'THROWN' });
  // A picture that waits for the reader may have been passed too fast: go back to each and give it time.
  const until = Date.now() + 25000;
  for (const i of await t.p.evaluate(() => [...document.images].map((e, k) => (e.complete && e.naturalWidth) || !e.checkVisibility() ? -1 : k).filter((k) => k >= 0).slice(0, 25)))
    if (Date.now() < until && await t.p.evaluate((k) => { const r = document.images[k].getBoundingClientRect(); document.images[k].scrollIntoView({ block: 'center', behavior: 'instant' }); return r.width > 1; }, i)) await t.until((k) => document.images[k].complete && document.images[k].naturalWidth, i, 4000);
  // Folded lists are opened first: a reader opens them, and their words are measured like the rest.
  await t.p.evaluate(() => document.querySelectorAll('details').forEach((d) => { d.open = true; }));
  await t.pause(250);
  await layout(t);
  await wide(t);

  const seen = await t.p.evaluate(LOOK);
  // On a slow machine a picture can come later than the measuring. A reader who looks at its place sees it come: so go there
  // and wait. Only a picture that never comes is lost.
  const lost = seen.pictures.filter((f) => f.kind === 'LOST');
  for (const f of lost) {
    await t.p.evaluate((k) => document.images[k].scrollIntoView({ block: 'center', behavior: 'instant' }), f.index);
    f.came = await t.until((k) => document.images[k].complete && document.images[k].naturalWidth > 0, f.index, 12000);
  }
  seen.pictures = seen.pictures.filter((f) => !f.came);
  // White words in a drawing are right when a dark shape lies under them: a picture of the place tells.
  const inkless = [];
  for (const f of seen.pale.slice(0, 12)) if (!await t.hasInk(f.box)) inkless.push(f);
  seen.pale = inkless;
  t.did('site-pictures', seen.images); t.did('site-names', seen.named); t.did('site-headings', seen.heads); t.did('site-contrast', seen.texts);
  for (const [list, id] of [['pictures', 'site-pictures'], ['names', 'site-names'], ['headings', 'site-headings'], ['contrast', 'site-contrast'], ['odd', 'site-contrast'], ['pale', 'site-contrast'], ['type', 'site-layout']]) for (const f of seen[list]) if (!BY_DESIGN.some((x) => f.kind === x[0] && f.where.includes(x[1]))) await report(t, id, f);

  if (t.page.startsWith('artificial-minds-and-the-law/')) await t.expect(seen.states === 50, `${seen.states} states of the map were asked whether a resting finger marks their letters, and 50 are meant`, { id: 'site-layout', key: 'STATES never' });
  await t.expect(seen.asked > 0 || t.page === 'stats/stats.html', 'no button of the page was asked whether a resting finger marks its word', { id: 'site-layout', key: 'MARKS never' }); if (process.env.SITE_SHOW) console.log(`${seen.asked} buttons asked for marked words: ${t.page}`);

  // ---- words that stand in the page and that no reader sees
  await hiddenText(t);

  // ---- links: a way back, and the tab each opens in
  const links = await t.p.evaluate(() => [...document.querySelectorAll('a[href]')].map((a) => ({ href: a.getAttribute('href'), blank: a.target === '_blank', words: (a.getAttribute('aria-label') || a.textContent).replace(/\s+/g, ' ').trim().slice(0, 50),
    seen: a.checkVisibility(), nav: !!a.closest('.am-band,#am-mini,#site-menu,#site-menu-all,nav,footer,.backlink,.backnav,.backend,.endlink,.topnav'), share: !!a.closest('#share-panel') })));
  const home = t.page.startsWith('can-artificial-minds-feel/c0') ? 'can-artificial-minds-feel/can-artificial-minds-feel.html' : 'index.html';
  const back = links.filter((l) => l.seen && inside(l.href, t.page)?.file === home);
  t.did('site-way-back', links.filter((l) => l.seen && !l.share).length);
  if (t.page !== 'index.html') await t.expect(back.length, `the page has no visible link back to ${home === 'index.html' ? 'the front page' : 'its essay'}`, { id: 'site-way-back' });
  for (const l of links) {
    if (l.share || !l.seen) continue;
    const to = inside(l.href, t.page), outside = !to && /^https?:/.test(l.href), other = to && to.file !== t.page;
    if (l.seen && l.blank && /^\s*#/.test(l.href)) await t.fault(`a link to a place on the same page opens a second copy of the page [${l.words}]`, { id: 'site-way-back', shot: false });
    if (l.nav && l.blank && to && to.file === 'index.html') await t.fault(`the way back to the front page opens a second tab [${l.words}]`, { id: 'site-way-back', shot: false });
    if (outside && !l.blank) await t.fault(`a link to another site opens in the same tab, over the page: "${l.words}"`, { id: 'site-way-back', shot: false });
    if (other && !l.nav && !l.blank) t.note(`a link in the text to another page of the site opens in the same tab: "${l.words}"`, 'site-way-back');
    if (l.nav && l.blank && to) t.note(`a link in a menu, a list of parts or a foot opens a new tab: "${l.words}"`, 'site-way-back');
  }
  // ---- loading. Errors, lost files and outside hosts are told after every visit, by run.mjs.
  t.did('site-loads', await t.p.evaluate(() => document.body.innerText.trim().length));
  // How long the page could not answer while it opened. Chrome's engine alone tells.
  const stood = await t.p.evaluate(() => new Promise((f) => { let most = 0; try { new PerformanceObserver((l) => { for (const e of l.getEntries()) most = Math.max(most, e.duration); }).observe({ type: 'longtask', buffered: true }); } catch { /* another engine */ } setTimeout(() => f(Math.round(most)), 60); }));
  if (process.env.SITE_SHOW) console.log(`stood still ${stood} ms: ${t.page} ${t.engine} ${t.width}`);
  await t.expect(stood < 2000, `the page stood still for ${Math.round(stood / 100) / 10} seconds and answered nothing`, { key: 'FROZEN' });
  if ([PHONE, COMPUTER].includes(`${t.engine} ${t.width}`)) await hands(t);
  await pageCards(t);
  if (t.asked.length > 2) await t.fault(`the visit counter was asked ${t.asked.length} times on one visit`, { shot: false });
});

// The sizes between and beyond the three: a small phone, most of today's phones, a phone on its side, a small laptop, a wide
// screen. Layout alone. Then the window grows while the page is open, as it does when a reader turns an iPad on its side.
export const OTHER = [[320, 568], [430, 932], [844, 390], [1024, 768], [1920, 1080]];
test('site-other-sizes', { pages: (s) => s.pages, on: [COMPUTER, 'webkit 1280'], later: true, weight: () => 20 }, async (t) => {
  await t.open(t.page, { calm: true });
  const settle = async () => { await t.p.evaluate(() => document.fonts.ready.then(() => 0)); await t.readThrough(); await t.top(); return measure(t); };
  for (const [width, height] of OTHER) {
    await t.p.setViewportSize({ width, height }); await t.again();
    const r = await settle();
    t.did('site-other-sizes', r.texts);
    for (const f of r.faults) if (SAYS[f.kind]) await t.fault(`${SAYS[f.kind](f)} in a window ${width} wide [${f.where} "${f.words}"]`, { key: `${width} ${f.kind} ${f.where} "${f.words}"`, by: f.by, box: f.box });
  }
  await t.p.setViewportSize({ width: 768, height: 1024 }); await t.again();
  const before = new Set((await settle()).faults.map((f) => f.kind + f.where + f.words));
  await t.p.setViewportSize({ width: 1024, height: 768 }); await t.pause(500);
  const turned = (await measure(t)).faults.filter((f) => SAYS[f.kind] && !before.has(f.kind + f.where + f.words));
  if (turned.length) await t.fault(`when an iPad is turned on its side while the page is open, ${turned.length} place(s) of the page break, the first: ${SAYS[turned[0].kind](turned[0])} [${turned.at(-1).where} "${turned.at(-1).words}"]`, { key: `TURNED ${[...new Set(turned.map((f) => `${f.kind} ${f.where}`))].sort().join(', ')}`, box: turned.at(-1).box });
});

// One mode for each page, light or dark: the same on a device set to dark, no switch between the two, and no purple.
test('site-one-mode', { pages: (s) => s.pages }, async (t) => {
  const look = () => t.p.evaluate(() => [...document.querySelectorAll('html,body,body *')].filter((e) => !e.closest('svg *,script,style')).map((e) => { const s = getComputedStyle(e); return `${e.tagName.toLowerCase()} ${s.color} ${s.backgroundColor} ${s.filter} ${s.colorScheme}`; }).join('|'));
  // The pages colour the paper past their two ends when an observer says that an end is near, which it does a moment after the
  // page has loaded. An observer that starts later is told later, so after its word and one more frame the page's own have run.
  const told = () => t.p.evaluate(() => new Promise((f) => new IntersectionObserver((_, o) => { o.disconnect(); requestAnimationFrame(() => setTimeout(f, 50)); }).observe(document.body)));
  await t.open(t.page, { calm: true }); await told(); const day = await look();
  await t.open(t.page, { calm: true, dark: true }); await told(); const night = await look();
  for (const f of (await t.p.evaluate(LOOK)).colours) await report(t, 'site-one-mode', f);
  const box = await t.p.evaluate(() => [...document.querySelectorAll('button,a,label,[onclick],[role=switch]')].map((e) => (e.getAttribute('aria-label') || e.textContent).trim()).find((w) => /^(dark|light|night|day)( mode| theme)?$|(dark|light) mode/i.test(w)));
  await t.expect(!box, `the page has a switch between light and dark: "${box}"`, { key: 'SWITCH' });
  t.did();
  const a = day.split('|'), b = night.split('|'), other = b.filter((x, i) => x !== a[i]), n = a.length === b.length ? other.length : -1;
  await t.expect(n === 0, n < 0 ? 'on a device set to dark the page has other parts' : `on a device set to dark ${n} parts of the page change their colours: the page has one mode. The first: ${other[0]}`, { key: 'DARK' });
});

// The mark that shows where the keyboard is.
test('site-focus', { pages: (s) => s.pages, later: true }, async (t) => {
  await t.open(t.page, { calm: true });
  await t.key('Tab'); await t.key('Tab');              // the page now knows that the reader uses the keyboard
  const kinds = await t.p.evaluate(() => {
    const kinds = new Map();
    for (const e of document.querySelectorAll('a[href],button,summary,input,select,textarea,[tabindex="0"]')) {
      if (!e.checkVisibility({ visibilityProperty: true }) || e.disabled || e.closest('[aria-hidden=true],[inert]') || e.tabIndex < 0) continue;
      const r = e.getBoundingClientRect(); if (r.width < 2 || r.height < 2) continue;
      const k = e.tagName + '.' + (e.getAttribute('class') || '').split(/\s+/).slice(0, 2).join('.') + '<' + e.parentElement.tagName + '.' + (e.parentElement.getAttribute('class') || '').split(/\s+/)[0];
      if (!kinds.has(k)) { kinds.set(k, e); e.setAttribute('data-site-test', kinds.size); }
    }
    return [...kinds.keys()];
  });
  for (let i = 1; i <= kinds.length; i++) {
    const l = t.p.locator(`[data-site-test="${i}"]`);
    const look = () => l.evaluate((e) => { const f = (x, p) => { const s = getComputedStyle(x, p); return [s.outlineStyle !== 'none' && parseFloat(s.outlineWidth) ? s.outlineStyle + s.outlineWidth + s.outlineColor + s.outlineOffset : 'no ring', s.boxShadow, s.backgroundColor, s.backgroundImage, s.backgroundSize, parseFloat(s.borderTopWidth) + parseFloat(s.borderBottomWidth) ? s.borderColor + s.borderBottomWidth : '', s.textDecorationLine !== 'none' ? s.textDecorationLine + s.textDecorationColor : '', s.color, s.opacity, s.stroke].join('|'); };
      return [e, e.parentElement, ...[...e.querySelectorAll('*')].slice(0, 30)].map((x) => f(x) + f(x, '::before') + f(x, '::after')).join('\n'); });
    if (!await l.isVisible().catch(() => false)) continue;
    await l.evaluate((e) => { document.activeElement?.blur(); e.scrollIntoView({ block: 'center', behavior: 'instant' }); document.documentElement.removeAttribute('data-ptr'); });
    const rest = await look();
    await l.evaluate((e) => { document.documentElement.removeAttribute('data-ptr'); e.focus({ preventScroll: true }); });
    const here = await l.evaluate((e) => document.activeElement === e || e.contains(document.activeElement));
    await t.pause(30);
    if (here && await look() === rest) { await t.pause(250); if (await look() === rest) await t.fault(`a reader who moves with the Tab key cannot see that this control is reached: ${(await l.evaluate((e) => (e.getAttribute('aria-label') || e.textContent || e.id).replace(/\s+/g, ' ').trim())).slice(0, 50)} [${kinds[i - 1]}]`, { key: 'NO-FOCUS ' + kinds[i - 1] }); }
    t.did();
  }
});

// With scripts off every page still shows its own text, in order, with a way back.
test('site-scripts-off', { pages: (s) => s.pages, on: ['chromium 375'], later: true }, async (t) => {
  // Each heading, sentence and list line of the page, with whether a reader can see it. Words that a noscript part of the
  // page hides on purpose, to show others in their place, are left out: the page's own noscript style names them.
  const swapped = [...t.site.text(t.page).matchAll(/<noscript>([\s\S]*?)<\/noscript>/g)].flatMap((m) => [...m[1].matchAll(/([^{}<>]+)\{[^}]*display\s*:\s*none/g)].map((x) => x[1].trim())).filter(Boolean).join(',');
  const read = () => t.p.evaluate((swapped) => {
    const out = [];
    for (const e of document.body.querySelectorAll('h1,h2,h3,h4,p,li,figcaption,dt,dd,blockquote,td,th,summary')) {
      if (e.closest('script,template,[popover],#share-panel,[aria-hidden=true],.am-band') || e.querySelector('p,li,h2,h3') || swapped && e.closest(swapped)) continue;
      const w = e.textContent.replace(/[\s\u00a0]+/g, ' ').trim(), r = e.getBoundingClientRect();
      const d = e.closest('details:not([open])'), folded = d && !e.closest('summary');
      if (w.length > 1) out.push([w, folded ? d.querySelector('summary').checkVisibility() : e.checkVisibility({ opacityProperty: true, visibilityProperty: true }) && r.width > 2 && r.height > 2, /^H/.test(e.tagName)]);
    }
    return out;
  }, swapped);
  await t.open(t.page);
  await t.readThrough();
  const on = await read();
  await t.open(t.page, { scripts: false });
  const off = await read(), shown = new Set(off.filter((x) => x[1]).map((x) => x[0]));
  const inFile = new Set(off.map((x) => x[0]));
  await t.expect(off.some((x) => x[1] && x[2]), 'with scripts off the page shows no heading');
  const all = off.reduce((n, x) => n + (x[1] ? x[0].length : 0), 0);
  await t.expect(all > 100 || await t.p.locator('noscript').count(), `with scripts off the page shows ${all} letters and no word on why`);
  // Short lines that go are the words of buttons that are not there ("0 of 10 chosen"): told, no fault. A heading or a sentence is.
  const gone = on.filter((x) => x[1] && inFile.has(x[0]) && !shown.has(x[0])), lost = gone.filter((x) => x[2] || x[0].length > 90);
  if (gone.length > lost.length) t.note(`with scripts off ${gone.length - lost.length} short line(s) about buttons are hidden, the first: "${gone.find((x) => !lost.includes(x))[0].slice(0, 70)}"`);
  if (lost.length) await t.fault(`with scripts off ${lost.length} piece(s) of the page's text stay hidden, the first: "${lost[0][0].slice(0, 80)}"`, { key: `OFF-HIDDEN "${lost[0][0].slice(0, 50)}"`, by: lost.length });
  const never = off.filter((x) => !x[1] && x[0].length > 60 && !gone.some((y) => y[0] === x[0]));
  if (never.length) t.note(`with scripts off ${never.length} longer piece(s) of text wait for a press that cannot come, the first: "${never[0][0].slice(0, 80)}"`);
  const heads = (list, other) => list.filter((x) => x[2] && x[1] && other.some((y) => y[2] && y[1] && y[0] === x[0])).map((x) => x[0]).join('\n');
  await t.expect(heads(on, off) === heads(off, on), 'with scripts off the headings stand in another order');
  if (t.page !== 'index.html') await t.expect(await t.p.evaluate((h) => [...document.querySelectorAll('a[href]')].some((a) => a.checkVisibility() && (new URL(a.href).pathname.endsWith(h) || new URL(a.href).pathname === '/')), t.page.startsWith('can-artificial-minds-feel/c0') ? '/can-artificial-minds-feel.html' : '/index.html'), 'with scripts off the page has no way back');
  if (await t.p.evaluate(() => document.documentElement.scrollWidth > innerWidth + 1)) await t.fault('with scripts off the page slides sideways');
  t.did();
});
