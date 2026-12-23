// One visit of one page at one width: what holds for every page, whatever it is about.
import { code } from './lib/reader.mjs';
import { inside } from './lib/site.mjs';
import { test, tests, pagesOf } from './lib/tests.mjs';

const MEASURE = code('../../pages/lib/measure.js'), LOOK = code('look.js');
const SAYS = {
  SIDEWAYS: (f) => `a part of the page runs ${f.by} points past the side of the window, so the page slides sideways`,
  OFFSCREEN: (f) => `words run ${f.by} points past the side of the window`,
  BOX: (f) => `a control or table stands ${f.by} points past the side of the window`,
  CUT: (f) => `words are cut by ${f.by} points`,
  OVER: (f) => `words are printed over other words, ${f.by} points of them`,
  BROKEN: (f) => `a word is broken over ${f.by} lines`,
  SPILL: (f) => `words run ${f.by} points out of their button`,
  EMPTY: () => 'an empty frame stands where a picture belongs',
  LOST: () => 'a picture did not load, so its place is empty',
  STRETCHED: (f) => `a picture is pulled out of its shape by ${f.by} percent`,
  'NO-ALT': () => 'a picture has no words for a reader who cannot see it, and is not marked as decoration',
  'NO-NAME': () => 'a screen reader has no name to say for this control or drawing',
  SKIPPED: () => 'a heading skips a level, so the outline a screen reader reads has a hole',
  'NO-H1': () => 'the page has no main heading',
  FAINT: (f) => `words are too pale to read well: contrast ${f.by} to 1, ${f.need} is needed (${f.colour})${f.more ? `, in ${f.more + 1} places` : ''}`,
  PURPLE: () => 'purple stands on the page',
  UNTESTED: () => 'a control that no test presses: write its test in Tests/site/pieces and name it in covers',
};
export const report = async (t, id, f) => t.fault(`${SAYS[f.kind](f)} [${f.where} "${f.words}"]`, { id, key: f.kind === 'FAINT' ? `FAINT ${f.where} ${f.colour}` : `${f.kind} ${f.where} "${f.words}"`, by: f.by, box: f.box });

// Three things stand where no eye meets them, and the measuring takes them out: the back of a card that has not been turned,
// the inside of a closed card on the front page, and a link far to the left that only the Tab key brings in. Words that run
// from the foot to the top (the closed cards again) are out too: measure.js reads lines that lie flat. measure.js passes over everything of the class am-hide, so they wear it while it looks.
export async function measure(t) {
  await t.rest();
  await t.p.evaluate(() => {
    for (const e of document.querySelectorAll('[aria-hidden=true],.col:not(.is-open) > .col-in > .panel,.c-text,a,.skip')) {
      const s = getComputedStyle(e);
      if (!e.classList.contains('am-hide') && (e.matches('.panel') || s.writingMode !== 'horizontal-tb' || s.backfaceVisibility === 'hidden' || (s.position === 'absolute' && e.getBoundingClientRect().right < -200))) { e.classList.add('am-hide'); e.setAttribute('data-site-hid', ''); }
    }
  });
  const r = await t.p.evaluate(MEASURE);
  await t.p.evaluate(() => document.querySelectorAll('[data-site-hid]').forEach((e) => { e.classList.remove('am-hide'); e.removeAttribute('data-site-hid'); }));
  return r;
}

// The layout as it stands now. Tests that open something measure again with it.
export async function layout(t, { id = 'site-layout', skip } = {}) {
  const r = await measure(t);
  t.did(id, r.texts);
  for (const f of r.faults) if (SAYS[f.kind] && !(skip && skip.has(f.kind + f.where + f.words))) await report(t, id, f);
  return new Set(r.faults.map((f) => f.kind + f.where + f.words));
}

// What looks like a fault and is the point of a figure: the white words of a hidden attack in Your Order Is on the Truck.
const BY_DESIGN = [['FAINT', '.hidden-line'], ['FAINT', '#fig-hidden-line > .hl-nw']];

const ALSO = ['site-layout', 'site-pictures', 'site-names', 'site-headings', 'site-contrast', 'site-colours', 'site-controls-known', 'site-way-back', 'site-link-tabs', 'site-anchors-live'];
test('site-loads', { pages: (s) => s.pages, also: ALSO }, async (t) => {
  await t.open();
  await t.readThrough();
  // A picture that waits for the reader may have been passed too fast: go back to each and give it time.
  const until = Date.now() + 25000;
  for (const i of await t.p.evaluate(() => [...document.images].map((e, k) => (e.complete && e.naturalWidth) || !e.checkVisibility() ? -1 : k).filter((k) => k >= 0).slice(0, 25)))
    if (Date.now() < until && await t.p.evaluate((k) => { const r = document.images[k].getBoundingClientRect(); document.images[k].scrollIntoView({ block: 'center', behavior: 'instant' }); return r.width > 1; }, i)) await t.until((k) => document.images[k].complete && document.images[k].naturalWidth, i, 4000);
  // Folded lists are opened first: a reader opens them, and their words are measured like the rest.
  await t.p.evaluate(() => document.querySelectorAll('details').forEach((d) => { d.open = true; }));
  await t.pause(250);
  await layout(t);

  const covered = tests.filter((x) => pagesOf(x, t.site).includes(t.page)).flatMap((x) => x.covers).join(',');
  const seen = await t.p.evaluate(`(${LOOK})(${JSON.stringify(covered)})`);
  // On a slow machine a picture can come later than the measuring. A reader who looks at its place sees it come: so go there
  // and wait. Only a picture that never comes is lost.
  const lost = seen.pictures.filter((f) => f.kind === 'LOST');
  for (const f of lost) {
    await t.p.evaluate((k) => document.images[k].scrollIntoView({ block: 'center', behavior: 'instant' }), f.index);
    f.came = await t.until((k) => document.images[k].complete && document.images[k].naturalWidth > 0, f.index, 12000);
  }
  seen.pictures = seen.pictures.filter((f) => !f.came);
  t.did('site-pictures', seen.images + 1); t.did('site-names', seen.named); t.did('site-headings'); t.did('site-contrast', seen.texts); t.did('site-colours'); t.did('site-controls-known');
  for (const [list, id] of [['pictures', 'site-pictures'], ['names', 'site-names'], ['headings', 'site-headings'], ['contrast', 'site-contrast'], ['colours', 'site-colours'], ['controls', 'site-controls-known']]) for (const f of seen[list]) if (!BY_DESIGN.some((x) => f.kind === x[0] && f.where.includes(x[1]))) await report(t, id, f);

  // ---- links: a way back, and the tab each opens in
  const links = await t.p.evaluate(() => [...document.querySelectorAll('a[href]')].map((a) => ({ href: a.getAttribute('href'), blank: a.target === '_blank', words: (a.getAttribute('aria-label') || a.textContent).replace(/\s+/g, ' ').trim().slice(0, 50),
    seen: a.checkVisibility(), nav: !!a.closest('.am-band,#am-mini,#site-menu,#site-menu-all,nav,footer,.backlink,.backnav,.backend,.endlink,.topnav'), share: !!a.closest('#share-panel') })));
  const home = t.page.startsWith('can-artificial-minds-feel/c0') ? 'can-artificial-minds-feel/can-artificial-minds-feel.html' : 'index.html';
  const back = links.filter((l) => l.seen && inside(l.href, t.page)?.file === home);
  t.did('site-way-back');
  if (t.page !== 'index.html') await t.expect(back.length, `the page has no visible link back to ${home === 'index.html' ? 'the front page' : 'its essay'}`, { id: 'site-way-back' });
  t.did('site-link-tabs', links.length);
  for (const l of links) {
    if (l.share || !l.seen) continue;
    const to = inside(l.href, t.page), outside = !to && /^https?:/.test(l.href), other = to && to.file !== t.page;
    if (l.seen && l.blank && /^\s*#/.test(l.href)) await t.fault(`a link to a place on the same page opens a second copy of the page [${l.words}]`, { id: 'site-link-tabs', shot: false });
    if (l.nav && l.blank && to && to.file === 'index.html') await t.fault(`the way back to the front page opens a second tab [${l.words}]`, { id: 'site-link-tabs', shot: false });
    if (outside && !l.blank) t.note(`a link to another site opens in the same tab: "${l.words}"`, 'site-link-tabs');
    if (other && !l.nav && !l.blank) t.note(`a link in the text to another page of the site opens in the same tab: "${l.words}"`, 'site-link-tabs');
    if (l.nav && l.blank && to) t.note(`a link in a menu, a list of parts or a foot opens a new tab: "${l.words}"`, 'site-link-tabs');
  }
  // Anchors that a script makes are not in the file, so the links inside the page are asked on the page itself.
  const dead = await t.p.evaluate(() => [...document.querySelectorAll('a[href^="#"]')].map((a) => a.getAttribute('href').slice(1)).filter((h) => h && !h.startsWith(':~:') && !document.getElementById(decodeURIComponent(h.split(':~:')[0])) && !document.getElementsByName(decodeURIComponent(h)).length));
  t.did('site-anchors-live');
  for (const h of new Set(dead)) await t.fault(`a link inside the page leads to #${h}, which is not on the page`, { id: 'site-anchors-live', shot: false });

  // ---- loading: errors, lost files, outside hosts
  t.did('site-loads');
  for (const x of new Set(t.trouble)) await t.fault(x, { shot: false });
  for (const x of new Set(t.outside.map((o) => o.host))) await t.fault(`the page asks an outside address for something: ${x}`, { shot: false });
  if (t.asked.length > 2) await t.fault(`the visit counter was asked ${t.asked.length} times on one visit`, { shot: false });
});

// The mark that shows where the keyboard is.
test('site-focus', { pages: (s) => s.pages, widths: [1280] }, async (t) => {
  await t.open(t.page, { calm: true });
  await t.key('Tab'); await t.key('Tab');              // the page now knows that the reader uses the keyboard
  const kinds = await t.p.evaluate(() => {
    const kinds = new Map();
    for (const e of document.querySelectorAll('a[href],button,summary,input,select,textarea,[tabindex="0"]')) {
      if (!e.checkVisibility({ visibilityProperty: true }) || e.disabled || e.closest('[aria-hidden=true],[inert]') || e.tabIndex < 0) continue;
      const r = e.getBoundingClientRect(); if (r.width < 2 || r.height < 2) continue;
      const k = e.tagName + '.' + (e.getAttribute('class') || '').split(/\s+/).slice(0, 2).join('.') + '<' + e.parentElement.tagName + '.' + (e.parentElement.getAttribute('class') || '').split(/\s+/)[0];
      if (!kinds.has(k)) { kinds.set(k, e); e.setAttribute('data-site-test', kinds.size); }
    }
    return [...kinds.keys()];
  });
  for (let i = 1; i <= kinds.length; i++) {
    const l = t.p.locator(`[data-site-test="${i}"]`);
    const look = () => l.evaluate((e) => { const f = (x, p) => { const s = getComputedStyle(x, p); return [s.outlineStyle !== 'none' && parseFloat(s.outlineWidth) ? s.outlineStyle + s.outlineWidth + s.outlineColor + s.outlineOffset : 'no ring', s.boxShadow, s.backgroundColor, s.backgroundImage, s.backgroundSize, parseFloat(s.borderTopWidth) + parseFloat(s.borderBottomWidth) ? s.borderColor + s.borderBottomWidth : '', s.textDecorationLine !== 'none' ? s.textDecorationLine + s.textDecorationColor : '', s.color, s.opacity, s.stroke].join('|'); };
      return [e, e.parentElement, ...[...e.querySelectorAll('*')].slice(0, 30)].map((x) => f(x) + f(x, '::before') + f(x, '::after')).join('\n'); });
    if (!await l.isVisible().catch(() => false)) continue;
    await l.evaluate((e) => { document.activeElement?.blur(); e.scrollIntoView({ block: 'center', behavior: 'instant' }); document.documentElement.removeAttribute('data-ptr'); });
    const rest = await look();
    await l.evaluate((e) => { document.documentElement.removeAttribute('data-ptr'); e.focus({ preventScroll: true }); });
    const here = await l.evaluate((e) => document.activeElement === e || e.contains(document.activeElement));
    await t.pause(30);
    if (here && await look() === rest) { await t.pause(250); if (await look() === rest) await t.fault(`a reader who moves with the Tab key cannot see that this control is reached: ${(await l.evaluate((e) => (e.getAttribute('aria-label') || e.textContent || e.id).replace(/\s+/g, ' ').trim())).slice(0, 50)} [${kinds[i - 1]}]`, { key: 'NO-FOCUS ' + kinds[i - 1] }); }
    t.did();
  }
});

// With scripts off every page still shows its own text, in order, with a way back.
test('site-scripts-off', { pages: (s) => s.pages, widths: [375, 1280] }, async (t) => {
  // Each heading, sentence and list line of the page, with whether a reader can see it.
  const read = () => t.p.evaluate(() => {
    const out = [];
    for (const e of document.body.querySelectorAll('h1,h2,h3,h4,p,li,figcaption,dt,dd,blockquote,td,th,summary')) {
      if (e.closest('script,template,[popover],#share-panel,[aria-hidden=true],.am-band') || e.querySelector('p,li,h2,h3')) continue;
      const w = e.textContent.replace(/[\s\u00a0]+/g, ' ').trim(), r = e.getBoundingClientRect();
      const d = e.closest('details:not([open])'), folded = d && !e.closest('summary');
      if (w.length > 1) out.push([w, folded ? d.querySelector('summary').checkVisibility() : e.checkVisibility({ opacityProperty: true, visibilityProperty: true }) && r.width > 2 && r.height > 2, /^H/.test(e.tagName)]);
    }
    return out;
  });
  await t.open(t.page);
  await t.readThrough();
  const on = await read();
  await t.open(t.page, { scripts: false });
  const off = await read(), shown = new Set(off.filter((x) => x[1]).map((x) => x[0]));
  const inFile = new Set(off.map((x) => x[0]));
  await t.expect(off.some((x) => x[1] && x[2]), 'with scripts off the page shows no heading');
  const all = off.reduce((n, x) => n + (x[1] ? x[0].length : 0), 0);
  await t.expect(all > 100 || await t.p.locator('noscript').count(), `with scripts off the page shows ${all} letters and no word on why`);
  // Short lines that go are the words of buttons that are not there ("0 of 10 chosen"): told, no fault. A heading or a sentence is.
  const gone = on.filter((x) => x[1] && inFile.has(x[0]) && !shown.has(x[0])), lost = gone.filter((x) => x[2] || x[0].length > 90);
  if (gone.length > lost.length) t.note(`with scripts off ${gone.length - lost.length} short line(s) about buttons are hidden, the first: "${gone.find((x) => !lost.includes(x))[0].slice(0, 70)}"`);
  if (lost.length) await t.fault(`with scripts off ${lost.length} piece(s) of the page's text stay hidden, the first: "${lost[0][0].slice(0, 80)}"`, { key: `OFF-HIDDEN "${lost[0][0].slice(0, 50)}"`, by: lost.length });
  const never = off.filter((x) => !x[1] && x[0].length > 60 && !gone.some((y) => y[0] === x[0]));
  if (never.length) t.note(`with scripts off ${never.length} longer piece(s) of text wait for a press that cannot come, the first: "${never[0][0].slice(0, 80)}"`);
  const heads = (list, other) => list.filter((x) => x[2] && x[1] && other.some((y) => y[2] && y[1] && y[0] === x[0])).map((x) => x[0]).join('\n');
  await t.expect(heads(on, off) === heads(off, on), 'with scripts off the headings stand in another order');
  if (t.page !== 'index.html') await t.expect(await t.p.evaluate((h) => [...document.querySelectorAll('a[href]')].some((a) => a.checkVisibility() && (new URL(a.href).pathname.endsWith(h) || new URL(a.href).pathname === '/')), t.page.startsWith('can-artificial-minds-feel/c0') ? '/can-artificial-minds-feel.html' : '/index.html'), 'with scripts off the page has no way back');
  if (await t.p.evaluate(() => document.documentElement.scrollWidth > innerWidth + 1)) await t.fault('with scripts off the page slides sideways');
  t.did();
});
