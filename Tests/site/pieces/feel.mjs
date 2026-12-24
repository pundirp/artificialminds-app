// Can Artificial Minds Feel? Search Me.: its five experiments.
import { TRUTH } from '../files-more.mjs';
import { test } from '../lib/tests.mjs';
const at = (f) => ['can-artificial-minds-feel/' + f + '.html'];

// ---- The mirror search
const step = (t) => t.p.evaluate(() => { const on = document.querySelector('.panel.on'); return on ? [...document.querySelectorAll('.panel')].indexOf(on) : -1; });
// The dots under a line: those before it are done, its own is lit, the rest are empty.
const dots = (t, i) => t.p.evaluate((i) => { const d = [...document.querySelectorAll('.panel.on .dots span')].map((e) => e.className); return d.length === 9 && d.every((c, k) => c === (k < i - 1 ? 'done' : k === i - 1 ? 'now' : '')); }, i);

// ---- Human or Machine?

// ---- The Grammar Trap

// ---- Where the light begins
// What the two controls say at a place, against the list: the line's answer with its source and its history, the things above
// it lit, and the marker's answer by the rule the page states: above the line, below it, or level with it.
async function answers(t, line, mark) {
  const L = t.facts.light[line], N = t.facts.things, M = mark === null ? null : t.facts.marker[mark > line ? 'inside' : mark < line ? 'outside' : 'edge'];
  const words = line === 0 ? 'everything is inside' : line === 10 ? 'nothing is inside' : `from the ${N[line]} up`, where = mark === 0 ? 'below the stone' : mark === 10 ? 'above the adult' : `between the ${N[mark - 1]} and the ${N[mark]}`;
  const look = () => t.p.evaluate(() => { const w = (i) => document.getElementById(i).textContent; return { title: w('title'), body: w('body'), source: w('source'), scar: document.getElementById('scar').hidden ? '' : w('scar'), lit: [...document.querySelectorAll('.cell.inside')].map((e) => +e.dataset.i).sort((a, b) => a - b).join(), out: [...document.querySelectorAll('.cell.justout')].map((e) => +e.dataset.i).join(), at: +document.getElementById('line').getAttribute('aria-valuenow'), says: document.getElementById('line').getAttribute('aria-valuetext'), ptitle: w('ptitle'), pbody: w('pbody'), psource: w('psource'), psays: document.getElementById('amark').getAttribute('aria-valuetext') }; });
  const bad = (is) => [[is.at === line, `the line stands at ${is.at}`], [t.same(is.title, L.title) && t.same(is.says, L.title), `the answer is headed "${is.title}"`], [t.starts(is.body, L.body), `the answer reads "${is.body.slice(0, 70)}"`], [t.same(is.source, L.source), `its source is "${is.source}"`], [t.same(is.scar, L.scar) || (L.scar.length > 150 && t.starts(is.scar, L.scar)), `the line about its history reads "${is.scar.slice(0, 60)}"`],
    [is.lit === Array.from({ length: 10 }, (_, i) => i).filter((i) => i >= line).join(), `the things ${is.lit || 'none'} are lit`], [is.out === (line ? String(line - 1) : ''), `the thing just outside is ${is.out}`],
    ...(M ? [[t.same(is.ptitle, M.title) && t.starts(is.pbody, M.body), `the marker's answer is "${is.ptitle}"`], [t.same(is.psource, `The line: ${words}. The marker: ${where}.`), `the words under the marker are "${is.psource}"`], [is.psays.startsWith(`Artificial minds go ${where}.`), `a screen reader hears "${is.psays.slice(0, 70)}"`]] : [])].filter(([ok]) => !ok).map(([, why]) => why);
  await t.expect(async () => !bad(await look()).length, async () => `the red line stands ${words}${M ? ` and the marker ${where}` : ''}, and ${bad(await look()).join('; ')}`);
}
const value = (t, id) => t.p.locator(id).getAttribute('aria-valuenow').then(Number);
// The same two drags with a finger, on a phone. The page must hold still under it.
test('site-light-finger', { pages: at('c08-where-light-begins'), widths: [375], engines: ['chromium', 'webkit'] }, async (t) => {
  await t.open();
  const middle = async (sel) => { const b = await t.p.locator(sel).boundingBox(); return { x: b.x + b.width / 2, y: b.y + b.height / 2 }; };
  await t.p.locator('#handle').evaluate((e) => e.scrollIntoView({ block: 'center', behavior: 'instant' })); await t.pause(400); await t.still('#handle');
  const h = await middle('#handle'), was = await value(t, '#line'), one = await middle('.cell[data-i="1"]'), two = await middle('.cell[data-i="2"]'), gap = one.y - two.y;
  await t.expect(await t.swipes(h.x, h.y), 'a finger on the red line scrolls the page and does not move the line');
  const top = await t.p.evaluate(() => scrollY), goal = { x: h.x, y: h.y - 2 * gap };
  let held = 0;
  await t.fingerDrag(h, goal, { hold: async () => { for (let k = 0; k < 20; k++) { held = Math.abs((await middle('#handle')).y - goal.y); if (held < 14) break; await t.pause(80); } await t.expect(Math.abs(await t.p.evaluate(() => scrollY) - top) < 3, 'the page scrolls while a finger drags the red line'); } });
  await t.expect(held < 14, `the red line lies ${Math.round(held)} points away from the finger that drags it`);
  await t.expect(async () => await value(t, '#line') === was + 2, async () => `a finger dragged the red line two rows up and it stands at ${await value(t, '#line')}, ${was + 2} is meant`);
  await answers(t, was + 2, null);
  await t.p.locator('#amark .chip').evaluate((e) => e.scrollIntoView({ block: 'center', behavior: 'instant' })); await t.pause(400); await t.still('#amark .chip');
  const c = await middle('#amark .chip');
  await t.expect(await t.swipes(c.x, c.y), 'a finger on the marker scrolls the page and does not move the marker');
  const target = await middle('.cell[data-i="1"]'), below = await middle('.cell[data-i="0"]');
  await t.fingerDrag(c, { x: c.x, y: (target.y + below.y) / 2 });
  await answers(t, was + 2, 1);
  t.did();
});

// ---- The Stitched Movie
test('site-flicker', { pages: at('c09-stitched-movie'), covers: ['#fStart', '#fPause', '#fPlain'] }, async (t) => {
  await t.open();
  await t.orientation('#sec-2 > p', '#fStart', /Press start/);
  if (!await t.expect(async () => await t.until(() => !document.getElementById('fStart').disabled, null, 9000), 'Start the flicker never becomes ready')) return;
  const seen = () => t.p.evaluate(async () => { const s = new Set(), end = performance.now() + 2300; while (performance.now() < end) { for (const id of ['varA', 'varB', 'blank']) if (getComputedStyle(document.getElementById(id)).visibility === 'visible') s.add(id); await new Promise((f) => setTimeout(f, 40)); } return [...s].sort().join(' '); });
  await t.press('#fStart');
  await t.expect(async () => await seen() === 'blank varA varB', 'the two pictures do not alternate with a blank between them');
  await t.expect(async () => /^looking 0:0\d/.test(await t.words('#fTimer')), 'the clock beside the pictures does not run');
  await t.expect(async () => !await t.p.locator('#fCap').isVisible(), 'the answer is told before the reader asks for it');
  await t.press('#fPause');
  await t.expect(async () => (await seen()).split(' ').length === 1 && await t.words('#fPause') === 'Resume', 'Pause does not stop the pictures');
  await t.press('#fPlain');
  await t.expect(async () => !/blank| /.test(await seen()), 'the pictures were paused and move again when the blank is removed');
  await t.expect(async () => (await t.words('#fCap')).startsWith('The change was a whole shelf'), 'the answer does not show once the blank is gone');
  await t.press('#fPause');
  await t.expect(async () => await seen() === 'varA varB', 'without the blank the two pictures do not swap directly');
  await t.press('#fPlain');
  await t.expect(async () => await t.words('#fPlain') === 'Remove the blank' && /blank/.test(await seen()), 'Put the blank back does not put it back');
  t.did();
});
// A tap on the picture: a wrong spot asks for another look, the shelf that changes tells the answer.
test('site-flicker-find', { pages: at('c09-stitched-movie') }, async (t) => {
  await t.open();
  await t.until(() => !document.getElementById('fStart').disabled, null, 9000);
  await t.press('#fStart');
  const b = await t.reach('#scene'), view = await t.p.locator('#scene').evaluate((e) => { const v = e.viewBox.baseVal; return { w: v.width, h: v.height }; });
  const tap = (x, y) => t.tapAt(b.x + x / view.w * b.width, b.y + y / view.h * b.height);
  await tap(view.w * .9, view.h * .9);
  await t.expect(async () => /stays put/.test(await t.words('#findNote')) && !await t.p.locator('#fCap').isVisible(), 'a tap on a part that does not change gets no word');
  await tap(136, 108);
  await t.expect(async () => /Yes, there/.test(await t.words('#findNote')) && await t.p.locator('#fCap').isVisible(), 'a tap on the shelf that changes does not tell the answer');
  // For a reader who asked for less motion nothing runs by itself: each press shows the next picture.
  await t.open(t.page, { calm: true });
  await t.until(() => !document.getElementById('fStart').disabled, null, 9000);
  await t.expect(async () => await t.words('#fStart') === 'Next picture' && /Each press of Next picture/.test(await t.words('#howto')), 'with less motion the button and its sentence still speak of a flicker');
  const shown = () => t.p.evaluate(() => ['varA', 'varB', 'blank'].filter((i) => getComputedStyle(document.getElementById(i)).visibility === 'visible').join(' '));
  const one = await shown();
  await t.press('#fStart', { calm: 600 });
  const two = await shown();
  await t.pause(1200);
  await t.expect(async () => one === 'varA' && two === 'varB' && await shown() === two, 'with less motion Next picture does not show the other picture and rest on it');
  // The two pictures differ on the top shelf of the bookcase, where the answer lies, and nowhere else.
  const picture = async () => (await t.p.locator('#scene').screenshot({ animations: 'disabled' })).toString('base64');
  const B = await picture(); await t.press('#fStart', { calm: 700 }); const A = await picture();
  const change = await t.p.evaluate(async ([a, b, W, H]) => {
    const px = async (x) => { const i = new Image(); i.src = 'data:image/png;base64,' + x; await i.decode(); const c = document.createElement('canvas'); c.width = i.width; c.height = i.height; const g = c.getContext('2d'); g.drawImage(i, 0, 0); return g.getImageData(0, 0, c.width, c.height); };
    const p = await px(a), q = await px(b); if (p.width !== q.width || p.height !== q.height) return { on: 0, off: 1 };
    let on = 0, off = 0, area = 0, rest = 0;
    for (let y = 0; y < p.height; y++) for (let x = 0; x < p.width; x++) { const k = (y * p.width + x) * 4, d = Math.abs(p.data[k] - q.data[k]) + Math.abs(p.data[k + 1] - q.data[k + 1]) + Math.abs(p.data[k + 2] - q.data[k + 2]) > 60, u = x / p.width * W, v = y / p.height * H, shelf = u > 18 && u < 254 && v > 58 && v < 157; if (shelf) { area++; on += d; } else { rest++; off += d; } }
    return { on: on / area, off: off / rest };
  }, [A, B, view.w, view.h]);
  await t.expect(change.on > .05, `the shelf that is told to change is the same in both pictures (${Math.round(change.on * 100)} percent of it differs)`);
  await t.expect(change.off < .002, `the two pictures differ in ${(change.off * 100).toFixed(1)} percent of the part that is told to stay put`);
  t.did();
});
test('site-unseen-time', { pages: at('c09-stitched-movie'), widths: [1280] }, async (t) => {
  // The page's clock is wound on, and the four numbers are worked out here from the rates that truth.json holds.
  const R = TRUTH.fixed.movie, round = (n) => n < 100 ? Math.round(n) : n < 1000 ? Math.round(n / 10) * 10 : Math.round(n / 100) * 100;
  const read = async () => { const w = await Promise.all(['#mTime', '#mBlinks', '#mSacc', '#mLost'].map((x) => t.words(x))), [m, s] = w[0].split(':').map(Number); return { secs: m * 60 + s, blinks: +w[1], jumps: +w[2], lost: /minute/.test(w[3]) ? parseFloat(w[3]) * 60 : parseFloat(w[3]), w }; };
  const right = (r) => { const near = (a, f, slack) => [r.secs, r.secs + 1].some((s) => Math.abs(a - f(s)) <= slack + 1e-6); return near(r.blinks, (s) => round(s / 60 * R['blinks in a minute']), 1) && near(r.jumps, (s) => round(s * R['eye jumps in a second']), r.secs < 30 ? 3 : 10) && near(r.lost, (s) => s / 60 * R['blinks in a minute'] * R['seconds of a blink'] + s * R['eye jumps in a second'] * R['seconds of an eye jump'], /minute/.test(r.w[3]) ? 3.1 : 1); };
  await t.open(t.page, { clock: true });
  for (const [on, name] of [[4000, '4 seconds'], [56000, 'a minute'], [600000, 'eleven minutes']]) {
    const was = await read();
    await t.p.clock.fastForward(on); await t.pause(200); await t.p.clock.runFor(1100); await t.pause(100);
    const r = await read();
    await t.expect(r.secs > was.secs + on / 1000 - 2, `after ${name} the count of the time on this page reads ${r.w[0]}`);
    await t.expect(right(r), `after ${r.w[0]} on the page it counts ${r.w[1]} blinks, ${r.w[2]} eye jumps and ${r.w[3]} not seen, and the rates give ${round(r.secs / 60 * 17)}, ${round(r.secs * 3)} and ${Math.round(r.secs / 60 * 17 * .12 + r.secs * .15)} seconds`);
    t.did();
  }
});
