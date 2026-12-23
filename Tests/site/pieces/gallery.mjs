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

test('site-gallery-viewer', { pages: page, covers: ['.imgwrap', '#x', '#bp', '#bn', '#bf'] }, async (t) => {
  await t.open();
  const n = await t.p.locator('#gallery .imgwrap').count();
  await t.expect(n >= 99, `the collection shows ${n} pictures, 99 were there`);
  const names = await t.p.locator('#gallery .imgwrap').evaluateAll((l) => l.map((e) => e.getAttribute('aria-label').split(',').slice(0, -1).join(',')));
  const ids = Object.keys(t.facts.pictures);
  await t.expect(n === ids.length, `the site's list has ${ids.length} pictures and the page shows ${n}`);
  await t.expect(names.every((x, i) => t.same(x, t.facts.pictures[ids[i]]?.title)), 'the pictures on the page are not in the order of the site\'s list, or carry other names');
  for (const [k, i] of [2, 8, 20].entries()) {
    await t.press(t.p.locator('#gallery .imgwrap').nth(i), { calm: 900 });
    if (!await t.expect(async () => await isOpen(t) && await loaded(t), `"${names[i]}" was pressed and no large picture shows`)) continue;
    await t.expect(async () => (await title(t)).startsWith(names[i]), async () => `"${names[i]}" was pressed and the picture is called "${await title(t)}"`);
    await isIt(t, ids[i], 'a picture was pressed');
    const inWindow = await t.p.evaluate(() => { const r = document.getElementById('bimg').getBoundingClientRect(); return r.left >= -1 && r.top >= -1 && r.right <= innerWidth + 1 && r.bottom <= innerHeight + 1; });
    await t.expect(inWindow, `"${names[i]}" is larger than the window that shows it`);
    // One on, one back, by button at the first picture and by key at the others.
    if (k === 0 && await t.p.locator('#bn').isVisible()) await t.press('#bn', { calm: 700 }); else await t.key('ArrowRight', 700);
    await t.expect(async () => (await title(t)).startsWith(names[i + 1]), 'the next picture does not follow');
    await isIt(t, ids[i + 1], 'the next picture was asked for');
    if (k === 0 && await t.p.locator('#bp').isVisible()) await t.press('#bp', { calm: 700 }); else await t.key('ArrowLeft', 700);
    await t.expect(async () => (await title(t)).startsWith(names[i]), 'the picture before does not come back');
    await isIt(t, ids[i], 'the picture before was asked for');
    if (k === 0) await t.press('#x', { calm: 700 }); else if (k === 1) await t.key('Escape', 700); else { await t.p.goBack().catch(() => {}); await t.pause(600); }
    await t.expect(async () => await isShut(t), ['the X does not close the picture', 'Escape does not close the picture', "the browser's Back does not close the picture"][k]);
    await t.expect(t.p.url().includes('collection.html'), 'closing the picture leaves the collection');
    await t.expect(async () => await t.p.evaluate(() => !document.querySelector('body > [inert]')), 'after the picture is closed the collection cannot be used');
  }
  t.did();
});
test('site-gallery-zoom', { pages: page, widths: [1280, 375] }, async (t) => {
  await t.open();
  await t.press(t.p.locator('#gallery .imgwrap').nth(5), { calm: 900 });
  if (!await isOpen(t) || !await loaded(t)) return t.fault('no large picture shows, so its zoom could not be tried');
  const width = () => t.p.evaluate(() => document.getElementById('bimg').getBoundingClientRect().width), was = await width();
  await t.key('+', 700);
  const big = await width();
  await t.expect(big > was * 2, 'the plus key does not zoom the picture');
  await t.key('Escape', 700);
  await t.expect(async () => Math.abs(await width() - was) < 3, 'Escape does not bring the picture back to its size');
  await t.expect(async () => await isOpen(t), 'Escape on a zoomed picture closes it at once');
  if (!t.touch) { const b = await t.p.locator('#bimg').boundingBox(); await t.tapAt(b.x + b.width / 2, b.y + b.height / 2); await t.pause(700); await t.expect(async () => await width() > was * 2, 'a click on the picture does not zoom it'); }
  t.did();
});
test('site-gallery-step', { pages: page, covers: ['#measure', '[id=meas]'], widths: [1280] }, async (t) => {
  await t.open();
  await t.press(t.p.locator('#gallery .imgwrap').nth(5), { calm: 900 });
  const n = await t.p.locator('#gallery .imgwrap').count(), ids = Object.keys(t.facts.pictures), last = t.facts.pictures[ids.at(-1)].title;
  await t.p.locator('#measure').focus();
  await t.key('End', 800);
  await t.expect(async () => (await title(t)).startsWith(last), `the ruler under the picture does not lead to the last of ${n}`);
  await isIt(t, ids.at(-1), 'the End key was pressed on the ruler');
  // The ruler under the picture leads to the number that is pressed.
  const m = await t.p.locator('#measure').boundingBox();
  for (const share of [.25, .7]) { await t.tapAt(m.x + m.width * share, m.y + m.height / 2); await t.pause(700); const k = Math.round(await t.p.evaluate(() => +document.querySelector('[aria-valuenow]').getAttribute('aria-valuenow'))); await t.expect(Math.abs(k - (share * n + .5)) < 2.5, `the ruler was pressed at ${share * 100} percent and picture ${k} of ${n} shows`); await isIt(t, ids[k - 1], 'the ruler was pressed'); }
  await t.p.locator('#measure').focus(); await t.key('End', 800);
  await t.key('ArrowRight', 800);
  await t.expect(async () => (await title(t)).startsWith((await t.p.locator('#gallery .imgwrap').first().getAttribute('aria-label')).split(',')[0]), 'after the last picture the first does not follow');
  t.did();
});
test('site-gallery-note', { pages: page, covers: ['#ibtn'] }, async (t) => {
  await t.open();
  const with_ = await t.p.evaluate(() => { const l = [...document.querySelectorAll('#gallery .imgwrap')]; return l.length; });
  await t.press(t.p.locator('#gallery .imgwrap').first(), { calm: 900 });
  let i = 0;
  while (i++ < Math.min(12, with_) && !await t.p.locator('#ibtn').isVisible()) await t.key('ArrowRight', 500);
  if (!await t.expect(async () => await t.p.locator('#ibtn').isVisible(), 'none of the first twelve pictures has a note')) return;
  const shown = t.facts.pictures[Object.keys(t.facts.pictures)[await t.p.evaluate(() => +document.querySelector('[aria-valuenow]').getAttribute('aria-valuenow')) - 1]];
  await t.press('#ibtn', { calm: 500 });
  await t.expect(async () => await t.until(() => { const e = document.getElementById('bnote'), s = getComputedStyle(e), r = e.getBoundingClientRect(); return +s.opacity > .9 && s.visibility === 'visible' && e.textContent.trim().length > 20 && r.left >= -1 && r.right <= innerWidth + 1; }, null, 2500), 'the note about the picture does not show in full');
  await t.expect(async () => t.same(await t.words('#bnote'), shown.note), async () => `the note under "${shown.title}" reads "${(await t.words('#bnote')).slice(0, 80)}"`);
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
// All the pictures, one after another by the arrow key, with less motion: each under its own name, with its own note, from its own file.
test('site-gallery-every-picture', { pages: page, widths: [1280] }, async (t) => {
  const ids = Object.keys(t.facts.pictures);
  await t.open(t.page + '#' + ids[0], { calm: true });
  if (!await t.expect(() => isOpen(t), 'the first picture does not open')) return;
  let bad = 0;
  for (let i = 0; i < ids.length && bad < 6; i++) {
    if (!await isIt(t, ids[i], i ? 'the arrow key was pressed' : 'the first picture was opened')) bad++;
    t.did();
    await t.key('ArrowRight', 60);
  }
  await isIt(t, ids[0], 'the arrow key was pressed at the last picture');
  // The small pictures of the page: each file under its own name.
  const grid = await t.p.evaluate(() => [...document.querySelectorAll('#gallery .item')].map((e) => [e.querySelector('figcaption').textContent, decodeURI(e.querySelector('img').getAttribute('src')), e.querySelector('.imgwrap').getAttribute('aria-label')]));
  for (const [i, [name, file, says]] of grid.entries()) { const w = t.facts.pictures[ids[i]]; await t.expect(w && t.same(name, `${String(i + 1).padStart(2, '0')}"${w.title}"`) && file === w.file && t.same(says, `${w.title}, ${w.artist}`), `under the small picture number ${i + 1} stands ${name}, by ${says.split(', ').pop()}, and the list has "${w?.title}" by ${w?.artist}, ${w?.file}`, { shot: false }); }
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
test('site-gallery-share', { pages: page, covers: ['#pob', '#po button', '#po a', '#po input'] }, async (t) => {
  await t.open();
  await t.p.evaluate(() => { try { Object.defineProperty(navigator, 'clipboard', { configurable: true, value: { writeText: (x) => { window.siteTestCopied = x; return Promise.resolve(); } } }); } catch (e) {} });
  await t.press(t.p.locator('#gallery .imgwrap').nth(3), { calm: 900 });
  await t.press('#pob', { calm: 500 });
  if (!await t.expect(async () => await t.until(() => document.getElementById('po').matches(':popover-open'), null, 3000), 'the three dots beside the title open nothing')) return;
  await t.press(t.p.locator('#po button').filter({ hasText: /Copy/ }).first(), { calm: 400 });
  const copied = await t.p.evaluate(() => window.siteTestCopied || '');
  const id = Object.keys(t.facts.pictures)[3];
  await t.expect(copied.endsWith('/stillpoint/collection.html#' + id), `Copy link gives ${copied || 'nothing'}, and the picture is #${id}`);
  const down = t.p.locator('#po a[download]').first();
  if (await t.expect(async () => await down.isVisible(), 'the panel offers no download')) { const file = decodeURI(new URL(await down.evaluate((e) => e.href)).pathname.slice(1)); await t.expect(t.site.files.has(file) && file === 'stillpoint/' + t.facts.pictures[id].file, `Download gives ${file}, and the picture is ${t.facts.pictures[id].file}`); }
  await t.key('Escape', 500);
  await t.expect(async () => await isOpen(t) && await t.p.evaluate(() => !document.getElementById('po').matches(':popover-open')), 'Escape on the panel does not close the panel alone');
  t.did();
});
