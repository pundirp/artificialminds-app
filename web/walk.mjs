// Duet, brief 4, part 3: walks a copy of the public website in WebKit and Chromium. Nothing reaches the network: a page may ask
// this machine alone, every other address is refused, and the browser's proxy is a closed port besides. No picture of About.
import fs from 'node:fs'; import path from 'node:path'; import http from 'node:http';
import * as pw from 'playwright';
const [site, out, engine, widthArg, what] = process.argv.slice(2), W = +widthArg, H = { 390: 844, 700: 1000, 1440: 900, 375: 667, 402: 874, 744: 1133, 1032: 1376 }[W], touch = W < 1100;
fs.mkdirSync(out, { recursive: true });
const MIME = { html: 'text/html; charset=utf-8', css: 'text/css', js: 'text/javascript', json: 'application/json', webp: 'image/webp', avif: 'image/avif', jpg: 'image/jpeg', png: 'image/png', svg: 'image/svg+xml', woff2: 'font/woff2', ico: 'image/x-icon' };
const missing = new Set();
const srv = http.createServer((q, r) => { const p = decodeURIComponent(new URL(q.url, 'http://x').pathname), f = path.join(site, p); if (f.startsWith(site) && fs.existsSync(f) && fs.statSync(f).isFile()) { r.writeHead(200, { 'content-type': MIME[f.split('.').pop()] || 'application/octet-stream' }); fs.createReadStream(f).pipe(r); } else { missing.add(p); r.writeHead(404); r.end(); } });
await new Promise((f) => srv.listen(0, '127.0.0.1', f));
const base = `http://127.0.0.1:${srv.address().port}/`, lines = [], tag = `${engine}-${W}`;
const say = (t) => { console.log(t); lines.push(t); fs.writeFileSync(`${out}/lines-${tag}-${what}.txt`, lines.join('\n') + '\n'); };
const b = await pw[engine].launch({ proxy: { server: 'http://127.0.0.1:9', bypass: '127.0.0.1' } });
const PAGES = { home: 'index.html', law: 'artificial-minds-and-the-law/artificial-minds-and-the-law.html', feel: 'can-artificial-minds-feel/can-artificial-minds-feel.html', toddler: 'why-so-much-data/who-learns-faster-a-toddler-or-a-chatbot.html', likely: 'did-ai-write-this/a-likely-story.html', talking: 'artificial-mind-of-your-own/a-talking-machine-of-your-own.html', finch: 'A-Salon-of-Witnesses/who-killed-aldous-finch.html', attention: 'A-Salon-of-Witnesses/how-attention-works-in-a-transformer.html', canon: 'AI-future-canon/ai-future-canon.html', truck: 'feeding-an-ai-agent-the-facts/your-order-is-on-the-truck.html', folding: 'folding-a-protein-folding-a-shirt/folding-a-protein-folding-a-shirt.html', camera: 'lora-fine-tuning/same-camera-new-lens.html', stillpoint: 'stillpoint/stillpoint.html', collection: 'stillpoint/collection.html', x1: 'can-artificial-minds-feel/c01-mirror-search.html', x2: 'can-artificial-minds-feel/c03-two-reports.html', x3: 'can-artificial-minds-feel/c05-grammar-trap.html', x4: 'can-artificial-minds-feel/c09-stitched-movie.html', x5: 'can-artificial-minds-feel/c08-where-light-begins.html', privacy: 'privacy/privacy.html', support: 'app/app-support.html', sitemap: 'site-map/site-map.html', notfound: '404.html', about: 'about/about.html' };
async function open(id, hash = '') {
  const c = await b.newContext({ viewport: { width: W, height: H }, deviceScaleFactor: W > 1000 ? 1 : 1.5, hasTouch: touch, ...(engine === 'chromium' || touch ? { isMobile: touch } : {}), serviceWorkers: 'block' });
  if (engine === 'chromium') await c.grantPermissions(['clipboard-read', 'clipboard-write']).catch(() => {});
  const refused = new Set(), errs = [];
  await c.route('**/*', (r) => { const u = r.request().url(); if (u.startsWith(base) || u.startsWith('data:') || u.startsWith('blob:')) return r.continue(); refused.add(new URL(u).host); return r.abort(); });
  const p = await c.newPage(); p.on('pageerror', (e) => errs.push(String(e.message).slice(0, 140)));
  p.on('popup', (x) => x.close().catch(() => {}));
  await p.goto(base + PAGES[id] + hash, { waitUntil: 'load', timeout: 45000 }); await p.waitForTimeout(700);
  p.done = async () => { if (errs.length || refused.size) say(`${id}|errors ${errs.join(' ; ') || 'none'}|other hosts asked: ${[...refused].join(' ') || 'none'}`); await c.close(); };
  return p;
}
const shot = async (p, n, o = {}) => { if (/about/.test(p.url())) return; if (engine === 'webkit') { await p.screenshot({ type: 'jpeg', quality: 10 }).catch(() => {}); await p.evaluate(() => new Promise((f) => requestAnimationFrame(() => requestAnimationFrame(f)))); await p.waitForTimeout(250); } await p.screenshot({ path: `${out}/${n}-${tag}.jpg`, type: 'jpeg', quality: 62, ...o }).catch((e) => say('no picture ' + n + ' ' + String(e.message).slice(0, 80))); };
const press = (p, l) => touch ? l.tap({ timeout: 4000 }) : l.click({ timeout: 4000 });
const seen = (p, s) => p.evaluate((q) => { const e = document.querySelector(q); if (!e) return 'absent'; const r = e.getBoundingClientRect(), c = getComputedStyle(e); return c.display === 'none' || r.width === 0 ? 'hidden' : `shown ${Math.round(r.left)},${Math.round(r.top)} ${Math.round(r.width)}x${Math.round(r.height)}`; }, s);
const focus = (p) => p.evaluate(() => { const e = document.activeElement; if (!e || e === document.body) return 'nothing'; const c = getComputedStyle(e), a = getComputedStyle(e, '::after'), r = e.getBoundingClientRect(); return `${e.tagName.toLowerCase()}.${String(e.className).split(' ')[0]} "${(e.getAttribute('aria-label') || e.textContent || '').replace(/\s+/g, ' ').trim().slice(0, 40)}" at ${Math.round(r.left)},${Math.round(r.top)} ${Math.round(r.width)}x${Math.round(r.height)} ring ${c.outlineStyle} ${c.outlineWidth}${a.outlineStyle !== 'none' ? ' after ' + a.outlineStyle : ''} shadow ${c.boxShadow === 'none' ? 'none' : 'yes'}`; });
const step = async (n, f) => { try { await f(); } catch (e) { say(`${n}|FAILED ${String(e.message).split('\n')[0].slice(0, 160)}`); } };

if (what === 'panels') {
  for (const id of ['law', 'home', 'canon']) await step(id, async () => {
    let p = await open(id);
    await shot(p, `${id}-top`);
    // the menu: open, its foot, closed by its own button, by Escape, by a tap outside; where the focus goes
    await press(p, p.locator('.am-burger')); await p.waitForTimeout(700); await shot(p, `${id}-menu`);
    say(`${id}|menu|${await seen(p, '#am-mini')}|foot ${await seen(p, '.am-mini-foot')}|cards ${await p.evaluate(() => [...document.querySelectorAll('#am-mini .amv-list li')].map((l) => { const r = l.getBoundingClientRect(); return Math.round(r.left) + ',' + Math.round(r.top) + ' ' + Math.round(r.width) + 'x' + Math.round(r.height); }).join(' / '))}`);
    say(`${id}|menu text|${await p.evaluate(() => document.querySelector('#am-mini').innerText.replace(/\s+/g, ' ').slice(0, 900))}`);
    say(`${id}|menu clipped words|${await p.evaluate(() => [...document.querySelectorAll('#am-mini *')].filter((e) => e.children.length === 0 && e.scrollWidth > e.clientWidth + 1 && getComputedStyle(e).display !== 'inline').map((e) => e.textContent.slice(0, 40)).join(' ; ') || 'none')}`);
    await p.evaluate(() => { const m = document.querySelector('#am-mini'); [m, ...m.querySelectorAll('*')].forEach((e) => { if (e.scrollHeight > e.clientHeight + 4) e.scrollTop = 99999; }); }); await p.waitForTimeout(300); await shot(p, `${id}-menu-foot`);
    say(`${id}|page behind the open menu scrolls to|${await p.evaluate(async () => { const y = scrollY; scrollBy(0, 300); await new Promise((f) => setTimeout(f, 200)); const z = scrollY; scrollTo(0, y); return `${y} -> ${z}, menu ${document.querySelector('#am-mini').matches(':popover-open') ? 'open' : 'shut'}`; })}`);
    await press(p, p.locator('.am-burger')); await p.waitForTimeout(500); say(`${id}|menu after its button|${await seen(p, '#am-mini')}|focus ${await focus(p)}`);
    await press(p, p.locator('.am-burger')); await p.waitForTimeout(500); await p.keyboard.press('Escape'); await p.waitForTimeout(500); say(`${id}|menu after Escape|${await seen(p, '#am-mini')}|focus ${await focus(p)}`); await shot(p, `${id}-after-escape`);
    // from the menu straight to the share panel
    await press(p, p.locator('.am-burger')); await p.waitForTimeout(500); await press(p, p.locator('.am-band-share')); await p.waitForTimeout(700);
    say(`${id}|share while the menu is open|menu ${await seen(p, '#am-mini')}|panel ${await seen(p, '#share-panel')}`); await shot(p, `${id}-share`);
    say(`${id}|share rows|${await p.evaluate(() => [...document.querySelectorAll('#share-panel li')].map((l) => { const r = l.getBoundingClientRect(); return l.innerText.trim() + ' ' + Math.round(r.top) + '+' + Math.round(r.height); }).join(' / '))}|focus ${await focus(p)}`);
    await press(p, p.locator('.sp-copy')); await p.waitForTimeout(350); await shot(p, `${id}-share-copied`); say(`${id}|copied|${await p.evaluate(() => document.querySelector('.sp-status').textContent)}|field ${await seen(p, '.sp-field')}`);
    await press(p, p.locator('.sp-close')); await p.waitForTimeout(500); say(`${id}|share after Close|${await seen(p, '#share-panel')}|focus ${await focus(p)}`); await shot(p, `${id}-share-shut`);
    await press(p, p.locator('.am-band-share')); await p.waitForTimeout(500); if (touch) await p.touchscreen.tap(20, H * .3); else await p.mouse.click(120, H * .8); await p.waitForTimeout(500); say(`${id}|share after a tap outside|${await seen(p, '#share-panel')}|still on ${new URL(p.url()).pathname.split('/').pop()}`);
    await p.done();
  });
  for (const id of ['law', 'collection']) await step(id + '-end', async () => {
    const p = await open(id); await p.locator('#cr-h').scrollIntoViewIfNeeded(); await p.waitForTimeout(500); await p.evaluate(() => { const r = document.querySelector('#cr-h').getBoundingClientRect(); scrollBy(0, r.top - 120); }); await p.waitForTimeout(900); await shot(p, `${id}-continue`);
    const y0 = await p.evaluate(() => scrollY); await p.locator('.cr-load').scrollIntoViewIfNeeded(); await press(p, p.locator('.cr-load')); await p.waitForTimeout(900);
    say(`${id}|load more|rows shown ${await p.evaluate(() => [...document.querySelectorAll('.cr-row')].filter((r) => r.getBoundingClientRect().height > 0).length)} of ${await p.locator('.cr-row').count()}|button ${await seen(p, '.cr-load')}|focus ${await focus(p)}|page at ${y0} -> ${await p.evaluate(() => Math.round(scrollY))}`); await shot(p, `${id}-loaded`);
    await p.evaluate(() => scrollTo(0, 9e9)); await p.waitForTimeout(900); await shot(p, `${id}-foot`);
    const link = p.locator('.cr-later a').first(); await press(p, link); await p.waitForTimeout(1500); say(`${id}|a later card leads to|${new URL(p.url()).pathname}`); await p.goBack(); await p.waitForTimeout(1200);
    say(`${id}|after Back|rows shown ${await p.evaluate(() => [...document.querySelectorAll('.cr-row')].filter((r) => r.getBoundingClientRect().height > 0).length)}|page at ${await p.evaluate(() => Math.round(scrollY))}`); await shot(p, `${id}-back`);
    await p.done();
  });
}
if (what === 'keys') {
  const TAB = engine === 'webkit' ? 'Alt+Tab' : 'Tab';
  for (const [id, n] of [['law', 26], ['home', 30], ['canon', 16], ['collection', 16], ['x5', 14], ['sitemap', 14]]) await step(id + '-keys', async () => {
    const p = await open(id); const rings = [];
    for (let i = 1; i <= n; i++) { await p.keyboard.press(TAB); await p.waitForTimeout(140); const f = await focus(p); rings.push(f); say(`${id}|tab ${i}|${f}`); if ([1, 2, 4, 5, 7, 10, 14, 20, 26].includes(i) || /ring none(?!.*after)/.test(f)) await shot(p, `${id}-tab-${String(i).padStart(2, '0')}`); }
    // a click, then a key that is no Tab: no ring may show
    await p.evaluate(() => scrollTo(0, 0)); await press(p, p.locator('.am-burger')); await p.waitForTimeout(500); say(`${id}|after a click on Menu|${await focus(p)}`); await shot(p, `${id}-click-ring`);
    await p.keyboard.press('Shift'); say(`${id}|after a click and Shift|${await focus(p)}`); await p.keyboard.press('Escape'); await p.waitForTimeout(400); say(`${id}|after Escape|${await focus(p)}`); await shot(p, `${id}-escape-ring`);
    // the menu and the panel by keys alone
    await p.keyboard.press(TAB); say(`${id}|then a Tab|${await focus(p)}`);
    await p.locator('.am-burger').focus(); await p.keyboard.press(TAB); await p.keyboard.press(engine === 'webkit' ? 'Alt+Shift+Tab' : 'Shift+Tab'); await p.keyboard.press('Enter'); await p.waitForTimeout(600); say(`${id}|Enter on Menu|${await seen(p, '#am-mini')}|${await focus(p)}`);
    for (let i = 1; i <= 15; i++) { await p.keyboard.press(TAB); await p.waitForTimeout(110); say(`${id}|in the menu, tab ${i}|${await focus(p)}|menu ${(await seen(p, '#am-mini')).split(' ')[0]}`); if ([1, 5, 12, 13].includes(i)) await shot(p, `${id}-menu-tab-${i}`); }
    await p.done();
  });
}
if (what === 'pages') {
  for (const id of Object.keys(PAGES)) await step(id, async () => {
    const p = await open(id);
    await shot(p, `${id}-first`);
    await p.evaluate(async () => { const z = innerHeight * .8; for (let y = 0; y < document.documentElement.scrollHeight && y < 90000; y += z) { scrollTo(0, y); await new Promise((f) => setTimeout(f, 60)); } }); await p.waitForTimeout(700);
    const m = await p.evaluate(() => {
      const d = document.documentElement, w = innerWidth, over = [], seen = new Set();
      for (const e of document.querySelectorAll('body *')) { const r = e.getBoundingClientRect(); if (r.width > 0 && r.right > w + 2 && getComputedStyle(e).position !== 'fixed') { let q = e.parentElement, cut = false; while (q && q !== document.body) { const o = getComputedStyle(q).overflowX; if (o !== 'visible') { cut = true; break; } q = q.parentElement; } if (!cut && over.length < 4) over.push(e.tagName + '.' + String(e.className.baseVal ?? e.className).split(' ')[0] + '+' + Math.round(r.right - w)); } }
      const broken = [...document.images].filter((i) => i.complete && i.naturalWidth === 0 && (i.currentSrc || i.getAttribute('src'))).map((i) => (i.currentSrc || i.src).split('/').pop());
      return { wide: d.scrollWidth - w, over, broken, height: d.scrollHeight, h1: document.querySelectorAll('h1').length, noalt: [...document.images].filter((i) => !i.hasAttribute('alt')).length };
    });
    say(`${id}|sideways ${m.wide}|over the edge ${m.over.join(' ') || 'none'}|broken pictures ${m.broken.join(' ') || 'none'}|height ${m.height}|h1 ${m.h1}|pictures with no alt ${m.noalt}`);
    await shot(p, `${id}-foot`);
    if (id === 'home') { for (const k of [0, 1, 2]) { await p.evaluate((n) => scrollTo(0, n * innerHeight * .9), k); await p.waitForTimeout(500); await shot(p, `home-scroll-${k}`); } }
    await p.done();
  });
}
if (what === 'pictures') {
  const NEW = ['where-the-music-sits', 'the-rain-went-on', 'the-weather-at-our-feet', 'all-the-rooms-at-once', 'all-this-for-a-little-violet', 'a-little-further-into-august', 'two-kinds-of-air', 'where-the-tide-keeps-its-violet', 'borrowed-blue', 'the-table-after-everyone', 'the-night-shift', 'salt-keeps-the-shape', 'how-to-hold-a-river'];
  await step('collection', async () => {
    const p = await open('collection'); await shot(p, 'pictures-first');
    say('collection structure|' + await p.evaluate(() => [...document.querySelectorAll('a,button')].slice(0, 400).filter((e) => e.querySelector('img')).slice(0, 3).map((e) => e.outerHTML.replace(/\s+/g, ' ').slice(0, 260)).join(' ## ')));
    say('collection count|' + await p.evaluate(() => [...document.images].filter((i) => /_img\//.test(i.currentSrc + i.src)).length));
    for (const n of NEW) await step(n, async () => {
      const i = p.locator(`img[src*="${n}"]`).first(); if (!await i.count()) return say(`${n}|not on the page`);
      await i.scrollIntoViewIfNeeded(); await p.waitForTimeout(400); await press(p, i); await p.waitForTimeout(1100); await shot(p, `pic-${n}`);
      say(`${n}|opened, address ${new URL(p.url()).pathname.split('/').pop()}${new URL(p.url()).search}${new URL(p.url()).hash}|${await p.evaluate(() => { const d = document.querySelector('dialog[open],[role=dialog]:not([hidden]):not(#share-panel)'); return d ? d.innerText.replace(/\s+/g, ' ').slice(0, 260) : 'no dialog'; })}`);
      await p.keyboard.press('Escape'); await p.waitForTimeout(400); if (!/collection/.test(p.url())) { await p.goBack(); await p.waitForTimeout(700); }
    });
    await p.done();
  });
}

const bottom = async (p) => { for (let i = 0; i < 6; i++) { await p.evaluate(() => window.scrollTo(0, document.documentElement.scrollHeight - innerHeight)); await p.waitForTimeout(350); } };
if (what === 'second') {
  // the menu once more, and on short windows
  for (const [id, h] of [['law', H], ['home', H], ['law', W === 390 ? 600 : 560]]) await step(`${id}-menu2-${h}`, async () => {
    const p = await open(id); await p.setViewportSize({ width: W, height: h }); await p.waitForTimeout(300);
    await press(p, p.locator('.am-burger')); await p.waitForTimeout(900); await shot(p, `s-${id}-menu-${h}`);
    const last = p.locator('.am-mini-about'); await last.scrollIntoViewIfNeeded(); await p.waitForTimeout(400); say(`${id} ${h}|About in the menu at|${await seen(p, '.am-mini-about')}|menu ${await seen(p, '#am-mini')}`); await shot(p, `s-${id}-menu-${h}-foot`);
    await press(p, p.locator('.am-band-share')); await p.waitForTimeout(900); await shot(p, `s-${id}-menu-share-${h}`); say(`${id} ${h}|share|${await seen(p, '#share-panel')}|last row ${await p.evaluate(() => { const r = [...document.querySelectorAll('#share-panel li')].filter((l) => l.getBoundingClientRect().height > 0).pop().getBoundingClientRect(); return Math.round(r.bottom); })}`);
    await p.done();
  });
  // the end of every article: the heading, the share row, the panel that opens there
  for (const id of ['law', 'feel', 'toddler', 'likely', 'talking', 'finch', 'attention', 'canon', 'truck', 'folding', 'camera', 'collection']) await step(id + '-end2', async () => {
    const p = await open(id); await p.evaluate(async () => { const z = innerHeight * .9; for (let y = 0; y < document.documentElement.scrollHeight; y += z) { scrollTo(0, y); await new Promise((f) => setTimeout(f, 25)); } });
    await bottom(p); await shot(p, `end-${id}`);
    const t = await p.evaluate(() => { const c = [...document.querySelectorAll('.cr-row')].filter((r) => r.getBoundingClientRect().height > 0).map((r) => { const b = r.getBoundingClientRect(); return `${Math.round(b.width)}x${Math.round(b.height)}`; }); const h = document.querySelector('#cr-h').getBoundingClientRect(), hr = [...document.querySelectorAll('.cr-row .cr-tt')].map((e) => getComputedStyle(e).fontSize); return `cards ${c.join(' ')}|heading ${Math.round(h.left)}|sizes ${[...new Set(hr)].join(' ')}`; }); say(`${id}|end|${t}`);
    const s = p.locator('button:has-text("Share this article"), a:has-text("Share this article")').last(); if (await s.count()) { await press(p, s); await p.waitForTimeout(700); say(`${id}|share at the end|${await seen(p, '#share-panel')}`); if (['law', 'canon', 'folding'].includes(id)) await shot(p, `end-share-${id}`); await p.keyboard.press('Escape'); await p.waitForTimeout(300); say(`${id}|after Escape|${await seen(p, '#share-panel')}|page still at the end ${await p.evaluate(() => Math.round(document.documentElement.scrollHeight - scrollY - innerHeight))}`); } else say(`${id}|no share at the end`);
    await p.done();
  });
  // Load more by the keyboard: the ring lands on the first new card
  await step('load-key', async () => { const p = await open('law'); await p.locator('.cr-load').scrollIntoViewIfNeeded(); await p.locator('.cr-row a').nth(3).focus(); await p.keyboard.press(engine === 'webkit' ? 'Alt+Tab' : 'Tab'); await p.waitForTimeout(200); say(`load|tab to|${await focus(p)}`); await shot(p, 'key-load'); await p.keyboard.press('Enter'); await p.waitForTimeout(900); say(`load|after Enter|${await focus(p)}`); await shot(p, 'key-loaded'); await p.done(); });
  // the rows of Home: their sizes; the table of the Canon, open
  await step('home-rows', async () => { const p = await open('home'); say('home rows|' + await p.evaluate(() => [...document.querySelectorAll('.c-open')].map((b) => { const t = [...b.querySelectorAll('*')].filter((e) => e.children.length === 0 && e.textContent.trim().length > 6 && e.getBoundingClientRect().height > 0)[0]; return t ? t.textContent.trim().slice(0, 18) + ' ' + getComputedStyle(t).fontSize : '?'; }).join(' / '))); await bottom(p); await shot(p, 'home-end');
    for (const n of [1, 2, 7, 12]) { await p.evaluate((k) => document.querySelector('#b-' + k).scrollIntoView({ block: 'center' }), n); await press(p, p.locator('#b-' + n)); await p.waitForTimeout(1100); await shot(p, `home-card-${n}`); } await p.done(); });
  await step('canon-table', async () => { const p = await open('canon'); const s = p.locator('summary', { hasText: /full ranking/i }).first(); await s.scrollIntoViewIfNeeded(); await press(p, s); await p.waitForTimeout(700); await p.evaluate(() => { const t = document.querySelector('details[open] table'); if (t) scrollBy(0, t.getBoundingClientRect().top - 120); }); await p.waitForTimeout(500); say('canon table|' + await p.evaluate(() => { const t = document.querySelector('details[open] table'); if (!t) return 'not found'; const r = t.getBoundingClientRect(); let q = t.parentElement, o = []; while (q && q !== document.body) { const x = getComputedStyle(q).overflowX; if (x !== 'visible') o.push(q.className + ':' + x); q = q.parentElement; } return `${Math.round(r.left)} to ${Math.round(r.right)} of ${innerWidth}, page ${document.documentElement.scrollWidth}, scrollers ${o.join(' ') || 'none'}`; })); await shot(p, 'canon-table'); await p.done(); });
  await step('search', async () => { const p = await open('home'); await press(p, p.locator('.am-band-btn').first()); await p.waitForTimeout(1500); say(`search|${new URL(p.url()).pathname}${new URL(p.url()).hash}|${await focus(p)}`); await shot(p, 'search-open'); await p.keyboard.type('memory'); await p.waitForTimeout(1200); await shot(p, 'search-memory'); await p.done(); });
}

if (what === 'newmenu') {
  const cards = (p) => p.evaluate(() => { const c = [...document.querySelectorAll('#am-mini .amv-list li')].filter((l) => l.getBoundingClientRect().height > 0).map((l) => { const r = l.getBoundingClientRect(); return `${l.querySelector('.amv-n').textContent}@${Math.round(r.left)},${Math.round(r.top)} ${Math.round(r.width)}x${Math.round(r.height)}`; }); return `${c.length}: ${c.join(' / ')}`; });
  const acts = (p) => p.evaluate(() => [...document.querySelectorAll('.am-mini-acts li')].filter((l) => l.getBoundingClientRect().height > 0).map((l) => { const r = l.getBoundingClientRect(); return `${l.innerText.trim()} ${Math.round(r.left)},${Math.round(r.top)} ${Math.round(r.width)}x${Math.round(r.height)}`; }).join(' / '));
  const more = '#am-mini button:has-text("Load more")';
  const go = async (p) => { await press(p, p.locator('.am-burger')); await p.waitForTimeout(800); };
  for (const id of Object.keys(PAGES).filter((k) => k !== 'about')) await step(`${id}-nm`, async () => {
    const p = await open(id); await go(p);
    say(`${id}|rows ${await acts(p)}`); say(`${id}|cards ${await cards(p)}|more ${await seen(p, '#am-mini .amv-more, #am-mini .am-more, #am-mini [class*=more]')} ${await p.locator(more).count()}|menu ${await seen(p, '#am-mini')}`);
    if (['law', 'home', 'canon', 'camera', 'x1', 'collection', 'stillpoint', 'notfound', 'sitemap', 'finch', 'toddler'].includes(id)) await shot(p, `nm-${id}`);
    // Contents: where it leads
    const toc = p.locator('.am-mini-toc'); if (await toc.count() && await toc.isVisible()) { await press(p, toc); await p.waitForTimeout(1100); say(`${id}|Contents leads to|${await p.evaluate(() => { const h = location.hash, e = [...document.querySelectorAll('h1,h2,h3,p,nav,div,summary')].filter((x) => /^contents$/i.test(x.textContent.trim()) && !x.closest('#am-mini') && x.getBoundingClientRect().height > 0)[0]; return `${h || 'no hash'}, y ${Math.round(scrollY)}, the word Contents at ${e ? Math.round(e.getBoundingClientRect().top) : 'not found'}`; })}|menu ${(await seen(p, '#am-mini')).split(' ')[0]}`); await shot(p, `nm-${id}-contents`); }
    else say(`${id}|no Contents row`);
    // Top of page from the middle
    await p.evaluate(() => scrollTo(0, Math.min(4000, document.documentElement.scrollHeight / 2))); await p.waitForTimeout(400); const y = await p.evaluate(() => Math.round(scrollY)); if (await p.locator('.am-burger').isVisible()) { const box = await p.locator('.am-burger').boundingBox(); if (box && box.y >= 0) { await go(p); const t = p.locator('.am-mini-top'); if (await t.count() && await t.isVisible()) { await press(p, t); await p.waitForTimeout(1200); say(`${id}|Top of page|${y} -> ${await p.evaluate(() => Math.round(scrollY))}|menu ${(await seen(p, '#am-mini')).split(' ')[0]}|${p.url().split('/').pop()}`); } else say(`${id}|no Top row at ${y}`); } else say(`${id}|the bar is away at ${y}: ${box && Math.round(box.y)}`); }
    await p.done();
  });
  for (const [id, h] of [['law', H], ['camera', H], ['law', W === 390 ? 600 : 560]]) await step(`${id}-more-${h}`, async () => {
    const p = await open(id); await p.setViewportSize({ width: W, height: h }); await go(p); await shot(p, `nm-${id}-short-${h}`);
    const m = p.locator(more).first(); await m.scrollIntoViewIfNeeded(); await press(p, m); await p.waitForTimeout(800); say(`${id} ${h}|after Load more|${await cards(p)}|focus ${await focus(p)}|button ${await m.isVisible()}`); await shot(p, `nm-${id}-loaded-${h}`);
    const last = p.locator('#am-mini .amv-list li').last(); await last.scrollIntoViewIfNeeded(); await p.waitForTimeout(400); await shot(p, `nm-${id}-loaded-foot-${h}`);
    await press(p, p.locator('.am-burger')); await p.waitForTimeout(500); await go(p); say(`${id} ${h}|opened again|${(await cards(p)).split(':')[0]} cards`); await p.done();
  });
  await step('nm-keys', async () => { const TAB = engine === 'webkit' ? 'Alt+Tab' : 'Tab'; const p = await open('law'); for (let i = 0; i < 4; i++) await p.keyboard.press(TAB); say(`keys|before Enter|${await focus(p)}`); await p.keyboard.press('Enter'); await p.waitForTimeout(800); say(`keys|menu open|${await focus(p)}`); await shot(p, 'nm-key-0');
    for (let i = 1; i <= 12; i++) { await p.keyboard.press(TAB); await p.waitForTimeout(200); const f = await focus(p); say(`keys|tab ${i}|${f}|menu ${(await seen(p, '#am-mini')).split(' ')[0]}`); if (i === 2 || i === 6) await shot(p, `nm-key-${i}`); if (/Load more/.test(f)) { await shot(p, 'nm-key-more'); await p.keyboard.press('Enter'); await p.waitForTimeout(800); say(`keys|Enter on Load more|${await focus(p)}|${(await cards(p)).split(':')[0]} cards`); await shot(p, 'nm-key-loaded'); break; } }
    await p.keyboard.press('Escape'); await p.waitForTimeout(400); say(`keys|after Escape|${await focus(p)}`);
    await p.keyboard.press('Enter'); await p.waitForTimeout(700); await p.keyboard.press(TAB); say(`keys|second row|${await focus(p)}`); await p.keyboard.press('Enter'); await p.waitForTimeout(1200); say(`keys|Enter on it|${await focus(p)}|y ${await p.evaluate(() => Math.round(scrollY))}|menu ${(await seen(p, '#am-mini')).split(' ')[0]}`); await shot(p, 'nm-key-contents'); await p.keyboard.press(TAB); await p.waitForTimeout(200); say(`keys|then Tab|${await focus(p)}`); await p.done(); });
}
if (what === 'menu5') {   // the menu alone, at the widths of the app's devices, to stand beside the app's
  const box = (p, q) => p.evaluate((q) => [...document.querySelectorAll(q)].filter((l) => l.getBoundingClientRect().height > 0).map((l) => { const r = l.getBoundingClientRect(), c = getComputedStyle(l); return `${(l.innerText || '').replace(/\s+/g, ' ').trim().slice(0, 60)} [${Math.round(r.left)},${Math.round(r.top)} ${Math.round(r.width)}x${Math.round(r.height)}] ${c.fontSize}`; }).join(' / '), q);
  for (const [id, far] of [['home', 0], ['law', 0], ['law', 3000], ['camera', 0]]) await step(`${id}-${far}`, async () => {
    const p = await open(id), n = `m5-${id}${far ? '-far' : ''}`; if (far) { await p.evaluate((y) => scrollTo(0, y), far); await p.waitForTimeout(300); await p.evaluate(() => scrollBy(0, -120)); await p.waitForTimeout(500); }
    await press(p, p.locator('.am-burger')); await p.waitForTimeout(900); await shot(p, n);
    say(`${n}|rows|${await box(p, '.am-mini-acts li')}`); say(`${n}|cards|${await box(p, '#am-mini .amv-list li')}`); say(`${n}|whole|${await box(p, '#am-mini')}`);
    const m = p.locator('#am-mini button:has-text("Load more")').first(); if (await m.count()) { await m.scrollIntoViewIfNeeded(); await press(p, m); await p.waitForTimeout(800); await shot(p, `${n}-more`); say(`${n}|after Load more|${await box(p, '#am-mini .amv-list li')}`); }
    await p.done();
  });
}
if (missing.size) say('files asked for and not in the site|' + [...missing].join(' '));
say('over'); await b.close(); srv.close();
