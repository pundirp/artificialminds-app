// Reproduces the app's reader (SiteWebView.swift, ReaderView.swift, ExperimentsView.swift at main 3336efd) in Playwright WebKit.
import { webkit } from '/home/claude/am-mock/node_modules/playwright/index.mjs';
import fs from 'node:fs';
import path from 'node:path';

export const SITE = '/home/claude/web2/site-new/';
const REPO = '/home/claude/blind/d4/repo/';
const readerJS = fs.readFileSync(REPO + 'Contract/reader.js', 'utf8');
const readerCSS = fs.readFileSync(REPO + 'Contract/reader.css', 'utf8');
const swift = fs.readFileSync(REPO + 'App/Reader/SiteWebView.swift', 'utf8');
const BUNDLE = Object.fromEntries(Object.entries(JSON.parse(fs.readFileSync(REPO + 'Pages/manifest.json', 'utf8')).pages).map(([k, v]) => [k, v.name]));
// chromeCSS and chromeJS, taken out of the Swift source verbatim (Swift """ strings; \\ -> \ ).
function swiftBlock(name) {
  const a = swift.indexOf('static let ' + name + ' = """');
  const s = swift.indexOf('\n', a) + 1;
  const e = swift.indexOf('"""', s);
  let body = swift.slice(s, e);
  // strip the common 4-space indentation of a Swift multi-line string
  body = body.split('\n').map(l => l.replace(/^    /, '')).join('\n');
  return body.replace(/\\\\/g, '\\');
}
export const chromeCSS = swiftBlock('chromeCSS');
export const chromeJS = swiftBlock('chromeJS');
const topFn = readerJS.slice(readerJS.indexOf('/* am-top-begin */') + 18, readerJS.indexOf('/* am-top-end */'));
// ExperimentScreen (sitting-13): tidyTop + its style rules + margin-bottom, and the root font size times the factor when > 1.001.
const expCSS = ".runhead, nav.topnav, p.backnav { display: none !important; } "
  + ".am-belongs { margin: .7em 0 0 !important; padding: 0 !important; font-size: .82rem; line-height: 1.35; font-variant-caps: small-caps; letter-spacing: .06em; color: #666666; } "
  + ".am-belongs a { color: inherit; text-decoration: none; }" + " .am-belongs { margin-bottom: .9em !important; }";
// The handler the app registers; the messages are kept for the test.
const fakeHandler = `window.__am = []; window.webkit = window.webkit || {}; window.webkit.messageHandlers = { am: { postMessage: function (m) { window.__am.push(JSON.parse(JSON.stringify(m))); } } };`;
// WKUserScript at document start runs once the document element exists (Apple's documentation); Playwright's init
// script runs earlier, so the same source waits for the document element.
const injectCSS = `(function(){function inj(){var s=document.createElement('style');s.setAttribute('data-am','');s.textContent=${JSON.stringify(chromeCSS + readerCSS)};(document.head||document.documentElement).appendChild(s);} if (document.documentElement) inj(); else new MutationObserver(function(r,o){ if (document.documentElement) { o.disconnect(); inj(); } }).observe(document,{childList:true});})();`;
// WKUserScript at document end: run when parsing ends (before DOMContentLoaded handlers that come later).
const atEnd = (src) => `document.addEventListener('readystatechange', function f(){ if (document.readyState === 'interactive') { document.removeEventListener('readystatechange', f); ${src} } });`;

export function readerInit() {
  return fakeHandler + '\n' + readerJS + '\n' + injectCSS + '\n' + atEnd(chromeJS);
}
export function experimentInit(factor = 1) {
  // sitting-14: the style at document start (waits for the document element, as WKUserScript does), tidyTop + size at end
  const size = "var r=document.documentElement;r.style.fontSize='';r.style.fontSize=(parseFloat(getComputedStyle(r).fontSize)*" + Math.min(factor, 1.35) + ")+'px';";
  const style = `(function(){function inj(){var s=document.createElement('style');s.textContent=${JSON.stringify(expCSS)};(document.head||document.documentElement).appendChild(s);} if (document.documentElement) inj(); else new MutationObserver(function(r,o){ if (document.documentElement) { o.disconnect(); inj(); } }).observe(document,{childList:true});})();`;
  const src = "(function(){" + topFn + "\ntidyTop();" + (factor > 1.001 ? size : "") + "})();";
  return style + "\n" + atEnd(src);
}
// The paper band ReaderView draws over the page (sitting-13): paper from the screen's top to the live safe top
// (status bar + bar when shown) and a 10-pt fade. Added for pictures only; a red hairline (the tester's mark, not the
// app's) shows where the bar ends.
export async function band(page, top, mark = true) {
  await page.evaluate(({ top, mark }) => {
    let d = document.getElementById('__amband'); if (d) d.remove();
    d = document.createElement('div'); d.id = '__amband';
    d.style.cssText = `position:fixed;left:0;right:0;top:0;height:${top + 10}px;z-index:2147483647;pointer-events:none;background:linear-gradient(#fff 0, #fff ${top}px, rgba(255,255,255,0) ${scrollY > 0 ? top + 10 : top}px);` + (mark ? `border:0;box-shadow:inset 0 -0px 0 0 transparent;` : '');
    if (mark) { const l = document.createElement('div'); l.style.cssText = `position:absolute;left:0;right:0;top:${top}px;height:1px;background:rgba(220,0,0,.55)`; d.appendChild(l); }
    document.documentElement.appendChild(d);
  }, { top, mark });
}
export async function unband(page) { await page.evaluate(() => { const d = document.getElementById('__amband'); if (d) d.remove(); }); }

const MIME = { html: 'text/html; charset=utf-8', css: 'text/css; charset=utf-8', js: 'text/javascript; charset=utf-8', json: 'application/json', webp: 'image/webp', jpg: 'image/jpeg', jpeg: 'image/jpeg', png: 'image/png', svg: 'image/svg+xml', woff2: 'font/woff2', ico: 'image/x-icon', gif: 'image/gif', mp4: 'video/mp4', xml: 'application/xml', txt: 'text/plain' };

export async function browser() { return webkit.launch(); }

// One context per device geometry.
export async function context(b, dev, log) {
  const ipad = dev.kind === 'ipad';
  const ctx = await b.newContext({
    viewport: { width: dev.w, height: dev.h }, deviceScaleFactor: ipad ? 2 : 3, isMobile: true, hasTouch: true,
    userAgent: ipad
      ? 'Mozilla/5.0 (iPad; CPU OS 26_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148'
      : 'Mozilla/5.0 (iPhone; CPU iPhone OS 26_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148',
    colorScheme: 'light', reducedMotion: dev.reduce ? 'reduce' : 'no-preference',
  });
  await ctx.route('**/*', async (route) => {
    const u = new URL(route.request().url());
    if (u.protocol === 'data:' || u.protocol === 'blob:') return route.continue();
    if (u.hostname !== 'artificial-minds.org' && u.hostname !== 'www.artificial-minds.org') {
      log && log.blocked.push(u.href.slice(0, 160));
      return route.abort('blockedbyclient');
    }
    const key = 'https://artificial-minds.org' + u.pathname;
    const bf = BUNDLE[key] || BUNDLE[decodeURI(key)];
    if (bf) {
      const ext0 = bf.split('.').pop().toLowerCase();
      return route.fulfill({ status: 200, body: fs.readFileSync(REPO + 'Pages/' + bf), headers: { 'content-type': MIME[ext0] || 'application/octet-stream', 'cache-control': 'no-store' } });
    }
    if (log) (log.notBundled = log.notBundled || []).push(u.pathname);
    if (dev.offline) return route.abort('internetdisconnected');
    let p = decodeURIComponent(u.pathname);
    if (p.endsWith('/')) p += 'index.html';
    const f = path.join(SITE, p);
    if (!f.startsWith(SITE) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) {
      log && log.missing.push(u.pathname);
      return route.fulfill({ status: 404, body: 'not found' });
    }
    const ext = f.split('.').pop().toLowerCase();
    return route.fulfill({ status: 200, body: fs.readFileSync(f), headers: { 'content-type': MIME[ext] || 'application/octet-stream', 'cache-control': 'no-store' } });
  });
  return ctx;
}

// Open a page as the reader does; mode 'reader' | 'experiment' | 'web' (the website, no app layer).
export async function open(ctx, url, mode, env, log, opts = {}) {
  const page = await ctx.newPage();
  if (mode === 'reader') await page.addInitScript({ content: readerInit() });
  if (mode === 'experiment') await page.addInitScript({ content: experimentInit(opts.factor || 1) });
  page.on('console', m => { if (m.type() === 'error' && log) log.console.push(m.text().slice(0, 200)); });
  page.on('pageerror', e => log && log.errors.push(String(e.message).slice(0, 200)));
  page.on('requestfailed', r => { if (log && r.url().includes('//artificial-minds.org')) log.failed.push(r.url().slice(0, 160) + ' ' + (r.failure() || {}).errorText); });
  await page.goto(url, { waitUntil: 'load', timeout: 45000 }).catch(e => log && log.errors.push('goto: ' + e.message.slice(0, 120)));
  if (mode === 'reader') {
    await page.waitForFunction(() => window.__am && window.__am.some(m => m.type === 'ready'), null, { timeout: 10000 }).catch(() => log && log.errors.push('no ready'));
    // the app answers 'ready' with env (SiteWebView Coordinator), then restore() (find for a text link)
    await page.evaluate((env) => window.__amReceive && window.__amReceive(Object.assign({ v: 1, type: 'env' }, env)), env);
    if (opts.findWords) await page.evaluate(([w, n, wi]) => window.__amReceive({ v: 1, type: 'find', words: w, prefix: n, within: wi }), [opts.findWords, opts.prefixCount || 0, opts.within || '']);
  }
  await page.evaluate(() => document.fonts && document.fonts.ready).catch(() => {});
  await page.waitForTimeout(opts.settle ?? 400);
  return page;
}
