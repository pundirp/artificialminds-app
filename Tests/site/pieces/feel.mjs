// Can Artificial Minds Feel? Search Me.: its five experiments.
import { TRUTH } from '../files-more.mjs';
import { test } from '../lib/tests.mjs';
const at = (f) => ['can-artificial-minds-feel/' + f + '.html'];

// ---- The mirror search
const step = (t) => t.p.evaluate(() => { const on = document.querySelector('.panel.on'); return on ? [...document.querySelectorAll('.panel')].indexOf(on) : -1; });
// The dots under a line: those before it are done, its own is lit, the rest are empty.
const dots = (t, i) => t.p.evaluate((i) => { const d = [...document.querySelectorAll('.panel.on .dots span')].map((e) => e.className); return d.length === 9 && d.every((c, k) => c === (k < i - 1 ? 'done' : k === i - 1 ? 'now' : '')); }, i);
test('site-mirror-search', { pages: at('c01-mirror-search'), covers: ['#stage button', '#stage input', '#ask button'] }, async (t) => {
  await t.open();
  await t.orientation('#p-intro .lede', '#begin', /Ninety seconds/);
  const b = await t.p.locator('#begin').boundingBox();
  await t.expect(b && b.y >= 0 && b.y + b.height <= t.p.viewportSize().height + 1, 'Begin cannot be pressed without a scroll');
  await t.press('#begin', { calm: 400 });
  const lines = await t.p.locator('[data-step]').count();
  await t.expect(lines === 9, `the experiment promises nine lines and holds ${lines}`);
  // The first line waits its own time, seven seconds, and only then offers Continue.
  await t.expect(async () => !await t.p.locator('.cue.show').count(), 'Continue shows before the first line has had its time');
  await t.expect(async () => await t.sees('.panel.on .nudge:not(.skipall)', 1500) && await t.sees('.panel.on .skipall', 1500), 'a paced line shows no way to advance and no way to skip');
  await t.expect(async () => await t.until(() => document.querySelector('.cue.show'), null, 11000), 'the first line never offers Continue');
  await t.press('.cue.show', { calm: 350 });
  for (let i = 2; i <= lines; i++) {
    await t.expect(async () => await step(t) === i, `line ${i} of nine does not follow the one before it`);
    await t.expect(async () => t.same(await t.words('.panel.on .line'), t.facts.mirror[i].words), async () => `line ${i} reads "${(await t.words('.panel.on .line')).slice(0, 80)}"`);
    await t.expect(() => dots(t, i), async () => `at line ${i} of nine the row of dots does not show ${i - 1} done and the next one lit`);
    await t.press('.panel.on .nudge:not(.skipall)', { calm: 420 });
    await t.press('.cue.show', { calm: 350 });
  }
  if (!await t.expect(async () => await t.sees('#rep'), 'after the ninth line the field for a report does not show')) return;
  const mine = 'only more looking, and then a second look that found the looking itself';
  await t.type('#rep', mine);
  await t.press('#filed', { calm: 400 });
  await t.expect(async () => t.same(await t.words('#yourstext'), `"${mine}"`), async () => `the reader wrote "${mine}" and the page shows ${await t.words('#yourstext')}`);
  // The reader is asked before the second report shows, so that the machine's line cannot shape the answer.
  if (!await t.expect(async () => await t.sees('#ask') && !await t.p.locator('#theirs').isVisible(), 'the question "Did you find the one doing the looking?" does not come before the second report')) return;
  const answer = { 375: 'yes', 768: 'no', 1280: 'unsure' }[t.width], reply = { yes: /Where did you find the watcher/, no: /couldn't find the watcher/, unsure: /Which are you surer of/ }[answer];
  await t.orientation('#askq', '#ask button', /Did you find/);
  await t.press(`#ask [data-ask=${answer}]`, { calm: 300 });
  await t.expect(async () => await t.sees('#askreply', 2000) && reply.test(await t.words('#askreply')), `the answer "${answer}" gets no reply, or the reply to another answer`);
  await t.expect(async () => await t.sees('#theirs', 6000) && (await t.words('#theirs')).includes('I find only more describing'), 'the second report, by an artificial mind, does not follow the first');
  await t.expect(async () => await t.until(() => { const b = document.getElementById('body'); return b && getComputedStyle(b).visibility === 'visible' && b.getBoundingClientRect().height > 200; }, null, 6000), 'the text after the two reports never shows');
  await t.expect(async () => await t.p.locator('#expwrap').isVisible(), 'the row of the other experiments does not come back at the end');
  t.did();
});
// Each line offers Continue by itself after its own time, with no press on Advance. The clock of the page is wound on.
test('site-mirror-search-waits', { pages: at('c01-mirror-search'), widths: [1280] }, async (t) => {
  await t.open(t.page, { clock: true });
  await t.press('#begin', { calm: 200 });
  const n = Object.keys(t.facts.mirror).length, offered = () => t.p.locator('.panel.on .cue.show').count();
  for (let i = 1; i <= n; i++) {
    const wait = t.facts.mirror[i].wait;
    await t.expect(async () => await step(t) === i, `line ${i} does not follow by itself`);
    await t.p.clock.fastForward(Math.round(wait * .7)); await t.pause(60);
    await t.expect(!await offered(), `line ${i} offers Continue long before its ${wait / 1000} seconds are over`);
    await t.p.clock.fastForward(Math.round(wait * .4)); await t.pause(60);
    if (!await t.expect(async () => await offered() === 1, `line ${i} never offers Continue: a reader who does not press Advance waits for ever`)) return;
    await t.press('.cue.show', { calm: 100 });
    t.did();
  }
  await t.expect(async () => await t.p.locator('#rep').isVisible(), 'after the ninth line the field for a report does not show');
});
test('site-mirror-search-skip', { pages: at('c01-mirror-search') }, async (t) => {
  await t.open();
  await t.press('#begin', { calm: 400 });
  await t.key('ArrowRight', 400); await t.key('ArrowRight', 400);
  await t.expect(async () => await step(t) === 2, 'the arrow keys do not move the lines on');
  await t.press('.panel.on .skipall', { calm: 300 });
  if (!await t.expect(async () => await t.sees('#rep'), 'Skip does not lead to the end of the lines')) return;
  await t.press('#skipinput', { calm: 300 });
  await t.expect(async () => (await t.words('#yourstext')).includes('nothing was written'), 'Keep it to myself does not show an empty first report');
  await t.press('#askskip', { calm: 300 });
  await t.expect(async () => !await t.p.locator('#askreply').isVisible(), 'Skip gets a reply as if the reader had answered');
  await t.expect(async () => await t.sees('#theirs', 6000), 'after Skip the second report never shows');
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
    // The truth comes from truth.json, sentence by sentence, never from the card.
    const c = cards.nth(i), pick = i % 3 ? 'person' : 'machine', truth = t.facts.sentences[i + 1].writer;
    if (pick === truth) right++;
    await t.expect(t.starts(await t.words(c.locator('.said')), t.facts.sentences[i + 1].words), `sentence ${i + 1} is another one than in the list`);
    // First the other answer, then this one: a reader may change their mind.
    if (i % 2) { await t.press(c.locator(`.choice:not([data-choice=${pick}])`), { calm: 60 }); await t.expect(async () => await c.locator(`.choice:not([data-choice=${pick}])`).getAttribute('aria-pressed') === 'true', `the first answer to sentence ${i + 1} is not marked`); }
    await t.press(c.locator(`.choice[data-choice=${pick}]`), { calm: 90 });
    await t.expect(async () => await c.locator(`.choice[data-choice=${pick}]`).getAttribute('aria-pressed') === 'true', `the answer to sentence ${i + 1} does not stay marked`);
    await t.expect(async () => await c.locator('.choice[aria-pressed=true]').count() === 1, `sentence ${i + 1} shows two answers as chosen`);
    await t.expect(async () => await t.words('#tally') === `${i + 1} of 10 chosen`, async () => `after ${i + 1} answers the count reads "${await t.words('#tally')}"`);
  }
  await t.expect(async () => await t.words('#revealBtn') === 'Reveal', 'with all ten answered the button still offers to reveal anyway');
  await t.press('#revealBtn', { calm: 1300 });
  await t.expect(async () => (await t.words('#score')).startsWith(`Your score: ${right} of 10`), async () => `${right} answers were right and the score reads "${await t.words('#score')}"`);
  for (let i = 0; i < n; i++) {
    const c = cards.nth(i), s = t.facts.sentences[i + 1], truth = s.writer;
    await t.expect(t.starts(await c.locator('.backsaid').textContent(), s.words) && t.same(await c.locator('.src').textContent(), s.source), `the back of sentence ${i + 1} gives another sentence or another source`, { shot: false });
    await t.expect(async () => await c.locator('.verdict').innerText() === (truth === 'person' ? 'Human.' : 'Machine.'), `the back of sentence ${i + 1} gives another answer than the score uses`);
    await t.expect(async () => await c.locator('.front').getAttribute('aria-hidden') === 'true' && await c.locator('.back').getAttribute('aria-hidden') === null, `sentence ${i + 1} does not turn over`);
  }
  // Turned for the eye as well: the back of a card faces the reader.
  await t.expect(async () => await t.p.evaluate(() => { const e = document.querySelector('.card .verdict'); e.scrollIntoView({ block: 'center', behavior: 'instant' }); const r = e.getBoundingClientRect(), h = document.elementFromPoint(r.x + r.width / 2, r.y + r.height / 2); return !!h && !!h.closest('.back'); }), 'the answers are set and the cards still show their front');
  await t.expect(async () => await t.words('#revealBtn') === 'Explanation', 'after the reveal no button leads to the explanation');
  await t.pause(500);
  await t.press('#revealBtn', { calm: 1200 });
  await t.expect(async () => await t.until(() => { const r = document.getElementById('after').getBoundingClientRect(); return r.height > 100 && r.top < innerHeight * .6; }), 'Explanation does not bring the explanation on the screen');
  t.did();
});
test('site-human-or-machine-early', { pages: at('c03-two-reports') }, async (t) => {
  await t.open();
  await t.press(t.p.locator('.card[data-truth=person] .choice[data-choice=machine]').first());
  await t.press('#revealBtn', { calm: 1300 });
  await t.expect(async () => (await t.words('#score')).startsWith('Your score: 0 of 1'), async () => `one wrong answer was given and the score reads "${await t.words('#score')}"`);
  await t.expect(async () => (await t.words('.card[data-result=wrong] .guess')) === 'You said Machine.', 'a wrong answer is not told on its card');
  await t.expect(async () => (await t.p.locator('.card[data-result=none] .guess').allInnerTexts()).filter((x) => x.trim() === 'You did not choose.').length === 9, 'the nine cards without an answer do not say so');
  // Two other readers: one who has all ten right, and one who has seven.
  for (const misses of [0, 3]) {
    await t.open();
    for (let i = 0; i < 10; i++) { const w = t.facts.sentences[i + 1].writer, pick = i < misses ? { person: 'machine', machine: 'person' }[w] : w; await t.press(t.p.locator('#grid .card').nth(i).locator(`.choice[data-choice=${pick}]`), { calm: 40 }); }
    await t.press('#revealBtn', { calm: 900 });
    await t.expect(async () => (await t.words('#score')).startsWith(`Your score: ${10 - misses} of 10`), async () => `${10 - misses} answers were right and the score reads "${await t.words('#score')}"`);
  }
  t.did();
});

// ---- The Grammar Trap
test('site-grammar-trap', { pages: at('c05-grammar-trap'), covers: ['.tok', '#restore'] }, async (t) => {
  await t.open();
  await t.orientation('section.exercise > p', '#lines', /Tap the red word/);
  const first = await t.words('#sent-0'), lines = t.facts.grammar, after = [0, 1, 2, 3].map((i) => lines[i].after);
  for (let i = 0; i < 4; i++) await t.expect(async () => t.same(await t.words(`#sent-${i}`), lines[i].before), async () => `sentence ${i + 1} opens as "${await t.words(`#sent-${i}`)}"`);
  for (let i = 0; i < 4; i++) {
    const word = await t.words(`#sent-${i} button`);
    await t.press(`#sent-${i} button`, { calm: 1100 });
    await t.expect(async () => await t.words(`#sent-${i}`) === after[i] && word === lines[i].lifted, async () => `after "${word}" is lifted sentence ${i + 1} reads "${await t.words(`#sent-${i}`)}"`);
    await t.expect(async () => (await t.words('#tray')).includes(word), `the lifted word "${word}" is not in the tray`);
    await t.expect(async () => await t.until((k) => +getComputedStyle(document.getElementById('cap-' + k)).opacity > .9, i, 2500), `the note under sentence ${i + 1} does not show`);
    await t.expect(async () => t.same(await t.words('#cap-' + i), lines[i].note), async () => `the note under "${after[i]}" reads "${(await t.words('#cap-' + i)).slice(0, 80)}"`);
  }
  await t.expect(async () => await t.until(() => { const e = document.getElementById('summary'); return !e.hidden && +getComputedStyle(e).opacity > .9; }, null, 3500), 'with all four words lifted the closing words do not show');
  await t.expect(async () => await t.p.locator('.flier').count() === 0, 'a word is left hanging over the page');
  await t.press('#restore', { calm: 500 });
  await t.expect(async () => await t.words('#sent-0') === first && await t.p.locator('#lines button').count() === 4, 'Put them back does not put the four words back');
  await t.expect(async () => await t.p.locator('#tray .tray-item').count() === 0, 'after Put them back the tray still holds words');
  // The words can be lifted once more, in another order, and two of them in quick succession.
  await t.pause(400);
  for (const i of [3, 1, 0, 2]) await t.press(`#sent-${i} button`, { calm: i === 1 ? 60 : 900 });
  await t.expect(async () => (await Promise.all([0, 1, 2, 3].map((i) => t.words(`#sent-${i}`)))).join('|') === after.join('|'), async () => `after Put them back the words were lifted again, and the sentences read ${(await Promise.all([0, 1, 2, 3].map((i) => t.words(`#sent-${i}`)))).join(' ')}`);
  await t.expect(async () => await t.p.locator('#tray').isVisible() && await t.p.locator('#tray .tray-item:visible').count() === 4, 'the four words lifted the second time are not in the tray');
  t.did();
});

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
  await t.drag(h, goal, { hold: async () => { for (let k = 0; k < 20; k++) { held = Math.abs((await middle('#handle')).y - goal.y); if (held < 14) break; await t.pause(80); } } });
  await t.expect(held < 14, `the red line lies ${Math.round(held)} points away from the pointer that drags it`);
  await t.expect(async () => await value(t, '#line') === 8, 'the red line was dragged between the dog and the infant and does not settle there');
  await t.expect(async () => await t.words('#title') === 'From the infant up. The dog is out.', async () => `with the line above the dog the answer reads "${await t.words('#title')}"`);
  await t.expect(async () => (await t.words('#body')).length > 150 && (await t.words('#source')).length > 5, 'the answer to the line has no text or no source');
  await t.expect(async () => await t.p.locator('.cell[data-i="8"].inside').count() === 1 && await t.p.locator('.cell[data-i="7"].inside').count() === 0, 'the things above the line are not lit, or one below it is');
  await t.expect(async () => await t.p.locator('#closing').isVisible(), 'the closing words do not open after the line is placed');
  // The marker: from where it waits to the fish.
  await t.still('#amark .chip');
  const chip = await middle('#amark .chip');
  if (chip.y > t.p.viewportSize().height - 20) { await t.p.evaluate(() => scrollBy({ top: 220, behavior: 'instant' })); await t.pause(300); await t.still('#amark .chip'); }
  const c2 = await middle('#amark .chip'), f2 = await middle('.cell[data-i="5"]');
  await t.drag(c2, { x: c2.x, y: f2.y });
  await t.expect(async () => (await t.words('#ptitle')).includes('counted as not feeling'), async () => `the marker lies below the line and its answer reads "${await t.words('#ptitle')}"`);
  await t.expect(async () => /The line: from the infant up\. The marker: between the/.test(await t.words('#psource')), 'the words under the marker do not tell both places');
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
  await t.expect(async () => await value(t, '#line') < up, 'the down arrow does not bring the red line down');
  await t.expect(async () => (await t.p.locator('#line').getAttribute('aria-valuetext')).length > 10, 'a screen reader is not told where the line stands');
  await t.p.locator('#amark').focus();
  await t.key('ArrowUp'); await t.key('ArrowUp');
  await t.expect(async () => /Artificial minds go/.test(await t.p.locator('#amark').getAttribute('aria-valuetext')), 'the arrow keys do not place the marker');
  t.did();
});
// All eleven places of the line, and the marker at places above it, below it and level with it.
test('site-light-every-place', { pages: at('c08-where-light-begins'), widths: [1280] }, async (t) => {
  await t.open();
  // The things of the column in their order on the page, from the head of it to its foot.
  const names = await t.p.evaluate(() => [...document.querySelectorAll('#row .cell[data-i]')].sort((a, b) => b.getBoundingClientRect().top - a.getBoundingClientRect().top).map((e) => [e.dataset.i, e.textContent.replace(/\s+/g, ' ').trim().toLowerCase()]));
  await t.expect(names.length === 10 && names.every(([i, w], k) => +i === k && w.includes(t.facts.things[k])), `the column names ${names.map((x) => x[1]).join(', ')}, from the foot up`);
  await t.p.locator('#line').focus(); await t.key('Home', 250);
  for (let i = 0; i <= 10; i++) { await answers(t, i, null); t.did(); await t.key('ArrowUp', 120); }
  await answers(t, 10, null);
  for (const [line, marks] of [[4, [10, 5, 4, 3, 0]], [0, [0, 6]], [10, [10, 2]], [7, [8, 7, 6]]]) {
    await t.p.locator('#line').focus(); await t.key('Home', 100); for (let i = 0; i < line; i++) await t.key('ArrowUp', 60);
    for (const m of marks) { await t.p.locator('#amark').focus(); await t.key('Home', 100); for (let i = 0; i < m; i++) await t.key('ArrowUp', 60); await answers(t, line, m); t.did(); }
  }
});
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
test('site-light-tap', { pages: at('c08-where-light-begins'), widths: [375] }, async (t) => {
  await t.open();
  const c = await t.reach('.cell[data-i="3"]');
  await t.tapAt(c.x + c.width * .35, c.y + c.height * .5);
  const v = await value(t, '#line');
  await t.expect(v === 3 || v === 4, 'a tap beside the worm does not bring the red line to it');
  await answers(t, v, null);
  await t.expect(async () => (await t.words('#title')).length > 10 && await t.p.locator('#title').isVisible(), 'after a tap on the column no answer shows');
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
test('site-close-the-gaps', { pages: at('c09-stitched-movie'), covers: ['#cBtn'] }, async (t) => {
  await t.open();
  await t.orientation('#sec-4 > p', '#cBtn', /Press the button to close the gaps/);
  // The empty stretch between the drawn pieces, summed, in the three rows.
  const gaps = () => t.p.evaluate(() => ['bar1', 'bar2', 'bar3'].map((b) => { const p = [...document.querySelectorAll('#' + b + ' .tb-pc')].map((e) => e.getBoundingClientRect()); let g = 0; for (let i = 1; i < p.length; i++) g += Math.max(0, p[i].left - p[i - 1].right); return g; }));
  const before = await gaps(), says = await t.words('#cap2');
  await t.expect(before.every((g) => g > 10), 'the three rows show no gaps to close');
  await t.press('#cBtn', { calm: 1400 });
  await t.expect(async () => (await gaps()).every((g, i) => g < before[i] * .2), 'Close the gaps leaves gaps in the rows');
  const words = () => t.p.evaluate(() => ['cap1', 'cap2', 'cap3'].map((i) => document.getElementById(i).textContent)), G = t.facts.gaps;
  await t.expect(async () => (await words()).every((w, i) => t.same(w, G[i + 1].closed)), async () => `with the gaps closed the three rows say "${(await words()).join('" / "')}"`);
  // The pieces keep their order and their widths: only the empty stretches go.
  await t.expect(await t.p.evaluate(() => ['bar1', 'bar2', 'bar3'].every((b) => { const x = [...document.querySelectorAll('#' + b + ' .tb-pc')].map((e) => e.getBoundingClientRect()); return x.every((r, i) => !i || r.left >= x[i - 1].left && r.width > 0); })), 'the pieces lie in another order after the gaps close');
  await t.expect(async () => await t.words('#cap2') !== says && await t.words('#cBtn') === 'Put the clock back', 'the words do not change when the gaps close');
  await t.press('#cBtn', { calm: 1400 });
  await t.expect(async () => (await gaps()).every((g, i) => Math.abs(g - before[i]) < 3) && await t.words('#cap2') === says, 'Put the clock back does not bring the gaps back');
  await t.expect(async () => (await words()).every((w, i) => t.same(w, G[i + 1].open)), async () => `with the gaps open the three rows say "${(await words()).join('" / "')}"`);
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
