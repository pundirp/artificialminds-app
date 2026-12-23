// The front page's twelve cards, the message form and the globe on About, and the charts of the stats page.
import { test } from '../lib/tests.mjs';
import crypto from 'node:crypto';
import { TRUTH } from '../files-more.mjs';
import { inside } from '../lib/site.mjs';

test('site-home-cards', { pages: ['index.html'], covers: ['.c-open'] }, async (t) => {
  await t.open();
  await t.readThrough(); await t.top();
  const n = await t.p.locator('.col').count(), cards = Object.entries(t.facts.cards);
  await t.expect(n === cards.length, `the front page's file holds ${cards.length} cards and ${n} show`);
  await t.expect(n >= 12, `the front page shows ${n} cards, twelve were there`);
  for (let i = 1; i <= n; i++) {
    const col = t.p.locator('#col-' + i), door = '#b-' + i;
    const label = await t.p.locator(door).evaluate((e) => (e.getAttribute('aria-label') || e.textContent).trim());
    await t.expect(label.length > 4, `card ${i} has no title while it is closed`);
    await t.press(door, { calm: 1150 });
    if (!await t.expect(async () => await t.p.locator(door).getAttribute('aria-expanded') === 'true' && await t.sees(`#p-${i} .blurb`, 2500), `card ${i} was pressed and does not open`)) continue;
    await t.expect(async () => await t.p.locator('.col.is-open').count() === 1, 'two cards are open at once');
    const link = t.p.locator(`#p-${i} .title a`), to = inside(await link.getAttribute('href'), t.page);
    await t.expect(to && t.site.files.has(to.file), `card ${i} leads to a page that is not there`);
    // The words on the card and the page behind it are the same piece: its title is the main heading there.
    const words = await t.words(`#p-${i} .title .tt`), head = t.facts.pages[to?.file]?.heading || '';
    await t.expect(t.starts(words, head) || t.starts(head, words), `card ${i} reads "${words}" and leads to "${head}"`);
    const [page, card] = cards[i - 1];
    await t.expect(to.file === page && t.same(words, card.title) && t.starts(await t.words(`#p-${i} .blurb`), card.blurb), `card ${i} does not show the words of ${page}`);
    await t.expect(await t.p.evaluate((k) => [...document.querySelectorAll(`#p-${k} a`)].every((a) => a.href === document.querySelector(`#p-${k} .title a`).href), i), `the picture and the title of card ${i} lead to different pages`);
    const cut = () => t.p.evaluate((k) => { const w = document.querySelector(`#p-${k} .words`).getBoundingClientRect(), c = document.querySelector('#col-' + k).getBoundingClientRect(); return w.left < c.left - 2 || w.right > c.right + 2 || w.right > innerWidth + 1; }, i);
    await t.expect(async () => !await cut(), `the words of the open card ${i} run out of the card`);
    const pic = () => t.p.evaluate((k) => [...document.querySelectorAll(`#p-${k} .art img`)].filter((m) => m.checkVisibility()).every((m) => m.complete && m.naturalWidth > 0), i);
    await t.expect(pic, `the open card ${i} shows no drawing`);
    if (i === 3) { await t.key('Escape', 900); await t.expect(async () => await t.p.locator('.col.is-open').count() === 0, 'Escape does not close the open card'); await t.press(door, { calm: 1150 }); }
    // Every card is followed by one of the nine visits that browsers and widths make.
    if (i % 9 === ({ webkit: 0, chromium: 1, firefox: 2 }[t.engine] * 3 + [375, 768, 1280].indexOf(t.width))) { const p = await t.follow(() => t.press(link), to.file); if (await t.expect(p, `the title of card ${i} was pressed and its page does not open`)) { const h = await p.locator('h1').first().innerText(); await t.expect(t.starts(words, h) || t.starts(h, words), `card ${i} reads "${words}" and the page that opens is "${h}"`); } await t.open(); }
  }
  t.did();
});
test('site-home-keys', { pages: ['index.html'], widths: [1280] }, async (t) => {
  await t.open();
  await t.key('Tab');
  await t.p.locator('#b-2').focus(); await t.pause(200);
  await t.key('Enter', 1100);
  await t.expect(async () => await t.p.locator('#b-2').getAttribute('aria-expanded') === 'true' || await t.p.locator('#col-2.is-open').count() === 1, 'Enter on a closed card does not open it');
  await t.key('Escape', 1000);
  await t.expect(async () => await t.p.locator('.col.is-open').count() === 0, 'Escape does not close the card that the keyboard opened');
  t.did();
});

// ---- the message form. The Worker's address is read from the page, each request to it is answered here, and none leaves.
const GOOD = { email: 'reader@example.com', message: 'A test message. The globe is lovely.' };
async function form(t, answer) {
  await t.open();
  const action = await t.p.locator('#msg').evaluate((e) => e.action), sent = [];
  const mark = crypto.createHash('sha256').update(action).digest('hex');
  await t.expect(mark === TRUTH.fixed['form address, sha256'], 'the form sends to another address than the reviewed one, so every message goes astray');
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
const COVER = ['#msg input', '#msg select', '#msg textarea', '#msg button'];
test('site-form-mistakes', { pages: ['about/about.html'], covers: COVER }, async (t) => {
  const sent = await form(t, { status: 200, body: { ok: true } });
  await t.press('#f-send');
  await t.expect(async () => /Enter an email address/.test(await t.words('#e-email')), 'an empty form was sent and nothing asks for an email address');
  await t.expect(async () => /Write a message first/.test(await t.words('#e-message')), 'an empty form was sent and nothing asks for a message');
  await t.expect(async () => await t.p.evaluate(() => document.activeElement.id) === 'f-email', 'after a mistake the cursor is not in the field that needs it');
  await fill(t, { email: 'reader@example', phone: '12ab' });
  await t.press('#f-send');
  await t.expect(async () => /does not look like an email address/.test(await t.words('#e-email')), 'an address with no ending is taken for a good one');
  await t.expect(async () => /Use digits only/.test(await t.words('#e-phone')), 'letters in the phone number are not pointed out');
  await t.expect(async () => !await t.p.locator('#e-message').isVisible(), 'the complaint about the message stays after a message is written');
  await t.p.locator('#f-phone').fill(''); await t.type('#f-phone', '555010');
  await t.press('#f-send');
  await t.expect(async () => /ten digits/.test(await t.words('#e-phone')), 'a short number in the United States is not pointed out');
  await t.p.locator('#f-country').selectOption({ label: await t.p.locator('#f-country option[data-cc=IN]').innerText() });
  await t.expect(async () => await t.p.locator('#f-code').innerText() === '+91', 'the code before the phone number does not follow the country');
  await t.expect(sent.length === 0, 'a form with mistakes was sent');
  t.did();
});
test('site-form-sent', { pages: ['about/about.html'], covers: COVER }, async (t) => {
  const sent = await form(t, { status: 200, body: { ok: true }, wait: 700 });
  await fill(t, { phone: '2025550143' });
  await t.p.locator('#f-send').click({ noWaitAfter: true });
  await t.expect(async () => await t.until(() => { const b = document.getElementById('f-send'); return b.disabled && b.textContent === 'Sending'; }, null, 1500), 'while the message is on its way the button does not say so');
  await t.expect(async () => await t.sees('#done', 5000) && /Thank you/.test(await t.words('#done')) && !await t.p.locator('#msg').isVisible(), 'a good message was sent and no thank-you takes the place of the form');
  await t.expect(sent.length === 1, `one message was written and ${sent.length} were sent`);
  await right(t, sent[0], { email: GOOD.email, message: GOOD.message, phone: '+12025550143', country_code: '1', phone_national: '2025550143', public: true });
  t.did();
});
// A reader in India who does not want the message shown, and one with no telephone. The tick says yes at first and can be taken away.
test('site-form-private', { pages: ['about/about.html'], covers: COVER }, async (t) => {
  const message = 'Second message.\nIt has two lines, "quotes", an ampersand & and a letter: \u00e9.';
  let sent = await form(t, { status: 200, body: { ok: true } });
  await fill(t, { email: 'someone.else+tag@example.org', message: '' });
  await t.p.locator('#f-message').fill(message);
  await t.p.locator('#f-country').selectOption({ label: await t.p.locator('#f-country option[data-cc=IN]').innerText() });
  await t.type('#f-phone', '98765 43210');
  const tick = t.p.locator('#f-public');
  await t.expect(await tick.isChecked(), 'the tick for "may be shown" is not there at first');
  // The words beside the tick are pressed: they belong to it, and the box itself may be a drawn one.
  const box = await t.p.evaluate(() => { const i = document.getElementById('f-public'), l = i.closest('label') || document.querySelector('label[for=f-public]'); (l || i).setAttribute('data-site-tick', ''); return !!l; });
  await t.expect(box, 'no words belong to the tick');
  await t.press(t.p.locator('[data-site-tick]'));
  await t.expect(async () => !await tick.isChecked(), 'the tick was pressed and stays');
  const wait = Math.max(0, 5200 - (Date.now() - t.loaded)); await t.pause(wait);
  await t.press('#f-send');
  await t.expect(() => t.sees('#done', 5000), 'a good message was sent and no thank-you shows');
  await right(t, sent[0], { email: 'someone.else+tag@example.org', message, phone: '+919876543210', country_code: '91', phone_national: '98765 43210', public: false });
  sent = await form(t, { status: 200, body: { ok: true } });
  await fill(t); await t.press('#f-send');
  await t.expect(() => t.sees('#done', 5000), 'a message without a telephone number was sent and no thank-you shows');
  await right(t, sent[0], { email: GOOD.email, message: GOOD.message, phone: '', country_code: '1', phone_national: '', public: true });
  t.did();
});
test('site-form-refused', { pages: ['about/about.html'], covers: COVER }, async (t) => {
  const says = [{ status: 429, body: { ok: false, error: 'Too many messages from here. Please try again in an hour.' }, at: '#e-form' }, { status: 400, body: { ok: false, field: 'email', error: 'That address cannot get mail.' }, at: '#e-email' },
    { status: 400, body: { ok: false, field: 'phone', error: 'That number is not right for this country.' }, at: '#e-phone' }, { status: 502, body: { ok: false }, at: '#e-form', words: 'The message could not be sent. Please try again.' }];
  t.excuse(/status of (?:4|5)\d\d/);
  for (const a of says) {
    await form(t, a);
    await fill(t);
    await t.press('#f-send', { calm: 500 });
    await t.expect(async () => await t.sees(a.at, 3000) && await t.words(a.at) === (a.words || a.body.error), `the message was refused (${a.status}) and the page does not say why in the right place`);
    await t.expect(async () => await t.p.locator('#f-send').isEnabled() && await t.words('#f-send') === 'Send' && await t.p.locator('#f-message').inputValue() === GOOD.message, 'after a refusal the reader cannot try again with the same words');
    t.did();
  }
});
test('site-form-offline', { pages: ['about/about.html'], covers: COVER }, async (t) => {
  t.excuse(/Cross-Origin Request Blocked/);           // Firefox's words for the connection that this test cuts
  const sent = await form(t, null);
  await fill(t);
  await t.press('#f-send', { calm: 600 });
  await t.expect(async () => await t.sees('#e-form', 4000) && /check your connection and try again/.test(await t.words('#e-form')), 'the connection is gone and the page does not say so');
  await t.expect(async () => !await t.p.locator('#done').isVisible(), 'the page says thank you for a message that never left');
  await t.expect(async () => sent.length === 1 && await t.p.locator('#f-send').isEnabled(), 'after a lost connection the reader cannot press Send again');
  t.did();
});
test('site-globe', { pages: ['about/about.html'], covers: ['#globe'] }, async (t) => {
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
  const G = TRUTH.fixed.globe, D = Math.PI / 180, K = [Math.sin(G.tilt * D), Math.cos(G.tilt * D)], S = Math.sin(G.north * D), C = Math.cos(G.north * D);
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

// ---- the stats page
test('site-stats-figures', { pages: ['stats/stats.html'] }, async (t) => {
  await t.open();
  await t.until(() => document.getElementById('t-views-all').textContent !== '0');
  // Each number and each bar against the data file, never against the page.
  const data = JSON.parse(t.site.text('stats/data.json')), T = data.totals, num = (n) => Math.round(n).toLocaleString('en-US');
  const want = { 't-views-all': T.views_all, 't-visitors-all': T.visits_all ?? T.visitors_all, 't-views-30': T.views_30d, 't-visitors-30': T.visits_30d ?? T.visitors_30d };
  for (const [k, v] of Object.entries(want)) await t.expect(async () => await t.words('#' + k) === num(v), async () => `a count on the stats page (${k}) reads ${await t.words('#' + k)}, and the data has ${num(v)}`);
  await t.expect(await t.p.evaluate(() => ['t-views-all', 't-visitors-all', 't-views-30', 't-visitors-30'].map((i) => document.getElementById(i).closest('div').textContent.toLowerCase()).every((w, i) => [/page views, all time/, /visits, all time/, /page views, 30|page views, last 30/, /visits, 30|visits, last 30/][i].test(w))), 'the four counts do not stand beside their own words');
  const rows = { 'c-projects': data.projects.map((p) => [p.name || p.id, p.views_30d, p.views_all]).sort((a, b) => b[1] - a[1] || b[2] - a[2]), 'c-countries': data.countries.map((c) => [c.name, c.visitors]).sort((a, b) => b[1] - a[1]).slice(0, 12), ...Object.fromEntries(['browsers', 'systems', 'sizes'].map((k) => ['c-' + k, data[k].map((c) => [c.name, c.visitors]).sort((a, b) => b[1] - a[1]).slice(0, 6)])) };
  for (const [c, list] of Object.entries(rows)) {
    const is = await t.p.evaluate((c) => { const s = document.querySelector(`#${c} svg`); return s && { words: [...s.querySelectorAll('text')].map((x) => x.textContent), bars: [...s.querySelectorAll('rect')].map((r) => +r.getAttribute('width')) }; }, c);
    if (!await t.expect(is, `the chart ${c} is empty`)) continue;
    const top = Math.max(1, ...list.flatMap((r) => r.slice(1))), per = list[0].length - 1, big = Math.max(...is.bars), said = [];
    list.forEach((r, i) => { const [name, count] = [is.words[i * 2], is.words[i * 2 + 1]]; if (!t.starts(r[0], (name || '').replace(/\u2026$/, '')) || count !== num(r[1])) said.push(`row ${i + 1} reads ${name} ${count}, and the data has ${r[0]} ${num(r[1])}`); for (let k = 0; k < per; k++) if (Math.abs(is.bars[i * per + k] / big - r[k + 1] / Math.max(...list.flatMap((q) => q.slice(1)))) > .02 + 1.2 / big) said.push(`the bar of ${r[0]} is drawn to ${Math.round(is.bars[i * per + k] / big * 100)} percent, ${Math.round(r[k + 1] / top * 100)} is meant`); });
    await t.expect(!said.length && is.words.length === list.length * 2, `the chart ${c} is not the one of the data: ${said.slice(0, 3).join('; ') || `${is.words.length / 2} rows, ${list.length} are meant`}`);
  }
  for (const c of ['c-time', 'c-projects', 'c-countries', 'c-browsers', 'c-systems', 'c-sizes', 'c-referrers']) await t.expect(async () => await t.p.evaluate((i) => { const e = document.getElementById(i); return e.getBoundingClientRect().height > 30 && !!e.querySelector('svg rect,svg path,svg line,div'); }, c), `the chart ${c} is empty`);
  await t.expect(async () => /^updated \w/i.test(await t.words('#updated')) && !/no data/i.test(await t.words('#updated')), 'the page does not say when its numbers were made');
  t.did();
});
test('site-stats-day', { pages: ['stats/stats.html'], covers: ['#c-time'] }, async (t) => {
  await t.open();
  await t.until(() => document.querySelector('#c-time svg'));
  await t.orientation('#h-time', '#c-time', /Hover over the chart, or tap it/);
  // Three days are pointed at. The day, its two numbers, the line and the two dots must be those of the data file.
  const days = JSON.parse(t.site.text('stats/data.json')).daily, M = 'Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec'.split(' ');
  const box = await t.reach('#c-time svg'), W = await t.p.evaluate(() => +document.querySelector('#c-time svg').getAttribute('width')), l = W < 520 ? 28 : 36, y = box.y + box.height / 2;
  for (const i of [Math.round(days.length * .3), Math.round(days.length * .62), days.length - 2]) {
    const d = days[i], at = l + i * (W - l - 4) / (days.length - 1), x = box.x + at * box.width / W;
    if (t.touch) await t.tapAt(x, y); else { await t.p.mouse.move(x - 9, y); await t.p.mouse.move(x, y); await t.pause(200); }
    const count = (n, w) => `${n.toLocaleString('en-US')} ${w}${n === 1 ? '' : 's'}`, want = [`${M[+d.day.slice(5, 7) - 1]} ${+d.day.slice(8)}, ${d.day.slice(0, 4)}`, count(d.views, 'page view'), count(d.visits ?? d.visitors, 'visit')];
    const read = () => t.p.evaluate(() => { const p = document.querySelector('#c-time .tip'); return p && p.classList.contains('on') ? [...p.children].map((e) => e.textContent.trim()) : []; });
    await t.expect(async () => (await read()).join('|') === want.join('|'), async () => `${want[0]} was pointed at on the chart and it says "${(await read()).join(', ')}", the data has ${want.join(', ')}`);
    const line = await t.p.evaluate(() => { const s = document.querySelector('#c-time svg'), m = [...s.querySelectorAll('line')].filter((e) => e.getAttribute('opacity') === '1' && e.getAttribute('stroke-opacity')).pop(), c = [...s.querySelectorAll('circle')].map((e) => +e.getAttribute('cx')); return m ? [+m.getAttribute('x1'), +m.getAttribute('x2'), ...c] : []; });
    await t.expect(line.length === 4 && line.every((v) => Math.abs(v - at) < 1), `the line and the dots stand at ${line.map(Math.round).join(', ')} on the chart, and the day lies at ${Math.round(at)}`);
  }
  t.did();
});
