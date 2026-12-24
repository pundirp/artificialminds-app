// Artificial Minds and the Law: the map of the states.
import { test } from '../lib/tests.mjs';
import { insideOf } from '../visit.mjs';
const page = ['artificial-minds-and-the-law/artificial-minds-and-the-law.html'];
// The letters of a state lie under its shape, so the hand goes to the place and not to the letters.
const onMap = async (t, st, calm) => { const b = await t.reach(`.fm-map-p .fm-l[data-st=${st}]`); await t.tapAt(b.x + b.width / 2, b.y + b.height / 2); await t.pause(calm); };
// Which story shows for which state is in outcomes/ and crawl/checks.mjs. Here: the sheet of a phone lies whole in the window.
test('site-law-map-phone', { pages: page, widths: [375], covers: ['.fm-tile', '.fm-l', '#fm-read', '.fm-close', '.fm-st', '.fm-lift', '.fm-hit'] }, async (t) => {
  await t.open();
  await t.orientation('.fm-orient', '.fm-map', /tap it/);
  const sheet = t.p.locator('#fm-sheet');
  await t.expect(async () => !await sheet.isVisible(), 'the sheet with a state is open before a state is chosen');
  for (const [where, state] of [['.fm-tile[data-st=UT]', 'Utah'], [null, 'Texas'], ['.fm-tile[data-st=CA]', 'California']]) {
    if (where) await t.press(where, { calm: 900 }); else await onMap(t, 'TX', 900);
    if (!await t.expect(async () => await sheet.isVisible(), `${state} was tapped and no sheet rises`)) continue;
    await t.expect(async () => (await t.words('#fm-sheet .fm-name')) === state, async () => `${state} was tapped and the sheet tells of ${await t.words('#fm-sheet .fm-name')}`);
    await insideOf(t, '#fm-sheet');
    const b = await sheet.boundingBox();
    await t.expect(b.x >= -1 && b.x + b.width <= t.width + 1 && b.y + b.height <= t.p.viewportSize().height + 2, 'the sheet stands partly outside the window');
    await t.press('#fm-sheet .fm-close', { calm: 400 });
    await t.expect(async () => !await sheet.isVisible(), 'Close does not close the sheet');
  }
  t.did();
});
