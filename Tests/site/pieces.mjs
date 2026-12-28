// The acts that the walk cannot make, page by page: a finger, a clock that runs, a drawing that moves, a message that is refused.
// Before you add one: Tests/STEWARD.md.
import crypto from 'node:crypto';
import { gallery, light } from './crawl/checks.mjs';
import { FIXED } from './files-more.mjs';
import { COMPUTER, PHONE, test } from './lib/tests.mjs';

// What stands on the page now, judged by the walk's own rules for that page (crawl/checks.mjs).
const agrees = async (t, rule, part) => { const bad = () => rule({ t, in: (f, a) => t.p.evaluate(f, a) }, { what: '', r: { lines: [part] } }); await t.expect(async () => !(await bad())?.length, async () => (await bad()).join('; ')); };

// ---- Where the Light Begins
const value = (t, id) => t.p.locator(id).getAttribute('aria-valuenow').then(Number);
test('site-light-finger', { pages: ['can-artificial-minds-feel/c08-where-light-begins.html'], on: [PHONE, 'chromium 375'] }, async (t) => {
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
  await agrees(t, light, '#line');
  await t.p.locator('#amark .chip').evaluate((e) => e.scrollIntoView({ block: 'center', behavior: 'instant' })); await t.pause(400); await t.still('#amark .chip');
  const c = await middle('#amark .chip');
  await t.expect(await t.swipes(c.x, c.y), 'a finger on the marker scrolls the page and does not move the marker');
  const target = await middle('.cell[data-i="1"]'), below = await middle('.cell[data-i="0"]');
  await t.fingerDrag(c, { x: c.x, y: (target.y + below.y) / 2 });
  await t.expect(async () => await value(t, '#amark') === 1, async () => `a finger dragged the marker under the second thing and it stands at ${await value(t, '#amark')}`);
  await agrees(t, light, '#line');
  t.did();
});

// ---- The Stitched Movie: the flicker is told in real time, and the two pictures are compared point by point.
test('site-flicker', { pages: ['can-artificial-minds-feel/c09-stitched-movie.html'] }, async (t) => {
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
  const view = await t.p.locator('#scene').evaluate((e) => { const v = e.viewBox.baseVal; return { w: v.width, h: v.height }; });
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
// A finger that moves across the picture brings the next one, and back the one before.
test('site-gallery-finger', { pages: GALLERY, on: [PHONE, 'chromium 375'] }, async (t) => {
  const ids = Object.keys(t.facts.pictures);
  await t.open(t.page + '#' + ids[6]);
  if (!await t.expect(async () => await isOpen(t) && await loaded(t), 'a picture opened by its address does not show')) return;
  await t.pause(600);
  const y = t.p.viewportSize().height * .45, W = t.width;
  await t.expect(await t.swipes(W / 2, y, 'pan-x'), 'a finger that moves sideways over the picture scrolls the page');
  await t.fingerDrag({ x: W * .8, y }, { x: W * .2, y }, { steps: 9 }); await t.pause(500);
  await isIt(t, 7, 'a finger moved to the left over the picture');
  await t.fingerDrag({ x: W * .2, y }, { x: W * .8, y }, { steps: 9 }); await t.pause(500);
  await isIt(t, 6, 'a finger moved to the right over the picture');
  await t.expect(async () => await isOpen(t), 'after two swipes the picture is closed');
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
test('site-moving-drawings', { pages: Object.keys(HEROES), on: [COMPUTER, 'webkit 1280'], later: true, weight: () => 15 }, async (t) => {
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
  t.did();
});
