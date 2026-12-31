// A reader at a browser: opens a page of the local copy, presses, drags and types with a person's pauses, and writes down
// what does not go as the page promises. Every test gets one of these as `t`.
import fs from 'node:fs';
import path from 'node:path';
import { factsOf } from './facts.mjs';
import { fontFile, standIns } from '../../pages/lib/fonts.mjs';

export const WIDTHS = { 375: 667, 768: 1024, 1280: 800 };
// How much longer than a person a wait may take before it counts as "it did not come". A wait ends as soon as the thing is
// there, so patience costs time only when something is broken. A busy machine needs it.
const PATIENCE = 4;
// The site's words are set in letters that Apple's devices have and Linux lacks. The app's page checks bring pinned letters of
// the same width, and the same ones serve here, so that every machine breaks the lines where an Apple reader's does.
const LETTERS = '/page-tests-font/';
let letters;
const COUNTER = /^(gc\.zgo\.at|[\w-]+\.goatcounter\.com)$/;       // the visit counter, the one outside host a page may ask

export class Reader {
  constructor(run, job) {
    // What the runner hangs on the reader must not take the place of one of its functions: a note called `again` once did, and every second visit broke.
    for (const k of [...Object.keys(run), ...Object.keys(job)]) if (k in Reader.prototype) throw new Error(`the runner notes "${k}" on a visit, and that is a function of the reader (lib/reader.mjs)`);
    Object.assign(this, run, job); this.run = run; this.job = job;          // site, old, base, browser, engine, out, walks, report / test, page (a file name), width
    this.phone = this.width < 600;
    this.touch = this.phone && this.engine !== 'firefox';        // Playwright has no phone mode for Firefox
    this.count = {}; this.mine = new Map(); this.asked = []; this.trouble = []; this.outside = []; this.shots = 0;
  }

  // Refused messages and the like: what a test brings about on purpose is taken out of `trouble` by the words it names.
  excuse(pattern) { this.excused = pattern; }
  // Script errors, lost files and outside requests of the whole visit, whatever was pressed. run.mjs asks after every test.
  tell() {
    const list = [...new Set(this.trouble.filter((x) => !this.excused?.test(x)))].map((x) => [x, x]);
    for (const h of new Set(this.outside.map((o) => o.host))) list.push([`the page asks an outside address for something: ${h}`, `OUTSIDE ${h}`]);
    if (this.asked.some((h) => h === 'gc.zgo.at') && this.asked.filter((h) => h !== 'gc.zgo.at').length > 6) list.push(['the visit counter is asked again and again', 'COUNTER']);
    return list;
  }

  async open(address = this.page, { scripts = true, calm = false, dark = false, storage } = {}) {
    await this.close();
    this.context = await this.browser.newContext({ viewport: { width: this.width, height: WIDTHS[this.width] }, javaScriptEnabled: scripts, reducedMotion: calm ? 'reduce' : 'no-preference', colorScheme: dark ? 'dark' : 'light',
      ...(this.touch ? { hasTouch: true, isMobile: true } : {}), serviceWorkers: 'block', storageState: storage });
    // Nothing leaves this machine: an address that is not the local copy is written down and refused.
    await this.context.route((u) => /^https?:$/.test(u.protocol) && !u.href.startsWith(this.base), (route) => {
      const u = new URL(route.request().url());
      if (COUNTER.test(u.host)) this.asked.push(u.host); else this.outside.push({ host: u.host, url: u.href, kind: route.request().resourceType(), top: route.request().isNavigationRequest() });
      return route.abort();
    });
    await this.context.route((u) => u.pathname.startsWith(LETTERS), (route) => { const f = fontFile(new URL(route.request().url()).pathname); return f ? route.fulfill({ status: 200, contentType: 'font/woff2', body: fs.readFileSync(f) }) : route.abort(); });
    if (scripts) await this.context.addInitScript((css) => {
      const add = () => { if (!document.documentElement) return false; const s = document.createElement('style'); s.textContent = css; (document.head || document.documentElement).append(s); return true; };
      if (!add()) new MutationObserver((_, o) => { if (add()) o.disconnect(); }).observe(document, { childList: true });
    }, letters ||= standIns());
    if (this.before) await this.context.addInitScript(this.before);
    if (this.early) await this.early();
    this.p = await this.context.newPage();
    // What the page was asked last: when it never answers, the report says what that was.
    for (const k of ['evaluate', 'waitForFunction', 'reload', 'goto', 'setViewportSize']) { const f = this.p[k].bind(this.p); this.p[k] = (...a) => { this.asking = `${k} ${typeof a[0] === 'object' ? JSON.stringify(a[0]) : String(a[0]).replace(/\s+/g, ' ')}`.slice(0, 90); return f(...a); }; }
    this.coming = new Set();
    this.listen(this.p);
    this.p.setDefaultTimeout(30000);
    await this.p.goto(this.base + address, { waitUntil: 'load', timeout: 90000 });
    // Firefox never answers a question that waits when scripts are off, so the letters are waited for with scripts alone.
    if (scripts) await this.p.evaluate(() => document.fonts.ready.then(() => 0)).catch(() => {});
    await this.pause(250);
    return this.p;
  }

  // Safari's engine breaks now and then with "an internal error" when a page is loaded again while its pictures are still on their
  // way: 20 of 301 times when they were cut off, 0 of 311 when they had arrived. A window of another size asks for other pictures,
  // so the reader lets them arrive before leaving. After 10 seconds the reader goes on, and a file that never comes is told as lost.
  async arrived() {
    for (let calm = 0, k = 0; calm < 3 && k < 200; k++) { await this.pause(50); calm = this.coming.size ? 0 : calm + 1; }
  }
  async again() { await this.arrived(); await this.p.reload({ waitUntil: 'load' }); }

  listen(p) {
    p.on('request', (r) => this.coming.add(r));
    for (const over of ['requestfinished', 'requestfailed']) p.on(over, (r) => this.coming.delete(r));
    const ours = (u) => u && !u.startsWith(this.base);
    // Safari's engine calls a picture that was still on its way when the reader left "an access control" error. The address is
    // the site's own, so no such control exists.
    p.on('pageerror', (e) => / due to access control checks/.test(e.message) && e.message.includes(new URL(this.base).host) ? 0 : this.trouble.push(`a script on the page stopped with an error: ${String(e.message).slice(0, 160)}`));
    p.on('console', (m) => { if (m.type() === 'error' && !ours(m.location().url) && !/goatcounter|gc\.zgo\.at/.test(m.text())) this.trouble.push(`the browser reports an error: ${m.text().replaceAll(this.base, '/').slice(0, 160)}`); });
    p.on('response', (r) => { if (r.status() >= 400 && r.url().startsWith(this.base)) this.trouble.push(`a file the page asks for is not there: ${decodeURI(r.url().slice(this.base.length))}`); });
    p.on('requestfailed', (r) => { if (/encountered an internal error/i.test(r.failure()?.errorText || '')) this.broke = true; if (r.url().startsWith(this.base) && !/abort|cancel|NS_BINDING/i.test(r.failure()?.errorText || '')) this.trouble.push(`a file did not load: ${decodeURI(r.url().slice(this.base.length))}`); });
  }

  // A page that hangs may never answer its own closing: the run goes on without it.
  async close() { if (this.context) await Promise.race([this.context.close().catch(() => {}), this.pause(15000)]); }

  // What the site's files say: the right answers. lib/facts.mjs reads them.
  get facts() { return this.site.facts ||= factsOf(this.site); }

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
    this.add('faults', f);
  }
  // Something a reader expects. Given as a function it is asked again and again until it is so, because a busy machine shows
  // it late; it fails when it has not come true after a time in which any reader would have given up. `says` may be a function too:
  // then it is asked at the end, for what the page shows by then.
  async expect(ok, says, more) {
    if (typeof ok === 'function') {
      const f = ok, end = Date.now() + (this.missed > 2 ? 1500 : 9000); let why = null;      // a page that is broken all over is not waited for each time
      for (ok = false;;) {
        try { ok = await f(); why = null; } catch (e) { ok = false; why = e; }
        if (ok || Date.now() > end) break;
        await this.pause(120);
      }
      if (!ok && why && !/Timeout|destroyed|detached|not attached/i.test(why.message)) throw why;
    }
    if (!ok) this.missed = (this.missed || 0) + 1;
    if (!ok) await this.fault(typeof says === 'function' ? await says().catch((e) => `the page does not answer: ${e.message.slice(0, 80)}`) : says, more);
    return !!ok;
  }
  // Two texts are the same but for spaces and the shape of the quote marks.
  same(a, b) { const f = (x) => String(x ?? '').normalize('NFKC').replace(/[\u2018\u2019]/g, "'").replace(/[\u201c\u201d]/g, '"').replace(/[\s\u00a0\u00ad\u200b\u2011\u2014-]+/g, '').toLowerCase(); return f(a) === f(b); }
  starts(a, b) { const f = (x) => String(x ?? '').normalize('NFKC').replace(/[\u2018\u2019]/g, "'").replace(/[\u201c\u201d]/g, '"').replace(/[\s\u00a0\u00ad\u200b\u2011\u2014-]+/g, '').toLowerCase(); return f(b).length > 0 && f(a).startsWith(f(b)); }
  // What is other for a reader than on the site as it was: news, and no fault.
  change(says) { this.add('changes', { page: this.page, width: this.width, engine: this.engine, says }); }
  // What this visit told, so that it can be taken back when the visit is made again.
  add(list, x) { this.report[list].push(x); if (!this.mine.has(list)) this.mine.set(list, []); this.mine.get(list).push(x); }
  // The same reader at another copy of the site.
  twin(site, base) { return new Reader({ ...this.run, site, base, report: { did: {}, faults: [], notes: [], changes: [] } }, this.job); }
  did(id = this.test.id, n = 1) { this.report.did[id] = (this.report.did[id] || 0) + n; this.count[id] = (this.count[id] || 0) + n; }
  note(says, id = this.test.id) { this.add('notes', { id, page: this.page, says }); }

  // Waits until something is true on the page. Returns whether it came true.
  async until(what, arg, ms = 5000) { return this.p.waitForFunction(what, arg, { timeout: ms * PATIENCE, polling: 60 }).then(() => true, () => false); }
  async sees(where, ms = 5000) { return this.at(where).waitFor({ state: 'visible', timeout: ms * PATIENCE }).then(() => true, () => false); }
  at(where) { return typeof where === 'string' ? this.p.locator(where).first() : where; }
  async words(where) { return ((await this.at(where).innerText({ timeout: 6000 })) || '').replace(/[\s\u00a0]+/g, ' ').trim(); }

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
    for (let i = 0; hit.over && i < 40; i++) { await this.pause(250); b = await this.reach(l); hit = await look(); }
    if (hit.over) throw new Error(`cannot be pressed: ${hit.over} lies over it at ${Math.round(b.x)}, ${Math.round(b.y)} (${l})`);
    return hit;
  }
  async press(where, { calm = 260 } = {}) {
    const { x, y } = await this.spot(where);
    const had = await this.p.evaluate(() => { if (window.siteTestClicks === undefined) { window.siteTestClicks = 0; addEventListener('click', () => { window.siteTestClicks++; }, true); } return new Promise((f) => requestAnimationFrame(() => requestAnimationFrame(() => f(window.siteTestClicks)))); }).catch(() => 0);
    if (this.touch) await this.p.touchscreen.tap(x, y);
    else { await this.p.mouse.move(x - 6, y - 4); await this.pause(60); await this.p.mouse.move(x, y); await this.pause(60); await this.p.mouse.down(); await this.pause(90); await this.p.mouse.up(); }
    // A busy machine hands the press to the page late: the pause a reader makes starts when the page has it.
    await this.p.waitForFunction((n) => window.siteTestClicks !== n, had, { timeout: 10000, polling: 40 }).catch(() => {});
    await this.pause(calm);
  }
  async tapAt(x, y) {
    if (this.touch) await this.p.touchscreen.tap(x, y); else { await this.p.mouse.move(x, y); await this.pause(50); await this.p.mouse.down(); await this.pause(80); await this.p.mouse.up(); }
    await this.pause(260);
  }
  // A slow drag with a finger: a real touch in Chrome's engine, which obeys the page's own rules about scrolling (touch-action).
  // Safari's engine takes no such touch from here: there the page gets the events of one, and `swipes` asks for the rule itself.
  async fingerDrag(from, to, { steps = 14, hold } = {}) {
    const at = (i) => ({ x: from.x + (to.x - from.x) * i / steps, y: from.y + (to.y - from.y) * i / steps });
    if (this.engine === 'chromium') {
      const c = await this.context.newCDPSession(this.p), send = (type, p) => c.send('Input.dispatchTouchEvent', { type, touchPoints: p ? [{ x: p.x, y: p.y, id: 1, radiusX: 8, radiusY: 8, force: 1 }] : [] });
      await send('touchStart', from); await this.pause(130);
      for (let i = 1; i <= steps; i++) { await send('touchMove', at(i)); await this.pause(25); }
      if (hold) await hold();
      await this.pause(100); await send('touchEnd'); await c.detach();
    } else {
      await this.p.evaluate(({ x, y }) => { const e = document.elementFromPoint(x, y); window.siteTestFinger = (type, x, y) => { const names = { down: ['pointerdown', 'touchstart'], move: ['pointermove', 'touchmove'], up: ['pointerup', 'touchend'] }[type]; e.dispatchEvent(new PointerEvent(names[0], { bubbles: true, cancelable: true, composed: true, clientX: x, clientY: y, pointerId: 7, pointerType: 'touch', isPrimary: true, button: type === 'move' ? -1 : 0, buttons: type === 'up' ? 0 : 1 }));
        const t = { identifier: 7, target: e, clientX: x, clientY: y, pageX: x + scrollX, pageY: y + scrollY }, v = new Event(names[1], { bubbles: true, cancelable: true }); Object.assign(v, { touches: type === 'up' ? [] : [t], targetTouches: type === 'up' ? [] : [t], changedTouches: [t] }); e.dispatchEvent(v); }; window.siteTestFinger('down', x, y); }, from);
      await this.pause(130);
      for (let i = 1; i <= steps; i++) { await this.p.evaluate(({ x, y }) => window.siteTestFinger('move', x, y), at(i)); await this.pause(25); }
      if (hold) await hold();
      await this.pause(100); await this.p.evaluate(({ x, y }) => window.siteTestFinger('up', x, y), to);
    }
    await this.pause(350);
  }
  // Whether a finger that starts at this point may move a thing up and down (or sideways) without the page scrolling instead.
  async swipes(x, y, way = 'pan-y') { return this.p.evaluate(([x, y, way]) => { for (let e = document.elementFromPoint(x, y); e; e = e.parentElement) { const a = getComputedStyle(e).touchAction; if (a === 'none') return true; if (a !== 'auto' && a !== 'manipulation' && !a.includes(way) && !(way === 'pan-y' && /pan-(up|down)/.test(a))) return true; const s = getComputedStyle(e); if (/auto|scroll/.test(s.overflowX + s.overflowY)) return false; } return false; }, [x, y, way]); }
  // Whether anything is drawn in a place of the page: a picture of it with one colour alone holds no words.
  async hasInk([x, y, w, h]) {
    const at = await this.p.evaluate(([x, y, h]) => { scrollTo({ top: Math.max(0, y - innerHeight / 2 + h / 2), behavior: 'instant' }); return { x: x - scrollX, y: y - scrollY, W: innerWidth, H: innerHeight }; }, [x, y, h]);
    const clip = { x: Math.max(0, at.x), y: Math.max(0, at.y) }; clip.width = Math.min(at.W - clip.x, w); clip.height = Math.min(at.H - clip.y, h);
    if (clip.width < 2 || clip.height < 2) return true;
    const png = (await this.p.screenshot({ clip, animations: 'disabled' })).toString('base64');
    return this.p.evaluate(async (png) => { const i = new Image(); i.src = 'data:image/png;base64,' + png; await i.decode(); const c = document.createElement('canvas'); c.width = i.width; c.height = i.height; const g = c.getContext('2d'); g.drawImage(i, 0, 0); const d = g.getImageData(0, 0, c.width, c.height).data; let lo = 255, hi = 0; for (let k = 0; k < d.length; k += 4) { const v = (d[k] + d[k + 1] + d[k + 2]) / 3; if (v < lo) lo = v; if (v > hi) hi = v; } return hi - lo > 40; }, png);
  }
  async type(where, text) { await this.press(where); await this.at(where).pressSequentially(text, { delay: 45, timeout: 25000 }); }
  // Until what a press set in motion has come to its end. Motion that goes on for ever, such as a drawing's, does not count.
  async rest() { await this.until(() => !document.getAnimations().some((a) => a.playState === 'running' && Number.isFinite(a.effect?.getComputedTiming().endTime)), null, 6000); await this.pause(60); }
  // Until a thing has stopped moving: its box is the same three looks in a row.
  async still(where) { await this.rest(); let last = '', same = 0; for (let i = 0; i < 50 && same < 3; i++) { const now = JSON.stringify(await this.at(where).boundingBox()); same = now === last ? same + 1 : 0; last = now; await this.pause(80); } return JSON.parse(last); }
  async key(name, calm = 180) { await this.p.keyboard.press(name); await this.pause(calm); }

  // From the top of the page to its foot, a little less than a window at a time, as reading does it. Gives back how far the page
  // itself moved the reader back up, or 0.
  async readThrough() {
    let at = 0, back = 0;
    for (let i = 0; i < 400; i++) {
      const [was, now] = await this.p.evaluate(() => { const y = scrollY; scrollBy({ top: innerHeight * .85, behavior: 'instant' }); return [y, scrollY]; });
      if (at - was > 200) back = Math.max(back, Math.round(at - was)); at = now;
      await this.pause(45);
      if (Math.abs(now - was) < 2) break;
    }
    return back;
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
    const tab = this.context.waitForEvent('page', { timeout: 60000 }).then(async (p) => { this.listen(p); await p.waitForLoadState('domcontentloaded'); return p; });
    const same = this.p.waitForURL((u) => u.href !== from && there(u.href), { timeout: 60000, waitUntil: 'domcontentloaded' }).then(() => this.p);
    tab.catch(() => {}); same.catch(() => {});
    await f();
    const p = await Promise.any([tab, same]).catch(() => null);
    if (!p) return null;
    return there(p.url()) ? p : null;
  }
}

export const code = (name) => fs.readFileSync(new URL(name, import.meta.url), 'utf8');
