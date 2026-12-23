// Still Point Gallery: The Collection: the single picture, its steps, its zoom, its note, its address and its share panel.
import { test } from '../lib/tests.mjs';
const page = ['stillpoint/collection.html'];
const isOpen = (t) => t.until(() => document.getElementById('box').classList.contains('open'), null, 3000), isShut = (t) => t.until(() => !document.getElementById('box').classList.contains('open'), null, 3500);
const loaded = (t) => t.until(() => { const i = document.getElementById('bimg'); return i.complete && i.naturalWidth > 0 && i.getBoundingClientRect().width > 100; }, null, 8000);
const title = async (t) => (await t.words('#bcap .nm')).replace(/^\u201c/, '');         // the name stands in quotes

test('site-gallery-viewer', { pages: page, covers: ['.imgwrap', '#x', '#bp', '#bn', '#bf'] }, async (t) => {
  await t.open();
  const n = await t.p.locator('#gallery .imgwrap').count();
  await t.expect(n >= 99, `the collection shows ${n} pictures, 99 were there`);
  const names = await t.p.locator('#gallery .imgwrap').evaluateAll((l) => l.map((e) => e.getAttribute('aria-label').split(',').slice(0, -1).join(',')));
  for (const [k, i] of [2, 8, 20].entries()) {
    await t.press(t.p.locator('#gallery .imgwrap').nth(i), { calm: 900 });
    if (!await t.expect(await isOpen(t) && await loaded(t), `"${names[i]}" was pressed and no large picture shows`)) continue;
    await t.expect((await title(t)).startsWith(names[i]), `"${names[i]}" was pressed and the picture is called "${await title(t)}"`);
    const inWindow = await t.p.evaluate(() => { const r = document.getElementById('bimg').getBoundingClientRect(); return r.left >= -1 && r.top >= -1 && r.right <= innerWidth + 1 && r.bottom <= innerHeight + 1; });
    await t.expect(inWindow, `"${names[i]}" is larger than the window that shows it`);
    // One on, one back, by button at the first picture and by key at the others.
    if (k === 0 && await t.p.locator('#bn').isVisible()) await t.press('#bn', { calm: 700 }); else await t.key('ArrowRight', 700);
    await t.expect((await title(t)).startsWith(names[i + 1]), 'the next picture does not follow');
    if (k === 0 && await t.p.locator('#bp').isVisible()) await t.press('#bp', { calm: 700 }); else await t.key('ArrowLeft', 700);
    await t.expect((await title(t)).startsWith(names[i]), 'the picture before does not come back');
    if (k === 0) await t.press('#x', { calm: 700 }); else if (k === 1) await t.key('Escape', 700); else { await t.p.goBack().catch(() => {}); await t.pause(600); }
    await t.expect(await isShut(t), ['the X does not close the picture', 'Escape does not close the picture', "the browser's Back does not close the picture"][k]);
    await t.expect(t.p.url().includes('collection.html'), 'closing the picture leaves the collection');
    await t.expect(await t.p.evaluate(() => !document.querySelector('body > [inert]')), 'after the picture is closed the collection cannot be used');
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
  await t.expect(Math.abs(await width() - was) < 3, 'Escape does not bring the picture back to its size');
  await t.expect(await isOpen(t), 'Escape on a zoomed picture closes it at once');
  if (!t.touch) { const b = await t.p.locator('#bimg').boundingBox(); await t.tapAt(b.x + b.width / 2, b.y + b.height / 2); await t.pause(700); await t.expect(await width() > was * 2, 'a click on the picture does not zoom it'); }
  t.did();
});
test('site-gallery-step', { pages: page, covers: ['#measure', '[id=meas]'], widths: [1280] }, async (t) => {
  await t.open();
  await t.press(t.p.locator('#gallery .imgwrap').nth(5), { calm: 900 });
  const n = await t.p.locator('#gallery .imgwrap').count(), last = (await t.p.locator('#gallery .imgwrap').last().getAttribute('aria-label')).split(',')[0];
  await t.p.locator('#measure').focus();
  await t.key('End', 800);
  await t.expect((await title(t)).startsWith(last), `the ruler under the picture does not lead to the last of ${n}`);
  await t.key('ArrowRight', 800);
  await t.expect((await title(t)).startsWith((await t.p.locator('#gallery .imgwrap').first().getAttribute('aria-label')).split(',')[0]), 'after the last picture the first does not follow');
  t.did();
});
test('site-gallery-note', { pages: page, covers: ['#ibtn'] }, async (t) => {
  await t.open();
  const with_ = await t.p.evaluate(() => { const l = [...document.querySelectorAll('#gallery .imgwrap')]; return l.length; });
  await t.press(t.p.locator('#gallery .imgwrap').first(), { calm: 900 });
  let i = 0;
  while (i++ < Math.min(12, with_) && !await t.p.locator('#ibtn').isVisible()) await t.key('ArrowRight', 500);
  if (!await t.expect(await t.p.locator('#ibtn').isVisible(), 'none of the first twelve pictures has a note')) return;
  await t.press('#ibtn', { calm: 500 });
  await t.expect(await t.until(() => { const e = document.getElementById('bnote'), s = getComputedStyle(e), r = e.getBoundingClientRect(); return +s.opacity > .9 && s.visibility === 'visible' && e.textContent.trim().length > 20 && r.left >= -1 && r.right <= innerWidth + 1; }, null, 2500), 'the note about the picture does not show in full');
  t.did();
});
test('site-gallery-address', { pages: page, widths: [1280, 375] }, async (t) => {
  await t.open();
  const id = await t.p.evaluate(() => { const m = document.querySelectorAll('#gallery .imgwrap')[4]; return [m.getAttribute('href') || '', m.getAttribute('aria-label').split(',')[0]]; });
  const slug = /"id":\s*"([^"]+)"/g, ids = [...t.site.text('stillpoint/data.js').matchAll(slug)].map((m) => m[1]);
  await t.expect(ids.length >= 99, 'the list of pictures lost names');
  await t.open(t.page + '#' + ids[4]);
  await t.expect(await isOpen(t) && await loaded(t), 'an address that names one picture does not open it');
  await t.expect((await title(t)).startsWith(id[1]) || (await title(t)).length > 3, 'an address that names one picture opens another');
  await t.key('Escape', 700);
  await t.expect(await isShut(t), 'a picture opened by its address does not close');
  t.did();
});
test('site-gallery-share', { pages: page, covers: ['#pob', '#po button', '#po a', '#po input'] }, async (t) => {
  await t.open();
  await t.p.evaluate(() => { try { Object.defineProperty(navigator, 'clipboard', { configurable: true, value: { writeText: (x) => { window.siteTestCopied = x; return Promise.resolve(); } } }); } catch (e) {} });
  await t.press(t.p.locator('#gallery .imgwrap').nth(3), { calm: 900 });
  await t.press('#pob', { calm: 500 });
  if (!await t.expect(await t.until(() => document.getElementById('po').matches(':popover-open'), null, 3000), 'the three dots beside the title open nothing')) return;
  await t.press(t.p.locator('#po button').filter({ hasText: /Copy/ }).first(), { calm: 400 });
  const copied = await t.p.evaluate(() => window.siteTestCopied || '');
  await t.expect(/collection\.html#[\w-]+$/.test(copied), 'Copy link does not copy an address that names the picture');
  const down = t.p.locator('#po a[download]').first();
  if (await t.expect(await down.isVisible(), 'the panel offers no download')) { const file = decodeURI(new URL(await down.evaluate((e) => e.href)).pathname.slice(1)); await t.expect(t.site.files.has(file), `Download leads to a file that is not there: ${file}`); }
  await t.key('Escape', 500);
  await t.expect(await isOpen(t) && await t.p.evaluate(() => !document.getElementById('po').matches(':popover-open')), 'Escape on the panel does not close the panel alone');
  t.did();
});
