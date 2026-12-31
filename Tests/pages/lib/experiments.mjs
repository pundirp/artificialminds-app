// The way through each of the five experiments, screen by screen: what a reader sees after the first screen stands nowhere on the page
// until it is played. A step presses the page's own buttons and ends on a screen that `there` names. Reduce Motion is on, as in every measure.
const wait = (page, ms) => page.waitForTimeout(ms);
const press = async (page, q, n = 1, ms = 560) => {
  for (let i = 0; i < n; i++) {
    if (!await page.evaluate((q) => { const e = [...document.querySelectorAll(q)].find((x) => x.checkVisibility()); if (e) e.click(); return !!e; }, q)) throw new Error('there is nothing to press at ' + q);
    await wait(page, ms);      // the pages take a second press that comes sooner for a double one. The Mirror Search needs half a second, and more on a busy machine
  }
};
const key = async (page, q, name, n) => { await page.locator(q).focus(); for (let i = 0; i < n; i++) await page.keyboard.press(name); await wait(page, 200); };

export const SCREENS = {
  'c01-mirror-search': [
    { name: 'the step with the most answers', there: '#q5', go: async (p) => { await press(p, '[data-start]'); await press(p, '.step.on [data-a]', 5, 760); } },
    { name: 'the step for a line', there: '#line', go: async (p) => { await press(p, '.step.on [data-a]', 1, 760); await p.locator('#line').fill('A voice reads, and behind it I find a little more of the same voice, and nobody whom I could call the one who reads.'); } },
    { name: 'the last screen', there: '#found', go: (p) => press(p, '#on') },
  ],
  'c03-two-reports': [
    { name: 'a card', there: '#game', go: (p) => press(p, '#first button', 1, 700) },
    { name: 'a card with its author', there: '.card.back .band .name', go: (p) => press(p, '#pair .am-soft', 1, 900) },
    { name: 'the last screen', there: '#result', go: async (p) => { for (let i = 0; i < 7; i++) { await press(p, '#next'); await press(p, `#pair .am-soft:nth-of-type(${1 + i % 2})`, 1, 900); } await press(p, '#next'); } },
  ],
  'c05-grammar-trap': [
    { name: 'all four words out', there: '.row.out', go: async (p) => { for (let i = 1; i < 5; i++) await press(p, `#rows .row:nth-child(${i}) .tile`); } },
    { name: 'the last screen', there: '#read', go: (p) => press(p, '#on') },
  ],
  'c08-where-light-begins': [
    { name: 'both lines moved', there: '#go:not([aria-disabled])', go: async (p) => { await key(p, '#black', 'ArrowDown', 3); await key(p, '#red', 'ArrowUp', 7); } },
    { name: 'the last screen', there: '#res', go: (p) => press(p, '#go') },
  ],
  'c09-stitched-movie': [
    { name: 'a picture', there: '#pic', go: async (p) => { await press(p, '#start'); await press(p, '#acts .hint'); } },
    { name: 'a picture with its answer', there: '#ring', go: (p) => press(p, '#acts .show') },
    { name: 'the three strips', there: '#part2', go: async (p) => { await press(p, '#next'); await press(p, '#acts .show'); await press(p, '#next'); await press(p, '#acts .show'); await press(p, '#next'); } },
    { name: 'the last screen', there: '#result', go: async (p) => { await press(p, '#gaps'); await press(p, '#next'); } },
  ],
};

// What each screen is asked besides its words and boxes: [what is wrong, points] for each fault.
// While an experiment runs, its last row of buttons stands whole above the home indicator, reached by a scroll at most. null: none runs, or it has no
// row. A button that waits unseen for its turn counts where it has its place already. One that is laid out of the row until then does not.
export const ROW = (bottom) => {
  const e = document.querySelector('main.frame .ways'), all = e && e.checkVisibility() && document.body.classList.contains('running') ? [...e.querySelectorAll('.am-soft, .plain')] : [];
  if (!all.length) return null;
  const there = all.filter((b) => b.checkVisibility() && (b.checkVisibility({ visibilityProperty: true }) || getComputedStyle(b).position !== 'absolute'));
  return Math.max(-1, ...there.map((b) => b.getBoundingClientRect().bottom + scrollY + bottom - document.documentElement.scrollHeight));
};
