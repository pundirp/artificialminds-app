// Artificial Minds and the Law: the map of the states.
import { test } from '../lib/tests.mjs';
const page = ['artificial-minds-and-the-law/artificial-minds-and-the-law.html'];
// The letters of a state lie under its shape, so the hand goes to the place and not to the letters.
const onMap = async (t, st, calm) => { const b = await t.reach(`.fm-map-p .fm-l[data-st=${st}]`); await t.tapAt(b.x + b.width / 2, b.y + b.height / 2); await t.pause(calm); };
const name = (t) => t.words('#fm-read .fm-s.on .fm-name');

test('site-law-map', { pages: page, widths: [768, 1280], covers: ['.fm-tile', '.fm-l', '#fm-read', '.fm-close'] }, async (t) => {
  await t.open();
  await t.orientation('.fm-orient', '.fm-map', /Point at a state or a tile/);
  await t.expect(await name(t) === 'Ohio', `the map opens with "${await name(t)}" and Ohio is meant`);
  // Every tile of the key, one after another: its state and its two stories.
  const n = await t.p.locator('.fm-tile[data-st]').count();
  await t.expect(n >= 13, `the key shows ${n} states, thirteen were there`);
  for (let i = 0; i < n; i++) {
    const tile = t.p.locator('.fm-tile[data-st]').nth(i), state = await tile.getAttribute('aria-label');
    await t.press(tile, { calm: 200 });
    await t.expect(await name(t) === state, `${state} was pressed in the key and the strip tells of ${await name(t)}`);
    await t.expect((await t.p.locator('#fm-read .fm-s.on .fm-pt').allInnerTexts()).every((x) => x.trim().length > 15), `the strip of ${state} has an empty part`);
  }
  await t.key('Escape', 300);
  await t.expect(await name(t) === 'Ohio', 'Escape does not bring the map back to Ohio');
  // On the map itself.
  await onMap(t, 'TX', 300);
  await t.expect(await name(t) === 'Texas', 'Texas was pressed on the map and its story does not show');
  await t.expect(await t.p.locator('.fm-map-p .fm-l[data-st=TX]').getAttribute('aria-pressed') === 'true', 'the pressed state is not marked on the map');
  const link = t.p.locator('.fm-where a');
  if (await link.isVisible()) { await t.press(link, { calm: 700 }); await t.expect(await t.until(() => { const r = document.querySelector('#fm-read .fm-s.on .fm-name').getBoundingClientRect(); return r.top >= 0 && r.bottom <= innerHeight; }), 'the line "The facts are under the map" does not lead to them'); }
  t.did();
});
test('site-law-map-keys', { pages: page, widths: [1280] }, async (t) => {
  await t.open();
  await t.reach('.fm-map');
  await t.key('Tab');
  await t.p.locator('.fm-map-p .fm-l[tabindex="0"]').focus();
  const from = await t.p.evaluate(() => document.activeElement.getAttribute('data-st'));
  await t.key('ArrowDown', 250);
  const to = await t.p.evaluate(() => [document.activeElement.getAttribute('data-st'), document.activeElement.getAttribute('aria-label')]);
  await t.expect(to[0] && to[0] !== from, 'the arrow keys do not move from state to state');
  await t.key('Enter', 250);
  await t.expect(await name(t) === to[1], `Enter on ${to[1]} does not show its story`);
  t.did();
});
test('site-law-map-phone', { pages: page, widths: [375], covers: ['.fm-tile', '.fm-l', '#fm-read', '.fm-close'] }, async (t) => {
  await t.open();
  await t.orientation('.fm-orient', '.fm-map', /tap it/);
  const sheet = t.p.locator('#fm-sheet');
  await t.expect(!await sheet.isVisible(), 'the sheet with a state is open before a state is chosen');
  for (const [where, state] of [['.fm-tile[data-st=UT]', 'Utah'], [null, 'Texas']]) {
    if (where) await t.press(where, { calm: 900 }); else await onMap(t, 'TX', 900);
    if (!await t.expect(await sheet.isVisible(), `${state} was tapped and no sheet rises`)) continue;
    await t.expect((await t.words('#fm-sheet .fm-name')) === state, `${state} was tapped and the sheet tells of ${await t.words('#fm-sheet .fm-name')}`);
    const b = await sheet.boundingBox();
    await t.expect(b.x >= -1 && b.x + b.width <= t.width + 1 && b.y + b.height <= t.p.viewportSize().height + 2, 'the sheet stands partly outside the window');
    await t.press('#fm-sheet .fm-close', { calm: 400 });
    await t.expect(!await sheet.isVisible(), 'Close does not close the sheet');
  }
  t.did();
});
test('site-law-list', { pages: page, covers: ['#fm-all summary'] }, async (t) => {
  await t.open();
  await t.press('#fm-all > summary');
  const rows = t.p.locator('#fm-all li:visible');
  await t.expect(await rows.count() === 50, `the list of all 50 states shows ${await rows.count()}`);
  await t.expect((await rows.last().innerText()).trim().length > 40, 'a state in the list has no story');
  t.did();
});
