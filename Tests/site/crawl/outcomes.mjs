// The test of the recorded outcomes: the same acts on the site give what they gave when the owner looked at it.
import { createHash } from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { test } from '../lib/tests.mjs';
import { inside, parts, tags } from '../lib/site.mjs';
import { compare, load, pagesRecorded, SHARED } from './record.mjs';
import { EYES, Walk } from './walk.mjs';

// A walk is kept in a file as soon as it is over. With SITE_RESUME=1 a run that was cut off takes the finished ones as they are, when
// neither the walk's own files nor the site have changed since: a stop loses one page and not the run.
const OWN = createHash('sha256'); for (const f of fs.readdirSync(new URL('.', import.meta.url)).sort()) if (/\.(js|mjs|json)$/.test(f) && !/^(accept|record|outcomes|honest|words)\./.test(f)) OWN.update(fs.readFileSync(new URL(f, import.meta.url)));
const own = OWN.digest('hex'), signs = new WeakMap();
const signOf = (site, page) => { if (!signs.has(site)) { const h = createHash('sha256').update(own); for (const f of [...site.files].sort()) if (/\.(css|js|json)$/.test(f) && f !== 'stats/data.json') h.update(f).update(site.text(f)); signs.set(site, h.digest('hex')); } return createHash('sha256').update(signs.get(site)).update(site.text(page)).digest('hex').slice(0, 20); };
const kept = (file, sign) => { if (!process.env.SITE_RESUME || !fs.existsSync(file)) return null; try { const w = JSON.parse(fs.readFileSync(file, 'utf8')); return w.sign === sign ? w : null; } catch { return null; } };
const keep = (file, data) => { fs.mkdirSync(path.dirname(file), { recursive: true }); fs.writeFileSync(file + '.part', JSON.stringify(data)); fs.renameSync(file + '.part', file); };

export const MOST = 14;          // changes that are told of one page in one browser and width; all of them are in the file
const ALSO = ['site-reach', 'site-cross'];
test('site-outcomes', { pages: (s) => s.pages, covers: ['*'], widths: [375, 1280], also: ALSO, limit: 600000, weight: (page) => { const r = load(page); return r ? Object.keys(r.acts).length : 400; } }, async (t) => {
  const part = !t.quick || !t.extra ? 'whole' : t.lead ? 'shared' : 'opening', rec = load(t.page), name = `${t.page.replace(/\.html$/, '').replaceAll('/', '--')}-${t.engine}-${t.width}`;
  const file = path.join(t.out, 'walks', name + '.json'), sign = part + signOf(t.site, t.page), w = kept(file, sign) || Object.assign(await new Walk(t).all(part), { sign, part, page: t.page, engine: t.engine, width: t.width });
  keep(file, w);
  t.did('site-outcomes', w.acts.length); t.did('site-reach', w.found); t.did('site-cross');
  const titles = t.facts.pages, diff = rec && rec.reach[`${t.engine} ${t.width}`] ? compare(rec, w, t.engine, t.width, (u) => titles[u]?.heading, part === 'whole' ? undefined : (x) => x === 'the page opens' || part === 'shared' && SHARED.test(x)) : [{ what: 'the page', says: 'this page has no recording: run the accept step', key: 'NONE' }];
  if (diff.length) fs.writeFileSync(path.join(t.out, 'walks', name + '.txt'), diff.map((d) => d.says).join('\n') + '\n');
  // The same words changed under many acts are told once.
  const seen = new Set(); let told = 0;
  for (const d of diff) { const k = d.says.replace(/^.*?: now /, ''); if (seen.has(k)) continue; seen.add(k); if (++told > MOST) break; await t.fault(d.says, { key: `OUTCOME ${d.what} ${d.says}`.slice(0, 300), shot: false }); }
  if (diff.length > told) await t.fault(`and ${diff.length - told} more acts show something else than recorded: walks/${name}.txt has them all`, { key: 'OUTCOME more', shot: false });
  // Nothing is left out in silence.
  for (const n of w.not) if (!n.known) await t.fault(`the walk found ${n.what} and could not use it: ${n.why}`, { id: 'site-reach', key: `REACH ${n.what}`, shot: false });
  for (const n of w.notes) t.note(n, 'site-reach');
  t.note(`${t.engine} ${t.width}: ${w.found} controls found, ${w.acted} used, ${w.not.length} left alone with a reason, ${w.acts.length} acts`, 'site-reach');
  for (const r of w.rules) await t.fault(`${r.what}: ${r.says}`, { id: 'site-cross', key: `CROSS ${r.what} ${r.says}`.slice(0, 300), shot: false });
});

// ---- where the site's links come out. Every address that any page, any search or any recorded press leads to is opened, and the
// place where the reader comes out is compared with the recording: its heading and its first words.
const sitesAddresses = new WeakMap();
export function addresses(site) {
  if (sitesAddresses.has(site)) return sitesAddresses.get(site);
  const all = new Map(), add = (href, from) => { const to = inside(href, from); if (to && !to.broken && site.pages.includes(to.file) && to.hash) { if (!all.has(to.file)) all.set(to.file, new Set()); all.get(to.file).add(to.hash); } };
  for (const page of [...site.pages, ...site.redirects]) for (const { tag, a } of tags(parts(site.text(page)).markup)) if (tag === 'a' && a.href) add(a.href, page);
  for (const page of pagesRecorded()) for (const act of Object.values(load(page).acts)) for (const l of (Array.isArray(act) ? act : act.lines || []).slice(0, 400)) for (const m of l.matchAll(/(?:\{to |^opens )([^\s{}]+\.html#[^{}]*?)(?:\}| in a new tab$|$)/g)) if (!m[1].includes('\u2026')) add('/' + m[1], 'index.html');
  sitesAddresses.set(site, all); return all;
}
test('site-landings', { pages: (s) => [...addresses(s).keys()], widths: [1280], engines: ['chromium', 'webkit'], limit: 600000, weight: (page) => 60 }, async (t) => {
  const list = [...addresses(t.site).get(t.page)].sort(), rec = load(t.page)?.places || {}, file = path.join(t.out, 'walks', `${t.page.replace(/\.html$/, '').replaceAll('/', '--')}-places-${t.engine}.json`), sign = createHash('sha256').update(signOf(t.site, t.page)).update(list.join('\n')).digest('hex'), done = kept(file, sign), got = done ? done.places : {};
  if (done) { t.did('site-landings', list.length); list.length = 0; }
  t.before = EYES + '\nwindow.siteClock.drawing = false;';
  if (!done) { await t.open(t.page); await t.p.evaluate(() => siteClock.settle(1500)); }
  const plainPlace = done ? [] : await t.p.evaluate((l) => l.map((h) => { let id; try { id = decodeURIComponent(h); } catch { id = h; } const e = document.getElementById(id); return !!e && siteEyes.visible(e); }), list);
  let k = 0;
  for (const [i, hash] of list.entries()) {
    // A plain place is reached from the open page. A place that a script opens, a sentence, and every tenth place get a load of their own.
    const load = !plainPlace[i] || k++ % 10 === 0;
    if (load) { await t.p.goto('about:blank'); await t.p.goto(t.base + encodeURI(t.page) + '#' + hash, { waitUntil: 'load' }); await t.p.evaluate(() => document.fonts.ready.then(() => 0)); }
    else await t.p.evaluate((h) => { location.hash = h; }, hash);
    const l = await t.p.evaluate(async () => { await siteClock.settle(1500); return siteEyes.landing(); });
    got[hash] = [l.opens ? `opens "${l.opens}"` : `"${l.heading}"`, l.words && !l.opens ? `"${l.words}"` : '', l.away ? 'the place itself is out of the window' : '', l.lost && !l.opens ? 'the place is not on the page' : ''].filter(Boolean).join(', ');
    t.did();
  }
  keep(file, { sign, page: t.page, engine: t.engine, places: got });
  let told = 0; const fault = async (says, key) => { if (++told <= 8) await t.fault(says, { key, shot: false }); };
  for (const [h, is] of Object.entries(got)) { const was = rec[h] && (rec[h][t.engine] || rec[h].at || rec[h]); if (was === undefined) await fault(`the address #${h.slice(0, 80)} has no recording: it leads to ${is}. Run the accept step when it is meant`, `PLACE new ${h}`); else if (was !== is) await fault(`a link to #${h.slice(0, 80)} brings the reader to ${is} (was: ${was})`, `PLACE ${h} ${is}`); }
  if (told > 8) await t.fault(`and ${told - 8} more addresses of this page lead elsewhere than recorded`, { key: 'PLACE more', shot: false });
});
