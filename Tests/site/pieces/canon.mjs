// The AI-Future Canon: the book cards and the open book, the three buttons over the next fifty, the table.
import { test } from '../lib/tests.mjs';
import { insideOf } from '../visit.mjs';
const page = ['AI-future-canon/ai-future-canon.html'];
// The open book against the site's own list: every word and number that is that book's and no other's.
const wrong = async (t, id) => {
  const b = t.facts.books[id];
  const shown = await t.p.evaluate(() => { const w = (i) => document.getElementById(i).textContent, bar = (i) => Math.round(parseFloat(document.getElementById(i).style.width)); return { title: w('modalTitle'), author: w('modalByline').replace(/^by /, ''), shelf: w('modalShelf'), story: w('modalSynopsis'), power: w('mPPv'), powerBar: bar('mPP'), preparation: w('mPrepv'), preparationBar: bar('mPrep'), buy: document.getElementById('modalBuy').href, cover: decodeURI(document.getElementById('modalCover').src), elders: [...document.querySelectorAll('#modalVerdicts .verdict')].map((e) => [e.querySelector('.verdict-elder').textContent, e.querySelector('p').textContent]) }; });
  const bad = [], check = (what, ok, is) => { if (!ok) bad.push(`its ${what} is "${String(is).slice(0, 60)}"`); };
  check('title', t.same(shown.title, b.title), shown.title);
  check('author', t.same(shown.author, b.author), shown.author);
  check('line of shelf, rank, kind and year', t.same(shown.shelf, `${b.shelf} · ${b.rank} · ${b.kind} · ${b.year}`), shown.shelf);
  check('story', t.starts(shown.story, b.story), shown.story);
  check('predictive power', shown.power === b.power + '%' && shown.powerBar === b.power, `${shown.power}, drawn ${shown.powerBar}`);
  check('preparation', shown.preparation === b.preparation + '%' && shown.preparationBar === b.preparation, `${shown.preparation}, drawn ${shown.preparationBar}`);
  check('way to buy', new RegExp(`^https://www\\.amazon\\.com/dp/${b.buy}\\b`).test(shown.buy), shown.buy);
  check('cover', shown.cover.endsWith('/' + b.cover), shown.cover);
  check('elders', shown.elders.length === 3 && shown.elders.every(([who, words], i) => who === ['The Historian', 'The Builder', 'The Sage'][i] && t.starts(words, b.elders[i])), shown.elders.map((e) => e.join(': ').slice(0, 30)).join(' / '));
  return bad;
};
const isOpen = (t) => t.until(() => document.getElementById('modal').classList.contains('open'), null, 3000), isShut = (t) => t.until(() => !document.getElementById('modal').classList.contains('open'), null, 3000);

test('site-canon-book', { pages: page, covers: ['.card', '#modal button'] }, async (t) => {
  await t.open();
  await t.orientation('.section-head p', '#ficCol', /Click any book for its full story/);
  const ways = ['close', 'escape', 'back', 'beside'], n = await t.p.locator('.card[data-id]').count(), books = Object.keys(t.facts.books).length;
  await t.expect(n === books, `the site's list has ${books} books and the page shows ${n}`);
  for (const [k, i] of [0, 7, 15, n - 1].entries()) {
    const card = t.p.locator('.card[data-id]').nth(i), title = (await card.getAttribute('aria-label')).replace('Open details for ', '');
    await t.press(card, { calm: 500 });
    if (!await t.expect(async () => await isOpen(t), `"${title}" was pressed and no book opens`)) continue;
    await t.expect(async () => await t.words('#modalTitle') === title.replace(/\s+/g, ' '), async () => `"${title}" was pressed and "${await t.words('#modalTitle')}" opens`);
    const id = await card.getAttribute('data-id');
    await t.expect(async () => !(await wrong(t, id)).length, async () => `"${title}" was opened and it is not that book: ${(await wrong(t, id)).join('; ')}`);
    // The words in the open book are whole: nothing cut and nothing laid over them, as the page's own layout is measured.
    await insideOf(t, '#modal');
    await t.expect(async () => (await t.words('#modalSynopsis')).length > 80 && (await t.words('#modalByline')).length > 5, `the open book "${title}" has no story or no author`);
    await t.expect(async () => /^\d+%$/.test(await t.words('#mPPv')) && /^\d+%$/.test(await t.words('#mPrepv')), `the open book "${title}" lacks a score`);
    await t.expect(async () => await t.p.locator('#modalVerdicts .verdict').count() === 3, `the open book "${title}" does not hold the words of the three elders`);
    await t.expect(async () => await t.until(() => document.getElementById('modalCover').naturalWidth > 0, null, 3000), `the cover of "${title}" does not show`);
    await t.expect(async () => /^https:\/\/www\.amazon\.com\//.test(await t.p.locator('#modalBuy').getAttribute('href')), `"${title}" has no way to buy it`);
    await t.expect(async () => await t.p.evaluate(() => { const d = document.querySelector('.modal-dialog'), r = d.getBoundingClientRect(), m = document.getElementById('modal'); return r.left >= -1 && r.right <= innerWidth + 1 && d.scrollWidth <= d.clientWidth + 1 && (r.bottom <= innerHeight + 1 || /auto|scroll/.test(getComputedStyle(m).overflowY + getComputedStyle(d).overflowY)); }), 'the open book is wider than the window, or its end cannot be reached');
    const way = ways[k];
    if (way === 'close') await t.press('#modalClose', { calm: 500 }); else if (way === 'escape') await t.key('Escape', 500); else if (way === 'back') { await t.p.goBack().catch(() => {}); await t.pause(500); } else await t.tapAt(4, 4);
    await t.expect(async () => await isShut(t), { close: 'the X does not close the book', escape: 'Escape does not close the book', back: "the browser's Back does not close the book", beside: 'a press beside the book does not close it' }[way]);
    await t.expect(t.p.url().includes('ai-future-canon'), 'closing the book leaves the page');
    await t.expect(async () => await t.p.evaluate(() => getComputedStyle(document.body).overflowY !== 'hidden'), 'after the book is closed the page cannot be scrolled');
  }
  t.did();
});
test('site-canon-book-keys', { pages: page, widths: [1280] }, async (t) => {
  await t.open();
  await t.p.locator('.card[data-id]').nth(3).focus();
  await t.key('Enter', 400);
  if (!await t.expect(async () => await isOpen(t), 'Enter on a book does not open it')) return;
  for (let i = 0; i < 8; i++) { await t.key('Tab', 40); if (!await t.expect(async () => await t.p.evaluate(() => document.getElementById('modal').contains(document.activeElement)), 'the Tab key leaves the open book for the page behind it')) break; }
  await t.key('Escape', 500);
  await t.expect(async () => await isShut(t) && await t.p.evaluate(() => document.activeElement === document.querySelectorAll('.card[data-id]')[3]), 'after the book is closed the keyboard is not back on its card');
  t.did();
});
