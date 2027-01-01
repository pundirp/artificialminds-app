// Reuse the visits that have already reached the difficult state.
export async function coveredArrows(t, movie) {
  const state = () => t.p.evaluate((movie) => {
    if (!movie) return [...document.querySelectorAll('#pair [data-g]')].map(b => b.getAttribute('aria-pressed')).join(',');
    const aim = document.querySelector('#aim');
    return [aim.hidden, aim.style.left, aim.style.top].join(',');
  }, movie);
  for (const [button, panel] of [['.am-burger', '#am-mini'], ['.am-band-share', '#share-panel']]) {
    await t.band();
    await t.press(button);
    const up = () => t.at(panel).evaluate(e => e.matches(':popover-open'));
    if (!await t.expect(up, panel + ' did not open over the experiment')) return;
    const before = await state();
    await t.key('ArrowLeft');
    await t.expect(await up() && await state() === before, 'ArrowLeft acts on the experiment behind ' + panel);
    await t.key('Escape', 350);
    await t.expect(async () => !await up(), 'Escape leaves ' + panel + ' open');
  }
}

// Emulate the unobscured rectangle, including pinch scale. Keep the real layout,
// textarea, scroll offset and keyboard handler. Restore the viewport before Back.
export async function keyboard(t) {
  await t.at('#line').focus();
  const set = (size) => t.p.evaluate(size => {
    const vv = visualViewport;
    for (const k of ['height', 'scale']) {
      if (size) Object.defineProperty(vv, k, { configurable: true, value: size[k] });
      else delete vv[k];
    }
    // A synthetic pinch changes height but gives WebKit no visual viewport
    // to pan inside the layout viewport. Reserve exactly that missing travel.
    document.getElementById('test-pinch-travel')?.remove();
    if (size && size.scale > 1) {
      const extra = document.createElement('div');
      extra.id = 'test-pinch-travel';
      extra.style.height = size.height * (size.scale - 1) + 'px';
      document.body.append(extra);
    }
    vv.dispatchEvent(new Event('resize'));
  }, size);
  try {
    for (const [height, scale] of [[254, 1], [196, 1.5], [110, 1]]) {
      await set({ height, scale });
      await t.pause(180);
      const box = await t.p.evaluate(() => {
        const r = q => document.querySelector(q).getBoundingClientRect();
        return { top: r('#line').top, bottom: r('#on').bottom, limit: document.documentElement.scrollHeight - innerHeight - scrollY, field: r('#line').height,
          active: document.activeElement === document.querySelector('#line') };
      });
      await t.expect(box.active && box.field > 0 && box.top >= -1 && box.top + 20 <= height,
        'The first line is out of reach above the keyboard at ' + height + 'px');
      if (height > 110) await t.expect(box.bottom > 0 && box.bottom <= height + 1,
        'See both lines ends at ' + box.bottom + ' above a keyboard starting at ' + height + 'px, scale ' + scale + ', scroll remaining ' + box.limit);
    }
  } finally { await set(null); }
}

export async function estimate(t) {
  const was = t.p.viewportSize();
  for (const width of [320, 375, 390]) {
    await t.p.setViewportSize({ width, height: 640 });
    const one = await t.at('#time').evaluate(e => {
      const box = e.getBoundingClientRect();
      return box.height > 0 && box.height <= parseFloat(getComputedStyle(e).lineHeight) + 1 && e.scrollWidth <= e.clientWidth + 1;
    });
    await t.expect(one, 'The time estimate wraps or disappears at ' + width);
  }
  await t.p.setViewportSize(was);
}

export async function pictureShare(t) {
  await t.press('#pob');
  await t.expect(async () => await t.at('#po').isVisible() &&
    /Still Point Gallery\s*,?\s*artificial-minds\.org\b/.test(await t.words('#po .sp-host')),
    'The picture share card does not credit Still Point Gallery and artificial-minds.org');
  await t.key('Escape', 350);
  await t.expect(async () => !await t.at('#po').isVisible() && await t.at('#box').isVisible(), 'Escape did not return to the picture');
}

// Turn with a particular book or picture halfway down the screen. A different
// column count makes an unchanged scroll offset a poor substitute for a place.
export async function turn(t, selector, index) {
  await t.p.setViewportSize({ width: 375, height: 740 });
  // The page holds its place for 2.2 seconds after a change of width, and would pull the scroll to the item back.
  await t.pause(2300);
  const item = t.p.locator(selector).nth(index);
  // scrollIntoView honours the page's scroll padding. Use the actual viewport midpoint.
  const offset = () => item.evaluate(e => {
    const r = e.getBoundingClientRect();
    return { delta: (r.top + r.bottom - innerHeight) / 2, height: r.height };
  });
  for (let i = 0; i < 3; i++) {
    await item.evaluate(e => {
      const r = e.getBoundingClientRect();
      scrollTo({ top: scrollY + (r.top + r.bottom - innerHeight) / 2, behavior: 'instant' });
    });
    await t.pause(450);
    if (Math.abs((await offset()).delta) < 2) break;
  }
  const start = await offset();
  await t.expect(start.height > 0 && Math.abs(start.delta) < 8, 'Could not centre ' + selector + ': ' + start.delta);
  for (const [width, height] of [[844, 390], [375, 740]]) {
    await t.p.setViewportSize({ width, height });
    await t.pause(800);
    const { delta, height: size } = await offset(), off = Math.abs(delta);
    await t.expect(size > 0 && off <= size / 2, selector + ' item ' + (index + 1) + ' moved ' + Math.round(off) + 'px after turning to ' + width);
  }
}

// Time both releases in the page. Only a slow pair is retried, never a failed assertion.
async function twice(t, selector, index, inspect) {
  for (let attempt = 0; attempt < 3; attempt++) {
    if (attempt) await t.open(t.page, { calm: true });
    const button = t.p.locator(selector).nth(index);
    await button.evaluate(e => {
      e.scrollIntoView({ block: 'center', behavior: 'instant' });
      window.testReleases = [];
      const record = () => {
        if (window.testReleases.push(performance.now()) === 2) removeEventListener('pointerup', record, true);
      };
      addEventListener('pointerup', record, true);
    });
    const point = await button.boundingBox();
    const press = () => t.tapAt(point.x + point.width / 2, point.y + point.height / 2);
    await press();
    const before = await inspect();
    await press();
    const elapsed = await t.p.evaluate(() => window.testReleases[1] - window.testReleases[0]);
    if (elapsed > 0 && elapsed < 900) return before;
    if (!Number.isFinite(elapsed)) break;
  }
  await t.expect(false, 'Could not deliver two presses within 900 ms on ' + selector + ' number ' + (index + 1));
}

export async function jumps(t) {
  const links = t.p.locator('.partnav a');
  await t.expect(await links.count() === 4, 'Expected four jumps under the Canon title');
  for (let i = 0; i < 4; i++) {
    const hash = await t.p.locator('.partnav a').nth(i).getAttribute('href');
    const shield = await twice(t, '.partnav a', i, () => t.p.evaluate(hash => {
      const q = '.card,.chip,.tablewrap summary,.shelf a,.mini-card a';
      const targets = [...document.querySelectorAll(q)].filter(e => e.getClientRects().length);
      return location.hash === hash && targets.length > 0 && targets.every(e => getComputedStyle(e).pointerEvents === 'none');
    }, hash));
    if (shield === undefined) return;
    await t.expect(await t.p.evaluate(() => !document.querySelector('[role=dialog].open, dialog[open]')), 'The second tap opened a book after ' + hash);
    await t.expect(shield, 'A second press after ' + hash + ' can open a book or change the list');
    await t.expect(() => t.p.evaluate(() => getComputedStyle(document.querySelector('.card')).pointerEvents !== 'none'),
      'Books stay unresponsive after ' + hash);
  }
}

export async function humanize(t) {
  // The first button hides on activation. A live :visible locator then points at the next passage.
  const row = '#pangram-humanized [data-hum]';
  const inspect = () => t.p.locator(row).first().evaluate(e => {
    const out = e.querySelector('.out');
    return { shown: e.dataset.state === 'humanized' && out.getClientRects().length > 0,
      locked: getComputedStyle(out).pointerEvents === 'none',
      state: [e.dataset.state, out.querySelector('.pcard').className,
        out.querySelector('button.tlabel')?.getAttribute('aria-expanded')].join('|') };
  });
  const before = await twice(t, row + ' button[data-act="hum"]', 0, inspect);
  if (!before) return;
  const after = await inspect();
  await t.expect(before.shown && after.shown && before.state === after.state, 'Another tap changed the rewrite');
  await t.expect(before.locked, 'The newly humanized text takes an accidental second tap');
  await t.expect(async () => !(await inspect()).locked, 'Humanized text never accepts another press');
}

export async function largeBar(t) {
  const was = t.p.viewportSize();
  await t.p.evaluate(() => scrollTo({ top: 0, behavior: 'instant' }));
  await t.pause(300);
  for (const width of [250, 195]) {
    await t.p.setViewportSize({ width, height: 480 });
    const fits = await t.p.evaluate(() => {
      const rect = e => e.getBoundingClientRect();
      const buttons = [...document.querySelectorAll('.am-band-tools a,.am-band-tools button')].map(rect).filter(r => r.width);
      const name = rect(document.querySelector('.am-band-home'));
      return buttons.length === 3 && buttons.every((b, i) => b.width > 0 && b.right <= innerWidth + 1 &&
        b.left >= (i ? buttons[i - 1].right : name.right) - 1);
    });
    await t.expect(fits, 'The bar loses or overlaps a control at ' + width + ' CSS pixels');
  }
  await t.p.setViewportSize({ width: 390, height: 844 });
  await t.p.evaluate(() => { const root = document.documentElement; root.style.fontSize = 2 * parseFloat(getComputedStyle(root).fontSize) + 'px'; });
  await t.press('.am-band-share');
  const fits = await t.p.evaluate(() => {
    const panel = document.querySelector('#share-panel'), box = panel.getBoundingClientRect();
    const range = document.createRange();
    range.selectNodeContents(panel.querySelector('.sp-host'));
    const lines = [...range.getClientRects()].filter(r => r.width);
    const card = panel.querySelector('.sp-what').getBoundingClientRect();
    return lines.length > 0 && new Set(lines.map(r => Math.round(r.top))).size === 1 && box.left >= -1 && box.right <= innerWidth + 1 &&
      lines.every(r => r.left >= card.left - 1 && r.right <= card.right + 1);
  });
  await t.expect(fits, 'The share card cuts off its title or address at double text');
  await t.key('Escape');
  await t.p.setViewportSize(was);
}

export async function lowTitle(t) {
  for (const height of [570, 580, 590]) {
    await t.open(t.page, { calm: true });
    await t.p.setViewportSize({ width: 383, height });
    await t.pause(350);
    await t.at('#start').click();
    for (const face of ['question', 'answer']) {
      if (face === 'answer') await t.at('#pair [data-g=human]').click();
      await t.pause(700);
      const ok = await t.p.evaluate(face => {
        const r = document.querySelector('.exphead h1').getBoundingClientRect();
        const back = document.querySelector('#pair [aria-pressed=true]');
        return document.body.classList.contains('running') && !!back === (face === 'answer') &&
          r.height > 0 && (r.top >= -3 || r.bottom <= 3);
      }, face);
      await t.expect(ok, 'Human or Machine? ' + face + ' missing or its title cut at height ' + height);
    }
  }
}
