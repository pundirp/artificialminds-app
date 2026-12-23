// A Likely Story: the guess, Twain, the replayed runs of Pangram, and cat and mouse.
import { test } from '../lib/tests.mjs';
const page = ['did-ai-write-this/a-likely-story.html'];

test('site-story-guess', { pages: page, covers: ['#pick1 button', '#sure1 button'] }, async (t) => {
  await t.open();
  await t.orientation('#ex1 .orient', '#pick1', /Pick the one you think the machine wrote/);
  await t.expect(!await t.p.locator('#rev1').isVisible(), 'the answer shows before the reader has guessed');
  await t.press('#pick1 button[data-p=B]');
  await t.expect(!await t.p.locator('#rev1').isVisible(), 'the answer shows before the reader has said how sure they are');
  await t.press('#sure1 button[data-s=sure]');
  if (!await t.expect(await t.sees('#rev1'), 'both questions were answered and no answer shows')) return;
  await t.expect(/You picked Passage B and said you were sure\..*your pick was wrong.*You felt sure and got it wrong/.test(await t.words('#rev1line')), `the answer reads "${(await t.words('#rev1line')).slice(0, 120)}"`);
  await t.press('#pick1 button[data-p=A]'); await t.press('#sure1 button[data-s=unsure]');
  await t.expect(/Passage A and said you were not sure.*your pick was right/.test(await t.words('#rev1line')), 'a new choice does not change the answer');
  await t.p.reload({ waitUntil: 'load' }); await t.pause(300);
  await t.expect(/Passage A/.test(await t.words('#rev1line')), 'after a reload the answer the reader gave is gone');
  t.did();
});
test('site-story-twain', { pages: page, covers: ['#twain .sent', '#twbtn'] }, async (t) => {
  await t.open();
  await t.orientation('#ex4 .orient', '#twain', /Pick the ones you think are Twain/);
  await t.press('#twain .sent[data-i="0"]');
  await t.p.locator('#twain .sent[data-i="3"]').focus(); await t.key('Enter');
  await t.expect(await t.p.locator('#twain .sent[aria-pressed=true]').count() === 2, 'a picked sentence is not marked');
  await t.press('#twbtn', { calm: 500 });
  await t.expect(await t.sees('#rev4') && /You marked 1 of the 2 Twain sentences and 1 of the 2 machine sentences/.test(await t.words('#twline')), `one right and one wrong pick, and the answer reads "${(await t.words('#twline')).slice(-90)}"`);
  await t.expect(await t.p.locator('#twain .sent.tw').count() === 2 && await t.p.locator('#twain .sent.ai').count() === 2, "the sentences are not marked as Twain's and the model's");
  t.did();
});

async function runPangram(t, fig, i) {
  const row = t.p.locator(`${fig} [data-row]`).nth(i), n = i + 1;
  if (await row.getAttribute('data-hum') !== null) {
    await t.expect(!await row.locator('.pbtn.run').isVisible(), `text ${n} can be scored before it is rewritten`);
    await t.press(row.locator('.pbtn.hum'), { calm: 500 });
    await t.expect(await row.locator('.out .pcard').first().isVisible(), `Humanize was pressed on text ${n} and no rewrite shows`);
  }
  await t.press(row.locator('.pbtn.run'), { calm: 1300 });
  const svg = row.locator('.dcol .dial'), want = await svg.evaluate((e) => Math.round(+e.getAttribute(e.getAttribute('data-word') === 'AI' ? 'data-ai' : 'data-hu')));
  await t.expect((await svg.evaluate((e) => e.querySelector('.num').textContent)).startsWith(String(want)), `Pangram was run on text ${n} and the dial does not show its score, ${want}`);
  const ring = await svg.evaluate((e) => ({ idle: e.classList.contains('isidle'), num: e.querySelector('.num').checkVisibility({ opacityProperty: true, visibilityProperty: true }), ai: parseFloat(e.querySelector('.arc.ai').getAttribute('stroke-dasharray')), want: +e.getAttribute('data-ai') }));
  await t.expect(!ring.idle && ring.num, `Pangram was run on text ${n} and its dial still looks as if nothing had run`);
  await t.expect(Math.abs(ring.ai - ring.want) < 4, `the ring of text ${n} is drawn to ${ring.ai}% and the score is ${ring.want}%`);
  await t.expect(await row.locator('.meta').isVisible() && /24 September 2026/.test(await t.words(row.locator('.meta'))), `the result of text ${n} does not say when it was measured`);
}
for (const [id, fig] of [['site-story-pangram', '#pangram-both'], ['site-story-pangram-mixed', '#pangram-mixed'], ['site-story-humanize', '#pangram-humanized']]) {
  test(id, { pages: page, covers: [fig + ' button'] }, async (t) => {
    await t.open();
    await t.orientation(fig + ' .orient', fig + ' .pbtn', /[Rr]un Pangram/);
    const n = await t.p.locator(fig + ' [data-row]').count();
    await t.expect(n > 0, 'the figure holds nothing to run');
    for (let i = 0; i < n; i++) await runPangram(t, fig, i);
    await t.expect(await t.p.locator(fig + '.done').count() === 1, 'every text was run and the figure does not close with its conclusion');
    // A passage that is folded opens on its title.
    const title = t.p.locator(fig + ' button.tlabel:visible').first();
    if (await title.count()) { await t.press(title); await t.expect(await title.getAttribute('aria-expanded') === 'true' && await t.p.evaluate((f) => { const b = document.querySelector(f + ' button.tlabel[aria-expanded=true]'); return document.getElementById(b.getAttribute('aria-controls')).checkVisibility(); }, fig), 'the title of a folded passage does not open it'); }
    t.did();
  });
}
test('site-story-cat-and-mouse', { pages: page, covers: ['#cat-and-mouse button'] }, async (t) => {
  await t.open();
  const shown = () => t.p.locator('#cat-and-mouse .ev:not(.hid):visible').count(), all = await t.p.locator('#cat-and-mouse .ev').count();
  await t.expect(await shown() === 1, `the game opens with ${await shown()} moves on the line`);
  await t.expect(await t.sees('#cat-and-mouse .pbtn.skip', 1500), 'the paced figure has no way to see everything at once');
  for (let i = 2; i <= all; i++) { await t.press('#cat-and-mouse .pbtn.next', { calm: 450 }); await t.expect(await shown() === i, `Next move was pressed and ${await shown()} of ${all} moves show, ${i} are expected`); }
  await t.press('#cat-and-mouse .pbtn.next', { calm: 600 });
  await t.expect(await t.p.locator('#cat-and-mouse .concl').isVisible(), 'after the last move the figure shows no conclusion');
  await t.open();
  await t.press('#cat-and-mouse .pbtn.skip', { calm: 500 });
  await t.expect(await shown() === all && await t.p.locator('#cat-and-mouse .concl').isVisible(), 'Show all moves does not show them all with the conclusion');
  t.did();
});
