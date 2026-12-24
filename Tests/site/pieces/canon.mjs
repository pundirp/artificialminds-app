// The AI-Future Canon: the open book is whole in the window, and the keyboard stays in it. What it says is in outcomes/.
import { test } from '../lib/tests.mjs';
import { insideOf } from '../visit.mjs';
const page = ['AI-future-canon/ai-future-canon.html'];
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
    // The words in the open book are whole: nothing cut and nothing laid over them, as the page's own layout is measured.
    await insideOf(t, '#modal');
    await t.expect(async () => await t.until(() => document.getElementById('modalCover').naturalWidth > 0, null, 3000), `the cover of "${title}" does not show`);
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
