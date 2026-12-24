// Artificial Minds and the Law: the map of the states.
import { test } from '../lib/tests.mjs';
import { insideOf } from '../visit.mjs';
const page = ['artificial-minds-and-the-law/artificial-minds-and-the-law.html'];
// The letters of a state lie under its shape, so the hand goes to the place and not to the letters.
const onMap = async (t, st, calm) => { const b = await t.reach(`.fm-map-p .fm-l[data-st=${st}]`); await t.tapAt(b.x + b.width / 2, b.y + b.height / 2); await t.pause(calm); };
// The state that shows against the list of all 50 states in the file: its name, its group, and both of its stories.
const wrong = async (t, st, box = '#fm-read .fm-s.on') => {
  const s = t.facts.states[st], is = await t.p.evaluate((box) => { const b = document.querySelector(box); return b && { name: b.querySelector('.fm-name').textContent, group: b.querySelector('.fm-cat').textContent, stories: [...b.querySelectorAll('.fm-pt')].map((e) => e.textContent), colour: b.querySelector('.fm-sw')?.getAttribute('class') || '' }; }, box);
  if (!is) return ['nothing shows'];
  const bad = [], group = t.facts.groups[s.group].name.replace(/\.$/, '');
  if (!t.same(is.name, s.name)) bad.push(`it tells of ${is.name}`);
  if (!t.same(is.group, group) || !is.colour.split(' ').includes(s.group)) bad.push(`it stands under "${is.group}", and its group is "${group}"`);
  if (!t.starts(is.stories[0], s.law)) bad.push(`its story about personhood reads "${(is.stories[0] || '').slice(0, 60)}"`);
  if (!t.starts(is.stories[1], s.chatbots)) bad.push(`its story about chatbots reads "${(is.stories[1] || '').slice(0, 60)}"`);
  return bad;
};
const isIt = (t, st, how, box) => t.expect(async () => !(await wrong(t, st, box)).length, async () => `${t.facts.states[st].name} was ${how}, and ${(await wrong(t, st, box)).join('; ')}`);
const name = (t) => t.words('#fm-read .fm-s.on .fm-name');

test('site-law-map-phone', { pages: page, widths: [375], covers: ['.fm-tile', '.fm-l', '#fm-read', '.fm-close', '.fm-st', '.fm-lift', '.fm-hit'] }, async (t) => {
  await t.open();
  await t.orientation('.fm-orient', '.fm-map', /tap it/);
  const sheet = t.p.locator('#fm-sheet');
  await t.expect(async () => !await sheet.isVisible(), 'the sheet with a state is open before a state is chosen');
  for (const [where, state, st] of [['.fm-tile[data-st=UT]', 'Utah', 'UT'], [null, 'Texas', 'TX'], ['.fm-tile[data-st=CA]', 'California', 'CA']]) {
    if (where) await t.press(where, { calm: 900 }); else await onMap(t, 'TX', 900);
    if (!await t.expect(async () => await sheet.isVisible(), `${state} was tapped and no sheet rises`)) continue;
    await t.expect(async () => (await t.words('#fm-sheet .fm-name')) === state, async () => `${state} was tapped and the sheet tells of ${await t.words('#fm-sheet .fm-name')}`);
    await isIt(t, st, 'tapped', '#fm-sheet');
    await insideOf(t, '#fm-sheet');
    const b = await sheet.boundingBox();
    await t.expect(b.x >= -1 && b.x + b.width <= t.width + 1 && b.y + b.height <= t.p.viewportSize().height + 2, 'the sheet stands partly outside the window');
    await t.press('#fm-sheet .fm-close', { calm: 400 });
    await t.expect(async () => !await sheet.isVisible(), 'Close does not close the sheet');
  }
  t.did();
});
