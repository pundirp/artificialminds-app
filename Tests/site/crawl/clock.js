// Runs in the page before its own scripts. The page's time stands still until the test lets it run, and chance is always the
// same, so that the same acts give the same outcomes on every machine. It also writes down what listens for a press or a key.
(() => {
  if (window.siteClock) return;
  const real = { set: window.setTimeout.bind(window), frame: window.requestAnimationFrame.bind(window), now: performance.now.bind(performance), Date: window.Date };
  const START = real.Date.UTC(2026, 11, 24, 15, 0, 0);          // every visit happens on 24 December 2026 at three in the afternoon
  let now = 0, id = 1;
  const timers = new Map(), frames = new Map();
  const due = (f, ms, every, more) => { ms = Math.max(0, +ms || 0); timers.set(++id, { f, at: now + ms, every: every ? Math.max(ms, 4) : 0, ms, more, id }); return id; };
  window.setTimeout = (f, ms, ...more) => due(f, ms, false, more);
  window.setInterval = (f, ms, ...more) => due(f, ms, true, more);
  window.clearTimeout = window.clearInterval = (n) => { timers.delete(n); };
  window.requestAnimationFrame = (f) => { frames.set(++id, f); return id; };
  window.cancelAnimationFrame = (n) => { frames.delete(n); };
  window.requestIdleCallback = (f) => due(() => f({ didTimeout: false, timeRemaining: () => 20 }), 1, false, []);
  window.cancelIdleCallback = window.clearTimeout;
  performance.now = () => now;
  window.Date = class extends real.Date { constructor(...a) { if (a.length) super(...a); else super(START + now); } static now() { return START + now; } };
  let seed = 20261224;
  Math.random = () => { seed = (seed + 0x6D2B79F5) | 0; let t = Math.imul(seed ^ (seed >>> 15), 1 | seed); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
  const call = (f, ...a) => { try { typeof f === 'function' ? f(...a) : (0, eval)(f); } catch (e) { real.set(() => { throw e; }, 0); } };
  // Lets the page's time run on by so many milliseconds. `step` is how far apart the drawn frames lie.
  const run = (ms, step = 50) => {
    const end = now + ms;
    while (now < end) {
      const next = Math.min(end, now + step);
      for (let k = 0; k < 5000; k++) {
        let t = null;
        for (const x of timers.values()) if (x.at <= next && (!t || x.at < t.at || (x.at === t.at && x.id < t.id))) t = x;
        if (!t) break;
        now = Math.max(now, t.at);
        if (t.every) t.at = now + t.every; else timers.delete(t.id);
        call(t.f, ...t.more);
      }
      now = next;
      const list = [...frames.values()]; frames.clear();
      for (const f of list) call(f, now);
    }
  };

  // ---- what is on its way: files, pictures and animations. The test waits for them and never for a length of time
  let pending = 0;
  const wait = (p) => { pending++; const over = () => { pending--; }; p.then(over, over); return p; };
  if (window.fetch) { const f = window.fetch; window.fetch = function (...a) { return wait(f.apply(window, a)); }; for (const k of ['json', 'text', 'blob', 'arrayBuffer']) { const g = Response.prototype[k]; Response.prototype[k] = function () { return wait(g.call(this)); }; } }
  if (HTMLImageElement.prototype.decode) { const d = HTMLImageElement.prototype.decode; HTMLImageElement.prototype.decode = function () { return wait(d.call(this)); }; }
  const coming = new Set();
  const over = (e) => coming.delete(e.target);
  document.addEventListener('load', over, true); document.addEventListener('error', over, true);
  let moved = 0;
  new MutationObserver((l) => {
    moved += l.length;
    for (const m of l) for (const e of m.addedNodes) if (e.nodeType === 1) for (const x of e.matches('script[src],link[rel=stylesheet]') ? [e] : e.querySelectorAll('script[src],link[rel=stylesheet]')) if (!x.sheet && !(performance.getEntriesByName(x.src || x.href) || []).length) coming.add(x);
  }).observe(document, { subtree: true, childList: true, attributes: true, characterData: true });

  // A drawing by the graphics card is drawn while the page opens and looked at then. Afterwards it rests: it would cost most of the time.
  for (const G of [window.WebGLRenderingContext, window.WebGL2RenderingContext]) if (G) for (const k of ['drawArrays', 'drawElements', 'drawArraysInstanced', 'drawElementsInstanced']) { const f = G.prototype[k]; if (f) G.prototype[k] = function (...a) { if (window.siteClock.drawing !== false) return f.apply(this, a); }; }

  // ---- what listens
  const heard = new Map(), add = EventTarget.prototype.addEventListener;
  EventTarget.prototype.addEventListener = function (type, f, o) { if (this && this.nodeType === 1 && f) { if (!heard.has(this)) heard.set(this, new Set()); heard.get(this).add(type); } return add.call(this, type, f, o); };

  // Scrolling is at once, never a glide: else the reader would be judged on the way.
  const flat = new CSSStyleSheet(); flat.replaceSync('*{scroll-behavior:auto!important}'); document.adoptedStyleSheets = [flat];
  const calm = (o) => o && typeof o === 'object' ? { ...o, behavior: 'instant' } : o;
  for (const k of ['scrollTo', 'scrollBy', 'scroll']) for (const o of [window, Element.prototype]) { const f = o[k]; if (f) o[k] = function (...a) { return f.apply(this === undefined ? window : this, a.length === 1 ? [calm(a[0])] : a); }; }
  const into = Element.prototype.scrollIntoView; Element.prototype.scrollIntoView = function (o) { return into.call(this, typeof o === 'object' ? calm(o) : o); };

  // Ends every movement that has an end, and holds the ones that go on for ever at their first picture.
  const still = () => {
    let n = 0;
    for (const a of document.getAnimations()) {
      const end = a.effect && a.effect.getComputedTiming().endTime;
      if (Number.isFinite(end)) { if (a.playState === 'running' || a.playState === 'paused' && a.pending) { try { a.finish(); n++; } catch { /* it has no end after all */ } } }
      else if (a.playState !== 'paused') { a.pause(); a.currentTime = 0; }
    }
    return n;
  };
  const frame = () => new Promise((f) => { let done = false; const go = () => { if (!done) { done = true; f(); } }; real.frame(() => real.set(go, 0)); real.set(go, 500); });
  const quiet = () => pending <= 0 && !coming.size && [...document.images].every((i) => i.complete || i.loading === 'lazy' && !near(i) || !i.currentSrc && !i.src);
  const near = (i) => { if (!i.checkVisibility || !i.checkVisibility()) return false; const r = i.getBoundingClientRect(); return r.bottom > -50 && r.top < innerHeight + 50; };
  // Until nothing is on its way, nothing moves and nothing was written for three looks in a row.
  // However often it has to look, the page's time moves on by the same span: `ms` and 400 more.
  const settle = async (ms = 1500, step = 50) => {
    const from = real.now(), end = now + ms + 400; let calmLooks = 0;
    // What was asked for before is there first: an answer never comes in the middle of the time that runs now.
    for (await frame(); !quiet() && real.now() - from < 20000;) await new Promise((f) => real.set(f, 10));
    if (ms) run(ms, step);
    while (calmLooks < 3 && real.now() - from < 20000) {
      const n = moved, ended = still();
      await frame();
      if (!quiet()) { calmLooks = 0; await new Promise((f) => real.set(f, 15)); continue; }
      if (ended || moved !== n) { calmLooks = 0; if (now + 100 <= end) run(100, 50); } else if (++calmLooks === 3 && now < end) { const m = moved; run(end - now, 50); still(); await frame(); if (moved !== m) calmLooks = 0; }
    }
    if (now < end) run(end - now, 50);
    return real.now() - from < 20000;
  };
  // Each act starts at a full second of the page's time, so that a step more in one act does not reach the next.
  const align = () => { const to = Math.ceil(now / 1000) * 1000; if (to > now) run(to - now, 50); };
  // Waits that a page has set for once: how long until the next one, or nothing.
  const next = () => { let t = Infinity; for (const x of timers.values()) if (!x.every && x.at < t) t = x.at; return t - now; };
  window.siteClock = { hold: wait, frame, align, run, settle, next, heard, real, get now() { return now; }, get moved() { return moved; }, pending: () => [pending, [...coming].map((x) => x.src || x.href)] };
})();
