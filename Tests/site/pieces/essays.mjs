// The figures of the other essays that a reader can press, the moving drawings at their tops, and the wide figures.
import { test } from '../lib/tests.mjs';
import { layout } from '../visit.mjs';

test('site-truck-weights', { pages: ['feeding-an-ai-agent-the-facts/your-order-is-on-the-truck.html'], covers: ['#wk-share button'] }, async (t) => {
  await t.open();
  const n = await t.p.locator('#wk-share .wk-live button').count(), seen = new Set();
  await t.expect(n >= 5, `the figure offers ${n} models, five were there`);
  for (let i = 0; i < n; i++) {
    const b = t.p.locator('#wk-share .wk-live button').nth(i), name = await t.words(b);
    await t.press(b, { calm: 350 });
    await t.expect(await b.getAttribute('aria-pressed') === 'true', `${name} was picked and is not marked`);
    await t.expect((await t.words('#wk-share .wk-note')).startsWith(name.split(' ')[0]), `${name} was picked and the note tells of another model`);
    const share = parseFloat(await t.words('#wk-share .wk-pct')), side = await t.p.evaluate(() => document.querySelector('.wk-kept').getBoundingClientRect().width / document.querySelector('.wk-sq').getBoundingClientRect().width);
    await t.expect(Math.abs(Math.sqrt(share / 100) - side) < .02, `for ${name} the small square is not drawn to the share it states, ${share}%`);
    seen.add(share);
  }
  await t.expect(seen.size > 1, 'every model shows the same share');
  t.did();
});
test('site-truck-white-text', { pages: ['feeding-an-ai-agent-the-facts/your-order-is-on-the-truck.html'], covers: ['#fig-hidden-line button'] }, async (t) => {
  await t.open();
  const b = t.p.locator('#fig-hidden-line .ia-toggle'), colours = () => t.p.locator('#fig-hidden-line .hidden-line').evaluate((e) => getComputedStyle(e).color + getComputedStyle(e).backgroundColor);
  const was = await colours();
  await t.press(b, { calm: 600 });
  await t.expect(await colours() !== was, 'Show the white text was pressed and the hidden line stays white');
  await t.expect(await t.words(b) === 'Hide the white text', 'the button does not offer to hide the text again');
  await t.press(b, { calm: 600 });
  await t.expect(await colours() === was, 'Hide the white text does not hide it');
  t.did();
});
test('site-mind-clipping', { pages: ['artificial-mind-of-your-own/a-talking-machine-of-your-own.html'], covers: ['#clip-box button'] }, async (t) => {
  await t.open();
  const link = '.clip-more a', box = '#clip-box';
  for (const way of ['close', 'escape', 'back']) {
    await t.press(link, { calm: 500 });
    if (!await t.expect(await t.sees(box), 'The whole page at full size opens nothing')) return;
    await t.expect(await t.p.evaluate(() => { const s = document.querySelector('.clip-box-scroll'), i = s.querySelector('img'); return i && i.naturalWidth > 2000 && s.scrollWidth > s.clientWidth; }), 'the old newspaper page is not shown at its full size');
    if (way === 'close') await t.press('.clip-close', { calm: 400 }); else if (way === 'escape') await t.key('Escape', 400); else { await t.p.goBack().catch(() => {}); await t.pause(400); }
    await t.expect(await t.gone(box, 2500), way === 'close' ? 'Close does not close the newspaper page' : way === 'escape' ? 'Escape does not close the newspaper page' : "the browser's Back does not close the newspaper page");
    await t.expect(t.p.url().includes('a-talking-machine-of-your-own'), 'closing the newspaper page leaves the essay');
  }
  t.did();
});
test('site-wide-figures', { pages: (s) => s.pages.filter((p) => s.text(p).includes('class="scroll-note"')), widths: [375, 1280] }, async (t) => {
  await t.open();
  // A note belongs to the wide box nearest to it.
  const list = await t.p.evaluate(() => [...document.querySelectorAll('.scroll-note')].map((note) => {
    let s = null;
    for (let up = note.parentElement, k = 0; up && !s && k < 2; up = up.parentElement, k++) s = [...up.querySelectorAll('*')].find((e) => /auto|scroll/.test(getComputedStyle(e).overflowX) && e.checkVisibility());
    const wide = !!s && s.scrollWidth > s.clientWidth + 1; if (s) s.scrollLeft = 9999;
    return { wide, moved: !!s && s.scrollLeft > 0, note: note.checkVisibility(), words: note.parentElement.textContent.replace(/\s+/g, ' ').trim().slice(0, 40) };
  }));
  await t.expect(list.length, 'the figures that scroll sideways are gone');
  for (const f of list) { await t.expect(f.wide === f.note, f.wide ? `a figure is wider than the page and no note says to scroll it: ${f.words}` : `a note says to scroll a figure that fits: ${f.words}`); if (f.wide) await t.expect(f.moved, `a figure that is wider than the page cannot be scrolled: ${f.words}`); }
  t.did();
});
test('site-names-of-minds', { pages: ['stillpoint/stillpoint.html'], covers: ['.who'] }, async (t) => {
  await t.open();
  const shown = () => t.p.evaluate(() => { const e = document.getElementById('who-names'), s = getComputedStyle(e); return s.visibility === 'visible' && +s.opacity > .9 && s.display !== 'none'; });
  await t.expect(!await shown(), 'the list of the seven minds is open before anyone asks');
  await t.press('.who', { calm: 500 });
  await t.expect(await shown() && await t.p.locator('#who-names > span').count() === 7, 'the words "seven artificial minds" were pressed and seven names do not show');
  const b = await t.still('#who-names');
  await t.expect(b.x >= -1 && b.x + b.width <= t.width + 1, 'the list of names stands partly outside the window');
  await t.p.mouse.move(5, 5);
  await t.press('h1,h2,.text p:last-of-type', { calm: 500 });
  await t.expect(!await shown(), 'a press elsewhere does not close the list of names');
  t.did();
});
// The drawing at the top moves, and stays still for a reader who asked their device for less motion.
const HEROES = { 'artificial-minds-and-the-law/artificial-minds-and-the-law.html': '#hero-fig', 'feeding-an-ai-agent-the-facts/your-order-is-on-the-truck.html': '.hero-img', 'artificial-mind-of-your-own/a-talking-machine-of-your-own.html': '.hero .lattice-box',
  'folding-a-protein-folding-a-shirt/folding-a-protein-folding-a-shirt.html': 'figure.hero-img', 'why-so-much-data/who-learns-faster-a-toddler-or-a-chatbot.html': '.hero .wide', 'lora-fine-tuning/same-camera-new-lens.html': '.lens-fx', 'AI-future-canon/ai-future-canon.html': 'figure.hero', 'about/about.html': '#globe' };
test('site-moving-drawings', { pages: Object.keys(HEROES), widths: [1280] }, async (t) => {
  const box = HEROES[t.page];
  const frames = async (n, gap) => { const l = t.p.locator(box).first(), set = new Set(); await t.reach(l); for (let i = 0; i < n; i++) { set.add((await l.screenshot({ timeout: 8000 })).toString('base64')); await t.pause(gap); if (set.size > 2) break; } return set.size; };
  await t.open(); await t.pause(700);
  // Three of the drawings move by WebGL. A browser without it gets the still drawing, as the pages promise.
  const still = /getContext\(['"]webgl/.test(t.site.text(t.page)) && !await t.p.evaluate(() => !!document.createElement('canvas').getContext('webgl'));
  if (still) t.note(`${t.engine} here has no WebGL: the drawing stays still, as it should then`);
  await t.expect(await frames(still ? 6 : 26, 260) > 1 === !still, still ? 'without WebGL the drawing at the top does not stay as it is' : 'the drawing at the top does not move');
  await t.open(t.page, { calm: true }); await t.pause(900);
  await t.expect(await frames(6, 300) === 1, 'the drawing at the top moves although the reader asked for less motion');
  t.did();
});
