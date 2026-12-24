// What a publish changes for a reader, in plain words, and with --write the new recording.
//   node Tests/site/crawl/accept.mjs --site FOLDER --walks OUT/walks [--write]
// OUT is where run.mjs left its walks (site-prepublish --accept does both). Read every line: a line that nobody meant is a
// fault of the site, and recording it would hide that fault from every later run. Exit status 1: something looks like a fault of the
// site whatever is meant, and nothing is written.
import fs from 'node:fs';
import path from 'node:path';
import { factsOf } from '../lib/facts.mjs';
import { readSite } from '../lib/site.mjs';
import { compare, load, merge, save, SHARED, WALKS } from './record.mjs';

const args = process.argv.slice(2), of = (k) => { const i = args.indexOf(k); return i < 0 ? null : args[i + 1]; }, write = args.includes('--write');
const site = readSite(path.resolve(of('--site'))), dir = path.resolve(of('--walks')), titles = factsOf(site).pages, title = (u) => titles[u]?.heading;
const files = fs.existsSync(dir) ? fs.readdirSync(dir).filter((f) => f.endsWith('.json')).map((f) => JSON.parse(fs.readFileSync(path.join(dir, f), 'utf8'))) : [];
if (!files.length) { console.log('ERROR no page was walked, so there is nothing to compare'); process.exit(2); }
const by = new Map(), told = new Map(), bad = [], out = [];
const tell = (page, says) => { if (!told.has(says)) told.set(says, new Set()); told.get(says).add(page); };
for (const f of files) { if (!by.has(f.page)) by.set(f.page, { walks: [], places: [] }); by.get(f.page)[f.places ? 'places' : 'walks'].push(f); }
for (const [page, { walks, places }] of [...by].sort(([a], [b]) => a < b ? -1 : 1)) {
  const old = load(page), had = new Set();
  walks.sort((a, b) => WALKS.indexOf(`${a.engine} ${a.width}`) - WALKS.indexOf(`${b.engine} ${b.width}`));
  for (const [i, w] of walks.entries()) {
    if (!old || !old.reach[`${w.engine} ${w.width}`]) { tell(page, `recorded for the first time in ${w.engine} at ${w.width}: ${w.acts.length} acts`); }
    else for (const d of compare(old, w, w.engine, w.width, title, !w.part || w.part === 'whole' ? undefined : (x) => x === 'the page opens' || w.part === 'shared' && SHARED.test(x))) {
      const k = d.says.replace(/-?\d+(\.\d+)?/g, '0'); if (had.has(k)) continue; had.add(k); tell(page, d.says + (i ? ` (${w.engine}, ${w.width})` : ''));
    }
    for (const x of w.not.filter((x) => !x.known)) bad.push(`${page}: not used: ${x.what}: ${x.why}`);
    for (const r of w.rules) bad.push(`${page}: does not agree with the site's own data: ${r.what}: ${r.says}`);
  }
  const was = old?.places || {}, now = {}, next = { ...was };
  for (const p of places) for (const [h, is] of Object.entries(p.places)) (now[h] ||= {})[p.engine] = is;
  for (const [h, e] of Object.entries(now)) {
    const w = was[h], all = { ...(typeof w === 'object' ? w : w === undefined ? {} : { chromium: w, webkit: w }), ...e }, v = Object.values(all);
    next[h] = v.every((x) => x === v[0]) ? v[0] : all;
    for (const [k, is] of Object.entries(e)) { const before = typeof w === 'object' ? w[k] : w; if (before === undefined ? old : before !== is) { tell(page, before === undefined ? `a new address, #${h.slice(0, 80)}: it leads to ${is}` : `a link to #${h.slice(0, 80)} brings the reader to ${is} (was: ${before})`); break; } }
  }
  if (places.length) for (const h of Object.keys(was)) if (!(h in now)) { tell(page, `nothing leads to #${h.slice(0, 80)} any more`); delete next[h]; }
  const rec = walks.length ? merge(old, page, walks) : old || { page, reach: {}, canvases: {}, acts: {} };
  rec.places = Object.fromEntries(Object.entries(next).sort(([a], [b]) => a < b ? -1 : 1)); out.push(rec);
}
const groups = new Map(); for (const [says, pages] of told) { const k = [...pages].join('|'); if (!groups.has(k)) groups.set(k, []); groups.get(k).push(says); }
for (const [k, list] of groups) { const p = k.split('|'); console.log(`\n${p.length === 1 ? `${title(p[0]) || p[0]} (${p[0]})` : `The same on ${p.length} pages: ${p.slice(0, 4).join(', ')}${p.length > 4 ? ' and others' : ''}`}`); for (const l of list) console.log(`  - ${l}`); }
if (bad.length) console.log(`\nLooks like a fault, whatever is meant:\n${[...new Set(bad)].map((x) => '  - ' + x).join('\n')}`);
console.log(`\n${told.size ? `${told.size} thing(s) are other than recorded.` : 'Nothing is other than recorded.'}`);
if (write && bad.length && !args.includes('--anyway')) { console.log('Nothing is written: first the faults above.'); process.exit(1); }
if (write) { out.forEach(save); console.log('The new recording is written in Tests/site/outcomes/. It goes into this repository with the publish.'); }
process.exit(bad.length ? 1 : 0);
