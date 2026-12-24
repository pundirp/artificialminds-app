// Still Point Gallery: The Collection: the single picture, its steps, its zoom, its note, its address and its share panel.
import { test } from '../lib/tests.mjs';
const page = ['stillpoint/collection.html'];
const isOpen = (t) => t.until(() => document.getElementById('box').classList.contains('open'), null, 3000), isShut = (t) => t.until(() => !document.getElementById('box').classList.contains('open'), null, 3500);
const loaded = (t) => t.until(() => { const i = document.getElementById('bimg'); return i.complete && i.naturalWidth > 0 && i.getBoundingClientRect().width > 100; }, null, 8000);
// The picture that shows against the site's list: its name, its note, its file and its number.
const wrong = async (t, id) => {
  const w = t.facts.pictures[id], n = Object.keys(t.facts.pictures).indexOf(id) + 1;
  const is = await t.p.evaluate(() => { const i = document.getElementById('bimg'); return { name: document.querySelector('#bcap .nm').textContent, note: document.getElementById('bnote').textContent, file: decodeURI(i.currentSrc || i.src), whole: decodeURI(i.src), words: i.alt, number: document.getElementById('measure').getAttribute('aria-valuenow') || document.querySelector('[aria-valuenow]').getAttribute('aria-valuenow') }; });
  const own = w.file.replace(/\.\w+$/, ''), bad = [];
  if (!t.same(is.name, `"${w.title}"`)) bad.push(`it is called ${is.name}, and its name is "${w.title}"`);
  if (!t.same(is.note, w.note)) bad.push(`its note reads "${is.note.slice(0, 60)}", and its own is "${w.note.slice(0, 60)}"`);
  if (!new RegExp(`/${own.replace(/[.*+?^$()|[\]\\{}]/g, '\\$&')}(-\\d+w)?\\.\\w+$`).test(is.file)) bad.push(`the file ${is.file.split('/').slice(-2).join('/')} shows, and its own is ${w.file}`);
  // The file that shows when the smaller copies fail, and that a reader saves.
  if (!is.whole.endsWith('/stillpoint/' + w.file)) bad.push(`its whole picture is ${is.whole.split('/').slice(-2).join('/')}, and its own is ${w.file}`);
  if (!t.same(is.words, w.title)) bad.push(`a screen reader says "${is.words}"`);
  if (+is.number !== n) bad.push(`it is number ${n} and the ruler says ${is.number}`);
  return bad;
};
const isIt = (t, id, after) => t.expect(async () => !(await wrong(t, id)).length, async () => `${after}, "${t.facts.pictures[id].title}" is meant, and ${(await wrong(t, id)).join('; ')}`);
const title = async (t) => (await t.words('#bcap .nm')).replace(/^\u201c/, '');         // the name stands in quotes

test('site-gallery-zoom', { pages: page, widths: [1280, 375] }, async (t) => {
  await t.open();
  await t.press(t.p.locator('#gallery .imgwrap').nth(5), { calm: 900 });
  if (!await isOpen(t) || !await loaded(t)) return t.fault('no large picture shows, so its zoom could not be tried');
  const width = () => t.p.evaluate(() => document.getElementById('bimg').getBoundingClientRect().width), was = await width();
  await t.key('+', 700);
  await t.expect(async () => await width() > was * 2, 'the plus key does not zoom the picture');
  await t.key('Escape', 700);
  await t.expect(async () => Math.abs(await width() - was) < 3, 'Escape does not bring the picture back to its size');
  await t.expect(async () => await isOpen(t), 'Escape on a zoomed picture closes it at once');
  if (!t.touch) { const b = await t.p.locator('#bimg').boundingBox(); await t.tapAt(b.x + b.width / 2, b.y + b.height / 2); await t.pause(700); await t.expect(async () => await width() > was * 2, 'a click on the picture does not zoom it'); }
  t.did();
});
test('site-gallery-address', { pages: page, widths: [1280, 375] }, async (t) => {
  const ids = Object.keys(t.facts.pictures);
  for (const id of [ids[4], ids[Math.floor(ids.length / 2)], ids.at(-1)]) {
    await t.open(t.page + '#' + id);
    if (!await t.expect(async () => await isOpen(t) && await loaded(t), `the address that names "${t.facts.pictures[id].title}" does not open it`)) continue;
    await isIt(t, id, 'its own address was opened');
    await t.key('Escape', 700);
    await t.expect(() => isShut(t), 'a picture opened by its address does not close');
  }
  // An address of a picture that is not there leaves the reader in the collection.
  await t.open(t.page + '#no-such-picture');
  await t.expect(async () => !await t.p.evaluate(() => document.getElementById('box').classList.contains('open')) && await t.p.locator('#gallery .imgwrap').first().isVisible(), 'an address of a picture that is not there opens another picture, or nothing');
  t.did();
});
// A finger that moves across the picture brings the next one, and back the one before.
test('site-gallery-finger', { pages: page, widths: [375], engines: ['chromium', 'webkit'] }, async (t) => {
  const ids = Object.keys(t.facts.pictures);
  await t.open(t.page + '#' + ids[6]);
  if (!await t.expect(async () => await isOpen(t) && await loaded(t), 'a picture opened by its address does not show')) return;
  await t.pause(600);
  const y = t.p.viewportSize().height * .45, W = t.width;
  await t.expect(await t.swipes(W / 2, y, 'pan-x'), 'a finger that moves sideways over the picture scrolls the page');
  await t.fingerDrag({ x: W * .8, y }, { x: W * .2, y }, { steps: 9 }); await t.pause(500);
  await isIt(t, ids[7], 'a finger moved to the left over the picture');
  await t.fingerDrag({ x: W * .2, y }, { x: W * .8, y }, { steps: 9 }); await t.pause(500);
  await isIt(t, ids[6], 'a finger moved to the right over the picture');
  await t.expect(async () => await isOpen(t), 'after two swipes the picture is closed');
  t.did();
});
