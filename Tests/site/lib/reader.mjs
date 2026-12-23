// A reader at a browser: opens a page of the local copy, presses, drags and types with a person's pauses, and writes down
// what does not go as the page promises. Every test gets one of these as `t`.
import fs from 'node:fs';
import path from 'node:path';
import { fontFile, standIns } from '../../pages/lib/fonts.mjs';

export const WIDTHS = { 375: 667, 768: 1024, 1280: 800 };
// The site's words are set in letters that Apple's devices have and Linux lacks. The app's page checks bring pinned letters of
// the same width, and the same ones serve here, so that every machine breaks the lines where an Apple reader's does.
const LETTERS = '/page-tests-font/';
let letters;
const COUNTER = /^(gc\.zgo\.at|[\w-]+\.goatcounter\.com)$/;       // the visit counter, the one outside host a page may ask

export class Reader {
  constructor(run, job) {
    Object.assign(this, run, job);          // site, base, browser, engine, out, report / test, page (a file name), width
    this.phone = this.width < 600;
    this.touch = this.phone && this.engine !== 'firefox';        // Playwright has no phone mode for Firefox
    this.asked = []; this.trouble = []; this.outside = []; this.shots = 0;
  }

  async open(address = this.page, { scripts = true, calm = false, storage } = {}) {
    if (this.context) await this.context.close();
    this.context = await this.browser.newContext({ viewport: { width: this.width, height: WIDTHS[this.width] }, javaScriptEnabled: scripts, reducedMotion: calm ? 'reduce' : 'no-preference',
      ...(this.touch ? { hasTouch: true, isMobile: true } : {}), serviceWorkers: 'block', storageState: storage });
    // Nothing leaves this machine: an address that is not the local copy is written down and refused.
    await this.context.route((u) => /^https?:$/.test(u.protocol) && !u.href.startsWith(this.base), (route) => {
      const u = new URL(route.request().url());
      if (COUNTER.test(u.host)) this.asked.push(u.host); else this.outside.push({ host: u.host, kind: route.request().resourceType(), top: route.request().isNavigationRequest() });
      return route.abort();
    });
    await this.context.route((u) => u.pathname.startsWith(LETTERS), (route) => { const f = fontFile(new URL(route.request().url()).pathname); return f ? route.fulfill({ status: 200, contentType: 'font/woff2', body: fs.readFileSync(f) }) : route.abort(); });
    if (scripts) await this.context.addInitScript((css) => {
      const add = () => { if (!document.documentElement) return false; const s = document.createElement('style'); s.textContent = css; (document.head || document.documentElement).append(s); return true; };
      if (!add()) new MutationObserver((_, o) => { if (add()) o.disconnect(); }).observe(document, { childList: true });
    }, letters ||= standIns());
    this.p = await this.context.newPage();
    this.listen(this.p);
    this.p.setDefaultTimeout(9000);
    await this.p.goto(this.base + address, { waitUntil: 'load', timeout: 45000 });
    // Firefox never answers a question that waits when scripts are off, so the letters are waited for with scripts alone.
    if (scripts) await this.p.evaluate(() => document.fonts.ready.then(() => 0)).catch(() => {});
    await this.pause(250);
    return this.p;
  }

  listen(p) {
    const ours = (u) => u && !u.startsWith(this.base);
    p.on('pageerror', (e) => this.trouble.push(`a script on the page stopped with an error: ${String(e.message).slice(0, 160)}`));
    p.on('console', (m) => { if (m.type() === 'error' && !ours(m.location().url) && !/goatcounter|gc\.zgo\.at/.test(m.text())) this.trouble.push(`the browser reports an error: ${m.text().replaceAll(this.base, '/').slice(0, 160)}`); });
    p.on('response', (r) => { if (r.status() >= 400 && r.url().startsWith(this.base)) this.trouble.push(`a file the page asks for is not there: ${decodeURI(r.url().slice(this.base.length))}`); });
    p.on('requestfailed', (r) => { if (r.url().startsWith(this.base) && !/abort|cancel|NS_BINDING/i.test(r.failure()?.errorText || '')) this.trouble.push(`a file did not load: ${decodeURI(r.url().slice(this.base.length))}`); });
  }

  async close() { if (this.context) await this.context.close().catch(() => {}); }

  pause(ms) { return new Promise((f) => setTimeout(f, ms)); }

  // ---- what goes in the report
  // says: what a reader would see. key: the fault without numbers that change, for known-faults.json. by: its size.
  async fault(says, { id = this.test.id, key, by, box, shot = true, page = this.page } = {}) {
    const f = { id, page, width: this.width, engine: this.engine, says, key: key || says, ...(by === undefined ? {} : { by }) };
    if (shot && this.p && this.shots < 6 && !this.p.isClosed()) {
      const name = [id, page.split('/').pop().replace('.html', ''), this.width, this.engine, ++this.shots].join('-') + '.png';
      try {
        if (box) await this.p.evaluate(([x, y, w, h]) => { const d = document.createElement('div'); d.id = 'site-test-mark'; d.style.cssText = `position:absolute;left:${x - 2}px;top:${y - 2}px;width:${w}px;height:${h}px;outline:2px solid #d00;z-index:2147483647;pointer-events:none`; document.documentElement.append(d); scrollTo({ top: Math.max(0, y - innerHeight / 2), behavior: 'instant' }); }, box);
        await this.p.screenshot({ path: path.join(this.out, name), timeout: 8000 });
        if (box) await this.p.evaluate(() => document.getElementById('site-test-mark')?.remove());
        f.shot = name;
      } catch { /* the picture is a help, the words are the report */ }
    }
    this.report.faults.push(f);
  }
  async expect(ok, says, more) { if (!ok) await this.fault(says, more); return !!ok; }
  did(id = this.test.id, n = 1) { this.report.did[id] = (this.report.did[id] || 0) + n; }
  note(says, id = this.test.id) { this.report.notes.push({ id, page: this.page, says }); }
  ask(says) { this.report.questions.push({ id: this.test.id, page: this.page, says }); }

  // Waits until something is true on the page. Returns whether it came true.
  async until(what, arg, ms = 5000) { return this.p.waitForFunction(what, arg, { timeout: ms, polling: 60 }).then(() => true, () => false); }
  async sees(where, ms = 5000) { return this.at(where).waitFor({ state: 'visible', timeout: ms }).then(() => true, () => false); }
  async gone(where, ms = 5000) { return this.at(where).waitFor({ state: 'hidden', timeout: ms }).then(() => true, () => false); }
  at(where) { return typeof where === 'string' ? this.p.locator(where).first() : where; }
  async words(where) { return ((await this.at(where).innerText()) || '').replace(/[\s\u00a0]+/g, ' ').trim(); }

  // ---- hands
  // Brings a thing into the middle of the window and waits until it lies still.
  async reach(where) {
    const l = this.at(where);
    await l.waitFor({ state: 'visible' });
    const far = await l.evaluate((e) => { const r = e.getBoundingClientRect(); return r.top < 90 || r.bottom > innerHeight - 90; });
    if (far) await l.evaluate((e) => { let fixed = false, slides = false; for (let a = e; a && !fixed; a = a.parentElement) { const s = getComputedStyle(a); if (a !== e && /auto|scroll/.test(s.overflowY) && a.scrollHeight > a.clientHeight + 1) slides = true; if (/fixed|sticky/.test(s.position)) fixed = true; } const r = e.getBoundingClientRect(); if (!fixed || slides || r.bottom < 0 || r.top > innerHeight) e.scrollIntoView({ block: 'center', behavior: 'instant' }); });
    let last = '';
    for (let i = 0; i < 40; i++) {
      const now = JSON.stringify(await l.boundingBox());
      if (now === last) break;
      last = now;
      await this.pause(70);
    }
    const b = JSON.parse(last);
    if (!b || b.width < 1 || b.height < 1) throw new Error('has no size on the page');
    return b;
  }
  // The point of a control that a finger or the mouse can hit. Throws in a reader's words when something lies over it.
  async spot(where) {
    const l = this.at(where);
    let b = await this.reach(l);
    const look = () => l.evaluate((e) => {
      const list = [...e.getClientRects()].filter((r) => r.width > 1 && r.height > 1).concat(e.getBoundingClientRect());
      for (const r of list) for (const [u, v] of [[.5, .5], [.3, .5], [.7, .5], [.5, .25], [.5, .75]]) {
        const x = r.left + r.width * u, y = r.top + r.height * v, h = document.elementFromPoint(x, y);
        if (h && (h === e || e.contains(h) || (h.closest('label') && h.closest('label').control === e))) return { x, y };
      }
      const r = list.at(-1), h = document.elementFromPoint(r.left + r.width / 2, r.top + r.height / 2);
      return { over: h ? h.tagName.toLowerCase() + (h.id ? '#' + h.id : '') + (h.getAttribute('class') ? '.' + h.getAttribute('class').split(' ')[0] : '') : 'the edge of the window' };
    });
    // What covers a control may be on its way out, on a slow machine for a second or two. A reader waits as well.
    let hit = await look();
    for (let i = 0; hit.over && i < 10; i++) { await this.pause(250); b = await this.reach(l); hit = await look(); }
    if (hit.over) throw new Error(`cannot be pressed: ${hit.over} lies over it at ${Math.round(b.x)}, ${Math.round(b.y)}`);
    return hit;
  }
  async press(where, { calm = 260 } = {}) {
    const { x, y } = await this.spot(where);
    const had = await this.p.evaluate(() => { if (window.siteTestClicks === undefined) { window.siteTestClicks = 0; addEventListener('click', () => { window.siteTestClicks++; }, true); } return new Promise((f) => requestAnimationFrame(() => requestAnimationFrame(() => f(window.siteTestClicks)))); }).catch(() => 0);
    if (this.touch) await this.p.touchscreen.tap(x, y);
    else { await this.p.mouse.move(x - 6, y - 4); await this.pause(60); await this.p.mouse.move(x, y); await this.pause(60); await this.p.mouse.down(); await this.pause(90); await this.p.mouse.up(); }
    // A busy machine hands the press to the page late: the pause a reader makes starts when the page has it.
    await this.p.waitForFunction((n) => window.siteTestClicks !== n, had, { timeout: 2500, polling: 40 }).catch(() => {});
    await this.pause(calm);
  }
  async tapAt(x, y) {
    if (this.touch) await this.p.touchscreen.tap(x, y); else { await this.p.mouse.move(x, y); await this.pause(50); await this.p.mouse.down(); await this.pause(80); await this.p.mouse.up(); }
    await this.pause(260);
  }
  // A slow drag with the mouse. A finger's drag is not made here: see the README, "What this cannot tell".
  async drag(from, to, { steps = 14, hold } = {}) {
    await this.p.mouse.move(from.x, from.y); await this.pause(80);
    await this.p.mouse.down(); await this.pause(120);
    for (let i = 1; i <= steps; i++) { await this.p.mouse.move(from.x + (to.x - from.x) * i / steps, from.y + (to.y - from.y) * i / steps); await this.pause(25); }
    if (hold) await hold();
    await this.pause(120); await this.p.mouse.up(); await this.pause(350);
  }
  async type(where, text) { await this.press(where); await this.at(where).pressSequentially(text, { delay: 45, timeout: 25000 }); }
  // Until what a press set in motion has come to its end. Motion that goes on for ever, such as a drawing's, does not count.
  async rest() { await this.until(() => !document.getAnimations().some((a) => a.playState === 'running' && Number.isFinite(a.effect?.getComputedTiming().endTime)), null, 6000); await this.pause(60); }
  // Until a thing has stopped moving: its box is the same three looks in a row.
  async still(where) { await this.rest(); let last = '', same = 0; for (let i = 0; i < 50 && same < 3; i++) { const now = JSON.stringify(await this.at(where).boundingBox()); same = now === last ? same + 1 : 0; last = now; await this.pause(80); } return JSON.parse(last); }
  async key(name, calm = 180) { await this.p.keyboard.press(name); await this.pause(calm); }

  // From the top of the page to its foot, a little less than a window at a time, as reading does it.
  async readThrough() {
    for (let i = 0; i < 400; i++) {
      const end = await this.p.evaluate(() => { const y = scrollY; scrollBy({ top: innerHeight * .85, behavior: 'instant' }); return Math.abs(scrollY - y) < 2; });
      await this.pause(45);
      if (end) break;
    }
  }
  async top() { await this.p.evaluate(() => scrollTo({ top: 0, behavior: 'instant' })); await this.pause(150); }
  // The band with Menu hides on the way down and comes back on the way up.
  async band() {
    for (let i = 0; i < 4; i++) {
      await this.p.evaluate(() => scrollBy({ top: -160, behavior: 'instant' })); await this.pause(250);
      if (await this.until(() => { const b = document.querySelector('.am-band'); return b && b.getBoundingClientRect().top > -2; }, null, 1500)) return;
    }
    throw new Error('the bar at the top of the page did not come back after a scroll up');
  }

  // A sentence that tells the reader what to do must be there to read, above the thing it is about.
  async orientation(sentence, control, pattern) {
    const s = this.at(sentence), there = await s.isVisible().catch(() => false);
    if (!await this.expect(there, 'the sentence that says what to do is not on the page')) return;
    if (pattern) await this.expect(pattern.test(await this.words(s)), `the sentence that says what to do now reads "${(await this.words(s)).slice(0, 90)}" and no longer tells it`);
    const before = await s.evaluate((e, c) => !!(e.compareDocumentPosition(c) & Node.DOCUMENT_POSITION_FOLLOWING), await this.at(control).elementHandle());
    await this.expect(before, 'the sentence that says what to do comes after the thing it is about');
  }
  // Runs f, which leads to another page, and gives back that page (a new tab, or this one) once it has loaded.
  async follow(f, file) {
    // The front page answers at the bare address as well.
    const there = (u) => u.startsWith(this.base + encodeURI(file)) || (file === 'index.html' && u.split('#')[0] === this.base), from = this.p.url();
    const tab = this.context.waitForEvent('page', { timeout: 15000 }).then(async (p) => { this.listen(p); await p.waitForLoadState('domcontentloaded'); return p; });
    const same = this.p.waitForURL((u) => u.href !== from && there(u.href), { timeout: 15000, waitUntil: 'domcontentloaded' }).then(() => this.p);
    tab.catch(() => {}); same.catch(() => {});
    await f();
    const p = await Promise.any([tab, same]).catch(() => null);
    if (!p) return null;
    return there(p.url()) ? p : null;
  }
}

export const code = (name) => fs.readFileSync(new URL(name, import.meta.url), 'utf8');
