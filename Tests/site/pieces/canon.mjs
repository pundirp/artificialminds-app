// The AI-Future Canon: the book cards and the open book, the three buttons over the next fifty, the table.
import { test } from '../lib/tests.mjs';
const page = ['AI-future-canon/ai-future-canon.html'];
const isOpen = (t) => t.until(() => document.getElementById('modal').classList.contains('open'), null, 3000), isShut = (t) => t.until(() => !document.getElementById('modal').classList.contains('open'), null, 3000);

test('site-canon-book', { pages: page, covers: ['.card', '#modal button'] }, async (t) => {
  await t.open();
  await t.orientation('.section-head p', '#ficCol', /Click any book for its full story/);
  const ways = ['close', 'escape', 'back', 'beside'], n = await t.p.locator('.card[data-id]').count();
  await t.expect(n === 70, `the page promises 70 books and shows ${n}`);
  for (const [k, i] of [0, 7, 15, n - 1].entries()) {
    const card = t.p.locator('.card[data-id]').nth(i), title = (await card.getAttribute('aria-label')).replace('Open details for ', '');
    await t.press(card, { calm: 500 });
    if (!await t.expect(await isOpen(t), `"${title}" was pressed and no book opens`)) continue;
    await t.expect(await t.words('#modalTitle') === title.replace(/\s+/g, ' '), `"${title}" was pressed and "${await t.words('#modalTitle')}" opens`);
    await t.expect((await t.words('#modalSynopsis')).length > 80 && (await t.words('#modalByline')).length > 5, `the open book "${title}" has no story or no author`);
    await t.expect(/^\d+%$/.test(await t.words('#mPPv')) && /^\d+%$/.test(await t.words('#mPrepv')), `the open book "${title}" lacks a score`);
    await t.expect(await t.p.locator('#modalVerdicts .verdict').count() === 3, `the open book "${title}" does not hold the words of the three elders`);
    await t.expect(await t.until(() => document.getElementById('modalCover').naturalWidth > 0, null, 3000), `the cover of "${title}" does not show`);
    await t.expect(/^https:\/\/www\.amazon\.com\//.test(await t.p.locator('#modalBuy').getAttribute('href')), `"${title}" has no way to buy it`);
    await t.expect(await t.p.evaluate(() => { const d = document.querySelector('.modal-dialog'), r = d.getBoundingClientRect(), m = document.getElementById('modal'); return r.left >= -1 && r.right <= innerWidth + 1 && d.scrollWidth <= d.clientWidth + 1 && (r.bottom <= innerHeight + 1 || /auto|scroll/.test(getComputedStyle(m).overflowY + getComputedStyle(d).overflowY)); }), 'the open book is wider than the window, or its end cannot be reached');
    const way = ways[k];
    if (way === 'close') await t.press('#modalClose', { calm: 500 }); else if (way === 'escape') await t.key('Escape', 500); else if (way === 'back') { await t.p.goBack().catch(() => {}); await t.pause(500); } else await t.tapAt(4, 4);
    await t.expect(await isShut(t), { close: 'the X does not close the book', escape: 'Escape does not close the book', back: "the browser's Back does not close the book", beside: 'a press beside the book does not close it' }[way]);
    await t.expect(t.p.url().includes('ai-future-canon'), 'closing the book leaves the page');
    await t.expect(await t.p.evaluate(() => getComputedStyle(document.body).overflowY !== 'hidden'), 'after the book is closed the page cannot be scrolled');
  }
  t.did();
});
test('site-canon-book-keys', { pages: page, widths: [1280] }, async (t) => {
  await t.open();
  await t.p.locator('.card[data-id]').nth(3).focus();
  await t.key('Enter', 400);
  if (!await t.expect(await isOpen(t), 'Enter on a book does not open it')) return;
  for (let i = 0; i < 8; i++) { await t.key('Tab', 40); if (!await t.expect(await t.p.evaluate(() => document.getElementById('modal').contains(document.activeElement)), 'the Tab key leaves the open book for the page behind it')) break; }
  await t.key('Escape', 500);
  await t.expect(await isShut(t) && await t.p.evaluate(() => document.activeElement === document.querySelectorAll('.card[data-id]')[3]), 'after the book is closed the keyboard is not back on its card');
  t.did();
});
test('site-canon-filter', { pages: page, covers: ['.chip'] }, async (t) => {
  await t.open();
  const cards = t.p.locator('.grid .card[data-kind]:visible'), all = await cards.count();
  await t.expect(all === 50, `the next fifty shows ${all} books`);
  const got = {};
  for (const f of ['fiction', 'nonfiction']) {
    await t.press(`.chip[data-filter=${f}]`, { calm: 300 });
    got[f] = await cards.count();
    await t.expect(got[f] > 0 && got[f] === await t.p.locator(`.grid .card[data-kind=${f}]:visible`).count(), `the button for ${f} leaves other books on the page, or none`);
    await t.expect(await t.p.locator(`.chip[data-filter=${f}]`).getAttribute('aria-pressed') === 'true', `the button for ${f} is not marked as chosen`);
  }
  await t.expect(got.fiction + got.nonfiction === all, `${got.fiction} fiction and ${got.nonfiction} nonfiction do not add up to ${all}`);
  await t.press('.chip[data-filter=all]', { calm: 300 });
  await t.expect(await cards.count() === all, 'All 50 does not bring every book back');
  t.did();
});
test('site-canon-table', { pages: page, covers: ['#full-table summary'] }, async (t) => {
  await t.open();
  await t.press('.partnav a[href="#full-table"]', { calm: 700 });
  await t.expect(await t.p.evaluate(() => { const d = document.getElementById('full-table'), r = d.getBoundingClientRect(); return d.open && r.top < innerHeight && r.bottom > 0; }), 'Full table does not open the table and go to it');
  const rows = await t.p.locator('#full-table tbody tr').count();
  await t.expect(rows === 70, `the full table shows ${rows} books, 70 are promised`);
  await t.press('#full-table > summary', { calm: 300 });
  await t.expect(await t.p.evaluate(() => !document.getElementById('full-table').open), 'the table does not fold away again');
  t.did();
});
