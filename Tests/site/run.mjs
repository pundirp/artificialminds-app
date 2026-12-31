// Runs the website's tests against a local copy of the site. Started by test.py, or by hand while you work on a test:
//   node Tests/site/run.mjs --site FOLDER [--old FOLDER] [--cut yes] [--engines files,webkit,chromium,firefox] [--only id,id]
//        [--page file.html] [--at 375,1280] [--part 1/2] [--workers N] [--walks DIR] [--out DIR]
// --old is the site as it was: what is other for a reader is told against it. --cut opens the pages alone that are other than there.
// It writes one results file for each engine (ENGINE.json) into --out, and pictures of the faults, and prints a line for each fault.
// `files` is the part that needs no browser. Exit status 1: a fault. 2: the tests could not run. A browser that is not installed is a
// failure, never a skip.
import fs from 'node:fs';
import { createRequire } from 'node:module';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { checks } from './files.mjs';
import { closeOld } from './crawl/outcomes.mjs';
import { mark, rows, wrongRow } from './lib/known.mjs';
import { Reader } from './lib/reader.mjs';
import { changed, readSite, serve } from './lib/site.mjs';
import { THREE } from './crawl/pages.mjs';
import { pagesOf, tests } from './lib/tests.mjs';
import './visit.mjs';
import './shared.mjs';
import './pieces.mjs';

// For a trial of the second visit: SITE_LOSE=once loses a file on the first visit of each page, SITE_LOSE=both on the second as well.
const LOSE = process.env.SITE_LOSE;
const HERE = path.dirname(fileURLToPath(import.meta.url)), ENGINES = ['files', 'webkit', 'chromium', 'firefox'], AFTER = 'site-after-a-press', LIMIT = 300000, opt = {};
function stop(why) { console.log('ERROR the website tests could not run: ' + why); process.exit(2); }
for (let i = 2; i < process.argv.length; i += 2) {
  const k = process.argv[i].slice(2);
  if (!['site', 'old', 'cut', 'engines', 'only', 'page', 'at', 'part', 'workers', 'walks', 'out'].includes(k) || !process.argv[i + 1]) stop('unknown option ' + process.argv[i]);
  opt[k] = process.argv[i + 1];
}
for (const k of ['site', 'old']) if ((k === 'site' || opt[k]) && !fs.existsSync(path.join(opt[k] || '', 'index.html'))) stop(`--${k} must name a folder that holds the website (its index.html is not there)`);
const all = [...Object.keys(checks), AFTER, ...tests.flatMap((t) => [t.id, ...t.also])], only = opt.only?.split(','), at = opt.at?.split(',');
for (const x of all) if (all.indexOf(x) !== all.lastIndexOf(x)) stop(`two tests are called ${x}`);
for (const x of only || []) if (!all.includes(x)) stop(`there is no test called ${x}`);
if (wrongRow) stop(`known-faults.json: the row "${wrongRow.says}" needs id, page, key or like, date and says, and is for a broken rule alone`);
const engines = (opt.engines || ENGINES.join()).split(','); for (const e of engines) if (!ENGINES.includes(e)) stop(`there is no browser called ${e}`);
const [part, parts] = (opt.part || '1/1').split('/').map(Number); if (!(part >= 1 && part <= parts)) stop('--part is written 1/2 or 2/2');
const site = readSite(path.resolve(opt.site)), old = opt.old && readSite(path.resolve(opt.old)), out = path.resolve(opt.out || path.join(HERE, '../../artifacts/site')), walks = path.resolve(opt.walks || path.join(out, 'walks'));
fs.mkdirSync(out, { recursive: true });

// Which pages: all, or those that are other than in the old site. Where a page has only what changed on many at once, it is looked at,
// and one essay, which has all that the pages share, is walked for them. Where the menu alone is other, a page of each version of it is walked, and two at least.
let pages = site.pages, seen = new Set();
if (opt.cut) {
  const { own, alike, menu } = changed(old, site, THREE), one = alike.find((p) => p === THREE[1]) || alike[0], played = menu.flatMap((g) => g.whole);
  pages = own.concat(alike, menu.flatMap((g) => g.pages)); seen = new Set(pages.filter((p) => !own.includes(p) && p !== one && !played.includes(p)));
}
if (opt.page) { pages = opt.page.split(','); for (const p of pages) if (!site.pages.includes(p)) stop(`the site has no page ${p}`); }

// Whether this test must find something on this page (lib/tests.mjs, must).
function must(j, id) { return !j.test.must[id] || j.test.must[id].some((p) => p === j.page || p === `${j.page} at ${j.width}`); }

const { base, close } = await serve(site); let failed = false;
if (os.availableParallelism() >= 8) failed = (await Promise.all(engines.map(run))).includes(false); else for (const e of engines) failed = !await run(e) || failed;
close(); await closeOld();
process.exit(failed ? 1 : 0);

async function run(engine) {
  const began = Date.now(), report = { did: {}, faults: [], notes: [], changes: [], stuck: [] }, planned = new Set(), seconds = {}, jobs = [], load = Array(parts).fill(0);
  let version = '', count = 0;
  if (engine === 'files') for (const [id, check] of Object.entries(checks)) {
    if (only && !only.includes(id) || part !== 1) continue;
    planned.add(id);
    try { const [n, faults, notes = []] = check(site); report.did[id] = n; for (const f of faults) report.faults.push({ id, width: 0, engine, key: f.key || f.says, ...f }); for (const x of notes) report.notes.push({ id, ...x }); }
    catch (e) { report.faults.push({ id, page: 'the files', width: 0, engine, says: 'the check stopped: ' + e.message, key: 'STOPPED' }); }
  } else {
    for (const t of tests) {
      const mine = pagesOf(t, site), ids = [t.id, ...t.also]; if (!mine.length) stop(`${t.id} finds no page of the site that holds what it tests`);
      if (only && !ids.some((x) => only.includes(x)) || opt.cut && t.later) continue;
      for (const page of mine.filter((p) => pages.includes(p) && !(seen.has(p) && t.id !== 'site-loads'))) for (const [e, width] of t.on.map((x) => x.split(' '))) if (e === engine && (!at || at.includes(width))) jobs.push({ test: t, page, width: +width, ids });
    }
    // Long visits first, each to the machine that has the least so far. All machines reckon alike.
    const heavy = (j) => j.test.weight?.(j.page, j.width) || 8; jobs.sort((a, b) => heavy(b) - heavy(a));
    jobs.splice(0, jobs.length, ...jobs.filter((j) => { const k = load.indexOf(Math.min(...load)); load[k] += heavy(j); return k === part - 1; }));
    for (const j of jobs) for (const x of j.ids) if (must(j, x)) planned.add(x);
    if (jobs.length) planned.add(AFTER); count = jobs.length;
  }
  if (jobs.length) {
    const kind = createRequire(path.join(HERE, '../pages/package.json'))('playwright')[engine], start = () => kind.launch({ proxy: { server: 'http://127.0.0.1:9', bypass: '127.0.0.1,localhost' } }); let browser;
    try { browser = await start(); } catch (e) {
      const why = /Executable doesn't exist|not found/i.test(e.message) ? `the browser ${engine} is not installed: cd Tests/pages && npx playwright install --with-deps ${engine}` : `the browser ${engine} does not start: ${String(e.message).split('\n').find((x) => x.trim()) || ''}`;
      console.log('ERROR ' + why); fs.writeFileSync(path.join(out, engine + '.json'), JSON.stringify({ engine, error: why })); return false;
    }
    version = browser.version();
    // Two pages in one Firefox take the mouse from each other, so there each worker has its own.
    const work = async (own) => { const b = own ? await start() : browser; try { await visits(b, engine, jobs, report, seconds); } finally { if (own) await b.close().catch(() => {}); } };
    await Promise.all(Array.from({ length: +opt.workers || Math.max(2, Math.min(4, os.availableParallelism())) }, () => work(engine === 'firefox')));
    await browser.close().catch(() => {});
  }
  const met = mark(report.faults), join = new Map();
  // The same fault at two widths is one.
  for (const f of report.faults) { const k = [f.page, f.id, f.key, f.known].join('|'), g = join.get(k); if (!g) join.set(k, { ...f, widths: f.width ? [f.width] : [] }); else { if (f.width && !g.widths.includes(f.width)) g.widths.push(f.width); g.shot ||= f.shot; } }
  const list = [...join.values()], faults = list.filter((f) => !f.known);
  for (const x of planned) if (!report.did[x] && !list.some((f) => f.id === x)) faults.push({ id: x, page: 'the tests', key: 'NOTHING', widths: [], engine, says: `${x} looked at nothing` });
  const r = { engine, version, part, parts, pages: pages.length, visits: count, seconds: Math.round((Date.now() - began) / 1000), planned: [...planned], did: report.did, each: seconds, faults, known: list.filter((f) => f.known), met, rows: rows.map((k) => [k.id, k.page, k.says]), notes: report.notes, changes: report.changes, stuck: report.stuck };
  fs.writeFileSync(path.join(out, engine + '.json'), JSON.stringify(r, null, 1));
  for (const f of faults) console.log(`FAULT ${f.page}: ${f.says}, at ${f.widths.join(', ') || 'any width'}, ${engine} [${f.id}]${f.shot ? ` (${f.shot})` : ''}`);
  for (const c of r.changes) console.log(`CHANGE ${c.page}, ${c.engine} ${c.width}: ${c.says}`);
  // What the walk leaves alone, and why: one line of `skip` in crawl/pages.mjs each.
  for (const [why, [n, on]] of Object.entries(report.skips || {})) console.log(`LEFT ALONE, ${engine}: ${n} control(s) on ${on.length} page(s): ${why}`);
  console.log(`${faults.length ? 'FAIL' : 'PASS'} website, ${engine} ${version}: ${pages.length} pages, ${count} visits, ${planned.size} tests, ${faults.length} fault(s), ${r.known.length} known, ${r.changes.length} change(s) for a reader, ${r.seconds} s`);
  return !faults.length;
}

async function visits(browser, engine, jobs, report, seconds) {
  for (let j; (j = jobs.shift());) {
    if (!browser.isConnected()) { report.faults.push({ id: j.test.id, page: 'the browser', width: 0, engine, says: `the browser closed itself, and ${jobs.length + 1} visits were not made`, key: 'CLOSED' }); jobs.length = 0; return; }
    let t, clock, again = false; const then = Date.now(); try { t = new Reader({ site, old, base, browser, engine, out, walks, report }, j); } catch (e) { stop(e.message); }
    if (LOSE && (LOSE === 'both' || !j.second)) { t.broke = true; t.trouble.push('a file did not load: lost on purpose by SITE_LOSE'); }
    try {
      await Promise.race([j.test.run(t), new Promise((_, no) => { clock = setTimeout(() => no(Object.assign(new Error(`was not over after ${(j.test.limit || LIMIT) / 1000} seconds, waiting for: ${t.asking}`), { stuck: true })), j.test.limit || LIMIT); })]);
      // Each page answers for each test of the visit: what another page had to show is no answer for this one.
      for (const id of j.ids) if (!t.count[id] && must(j, id) && !t.mine.get('faults')?.some((f) => f.id === id)) await t.fault(`${id} looked at nothing on this page${j.test.must[id] ? `. The list \`must\` of ${j.test.id} names the page (Tests/site/${j.test.id === 'site-outcomes' ? 'crawl/outcomes.mjs' : 'visit.mjs'}): take it out there if that is right now` : ''}`, { id, key: 'NOTHING', shot: false });
    } catch (e) {
      // A page that never answers is asked once more, in a new visit, and the summary says so. The second time it is a fault.
      if (e.stuck && !j.second) { again = j.second = true; jobs.push(j); report.stuck.push({ page: j.page, engine, width: j.width, says: `${j.test.id} ${e.message}` }); console.log(`STUCK ${j.page}, ${engine} ${j.width}: ${j.test.id} ${e.message}`); continue; }
      const words = String(e.message).replace(/\u001b\[\d+m/g, '').split('\n').filter((x) => x.trim() && !/^Call log|^\s*- /.test(x)).slice(0, 2).join(' ').replaceAll(base, '/').slice(0, 260), line = (String(e.stack).match(/(\w[\w-]*\.mjs):(\d+)/g) || []).find((x) => !/^(reader|run)\.mjs/.test(x)) || '';
      await t.fault(`the test could not go on: ${words} (${line})`, { key: 'STUCK ' + line.split(':')[0] });
    } finally {
      clearTimeout(clock);
      // Whatever the test did, no script may have stopped, no file may be lost and nobody outside may have been asked. A file that Safari's engine
      // lost to an error of its own is no fault of the page: the visit is made once more, and what this one told is taken back, in sight of all.
      if (t.broke && (again || !j.second)) {
        if (!again) { j.second = true; jobs.push(j); const says = `${j.test.id} lost a file to an error inside the browser`; report.stuck.push({ page: j.page, engine, width: j.width, says }); console.log(`STUCK ${j.page}, ${engine} ${j.width}: ${says}`); }
        for (const f of t.mine.get('faults') || []) console.log(`TAKEN BACK ${f.page}, ${engine} ${f.width}: ${f.says} [${f.id}]`);
        for (const l of ['faults', 'changes', 'notes']) report[l] = report[l].filter((x) => !t.mine.get(l)?.includes(x));
      } else { t.did(AFTER); for (const [says, key] of t.tell()) await t.fault(says, { id: AFTER, key, shot: false }); }
      await t.close();
    }
    seconds[j.test.id] = Math.round(((seconds[j.test.id] || 0) + (Date.now() - then) / 1000) * 10) / 10;
    if (process.env.SITE_SHOW) console.log(`${((Date.now() - then) / 1000).toFixed(1)} s ${j.test.id} ${j.page} ${j.width}`);
  }
}
