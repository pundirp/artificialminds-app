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

test('site-menu', { pages: has('id="am-mini"'), covers: ['.am-band button', '#am-mini button', '#share-panel button', '#share-panel input'] }, async (t) => {
  await t.open();
  await t.p.evaluate(() => scrollTo({ top: 900, behavior: 'instant' })); await t.pause(200);
  await openMenu(t);
  const rows = await t.p.evaluate((m) => [...document.querySelectorAll(m + ' a[href]')].map((a) => { const r = a.getBoundingClientRect(); return { href: a.getAttribute('href'), words: a.textContent.replace(/\s+/g, ' ').trim(), here: a.getAttribute('aria-current'), foot: !!a.closest('.am-mini-foot'), seen: a.checkVisibility() && r.width > 10 && r.height > 10, right: r.right, left: r.left }; }), MENU);
  await t.expect(rows.length >= 13, `the menu shows ${rows.length} rows, twelve articles and the site map are expected`);
  for (const r of rows) {
    const to = inside(r.href, t.page), words = r.words.replace(/^\d+\s*/, ''), head = t.facts.pages[to?.file]?.heading || '';
    // The words of a row and the page it opens are the same piece.
    const foot = [[/site map/i, 'site-map/site-map.html'], [/^about/i, 'about/about.html'], [/^home/i, 'index.html'], [/privacy/i, 'privacy/privacy.html'], [/app support/i, 'app/app-support.html'], [/search/i, 'site-map/site-map.html']].find(([x]) => r.foot && x.test(words));
    await t.expect(foot ? to?.file === foot[1] : t.starts(words, head) || t.starts(head, words), `the menu row "${words}" leads to "${head || r.href}"`);
    await t.expect(to && t.site.files.has(to.file), `the menu row "${r.words}" leads to a page that is not there: ${r.href}`);
    await t.expect(r.seen && r.left >= -1 && r.right <= t.width + 1, `the menu row "${r.words}" cannot be seen in full`);
    if (to && to.file === t.page && r.foot) { if (!r.here) t.ask(`the row "${r.words}" at the foot of the menu is not marked as the page the reader is on, and the rows of the articles are: is that meant?`); }
    else if (to && to.file === t.page) await t.expect(r.here === 'page', `the menu does not mark the page the reader is on ("${r.words}")`);
    else await t.expect(!r.here, `the menu marks "${r.words}" as the page the reader is on, and it is not`);
  }
  await t.expect(async () => await burger(t).getAttribute('aria-expanded') === 'true', 'a screen reader is not told that the menu is open');
  await t.key('Escape');
  await t.expect(async () => await shut(t), 'Escape does not close the menu');
  await openMenu(t);
  // A press outside: the first place that is neither the menu nor the bar.
  const free = await t.p.evaluate((m) => { for (let y = innerHeight - 12; y > 90; y -= 20) for (let x = 12; x < innerWidth; x += 24) { const e = document.elementFromPoint(x, y); if (!e || !e.closest(m + ',.am-band')) return { x, y }; } return null; }, MENU);
  if (free) { await t.tapAt(free.x, free.y); await t.expect(async () => await shut(t), 'a press outside the menu does not close it'); await t.expect(t.p.url().startsWith(t.base + encodeURI(t.page)), 'a press outside the menu followed a link that lay under it'); }
  else { await t.press(burger(t)); await t.expect(async () => await shut(t), 'the Close button does not close the menu, which fills the window'); }
  // One row is followed to its page. Each page takes the next row, and the front page takes them all once, so every row is pressed.
  const turn = t.site.pages.indexOf(t.page) + Object.values([375, 768, 1280]).indexOf(t.width) * 5;
  // The front page takes a third of the rows in each browser, so the three together press them all.
  const third = { webkit: 0, chromium: 1, firefox: 2 }[t.engine];
  const list = t.page === 'index.html' && t.width === 1280 && !t.quick ? rows.map((_, i) => i).filter((i) => i % 3 === third) : [turn % rows.length];
  for (const i of list) {
    const to = inside(rows[i].href, t.page);
    if (!to || to.file === t.page) continue;
    if (list.length > 1 && i !== list[0]) { await t.arrived(); await t.p.goto(t.base + t.page, { waitUntil: 'load' }); await t.pause(200); }
    await openMenu(t);
    const p = await t.follow(() => t.press(t.p.locator(MENU + ' a[href]').nth(i)), to.file);
    if (await t.expect(p, `the menu row "${rows[i].words}" was pressed and its page did not open`)) {
      await t.expect(p === t.p, `the menu row "${rows[i].words}" opens a second tab`);
      const h = await p.locator('h1').first().innerText().catch(() => ''), words = rows[i].words.replace(/^\d+\s*/, '');
      if (!rows[i].foot) await t.expect(t.starts(words, h) || t.starts(h, words), `the menu row "${words}" was pressed and "${h}" opens`);
    }
  }
  t.did();
});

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
  await t.key('Enter'); await open(t); await t.pause(120);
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

test('site-share', { pages: has('id="share-panel"'), covers: ['.sp-endbtn'] }, async (t) => {
  await t.open();
  // A copy of the clipboard's door that writes down what is copied: the browsers differ in who may read the real one.
  await t.p.evaluate(() => { try { Object.defineProperty(navigator, 'clipboard', { configurable: true, value: { writeText: (x) => { window.siteTestCopied = x; return Promise.resolve(); } } }); } catch (e) {} });
  const canon = await t.p.evaluate(() => document.querySelector('link[rel=canonical]')?.href);
  const isOpen = () => t.until(() => document.getElementById('share-panel').matches(':popover-open'), null, 3000), isShut = () => t.until(() => !document.getElementById('share-panel').matches(':popover-open'), null, 3000);
  const doors = [];
  if (await t.p.locator('.am-band-share').count()) doors.push('.am-band-share');
  if (await t.p.locator('.sp-endbtn').count()) doors.push('.sp-endbtn');
  if (!await t.expect(doors.length, 'the page holds a share card and no button that opens it')) return;
  for (const door of doors) {
    if (door === '.am-band-share') await t.band();
    await t.press(door);
    if (!await t.expect(async () => await isOpen(), 'the share button opens nothing')) continue;
    const box = await t.still('#share-panel');
    await t.expect(box.x >= -1 && box.x + box.width <= t.width + 1 && box.y >= -1 && box.y + box.height <= t.p.viewportSize().height + 1, 'the share card stands partly outside the window');
    await t.press('#share-panel .sp-copy');
    await t.expect(async () => await t.until(() => /copied/i.test(document.querySelector('#share-panel .sp-status').textContent), null, 3000), 'Copy link says nothing after it is pressed');
    await t.expect(async () => await t.p.evaluate(() => window.siteTestCopied) === canon, "Copy link does not copy this page's address");
    await t.key('Escape');
    await t.expect(async () => await isShut(), 'Escape does not close the share card');
  }
  const rows = await t.p.evaluate(() => [...document.querySelectorAll('#share-panel a')].map((a) => ({ words: a.textContent.trim(), href: decodeURIComponent(a.href), blank: a.target })));
  for (const r of rows) await t.expect(r.href.includes(canon), `sharing by ${r.words} does not carry this page's address`);
  const file = inside(canon, t.page);
  await t.expect(file && file.file === t.page, `the page gives another page as its own address: ${file && file.file}`);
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
  await t.expect(there, `the first result for "${word}" opens ${to.file} and not at its sentence, "${line.trim().slice(0, 60)}"`, { key: key || `NOT-THERE ${to.file} "${line.trim().slice(0, 40)}"` });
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
test('site-search-field', { pages: ['site-map/site-map.html'], covers: ['.ams-open', '.ams-x', '.ams-clear', '#ams-q', '.ams-more'] }, async (t) => {
  await t.open();
  await t.press('.ams-open');
  if (!await t.expect(async () => await t.sees('#ams-q'), 'Search on the site map opens no field')) return;
  await t.type('#ams-q', 'the'); await t.pause(700);
  await t.press('.ams-clear');
  await t.expect(async () => await t.p.locator('#ams-q').inputValue() === '', 'Clear leaves the typed word in the field');
  const nobody = 'qzxvkjw';
  await typeSearch(t, nobody);
  await t.expect(async () => await t.until(() => /Nothing on Artificial Minds has this word/.test(document.body.innerText), null, 5000), `a word that nobody wrote ("${nobody}") gets no answer that says so`);
  await t.expect(async () => await t.p.locator('.ams-results a:visible').count() === 0, 'a word that nobody wrote shows results');
  await t.press('.ams-clear');
  await typeSearch(t, 'transformer');
  const more = t.p.locator('.ams-more:visible').first();
  if (await t.expect(async () => await t.sees(more), '"transformer" shows no button for the rest of its results')) {
    const n = await t.p.locator('.ams-results a:visible').count();
    await t.press(more);
    await t.expect(async () => await t.p.locator('.ams-results a:visible').count() > n, 'Show more under the search results shows nothing more');
  }
  await layout(t, { id: 'site-search-field' });
  await t.pause(700); await t.top();
  await t.press('.ams-x');
  await t.expect(async () => await t.gone('#ams-q') && await t.sees('#p1'), 'Close search does not bring the site map back');
  t.did();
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
test('site-appendix', { pages: has('data-apx2-part'), covers: ['.apx2-rowbtn', '.apx2-back', '.apx2-bback', '.apx2-xb'] }, async (t) => {
  await t.open();
  const n = await t.p.locator('.apx2-rowbtn').count();
  await t.expect(n > 0, 'the appendix shows no parts');
  const before = new Set((await measure(t)).faults.map((f) => f.kind + f.where + f.words));
  // What each part holds, by the file: the words after its heading, up to the next part.
  const flat = (x) => x.normalize('NFKC').toLowerCase().replace(/[^\p{L}\p{N}]+/gu, ''), source = parts(t.site.text(t.page)).markup, at = [...source.matchAll(/<(\w+)[^>]*data-apx2-part="([^"]+)"[^>]*>([\s\S]*?)<\/\1>/g)];
  const held = at.map((m, i) => ({ name: flat(plain(m[3])), words: flat(plain(source.slice(m.index + m[0].length, at[i + 1]?.index ?? m.index + 60000).replace(/<svg[\s\S]*?<\/svg>|<figure[\s\S]*?<\/figure>/g, '').match(/<(?:p|li|dd|td)\b[^>]*>([\s\S]*?)<\/(?:p|li|dd|td)>/)?.[1] || '')).slice(0, 50) }));
  await t.expect(held.length === n, `the file holds ${held.length} parts of the appendix and ${n} show`);
  for (let i = 0; i < n; i++) {
    const row = t.p.locator('.apx2-rowbtn').nth(i), name = await t.words(row);
    await t.expect(flat(name).includes(held[i]?.name.slice(0, 40)), `line ${i + 1} of the appendix reads "${name}", and the part is another`);
    const height = await t.p.evaluate(() => document.documentElement.scrollHeight);
    await t.press(row, { calm: 550 });
    await t.expect(async () => await row.getAttribute('aria-expanded') === 'true' && await t.p.evaluate(() => document.documentElement.scrollHeight) > height + 60, `the appendix part "${name}" was pressed and does not open`);
    if (held[i]?.words) await t.expect(() => t.p.evaluate(([want]) => { const f = (x) => x.normalize('NFKC').toLowerCase().replace(/[^\p{L}\p{N}]+/gu, ''); return [...document.querySelectorAll('p,li,dd,td')].some((e) => e.checkVisibility() && f(e.textContent).startsWith(want.slice(0, 40))); }, [held[i].words]), `the appendix part "${name}" was opened and its own words do not show`);
    if (i === n - 1) await layout(t, { id: 'site-appendix', skip: before });
    if (i % 2) await t.key('Escape', 550); else { await t.press(row, { calm: 550 }); }
    await t.expect(async () => await row.getAttribute('aria-expanded') === 'false', `the open appendix part "${name}" does not close ${i % 2 ? 'with Escape' : 'when its line is pressed again'}`);
  }
  // Far down in a long part a slim bar keeps its name and its X in sight.
  const long = t.p.locator('.apx2-rowbtn').last();
  await t.press(long, { calm: 550 });
  await t.p.evaluate(() => scrollBy({ top: innerHeight * 1.2, behavior: 'instant' })); await t.pause(300);
  if (await t.p.locator('.apx2-xb').isVisible()) { await t.press('.apx2-xb', { calm: 550 }); await t.expect(async () => await long.getAttribute('aria-expanded') === 'false', 'the X on the slim bar does not close the appendix part'); }
  t.did();
});
test('site-more-articles', { pages: has('class="cr-load"'), covers: ['.cr-load'] }, async (t) => {
  await t.open();
  const rows = t.p.locator('.cr-row a:visible'), n = await rows.count();
  await t.press('.cr-load', { calm: 400 });
  await t.expect(async () => await rows.count() > n, 'Load more shows no more articles');
  for (const [w, h] of await t.p.evaluate(() => [...document.querySelectorAll('.cr-row a')].map((a) => [(a.querySelector('[class*=title],[class*=-t],h3,b') || a).textContent.replace(/\s+/g, ' ').trim(), a.getAttribute('href')]))) { const file = inside(h, t.page)?.file, title = t.facts.articles[file]?.title || '', f = (x) => x.normalize('NFKC').toLowerCase().replace(/[^\p{L}\p{N}]+/gu, ''); await t.expect(title && (f(w).includes(f(title).slice(0, 14)) || f(w).includes(f(t.facts.pages[file].heading).slice(0, 14))), `an article to read next reads "${w.slice(0, 60)}" and leads to "${title || h}"`); }
  const hrefs = await t.p.evaluate(() => [...document.querySelectorAll('.cr-row a')].map((a) => a.getAttribute('href')));
  for (const h of hrefs) { const to = inside(h, t.page); await t.expect(to && t.site.files.has(to.file) && to.file !== t.page, `an article to read next leads nowhere or to this same page: ${h}`); }
  const last = inside(await rows.last().getAttribute('href'), t.page).file;
  await t.expect(await t.follow(() => t.press(rows.last()), last), 'an article to read next was pressed and did not open');
  t.did();
});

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
