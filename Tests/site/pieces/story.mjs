// A Likely Story: the guess, Twain, the replayed runs of Pangram, and cat and mouse.
import { TRUTH } from '../files-more.mjs';
import { test } from '../lib/tests.mjs';
const page = ['did-ai-write-this/a-likely-story.html'];

test('site-story-guess', { pages: page, covers: ['#pick1 button', '#sure1 button'] }, async (t) => {
  await t.open();
  await t.orientation('#ex1 .orient', '#pick1', /Pick the one you think the machine wrote/);
  await t.expect(async () => !await t.p.locator('#rev1').isVisible(), 'the answer shows before the reader has guessed');
  await t.press('#pick1 button[data-p=B]');
  await t.expect(async () => !await t.p.locator('#rev1').isVisible(), 'the answer shows before the reader has said how sure they are');
  await t.press('#sure1 button[data-s=sure]');
  if (!await t.expect(async () => await t.sees('#rev1'), 'both questions were answered and no answer shows')) return;
  await t.expect(async () => /You picked Passage B and said you were sure\..*your pick was wrong.*You felt sure and got it wrong/.test(await t.words('#rev1line')), async () => `the answer reads "${(await t.words('#rev1line')).slice(0, 120)}"`);
  // All four pairs of answers, each with its own words. The machine wrote the one that truth.json names.
  const right = TRUTH.fixed.quiz['the machine wrote'];
  for (const [p, s] of [['A', 'sure'], ['B', 'unsure'], ['B', 'sure'], ['A', 'unsure']]) {
    await t.press(`#pick1 button[data-p=${p}]`); await t.press(`#sure1 button[data-s=${s}]`);
    const want = `You picked Passage ${p} and said you were ${s === 'sure' ? 'sure' : 'not sure'}. The machine wrote Passage ${right}, so your pick was ${p === right ? 'right' : 'wrong'}. ` + (s === 'sure' ? p === right ? 'With one correct answer you cannot know whether your confidence is reliable.' : 'You felt sure and got it wrong.' : p === right ? 'You were right, and one answer cannot show whether that was luck.' : 'You had good reason to feel unsure.');
    await t.expect(async () => t.same(await t.words('#rev1line'), want), async () => `Passage ${p} and "${s}" were pressed and the answer reads "${await t.words('#rev1line')}"`);
    await t.expect(async () => await t.p.evaluate(([p, s]) => ['#pick1', '#sure1'].map((q) => [...document.querySelectorAll(q + ' button.on')].map((b) => b.dataset.p || b.dataset.s).join()).join() === p + ',' + s, [p, s]), 'the pressed answers are not the ones that are marked');
  }
  await t.p.reload({ waitUntil: 'load' }); await t.pause(300);
  await t.expect(async () => /Passage A/.test(await t.words('#rev1line')), 'after a reload the answer the reader gave is gone');
  t.did();
});
test('site-story-twain', { pages: page, covers: ['#twain .sent', '#twbtn'] }, async (t) => {
  await t.open();
  await t.orientation('#ex4 .orient', '#twain', /Pick the ones you think are Twain/);
  await t.press('#twain .sent[data-i="0"]');
  await t.p.locator('#twain .sent[data-i="3"]').focus(); await t.key('Enter');
  await t.expect(async () => await t.p.locator('#twain .sent[aria-pressed=true]').count() === 2, 'a picked sentence is not marked');
  await t.press('#twbtn', { calm: 500 });
  await t.expect(async () => await t.sees('#rev4') && /You marked 1 of the 2 Twain sentences and 1 of the 2 machine sentences/.test(await t.words('#twline')), async () => `one right and one wrong pick, and the answer reads "${(await t.words('#twline')).slice(-90)}"`);
  // Who wrote each sentence, as truth.json has it, in the marks and in the words about the marks.
  const marks = await t.p.evaluate(() => [...document.querySelectorAll('#twain .sent')].map((e) => { const s = getComputedStyle(e); return { tw: e.classList.contains('tw'), words: e.textContent, line: s.textDecorationLine + s.borderBottomStyle + parseFloat(s.borderBottomWidth) + s.backgroundImage, colour: s.color, line2: s.textDecorationColor + s.borderBottomColor }; }));
  for (const [i, m] of marks.entries()) await t.expect(m.tw === (TRUTH.fixed.twain[i] === 'Mark Twain') && t.starts(m.words, t.facts.twain[i].words), `sentence ${i + 1} is marked as ${m.tw ? "Twain's" : "the model's"}, and ${TRUTH.fixed.twain[i]} wrote it`);
  await t.expect(marks[0].colour + marks[0].line !== marks[2].colour + marks[2].line, "Twain's sentences and the model's look the same after the answer");
  await t.expect(async () => (await t.words('#twline')).startsWith('Twain wrote the two sentences now underlined in orange. The AI model wrote the two that have gone grey.'), async () => `the words about the marks read "${(await t.words('#twline')).slice(0, 110)}"`);
  await t.expect(async () => await t.p.locator('#twain .sent.tw').count() === 2 && await t.p.locator('#twain .sent.ai').count() === 2, "the sentences are not marked as Twain's and the model's");
  t.did();
});

async function runPangram(t, fig, i) {
  const row = t.p.locator(`${fig} [data-row]`).nth(i), n = i + 1;
  if (await row.getAttribute('data-hum') !== null) {
    await t.expect(async () => !await row.locator('.pbtn.run').isVisible(), `text ${n} can be scored before it is rewritten`);
    await t.press(row.locator('.pbtn.hum'), { calm: 500 });
    await t.expect(async () => await row.locator('.out .pcard').first().isVisible(), `Humanize was pressed on text ${n} and no rewrite shows`);
  }
  await t.press(row.locator('.pbtn.run'), { calm: 1300 });
  // The five texts of the three figures in their order on the page: 1 and 2, 3, 4 and 5.
  const fact = t.facts.scores[{ '#pangram-both': 1, '#pangram-mixed': 3, '#pangram-humanized': 4 }[fig] + i];
  const svg = row.locator('.dcol .dial'), want = Math.round(fact.word === 'AI' ? fact.machine : fact.human);
  await t.expect(async () => t.same(await svg.evaluate((e) => e.querySelector('.cw')?.textContent || ''), fact.word), async () => `Pangram was run on text ${n} and the word under its number is "${await svg.evaluate((e) => e.querySelector('.cw')?.textContent)}", ${fact.word} is meant`);
  await t.expect(async () => (await svg.evaluate((e) => e.querySelector('.num').textContent)).startsWith(String(want)), `Pangram was run on text ${n} and the dial does not show its score, ${want}`);
  const ring = await svg.evaluate((e) => ({ idle: e.classList.contains('isidle'), num: e.querySelector('.num').checkVisibility({ opacityProperty: true, visibilityProperty: true }), ai: parseFloat(e.querySelector('.arc.ai').getAttribute('stroke-dasharray')) }));
  ring.want = fact.machine;
  await t.expect(!ring.idle && ring.num, `Pangram was run on text ${n} and its dial still looks as if nothing had run`);
  await t.expect(Math.abs(ring.ai - ring.want) < 4, `the ring of text ${n} is drawn to ${ring.ai}% and the score is ${ring.want}%`);
  await t.expect(async () => await row.locator('.meta').isVisible() && /24 September 2026/.test(await t.words(row.locator('.meta'))), `the result of text ${n} does not say when it was measured`);
}
for (const [id, fig] of [['site-story-pangram', '#pangram-both'], ['site-story-pangram-mixed', '#pangram-mixed'], ['site-story-humanize', '#pangram-humanized']]) {
  test(id, { pages: page, covers: [fig + ' button'] }, async (t) => {
    await t.open();
    await t.orientation(fig + ' .orient', fig + ' .pbtn', /[Rr]un Pangram/);
    const n = await t.p.locator(fig + ' [data-row]').count();
    await t.expect(n > 0, 'the figure holds nothing to run');
    for (let i = 0; i < n; i++) await runPangram(t, fig, i);
    await t.expect(async () => await t.p.locator(fig + '.done').count() === 1, 'every text was run and the figure does not close with its conclusion');
    // A passage that is folded opens on its title.
    const title = t.p.locator(fig + ' button.tlabel:visible').first();
    if (await title.count()) { await t.press(title); await t.expect(async () => await title.getAttribute('aria-expanded') === 'true' && await t.p.evaluate((f) => { const b = document.querySelector(f + ' button.tlabel[aria-expanded=true]'); return document.getElementById(b.getAttribute('aria-controls')).checkVisibility(); }, fig), 'the title of a folded passage does not open it'); }
    t.did();
  });
}
test('site-story-cat-and-mouse', { pages: page, covers: ['#cat-and-mouse button'] }, async (t) => {
  await t.open();
  const shown = () => t.p.locator('#cat-and-mouse .ev:not(.hid):visible').count(), all = await t.p.locator('#cat-and-mouse .ev').count();
  await t.expect(async () => await shown() === 1, async () => `the game opens with ${await shown()} moves on the line`);
  await t.expect(async () => await t.sees('#cat-and-mouse .pbtn.skip', 1500), 'the paced figure has no way to see everything at once');
  // The moves come in the order of their dates, each with its own words, and none twice.
  const moves = t.facts.moves, order = () => t.p.evaluate(() => [...document.querySelectorAll('#cat-and-mouse .ev')].filter((e) => !e.classList.contains('hid') && getComputedStyle(e).visibility === 'visible').map((e) => e.textContent));
  const inOrder = async (n) => { const is = await order(); return is.length === n && is.every((x, i) => t.starts(x, moves[i + 1].words)); };
  await t.expect(() => inOrder(1), 'the game does not open with its first move');
  for (let i = 2; i <= all; i++) { await t.press('#cat-and-mouse .pbtn.next', { calm: 450 }); await t.expect(async () => await shown() === i, async () => `Next move was pressed and ${await shown()} of ${all} moves show, ${i} are expected`); await t.expect(() => inOrder(i), async () => `move ${i} of the game is not the one of ${/\d+ \w+ 20\d\d/.exec(moves[i].words)?.[0]}: "${((await order())[i - 1] || '').slice(0, 60)}" shows`); }
  const when = Object.values(moves).map((m) => Date.parse(/\d+ \w+ 20\d\d/.exec(m.words)[0] + ' UTC'));
  await t.expect(when.every((d, i) => !i || d >= when[i - 1]), 'the moves of the game do not stand in the order of their dates');
  await t.press('#cat-and-mouse .pbtn.next', { calm: 600 });
  await t.expect(async () => await t.p.locator('#cat-and-mouse .concl').isVisible(), 'after the last move the figure shows no conclusion');
  await t.open();
  await t.press('#cat-and-mouse .pbtn.skip', { calm: 500 });
  await t.expect(async () => await shown() === all && await t.p.locator('#cat-and-mouse .concl').isVisible(), 'Show all moves does not show them all with the conclusion');
  t.did();
});
