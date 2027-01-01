// The acts that the walk cannot make, page by page: a finger, a clock that runs, a drawing that moves, a message that is refused.
// Before you add one: Tests/STEWARD.md.
import { coveredArrows, estimate, keyboard, lowTitle, pictureShare, turn, jumps, humanize } from './lib/returns.mjs';
import crypto from 'node:crypto';
import { awake, gallery, grammar, light, mirror, movie, reports } from './crawl/checks.mjs';
import { FIXED } from './files-more.mjs';
import { answers, OTHER } from './lib/answers.mjs';
import { COMPUTER, PHONE, test } from './lib/tests.mjs';
import { cards, looks } from './visit.mjs';

// What stands on the page now, judged by the walk's own rules for that page (crawl/checks.mjs).
const agrees = async (t, rule, part) => { const bad = () => rule({ t, in: (f, a) => t.p.evaluate(f, a) }, { what: '', r: { lines: [part] } }); await t.expect(async () => !(await bad())?.length, async () => (await bad()).join('; ')); };

// ---- The five experiments, from the first screen to the last. The walk presses all that can be pressed, with the page's clock in its hand. Here
// the clock runs, a line is dragged, and a second reader plays with the keys alone and asked for less motion.
const FEEL = 'can-artificial-minds-feel/', C01 = FEEL + 'c01-mirror-search.html', C03 = FEEL + 'c03-two-reports.html', C05 = FEEL + 'c05-grammar-trap.html', C08 = FEEL + 'c08-where-light-begins.html', C09 = FEEL + 'c09-stitched-movie.html';
const middle = async (t, sel) => { const b = await t.at(sel).boundingBox(); return { x: b.x + b.width / 2, y: b.y + b.height / 2 }; }, value = (t, id) => t.at(id).getAttribute('aria-valuenow').then(Number), says = (t, sel, words, what) => t.expect(async () => t.same(await t.words(sel), words), async () => `${what}: the page says "${(await t.words(sel)).slice(0, 90)}", and "${words.slice(0, 90)}" is meant`);
const shows = (t, sel) => t.expect(() => t.sees(sel), `${sel} does not come on the way to the last screen`);
// A press by hand, or the key Enter on the thing.
const push = async (t, sel, keys) => { if (!keys) return t.touch ? t.press(sel) : answers(t, sel); await t.at(sel).waitFor({ state: 'visible' }); await t.at(sel).evaluate((e) => e.focus()); await t.key('Enter', 700); };          // the pages take no second press within a third of a second, so each press waits a little
const inView = (t, sel) => t.at(sel).evaluate((e) => { const r = e.getBoundingClientRect(); return r.top >= 0 && r.bottom <= innerHeight; });
// Where the thing that changes stands in the picture, as parts of its width and height.
const change = (t) => t.p.evaluate(() => { const [x, y, w, h] = document.getElementById('ring').getAttribute('viewBox').split(' ').map(Number), n = document.querySelector('#ring .red').getAttribute('d').match(/[\d.]+/g).map(Number), mid = (k) => { const l = n.filter((_, i) => i % 2 === k); return (Math.min(...l) + Math.max(...l)) / 2; }; return { x: (mid(0) - x) / w, y: (mid(1) - y) / h }; });
const at = (t, u, v) => t.p.evaluate(([u, v]) => { const r = document.getElementById('pic').getBoundingClientRect(); return [r.left + r.width * u, r.top + r.height * v]; }, [u, v]);
// One bounce: which numerals move, noted as they begin. They move on the way on, once each, and never on a way back or with less motion. A small phone leaves out the line with the step.
const bounces = (t) => t.p.evaluate(() => { window.siteTestBounces = []; new MutationObserver((l) => { for (const m of l) for (const n of m.addedNodes) if (n.classList?.contains('am-count')) window.siteTestBounces.push(m.target.textContent.trim().split(':')[0]); else if (n.classList?.contains('ticket')) window.siteTestBounces.push('an answer flies'); }).observe(document.body, { childList: true, subtree: true }); });
const bounced = async (t, page, keys) => { const to = (word, n, of) => Array.from({ length: n - 1 }, (_, i) => `${word} ${i + 2} of ${of}`), must = keys ? [] : { [C01]: to('Step', 7, 7).flatMap((x) => t.phone ? ['an answer flies'] : [x, 'an answer flies']), [C03]: to('Card', 8, 8), [C09]: [...to('Picture', 3, 3), 'Part 2 of 2'] }[page] || [];
  const is = await t.p.evaluate(() => window.siteTestBounces); await t.expect(is.join() === must.join(), `these numerals moved: ${is.join(', ') || 'none'}. Meant are: ${must.join(', ') || 'none'}`);
  await t.expect(() => t.p.evaluate(() => !document.querySelector('.am-count, .film, .ticket, .wasnumber')), 'something of a movement stays on the page'); };
// A way on that cannot be pressed yet is not there, for the eye, the keyboard and a screen reader. When it comes, nothing else moves.
const spots = (t, l) => t.p.evaluate((l) => l.map((q) => { const r = document.querySelector(q).getBoundingClientRect(); return [q, r.top + scrollY, r.left, r.height]; }), l);
const notYet = async (t, sel, when, places) => {
  await t.expect(() => t.p.evaluate((q) => { const e = document.querySelector(q); return !e || !e.getClientRects().length || getComputedStyle(e).visibility === 'hidden'; }, sel), async () => `"${(await t.at(sel).textContent()).trim()}" stands there ${when}, and it cannot be pressed yet`, { key: `NOT YET ${sel} ${when}` });
  await t.rest(); const was = await spots(t, places);
  return async () => { await t.expect(() => t.sees(sel), `${sel} does not come`); await t.rest(); await t.pause(250); const now = await spots(t, places), k = now.findIndex((x, i) => x.some((v, j) => j && Math.abs(v - was[i][j]) > 1.5)); await t.expect(k < 0, `"${(await t.words(sel))}" comes, and ${now[k]?.[0]} moves from ${was[k]?.slice(1).map(Math.round)} to ${now[k]?.slice(1).map(Math.round)}`, { key: `MOVES ${sel}` }); };
};
const type = (t, l) => t.p.evaluate((l) => l.map((q) => { const s = getComputedStyle(document.querySelector(q)); return [s.fontFamily, s.fontSize, s.fontWeight, s.fontStyle, s.color].join(' '); }), l);
// Two taps on one place, 0.48 seconds from the first to the second: the page takes a second one away for 0.4 seconds, and holds a new button back for one.
const twice = async (t, x, y) => { const at = Date.now(); await t.p.touchscreen.tap(x, y); await t.pause(Math.max(0, 480 - (Date.now() - at))); await t.p.touchscreen.tap(x, y); await t.pause(700); };
const PLAY = {
  // Seven steps, each answered. One reader writes a line, the other keeps it.
  [C01]: { rule: mirror, first: '#first', async play(t, keys) {
    const S = t.facts.steps, given = [], mine = 'a warm wind, and nobody holding it';
    await push(t, '#first .am-soft', keys);
    for (const [i, s] of S.slice(0, 6).entries()) {
      await says(t, '#where', `Step ${i + 1} of 7`, 'the seven steps'); await says(t, '.step.on h2', s.asks, `step ${i + 1}`);
      const a = s.answers[(i + (keys ? 1 : 0)) % s.answers.length]; given.push(a.label); await push(t, `.step.on [data-a="${a.key}"]`, keys);
      await t.until((n) => document.getElementById('where').textContent === `Step ${n} of 7`, i + 2); await t.pause(400);
    }
    if (t.phone) await keyboard(t);
    // An unfinished line is there again after Back. Keep it to myself forgets it.
    await t.type('#line', 'a warm wind'); await push(t, '#back', keys); await says(t, '#where', 'Step 6 of 7', 'Back from the line'); await t.pause(400); await push(t, '#on', keys);
    await t.expect(async () => await t.at('#line').isVisible() && await t.at('#line').inputValue() === 'a warm wind', 'a line was begun, and after Back and the way on it is gone');
    if (keys) await push(t, '.step.on [data-a=kept]', keys); else { await t.press('#line'); await t.key('End'); await t.at('#line').pressSequentially(mine.slice(11), { delay: 45 }); await t.press('#on'); }
    await shows(t, '#found');
    await says(t, '#yours', keys ? given[4] : mine, "the reader's own line on the last screen");
    const rows = await t.p.evaluate(() => [...document.querySelectorAll('#rows .said')].map((e) => e.textContent)), k = given.findIndex((g, i) => !t.same(rows[i], g));
    if (keys) await t.expect(() => t.p.evaluate(() => [...document.querySelectorAll('main textarea')].every((e) => !e.value)), 'Keep it to myself was pressed, and a box of the page still holds the line');
    await t.expect(k < 0, `step ${k + 1} was answered "${given[k]}", and the last screen says "${rows[k]}"`);
  } },
  // Eight cards, every second one called human. The author of the first is taken away again, and another guess counts.
  [C03]: { rule: reports, first: '#first', async play(t, keys) {
    const C = t.facts.cards, given = [], card = '#stage .card:not(.unseen)', high = new Set(), guess = (g) => keys ? t.key(g === 'human' ? 'ArrowLeft' : 'ArrowRight') : t.touch || given.length ? t.press(`#pair [data-g=${g}]`) : push(t, `#pair [data-g=${g}]`, keys);
    // The question stands over the first card alone, and the number of the card at the left, both in one type. A low phone leaves the number out after that.
    const head = async (i) => { const h = await t.p.evaluate(() => { const [q, w, b] = ['q', 'where', 'stage'].map((x) => document.getElementById(x).getBoundingClientRect()); return { asks: q.width > 20, end: q.right, left: w.left, wide: w.width, from: b.left }; }), [a, b] = await type(t, ['#q', '#where']); await t.expect(h.asks === !i, i ? `Who wrote this? still stands over card ${i + 1}` : 'nothing over the first card asks who wrote it'); if (!t.phone) await t.expect(h.left - (i ? h.from : h.end) < 40, `the number of card ${i + 1} stands at ${Math.round(h.left)}, and not at the left`); if (!i) await t.expect(a === b, `the question and the number of the card have two types: ${a} and ${b}`); };
    const words = async (c) => await t.at(card + ' .say').isVisible() && t.same(await t.words(card + ' .say'), c.text), over = () => t.p.evaluate((c) => document.querySelector(c + ' .say').getBoundingClientRect().bottom <= document.querySelector(c + ' .band').getBoundingClientRect().top + 1, card), alone = (c, what) => t.expect(async () => await words(c) && !await t.at(card + ' .name').isVisible(), what);
    const came = (c, i, g) => t.expect(async () => await words(c) && await t.words(card + '.back .name') === c.name && await t.words(card + '.back .verdict') === (g === c.by ? 'Right' : 'Not quite') && await over() && await inView(t, '#next'), `card ${i + 1} was called ${g}, and its words do not stay with ${c.name}, a ${c.by}, under them and Next in view`);
    // An iPhone SE with Safari's bars: the row of numbers, the card and Next stand in the window together.
    if (t.phone) await t.p.setViewportSize({ width: 375, height: 548 });
    const whole = async (when) => !t.phone || await t.expect(() => t.p.evaluate(() => { const n = [...document.querySelectorAll('#guesses .n img, #guesses .n')].filter((e) => e.tagName === 'IMG' || !e.children.length).map((e) => e.getBoundingClientRect().top); return n.length > 7 && Math.min(...n) > -1 && document.getElementById('next').getBoundingClientRect().bottom <= innerHeight; }), `${when} the row of numbers and Next do not stand in the window together`);
    await push(t, '#start', keys);
    if (!keys && !t.phone) { await t.pause(700); await coveredArrows(t, false); }
    for (const [i, c] of C.entries()) {
      let g = i % 2 ? 'human' : 'machine'; await alone(c, `card ${i + 1} does not show the words of ${c.name} alone`); await t.pause(700);          // the page takes no answer in the first moment, so that a double press on Next gives none
      await whole(`before the guess on card ${i + 1}`); await head(i); const came2 = await notYet(t, '#next', `before the guess on card ${i + 1}`, ['#stage', '#pair', '#guesses']);
      // Next works from the moment it is black: at cards 2, 4 and 6 the hand is there already, on the phone at card 3. So by hand too each author is looked at.
      const soon = !keys && (t.phone ? i === 2 : i % 2 && i < 7) && t.p.evaluate(() => new Promise((f) => { const n = document.getElementById('next'), look = () => { const r = n.getBoundingClientRect(); if (n.matches('.am-black')) f([r.left + r.width / 2, r.top + r.height / 2]); else requestAnimationFrame(look); }; look(); }));
      await guess(g);
      if (soon) { const at = await soon; if (t.touch) await t.p.touchscreen.tap(...at); else await t.p.mouse.click(...at); given.push(g); if (await t.expect(async () => await t.words('#where') === `Card ${i + 2} of 8`, `Next is black after card ${i + 1} and does nothing yet`)) continue; }
      await came(c, i, g); await t.rest(); await whole(`with the author of card ${i + 1}`); await came2();
      if (!i) { await t.pause(500); await push(t, keys ? '#peek' : card, keys); await alone(c, 'a press on the card does not take the author away'); await t.pause(700);
        await push(t, keys ? '#peek' : card, keys); await came(c, i, g); await t.pause(700); await push(t, keys ? '#peek' : card, keys); await alone(c, 'a third press on the card does not take the author away'); await t.pause(700); g = 'human'; await guess(g); await came(c, i, g); await t.rest(); }
      if (!soon) given.push(g); high.add(await t.p.evaluate(() => document.getElementById('stage').closest('.board').offsetHeight));
      await t.pause(500); await push(t, '#next', keys);
    }
    await shows(t, '#result');
    await t.expect(high.size === 1, `the board of the cards is ${[...high].join(' and ')} points high, so the page moves from one to the next`);
    await says(t, '#line', `You got ${C.filter((c, i) => c.by === given[i]).length} of 8 right`, 'the score');
  } },
  // Four words out, all back, and out again.
  [C05]: { rule: grammar, first: '#time', async play(t, keys) {
    if (t.phone) await t.p.setViewportSize({ width: 360, height: 640 });          // Put them back was missing here once
    if (t.phone) await estimate(t);
    const F = t.facts.lifted, line = (i) => `#rows .row:nth-child(${i + 1})`, reads = (i, f) => t.expect(async () => t.same(await t.p.locator(line(i) + ' .words .vh').textContent(), f), `sentence ${i + 1} does not read "${f}"`);
    const still = t.phone ? [] : ['#board', '#ways'];          // on a phone the page grows with each word that goes, as it did
    await notYet(t, '#on', 'before a word is out', still); await notYet(t, '#back', 'before a word is out', still);
    const out = async () => { for (const [i, f] of F.entries()) { await push(t, line(i) + ' .tile', keys); await reads(i, f.after); await t.rest(); } };
    await out(); if (!await t.expect(() => t.sees('#back'), 'all four words are out, and Put them back is not there')) return;
    await push(t, '#back', keys); for (const [i, f] of F.entries()) await reads(i, f.before); await t.rest();
    const on = await notYet(t, '#on', 'while the words are in their sentences', still); await notYet(t, '#back', 'when all words are back', still);
    await out(); await on(); await t.expect(() => t.p.evaluate(() => { const [say, sum, on] = ['say', 'sum', 'on'].map((x) => document.getElementById(x).textContent.trim()); return say.includes(sum) && say.endsWith(on); }), 'the fourth word is out, and a screen reader does not hear the closing words and the way on');
    await push(t, '#on', keys); await shows(t, '#read');
  } },
  // Both lines to a place of their own: dragged by one reader, moved with the arrow keys by the other.
  [C08]: { rule: light, first: '#left .key', async play(t, keys) {
    const N = t.facts.lines.things.length;
    let go;
    for (const [id, to] of [['#black', 5], ['#red', 3]]) {
      const from = await value(t, id); go = await notYet(t, '#go', id === '#black' ? 'before a line has moved' : 'with one line moved', ['#stage']);
      if (keys) { await t.at(id).evaluate((e) => e.focus()); for (let k = 0; k < Math.abs(to - from); k++) await t.key(to > from ? 'ArrowDown' : 'ArrowUp', 60); } else {
        await t.still(id + ' .knob'); const h = await middle(t, id + ' .knob'), step = await t.p.evaluate((n) => document.getElementById('full').getBoundingClientRect().height / n, N), goal = { x: h.x, y: h.y + (to - from) * step };
        if (t.touch) await t.fingerDrag(h, goal); else { const m = t.p.mouse; await m.move(h.x, h.y); await m.down(); for (let k = 1; k <= 12; k++) { await m.move(h.x, h.y + (goal.y - h.y) * k / 12); await t.pause(20); } await m.up(); }
      }
      await t.expect(async () => await value(t, id) === to, async () => `the line ${id} was brought to place ${to} and stands at ${await value(t, id)}`);
      await t.pause(400); await t.expect(async () => await agreed(t, light), async () => (await t.ruled).join('; '));
    }
    for (const q of t.phone ? ['#one'] : ['#sayb', '#sayr']) await shows(t, q);
    await go(); await push(t, '#go', keys); await shows(t, '#res'); await shows(t, '#rh');
    // The open row of sources stands in the window at every width of a computer.
    if (!t.phone && !keys) { await t.press('[id^=apx2-] [aria-expanded]'); for (const width of [740, 1024, 1200, 1280]) { await t.p.setViewportSize({ width, height: 800 }); await t.expect(() => t.p.evaluate(() => { const r = document.querySelector('.apx2-box').getBoundingClientRect(); return r.width > 100 && r.left >= 0 && r.right <= innerWidth; }), `at ${width} the open row of sources stands partly beside the window`); } }
  } },
  // Three pictures: one found, one found after two hints, one shown. Then three strips, one by one and all at once.
  [C09]: { rule: movie, first: '#open', async play(t, keys) {
    if (t.phone) await t.p.setViewportSize({ width: 375, height: 548 });          // an iPhone SE with Safari's bars
    // First a hand that taps once more, half a second after Show me: the page moves up to bring the way on into sight, it lands
    // there, and must not take the answer away unread. The page stands as Start left it, since a page that was moved before does not move again. Then a new visit.
    if (t.phone && !keys) {
      await push(t, '#start'); await t.pause(1500); const p = await middle(t, '#acts .show'); await twice(t, p.x, p.y);
      await t.expect(async () => await t.words('#where') === 'Picture 1 of 3' && (await t.words('#ask')).startsWith('Here it is'), 'a second tap on "Show me", half a second later, falls on "Next picture", and the answer is gone before it is read', { key: 'SECOND TAP Show me' });
      await t.arrived(); await t.open(); await t.p.setViewportSize({ width: 375, height: 548 }); await bounces(t);
    }
    // The warning is read before Start, and belongs to it. On a phone it also stands over it.
    await t.expect(() => t.p.evaluate((phone) => { const w = document.getElementById('warn'), s = document.getElementById('start'); return !!(w.compareDocumentPosition(s) & 4) && s.getAttribute('aria-describedby') === 'warn' && (!phone || w.getBoundingClientRect().bottom <= s.getBoundingClientRect().top && s.getBoundingClientRect().bottom <= innerHeight); }, t.phone), 'the warning does not come before Start');
    await push(t, '#start', keys);
    if (!keys && !t.phone) await coveredArrows(t, true);
    for (const [i, c] of t.facts.changes.entries()) {
      await says(t, '#where', `Picture ${i + 1} of 3`, 'the three pictures'); const next = await notYet(t, '#next', `before picture ${i + 1} is solved`, ['#pic', '#ways']);
      const show = t.phone && !keys && await t.p.evaluate(() => { const r = document.querySelector('#acts .show')?.getBoundingClientRect(); return r && { x: r.x, y: r.y, width: r.width, height: r.height }; });
      if (!i) { const l = await type(t, ['#what', '#where', '#clock']); await t.expect(new Set(l).size === 1, `the words over the picture have ${new Set(l).size} types: ${[...new Set(l)].join(' and ')}`); }
      await t.until((keys) => keys || document.getElementById('clock').textContent !== '0:00' || !document.getElementById('blank').hidden, keys); await t.pause(1200);
      if (i === 1) for (const w of ['half', 'quarter']) { await push(t, '#acts .hint', keys); await t.expect(async () => (await t.words('#say')).includes(w), `the hint about the ${w} does not come`); await t.pause(1100); }
      if (i < 2) {
        const c = await change(t);
        if (keys) { const v = await t.p.evaluate(() => { const [, , w, h] = document.getElementById('ring').getAttribute('viewBox').split(' ').map(Number); return w / h; }), go = async (d, k) => { for (let n = Math.round(Math.abs(d)); n; n--) await t.key(k[d > 0 ? 1 : 0], 15); }; await go((c.x - .12) / .04, ['ArrowLeft', 'ArrowRight']); await go((c.y - .12) / .04 / v, ['ArrowUp', 'ArrowDown']); await t.key('Enter'); } else {
          if (!i) { await t.tapAt(...await at(t, .06, .94)); await t.expect(async () => await t.at('#miss').isVisible(), 'a press beside the change is not answered with No change here'); }
          await t.reach('#pic'); await t.tapAt(...await at(t, c.x, c.y));
        }
      } else if (t.touch && !keys) {
        // The button goes with the first of two quick taps. The page takes a second one away for 0.4 seconds, or Safari zooms, and a third a little later
        // counts. The test sets the time of each touch, because a busy machine makes quick taps slow.
        await t.reach('#acts .show'); const p = await middle(t, '#acts .show'); await t.p.evaluate(() => { window.siteTestTaps = []; window.siteTestTouch = performance.now(); Object.defineProperty(TouchEvent.prototype, 'timeStamp', { configurable: true, get: () => window.siteTestTouch }); addEventListener('touchend', (e) => window.siteTestTaps.push(e.defaultPrevented)); });
        for (const later of [0, 385, 415]) { await t.p.evaluate((ms) => { window.siteTestTouch += ms; }, later); await t.p.touchscreen.tap(p.x, p.y); await t.pause(60); }
        await t.p.evaluate(() => { delete TouchEvent.prototype.timeStamp; }); await t.expect(() => t.p.evaluate(() => window.siteTestTaps.join() === 'false,true,false'), async () => `of three taps on one place, the second after 0.385 seconds and the third after 0.415, the page has to take away the second alone, or Safari zooms or a reader's tap is lost. It took away: ${(await t.p.evaluate(() => window.siteTestTaps)).map((x, i) => (x ? ['the first', 'the second', 'the third'][i] : '')).filter(Boolean).join(' and ') || 'none'}`);
      } else await push(t, '#acts .show', keys);
      await says(t, '#ask', `${i < 2 ? 'You found it.' : 'Here it is.'} ${c.says}`, `picture ${i + 1}`); await next(); await t.expect(() => inView(t, '#next'), `picture ${i + 1} is solved, and the way on stands under the edge of the window`); await t.pause(400);
      if (!show || i > 1) { await push(t, '#next', keys); continue; }
      // A hand that taps once more: where the way on stood, Show me may come up. The finger falls where the two lie over each other, half a second
      // later, since the page takes a second tap away for 0.4 seconds.
      await t.reach('#next'); const n = await t.at('#next').boundingBox(), over = (a, b, c, d) => { const x = Math.max(a, c), y = Math.min(a + b, c + d); return y - x > 6 ? (x + y) / 2 : a + b / 2; }, x = over(n.x, n.width, show.x, show.width), y = over(n.y, n.height, show.y, show.height);
      await twice(t, x, y);
      await t.expect(async () => await t.words('#where') === `Picture ${i + 2} of 3` && !await t.at('#ring').isVisible() && !(await t.words('#ask')).startsWith('Here it is'), `a second tap on "Next picture", half a second later, falls on "Show me" and gives the answer to picture ${i + 2} away`, { key: 'SECOND TAP Next picture' });
    }
    await shows(t, '#part2'); await t.pause(400);
    // The gaps are closed when the pieces of a strip touch.
    const shut = (i) => t.p.evaluate((i) => { const r = [...document.querySelectorAll('.track')[i].children].map((e) => e.getBoundingClientRect()); return r.every((b, k) => !k || b.left - r[k - 1].right < 1.5); }, i);
    await t.expect(async () => !await shut(0) && !await shut(1) && !await shut(2), 'a strip has no gaps to close'); const end = await notYet(t, '#next', 'before the gaps are closed', ['#strips', '#gaps']);
    await push(t, '.strip:nth-child(1) .track', keys); await t.expect(async () => await shut(0) && !await shut(1), 'a press on the first strip does not close its gaps alone');
    if (!keys) {
      await t.pause(400);
      // Both clicks in the same task so a slow machine cannot turn this into two slow taps.
      await t.p.evaluate(() => { const strips = document.querySelectorAll('.strip .track'); strips[0].click(); strips[1].click(); });
      await t.expect(async () => !await shut(0) && await shut(1), 'One of two quick presses on different strips was lost');
      await t.pause(400);
      await t.p.evaluate(() => { const strips = document.querySelectorAll('.strip .track'); strips[0].click(); strips[1].click(); });
      await t.expect(async () => await shut(0) && !await shut(1), 'The two strips did not return to their previous state');
    }
    await t.pause(400); await push(t, '#gaps', keys); await t.expect(async () => await shut(0) && await shut(1) && await shut(2), 'Close all the gaps leaves gaps'); await end();
    await t.pause(400); await push(t, '#next', keys); await shows(t, '#result'); await says(t, '#mh', 'You found 2 of 3 changes', 'the score');
    await t.expect(async () => (await t.words('#three li:nth-child(2)')).includes('two hints'), 'the last screen forgets the two hints');
  } },
};
const agreed = async (t, rule) => { const w = { t, in: (f, a) => t.p.evaluate(f, a) }; t.ruled = Promise.resolve([...(await rule(w, { what: '', r: { lines: [] } }) || ['the rule for this page finds none of its parts: crawl/checks.mjs']), ...await awake(w)]); return !(await t.ruled).length; };
// The first screen, and nothing of the visit before it.
const anew = (t, when) => t.expect(async () => await t.at(PLAY[t.page].first).isVisible() && !await t.at('#after').isVisible() && await t.p.evaluate(() => !document.querySelector('.row.out') && [...document.querySelectorAll('main textarea')].every((e) => !e.value) && (!document.getElementById('black') || document.querySelectorAll('.ln.wait').length === 2)), `${when} the reader does not find the first screen as a new visitor does`);
test('site-experiments', { pages: Object.keys(PLAY), on: [COMPUTER, PHONE], limit: 400000, weight: () => 60 }, async (t) => {
  const { play, rule } = PLAY[t.page], kept = () => t.p.evaluate(() => [...Object.keys(localStorage), ...Object.keys(sessionStorage)].concat(/wind/.test(JSON.stringify(history.state)) ? 'the line, in the history' : [], document.cookie || []));
  const end = async () => { await t.expect(async () => await t.at('#after').isVisible() && await t.at('#over').isVisible(), 'the last screen has no way on'); await t.expect(async () => await agreed(t, rule), async () => (await t.ruled).join('; ')); await t.rest(); await looks(t); await cards(t, 4, 'on the last screen'); t.did(); };
  await t.open(); await anew(t, 'on the first visit');
  await bounces(t); await play(t, false); await bounced(t, t.page, false); await end();
  const had = (await kept()).concat((await t.context.cookies()).map((c) => c.name)); await t.expect(!had.length, `the page keeps something of the visit: ${had.join(', ')}`);
  // The browser may keep a page as it was left and show it again: these two events are all that the page hears of it.
  const leave = () => t.p.evaluate(() => { dispatchEvent(new PageTransitionEvent('pagehide', { persisted: true })); dispatchEvent(new PageTransitionEvent('pageshow', { persisted: true })); });
  await leave(); await anew(t, 'after the last screen was left and opened again');
  if (t.page !== C05 && t.page !== C08) { await t.pause(700); await push(t, PLAY[t.page].first + ' button', false); await t.expect(async () => !await t.at(PLAY[t.page].first).isVisible(), 'a second visit does not start'); }
  // Safari's engine breaks when a page is left while its pictures are on their way (reader.mjs): 8 of 120 times here, and 0 of 120 with the wait.
  await t.arrived(); await t.p.goto(t.base + 'about/about.html', { waitUntil: 'load' }); await t.arrived(); await t.p.goBack({ waitUntil: 'load' }); await t.arrived(); await anew(t, 'after another page and Back');
  if (t.phone && t.page === C03) await lowTitle(t);
  if (t.phone) return;
  // The second reader. Nothing moves by itself for longer than an eye can tell.
  await t.open(t.page, { calm: true });
  await t.p.evaluate(() => { window.siteTestMoves = new Set(); const look = () => { for (const a of document.getAnimations()) { const k = a.effect?.getComputedTiming(), of = a.transitionProperty || a.animationName || Object.keys(a.effect.getKeyframes()[0] || {}).join(' '); if (k && k.activeDuration > 40 && /transform|translate|scale|rotate|left|top|inset|width|height|clip/.test(of)) window.siteTestMoves.add(`${a.effect.target?.id || a.effect.target?.className} ${of}`); } requestAnimationFrame(look); }; look(); });
  await bounces(t); await play(t, true); await bounced(t, t.page, true); await end();
  const moves = await t.p.evaluate(() => [...window.siteTestMoves].slice(0, 4)); await t.expect(!moves.length, `the reader asked for less motion, and this moves: ${moves.join(', ')}`);
  await push(t, '#over', true); await anew(t, 'after Take the experiment again');
});

test('site-light-finger', { pages: [C08], on: [PHONE, 'chromium 375'] }, async (t) => {
  await t.open(); await t.still('#black .knob');
  // A line may belong where it starts: a tap on its handle leaves it there and counts.
  for (const id of ['#black', '#red']) { const h = await middle(t, id + ' .knob'), was = await value(t, id); await t.tapAt(h.x, h.y); await t.expect(async () => !await t.at(id + '.wait').count() && await value(t, id) === was, `a tap on the handle of ${id} does not count, or moves the line`); await t.pause(500); await t.expect(async () => await agreed(t, light), async () => (await t.ruled).join('; ')); }
  await t.still('#black .knob');
  const step = await t.p.evaluate((n) => document.getElementById('full').getBoundingClientRect().height / n, t.facts.lines.things.length), top = await t.p.evaluate(() => scrollY);
  for (const [id, by] of [['#black', 4], ['#red', -5]]) {
    const h = await middle(t, id + ' .knob'), was = await value(t, id), goal = { x: h.x, y: h.y + by * step }; let held = 0;
    await t.expect(await t.swipes(h.x, h.y), `a finger on the line ${id} scrolls the page and does not move the line`);
    await t.fingerDrag(h, goal, { hold: async () => { for (let k = 0; k < 20; k++) { held = Math.abs((await middle(t, id + ' .knob')).y - goal.y); if (held < 14) break; await t.pause(80); } await t.expect(Math.abs(await t.p.evaluate(() => scrollY) - top) < 3, `the page scrolls while a finger drags the line ${id}`); } });
    await t.expect(held < 14, `the line ${id} lies ${Math.round(held)} points away from the finger that drags it`);
    await t.expect(async () => await value(t, id) === was + by, async () => `a finger dragged the line ${id} by ${by} places from ${was}, and it stands at ${await value(t, id)}`); await t.still(id + ' .knob');
  }
  await t.expect(async () => await agreed(t, light), async () => (await t.ruled).join('; '));
  // Beside the two handles the page scrolls as everywhere.
  const pale = await middle(t, '#pale li:nth-child(8) img'); await t.expect(!await t.swipes(pale.x, pale.y), 'a finger on the drawings cannot scroll the page');
  t.did();
});

// ---- The Stitched Movie: how fast it blinks is a promise to readers with epilepsy, so it is counted in real time. The two pictures are compared
// point by point: they differ inside the red line that tells the answer, and nowhere else.
test('site-flicker', { pages: [C09] }, async (t) => {
  await t.open(); await t.orientation('#open .first .text', '#start', /find what changes/);
  await t.expect(async () => /^Warning:.*flashing images/.test(await t.words('#warn')), 'nothing warns of the flashing pictures before Start');
  const watch = (ms) => t.p.evaluate(async (ms) => { const at = [], faces = new Set(), end = performance.now() + ms, off = document.getElementById('blank'), B = document.getElementById('imB'); let was = !off.hidden; while (performance.now() < end) { const on = !off.hidden; if (on && !was) at.push(performance.now()); was = on; faces.add(+getComputedStyle(B).opacity > .5 ? 'B' : 'A'); await new Promise((f) => requestAnimationFrame(f)); } return { greys: at.length, close: Math.min(...at.slice(1).map((x, i) => x - at[i])), faces: [...faces].sort().join('') }; }, ms);
  await t.press('#start'); await t.until(() => !document.getElementById('blank').hidden);
  const w = await watch(4200);
  await t.expect(w.faces === 'AB' && w.greys >= 4, `in four seconds ${w.greys} grey moments came and the picture ${w.faces === 'AB' ? 'changed' : 'never changed'}`);
  await t.expect(!(w.greys > 9 || w.close < 460), `the picture flashes faster than twice a second: ${w.greys} times in 4.2 seconds, two of them ${Math.round(w.close)} thousandths apart`);
  await t.press('#hold'); const p = await watch(1500); await t.expect(!p.greys && p.faces.length === 1 && await t.at('#paused').isVisible(), 'Pause does not hold the picture still');
  await t.press('#hold'); await t.expect((await watch(2500)).greys > 0, 'Go on does not go on');
  // Who paused it and then asks for the answer gets a picture that stays still, and the same button sets it going.
  const held = async (what) => { const h = await watch(2600); await t.expect(!h.greys && h.faces.length === 1, what); };
  await t.press('#hold'); await t.press('#acts .show'); await t.pause(700); await held('the picture was paused, and with the answer it blinks again');
  await t.press('#hold'); await t.expect((await watch(2600)).greys > 0, 'with the answer there Go on does not go on');
  await t.press('#hold'); await t.pause(200); await held('with the answer there Pause does not hold the picture still');
  await t.press('#acts .am-soft'); await t.pause(700);
  const out = await watch(2600); await t.expect(!out.greys && out.faces === 'AB', 'Take the blinks out leaves the blinks, or stops the change');
  await t.press('#hold'); await t.pause(200); await held('without the blinks Pause does not hold the picture still');
  // Less motion: no grey moment at all, and one slow change for each press.
  await t.open(t.page, { calm: true });
  await t.expect(async () => /^Nothing flashes/.test(await t.words('#warn')), 'the reader asked for less motion, and the first screen does not say that nothing flashes');
  await t.press('#start'); await t.pause(1500); const c = await watch(2500); await t.expect(!c.greys && c.faces === 'A', 'the reader asked for less motion, and the picture changes by itself');
  await t.press('#acts .other'); const slow = await watch(2600); await t.expect(!slow.greys && slow.faces === 'AB', 'Show the other version does not show it');
  for (const [i, x] of t.facts.changes.entries()) {
    await t.pause(400); await t.press('#acts .show'); await t.pause(700); await t.rest();
    if (i) await t.expect(async () => await t.words('#clock') === '0:00', async () => `nobody has started the clock of ${x.name}, and it says ${await t.words('#clock')}`);
    const shot = async () => (await t.at('#pic').screenshot({ animations: 'disabled' })).toString('base64'), one = await shot(); await t.press('#acts .am-soft', { calm: 700 }); const two = await shot();
    const d = await t.p.evaluate(async ([a, b]) => {
      const px = async (x) => { const i = new Image(); i.src = 'data:image/png;base64,' + x; await i.decode(); const c = document.createElement('canvas'); c.width = i.width; c.height = i.height; const g = c.getContext('2d'); g.drawImage(i, 0, 0); return g.getImageData(0, 0, c.width, c.height); };
      const p = await px(a), q = await px(b), ring = document.getElementById('ring'), [X, Y, W, H] = ring.getAttribute('viewBox').split(' ').map(Number), n = ring.querySelector('.red').getAttribute('d').match(/[\d.]+/g).map(Number), xs = n.filter((_, i) => !(i % 2)), ys = n.filter((_, i) => i % 2), pad = 26, box = [Math.min(...xs) - pad, Math.max(...xs) + pad, Math.min(...ys) - pad, Math.max(...ys) + pad];
      let on = 0, off = 0, area = 0, rest = 0;
      for (let y = 0; y < p.height; y++) for (let x = 0; x < p.width; x++) { const k = (y * p.width + x) * 4, d = Math.abs(p.data[k] - q.data[k]) + Math.abs(p.data[k + 1] - q.data[k + 1]) + Math.abs(p.data[k + 2] - q.data[k + 2]) > 60, u = X + x / p.width * W, v = Y + y / p.height * H; if (u > box[0] && u < box[1] && v > box[2] && v < box[3]) { area++; on += d; } else { rest++; off += d; } }
      return { on: on / area, off: off / rest };
    }, [one, two]);
    await t.expect(d.on > .05, `${x.name}: what is told to change is the same in both pictures (${Math.round(d.on * 100)} percent of it differs)`);
    await t.expect(d.off < .002, `${x.name}: the two pictures differ outside the red line as well (${Math.round(d.off * 1000) / 10} percent of the rest)`);
    if (i < 2) { await t.pause(400); await t.press('#next'); await t.pause(1200); }
  }
  t.did();
});

// ---- Still Point
const GALLERY = ['stillpoint/collection.html'], isOpen = (t) => t.until(() => document.getElementById('box').classList.contains('open'), null, 3000);
const loaded = (t) => t.until(() => { const i = document.getElementById('bimg'); return i.complete && i.naturalWidth > 0 && i.getBoundingClientRect().width > 100; }, null, 8000);
const isIt = async (t, i, after) => { await t.expect(async () => await t.p.locator('#measure').getAttribute('aria-valuenow') === String(i + 1), async () => `${after}, picture ${i + 1} is meant, and number ${await t.p.locator('#measure').getAttribute('aria-valuenow')} shows`); await agrees(t, gallery, '#bimg'); };
test('site-gallery-zoom', { pages: GALLERY }, async (t) => {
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
// The marker at the foot goes with the hand and stays where it is let go, also past both ends and when the window loses the focus for a moment. The
// picture, its number, its title and its address are those of that place.
async function marker(t, ids) {
  const line = await t.at('#measure').boundingBox(), y = line.y + 16.5, N = ids.length, end = { first: 0, last: 0 }, hand = async (to, what) => {
    const from = await middle(t, '#tick'); let off = 0; const far = async () => { off = Math.abs((await middle(t, '#tick')).x - Math.min(Math.max(to, line.x + 12), line.x + line.width - 12)); };
    if (t.touch) await t.fingerDrag({ x: from.x, y }, { x: to, y }, { hold: async () => { for (let k = 0; k < 20; k++) { await far(); if (off < 9) break; await t.pause(80); } } }); else {
      const m = t.p.mouse; await m.move(from.x, y); await m.down(); for (let k = 1; k <= 14; k++) { await m.move(from.x + (to - from.x) * k / 14, y + (k % 3)); await t.pause(12); 
        if (k === 5) {
          const stopped = await t.p.evaluate(() => !document.querySelector('#measure').dispatchEvent(
            new MouseEvent('contextmenu', { button: 2, buttons: 3, bubbles: true, cancelable: true })));
          await t.expect(stopped, 'A second mouse button opens the context menu during a drag');
        }
        // The browser lets go of the pointer now and then, and the window loses the focus: the hand still holds the marker.
        if (k === 7) await t.p.evaluate(() => { window.dispatchEvent(new Event('blur')); const m = document.getElementById('measure'); for (const id of [1, 2]) try { m.releasePointerCapture(id); } catch { /* it does not have it */ } }); }
      for (let k = 0; k < 20; k++) { await t.pause(60); await far(); if (off < 9) break; } await m.up();
    }
    await t.expect(off < 9, `${what}, the marker lies ${Math.round(off)} points away from the hand`); await t.pause(700); await t.expect(async () => await isOpen(t), `${what}, and the picture is closed`);
  };
  await hand(Math.max(2, line.x - 60), 'the marker is dragged past the left end'); if (!await isOpen(t)) return; await loaded(t); await isIt(t, 0, 'the marker was let go past the left end'); end.first = (await middle(t, '#tick')).x;
  await hand(Math.min(t.p.viewportSize().width - 2, line.x + line.width + 60), 'the marker is dragged past the right end'); if (!await isOpen(t)) return; await loaded(t); await isIt(t, N - 1, 'the marker was let go past the right end'); end.last = (await middle(t, '#tick')).x; if (end.last - end.first < 100) return;
  for (const part of [.4, .46, .82]) {
    const x = Math.round(end.first + (end.last - end.first) * part), n = Math.round((x - end.first) / (end.last - end.first) * (N - 1)); await hand(x, `the marker is dragged to ${Math.round(part * 100)} percent of the line`); if (!await isOpen(t)) return;
    await loaded(t); await isIt(t, n, `the marker was let go at ${Math.round(part * 100)} percent`); await t.pause(900); await isIt(t, n, 'a second after the marker was let go'); await t.expect(async () => Math.abs((await middle(t, '#tick')).x - (end.first + (end.last - end.first) * n / (N - 1))) < 2, 'the marker does not stand at the place of its picture');
  }
}
// A finger that moves across the picture brings the next one, and back the one before.
test('site-gallery-finger', { pages: GALLERY, on: [PHONE, 'chromium 375', COMPUTER] }, async (t) => {
  const ids = Object.keys(t.facts.pictures);
  await t.open(t.page + '#' + ids[6]);
  if (!await t.expect(async () => await isOpen(t) && await loaded(t), 'a picture opened by its address does not show')) return;
  if (!t.touch) await pictureShare(t);
  await t.pause(600); await marker(t, ids); t.did(); if (!t.touch) return;
  await t.open(t.page + '#' + ids[6]); await t.p.reload({ waitUntil: 'load' }); await loaded(t); await t.pause(600);
  const y = t.p.viewportSize().height * .45, W = t.width;
  await t.expect(await t.swipes(W / 2, y, 'pan-x'), 'a finger that moves sideways over the picture scrolls the page');
  await t.fingerDrag({ x: W * .8, y }, { x: W * .2, y }, { steps: 9 }); await t.pause(500);
  await isIt(t, 7, 'a finger moved to the left over the picture');
  await t.fingerDrag({ x: W * .2, y }, { x: W * .8, y }, { steps: 9 }); await t.pause(500);
  await isIt(t, 6, 'a finger moved to the right over the picture');
  await t.expect(async () => await isOpen(t), 'after two swipes the picture is closed');
  t.did();
});
// A walk at one size cannot see a new column count. It also waits between presses.
const BOOKS = 'AI-future-canon/ai-future-canon.html', STORY = 'did-ai-write-this/a-likely-story.html';
test('site-turn-and-repeat', { pages: [BOOKS, ...GALLERY, STORY], on: [COMPUTER, PHONE], later: true }, async (t) => {
  await t.open(t.page, { calm: true });
  if (t.page === STORY) await humanize(t);
  else {
    if (t.page === BOOKS) await jumps(t);
    await turn(t, t.page === BOOKS ? '.card' : '#gallery > *', t.page === BOOKS ? 7 : 19);
  }
  t.did();
});

// The list of the minds: a tap opens it, and a tap elsewhere closes it.
test('site-names-of-minds', { pages: ['stillpoint/stillpoint.html'], on: [PHONE] }, async (t) => {
  await t.open();
  const shown = () => t.p.evaluate(() => { const e = document.getElementById('who-names'), s = getComputedStyle(e); return s.visibility === 'visible' && +s.opacity > .9 && s.display !== 'none'; });
  await t.expect(async () => !await shown(), 'the list of the minds is open before anyone asks');
  await t.press('.who', { calm: 500 });
  await t.expect(async () => await shown() && await t.p.locator('#who-names > span').count() === t.facts.counts.minds, `the words that open the list of the minds were pressed and ${t.facts.counts.minds} names do not show`);
  const b = await t.still('#who-names');
  await t.expect(b.x >= -1 && b.x + b.width <= t.width + 1, 'the list of names stands partly outside the window');
  await t.p.mouse.move(5, 5);
  await t.press('h1,h2,.text p:last-of-type', { calm: 500 });
  await t.expect(async () => !await shown(), 'a press elsewhere does not close the list of names');
  t.did();
});

// The drawing at the top moves, and stays still for a reader who asked their device for less motion.
const HEROES = { 'artificial-minds-and-the-law/artificial-minds-and-the-law.html': '#hero-fig', 'feeding-an-ai-agent-the-facts/your-order-is-on-the-truck.html': '.hero-img', 'artificial-mind-of-your-own/a-talking-machine-of-your-own.html': '.hero .lattice-box',
  'folding-a-protein-folding-a-shirt/folding-a-protein-folding-a-shirt.html': 'figure.hero-img', 'why-so-much-data/who-learns-faster-a-toddler-or-a-chatbot.html': '.hero .wide', 'lora-fine-tuning/same-camera-new-lens.html': '.lens-fx', 'AI-future-canon/ai-future-canon.html': 'figure.hero', 'about/about.html': '#globe' };
// Who Killed Aldous Finch?: each of the nine cards of the witnesses is fastened once by its pin when it comes into sight, and on Ellen's a pencil crosses out
// the wrong time. The page for a reader who asked for less motion is the yardstick: there the drawing on the paper has the pin, and nothing moves. When the
// movement is over each card has to look the same, point by point. No name of a class of the movement stands here.
const FINCH = 'A-Salon-of-Witnesses/who-killed-aldous-finch.html', CARDS = '.col .placard', STRUCK = 1;
// Runs in the page from its first moment: how often something begins to move in each card, and how far a letter of it is ever from its place in the card.
const PINS = () => {
  const w = window.siteTestPins = { runs: [], off: [], home: [], touched: [], shut: [], calls: [] };
  // Each beginning of a movement is a call of animate. Calls within a tenth of a second belong to one beginning.
  const own = Element.prototype.animate; if (own) Element.prototype.animate = function (...a) { const c = this.closest('.col .placard'), i = [...document.querySelectorAll('.col .placard')].indexOf(c); if (i >= 0) { const now = performance.now(), l = w.calls[i] ||= []; if (!(now - l.at(-1) < 100)) w.runs[i] = (w.runs[i] || 0) + 1; l.push(now); } return own.apply(this, a); };
  const letters = (c) => { const o = c.getBoundingClientRect(), l = [o.width, o.height], k = document.createTreeWalker(c, NodeFilter.SHOW_TEXT), r = document.createRange(); for (let n; (n = k.nextNode());) if (n.data.trim() && !n.parentElement.closest('svg')) { r.selectNodeContents(n); for (const b of r.getClientRects()) l.push(b.left - o.left, b.top - o.top, b.width, b.height); } return l; };
  w.letters = letters;
  const look = () => {
    document.querySelectorAll('.col .placard').forEach((c, i) => {
      const on = c.getAnimations({ subtree: true }).some((a) => a.playState !== 'finished'); 
      // On Ellen's card the drawn pin is gone before the pencil starts.
      if (i === 1) for (const a of c.getAnimations({ subtree: true })) { const k = a.effect.getComputedTiming(); if (a.currentTime >= k.delay && a.currentTime < k.delay + k.duration) { if (a.effect.target.closest('.struck')) w.pencil ??= performance.now(); else w.pin = performance.now(); } }
      const l = letters(c), key = `${innerWidth}x${innerHeight} ${document.fonts.status}`; if (w.home[i]?.key !== key) w.home[i] = { key, l }; else if (on || !w.runs[i]) w.off[i] = Math.max(w.off[i] || 0, l.length === w.home[i].l.length ? Math.max(...l.map((x, k) => Math.abs(x - w.home[i].l[k]))) : 99);
    });
    requestAnimationFrame(look);
  };
  // How long a card stood in sight with its closed pin before the script came to it, from the first moment that anything was drawn.
  const early = () => { const now = performance.now(); if (performance.getEntriesByType('paint').length) document.querySelectorAll('.col .placard').forEach((c, i) => { const r = c.getBoundingClientRect(); if (w.touched[i] === undefined && r.bottom > 0 && r.top < innerHeight) { const l = w.shut[i] ||= [now, 0]; l[1] = now - l[0]; } }); if (performance.now() < 4000) requestAnimationFrame(early); }; requestAnimationFrame(early);
  // When something is first added to a card or changed on it.
  new MutationObserver((l) => { const all = [...document.querySelectorAll('.col .placard')]; for (const m of l) { const i = all.indexOf(m.target); if (i >= 0 && (m.type === 'attributes' || [...m.addedNodes].some((x) => x.nodeType === 1 && !x.matches('.struck')))) w.touched[i] ??= performance.now(); } }).observe(document, { subtree: true, childList: true, attributes: true, attributeFilter: ['class'] });
  addEventListener('DOMContentLoaded', look);
};
// How far across the struck words a dark line runs, in percent: the letters leave gaps, and a line has none.
const LINE = async (a) => { const i = new Image(); i.src = 'data:image/png;base64,' + a; await i.decode(); const c = document.createElement('canvas'); c.width = i.width; c.height = i.height; const g = c.getContext('2d'); g.drawImage(i, 0, 0); const d = g.getImageData(0, 0, c.width, c.height).data; let n = 0; for (let x = 0; x < c.width; x++) for (let y = Math.round(c.height * .3); y < c.height * .72; y++) { const k = (y * c.width + x) * 4; if (d[k] + d[k + 1] + d[k + 2] < 390) { n++; break; } } return Math.round(n / c.width * 100); };
// The dark points in the place of the pin, at the head of the card and over its first line: how many in the one picture, and how many are dark in one of two alone.
// The shadow of the pin and the torn edge under it are pale, and come up with the pin on the paper: they do not count.
const INK = async (l) => { const f = async (a) => { const i = new Image(); i.src = 'data:image/png;base64,' + a; await i.decode(); const c = document.createElement('canvas'); c.width = i.width; c.height = i.height; const g = c.getContext('2d'); g.drawImage(i, 0, 0); const d = g.getImageData(c.width * .36 | 0, 0, c.width * .24 | 0, c.height * .26 | 0).data; return Array.from({ length: d.length / 4 }, (_, k) => d[k * 4] + d[k * 4 + 1] + d[k * 4 + 2] < 300); }, [p, q] = [await f(l[0]), l[1] && await f(l[1])]; return q ? p.filter((x, k) => x !== q[k]).length : p.filter(Boolean).length; };
// An observer that never calls back by itself: the cards wait, and the test starts one by hand.
const WAIT = () => { window.siteTestSeen = []; window.IntersectionObserver = class { constructor(f) { this.f = f; this.on = new Set(); window.siteTestSeen.push(this); } observe(e) { this.on.add(e); } unobserve(e) { this.on.delete(e); } disconnect() { this.on.clear(); } takeRecords() { return []; } }; };
async function pins(t) {
  const n = await t.p.locator(CARDS).count(), W = [[1280, 800, ''], [375, 667, ' on a phone'], [667, 375, ' on a phone on its side']], name = (i) => `witness card ${i + 1}`;
  await t.expect(n === 9, `${n} cards of witnesses stand in the story, and nine are meant`);
  const go = async (i, ms = 1500) => { await t.p.evaluate(([q, i]) => document.querySelectorAll(q)[i].scrollIntoView({ block: 'center', behavior: 'instant' }), [CARDS, i]); await t.pause(ms); };
  const shot = async (i) => { const b = await t.p.locator(CARDS).nth(i).boundingBox(); return (await t.p.screenshot({ clip: { x: b.x, y: Math.max(0, b.y), width: b.width, height: Math.min(b.height, t.p.viewportSize().height - Math.max(0, b.y)) } })).toString('base64'); };
  const struck = async () => t.p.evaluate(LINE, (await t.p.locator(CARDS).nth(STRUCK).locator('s').screenshot()).toString('base64'));
  // Ellen's crossed-out words are drawn by the pencil in one and by the browser in the other, so they are left out of the comparison and asked for by themselves.
  const cover = (on) => t.p.evaluate(([q, i, on]) => { document.querySelectorAll(q)[i].querySelector('.struck').style.opacity = on ? 0 : ''; }, [CARDS, STRUCK, on]);
  const all = async () => { const l = []; await cover(true); for (let i = 0; i < n; i++) { await go(i, 120); l.push([await shot(i), await t.p.evaluate(([q, i]) => window.siteTestPins ? window.siteTestPins.letters(document.querySelectorAll(q)[i]) : [], [CARDS, i])]); } await cover(false); return l; };
  const same = async (is, must, when) => { for (let i = 0; i < n; i++) { const by = await t.p.evaluate(OTHER, [must[i][0], is[i][0], true]), off = Math.max(0, ...is[i][1].map((x, k) => Math.abs(x - must[i][1][k]))); await t.expect(by <= 25, `${name(i)} is not as it is on the paper ${when}: ${by} points are other, so its pin is missing, stands twice or lies beside its place`, { key: `PIN ${i + 1} ${when}` }); await t.expect(off < .6 && is[i][1].length === must[i][1].length, `the words of ${name(i)} stand ${off.toFixed(1)} points from their place ${when}`, { key: `WORDS ${i + 1} ${when}` }); } };
  const line = async (when) => { await go(STRUCK, 200); const k = await struck(); await t.expect(k >= 88, `"nine o'clock" on Ellen's card is not crossed out ${when}: the line runs over ${k} percent of it`, { key: `STROKE ${when}` }); };
  const runs = () => t.p.evaluate((n) => Array.from({ length: n }, (_, i) => window.siteTestPins.runs[i] || 0), n);
  t.before = PINS; const paper = {};
  // Less motion: nothing moves, and pin and stroke are there at once.
  for (const [width, height, where] of W) { await t.open(t.page, { calm: true }); await t.p.setViewportSize({ width, height }); await t.again(); paper[width] = await all(); await t.expect((await runs()).every((x) => !x), `a card of a witness moves although the reader asked for less motion${where}`, { key: `CALM${where}` }); if (width === 1280) { const ink = await t.p.evaluate(INK, [paper[1280][0][0]]); await t.expect(ink > 60, `with less motion the paper of a card has no pin: ${ink} dark points stand in its place`, { key: 'CALM pin' }); } }
  for (const [width, height, where] of W) {
    await t.open(); await t.p.setViewportSize({ width, height }); await t.again(); await t.p.evaluate(() => scrollTo({ top: 0, behavior: 'instant' })); await t.pause(400);
    // One card after the other. On the third the reader scrolls away in the middle of it, and on Ellen's while the pencil draws.
    for (let i = 0; i < n; i++) { if (i === 2 || i === STRUCK) { await go(i, i === 2 ? 250 : 800); await t.p.evaluate(() => scrollBy({ top: -innerHeight * 2, behavior: 'instant' })); await t.pause(900); } await go(i, 1400); }
    const once = await runs(); await t.expect(once.every((x) => x === 1), `the pins move ${once.join(', ')} times${where}, and once is meant for each`, { key: `ONCE${where}` });
    await same(await all(), paper[width], `after it was fastened${where}`); await line(`after the pencil${where}`);
    await t.p.evaluate(() => scrollTo({ top: 0, behavior: 'instant' })); await t.pause(500); for (let i = 0; i < n; i++) await go(i, 350);
    const twice = await runs(); await t.expect(twice.join() === once.join(), `a card moves again when the reader comes back to it${where}: ${twice.join(', ')} times`, { key: `AGAIN${where}` });
    const off = await t.p.evaluate(() => Math.max(0, ...window.siteTestPins.off.filter(Boolean))); await t.expect(off < .6, `the words of a card move by ${off.toFixed(1)} points while it is fastened${where}`, { key: `MOVES${where}` });
  }
  // Before and in the middle of it. While a card waits its paper shows no pin at all. Just before the drawn pin fades it lies on the one on the paper.
  for (const [width, height, where] of W) {
    t.before = '(' + PINS + ')(); (' + WAIT + ')();'; await t.open(); await t.p.setViewportSize({ width, height }); await t.again(); const l = [];
    for (let i = 0; i < n; i++) { await go(i, 150); l.push(await t.p.evaluate(INK, [await shot(i)])); }
    await t.expect(l.every((x) => x <= 12), `a card that waits for its pin shows one already${where}: ${l.join(', ')} dark points stand in its place`, { key: `WAITS${where}` });
    // Feed the existing observer a card with only the pin strip in view.
    // The drawing must start on this callback, before the 400 ms fallback.
    const immediate = await t.p.evaluate(q => {
      const c = document.querySelectorAll(q)[3], { width, height } = c.getBoundingClientRect();
      const visible = width * .11, r = new DOMRect(0, innerHeight - visible, width, height);
      for (const o of window.siteTestSeen) if (o.on.has(c)) o.f([{ target: c, isIntersecting: true,
        boundingClientRect: r, intersectionRatio: visible / height, intersectionRect: new DOMRect(0, r.y, width, visible) }], o);
      return window.siteTestPins.runs[3] === 1;
    }, CARDS);
    await t.expect(immediate, 'The whole pin is in view but it waits for more of the card' + where);
    await go(0, 200); await t.p.evaluate((q) => { const c = document.querySelector(q), r = c.getBoundingClientRect(); for (const o of window.siteTestSeen) if (o.on.has(c)) o.f([{ target: c, isIntersecting: true, intersectionRatio: 1, boundingClientRect: r, intersectionRect: r }], o); for (const a of c.getAnimations({ subtree: true })) { a.pause(); a.currentTime = 484; } }, CARDS); await t.pause(250);
    const ink = await t.p.evaluate(INK, [paper[width][0][0]]), by = await t.p.evaluate(INK, [paper[width][0][0], await shot(0)]); console.log(`pins ${width} ${t.engine}: waiting ${l.join(',')}, the pin on the paper has ${ink}, at 484 ms ${by} of them are other`);
    await t.expect(by <= ink * (width === 375 ? .55 : .35), `the drawn pin does not lie on the one on the paper when it is closed${where}: ${by} dark points are other, and the pin has ${ink}`, { key: `CLOSED${where}` });
  }
  t.before = PINS;
  // Straight into the chapter of the last three cards, by its address, as a search result leads there. What stands in sight is fastened without a scroll.
  const place = await t.p.evaluate((q) => { const c = document.querySelectorAll(q)[6]; return [...document.querySelectorAll('h2[id]')].filter((h) => h.compareDocumentPosition(c) & 4).at(-1).id; }, CARDS);
  await t.open(`${t.page}#${place}`); await t.p.setViewportSize({ width: 1280, height: 992 }); await t.again(); await t.pause(1800);
  const near = await t.p.evaluate((q) => [...document.querySelectorAll(q)].map((c, i) => { const r = c.getBoundingClientRect(); return Math.min(r.bottom, innerHeight) - Math.max(r.top, 0) >= r.height * .6 ? i : -1; }).filter((i) => i >= 0), CARDS), ran = await runs();
  // Such a card may have been drawn before the script came. Then it keeps its closed pin and does not play: a pin that opens under the reader's eye is a fault.
  const early = await t.p.evaluate((l) => l.filter((i) => window.siteTestPins.runs[i] && window.siteTestPins.shut[i]?.[1] >= 100), near);
  await t.expect(!early.length, `a reader who comes by the address #${place} sees the closed pin of ${early.map(name).join(' and ')} open again`, { key: 'ADDRESS early' });
  await t.expect(near.length > 0 && ran.every((x) => x <= 1), `a reader who comes by the address #${place} has ${near.length} cards in sight, and they moved ${ran.join(', ')} times`, { key: 'ADDRESS' });
  const there = []; for (const i of near) there.push([i, await t.p.evaluate(([q, i]) => { const c = document.querySelectorAll(q)[i], x = [...c.children].filter((e) => e.localName === 'svg' && e.checkVisibility()); return x.length; }, [CARDS, i])]); await t.expect(there.every(([, k]) => !k), `a reader who comes by the address #${place} sees ${there.filter(([, k]) => k).map(([i]) => name(i)).join(' and ')} without its pin`, { key: 'ADDRESS pin' });
  for (const i of [6, 7, 8, 5, 4, 3, 2, 1, 0]) await go(i, 1400); await t.p.setViewportSize({ width: 1280, height: 800 }); await t.pause(300);
  await same(await all(), paper[1280], 'for a reader who came by an address and read on, down and up'); await line('for a reader who came by an address');
  // A card that comes to rest with less than half of it in sight, but with the place of its pin, and a card in a window too low to hold half of one.
  await t.open(); await t.p.evaluate(([q, i]) => { const r = document.querySelectorAll(q)[i].getBoundingClientRect(); scrollTo({ top: r.top + scrollY - innerHeight + r.height * .42, behavior: 'instant' }); }, [CARDS, 3]); await t.pause(1800);
  await t.expect((await runs())[3] === 1, `${name(3)} rests at the foot of the window with the place of its pin in sight, and has no pin`, { key: 'REST' });
  // A fully visible pin must not wait for another scroll.
  await t.open(); await t.p.evaluate(([q, i]) => { const r = document.querySelectorAll(q)[i].getBoundingClientRect(); scrollTo({ top: r.top + scrollY - innerHeight + r.height * .31, behavior: 'instant' }); }, [CARDS, 3]); await t.pause(1800); const low = (await runs())[3];
  await t.expect(low === 1, 'No pin before scrolling on from 31 percent visibility');
  await go(3, 1500);
  await t.expect((await runs())[3] === 1, `${name(3)} rested with 31 percent in sight and moved ${low} times, and ${(await runs())[3]} times when the reader went on`, { key: 'REST low' });
  await t.open(); await t.p.setViewportSize({ width: 667, height: 110 }); await t.again(); for (const i of [0, STRUCK]) await go(i, 1500); await t.expect((await runs()).slice(0, 2).every((x) => x === 1), 'in a very low window, as with large letters on a phone on its side, a card is never fastened', { key: 'LOW' });
  // The pencil waits until the drawn pin is gone.
  const ends = await t.p.evaluate(() => [window.siteTestPins.pin, window.siteTestPins.pencil]); await t.expect(ends[0] < ends[1], ends.every(Number.isFinite) ? `the pencil on Ellen's card starts ${Math.round(ends[0] - ends[1])} thousandths of a second before the pin is done` : "on Ellen's card the pin or the pencil never moves", { key: 'ORDER' });
  await t.p.setViewportSize({ width: 375, height: 667 });
  await t.p.evaluate(() => { const root = document.documentElement; root.style.fontSize = 2 * parseFloat(getComputedStyle(root).fontSize) + 'px'; });
  // Measure the printed ink itself. Do not infer its shape from a computed
  // border width during a change of viewport and root type.
  await t.pause(350);
  await t.p.locator(CARDS).nth(5).evaluate(e => {
    scrollTo({ top: scrollY + e.getBoundingClientRect().top - 90, behavior: 'instant' });
  });
  await t.pause(1800);
  const hide = await t.p.addStyleTag({ content: '.placard { color: transparent !important }' });
  const foot = await t.p.evaluate(async png => {
    const i = new Image(); i.src = 'data:image/png;base64,' + png; await i.decode();
    const c = document.createElement('canvas'); c.width = i.width; c.height = i.height;
    const g = c.getContext('2d'); g.drawImage(i, 0, 0);
    const w = Math.floor(i.width * .24), h = Math.min(i.height, Math.floor(i.width * .5));
    const data = g.getImageData(Math.floor(i.width * .36), 0, w, h).data;
    for (let k = w * h - 1; k >= 0; k--)
      if (data[k*4] + data[k*4+1] + data[k*4+2] < 270) return Math.floor(k / w) / i.width;
    return -1;
  }, await shot(5));
  await hide.evaluate(e => e.remove());
  await t.expect(foot > 0 && foot < .105, 'Printed pin ends at ' + foot + ' of the width at double text, or the page draws it in another way now');
  // High contrast, and a browser that cannot move things: the script stays out, and the paper has its pin and the wrong time its line.
  const crossed = () => t.p.evaluate(([q, i]) => getComputedStyle(document.querySelectorAll(q)[i].querySelector('s')).textDecorationLine.includes('line-through'), [CARDS, STRUCK]);
  for (const [says, before] of [['in high contrast', null], ['in a browser that cannot move things', '(' + PINS + ')(); delete Element.prototype.animate;']]) {
    t.before = before || PINS; const must = before ? paper[1280] : null; await t.open(); if (!before) { await t.p.emulateMedia({ forcedColors: 'active' }).catch(() => {}); if (!await t.p.evaluate(() => matchMedia('(forced-colors: active)').matches)) { t.note(`${t.engine} here has no high contrast to choose`); continue; } await t.again(); }
    if (must) await same(await all(), must, says); else for (const i of [0, STRUCK]) await go(i, 900);
    await t.expect((await runs()).every((x) => !x) && await crossed(), `${says} a card moves, or the wrong time on Ellen's card has no line through it`, { key: `OUT ${says}` });
  }
  t.before = PINS;
  // On paper, before any card was seen: with the word that the browser gives before it prints, and without it.
  const sheet = async (calm, word) => { await t.open(t.page, { calm }); await t.p.emulateMedia({ media: 'print' }); if (word) await t.p.evaluate(() => dispatchEvent(new Event('beforeprint'))); await t.pause(400); return all(); };
  for (const word of [true, false]) { const must = await sheet(true, word), is = await sheet(false, word), when = `in print${word ? '' : ' when the browser says nothing before'}`; await same(is, must, when); await go(STRUCK, 200); await t.expect(await t.p.evaluate(([q, i]) => { const s = document.querySelectorAll(q)[i].querySelector('s'), v = s.querySelector('svg'); return getComputedStyle(s).textDecorationLine.includes('line-through') || !!v && v.checkVisibility() && [...v.querySelectorAll('path')].every((p) => parseFloat(getComputedStyle(p).strokeDashoffset) < .02); }, [CARDS, STRUCK]), `"nine o'clock" is not crossed out ${when}`, { key: `STROKE ${when}` }); }
  // Less motion chosen while the page is open: all that still waits is there at once.
  await t.open(); await t.p.emulateMedia({ media: 'screen', reducedMotion: 'reduce' }); await t.pause(400); await same(await all(), paper[1280], 'after the reader asked for less motion on the open page'); await t.expect((await runs()).every((x) => !x), 'a card moves after the reader asked for less motion on the open page', { key: 'CALM later' });
  t.before = null; t.did();
}
test('site-moving-drawings', { pages: [...Object.keys(HEROES), FINCH], on: [COMPUTER, 'webkit 1280'], later: true, limit: 600000, weight: (page) => page === FINCH ? 150 : 15 }, async (t) => {
  if (t.page === FINCH) { await t.open(); return pins(t); }
  const box = HEROES[t.page];
  const frames = async (n, gap) => { const l = t.p.locator(box).first(), set = new Set(); await t.reach(l); for (let i = 0; i < n; i++) { set.add((await l.screenshot({ timeout: 8000 })).toString('base64')); await t.pause(gap); if (set.size > 2) break; } return set.size; };
  await t.open(); await t.pause(700);
  // Three of the drawings move by WebGL. A browser without it gets the still drawing, as the pages promise.
  const still = /getContext\(['"]webgl/.test(t.site.text(t.page)) && !await t.p.evaluate(() => !!document.createElement('canvas').getContext('webgl'));
  if (still) t.note(`${t.engine} here has no WebGL: the drawing stays still, as it should then`);
  await t.expect(async () => await frames(still ? 6 : 26, 260) > 1 === !still, still ? 'without WebGL the drawing at the top does not stay as it is' : 'the drawing at the top does not move');
  await t.open(t.page, { calm: true }); await t.pause(900);
  await t.expect(async () => await frames(6, 300) === 1, 'the drawing at the top moves although the reader asked for less motion');
  t.did();
});

// ---- About
test('site-globe', { pages: ['about/about.html'] }, async (t) => {
  // Every place that the dot is put at is written down, from the first drawing on.
  t.before = () => { window.siteTestDot = []; new MutationObserver((l) => { for (const m of l) if (m.target.id === 'g-here' && m.attributeName === 'transform') window.siteTestDot.push([performance.now(), m.target.getAttribute('transform'), m.target.style.opacity || 1]); }).observe(document, { subtree: true, attributes: true, attributeFilter: ['transform'] }); };
  await t.open(); t.before = null;
  await t.reach('#globe');
  if (!await t.expect(async () => await t.until(() => !document.getElementById('g-canvas').hidden, null, 8000), 'the globe never starts: the still picture stays')) return;
  const look = () => t.p.evaluate(() => { const c = document.getElementById('g-canvas'), d = c.getContext('2d').getImageData(0, 0, c.width, c.height).data; let s = 0, grey = 0; for (let i = 0; i < d.length; i += 4) if (d[i + 3] > 200) { if (d[i] < 235) grey++; s = (s * 31 + d[i]) >>> 0; } return { s, grey: grey / (d.length / 4), at: document.getElementById('g-here').getAttribute('transform') }; });
  const a = await look(); await t.pause(900); const b = await look();
  await t.expect(a.grey > .05, 'the globe shows no land');
  await t.expect(a.s !== b.s && a.at !== b.at, 'the globe does not turn');
  // The dot is Brooklyn. It starts on the side that faces the reader, keeps to its own circle round the leaning axis, and goes
  // from west to east, left to right, at one turn in 34 seconds or slower on a slow machine. Worked out here from the numbers in truth.json.
  const G = FIXED.globe, D = Math.PI / 180, K = [Math.sin(G.tilt * D), Math.cos(G.tilt * D)], S = Math.sin(G.north * D), C = Math.cos(G.north * D);
  await t.pause(1500);
  const path = await t.p.evaluate(() => window.siteTestDot.map(([ms, tr, o]) => { const m = /translate\(([\d.-]+) ([\d.-]+)\)/.exec(tr); return m && [ms, (m[1] / 1000 - .49808) / .45998, (.50192 - m[2] / 1000) / .45998, +o]; }).filter(Boolean));
  if (await t.expect(path.length > 10, 'the dot on the globe does not move')) {
    const off = Math.max(...path.map(([, x, y]) => Math.abs(x * K[0] + y * K[1] - S)));
    await t.expect(off < .02, `the dot leaves Brooklyn's circle on the globe by ${off.toFixed(2)} of its radius`);
    // The angle round the axis: 0 where the place faces the reader. East is [K1, -K0] on the screen.
    const angle = ([, x, y]) => Math.asin(Math.max(-1, Math.min(1, (x * K[1] - y * K[0]) / C))) / D;
    await t.expect(Math.abs(angle(path[0]) - (74 - G.west)) < 4 && path[0][3] > .9, `the globe starts with the dot ${Math.round(angle(path[0]))} degrees from the side that faces the reader`);
    const last = path.at(-1), turned = angle(last) - angle(path[0]), secs = (last[0] - path[0][0]) / 1000, rate = turned / secs;
    await t.expect(turned > 3 && rate < 360 / G['seconds for a turn'] * 1.25, `the globe turned ${turned.toFixed(1)} degrees in ${secs.toFixed(1)} seconds, from west to east is up to ${(360 / G['seconds for a turn'] * secs).toFixed(1)}`);
  }
  await t.open(t.page, { calm: true }); await t.pause(600);
  await t.expect(async () => await t.p.evaluate(() => document.getElementById('g-canvas').hidden && document.getElementById('g-still').checkVisibility()), 'a reader who asked for less motion does not get the still globe');
  t.did();
});
// ---- the message form. The Worker's address is read from the page, each request to it is answered here, and none leaves.
const GOOD = { email: 'reader@example.com', message: 'A test message. The globe is lovely.' };
async function form(t, answer) {
  await t.open();
  const action = await t.p.locator('#msg').evaluate((e) => e.action), sent = [];
  const mark = crypto.createHash('sha256').update(action).digest('hex');
  await t.expect(mark === FIXED['form address, sha256'], 'the form sends to another address than the reviewed one, so every message goes astray');
  if (!/^https:\/\//.test(action)) throw new Error('the form no longer names where it sends the message');
  t.loaded = Date.now();
  await t.p.route((u) => u.href.startsWith(new URL(action).origin), async (route) => {
    const q = route.request(), open = { 'access-control-allow-origin': '*', 'access-control-allow-headers': 'content-type', 'access-control-allow-methods': 'POST' };
    if (q.method() === 'OPTIONS') return route.fulfill({ status: 204, headers: open });
    sent.push({ method: q.method(), url: q.url(), action, type: q.headers()['content-type'], body: q.postDataJSON(), after: (Date.now() - t.loaded) / 1000 });
    if (!answer) return route.abort('connectionrefused');
    if (answer.wait) await t.pause(answer.wait);
    return route.fulfill({ status: answer.status, headers: open, contentType: 'application/json', body: JSON.stringify(answer.body) });
  });
  return sent;
}
async function fill(t, { email = GOOD.email, phone, country, message = GOOD.message } = {}) {
  if (email) await t.type('#f-email', email);
  if (country) await t.p.locator('#f-country').selectOption({ label: country });
  if (phone) await t.type('#f-phone', phone);
  if (message) await t.type('#f-message', message);
}
// What leaves the page, field by field: nothing more, nothing less, and nothing changed. The Worker drops a message without a
// word when `elapsed`, the seconds since the page opened, is no number or too small, or when the hidden field holds something;
// the reader sees a thank-you all the same. So both are looked at here.
async function right(t, q, want) {
  if (!await t.expect(q, 'no message left the page')) return;
  const b = q.body || {}, bad = [];
  if (q.method !== 'POST' || q.url !== q.action || !/^application\/json/.test(q.type || '')) bad.push(`it goes as ${q.method}, ${q.type}`);
  // The number as typed may carry the brackets that the field itself sets: its digits are the reader's.
  if (want.phone_national !== undefined && String(b.phone_national).replace(/\D/g, '') === want.phone_national.replace(/\D/g, '')) want = { ...want, phone_national: b.phone_national };
  for (const [k, v] of Object.entries(want)) if (b[k] !== v) bad.push(`${k} is ${JSON.stringify(b[k])}, and the reader gave ${JSON.stringify(v)}`);
  if (typeof b.elapsed !== 'number' || !Number.isFinite(b.elapsed) || Math.abs(b.elapsed - q.after) > 4) bad.push(`elapsed is ${JSON.stringify(b.elapsed)}, and the page was open for ${Math.round(q.after)} seconds: the message would be dropped without a word`);
  if (b.website !== '') bad.push(`the hidden field holds ${JSON.stringify(b.website)}: the message would be dropped without a word`);
  const more = Object.keys(b).filter((k) => ![...Object.keys(want), 'elapsed', 'website'].includes(k)); if (more.length) bad.push(`it also carries ${more.join(', ')}`);
  await t.expect(!bad.length, `what the page sends is not what the reader wrote: ${bad.join('; ')}`, { key: `SENT ${bad.map((x) => x.split(' is ')[0]).join(' ')}` });
}
// Sent with a telephone and the box as it stands, not ticked; sent from India with the box ticked, so it may be shown; refused in four ways; and the line dead. The mistakes that the page
// points out before anything leaves are walked, with the rule that nothing leaves then.
test('site-form', { pages: ['about/about.html'], on: [COMPUTER, PHONE], weight: () => 40 }, async (t) => {
  let sent = await form(t, { status: 200, body: { ok: true }, wait: 700 });
  await fill(t, { phone: '2025550143' });
  // The owner, 27 December 2026: a message may be shown only when its writer ticks the box.
  const ticked = () => t.p.locator('#f-public').isChecked();
  await t.expect(!await ticked(), 'the box for "may be published" is ticked at first');
  await t.p.locator('#f-send').click({ noWaitAfter: true });
  await t.expect(async () => await t.until(() => { const b = document.getElementById('f-send'); return b.disabled && b.textContent === 'Sending'; }, null, 1500), 'while the message is on its way the button does not say so');
  await t.expect(async () => await t.sees('#done', 5000) && /Thank you/.test(await t.words('#done')) && !await t.p.locator('#msg').isVisible(), 'a good message was sent and no thank-you takes the place of the form');
  await t.expect(sent.length === 1, `one message was written and ${sent.length} were sent`);
  await right(t, sent[0], { email: GOOD.email, message: GOOD.message, phone: '+12025550143', country_code: '1', phone_national: '2025550143', public: false });
  const message = 'Second message.\nIt has two lines, "quotes", an ampersand & and a letter: \u00e9.' + ' And it is a long one.'.repeat(60);
  sent = await form(t, { status: 200, body: { ok: true } });
  await fill(t, { email: 'someone.else+tag@example.org', message: '' });
  await t.p.locator('#f-message').fill(message);
  await t.p.locator('#f-country').selectOption({ label: await t.p.locator('#f-country option[data-cc=IN]').innerText() });
  await t.type('#f-phone', '98765 43210');
  await t.expect(!await ticked(), 'the box for "may be published" is ticked at first');
  // The words beside the tick are pressed: they belong to it, and the box itself may be a drawn one.
  const box = await t.p.evaluate(() => { const i = document.getElementById('f-public'), l = i.closest('label') || document.querySelector('label[for=f-public]'); (l || i).setAttribute('data-site-tick', ''); return !!l; });
  await t.expect(box, 'no words belong to the tick');
  await t.press(t.p.locator('[data-site-tick]'));
  await t.expect(async () => await ticked(), 'the words beside the box were pressed and it is not ticked');
  const wait = Math.max(0, 5200 - (Date.now() - t.loaded)); await t.pause(wait);
  await t.press('#f-send');
  await t.expect(() => t.sees('#done', 5000), 'a good message was sent and no thank-you shows');
  await right(t, sent[0], { email: 'someone.else+tag@example.org', message, phone: '+919876543210', country_code: '91', phone_national: '98765 43210', public: true });
  t.excuse(/status of (?:4|5)\d\d|Cross-Origin Request Blocked/);
  const says = [{ status: 429, body: { ok: false, error: 'Too many messages from here. Please try again in an hour.' }, at: '#e-form' }, { status: 400, body: { ok: false, field: 'email', error: 'That address cannot get mail.' }, at: '#e-email' },
    { status: 400, body: { ok: false, field: 'phone', error: 'That number is not right for this country.' }, at: '#e-phone' }, { status: 502, body: { ok: false }, at: '#e-form', words: 'The message could not be sent. Please try again.' }];
  for (const a of says) {
    await form(t, a);
    await fill(t);
    await t.press('#f-send', { calm: 500 });
    await t.expect(async () => await t.sees(a.at, 3000) && await t.words(a.at) === (a.words || a.body.error), `the message was refused (${a.status}) and the page does not say why in the right place`);
    await t.expect(async () => await t.p.locator('#f-send').isEnabled() && await t.words('#f-send') === 'Send' && await t.p.locator('#f-message').inputValue() === GOOD.message, 'after a refusal the reader cannot try again with the same words');
  }
  sent = await form(t, null);
  await fill(t);
  await t.press('#f-send', { calm: 600 });
  await t.expect(async () => await t.sees('#e-form', 4000) && /check your connection and try again/.test(await t.words('#e-form')), 'the connection is gone and the page does not say so');
  await t.expect(async () => !await t.p.locator('#done').isVisible(), 'the page says thank you for a message that never left');
  await t.expect(async () => sent.length === 1 && await t.p.locator('#f-send').isEnabled(), 'after a lost connection the reader cannot press Send again');
  t.did();
});

// ---- the stats page
test('site-stats-figures', { pages: ['stats/stats.html'] }, async (t) => {
  await t.open();
  await t.until(() => document.getElementById('t-views-all').textContent !== '0');
  // Each number and each bar against the data file, never against the page.
  const data = JSON.parse(t.site.text('stats/data.json')), T = data.totals, num = (n) => Math.round(n).toLocaleString('en-US');
  const want = { 't-views-all': T.views_all, 't-visitors-all': T.visits_all ?? T.visitors_all, 't-views-30': T.views_30d, 't-visitors-30': T.visits_30d ?? T.visitors_30d };
  for (const [k, v] of Object.entries(want)) await t.expect(async () => await t.words('#' + k) === num(v), async () => `a count on the stats page (${k}) reads ${await t.words('#' + k)}, and the data has ${num(v)}`);
  await t.expect(await t.p.evaluate(() => ['t-views-all', 't-visitors-all', 't-views-30', 't-visitors-30'].map((i) => document.getElementById(i).closest('div').textContent.toLowerCase()).every((w, i) => [/page views, all time/, /visits, all time/, /page views, 30|page views, last 30/, /visits, 30|visits, last 30/][i].test(w))), 'the four counts do not stand beside their own words');
  const lead = data.countries.reduce((a, c) => c.visitors > a.visitors ? c : a), share = Math.round(lead.visitors / data.countries.reduce((n, c) => n + c.visitors, 0) * 100);
  await t.expect((await t.words('#p-countries')).startsWith(`${lead.name} leads the last 30 days with ${share} per cent`), `the sentence about countries reads "${(await t.words('#p-countries')).slice(0, 80)}", and ${lead.name} has ${share} per cent`);
  // The line of the visits in the chart, day by day, on the scale of the page views.
  const lines = await t.p.evaluate(() => [...document.querySelectorAll('#c-time svg path')].map((p) => (p.getAttribute('d').match(/,-?[\d.]+/g) || []).map((x) => +x.slice(1)))), foot = lines[0]?.[0], day = data.daily.findIndex((d) => d.views === Math.max(...data.daily.map((x) => x.views))), scale = (foot - lines[1]?.[day]) / data.daily[day].views, off = data.daily.findIndex((d, i) => !(Math.abs(foot - lines[2]?.[i] - d.visits * scale) < 1));
  await t.expect(off < 0, async () => `the line of the visits is not drawn from the visits: ${data.daily[off].day} had ${data.daily[off].visits}`);
  const rows = { 'c-referrers': data.sources.rows.map((r) => [r.name, r.visits]).filter((r) => !/^(unknown|pundirp\.github\.io|artificial-minds\.org)/i.test(r[0])).sort((a, b) => b[1] - a[1]).slice(0, 10), 'c-projects': data.projects.map((p) => [p.name || p.id, p.views_30d, p.views_all]).sort((a, b) => b[1] - a[1] || b[2] - a[2]), 'c-countries': data.countries.map((c) => [c.name, c.visitors]).sort((a, b) => b[1] - a[1]).slice(0, 12), ...Object.fromEntries(['browsers', 'systems', 'sizes'].map((k) => ['c-' + k, data[k].map((c) => [c.name, c.visitors]).sort((a, b) => b[1] - a[1]).slice(0, 6)])) };
  for (const [c, list] of Object.entries(rows)) {
    const is = await t.p.evaluate((c) => { const s = document.querySelector(`#${c} svg`); return s && { words: [...s.querySelectorAll('text')].map((x) => x.textContent), bars: [...s.querySelectorAll('rect')].map((r) => +r.getAttribute('width')) }; }, c);
    if (!await t.expect(is, `the chart ${c} is empty`)) continue;
    const top = Math.max(1, ...list.flatMap((r) => r.slice(1))), per = list[0].length - 1, big = Math.max(...is.bars), said = [];
    list.forEach((r, i) => { const [name, count] = [is.words[i * 2], is.words[i * 2 + 1]]; if (!t.starts(r[0], (name || '').replace(/\u2026$/, '')) || count !== num(r[1])) said.push(`row ${i + 1} reads ${name} ${count}, and the data has ${r[0]} ${num(r[1])}`); for (let k = 0; k < per; k++) if (Math.abs(is.bars[i * per + k] / big - r[k + 1] / Math.max(...list.flatMap((q) => q.slice(1)))) > .02 + 1.2 / big) said.push(`the bar of ${r[0]} is drawn to ${Math.round(is.bars[i * per + k] / big * 100)} percent, ${Math.round(r[k + 1] / top * 100)} is meant`); });
    await t.expect(!said.length && is.words.length === list.length * 2, `the chart ${c} is not the one of the data: ${said.slice(0, 3).join('; ') || `${is.words.length / 2} rows, ${list.length} are meant`}`);
  }
  for (const c of ['c-time', 'c-projects', 'c-countries', 'c-browsers', 'c-systems', 'c-sizes', 'c-referrers']) await t.expect(async () => await t.p.evaluate((i) => { const e = document.getElementById(i); return e.getBoundingClientRect().height > 30 && !!e.querySelector('svg rect,svg path,svg line,div'); }, c), `the chart ${c} is empty`);
  await t.expect(async () => /^updated \w/i.test(await t.words('#updated')) && !/no data/i.test(await t.words('#updated')), 'the page does not say when its numbers were made');
  // The numbers grow without a publish. With 20,000 and 200,000 page views every number still stands whole in its place.
  const body = (many) => JSON.stringify(JSON.parse(t.site.text('stats/data.json'), (key, v) => typeof v === 'number' && /^(views|visits|visitors|no_source)/.test(key) ? Math.round(v * many / T.views_all) : v)); let many = 20000;
  t.early = () => t.context.route('**/stats/data.json*', (r) => r.fulfill({ status: 200, contentType: 'application/json', body: body(many) }));
  for (many of [20000, 200000]) for (const [width, height] of [[1280, 800], [375, 667], [320, 568]]) {
    await t.open(); await t.p.setViewportSize({ width, height }); await t.again(); await t.expect(async () => await t.words('#t-views-all') === num(many), `with ${num(many)} page views in the data the page does not show them`); await t.rest();
    const cut = await t.p.evaluate(() => { const l = [...document.querySelectorAll('main svg text, .wrap svg text, svg text')].filter((e) => e.checkVisibility() && e.textContent.trim()), bad = []; for (const e of new Set(l)) { const r = e.getBoundingClientRect(), b = e.ownerSVGElement.getBoundingClientRect(), by = Math.max(b.left - r.left, r.right - b.right, b.top - r.top, r.bottom - b.bottom, r.right - innerWidth, -r.left); if (by > 1.5) bad.push(`"${e.textContent.trim().slice(0, 30)}" by ${Math.round(by * 10) / 10}`); } return { n: l.length, bad, slides: document.documentElement.scrollWidth > innerWidth + 1 }; });
    await t.expect(cut.n > 20 && !cut.bad.length && !cut.slides, `with ${num(many)} page views, in a window ${width} wide, ${cut.bad.length ? `words of the charts are cut: ${cut.bad.slice(0, 3).join(', ')}` : cut.slides ? 'the page slides sideways' : 'the charts have no words'}`, { key: `GROWN ${many} ${width}` });
  }
  t.did();
});
