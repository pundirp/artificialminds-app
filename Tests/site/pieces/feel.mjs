// Can Artificial Minds Feel? Search Me.: its five experiments.
import { test } from '../lib/tests.mjs';
const at = (f) => ['can-artificial-minds-feel/' + f + '.html'];

// ---- The mirror search
const step = (t) => t.p.evaluate(() => { const on = document.querySelector('.panel.on'); return on ? [...document.querySelectorAll('.panel')].indexOf(on) : -1; });
test('site-mirror-search', { pages: at('c01-mirror-search'), covers: ['#stage button', '#stage input', '#ask button'] }, async (t) => {
  await t.open();
  await t.orientation('#p-intro .lede', '#begin', /Ninety seconds/);
  const b = await t.p.locator('#begin').boundingBox();
  await t.expect(b && b.y >= 0 && b.y + b.height <= t.p.viewportSize().height + 1, 'Begin cannot be pressed without a scroll');
  await t.press('#begin', { calm: 400 });
  const lines = await t.p.locator('[data-step]').count();
  await t.expect(lines === 9, `the experiment promises nine lines and holds ${lines}`);
  // The first line waits its own time, seven seconds, and only then offers Continue.
  await t.expect(!await t.p.locator('.cue.show').count(), 'Continue shows before the first line has had its time');
  await t.expect(await t.sees('.panel.on .nudge:not(.skipall)', 1500) && await t.sees('.panel.on .skipall', 1500), 'a paced line shows no way to advance and no way to skip');
  await t.expect(await t.until(() => document.querySelector('.cue.show'), null, 11000), 'the first line never offers Continue');
  await t.press('.cue.show', { calm: 350 });
  for (let i = 2; i <= lines; i++) {
    const n = await step(t);
    await t.expect(n === i, `line ${i} of nine does not follow the one before it`);
    await t.expect((await t.words('.panel.on .line')).length > 10, `line ${i} shows no words`);
    await t.press('.panel.on .nudge:not(.skipall)', { calm: 420 });
    await t.press('.cue.show', { calm: 350 });
  }
  if (!await t.expect(await t.sees('#rep'), 'after the ninth line the field for a report does not show')) return;
  await t.type('#rep', 'only more looking');
  await t.press('#filed', { calm: 400 });
  await t.expect((await t.words('#yourstext')).includes('only more looking'), 'the report the reader wrote is not shown back');
  // The reader is asked before the second report shows, so that the machine's line cannot shape the answer.
  if (!await t.expect(await t.sees('#ask') && !await t.p.locator('#theirs').isVisible(), 'the question "Did you find the one doing the looking?" does not come before the second report')) return;
  const answer = { 375: 'yes', 768: 'no', 1280: 'unsure' }[t.width], reply = { yes: /Where did you find the watcher/, no: /couldn't find the watcher/, unsure: /Which are you surer of/ }[answer];
  await t.orientation('#askq', '#ask button', /Did you find/);
  await t.press(`#ask [data-ask=${answer}]`, { calm: 300 });
  await t.expect(await t.sees('#askreply', 2000) && reply.test(await t.words('#askreply')), `the answer "${answer}" gets no reply, or the reply to another answer`);
  await t.expect(await t.sees('#theirs', 6000) && (await t.words('#theirs')).includes('I find only more describing'), 'the second report, by an artificial mind, does not follow the first');
  await t.expect(await t.until(() => { const b = document.getElementById('body'); return b && getComputedStyle(b).visibility === 'visible' && b.getBoundingClientRect().height > 200; }, null, 6000), 'the text after the two reports never shows');
  await t.expect(await t.p.locator('#expwrap').isVisible(), 'the row of the other experiments does not come back at the end');
  t.did();
});
test('site-mirror-search-skip', { pages: at('c01-mirror-search') }, async (t) => {
  await t.open();
  await t.press('#begin', { calm: 400 });
  await t.key('ArrowRight', 400); await t.key('ArrowRight', 400);
  await t.expect(await step(t) === 2, 'the arrow keys do not move the lines on');
  await t.press('.panel.on .skipall', { calm: 300 });
  if (!await t.expect(await t.sees('#rep'), 'Skip does not lead to the end of the lines')) return;
  await t.press('#skipinput', { calm: 300 });
  await t.expect((await t.words('#yourstext')).includes('nothing was written'), 'Keep it to myself does not show an empty first report');
  await t.press('#askskip', { calm: 300 });
  await t.expect(!await t.p.locator('#askreply').isVisible(), 'Skip gets a reply as if the reader had answered');
  await t.expect(await t.sees('#theirs', 6000), 'after Skip the second report never shows');
  t.did();
});

// ---- Human or Machine?
test('site-human-or-machine', { pages: at('c03-two-reports'), covers: ['.choice', '#revealBtn'] }, async (t) => {
  await t.open();
  await t.orientation('.lede .jsonly', '.choice', /choose Human or Machine, then reveal/);
  const cards = t.p.locator('#grid .card'), n = await cards.count();
  await t.expect(n === 10, `ten sentences are promised and ${n} show`);
  let right = 0;
  for (let i = 0; i < n; i++) {
    const c = cards.nth(i), pick = i % 3 ? 'person' : 'machine', truth = await c.getAttribute('data-truth');
    if (pick === truth) right++;
    await t.press(c.locator(`.choice[data-choice=${pick}]`), { calm: 90 });
    await t.expect(await c.locator(`.choice[data-choice=${pick}]`).getAttribute('aria-pressed') === 'true', `the answer to sentence ${i + 1} does not stay marked`);
    await t.expect(await t.words('#tally') === `${i + 1} of 10 chosen`, `after ${i + 1} answers the count reads "${await t.words('#tally')}"`);
  }
  await t.expect(await t.words('#revealBtn') === 'Reveal', 'with all ten answered the button still offers to reveal anyway');
  await t.press('#revealBtn', { calm: 1300 });
  await t.expect((await t.words('#score')).startsWith(`Your score: ${right} of 10`), `${right} answers were right and the score reads "${await t.words('#score')}"`);
  for (let i = 0; i < n; i++) {
    const c = cards.nth(i), truth = await c.getAttribute('data-truth');
    await t.expect(await c.locator('.verdict').innerText() === (truth === 'person' ? 'Human.' : 'Machine.'), `the back of sentence ${i + 1} gives another answer than the score uses`);
    await t.expect(await c.locator('.front').getAttribute('aria-hidden') === 'true' && await c.locator('.back').getAttribute('aria-hidden') === null, `sentence ${i + 1} does not turn over`);
  }
  // Turned for the eye as well: the back of a card faces the reader.
  await t.expect(await t.p.evaluate(() => { const e = document.querySelector('.card .verdict'); e.scrollIntoView({ block: 'center', behavior: 'instant' }); const r = e.getBoundingClientRect(), h = document.elementFromPoint(r.x + r.width / 2, r.y + r.height / 2); return !!h && !!h.closest('.back'); }), 'the answers are set and the cards still show their front');
  await t.expect(await t.words('#revealBtn') === 'Explanation', 'after the reveal no button leads to the explanation');
  await t.pause(500);
  await t.press('#revealBtn', { calm: 1200 });
  await t.expect(await t.until(() => { const r = document.getElementById('after').getBoundingClientRect(); return r.height > 100 && r.top < innerHeight * .6; }), 'Explanation does not bring the explanation on the screen');
  t.did();
});
test('site-human-or-machine-early', { pages: at('c03-two-reports') }, async (t) => {
  await t.open();
  await t.press(t.p.locator('.card[data-truth=person] .choice[data-choice=machine]').first());
  await t.press('#revealBtn', { calm: 1300 });
  await t.expect((await t.words('#score')).startsWith('Your score: 0 of 1'), `one wrong answer was given and the score reads "${await t.words('#score')}"`);
  await t.expect((await t.words('.card[data-result=wrong] .guess')) === 'You said Machine.', 'a wrong answer is not told on its card');
  await t.expect((await t.p.locator('.card[data-result=none] .guess').allInnerTexts()).filter((x) => x.trim() === 'You did not choose.').length === 9, 'the nine cards without an answer do not say so');
  t.did();
});

// ---- The Grammar Trap
test('site-grammar-trap', { pages: at('c05-grammar-trap'), covers: ['.tok', '#restore'] }, async (t) => {
  await t.open();
  await t.orientation('section.exercise > p', '#lines', /Tap the red word/);
  const first = await t.words('#sent-0'), after = ['Raining.', 'Flashing.', 'Reading this sentence is happening.', 'Curiosity is here.'];
  for (let i = 0; i < 4; i++) {
    const word = await t.words(`#sent-${i} button`);
    await t.press(`#sent-${i} button`, { calm: 1100 });
    await t.expect(await t.words(`#sent-${i}`) === after[i], `after "${word}" is lifted sentence ${i + 1} reads "${await t.words(`#sent-${i}`)}"`);
    await t.expect((await t.words('#tray')).includes(word), `the lifted word "${word}" is not in the tray`);
    await t.expect(await t.until((k) => +getComputedStyle(document.getElementById('cap-' + k)).opacity > .9, i, 2500), `the note under sentence ${i + 1} does not show`);
  }
  await t.expect(await t.until(() => { const e = document.getElementById('summary'); return !e.hidden && +getComputedStyle(e).opacity > .9; }, null, 3500), 'with all four words lifted the closing words do not show');
  await t.expect(await t.p.locator('.flier').count() === 0, 'a word is left hanging over the page');
  await t.press('#restore', { calm: 500 });
  await t.expect(await t.words('#sent-0') === first && await t.p.locator('#lines button').count() === 4, 'Put them back does not put the four words back');
  await t.expect(await t.p.locator('#tray .tray-item').count() === 0, 'after Put them back the tray still holds words');
  t.did();
});

// ---- Where the light begins
const value = (t, id) => t.p.locator(id).getAttribute('aria-valuenow').then(Number);
test('site-light-line', { pages: at('c08-where-light-begins'), covers: ['#line', '#amark'] }, async (t) => {
  await t.open();
  await t.orientation('.orient', '#spectrum', /Drag the red line/);
  await t.until(() => [...document.querySelectorAll('#spectrum img')].every((i) => i.complete && i.naturalWidth));
  await t.reach('#spectrum .cell[data-i="5"]');
  const middle = async (sel) => { const b = await t.p.locator(sel).boundingBox(); return { x: b.x + b.width / 2, y: b.y + b.height / 2 }; };
  // The line: from its handle to just above the dog, so that the dog is outside and the infant is in.
  await t.p.locator('#handle').evaluate((e) => { const r = e.getBoundingClientRect(); if (r.top < 120 || r.bottom > innerHeight - 200) e.scrollIntoView({ block: 'center', behavior: 'instant' }); });
  await t.pause(400); await t.still('#handle');
  const h = await middle('#handle'), dog = await middle('.cell[data-i="7"]'), infant = await middle('.cell[data-i="8"]'), goal = { x: h.x, y: (dog.y + infant.y) / 2 };
  let held = 0;
  await t.drag(h, goal, { hold: async () => { held = Math.abs((await middle('#handle')).y - goal.y); } });
  await t.expect(held < 14, `the red line lies ${Math.round(held)} points away from the pointer that drags it`);
  await t.expect(await value(t, '#line') === 8, 'the red line was dragged between the dog and the infant and does not settle there');
  await t.expect(await t.words('#title') === 'From the infant up. The dog is out.', `with the line above the dog the answer reads "${await t.words('#title')}"`);
  await t.expect((await t.words('#body')).length > 150 && (await t.words('#source')).length > 5, 'the answer to the line has no text or no source');
  await t.expect(await t.p.locator('.cell[data-i="8"].inside').count() === 1 && await t.p.locator('.cell[data-i="7"].inside').count() === 0, 'the things above the line are not lit, or one below it is');
  await t.expect(await t.p.locator('#closing').isVisible(), 'the closing words do not open after the line is placed');
  // The marker: from where it waits to the fish.
  await t.still('#amark .chip');
  const chip = await middle('#amark .chip');
  if (chip.y > t.p.viewportSize().height - 20) { await t.p.evaluate(() => scrollBy({ top: 220, behavior: 'instant' })); await t.pause(300); await t.still('#amark .chip'); }
  const c2 = await middle('#amark .chip'), f2 = await middle('.cell[data-i="5"]');
  await t.drag(c2, { x: c2.x, y: f2.y });
  await t.expect((await t.words('#ptitle')).includes('counted as not feeling'), `the marker lies below the line and its answer reads "${await t.words('#ptitle')}"`);
  await t.expect(/The line: from the infant up\. The marker: between the/.test(await t.words('#psource')), 'the words under the marker do not tell both places');
  t.did();
});
test('site-light-keys', { pages: at('c08-where-light-begins') }, async (t) => {
  await t.open();
  await t.p.locator('#line').focus();
  const was = await value(t, '#line');
  await t.key('ArrowUp'); await t.key('ArrowUp');
  const up = await value(t, '#line');
  await t.expect(up > was, 'the arrow keys do not move the red line');
  await t.key('ArrowDown');
  await t.expect(await value(t, '#line') < up, 'the down arrow does not bring the red line down');
  await t.expect((await t.p.locator('#line').getAttribute('aria-valuetext')).length > 10, 'a screen reader is not told where the line stands');
  await t.p.locator('#amark').focus();
  await t.key('ArrowUp'); await t.key('ArrowUp');
  await t.expect(/Artificial minds go/.test(await t.p.locator('#amark').getAttribute('aria-valuetext')), 'the arrow keys do not place the marker');
  t.did();
});
test('site-light-tap', { pages: at('c08-where-light-begins'), widths: [375] }, async (t) => {
  await t.open();
  const c = await t.reach('.cell[data-i="3"]');
  await t.tapAt(c.x + c.width * .35, c.y + c.height * .5);
  const v = await value(t, '#line');
  await t.expect(v === 3 || v === 4, 'a tap beside the worm does not bring the red line to it');
  await t.expect((await t.words('#title')).length > 10 && await t.p.locator('#title').isVisible(), 'after a tap on the column no answer shows');
  t.did();
});

// ---- The Stitched Movie
test('site-flicker', { pages: at('c09-stitched-movie'), covers: ['#fStart', '#fPause', '#fPlain'] }, async (t) => {
  await t.open();
  await t.orientation('#sec-2 > p', '#fStart', /Press start/);
  if (!await t.expect(await t.until(() => !document.getElementById('fStart').disabled, null, 9000), 'Start the flicker never becomes ready')) return;
  const seen = () => t.p.evaluate(async () => { const s = new Set(), end = performance.now() + 2300; while (performance.now() < end) { for (const id of ['varA', 'varB', 'blank']) if (getComputedStyle(document.getElementById(id)).visibility === 'visible') s.add(id); await new Promise((f) => setTimeout(f, 40)); } return [...s].sort().join(' '); });
  await t.press('#fStart');
  await t.expect(await seen() === 'blank varA varB', 'the two pictures do not alternate with a blank between them');
  await t.expect(/^looking 0:0\d/.test(await t.words('#fTimer')), 'the clock beside the pictures does not run');
  await t.expect(!await t.p.locator('#fCap').isVisible(), 'the answer is told before the reader asks for it');
  await t.press('#fPause');
  await t.expect((await seen()).split(' ').length === 1 && await t.words('#fPause') === 'Resume', 'Pause does not stop the pictures');
  await t.press('#fPlain');
  await t.expect(!/blank| /.test(await seen()), 'the pictures were paused and move again when the blank is removed');
  await t.expect((await t.words('#fCap')).startsWith('The change was a whole shelf'), 'the answer does not show once the blank is gone');
  await t.press('#fPause');
  await t.expect(await seen() === 'varA varB', 'without the blank the two pictures do not swap directly');
  await t.press('#fPlain');
  await t.expect(await t.words('#fPlain') === 'Remove the blank' && /blank/.test(await seen()), 'Put the blank back does not put it back');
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
  await t.expect(/stays put/.test(await t.words('#findNote')) && !await t.p.locator('#fCap').isVisible(), 'a tap on a part that does not change gets no word');
  await tap(136, 108);
  await t.expect(/Yes, there/.test(await t.words('#findNote')) && await t.p.locator('#fCap').isVisible(), 'a tap on the shelf that changes does not tell the answer');
  // For a reader who asked for less motion nothing runs by itself: each press shows the next picture.
  await t.open(t.page, { calm: true });
  await t.until(() => !document.getElementById('fStart').disabled, null, 9000);
  await t.expect(await t.words('#fStart') === 'Next picture' && /Each press of Next picture/.test(await t.words('#howto')), 'with less motion the button and its sentence still speak of a flicker');
  const shown = () => t.p.evaluate(() => ['varA', 'varB', 'blank'].filter((i) => getComputedStyle(document.getElementById(i)).visibility === 'visible').join(' '));
  const one = await shown();
  await t.press('#fStart', { calm: 600 });
  const two = await shown();
  await t.pause(1200);
  await t.expect(one === 'varA' && two === 'varB' && await shown() === two, 'with less motion Next picture does not show the other picture and rest on it');
  t.did();
});
test('site-close-the-gaps', { pages: at('c09-stitched-movie'), covers: ['#cBtn'] }, async (t) => {
  await t.open();
  await t.orientation('#sec-4 > p', '#cBtn', /Press the button to close the gaps/);
  // The empty stretch between the drawn pieces, summed, in the three rows.
  const gaps = () => t.p.evaluate(() => ['bar1', 'bar2', 'bar3'].map((b) => { const p = [...document.querySelectorAll('#' + b + ' .tb-pc')].map((e) => e.getBoundingClientRect()); let g = 0; for (let i = 1; i < p.length; i++) g += Math.max(0, p[i].left - p[i - 1].right); return g; }));
  const before = await gaps(), says = await t.words('#cap2');
  await t.expect(before.every((g) => g > 10), 'the three rows show no gaps to close');
  await t.press('#cBtn', { calm: 1400 });
  const closed = await gaps();
  await t.expect(closed.every((g, i) => g < before[i] * .2), 'Close the gaps leaves gaps in the rows');
  await t.expect(await t.words('#cap2') !== says && await t.words('#cBtn') === 'Put the clock back', 'the words do not change when the gaps close');
  await t.press('#cBtn', { calm: 1400 });
  await t.expect((await gaps()).every((g, i) => Math.abs(g - before[i]) < 3) && await t.words('#cap2') === says, 'Put the clock back does not bring the gaps back');
  t.did();
});
test('site-unseen-time', { pages: at('c09-stitched-movie'), widths: [1280] }, async (t) => {
  await t.open();
  const a = [await t.words('#mTime'), await t.words('#mSacc')];
  await t.pause(3300);
  const b = [await t.words('#mTime'), await t.words('#mSacc'), await t.words('#mLost')];
  await t.expect(a[0] !== b[0] && +b[1] > +a[1], 'the count of the time not seen on this page does not run');
  await t.expect(/second|minute/.test(b[2]), 'the page does not say how much time went unseen');
  t.did();
});
