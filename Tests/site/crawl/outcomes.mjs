// Every page is walked as a curious reader would: Chrome's engine as a computer, Safari's as a phone (walk.mjs). What each act shows
// is judged twice: by rules that need no memory, and against the walk of the same page as it was before the change.
import { createHash } from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { COMPUTER, PHONE, test } from '../lib/tests.mjs';
import { inside, parts, serve, signOf, tags } from '../lib/site.mjs';
import { compare } from './compare.mjs';
import { hintsFor, THREE } from './pages.mjs';
import { EYES, Walk } from './walk.mjs';

// A finished walk is kept under the sum of everything the page uses and of the walk's own files: the same page is never walked twice,
// and a run that was cut off loses one page.
const OWN = createHash('sha256'); for (const f of ['clock.js', 'eyes.js', 'diff.js', 'walk.mjs', 'pages.mjs', 'checks.mjs', 'stats-data.json', 'words.mjs', '../lib/reader.mjs', '../lib/facts.mjs', '../lib/site.mjs', '../files-more.mjs', '../fixed.json', '../../pages/package-lock.json']) OWN.update(fs.readFileSync(new URL(f, import.meta.url)));
const own = OWN.digest('hex').slice(0, 8);
export const nameOf = (site, page, engine, width) => `${page.replace(/\.html$/, '').replaceAll('/', '--')}-${engine}-${width}-${signOf(site, page)}-${own}.json`;
async function walked(t, site, base) {
  const name = nameOf(site, t.page, t.engine, t.width), kept = path.join(t.walks, name), used = path.join(t.out, 'walks', name), put = (f, w) => { fs.mkdirSync(path.dirname(f), { recursive: true }); fs.writeFileSync(f + '.part', JSON.stringify(w)); fs.renameSync(f + '.part', f); };
  if (fs.existsSync(kept)) { const w = JSON.parse(fs.readFileSync(kept, 'utf8')); if (kept !== used) put(used, w); return w; }
  const r = base === t.base ? t : t.twin(site, base);
  const w = await new Walk(r).all(); if (r !== t) await r.close();
  if (r.broke) { t.broke = true; return w; }          // a walk that lost a file to the browser itself is not kept
  put(kept, w); if (kept !== used) put(used, w);
  return w;
}
let old = null;                  // the site as it was, given out beside the new one while it is needed
export const closeOld = () => old?.then((o) => o.close());

// Where something must open over the page and be read. On any other page nothing need open; what does open is read all the same.
const FEEL = 'can-artificial-minds-feel/', OPENS = [...THREE, 'AI-future-canon/ai-future-canon.html', 'stillpoint/collection.html', 'artificial-mind-of-your-own/a-talking-machine-of-your-own.html', 'artificial-minds-and-the-law/artificial-minds-and-the-law.html at 375'];
const SECONDS = [[/likely/, 480, 230], [/truck/, 290, 150], [/folding/, 200, 75], [/collection|toddler/, 180, 70], [/law/, 120, 155], [/lora|attention/, 140, 65], [/canon/, 80, 70], [/^index/, 25, 100], [/talking/, 65, 35]];       // the long ones as a phone and as a computer, on GitHub's machines, to share them out
test('site-outcomes', { pages: (s) => s.pages, on: [COMPUTER, PHONE], also: ['site-reach', 'site-cross', 'site-fits'], must: { 'site-fits': OPENS }, limit: 1300000, weight: (page, width) => SECONDS.find(([re]) => re.test(page))?.[width === 375 ? 1 : 2] || 30 }, async (t) => {
  // The page as it was, side by side with the page as it is.
  const other = t.old?.pages.includes(t.page) && signOf(t.old, t.page) !== signOf(t.site, t.page); if (other) old ||= serve(t.old);
  const [w, was] = await Promise.all([walked(t, t.site, t.base), other && old.then((o) => walked(t, t.old, o.base))]);
  const told = async (list, id, key) => { for (const r of list.slice(0, 12)) await t.fault(`${r.what}: ${r.says}`, { id, key: `${key} ${r.what} ${r.says}`.slice(0, 300), shot: false }); if (list.length > 12) await t.fault(`and ${list.length - 12} more like these`, { id, key: key + ' more', shot: false }); };
  t.did('site-outcomes', w.acts.length); t.did('site-reach', w.found); t.did('site-cross', w.acts.length); t.did('site-fits', w.read); t.did('site-hidden-text', w.acts.length);
  await told(w.not.filter((n) => !n.known).map((n) => ({ what: `the walk found ${n.what} and could not use it`, says: n.why })), 'site-reach', 'REACH');
  if (w.lays && !w.read) await t.fault(`${w.lays} times something lay open over the page, and the walk read no word of it`, { id: 'site-fits', key: 'FITS never', shot: false });
  // On these three pages the walk opens the menu and Share: both lie over the page.
  for (const [box, name] of [['#am-mini', 'the menu'], ['#share-panel', 'Share']]) if (THREE.includes(t.page) && !w.opened.includes(box)) await t.fault(`the walk opens ${name} on this page, and never read a word of it (${box}; it read ${w.opened.join(', ') || 'nothing'})`, { id: 'site-fits', key: `LAYS ${name} never`, shot: false });
  // A rule that never met its part of the page has judged nothing, however long the walk was.
  for (const part of hintsFor(t.page).check?.parts || []) if (!w.saw.includes(part)) await t.fault(`the rule for this page never met ${part}: it has another name, or if the page no longer has it, take it out of \`parts\` in crawl/checks.mjs`, { id: 'site-cross', key: `RULE never met ${part}`, shot: false });
  await told(w.rules, 'site-cross', 'CROSS'); await told(w.fits, 'site-fits', 'FITS');
  for (const u of w.unmet) await t.fault(`${u.letters} letters stand in the page and no act of a reader brings them out [${u.where} "${u.words.slice(0, 80)}"]`, { id: 'site-hidden-text', key: `NEVER ${u.where} "${u.words.slice(0, 40)}"`, shot: false });
  for (const n of w.notes) t.note(n, 'site-reach');
  // How many controls each line of `skip` leaves alone: run.mjs prints the sum over all pages.
  for (const x of w.not) if (x.known) { const k = (t.report.skips ||= {}); (k[x.why] ||= [0, []])[0]++; if (!k[x.why][1].includes(t.page)) k[x.why][1].push(t.page); }
  for (const x of w.trouble) if (!t.trouble.includes(x)) t.trouble.push(x);
  for (const o of w.outside) if (!t.outside.some((x) => x.host === o.host)) t.outside.push(o);
  const titles = t.facts.pages; if (was) for (const says of compare(was, w, (u) => titles[u]?.heading)) t.change(says);
});

// Where the site's links come out. Every address with a # that any page leads to is opened, and the reader must stand at the place it
// names, with that place in the window. An address of a picture that is not there leaves the reader in the collection.
export function addresses(site) {
  if (site.addresses) return site.addresses;
  const all = new Map(), add = (href, from) => { const to = inside(href, from); if (to && !to.broken && site.pages.includes(to.file) && to.hash) { if (!all.has(to.file)) all.set(to.file, new Set()); all.get(to.file).add(to.hash); } };
  for (const page of [...site.pages, ...site.redirects]) for (const { tag, a } of tags(parts(site.text(page)).markup)) if (tag === 'a' && a.href) add(a.href, page);
  return site.addresses = all;
}
const GALLERY = 'stillpoint/collection.html';
test('site-landings', { pages: (s) => [...new Set([...addresses(s).keys(), GALLERY])], limit: 600000, weight: () => 40 }, async (t) => {
  const pictures = Object.keys(t.facts.pictures), more = t.page === GALLERY ? [pictures[4], pictures[pictures.length >> 1], pictures.at(-1)] : [], list = [...new Set([...(addresses(t.site).get(t.page) || []), ...more])].sort();
  t.before = EYES + '\nwindow.siteClock.drawing = false;';
  await t.open(t.page); await t.p.evaluate(() => siteClock.settle(1500));
  const plain = await t.p.evaluate((l) => l.map((h) => { let id; try { id = decodeURIComponent(h); } catch { id = h; } const e = document.getElementById(id); return !!e && siteEyes.visible(e); }), list);
  const fault = (h, says) => t.fault(`the address #${h.slice(0, 80)} ${says}`, { key: `PLACE ${h.slice(0, 80)} ${says.slice(0, 60)}`, shot: false });
  const go = async (h, load) => { if (load) { await t.p.goto('about:blank'); await t.p.goto(t.base + encodeURI(t.page) + '#' + h, { waitUntil: 'load' }); await t.p.evaluate(() => document.fonts.ready.then(() => 0)); } else await t.p.evaluate((h) => { location.hash = h; }, h); return t.p.evaluate(async () => { await siteClock.settle(1500); return { ...siteEyes.landing(), picture: document.querySelector('#box.open #bcap .nm')?.textContent || '' }; }); };
  let k = 0;
  for (const [i, h] of list.entries()) {
    const l = await go(h, !plain[i] || k++ % 10 === 0), p = t.facts.pictures[h];      // a place that a script opens, a sentence, and every tenth place get a load of their own
    if (t.page === GALLERY && p) { if (!t.same(l.picture, `"${p.title}"`)) await fault(h, `opens ${l.picture || 'no picture'}, and it is that of "${p.title}"`); }
    else if (l.shut) await fault(h, `brings the reader to "${l.heading}", and that part stays shut`);
    else if (l.lost && !l.opens && !MADE.test(h)) await fault(h, `leaves the reader at "${l.heading}": the place is not on the page`);
    else if (l.away) await fault(h, `leaves the reader at "${l.heading}", and the place itself is out of the window`);
    t.did();
  }
  if (t.page === GALLERY) { const l = await go('no-such-picture', true); if (l.picture || l.opens) await fault('no-such-picture', `opens ${l.picture || l.opens}, and there is no such picture`); }
});
const MADE = /^(search|from-menu|q=|wk-|clip-box$)/;           // a word for a script of the page, or a box that a press alone opens
