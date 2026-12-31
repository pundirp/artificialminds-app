// Opens a bundled page in WebKit with the app's own layer on it, at a window size and a text size.
// Every file comes from Pages/. Nothing can reach the network: each request is answered here or refused, and the
// browser's proxy is a closed port besides.
import fs from 'node:fs';
import path from 'node:path';
import { appLayer } from './app-layer.mjs';
import { fontFile, standIns } from './fonts.mjs';

const SITE = 'https://artificial-minds.org';
const MIME = { html: 'text/html; charset=utf-8', css: 'text/css; charset=utf-8', js: 'text/javascript; charset=utf-8', json: 'application/json', webp: 'image/webp',
  jpg: 'image/jpeg', jpeg: 'image/jpeg', png: 'image/png', svg: 'image/svg+xml', woff2: 'font/woff2', gif: 'image/gif', mp4: 'video/mp4', ico: 'image/x-icon' };

export async function launch() {
  const { webkit } = await import('playwright');
  return webkit.launch({ proxy: { server: 'http://127.0.0.1:9' } });
}

// The site's pages in the bundle, with what the app's index says about each.
export function site(root) {
  const json = (p) => JSON.parse(fs.readFileSync(path.join(root, p), 'utf8'));
  // The bundle's two shelves: the pages with their files, and the pictures the app's own lists use (the rows at an essay's end).
  const files = Object.fromEntries([
    ...Object.entries(json('Starter/files/manifest.json').files).map(([k, v]) => [k, 'Starter/files/' + v]),
    ...Object.entries(json('Pages/manifest.json').pages).map(([k, v]) => [k, 'Pages/' + v.name])]);
  const pieces = json('Starter/app.json').pieces, layer = appLayer(root);
  const byPath = new Map(pieces.map((p) => [new URL(p.url).pathname, p]));
  const pages = Object.entries(files).filter(([, f]) => f.startsWith('Pages/') && f.endsWith('.html')).map(([url]) => {
    const at = new URL(url).pathname, piece = byPath.get(at);
    return { url, at, id: at.split('/').pop().replace('.html', ''), kind: piece ? piece.kind : 'page', piece };
  });
  const bundled = new Set(pages.map((p) => p.at));
  const lost = pieces.filter((p) => !bundled.has(new URL(p.url).pathname)).map((p) => p.url);
  if (lost.length) throw new Error('Starter/app.json names pages that are not in Pages/manifest.json: ' + lost.join(', '));
  if (!pages.length) throw new Error('Pages/manifest.json holds no page');
  const read = (p) => fs.readFileSync(path.join(root, files[p.url]), 'utf8');
  return { root, files, pieces: byPath, pages, read, layer, fonts: standIns() };
}

// WKUserScript's two moments. At document start the page's root element exists; Playwright's script runs a little before.
const atStart = (js) => `(function(){function go(){${js}} if (document.documentElement) go(); else new MutationObserver(function(r,o){ if (document.documentElement) { o.disconnect(); go(); } }).observe(document,{childList:true});})();`;
const atEnd = (js) => `document.addEventListener('readystatechange', function f(){ if (document.readyState === 'interactive') { document.removeEventListener('readystatechange', f); ${js} } });`;
const style = (css) => atStart(`var s=document.createElement('style');s.setAttribute('data-am','');s.textContent=${JSON.stringify(css)};(document.head||document.documentElement).appendChild(s);`);
const handler = 'window.__am=[];window.webkit=window.webkit||{};window.webkit.messageHandlers={am:{postMessage:function(m){window.__am.push(JSON.parse(JSON.stringify(m)));}}};';

// size.scale: the screen's points to a point of the page. A check that looks at places alone takes 1, which draws faster.
// motion: 'reduce' (Reduce Motion on, as every page is measured) or 'no-preference'.
export async function open(browser, s, target, size, factor, motion = 'reduce') {
  const experiment = target.kind === 'experiment', notes = [];
  const context = await browser.newContext({ viewport: { width: size.width, height: size.height }, deviceScaleFactor: size.scale || 2, isMobile: true, hasTouch: true,
    reducedMotion: motion, colorScheme: 'light', serviceWorkers: 'block' });
  await context.route('**/*', async (route) => {
    const url = new URL(route.request().url());
    if (url.protocol === 'blob:') return route.continue();     // a picture the page itself made, no file of the site
    if (url.origin !== SITE) return route.abort();     // the app's rule list refuses every other host too
    const font = fontFile(url.pathname);
    if (font) return route.fulfill({ status: 200, contentType: MIME.woff2, body: fs.readFileSync(font) });
    const file = s.files[SITE + url.pathname] || s.files[SITE + decodeURI(url.pathname)];
    if (!file) { notes.push('MISSING ' + url.pathname); return route.fulfill({ status: 404, body: '' }); }
    return route.fulfill({ status: 200, contentType: MIME[file.split('.').pop()] || 'application/octet-stream', body: fs.readFileSync(path.join(s.root, file)) });
  });
  const page = await context.newPage();
  // WebKit's note that it tells one more size with the next picture is no fault in an experiment, which measures itself anew at each
  // text size: no script stops, and the page is measured when it is at rest. Every other error counts, there too.
  page.on('pageerror', (e) => { if (!experiment || e.message !== 'ResizeObserver loop completed with undelivered notifications.') notes.push('SCRIPT ' + String(e.message).slice(0, 160)); });
  await page.addInitScript({ content: "window.__pageTestResizes = 0; window.addEventListener('resize', function () { window.__pageTestResizes++; });" });
  await page.addInitScript({ content: style(s.fonts) });
  if (experiment) await page.addInitScript({ content: style(s.layer.experiment.style) + atEnd(s.layer.experiment.end(factor)) });
  else await page.addInitScript({ content: handler + '\n' + s.layer.essay.start + '\n' + style(s.layer.essay.style) + '\n' + atEnd(s.layer.essay.end) });
  await page.goto(target.url, { waitUntil: 'load', timeout: 60000 });
  if (experiment) {
    if (!await page.evaluate(() => typeof window.__amExperimentType === 'function')) throw new Error("the app's experiment script did not run");
    await page.evaluate((b) => document.documentElement.style.setProperty('--am-bottom', b + 'px'), size.bottom);
  } else {
    await page.waitForFunction(() => window.__am.some((m) => m.type === 'ready'), null, { timeout: 15000 })
      .catch(() => { throw new Error('reader.js never said "ready"'); });
    const p = target.piece, textMax = (p && p.textMax) || 1.35;
    await page.evaluate((m) => window.__amReceive(m), { v: 1, type: 'env', text: factor, textMax, insets: { top: size.top, bottom: size.bottom, side: 0 }, reduceMotion: motion === 'reduce', assistive: false, platform: 'ios' });
    if (p) {
      await page.evaluate((m) => window.__amReceive(m), { v: 1, type: 'ending', chapters: contents(p).map((c) => c.id), sections: (p.appendix || []).map((a) => ({ id: a.id, title: a.title })) });
    }
  }
  // Read once from top to bottom, so that pictures and parts that wait for the reader are there. Then every fold opens, and
  // each part of the appendix is read once and closed again, as the page has them.
  await page.evaluate(async () => {
    document.querySelectorAll('details').forEach((d) => { d.open = true; });
    const frame = () => new Promise((f) => requestAnimationFrame(f));
    for (let y = 0; y < document.documentElement.scrollHeight; y += innerHeight * 2) { scrollTo(0, y); await frame(); }
    for (const p of window.APX2M ? APX2M.parts : []) {
      if (!p.row.checkVisibility()) continue;      // an experiment has its appendix on its last screen
      p.btn.click();
      for (const b of p.blocks) { b.scrollIntoView(); await frame(); }
      for (let y = scrollY, to = p.row.getBoundingClientRect().top + y; y > to; y -= innerHeight * 2) { scrollTo(0, y); await frame(); }
      p.btn.click();
    }
    scrollTo(0, 0);
    await document.fonts.ready;
    if (!document.fonts.check('16px "Iowan Old Style"')) throw new Error('the stand-in fonts did not load');
  });
  await settle(page, notes);
  return { page, notes, close: () => context.close() };
}

// What the app's Contents lists of an essay before its appendix: each chapter and its numbered sections, in the page's order.
export const contents = (piece) => (piece.chapters || []).flatMap((c) => [c, ...(c.sections || [])]);

// How many points short a box reads right after it was made 100 points taller. A page that sizes its boxes from each other
// needs 0: when a transition holds the new height back, it reads the old one and comes to rest at a chance layout.
export async function heldBack(p, selector) {
  return p.page.evaluate((q) => {
    const e = document.querySelector(q);
    if (!e) return -1;
    const own = e.style.minHeight, before = e.getBoundingClientRect().height;
    e.style.minHeight = before + 100 + 'px';
    const short = Math.round(before + 100 - e.getBoundingClientRect().height);
    e.style.minHeight = own;
    return short;
  }, selector);
}

// Opens the part of the appendix with this number by its row, or closes the open one (-1), and says how many there are.
export async function openPart(p, k) {
  return p.page.evaluate(async (k) => {
    const parts = window.APX2M ? APX2M.parts : [], one = k < 0 ? parts.find((q) => q.open) : parts[k];
    if (one && one.open !== (k >= 0)) one.btn.click();
    for (let i = 0; i < 3; i++) await new Promise((f) => requestAnimationFrame(f));
    return parts.length;
  }, k);
}

export async function setText(p, target, factor) {
  await p.page.evaluate(({ experiment, factor }) => {
    if (experiment) window.__amExperimentType(factor); else window.__amReceive({ v: 1, type: 'text', factor });
  }, { experiment: target.kind === 'experiment', factor });
  await settle(p.page, p.notes);
}

// Until the page is at rest, by three signs together, for four looks in a row:
//   1. No transition or animation with an end is still to finish. With Reduce Motion on, an experiment gives every element
//      a transition of .01 ms on every property, so a new text size goes down the page one level a frame, for a second or
//      more, and its boxes can rest between two levels.
//   2. No resize event came. After a new text size the app sends one, so that an experiment measures itself again.
//   3. The boxes stand where they stood.
// Two frames are drawn before each look, and not time alone: reader.js puts a crowded figure back to the site's own size
// in the next frame, and on a busy machine a quarter of a second can pass without one.
async function settle(page, notes) {
  const still = await page.evaluate(async () => {
    await document.fonts.ready;
    const moving = () => document.getAnimations().filter((a) => a.playState === 'running' && a.effect && Number.isFinite(a.effect.getComputedTiming().endTime)).length;
    const look = () => { let n = document.documentElement.scrollHeight, k = 0; document.querySelectorAll('figure, .panel, .stage, h2, nav.cr').forEach((e) => { const r = e.getBoundingClientRect(); n += (r.top + r.height * 3 + r.width * 7) * (++k % 97); }); return Math.round(n) + ' ' + window.__pageTestResizes; };
    const frame = () => new Promise((f) => requestAnimationFrame(() => requestAnimationFrame(() => setTimeout(f, 60))));
    let last = look(), calm = 0;
    for (const until = performance.now() + 20000; calm < 4 && performance.now() < until;) { await frame(); const now = look(); calm = now === last && !moving() ? calm + 1 : 0; last = now; }
    return calm >= 4;
  });
  if (!still) notes.push('RESTLESS the page was still changing its layout 20 seconds after it had loaded');
}
