// The parts that many pages share: the bar with Menu, the share card, the search, the appendix, Load more, the pages that
// lead on, and the page for a wrong address.
import { inside, parts, plain, words } from './lib/site.mjs';
import { test } from './lib/tests.mjs';
import { layout, measure } from './visit.mjs';

const has = (words) => (s) => s.pages.filter((p) => s.text(p).includes(words));
const MENU = '#am-mini', open = (t) => t.until(() => document.getElementById('am-mini')?.matches(':popover-open'));
const shut = (t) => t.until(() => !document.getElementById('am-mini')?.matches(':popover-open'));
const burger = (t) => t.p.getByRole('button', { name: /^(Menu|Close menu)$/ }).first();

async function openMenu(t) {
  await t.band();
  await t.press(burger(t));
  if (!await open(t)) throw new Error('the Menu button was pressed and no menu opened');
  // It unrolls. Until that is over a place that the menu will cover looks free, and a press there falls on the menu.
  await t.expect(async () => t.until(() => !document.getElementById('am-mini').getAnimations({ subtree: true }).some((a) => a.playState === 'running')), 'the menu does not come to rest after it opened');
  await t.pause(250);
}


test('site-menu-keys', { pages: has('id="am-mini"'), widths: [1280, 375] }, async (t) => {
  await t.open();
  // Tab from the top of the page to the Menu button, as a reader without a mouse does.
  let got = false;
  for (let i = 0; i < 14 && !got; i++) { await t.key('Tab', 60); got = await t.p.evaluate(() => !!document.activeElement?.closest('.am-burger')); }
  if (!got && t.engine === 'webkit') { await t.p.locator('.am-burger').focus(); got = true; t.note('WebKit here steps over some links with Tab, as Safari does by default; the button was reached by focus'); }
  if (!await t.expect(got, 'the Tab key does not reach the Menu button')) return;
  await t.key('Enter');
  if (!await t.expect(async () => await open(t), 'Enter on the Menu button does not open the menu')) return;
  await t.expect(async () => await t.p.evaluate(() => !!document.activeElement?.closest('#am-mini')), 'the menu opened from the keyboard and the keyboard stayed behind on the page');
  await t.key('Escape');
  await t.expect(async () => await shut(t), 'Escape does not close the menu that the keyboard opened');
  await t.expect(async () => await t.p.evaluate(() => !!document.activeElement?.closest('.am-burger')), 'after Escape the keyboard is lost: it is not back on the Menu button');
  // While it unrolls the menu takes no press: a reader waits until it is there.
  await t.key('Enter'); await open(t); await t.rest(); await t.pause(900);
  let file = '';
  if (!await t.expect(async () => (file = await t.p.evaluate(() => document.activeElement?.closest('#am-mini a')?.href || '')), 'the menu opened a second time from the keyboard has no row under the keyboard')) return;
  const to = inside(file.replace(t.base, '/'), 'index.html');
  if (to.file !== t.page) await t.expect(await t.follow(() => t.key('Enter'), to.file), 'Enter on a menu row does not open its page');
  t.did();
});

// The magnifying glass in the bar: in the shared part of every page it must lead to the open search.
test('site-bar', { pages: has('class="am-band"') }, async (t) => {
  await t.open();
  const tall = await t.p.evaluate(() => document.documentElement.scrollHeight - innerHeight);
  if (tall > 700) {
    for (let i = 0; i < 8; i++) { await t.p.evaluate(() => scrollBy({ top: 70, behavior: 'instant' })); await t.pause(40); }
    await t.expect(async () => await t.until(() => document.querySelector('.am-band').getBoundingClientRect().bottom <= 2, null, 2500), 'the bar at the top stays over the words while the reader scrolls down');
    await t.band();
  }
  const glass = await t.p.evaluate(() => [...document.querySelectorAll('a[aria-label="Search the site"]')].map((a) => a.getAttribute('href')));
  await t.expect(glass.length && glass.every((h) => { const to = inside(h, t.page); return to && to.file === 'site-map/site-map.html' && to.hash === 'search'; }), `the search sign in the bar leads to ${glass.join(', ') || 'nothing'}, and not to the open search`);
  const home = t.p.locator('.am-band-home');
  if (t.page === 'index.html') { await t.press(home); await t.expect(async () => await t.until(() => scrollY < 3, null, 3000), 'the name at the top of the front page does not bring the reader back to the top'); }
  else await t.expect(await t.follow(() => t.press(home), 'index.html'), 'the name at the top of the page does not lead to the front page');
  t.did();
});


// ---- search
// Three words a reader could type, taken from the site's own index: each stands in the text of only a few pages.
function searchWords(site) {
  const index = JSON.parse(site.text('search-index.json')), count = new Map();
  for (const p of index.pieces) if (site.pages.includes(p.u) && p.k !== 'pictures' && p.u !== '404.html') for (const w of new Set(p.s.flatMap((s) => s[0].toLowerCase().match(/\b[a-z]{8,12}\b/g) || []))) { const e = count.get(w) || new Set(); e.add(p.u); count.set(w, e); }
  // Not the words of the canon's book titles: those lead to the head of a list, which has a line of its own below.
  const titles = new Set(index.pieces.filter((p) => p.u.startsWith('AI-future-canon/')).flatMap((p) => p.h.flatMap((h) => h[0].toLowerCase().match(/[a-z]{4,}/g) || [])));
  const near = (w) => [...titles].some((x) => x.slice(0, 5) === w.slice(0, 5));
  const good = [...count].filter(([w, p]) => p.size >= 2 && p.size <= 4 && !near(w)).map(([w]) => w).sort();
  return [.2, .5, .8].map((x) => good[Math.floor(good.length * x)]);
}
async function typeSearch(t, word) {
  const box = t.p.locator('#ams-q');
  if (!await t.expect(async () => await t.sees(box), 'the search field is not on the page')) return null;
  await t.type(box, word);
  const ready = await t.until(() => { const r = document.querySelector('.ams-results'); return r && (r.querySelectorAll('a').length || /Nothing on|could not load/.test(document.querySelector('.ams-note')?.textContent + r.textContent)); }, null, 9000);
  await t.pause(650);              // the search waits for a pause in the typing before it settles
  return ready;
}
const search = async (t, word, key) => {
  if (!await t.expect(async () => await typeSearch(t, word), `"${word}" was typed and the search shows neither results nor a word`)) return;
  const first = t.p.locator('.ams-results a.ams-line:visible, .ams-results a.ams-ch-hit:visible').first();
  if (!await t.expect(async () => await t.sees(first), `"${word}" stands on the site and the search finds no line with it`)) return;
  await t.expect(async () => (await t.words('.ams-results')).toLowerCase().includes(word), `the results for "${word}" do not show the word`);
  await t.expect(async () => /result/.test(await t.words('.ams-count').catch(() => '')) || await t.p.locator('.ams-count').count() === 0, 'the search does not say how many results it found');
  // The page that the line leads to holds the word, by its file. The search finds "institutions" for "institute" as well.
  const file = inside((await first.getAttribute('href')).replace(t.base, '/'), t.page)?.file;
  await t.expect(file && t.site.files.has(file) && (words(t.site.text(file)) + (file.startsWith('stillpoint/') ? t.site.text('stillpoint/data.js') : '')).toLowerCase().includes(word.slice(0, Math.max(6, word.length - 3))), `the first result for "${word}" leads to ${file}, and the word does not stand there`);
  // What the reader reads in the line that is pressed: that sentence, or its part between the dots, must be in the window after.
  const line = (await first.evaluate((e) => e.textContent)).split('\u2026').sort((x, y) => y.length - x.length)[0];
  const href = await first.getAttribute('href'), to = inside(href.replace(t.base, '/'), t.page);
  const p = await t.follow(() => t.press(first), to.file);
  if (!await t.expect(p, `the first result for "${word}" was pressed and its page did not open`)) return;
  await p.waitForLoadState('load').catch(() => {});
  const there = await p.waitForFunction((want) => {
    const flat = (x) => x.normalize('NFKD').replace(/[^\p{L}\p{N}]+/gu, '').toLowerCase(), w = flat(want).slice(0, 60);
    return [...document.querySelectorAll('h1,h2,h3,h4,p,li,figcaption,td,dd,dt,blockquote,cite,span,div')].some((e) => { const r = e.getBoundingClientRect(); return r.height && r.height < innerHeight * 3 && r.bottom > 0 && r.top < innerHeight && e.checkVisibility() && flat(e.textContent).includes(w); });
  }, line, { timeout: 6000, polling: 150 }).then(() => true, () => false);
  // Where the reader comes out instead: a known fault is known for that place alone.
  const at = there ? '' : await p.evaluate(() => { let best = 'the top'; for (const h of document.querySelectorAll('h1,h2,h3')) { const r = h.getBoundingClientRect(); if (r.height && r.top < innerHeight * .4 && h.checkVisibility()) best = h.textContent.replace(/\s+/g, ' ').trim(); } return best; });
  await t.expect(there, `the first result for "${word}" opens ${to.file} at "${at.slice(0, 60)}" and not at its sentence, "${line.trim().slice(0, 60)}"`, { key: key ? `${key} comes out at ${to.file}${to.hash ? '#' + to.hash.split(':~:')[0] : ''} "${at.slice(0, 60)}"` : `NOT-THERE ${to.file} "${line.trim().slice(0, 40)}"` });
};
test('site-search', { pages: ['index.html'], covers: ['#am-search button', '#am-search input'] }, async (t) => {
  const list = searchWords(t.site);
  for (const w of t.quick ? list.slice(1, 2) : list) {
    await t.open('about/about.html'); await t.band();
    const p = await t.follow(() => t.press(t.p.getByRole('link', { name: 'Search the site' }).first()), 'site-map/site-map.html');
    if (!await t.expect(p, 'the search sign in the bar does not lead to the search')) return;
    t.p = p;
    await search(t, w);
    t.did();
  }
  // A book by its title: the reader should come out at that book.
  await t.open('site-map/site-map.html#search');
  await search(t, 'computer power and human reason', 'BOOK-TITLE');
});
test('site-wrong-address', { pages: ['404.html'], covers: ['#ams-q', '.ams-clear'] }, async (t) => {
  await t.open('no/such/page.html');
  t.excuse(/no\/such|404/);
  await t.expect(async () => await t.sees('h1,h2') && (await t.words('body')).length > 80, 'a wrong address shows no page that says so');
  await t.expect(await t.follow(() => t.press(t.p.locator('a[href]:visible').filter({ hasNot: t.p.locator('[href^="#"]') }).last()), 'index.html').then((p) => p || t.p.url() !== t.base + 'no/such/page.html'), 'at a wrong address no link leads on');
  await t.open('no/such/page.html');
  await search(t, searchWords(t.site)[1]);
  t.did();
});

// ---- the appendix, and the rows at an essay's end

// ---- the old addresses
test('site-redirects', { pages: ['index.html'], widths: [1280] }, async (t) => {
  for (const f of t.site.redirects) {
    const said = inside(/url=([^"'>]+)/i.exec(t.site.text(f))?.[1] || '', f);
    await t.open('about/about.html');
    await t.arrived(); await t.p.goto(t.base + f, { waitUntil: 'commit' }).catch(() => {});
    const ok = said && t.site.files.has(said.file) && await t.p.waitForURL((u) => u.href.startsWith(t.base + encodeURI(said.file)), { timeout: 6000 }).then(() => true, () => false);
    await t.expect(ok, `the old address ${f} does not lead to ${said && said.file}`, { page: f });
    t.did();
  }
});
