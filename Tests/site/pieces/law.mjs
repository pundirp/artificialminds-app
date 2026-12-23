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

test('site-law-map', { pages: page, widths: [768, 1280], covers: ['.fm-tile', '.fm-l', '#fm-read', '.fm-close', '.fm-st', '.fm-lift', '.fm-hit'] }, async (t) => {
  await t.open();
  await t.orientation('.fm-orient', '.fm-map', /Point at a state or a tile/);
  await t.expect(async () => await name(t) === 'Ohio', async () => `the map opens with "${await name(t)}" and Ohio is meant`);
  // Every tile of the key, one after another: its state and its two stories.
  const n = await t.p.locator('.fm-tile[data-st]').count();
  await t.expect(n >= 13, `the key shows ${n} states, thirteen were there`);
  for (let i = 0; i < n; i++) {
    const tile = t.p.locator('.fm-tile[data-st]').nth(i), state = await tile.getAttribute('aria-label');
    await t.press(tile, { calm: 200 });
    await t.expect(async () => await name(t) === state, async () => `${state} was pressed in the key and the strip tells of ${await name(t)}`);
    await isIt(t, await tile.getAttribute('data-st'), 'pressed in the key');
    await t.expect(async () => (await t.p.locator('#fm-read .fm-s.on .fm-pt').allInnerTexts()).every((x) => x.trim().length > 15), `the strip of ${state} has an empty part`);
  }
  await t.key('Escape', 300);
  await t.expect(async () => await name(t) === 'Ohio', 'Escape does not bring the map back to Ohio');
  // On the map itself.
  await onMap(t, 'TX', 300);
  await t.expect(async () => await name(t) === 'Texas', 'Texas was pressed on the map and its story does not show');
  await t.expect(async () => await t.p.locator('.fm-map-p .fm-l[data-st=TX]').getAttribute('aria-pressed') === 'true', 'the pressed state is not marked on the map');
  const link = t.p.locator('.fm-where a');
  if (await link.isVisible()) { await t.press(link, { calm: 700 }); await t.expect(async () => await t.until(() => { const r = document.querySelector('#fm-read .fm-s.on .fm-name').getBoundingClientRect(); return r.top >= 0 && r.bottom <= innerHeight; }), 'the line "The facts are under the map" does not lead to them'); }
  t.did();
});
// Every one of the fifty on the map. The hand goes to the middle of the state's letters, where its shape lies. The middle of
// Hawaii is water: there it goes to the nearest island.
test('site-law-every-state', { pages: page, widths: [1280] }, async (t) => {
  await t.open();
  await t.reach('.fm-map-p');
  const ids = await t.p.evaluate(() => [...document.querySelectorAll('.fm-map-p .fm-l[data-st]')].map((e) => e.getAttribute('data-st')));
  await t.expect(new Set(ids).size === 50 && Object.keys(t.facts.states).every((s) => ids.includes(s)), `the map names ${new Set(ids).size} states`);
  for (const st of ids) {
    if (!t.facts.states[st]) continue;
    const at = await t.p.evaluate((st) => { const r = document.querySelector(`.fm-map-p .fm-l[data-st=${st}]`).getBoundingClientRect(), x = r.x + r.width / 2, y = r.y + r.height / 2; if (st !== 'HI') return [x, y]; for (let d = 0; d < 70; d += 3) for (let a = 0; a < 6.3; a += .5) { const p = [x + d * Math.cos(a), y + d * Math.sin(a)]; if (document.elementFromPoint(...p)?.closest('[data-st]')?.getAttribute('data-st') === st) return p; } return [x, y]; }, st);
    await t.p.mouse.move(at[0] - 3, at[1] - 2); await t.p.mouse.move(at[0], at[1]); await t.p.mouse.down(); await t.p.mouse.up(); await t.pause(40);
    await isIt(t, st, 'pressed on the map');
    t.did();
  }
});
test('site-law-map-keys', { pages: page, widths: [1280] }, async (t) => {
  await t.open();
  await t.reach('.fm-map');
  await t.key('Tab');
  await t.p.locator('.fm-map-p .fm-l[tabindex="0"]').focus();
  const from = await t.p.evaluate(() => document.activeElement.getAttribute('data-st'));
  await t.key('ArrowDown', 250);
  let to = [];
  await t.expect(async () => { to = await t.p.evaluate(() => [document.activeElement.getAttribute('data-st'), document.activeElement.getAttribute('aria-label')]); return to[0] && to[0] !== from; }, 'the arrow keys do not move from state to state');
  await t.key('Enter', 250);
  await t.expect(async () => await name(t) === to[1], `Enter on ${to[1]} does not show its story`);
  t.did();
});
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
test('site-law-list', { pages: page, covers: ['#fm-all summary'] }, async (t) => {
  await t.open();
  await t.press('#fm-all > summary');
  const rows = t.p.locator('#fm-all li:visible');
  await t.expect(async () => await rows.count() === 50, async () => `the list of all 50 states shows ${await rows.count()}`);
  const list = await t.p.evaluate(() => [...document.querySelectorAll('#fm-all li')].map((e) => [e.getAttribute('data-st'), ...['.fm-n', '.fm-p', '.fm-c'].map((q) => e.querySelector(q).innerText)]));
  for (const [st, name, law, bots] of list) { const s = t.facts.states[st]; await t.expect(s && t.same(name, s.name) && t.starts(law, s.law) && t.starts(bots, s.chatbots), `in the list of all states ${name} does not have its own stories`, { shot: false }); }
  t.did();
});
