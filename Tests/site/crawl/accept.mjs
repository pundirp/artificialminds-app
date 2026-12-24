// What a publish changes for a reader, in plain words, and with --write the new recording.
//   node Tests/site/crawl/accept.mjs --site FOLDER --walks OUT/walks [--write]
// OUT is where run.mjs left its walks (tools/test.py site-accept does both). Read every line before you write: a line that
// nobody meant is a fault of the site, and writing it would hide that fault from every later run.
import fs from 'node:fs';
import path from 'node:path';
import { factsOf } from '../lib/facts.mjs';
import { readSite } from '../lib/site.mjs';
import { compare, fileOf, load, merge, save, WALKS } from './record.mjs';

const args = process.argv.slice(2), of = (k) => { const i = args.indexOf(k); return i < 0 ? null : args[i + 1]; };
const site = readSite(path.resolve(of('--site'))), dir = path.resolve(of('--walks')), titles = factsOf(site).pages;
const files = fs.existsSync(dir) ? fs.readdirSync(dir).filter((f) => f.endsWith('.json')).map((f) => JSON.parse(fs.readFileSync(path.join(dir, f), 'utf8'))) : [];
if (!files.length) { console.log('ERROR no page was walked, so there is nothing to accept'); process.exit(2); }
const by = new Map(); let n = 0, bad = 0;
for (const f of files) { if (!by.has(f.page)) by.set(f.page, { walks: [], places: [] }); by.get(f.page)[f.places ? 'places' : 'walks'].push(f); }
for (const [page, { walks, places }] of [...by].sort()) {
  const old = load(page), told = new Set(), lines = [];
  walks.sort((a, b) => WALKS.indexOf(`${a.engine} ${a.width}`) - WALKS.indexOf(`${b.engine} ${b.width}`));
  for (const w of walks) {
    if (!old || !old.reach[`${w.engine} ${w.width}`]) { lines.push(`recorded for the first time in ${w.engine} at ${w.width}: ${w.acts.length} acts, ${w.found} things to press`); continue; }
    for (const d of compare(old, w, w.engine, w.width, (u) => titles[u]?.heading)) { const k = d.says.replace(/-?\d+(\.\d+)?/g, '0'); if (told.has(k)) continue; told.add(k); lines.push(`${d.says}${told.size && w !== walks[0] ? ` (${w.engine}, ${w.width})` : ''}`); }
    for (const x of w.not.filter((x) => !x.known)) { bad++; lines.push(`NOT USED: ${x.what}: ${x.why}`); }
    for (const r of w.rules) { bad++; lines.push(`DOES NOT AGREE with the site's own data: ${r.what}: ${r.says}`); }
  }
  const was = old?.places || {}, now = {};
  for (const p of places.sort((a, b) => a.engine < b.engine ? -1 : 1)) for (const [h, is] of Object.entries(p.places)) (now[h] ||= {})[p.engine] = is;
  const out = {}; for (const [h, e] of Object.entries(now)) { const v = Object.values(e); out[h] = v.every((x) => x === v[0]) && (v.length > 1 || places.length < 2) ? v[0] : e; const w = was[h]; if (w === undefined) { if (old) lines.push(`a new address, #${h.slice(0, 80)}: it leads to ${v[0]}`); } else if (JSON.stringify(w) !== JSON.stringify(out[h]) && !(typeof w === 'object' && Object.entries(e).every(([k, x]) => w[k] === x)) && !(typeof w === 'string' && v.every((x) => x === w))) lines.push(`a link to #${h.slice(0, 80)} brings the reader to ${v[0]} (was: ${typeof w === 'string' ? w : Object.values(w)[0]})`); }
  if (places.length) for (const h of Object.keys(was)) if (!(h in now)) lines.push(`nothing leads to #${h.slice(0, 80)} any more`);
  if (lines.length) { console.log(`\n${titles[page]?.heading || page} (${page})`); for (const l of lines) console.log(`  - ${l}`); n += lines.length; }
  if (args.includes('--write')) { const rec = walks.length ? merge(old, page, walks) : old || { page, reach: {}, canvases: {}, acts: {} }; if (places.length) { const keep = places.length < 2 && old ? Object.fromEntries(Object.entries(now).map(([h, e]) => { const w = was[h]; return [h, w !== undefined && typeof w === 'object' ? { ...w, ...e } : Object.values(e)[0]]; })) : out; rec.places = Object.fromEntries(Object.entries(keep).sort(([a], [b]) => a < b ? -1 : 1)); } else if (old?.places) rec.places = old.places; save(rec); }
}
console.log(`\n${n ? `${n} thing(s) are other than recorded` : 'Nothing is other than recorded'}${bad ? `, and ${bad} of them look like faults` : ''}.${args.includes('--write') ? ` The recording is written: Tests/site/outcomes/.` : n ? ' Read each line. When all of it is meant, run the same command with --accept.' : ''}`);
