// The front page's twelve cards, the message form and the globe on About, and the charts of the stats page.
import { test } from '../lib/tests.mjs';
import { inside } from '../lib/site.mjs';
import { layout } from '../visit.mjs';

test('site-home-cards', { pages: ['index.html'], covers: ['.c-open'] }, async (t) => {
  await t.open();
  await t.readThrough(); await t.top();
  const n = await t.p.locator('.col').count();
  await t.expect(n >= 12, `the front page shows ${n} cards, twelve were there`);
  for (let i = 1; i <= n; i++) {
    const col = t.p.locator('#col-' + i), door = '#b-' + i;
    const label = await t.p.locator(door).evaluate((e) => (e.getAttribute('aria-label') || e.textContent).trim());
    await t.expect(label.length > 4, `card ${i} has no title while it is closed`);
    await t.press(door, { calm: 1150 });
    if (!await t.expect(await t.p.locator(door).getAttribute('aria-expanded') === 'true' && await t.sees(`#p-${i} .blurb`, 2500), `card ${i} was pressed and does not open`)) continue;
    await t.expect(await t.p.locator('.col.is-open').count() === 1, 'two cards are open at once');
    const link = t.p.locator(`#p-${i} .title a`), to = inside(await link.getAttribute('href'), t.page);
    await t.expect(to && t.site.files.has(to.file), `card ${i} leads to a page that is not there`);
    const cut = await t.p.evaluate((k) => { const w = document.querySelector(`#p-${k} .words`).getBoundingClientRect(), c = document.querySelector('#col-' + k).getBoundingClientRect(); return w.left < c.left - 2 || w.right > c.right + 2 || w.right > innerWidth + 1; }, i);
    await t.expect(!cut, `the words of the open card ${i} run out of the card`);
    const pic = await t.p.evaluate((k) => [...document.querySelectorAll(`#p-${k} .art img`)].filter((m) => m.checkVisibility()).every((m) => m.complete && m.naturalWidth > 0), i);
    await t.expect(pic, `the open card ${i} shows no drawing`);
    if (i === 3) { await t.key('Escape', 900); await t.expect(await t.p.locator('.col.is-open').count() === 0, 'Escape does not close the open card'); }
    if (i === 1 + (t.width + (t.engine === 'webkit' ? 1 : 0)) % n) { await t.expect(await t.follow(() => t.press(link), to.file), `the title of card ${i} was pressed and its page does not open`); await t.open(); }
  }
  t.did();
});
test('site-home-keys', { pages: ['index.html'], widths: [1280] }, async (t) => {
  await t.open();
  await t.key('Tab');
  await t.p.locator('#b-2').focus(); await t.pause(200);
  await t.key('Enter', 1100);
  await t.expect(await t.p.locator('#b-2').getAttribute('aria-expanded') === 'true' || await t.p.locator('#col-2.is-open').count() === 1, 'Enter on a closed card does not open it');
  await t.key('Escape', 1000);
  await t.expect(await t.p.locator('.col.is-open').count() === 0, 'Escape does not close the card that the keyboard opened');
  t.did();
});

// ---- the message form. The Worker's address is read from the page, each request to it is answered here, and none leaves.
const GOOD = { email: 'reader@example.com', message: 'A test message. The globe is lovely.' };
async function form(t, answer) {
  await t.open();
  const action = await t.p.locator('#msg').evaluate((e) => e.action), sent = [];
  if (!/^https:\/\//.test(action)) throw new Error('the form no longer names where it sends the message');
  await t.p.route((u) => u.href.startsWith(new URL(action).origin), async (route) => {
    const q = route.request(), open = { 'access-control-allow-origin': '*', 'access-control-allow-headers': 'content-type', 'access-control-allow-methods': 'POST' };
    if (q.method() === 'OPTIONS') return route.fulfill({ status: 204, headers: open });
    sent.push({ method: q.method(), body: q.postDataJSON() });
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
const COVER = ['#msg input', '#msg select', '#msg textarea', '#msg button'];
test('site-form-mistakes', { pages: ['about/about.html'], covers: COVER }, async (t) => {
  const sent = await form(t, { status: 200, body: { ok: true } });
  await t.press('#f-send');
  await t.expect(/Enter an email address/.test(await t.words('#e-email')), 'an empty form was sent and nothing asks for an email address');
  await t.expect(/Write a message first/.test(await t.words('#e-message')), 'an empty form was sent and nothing asks for a message');
  await t.expect(await t.p.evaluate(() => document.activeElement.id) === 'f-email', 'after a mistake the cursor is not in the field that needs it');
  await fill(t, { email: 'reader@example', phone: '12ab' });
  await t.press('#f-send');
  await t.expect(/does not look like an email address/.test(await t.words('#e-email')), 'an address with no ending is taken for a good one');
  await t.expect(/Use digits only/.test(await t.words('#e-phone')), 'letters in the phone number are not pointed out');
  await t.expect(!await t.p.locator('#e-message').isVisible(), 'the complaint about the message stays after a message is written');
  await t.p.locator('#f-phone').fill(''); await t.type('#f-phone', '555010');
  await t.press('#f-send');
  await t.expect(/ten digits/.test(await t.words('#e-phone')), 'a short number in the United States is not pointed out');
  await t.p.locator('#f-country').selectOption({ label: await t.p.locator('#f-country option[data-cc=IN]').innerText() });
  await t.expect(await t.p.locator('#f-code').innerText() === '+91', 'the code before the phone number does not follow the country');
  await t.expect(sent.length === 0, 'a form with mistakes was sent');
  t.did();
});
test('site-form-sent', { pages: ['about/about.html'], covers: COVER }, async (t) => {
  const sent = await form(t, { status: 200, body: { ok: true }, wait: 700 });
  await fill(t, { phone: '2025550143' });
  await t.p.locator('#f-send').click({ noWaitAfter: true });
  await t.expect(await t.until(() => { const b = document.getElementById('f-send'); return b.disabled && b.textContent === 'Sending'; }, null, 1500), 'while the message is on its way the button does not say so');
  await t.expect(await t.sees('#done', 5000) && /Thank you/.test(await t.words('#done')) && !await t.p.locator('#msg').isVisible(), 'a good message was sent and no thank-you takes the place of the form');
  await t.expect(sent.length === 1, `one message was written and ${sent.length} were sent`);
  const b = sent[0]?.body || {};
  await t.expect(b.email === GOOD.email && b.message === GOOD.message && b.phone === '+12025550143' && b.website === '' && b.public === true, 'what the page sends is not what the reader wrote');
  t.did();
});
test('site-form-refused', { pages: ['about/about.html'], covers: COVER }, async (t) => {
  const says = [{ status: 429, body: { ok: false, error: 'Too many messages from here. Please try again in an hour.' }, at: '#e-form' }, { status: 400, body: { ok: false, field: 'email', error: 'That address cannot get mail.' }, at: '#e-email' },
    { status: 400, body: { ok: false, field: 'phone', error: 'That number is not right for this country.' }, at: '#e-phone' }, { status: 502, body: { ok: false }, at: '#e-form', words: 'The message could not be sent. Please try again.' }];
  for (const a of says) {
    await form(t, a);
    await fill(t);
    await t.press('#f-send', { calm: 500 });
    await t.expect(await t.sees(a.at, 3000) && await t.words(a.at) === (a.words || a.body.error), `the message was refused (${a.status}) and the page does not say why in the right place`);
    await t.expect(await t.p.locator('#f-send').isEnabled() && await t.words('#f-send') === 'Send' && await t.p.locator('#f-message').inputValue() === GOOD.message, 'after a refusal the reader cannot try again with the same words');
    t.did();
  }
});
test('site-form-offline', { pages: ['about/about.html'], covers: COVER }, async (t) => {
  const sent = await form(t, null);
  await fill(t);
  await t.press('#f-send', { calm: 600 });
  await t.expect(await t.sees('#e-form', 4000) && /check your connection and try again/.test(await t.words('#e-form')), 'the connection is gone and the page does not say so');
  await t.expect(!await t.p.locator('#done').isVisible(), 'the page says thank you for a message that never left');
  await t.expect(sent.length === 1 && await t.p.locator('#f-send').isEnabled(), 'after a lost connection the reader cannot press Send again');
  t.did();
});
test('site-globe', { pages: ['about/about.html'], covers: ['#globe'] }, async (t) => {
  await t.open();
  await t.reach('#globe');
  if (!await t.expect(await t.until(() => !document.getElementById('g-canvas').hidden, null, 8000), 'the globe never starts: the still picture stays')) return;
  const look = () => t.p.evaluate(() => { const c = document.getElementById('g-canvas'), d = c.getContext('2d').getImageData(0, 0, c.width, c.height).data; let s = 0, grey = 0; for (let i = 0; i < d.length; i += 4) if (d[i + 3] > 200) { if (d[i] < 235) grey++; s = (s * 31 + d[i]) >>> 0; } return { s, grey: grey / (d.length / 4), at: document.getElementById('g-here').getAttribute('transform') }; });
  const a = await look(); await t.pause(900); const b = await look();
  await t.expect(a.grey > .05, 'the globe shows no land');
  await t.expect(a.s !== b.s && a.at !== b.at, 'the globe does not turn');
  await t.open(t.page, { calm: true }); await t.pause(600);
  await t.expect(await t.p.evaluate(() => document.getElementById('g-canvas').hidden && document.getElementById('g-still').checkVisibility()), 'a reader who asked for less motion does not get the still globe');
  t.did();
});

// ---- the stats page
test('site-stats-figures', { pages: ['stats/stats.html'] }, async (t) => {
  await t.open();
  await t.until(() => document.getElementById('t-views-all').textContent !== '0');
  const data = JSON.parse(t.site.text('stats/data.json')), shown = await t.p.evaluate(() => Object.fromEntries(['t-views-all', 't-visitors-all', 't-views-30', 't-visitors-30'].map((i) => [i, +document.getElementById(i).textContent.replace(/[^\d]/g, '')])));
  for (const [k, v] of Object.entries(shown)) await t.expect(v > 0, `a count on the stats page shows nothing (${k})`);
  await t.expect(shown['t-views-all'] >= shown['t-views-30'] && JSON.stringify(data).includes(String(shown['t-views-all'])), 'the count of all page views is not the one in the data');
  for (const c of ['c-time', 'c-projects', 'c-countries', 'c-browsers', 'c-systems', 'c-sizes', 'c-referrers']) await t.expect(await t.p.evaluate((i) => { const e = document.getElementById(i); return e.getBoundingClientRect().height > 30 && !!e.querySelector('svg rect,svg path,svg line,div'); }, c), `the chart ${c} is empty`);
  await t.expect(/^updated \w/i.test(await t.words('#updated')) && !/no data/i.test(await t.words('#updated')), 'the page does not say when its numbers were made');
  t.did();
});
test('site-stats-day', { pages: ['stats/stats.html'], covers: ['#c-time'] }, async (t) => {
  await t.open();
  await t.until(() => document.querySelector('#c-time svg'));
  await t.orientation('#h-time', '#c-time', /Hover over the chart, or tap it/);
  const box = await t.reach('#c-time svg'), words = () => t.p.locator('#c-time svg').evaluate((e) => [...e.querySelectorAll('text')].filter((x) => x.checkVisibility({ opacityProperty: true })).map((x) => x.textContent).join(' ') + ' ' + [...document.querySelectorAll('#c-time > :not(svg)')].filter((x) => x.checkVisibility()).map((x) => x.innerText).join(' '));
  const was = await words(), y = box.y + box.height / 2;
  if (t.touch) await t.tapAt(box.x + box.width * .6, y); else { await t.p.mouse.move(box.x + box.width * .5, y); await t.p.mouse.move(box.x + box.width * .6, y); await t.pause(200); }
  const one = await words();
  await t.expect(one !== was && /page view/i.test(one), 'a day on the chart was pointed at and its numbers do not show');
  if (t.touch) await t.tapAt(box.x + box.width * .85, y); else { await t.p.mouse.move(box.x + box.width * .85, y); await t.pause(200); }
  await t.expect(await words() !== one, 'another day on the chart shows the same numbers');
  t.did();
});
