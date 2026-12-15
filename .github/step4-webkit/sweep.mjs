// node sweep.mjs <shard> <nshards> : every page x every device x every text size, reader (sitting-13 layer) and website.
import * as L from './lib.mjs';
import { PAGES, DEVICES, TEXT } from './config.mjs';
import fs from 'node:fs';
const D = L.D;
const measure = fs.readFileSync(new URL('./measure.js', import.meta.url), 'utf8');
const [shard, nsh] = [+process.argv[2] || 0, +process.argv[3] || 1];
const only = process.env.ONLY ? process.env.ONLY.split(',') : null;
const devOnly = process.env.DEVS ? process.env.DEVS.split(',') : null;
const VISUAL = ['p320', 'p390', 'p430', 'duoC', 'foldP', 'i820', 'c820', 'i1024', 'c1024'];
const WEB = ['p320', 'p390', 'p430', 'l852', 'foldP', 'i820', 'c820', 'c1024', 'i1024', 'i1366', 'm507', 'duoC'];
fs.mkdirSync(D + 'data', { recursive: true });
fs.mkdirSync(D + 'shots/top', { recursive: true });
fs.mkdirSync(D + 'shots/end', { recursive: true });
let b = await L.browser();
const jobs = [];
for (const p of PAGES) for (const d of DEVICES) jobs.push([p, d]);
let k = 0;
const newLog = () => ({ blocked: [], missing: [], console: [], errors: [], failed: [] });
// Step 4: can the reader pan the whole page sideways? A sideways wheel over the middle of the page, then scrollX.
async function panX(page, w, h) {
  try {
    await page.mouse.move(Math.round(w / 2), Math.round(h / 2));
    await page.mouse.wheel(400, 0);
    await page.waitForTimeout(150);
    const x = await page.evaluate(() => Math.round(scrollX));
    await page.evaluate(() => scrollTo({ left: 0, top: scrollY, behavior: 'instant' }));
    return x;
  } catch (e) { return 'err ' + e.message.slice(0, 60); }
}
async function midSticky(page, top) {
  // halfway down: anything fixed or sticky that sits in the bar's band
  return page.evaluate(async (top) => {
    scrollTo({ top: document.documentElement.scrollHeight * 0.45, behavior: 'instant' }); await new Promise(r => setTimeout(r, 200));
    const out = [];
    for (const e of document.body.querySelectorAll('*')) {
      const s = getComputedStyle(e);
      if (s.position !== 'fixed' && s.position !== 'sticky') continue;
      const r = e.getBoundingClientRect();
      if (r.width < 2 || r.height < 2 || s.display === 'none' || s.visibility === 'hidden' || +s.opacity === 0) continue;
      if (r.bottom <= 0 || r.top >= innerHeight) continue;
      if (r.top < top) out.push({ tag: e.tagName, cls: String(e.className).slice(0, 40), pos: s.position, y: Math.round(r.top), h: Math.round(r.height), txt: (e.innerText || '').trim().slice(0, 40) });
    }
    scrollTo({ top: 0, behavior: 'instant' });
    return out;
  }, top);
}
for (const [p, d] of jobs) {
  if (k++ % nsh !== shard) continue;
  if (only && !only.includes(p.id)) continue;
  if (devOnly && !devOnly.includes(d.id)) continue;
  const file = `${D}data/${p.id}__${d.id}.json`;
  if (fs.existsSync(file) && !process.env.FORCE) continue;
  const res = { page: p.id, dev: d.id, states: {} };
  const t0 = Date.now();
  const exp = p.kind === 'experiment';
  // experiments: the web view sits under the app's bar (ExperimentScreen), no insets
  const vh = exp ? d.h - d.top - (d.bottom > 16 ? d.bottom - 16 : 0) : d.h;
  const env = { text: 1, textMax: 1.35, insets: { top: d.top, bottom: d.bottom, side: 0 }, reduceMotion: false, assistive: false, platform: 'ios' };
  try {
    const log = newLog();
    if (!exp) {
      const ctx = await L.context(b, { w: d.w, h: vh, kind: d.kind }, log);
      const page = await L.open(ctx, p.url, 'reader', env, log, { settle: 600 });
      for (const t of TEXT) {
        await page.evaluate((f) => window.__amReceive({ v: 1, type: 'text', factor: f }), t.f);
        await page.evaluate(() => scrollTo({ top: 0, behavior: 'instant' }));
        await page.waitForTimeout(300);
        const m = await page.evaluate(`(${measure})({overlap:true})`);
        m.stickyUnderBar = await midSticky(page, d.top);
        m.panX = await panX(page, d.w, vh);
        if (t.id === 'd') {
          m.text = await page.evaluate(() => document.body.innerText);
          m.msgs = await page.evaluate(() => (window.__am || []).map(x => x.type));
          m.ready = await page.evaluate(() => (window.__am || []).find(x => x.type === 'ready') || null);
          m.head = await page.evaluate(() => (window.__am || []).filter(x => x.type === 'head').pop() || null);
        }
        res.states[t.id] = m;
        if (VISUAL.includes(d.id) && (t.id === 'd' || (t.id === 'xxxl' && ['p390', 'p320', 'i1024', 'c820'].includes(d.id)))) {
          await L.band(page, d.top);
          await page.screenshot({ path: `${D}shots/top/${p.id}__${d.id}__${t.id}__app.png` });
          await page.evaluate(() => scrollTo({ top: document.documentElement.scrollHeight, behavior: 'instant' })); await page.waitForTimeout(250);
          await page.screenshot({ path: `${D}shots/end/${p.id}__${d.id}__${t.id}__app.png` });
          await L.unband(page); await page.evaluate(() => scrollTo({ top: 0, behavior: 'instant' }));
        }
      }
      res.log = log;
      await ctx.close();
    } else {
      for (const t of TEXT.filter(t => t.id !== 'xs')) {   // xs: the code adds no size script below 1.001: same as d
        const ctx = await L.context(b, { w: d.w, h: vh, kind: d.kind }, log);
        const page = await L.open(ctx, p.url, 'experiment', null, log, { settle: 700, factor: t.f });
        const m = await page.evaluate(`(${measure})({overlap:true})`);
        m.panX = await panX(page, d.w, vh);
        if (t.id === 'd') m.text = await page.evaluate(() => document.body.innerText);
        res.states[t.id] = m;
        if (VISUAL.includes(d.id) && (t.id === 'd' || d.id === 'p390')) {
          await page.screenshot({ path: `${D}shots/top/${p.id}__${d.id}__${t.id}__app.png` });
          await page.evaluate(() => scrollTo({ top: document.documentElement.scrollHeight, behavior: 'instant' })); await page.waitForTimeout(250);
          await page.screenshot({ path: `${D}shots/end/${p.id}__${d.id}__${t.id}__app.png` });
        }
        await ctx.close();
      }
      res.log = log;
    }
    if (WEB.includes(d.id)) {
      const wlog = newLog();
      const wctx = await L.context(b, { w: d.w, h: vh, kind: d.kind }, wlog);
      const wp = await L.open(wctx, p.url, 'web', null, wlog, { settle: 600 });
      const wm = await wp.evaluate(`(${measure})({overlap:false})`);
      wm.text = await wp.evaluate(() => document.body.innerText);
      res.web = wm; res.wlog = wlog;
      if (VISUAL.includes(d.id)) await wp.screenshot({ path: `${D}shots/top/${p.id}__${d.id}__d__web.png` });
      await wctx.close();
    }
  } catch (e) { res.fatal = String(e.message).slice(0, 300); try { await b.close(); } catch (x) {} b = await L.browser(); }
  res.ms = Date.now() - t0;
  if (!res.fatal) fs.writeFileSync(file, JSON.stringify(res)); else fs.appendFileSync(D + 'fatal.log', p.id + ' ' + d.id + ' ' + res.fatal + '\n');
  console.log(p.id, d.id, res.ms, res.fatal || '');
}
await b.close();
