// Writes the reviewed list of facts, truth.json, anew from a copy of the website, and prints what changes in it.
//   node Tests/site/truth.mjs --site FOLDER            what would change
//   node Tests/site/truth.mjs --site FOLDER --write    writes it
// With --overlay CHANGED the changed files are laid over FOLDER first, in a scratch folder, as before a publish.
// Run it when a picture, a book, a state or a figure changed on purpose. Read every line it prints: a line that you did not
// mean is a fault of the site, and writing it would hide that fault from every test.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { factsOf } from './lib/facts.mjs';
import { readSite } from './lib/site.mjs';

const args = process.argv.slice(2), at = args.indexOf('--site'), file = new URL('truth.json', import.meta.url);
if (at < 0 || !fs.existsSync(path.join(args[at + 1] || '', 'index.html'))) { console.log('ERROR --site must name a folder that holds the website'); process.exit(2); }
let site = path.resolve(args[at + 1]);
const over = args.indexOf('--overlay');
if (over >= 0) {
  const scratch = fs.mkdtempSync(path.join(os.tmpdir(), 'site-truth-'));
  process.on('exit', () => fs.rmSync(scratch, { recursive: true, force: true }));
  fs.cpSync(site, scratch, { recursive: true, filter: (f) => path.basename(f) !== '.git' });
  fs.cpSync(path.resolve(args[over + 1]), scratch, { recursive: true });
  site = scratch;
}
const was = fs.existsSync(file) ? JSON.parse(fs.readFileSync(file, 'utf8')) : { fixed: {}, facts: {} }, now = factsOf(readSite(site));
let n = 0;
const line = (x) => { n++; console.log(x); };
for (const k of new Set([...Object.keys(was.facts), ...Object.keys(now)])) {
  const a = was.facts[k] || {}, b = now[k] || {};
  for (const id of new Set([...Object.keys(a), ...Object.keys(b)])) {
    if (!(id in a)) line(`new      ${k} ${id}: ${JSON.stringify(b[id]).slice(0, 300)}`);
    else if (!(id in b)) line(`gone     ${k} ${id}: ${JSON.stringify(a[id]).slice(0, 300)}`);
    else if (typeof a[id] !== 'object') { if (a[id] !== b[id]) line(`changed  ${k} ${id}: ${a[id]} -> ${b[id]}`); }
    else for (const f of Object.keys({ ...a[id], ...b[id] })) if (JSON.stringify(a[id][f]) !== JSON.stringify(b[id][f])) line(`changed  ${k} ${id}, ${f}: ${JSON.stringify(a[id][f])}\n                     -> ${JSON.stringify(b[id][f])}`);
  }
}
console.log(`${n} fact(s) differ from truth.json`);
if (args.includes('--write')) {
  // One fact on one line, so that a change shows as one line to the person who reviews it.
  const rows = Object.entries(now).map(([k, v]) => `  ${JSON.stringify(k)}: {\n${Object.entries(v).map(([id, x]) => `   ${JSON.stringify(id)}: ${JSON.stringify(x)}`).join(',\n')}\n  }`).join(',\n');
  fs.writeFileSync(file, `{\n "fixed": ${JSON.stringify(was.fixed, null, 2).replace(/\n/g, '\n ')},\n "facts": {\n${rows}\n }\n}\n`);
  console.log('truth.json is written. The part "fixed" is kept by hand.');
}
