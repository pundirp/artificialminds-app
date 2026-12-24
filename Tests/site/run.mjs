// Runs the website's tests in one or more browsers against a local copy of the site. Started by tools/test.py site.
//   node Tests/site/run.mjs --site FOLDER [--level quick|full] [--pages changed.txt] [--engines webkit,chromium,firefox]
//        [--widths 375,768,1280] [--only id,id] [--page file.html] [--part 1/2] [--workers N] [--out DIR]
// It writes one results file for each browser (ENGINE.json) and pictures of the faults into --out, prints a line for each
// fault and ends with status 1 when there is one. A browser that is not installed is a failure, never a skip.
import fs from 'node:fs';
import { createRequire } from 'node:module';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { checks } from './files.mjs';
import { Reader } from './lib/reader.mjs';
import { readSite, serve } from './lib/site.mjs';
import { chosenPages, inCut } from './lib/chosen.mjs';
import { matches } from './lib/known.mjs';
import { tests, pagesOf } from './lib/tests.mjs';
import { WAITING } from './visit.mjs';
import './shared.mjs';
import './crawl/outcomes.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ENGINES = ['webkit', 'chromium', 'firefox'], ALWAYS = ['index.html', 'about/about.html', 'site-map/site-map.html'];
const LIMIT = 300000;            // no single test on one page takes longer
const opt = {};
for (let i = 2; i < process.argv.length; i += 2) {
  const k = process.argv[i].slice(2);
  if (!['site', 'level', 'pages', 'engines', 'widths', 'only', 'page', 'workers', 'part', 'out', 'accept'].includes(k) || !process.argv[i + 1]) stop('unknown option ' + process.argv[i]);
  opt[k] = process.argv[i + 1];
}
function stop(why) { console.log('ERROR the website tests could not run: ' + why); process.exit(2); }
if (!opt.site || !fs.existsSync(path.join(opt.site, 'index.html'))) stop('--site must name a folder that holds the website (its index.html is not there)');
const common = new Set(tests.map((t) => t.id));         // what every page shares; the pieces come after
for (const f of fs.readdirSync(path.join(HERE, 'pieces')).sort()) if (f.endsWith('.mjs')) await import('./pieces/' + f);

const [part, ofParts] = (opt.part || '1/1').split('/').map(Number);      // one half of the visits, for a second machine
if (!(part >= 1 && part <= ofParts)) stop('--part is written 1/2 or 2/2');
const quick = opt.level === 'quick', out = path.resolve(opt.out || path.join(HERE, '../../artifacts/site'));
const engines = (opt.engines || (quick && !opt.accept ? 'webkit,chromium' : ENGINES.join(','))).split(','), widths = (opt.widths || '375,768,1280').split(',').map(Number);
for (const e of engines) if (!ENGINES.includes(e)) stop(`there is no browser called ${e}; the three are ${ENGINES.join(', ')}`);
const site = readSite(path.resolve(opt.site)), notes = [];
fs.mkdirSync(out, { recursive: true });

// ---- which pages: all of them, or the changed ones with Home, About and the site map
let set = new Set(site.pages), extra = new Set(), first = 'index.html';
if (quick) {
  set = new Set(opt.accept ? [] : ALWAYS);
  const { touched, shared, remarks } = chosenPages(opt.pages, site, stop);
  notes.push(...remarks);
  touched.forEach((p) => set.add(p)); shared.forEach((p) => set.add(p));
  // What stands on a page alone is pressed when that page changed. A page that only uses a changed shared file, and Home,
  // About and the site map, get the tests that every page gets.
  extra = new Set([...set].filter((p) => !touched.has(p)));
  first = [...touched].find((p) => site.text(p).includes('id="am-mini"')) || first;
}
if (opt.page) for (const p of set = new Set(opt.page.split(','))) if (!site.pages.includes(p)) stop(`the site has no page ${p}`);
// A test that answers for more rows is asked with all of them: a fault under one of them must not pass in silence.
const only = opt.only && [...new Set(opt.only.split(',').flatMap((x) => [x, ...(tests.find((t) => t.id === x)?.also || [])]))];
const AFTER = 'site-after-a-press', all = [...Object.keys(checks), AFTER, ...tests.flatMap((t) => [t.id, ...t.also])];
if (only) for (const x of only) if (!all.includes(x)) stop(`there is no test called ${x}`);
for (const w of WAITING) if (!all.includes(w.test)) stop(`waiting.json: ${w.where} waits for the test ${w.test}, and there is no such test`);
for (const x of all) if (all.indexOf(x) !== all.lastIndexOf(x)) stop(`two tests are called ${x}`);
// The register holds where each test runs. A test that was cut down to fewer widths or browsers says so here.
if (fs.existsSync(path.join(HERE, '../REGISTER.json'))) {
  const rows = Object.fromEntries(JSON.parse(fs.readFileSync(path.join(HERE, '../REGISTER.json'), 'utf8')).rows.filter((r) => r.kind === 'site').map((r) => [r.id, r]));
  for (const t of tests) for (const id of [t.id, ...t.also]) if (rows[id]) {
    const says = [(rows[id].widths || []).join(), (rows[id].engines || ENGINES).join()], does = [t.widths.join(), (t.engines || ENGINES).join()];
    if (says[0] !== does[0] || says[1] !== does[1]) stop(`${id} runs at ${does.join(' in ')}, and its row in Tests/REGISTER.json has ${says.join(' in ')}`);
    if (!pagesOf(t, site).length) stop(`${id} finds no page of the site that holds what it tests`);
  }
}
// --accept yes: the walks alone, in every browser and at every width, for a new recording.
if (opt.accept && !only) stop('--accept needs --only site-outcomes,site-landings');
const wanted = (t) => !only || [t.id, ...t.also].some((x) => only.includes(x));

const known = JSON.parse(fs.readFileSync(path.join(HERE, 'known-faults.json'), 'utf8'));
for (const k of known) if (!/^\d{4}-\d\d-\d\d$/.test(k.date || '') || !k.says || !k.key || !k.id || !k.page || !k.widths || !k.engines) stop(`known-faults.json: the row of ${k.page} (${k.id}) needs its id, page, key, widths, engines, date and says`);

const { base, close } = await serve(site);
let failed = false;
// With cores to spare the browsers run side by side.
if (os.availableParallelism() >= 8) failed = (await Promise.all(engines.map(inBrowser))).includes(false);
else for (const engine of engines) failed = !await inBrowser(engine) || failed;
close();
process.exit(failed ? 1 : 0);

async function inBrowser(engine) {
  const began = Date.now(), report = { did: {}, faults: [], notes: [], questions: [] };
  // ---- the files, which need no browser
  const planned = new Set();
  for (const [id, check] of Object.entries(checks)) {
    if (only && !only.includes(id) || opt.page || part !== 1) continue;
    planned.add(id);
    try {
      const [n, faults, more = []] = check(site);
      report.did[id] = n;
      for (const f of faults) report.faults.push({ id, width: 0, engine, key: f.key || f.says, ...f });
      for (const x of more) report.notes.push({ id, ...x });
    } catch (e) { report.faults.push({ id, page: 'the files', width: 0, engine, says: 'the check stopped: ' + e.message, key: 'STOPPED' }); }
  }
  const { [engine]: kind } = createRequire(path.join(HERE, '../pages/package.json'))('playwright');
  let browser;
  try {
    browser = await kind.launch({ proxy: { server: 'http://127.0.0.1:9', bypass: '127.0.0.1,localhost' } });
  } catch (e) {
    const why = /Executable doesn't exist|not found/i.test(e.message) ? `the browser ${engine} is not installed: cd Tests/pages && npx playwright install --with-deps ${engine}` : `the browser ${engine} does not start: ${String(e.message).split('\n').find((x) => x.trim()) || ''}`;
    console.log('ERROR ' + why);
    fs.writeFileSync(path.join(out, engine + '.json'), JSON.stringify({ engine, error: why, all: [...new Set(all)], planned: [] }));
    return false;
  }
  const version = browser.version(), jobs = [];
  for (const t of tests) {
    if (!wanted(t) || (t.engines && !t.engines.includes(engine))) continue;
    for (const page of pagesOf(t, site).filter((p) => set.has(p) && (common.has(t.id) && t.id !== 'site-landings' || !extra.has(p)))) for (const width of t.widths.filter((w) => widths.includes(w))) {
      if (quick && !opt.page && !opt.accept && !inCut(t, common.has(t.id), page, width, engine, { first, extra })) continue;
      jobs.push({ test: t, page, width, quick, extra: extra.has(page), lead: page === first || !!opt.accept });
    }
  }
  // Long pages first, so that no worker is left alone with one at the end.
  // A walk takes as long as it has acts, a quarter of a second each; the other visits a few seconds.
  const weight = (j) => j.test.weight ? j.test.weight(j.page) / 4 : (3 + fs.statSync(path.join(site.root, j.page)).size / 4e5) * (j.test.id === 'site-loads' ? 2 : 1), heavy = new Map(jobs.map((j) => [j, weight(j)]));
  jobs.sort((a, b) => heavy.get(b) - heavy.get(a));
  // Each machine takes the next visit when it has the least to do so far. All machines reckon alike.
  const load = Array(ofParts).fill(0);
  jobs.splice(0, jobs.length, ...jobs.filter((j) => { const k = load.indexOf(Math.min(...load)); load[k] += heavy.get(j); return k === part - 1; }));
  for (const { test: t } of jobs) for (const x of [t.id, ...t.also]) if (!only || only.includes(x)) planned.add(x);
  if (jobs.length) planned.add(AFTER);
  if (!planned.size) stop('nothing was chosen, so nothing would be tested');
  const count = jobs.length, seconds = {}, made = new Set();      // the visits that were made to their end
  const start = () => kind.launch({ proxy: { server: 'http://127.0.0.1:9', bypass: '127.0.0.1,localhost' } });
  // Two pages in one Firefox take the mouse from each other in the middle of a drag, so there each worker has its own.
  const work = async (shared) => {
    const browser = shared || await start();
    try { await visits(browser); } finally { if (!shared) await browser.close().catch(() => {}); }
  };
  const visits = async (browser) => {
    for (let j; (j = jobs.shift());) {
      if (!browser.isConnected()) {
        report.faults.push({ id: j.test.id, page: 'the browser', width: 0, engine, says: `the browser closed itself, and ${jobs.length + 1} visits were not made`, key: 'CLOSED' });
        jobs.length = 0;
        return;
      }
      const t = new Reader({ site, base, browser, engine, out, report }, j), then = Date.now(), had = report.faults.length, did = report.did[j.test.id] || 0;
      let clock;
      try {
        await Promise.race([j.test.run(t), new Promise((_, no) => { clock = setTimeout(() => no(new Error(`was not over after ${(j.test.limit || LIMIT) / 1000} seconds`)), j.test.limit || LIMIT); })]);
        if (report.faults.length === had && (report.did[j.test.id] || 0) === did) report.faults.push({ id: j.test.id, page: j.page, width: j.width, engine, says: 'the test ended without looking at anything', key: 'NOTHING' });
      } catch (e) {
        const words = String(e.message).replace(/\u001b\[\d+m/g, '').split('\n').filter((x) => x.trim() && !/^Call log|^\s*- /.test(x)).slice(0, 2).join(' ').replaceAll(base, '/').slice(0, 260);
        const line = (String(e.stack).match(/(\w[\w-]*\.mjs):(\d+)/g) || []).find((x) => !/^(reader|run)\.mjs/.test(x)) || '';
        await t.fault(`the test could not go on: ${words} (${line})`, { key: 'STUCK ' + line.split(':')[0] });
      } finally {
        clearTimeout(clock);
        // Whatever the test did, no script may have stopped and nobody outside may have been asked.
        t.did(AFTER);
        for (const x of [j.test.id, ...j.test.also, AFTER]) made.add([x, j.page, j.width].join('|'));
        for (const [says, key] of t.tell()) await t.fault(says, { id: AFTER, key, shot: false });
        await t.close();
      }
      seconds[j.test.id] = (seconds[j.test.id] || 0) + (Date.now() - then) / 1000;
      if (process.env.SITE_SHOW) console.log(`${((Date.now() - then) / 1000).toFixed(1)} s ${j.test.id} ${j.page} ${j.width}`);
    }
  };
  const workers = +opt.workers || Math.max(2, Math.min(4, os.availableParallelism()));
  await Promise.all(Array.from({ length: workers }, () => work(engine === 'firefox' ? null : browser)));
  await browser.close().catch(() => {});

  // ---- known faults are printed and do not fail; a second one like it, or a larger one, is new
  const chosen = only ? report.faults.filter((f) => f.id === AFTER || only.includes(f.id) ) : report.faults;
  // A row of the list answers for one fault at each of its widths, once. lib/known.mjs says when the two are the same.
  const used = new Set(), spent = new Set(), fresh = [];
  for (const f of chosen) {
    const k = known.find((x) => matches(x, f, engine) && !spent.has(known.indexOf(x) + '|' + f.width + '|' + (f.visit || '')));
    if (k) { used.add(k); spent.add(known.indexOf(k) + '|' + f.width + '|' + (f.visit || '')); f.known = `since ${k.date}: ${k.says}`; } else fresh.push(f);
  }
  const group = (list, more) => {
    const m = new Map();
    for (const f of list) { const k = f.page + '|' + f.id + '|' + f.key + (f.known || ''), g = m.get(k) || { ...f, widths: new Set() }; if (f.width) g.widths.add(f.width); if ((f.by || 0) > (g.by || 0)) Object.assign(g, { says: f.says, by: f.by, shot: f.shot || g.shot }); g.shot = g.shot || f.shot; m.set(k, g); }
    return [...m.values()].map((g) => ({ id: g.id, page: g.page, says: g.says, key: g.key, by: g.by, widths: [...g.widths].sort((a, b) => a - b), engine, shot: g.shot, ...more(g) }));
  };
  const faults = group(fresh, () => ({})), old = group(chosen.filter((f) => f.known), (g) => ({ known: g.known }));
  // Gone: this run looked where the fault was, and it was not there.
  const cured = known.filter((k) => !k.sometimes && (!only || only.includes(k.id)) && k.engines.includes(engine) && !used.has(k) && (checks[k.id] ? planned.has(k.id) : k.widths.some((w) => made.has([k.id, k.page, w].join('|')))));
  const result = { engine, version, part, of: ofParts, level: quick ? 'quick' : 'full', pages: set.size, widths, all: [...new Set(all)], planned: [...planned], did: report.did, jobs: count, seconds: Math.round((Date.now() - began) / 1000), each: Object.fromEntries(Object.entries(seconds).map(([k, v]) => [k, Math.round(v)]).sort((a, b) => b[1] - a[1])),
    faults, known: old, cured: cured.map((k) => ({ id: k.id, page: k.page, says: k.says })), notes: report.notes, questions: report.questions, remarks: notes };
  fs.writeFileSync(path.join(out, engine + '.json'), JSON.stringify(result, null, 1));
  for (const f of old) console.log(`KNOWN ${f.page}: ${f.says}, at ${f.widths.join(', ') || 'any width'}, ${engine}. ${f.known}`);
  for (const k of result.cured) console.log(`note ${k.page}: a known fault is not there any more, take it out of known-faults.json: ${k.says}`);
  // A page with one mistake can show it in a hundred places: eight lines of a kind are printed, all of them are in the file.
  const many = {};
  for (const f of faults) { const k = `${f.page} [${f.id}]`; if ((many[k] = (many[k] || 0) + 1) > 8) continue; console.log(`FAULT ${f.page}: ${f.says} at ${f.widths.join(', ') || 'any width'}, ${engine} [${f.id}]${f.shot ? ' (' + f.shot + ')' : ''}`); }
  for (const [k, n] of Object.entries(many)) if (n > 8) console.log(`FAULT ${k}: ${n - 8} more like these, all in ${engine}.json`);
  const missed = [...planned].filter((x) => !result.did[x] && !faults.some((f) => f.id === x) && !old.some((f) => f.id === x));
  for (const x of missed) console.log(`FAULT ${x} looked at nothing`);
  console.log(`${faults.length || missed.length ? 'FAIL' : 'PASS'} website in ${engine} ${version}: ${set.size} pages, ${count} visits, ${planned.size} checks and tests, ${faults.length} fault(s), ${old.length} known, ${result.seconds} s with ${workers} at a time`);
  return !faults.length && !missed.length;
}
