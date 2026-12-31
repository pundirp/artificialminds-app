// Walks one page as a curious reader: finds everything that can be pressed, typed in, dragged or pointed at, acts on each,
// and writes down what the page then shows (outcomes.mjs says what it is compared with).
import { code } from '../lib/reader.mjs';
import { words } from '../lib/site.mjs';
import { hintsFor } from './pages.mjs';

export const EYES = ['../crawl/clock.js', '../crawl/eyes.js', '../crawl/diff.js'].map(code).join('\n');
const LAST = /^(close|done|back|cancel|\u00d7|skip)\b|close$/i, SEVERAL = 120;
const short = (s, n = 60) => s.length > n + 50 ? `${s.slice(0, n)}\u2026 [${s.length} letters, ${sum(s)}]` : s;
const sum = (s) => { let h = 5381; for (let i = 0; i < s.length; i++) h = (Math.imul(h, 33) ^ s.charCodeAt(i)) >>> 0; return h.toString(36); };
// The same without the sizes that a script set: they hang on the letters of the machine.
const loose = (l) => sum(l.map((x) => / (set|drawing:) /.test(x) ? x.replace(/-?\d+(\.\d+)?/g, '0') : x).join('\n'));

export class Walk {
  constructor(t) {
    this.t = t; this.hints = hintsFor(t.page); this.acts = []; this.done = new Map(); this.paths = new Map(); this.trails = new Map(); this.away = new Set();
    this.info = new Map(); this.changed = new Map(); this.missed = new Map(); this.classes = new Map(); this.seenSigns = new Set(); this.closers = []; this.last = null; this.canvases = []; this.rules = []; this.fits = []; this.boxes = 0; this.lays = 0; this.read = 0; this.saw = new Set(); this.opened = new Set(); this.counts = new Map(); this.began = Date.now(); this.met = new Set();
  }
  get p() { return this.t.p; }
  // The last thing pressed, and with it every press since the page was loaded. A way on that takes several presses in any order, as the
  // four words of The Grammar Trap, is reached by all of them alone. A link that leads away is no press of this
  // page: a reader who took it is on another one, so no way back passes through it, and what shows only after it stays red.
  get last() { return this.latest; }
  set last(v) { if (v && this.away.has(v[0])) return; this.latest = v; this.trail = v ? [...this.trail, v[0]] : []; }
  in(f, a) { return this.p.evaluate(f, a); }
  // What a reader has seen so far is kept over a new load of the page.
  async keep() { if (this.p && !this.p.isClosed() && this.walked) for (const x of await this.in(() => window.siteEyes ? siteEyes.met() : [])) this.met.add(x); this.walked = true; }

  async open({ address = this.t.page, storage, record = false } = {}) {
    const t = this.t;
    t.before = EYES + (record ? '' : '\nwindow.siteClock.drawing = false;');
    await this.keep(); this.guard = false; t.early = this.hints.before && (() => this.hints.before(this));
    await t.open(address, { storage });
    // A press that would lead away is noted, and the reader stays.
    await t.context.route((u) => this.guard && u.href.startsWith(t.base) && /(\/|\.html)$/.test(u.pathname), (route) => { const q = route.request(); if (!q.isNavigationRequest()) return route.fallback(); (this.sent ||= []).push(`the reader to ${decodeURI(q.url().slice(t.base.length))}`); return route.fulfill({ status: 204, body: '' }); });
    // A press may open another tab in spite of that: it is noted and closed.
    t.context.on('page', (p) => p.close().catch(() => {}));
    if (this.hints.stub) await this.hints.stub(this);
    this.guard = true;
    await this.in(() => siteClock.settle(2500));
    this.stood = await this.in(() => JSON.stringify(history.state) + location.hash);          // Back from here leaves the page
    // Down the page once, so that what waits for the reader's eye has come.
    await this.in(async () => { for (let k = 0; k < 400; k++) { const y = scrollY; scrollBy({ top: innerHeight * .9, behavior: 'instant' }); if (Math.abs(scrollY - y) < 2) break; await new Promise((f) => siteClock.real.frame(f)); siteClock.run(60, 60); } await siteClock.settle(1500); scrollTo({ top: 0, behavior: 'instant' }); await siteClock.settle(600); siteStep.look(); });
    if (this.ticks) await this.in((l) => l.forEach((x) => siteStep.ticking.add(x)), this.ticks);
    this.last = null;
    if (record) await this.first();
  }
  // The page as it opens, and what it does when the reader only waits.
  async first() {
    const s = await this.in(() => { const s = siteStep.look(); return { lines: s.lines, shapes: s.shapes.map(([p, l]) => [p, l.length, siteEyes.hash(JSON.stringify(l))]), landing: siteEyes.landing(), type: siteEyes.type(), canvases: siteEyes.canvases() }; });
    this.canvases = s.canvases;
    await this.check('the page opens', null, { lines: s.lines.map(([p, k, w]) => `${p} ${k === 'text' ? '' : k + ' '}${w}`) });
    const had = await this.in(() => siteEyes.covered());
    await this.in(() => { siteClock.drawing = false; });
    this.ticks = [];
    const waits = [], moving = new Set();
    for (const [ms, step, says] of [[4000, 100, '4 seconds'], [56000, 500, 'a minute'], [600000, 5000, 'eleven minutes']]) { const w = await this.in(([ms, step]) => siteStep.waits(ms, step), [ms, step]); waits.push(...w.lines.map((l) => `after ${says}: ${l}`)); w.moving.forEach((x) => moving.add(x)); this.ticks.push(...w.places); await this.check(`the reader waits ${says}`, null, { lines: w.lines }); const over = !had && await this.in(() => siteEyes.covered()); if (over && !this.rules.some((x) => x.says.startsWith('unasked'))) this.rules.push({ what: `the reader waits ${says}`, says: `unasked, ${over} of the window` }); }
    this.ticks = [...new Set([...this.ticks, ...(this.hints.ticks || [])])]; await this.in((l) => l.forEach((x) => siteStep.ticking.add(x)), this.ticks);
    const lines = s.lines.filter(([p, k]) => !moving.has(`${p} ${k}`)).map(([p, k, w, l]) => `${p} ${k === 'text' ? `"${w}"` : `${k} ${short(w, 100)}`}${l && l.length < 90 && k === 'text' ? ` ~ ${l}` : ''}`);
    this.write('the page opens', [`title: ${s.landing.title}`, `its words are set in ${s.type}`, ...lines, ...s.shapes.filter(([p]) => !moving.has(p + ' drawing')).map(([p, n, h]) => `${p} drawing of ${n} shapes (${h})`)], { limit: 4000 });
    this.write('the reader waits', [...waits, ...[...moving].sort().map((x) => `it moves by itself: ${x}`)]);
  }
  write(what, lines, more = {}) {
    const limit = more.limit || 1000;
    for (const [from, to] of this.hints.alike || []) lines = lines.map((l) => l.replace(from, to));
    if (lines.length > limit) lines = [...lines.slice(0, limit), `and ${lines.length - limit} more (${loose(lines.slice(limit))})`];
    const n = (this.counts.get(what) || 0) + 1; this.counts.set(what, n); if (n > 1) what += ` (${n})`;
    this.acts.push({ what, lines });
    if (process.env.SITE_SHOW) console.log(`${((Date.now() - (this.clock || Date.now())) / 1000).toFixed(2)} s ${what.slice(0, 150)}`);
    this.clock = Date.now();
  }

  // The things in sight. How each was reached is kept, so that it can be reached again.
  async controls() { const l = await this.in(() => siteEyes.controls()); for (const c of l) { this.info.set(c.name, c); if (!this.paths.has(c.name)) { this.paths.set(c.name, this.last ? [...(this.paths.get(this.last[0]) || []), ...Array(this.last[1]).fill(this.last[0])] : []); if (!this.trails.has(c.name)) this.trails.set(c.name, this.trail); } } return l; }
  // Left alone, with the reason. A rule with `few` takes the first ones of its kind and leaves the rest.
  skipped(name) { return this.hints.skip.find((s) => { if (s.touch && !this.t.touch || !new RegExp(s.what).test(name)) return false; if (!s.few || this.done.get(name)) return !s.few; const took = [...this.done.keys()].filter((x) => new RegExp(s.what).test(x)).length; return took >= s.few; }); }

  // ---- acts
  async act(what, f, { link = false, ms = 1500, patience = 12000, quiet = false, by, anew = false } = {}) {
    await this.in((a) => siteStep.ready(a), anew);
    this.sent = []; this.heard = true;
    await f(); const heard = this.heard;
    let r = await this.in((o) => siteStep.done(o), { link, ms, patience });
    // Safari's engine takes a hundred new addresses from a page in half a minute and no more. No reader is that fast, and the walk is.
    if (this.t.engine === 'webkit' && (r.address || r.stands?.hash)) { const at = Date.now(); this.pace = [...(this.pace || []).filter((x) => at - x < 31000), at]; if (this.pace.length > 80) { await this.t.pause(31500 - (at - this.pace[0])); this.pace = []; } }
    if (this.t.coming.size) { await this.t.arrived(); const m = await this.in((o) => siteStep.done(o), { ms: 50, patience: 0 }); r = { ...m, lines: [...r.lines, ...m.lines], leaves: r.leaves || m.leaves, stands: r.stands || m.stands }; }
    for (const o of this.t.outside.filter((o) => o.top)) this.sent.push(`the reader to ${o.url}`);
    this.t.outside = this.t.outside.filter((o) => !o.top);
    // A key that the page does not take scrolls it, as the browser likes: that is no outcome of the page.
    if (/\bkey \w+/.test(what) && r.stands && r.stands.hash === (this.hash || '')) r.stands = null; this.hash = r.stands ? r.stands.hash : this.hash;
    const lines = await this.in(([r, sent]) => siteStep.phrase(r, sent), [r, this.sent]);
    r.lines = lines;
    if (!quiet || lines.length) this.write(what, lines.length ? lines : [heard ? 'nothing changes' : 'the page never heard of it, and nothing changes']);
    if (r.stored && by && by.kind !== 'link') (this.keepers ||= new Set()).add(by.name);
    if (r.lay) { this.lays++; await this.whole(what); }
    await this.check(what, by, r);
    return r;
  }
  // What opened over the page lies whole in the window. The same words cut in the same box are told once.
  async whole(what) { const f = await this.in(() => siteEyes.fits()); if (!f) return; this.boxes++; this.read += f.read; if (f.read) this.opened.add(f.name); for (const x of f.bad) { const says = `in ${f.box}, ${x}`; if (!this.fits.some((y) => y.says === says)) this.fits.push({ what, says }); } }
  // The rules that need no memory: for every page that a link's place is there, and for some what crawl/checks.mjs knows of them.
  async check(what, by, r) {
    if (by?.kind === 'link' && by.href.includes('#') && r.stands && (r.stands.lost || r.stands.shut) && !/#(search|from-menu|q=|wk-)/.test(by.href)) this.rules.push({ what, says: r.stands.shut ? 'the part it names stays shut' : 'the place it names is not on the page' });
    if (this.hints.check) for (const says of await this.hints.check(this, { what, by, r }) || []) this.rules.push({ what, says });
  }
  async spot(n) {
    let s = await this.in((n) => siteEyes.spot(n), n);
    if (s.over) { await this.in(() => siteClock.settle(600)); s = await this.in((n) => siteEyes.spot(n), n); }
    if (s.moved) { await this.in(() => siteClock.settle(200)); s = await this.in((n) => siteEyes.spot(n), n); }
    return s;
  }
  async sure(kind, f) { const n = await this.in((k) => siteStep.came[k], kind); await f(); this.heard = await this.in(([k, n]) => siteStep.arrived(k, n), [kind, n]); if (this.t.touch) await this.t.pause(50); }
  key(k) { return this.sure('keydown', () => this.p.keyboard.press(k)); }
  click(x, y) { const m = this.p; return this.sure('click', async () => { if (this.t.touch) await this.tap(x, y); else { await m.mouse.move(x - 2, y - 1); await m.mouse.move(x, y); await m.mouse.down(); await m.mouse.up(); } }); }
  // Two taps on one place within 0.4 seconds are a double tap, for Safari and for a page that takes the second one away. Both go by the time of the
  // finger, which is real time, also where the page's own clock is held. The walk never means a double tap, so its finger waits half a second.
  async tap(x, y) { const l = this.tapped, wait = l && Math.hypot(l.x - x, l.y - y) < 45 ? 500 - (Date.now() - l.at) : 0; if (wait > 0) await this.t.pause(wait); await this.p.touchscreen.tap(x, y); this.tapped = { x, y, at: Date.now() }; }
  async press(n, what, o = {}) {
    const s = await this.spot(n);
    if (s.x === undefined) return { over: s.over || 'it is gone' };
    // The mouse is there before the look, so that what a pointer alone does is no part of the press.
    if (!this.t.touch) { await this.in(() => siteStep.ready()); await this.p.mouse.move(s.x - 2, s.y - 1); await this.p.mouse.move(s.x, s.y);
      const h = await this.in(() => siteStep.done({ ms: 120, patience: 0 })), lines = h.lines.filter((l) => !/ now looks | mark /.test(l)); if (lines.length && !/pressed \d+ times$/.test(what)) { this.write(`${what}, pointed at`, lines); await this.check(what, o.by, h); } }
    // A picture that came late may have moved the thing: the hand follows.
    const q = await this.in((n) => siteEyes.spot(n), n); if (q.x !== undefined && (Math.abs(q.x - s.x) > 2 || Math.abs(q.y - s.y) > 2)) { Object.assign(s, q); if (!this.t.touch) await this.p.mouse.move(s.x, s.y); await this.in(() => siteClock.settle(0)); }
    return { ...await this.act(what, () => this.click(s.x, s.y), { anew: !this.t.touch, ...o }), at: s };
  }

  // One thing, tried in every way that its kind allows.
  async use(c) {
    const name = c.name, kind = c.kind;
    if (c.disabled) return this.over(c, 'cannot be used now', true);
    if (kind === 'slider') return this.slide(c, name);
    if (kind === 'field') return this.fields(c, name);
    if (kind === 'list') return this.choose(c, name);
    const [before, lay] = await this.in(() => [siteStep.sign(), siteEyes.overlays().length]);
    let r = await this.press(c.n, name, { link: kind === 'link', by: c });
    if (r.over) return this.over(c, r.over === 'it is gone' ? r.over : `${r.over} lies over it`);
    this.done.set(name, true); if (kind === 'link' && r.leaves) this.away.add(name);
    if (kind === 'link' && (r.leaves || r.stands || r.same)) { if (!r.same) this.last = [name, 1]; return; }
    const did = r.lines.filter((l) => l !== 'nothing changes');
    if (did.length) { this.changed.set(name, new Set(did.map((l) => l.replace(/^(gone: |after [\d.]+ seconds: )/, '').split(/ (?:"|control|drawing|set|mark|picture|heard|canvas|a drawing)/)[0]).filter((x) => x.includes('#')))); }
    this.last = [name, 1];
    if (r.lay > lay && kind !== 'link') { this.openers = (this.openers || new Set()).add(name); return; }        // what it opened is looked at first
    if (!did.length && kind === 'thing' && c.cls !== 'card') { await this.around(c, name); }
    // Pressed again while something new comes: a sequence is walked to its end. A switch is pressed twice.
    const bald = (l) => l.join('\n').replace(/\[\d+ letters, \w+\]/g, '').replace(/\d+/g, '0'), said = ['', bald(r.lines)];
    const signs = [before, r.sign]; this.seenSigns.add(before).add(r.sign);
    for (let k = 2; did.length && k <= SEVERAL && !this.hints.once?.test(name); k++) {
      const s = await this.in((n) => siteEyes.spot(n), c.n);
      if (s.x === undefined || (await this.in((n) => siteEyes.describe(n)?.disabled, c.n))) break;
      const again = await this.press(c.n, `${name}, pressed ${k} times`, { by: c });
      if (again.over) break;
      const novel = !this.seenSigns.has(again.sign); this.seenSigns.add(again.sign); signs.push(again.sign); said.push(bald(again.lines));
      this.last = [name, k];
      if (again.lines[0] === 'nothing changes' || k === 2 && again.sign === signs[0] || k >= 4 && (!novel || said[k] === said[k - 2])) break;
    }
  }
  over(c, why, final = false) { this.paths.delete(c.name); this.missed.set(c.name, why); if (final) this.done.set(c.name, false); return 'over'; }
  // A picture or a field of points: pressed, and pointed at, in twelve places.
  async around(c, name) {
    const s = await this.spot(c.n); if (s.x === undefined || s.w * s.h < 4000) return;
    for (const v of [.2, .5, .85]) for (const u of [.1, .35, .6, .9]) await this.act(`${name}, pressed at ${u * 100}% across and ${v * 100}% down`, () => this.click(s.l + s.w * u, s.t + s.h * v));
  }
  async slide(c, name) {
    this.done.set(name, true); this.last = [name, 1];
    const at = () => this.in((n) => { const e = siteEyes.find(n); return e ? +(e.getAttribute('aria-valuenow') ?? e.value) : NaN; }, c.n), key = (k) => async () => { await this.in((n) => siteEyes.find(n).focus({ preventScroll: true }), c.n); await this.key(k); };
    const step = async (k, more = '') => { await this.act(`${name}, key ${k}${more}`, key(k), { by: c }); return at(); };
    await step('Home'); let up = 'ArrowUp', v = await at(), w = await step('ArrowUp', ' from the first place');
    if (w === v) { up = 'ArrowRight'; w = await step('ArrowRight', ' from the first place'); }
    const [lo, hi] = await this.in((n) => { const e = siteEyes.find(n); return [+(e.getAttribute('aria-valuemin') ?? e.min), +(e.getAttribute('aria-valuemax') ?? e.max)]; }, c.n), few = hi - lo <= 40;
    for (let k = 2; k <= (few ? hi - lo + 1 : 5); k++) { const from = await at(), to = await step(up, ` to place ${k + 1}`); if (from === to && from < hi) this.rules.push({ what: `${name}, key ${up}`, says: `it stays at ${from} of ${lo} to ${hi}` }); }
    await step('End'); await step(up, ' at the last place');
    for (let k = 1; k <= 3; k++) { const down = up === 'ArrowUp' ? 'ArrowDown' : 'ArrowLeft', from = await at(), to = await step(down, `, ${k} back`); if (from === to && from > lo) this.rules.push({ what: `${name}, key ${down}`, says: `it stays at ${from} of ${lo} to ${hi}` }); }
    this.sliders = [...(this.sliders || []), { c, name, up, lo, hi }];
    // By hand: a press on its track, and a drag from its handle, at a spread of places with both ends.
    let box;
    const measure = async () => { box = await this.in(([n, q]) => { const e = siteEyes.find(n); let b = q ? document.querySelector(q) : e; if (!q) for (let a = e; a && a !== document.body; a = a.parentElement) if (['pointerdown', 'mousedown', 'touchstart'].some((x) => siteClock.heard.get(a)?.has(x))) { b = a; break; } const r0 = b.getBoundingClientRect(); if (r0.top < 60 || r0.bottom > innerHeight) b.scrollIntoView({ block: r0.height > innerHeight - 60 ? 'start' : 'center' }); const r = b.getBoundingClientRect(); return { x: r.left, y: r.top, w: r.width, h: r.height, tall: e.getAttribute('aria-orientation') === 'vertical' || r.height > r.width, H: innerHeight }; }, [c.n, this.hints.track?.[c.id]]); };
    await measure();
    const point = (u) => box.tall ? [box.x + box.w * (this.hints.across?.[c.id] ?? .5), Math.min(box.H - 6, box.y + box.h * u)] : [box.x + box.w * u, box.y + box.h / 2];
    const spread = [.01, .13, .26, .38, .5, .63, .77, .88, .99];
    if (!this.hints.noTrack?.includes(c.id)) for (const u of spread) { await measure(); await this.act(`${name}, its track pressed at ${Math.round(u * 100)}%`, () => this.click(...point(u)), { by: c }); }
    if (!this.t.touch) {
      for (const u of [.2, .5, .8]) {
        await measure();
        const h = await this.in(([n, q]) => { const e = q ? document.querySelector(q) : siteEyes.find(n), r = e.getBoundingClientRect(); return [r.left + r.width / 2, r.top + r.height / 2]; }, [c.n, this.hints.handle?.[c.id]]);
        await this.act(`${name}, dragged to ${u * 100}%`, async () => { const [x, y] = point(u), m = this.p.mouse; await m.move(...h); await m.down(); for (let i = 1; i <= 8; i++) { await m.move(h[0] + (box.tall ? 0 : (x - h[0]) * i / 8), h[1] + (box.tall ? (y - h[1]) * i / 8 : 0)); await this.in(() => siteClock.run(32, 16)); } await m.up(); }, { by: c });
      }
      await measure();
      for (const u of [.02, .3, .55, .98]) await this.act(`${name}, pointed at ${Math.round(u * 100)}%`, async () => { const [x, y] = point(u); await this.p.mouse.move(x - 3, y); await this.p.mouse.move(x, y); }, { quiet: true, by: c });
      await this.p.mouse.move(2, 2);
    }
  }
  async type(c, words) { const s = await this.spot(c.n); if (s.x === undefined) return s.over || 'it is gone'; await this.in((n) => { const e = siteEyes.find(n); e.focus({ preventScroll: true }); e.select?.(); }, c.n); await this.key('Delete'); if (words) if (words.length > 90) await this.p.keyboard.insertText(words); else await this.p.keyboard.type(words); }
  async fields(c, name) {
    this.done.set(name, true);
    for (const w of this.hints.type?.[c.id] || this.hints.type?.['*'] || ['a small test']) {
      const why = {}; await this.act(`${name}, "${w.slice(0, 40)}"${w.length > 40 ? ` (${w.length} letters)` : ''} typed`, async () => { why.over = await this.type(c, w); }, { by: c });
      if (why.over) return this.over(c, `${why.over} lies over it`);
      this.changed.set(name, new Set());
    }
    if (await this.in((n) => { const e = siteEyes.find(n); return !!e && e.localName === 'input' && siteEyes.visible(e); }, c.n)) { const r = await this.act(`${name}, then key Enter`, () => this.key('Enter'), { by: c }); if (r.lines.some((l) => l !== 'nothing changes')) (this.enters ||= new Set()).add(name); }
    this.last = [name, 1];
  }
  async choose(c, name) {
    this.done.set(name, true);
    const n = await this.in((n) => siteEyes.find(n).options.length, c.n), pick = n <= 30 ? Array.from({ length: n }, (_, i) => i) : [...new Set([0, 1, 2, ...Array.from({ length: 12 }, (_, i) => Math.round((i + 1) * (n - 1) / 12)), n - 1])];
    if (n > 30) this.note(`${name} has ${n} choices: ${pick.length} are chosen, and the whole list stands in the recording as one sum`);
    for (const i of pick) { const w = await this.in(([n, i]) => siteEyes.own(siteEyes.find(n).options[i].textContent), [c.n, i]); await this.act(`${name}, "${w}" chosen`, async () => { await this.in(([n, i]) => { const e = siteEyes.find(n); e.focus({ preventScroll: true }); e.selectedIndex = i; e.dispatchEvent(new Event('input', { bubbles: true })); e.dispatchEvent(new Event('change', { bubbles: true })); }, [c.n, i]); }, { by: c }); }
    await this.in((n) => { const e = siteEyes.find(n); e.selectedIndex = 0; e.dispatchEvent(new Event('change', { bubbles: true })); }, c.n); await this.in(() => siteClock.settle(200));
  }
  note(says) { (this.notes ||= new Set()).add(says); }

  // Something lies over the rest: the ways to put it away are taken in turn, and each is written down.
  async putAway() {
    const ways = ['Escape', 'button', 'Back', 'beside'], over = await this.in(() => { const e = siteEyes.overlays().at(-1); return e ? siteEyes.place(e) : ''; });
    for (let k = 0; k < 4; k++) {
      const way = ways[(this.turn = (this.turn ?? -1) + 1) % 4], had = await this.in(() => siteStep.sign());
      if (way === 'button') { const l = (await this.controls()).filter((c) => LAST.test(c.words) && c.kind === 'button'); let hit = false; for (const c of l.reverse()) { const s = await this.spot(c.n); if (s.x !== undefined) { await this.act(`${over || 'what lies over the page'} put away by ${c.name}`, () => this.click(s.x, s.y)); hit = true; break; } } if (!hit) continue; }
      else if (way === 'Back') { if (!await this.in((was) => (!!history.state || location.hash.length > 1) && JSON.stringify(history.state) + location.hash !== was, this.stood)) continue; await this.act(`${over || 'what lies over the page'} put away by the browser's Back`, async () => { await this.in(() => { history.back(); }); }); }
      else if (way === 'beside') { if (this.hints.noBeside) continue; await this.act(`${over || 'what lies over the page'} put away by a press beside it`, () => this.click(3, Math.round(this.p.viewportSize().height / 2))); }
      else await this.act(`${over || 'what lies over the page'} put away by ${way}`, () => this.key(way));
      if (await this.in(() => siteStep.sign()) !== had) return true;
    }
    return false;
  }

  // ---- the whole page
  async all() {
    await this.open({ record: true });
    await this.explore();
    // What the page keeps for the reader: what led to it is used once more, and the page is loaded again.
    if (this.keepers) { const used = [...this.done.keys()].filter((x) => this.done.get(x) && this.info.get(x)?.kind !== 'link'), last = used.findLastIndex((x) => this.keepers.has(x)); await this.open({}); for (const name of used.slice(Math.max(0, last - 9), last + 1)) await this.redo(name, 3000); await this.reloaded('after what it keeps was chosen'); }
    await this.pointing();
    await this.keys();
    await this.pairs();
    if ([...this.info.keys()].some((x) => !this.done.has(x) && !this.skipped(x))) { await this.open({}); this.blocked = new Set(); await this.explore(); }      // what showed for the first time on the way
    for (const g of this.hints.games || []) await this.game(g);
    return this.result(await this.never());
  }
  async explore() {
    let stuck = 0; const replayed = new Map(), limit = Date.now() + 1000 * 700;
    for (let k = 0; k < 6000; k++) {
      if (Date.now() > limit) { this.rules.push({ what: 'the walk', says: 'the page has more to press than there is time for: the walk was not over' }); break; }
      const list = await this.controls(), fresh = list.filter((c) => !this.done.has(c.name) && !this.skipped(c.name)), at = fresh.filter((c) => !this.blocked?.has(c.name));
      // What lies on top comes first, and in it the way out comes last.
      const top = at.length > 1 ? await this.in((l) => { for (const o of siteEyes.overlays().reverse()) { const own = l.filter((n) => { const e = siteEyes.find(n); return e && o.contains(e); }); if (own.length) return own; } return []; }, at.map((c) => c.n)) : [];
      const pool = top.length ? at.filter((c) => top.includes(c.n)) : at, want = at.find((c) => c.name === this.wanted), c = want || pool.find((c) => !LAST.test(c.words)) || pool[0]; this.wanted = null;
      // A panel that covers the page has nothing new in it: its keys are tried once, and it is put away.
      const over = c && !top.length && c !== want ? await this.in((n) => { const o = siteEyes.overlays().at(-1); return o && siteEyes.spot(n).over ? siteEyes.place(o) : ''; }, c.n) : '';
      if (over && stuck < 3) {
        if (!(this.keyed ||= new Set()).has(over)) { this.keyed.add(over); for (const k of this.hints.openKeys || ['ArrowRight', 'ArrowRight', 'ArrowRight', 'ArrowLeft', 'ArrowLeft', 'ArrowLeft', 'ArrowDown', 'ArrowUp', 'Home', 'End']) await this.act(`${over} is open, key ${k}`, () => this.key(k), { quiet: true }); }
        stuck = await this.putAway() ? 0 : stuck + 1; continue;
      }
      // Links that nothing listens to are taken in one go.
      const plain = c && c !== want && c.kind === 'link' && !c.listens.length ? pool.filter((x) => x.kind === 'link' && !x.listens.length).slice(0, Math.min(150, ...this.hints.skip.filter((s) => s.few && new RegExp(s.what).test(c.name)).map((s) => s.few))) : [];
      if (plain.length > 1) {
        let used = 0;
        for (const r of await this.in((l) => siteStep.links(l), plain.map((x) => x.n))) { const x = plain.find((x) => x.n === r.n); if (r.over === 'it is gone') continue; if (r.over) { this.paths.delete(x.name); this.over(x, `${r.over} lies over it`); (this.blocked ||= new Set()).add(x.name); continue; } used++; this.done.set(x.name, true); if (r.leaves) this.away.add(x.name); if (!r.same) this.last = [x.name, 1]; this.missed.delete(x.name); this.write(x.name, r.lines); await this.check(x.name, x, r); }
        if (used) stuck = 0; else if (stuck++ > 2) for (const x of plain) (this.blocked ||= new Set()).add(x.name);
        continue;
      }
      if (c) {
        if (await this.use(c) !== 'over') { this.blocked = new Set(); this.missed.delete(c.name); stuck = 0; } else if (!this.done.has(c.name)) (this.blocked ||= new Set()).add(c.name);
        continue;
      }
      if (fresh.length && stuck < 2 && (this.cleared = (this.cleared || 0) + 1) < 12) { stuck++; this.blocked = new Set(); if (await this.putAway()) stuck = 0; continue; }
      // Things that were in sight once and are not now: the way to them is walked again from the start.
      const lost = [...this.info.keys()].find((name) => !this.done.has(name) && (replayed.get(name) || 0) < (this.allOf(name) ? 5 : 4) && !this.skipped(name));
      if (!lost) break;
      stuck = 0; this.blocked = new Set();
      if (await this.reopen(this.paths.get(lost), lost)) { this.wanted = lost; continue; }
      replayed.set(lost, (replayed.get(lost) || 0) + 1);
      // The bar that floats over an opened part of the appendix was perhaps first seen on another way: the part's own button knows the way.
      const twin = /^button "(Back to the essay|Close)"$/.test(lost) && [...this.paths].find(([x, p]) => /^#apx2-\w+ button "Back to the essay"$/.test(x) && p.length), path = this.paths.get(lost);
      // Then: one step less; without waiting at each step, for what shows only until its time is over; from the middle of the page; and
      // with every press that came before the thing was first in sight.
      const k = replayed.get(lost); await this.again(k === 5 ? this.allOf(lost) : twin ? twin[1] : k === 2 ? path.slice(0, -1) : path, { patience: k === 3 ? 0 : 12000, down: k === 4 }); if (await this.lookFor(lost)) this.wanted = lost;
    }
  }
  // Every press since the page was loaded, where that is more than the way that was tried, and no more than sixty.
  allOf(name) { const t = this.trails.get(name) || []; return t.length && t.length <= 60 && t.join() !== (this.paths.get(name) || []).join() ? t : null; }
  // A panel that closed at the last press is opened again by the thing that opened it, once for each thing that is still in it.
  async reopen(path, lost) {
    if (!path.length || (this.tried ||= new Set()).has(lost)) return false;
    this.tried.add(lost);
    const seen = new Map((await this.controls()).map((c) => [c.name, c.n])); let from = path.length - 1; while (from >= 0 && !seen.has(path[from])) from--;
    if (from < 0 || path.length - from > 4) return false;
    for (const name of path.slice(from)) {
      await this.redo(name, 0);
    }
    return this.lookFor(lost);
  }
  // Some things show when the reader has scrolled a little further: a few steps down from where the last press led.
  async lookFor(name) {
    for (let k = 0; k < 5; k++) { const n = await this.number(name); if (n !== undefined && (await this.spot(n)).x !== undefined) return true; await this.in(() => { scrollBy({ top: innerHeight * .6, behavior: 'instant' }); return siteClock.settle(200); }); }
    return false;
  }
  // Loads the page anew and takes the same steps without writing them down.
  async again(path, { patience = 12000, down = false } = {}) {
    await this.open({});
    if (down) await this.in(async () => { scrollTo({ top: document.documentElement.scrollHeight / 2, behavior: 'instant' }); await siteClock.settle(300); scrollBy({ top: -260, behavior: 'instant' }); await siteClock.settle(600); });
    for (const name of path || []) await this.redo(name, patience);
  }
  // One step that was taken before, without a word about it. A step whose thing is not there was not needed.
  async redo(name, patience) {
    const c = (await this.controls()).find((c) => c.name === name); if (!c) return;
    await this.in(() => siteStep.ready());
    if (c.kind === 'field') await this.type(c, (this.hints.type?.[c.id] || this.hints.type?.['*'] || ['a small test']).at(-1)).then(() => this.enters?.has(name) && this.key('Enter'));
    else { const s = await this.spot(c.n); if (s.x === undefined) return; await this.click(s.x, s.y); }
    await this.in((patience) => siteStep.done({ patience }), patience); this.last = [name, 1];
  }
  async number(name) { return (await this.controls()).find((c) => c.name === name)?.n; }

  // Pointing with the mouse at whatever listens for it.
  async pointing() {
    if (this.t.touch) return;
    await this.open();
    const list = await this.in(() => [...siteClock.heard].filter(([e, l]) => ['pointerenter', 'mouseenter', 'mouseover', 'pointerover', 'pointermove', 'mousemove'].some((x) => l.has(x)) && siteEyes.visible(e) && e.localName !== 'body' && !e.closest('.am-band')).map(([e], i) => { e.dataset.siteTestPoint = i; const r = e.getBoundingClientRect(); return { i, name: `${siteEyes.place(e)} "${siteEyes.words(e).slice(0, 40)}"`, wide: r.width * r.height > 9e4 }; }));
    for (const x of list.slice(0, 60)) for (const [u, v] of x.wide ? [.03, .2, .35, .5, .65, .8, .97].flatMap((u) => (this.hints.rows || [.5]).map((v) => [u, v])) : [[.5, .5]]) {
      await this.act(`${x.name} pointed at${x.wide ? ` ${Math.round(u * 100)}% across, ${Math.round(v * 100)}% down` : ''}`, async () => { const b = await this.in((i) => { const e = document.querySelector(`[data-site-test-point="${i}"]`); if (!e) return null; const r = e.getBoundingClientRect(); if (r.top < 60 || r.bottom > innerHeight) e.scrollIntoView({ block: 'center' }); const q = e.getBoundingClientRect(); return [q.left, q.top, q.width, q.height]; }, x.i); if (b) { await this.p.mouse.move(b[0] + b[2] * u - 2, b[1] + b[3] * v); await this.p.mouse.move(b[0] + b[2] * u, b[1] + b[3] * v); } }, { quiet: true, ms: 800, patience: 0 });
    }
    await this.act('the mouse leaves', () => this.p.mouse.move(1, 1), { quiet: true });
  }
  // The keys the page listens for: on the page as it opens, and on what each kind of press has opened.
  async keys() {
    const list = this.hints.keys || ['ArrowRight', 'ArrowLeft', 'ArrowDown', 'ArrowUp', 'Enter', '/', 'Escape'];
    if (this.t.touch) return;
    await this.open();
    for (const k of list) await this.act(`key ${k} on the open page`, () => this.key(k === ' ' ? 'Space' : k), { quiet: true });
    // A thing that is no button must answer Enter and the space bar as well: the first of each kind.
    const l = await this.controls(), kinds = new Set();
    for (const c of l) {
      const kind = c.where + '|' + c.kind + '|' + c.cls; if (kinds.has(kind) || !/thing|button/.test(c.kind) || c.disabled || !c.listens.includes('keydown') && kinds.size > 12) continue;
      kinds.add(kind); const name = c.name; if (this.skipped(name) || /share|menu/i.test(c.words)) continue;
      for (const k of ['Enter', 'Space']) { if (!await this.in((n) => { const e = siteEyes.find(n); if (!e || !siteEyes.visible(e)) return false; e.focus({ preventScroll: true }); return document.activeElement === e; }, c.n)) break; const r = await this.act(`${name}, key ${k}`, () => this.key(k), { by: c });
        // A button that a press works and this key does not is dead for a reader with a keyboard.
        if (!r.lines.length && this.changed.has(name)) { const p = await this.press(c.n, `${name}, pressed after key ${k}`, { by: c }); if (p.lines?.length) this.rules.push({ what: name, says: `the key ${k} does nothing, and a press works` }); }
        if (r.lines[0] !== 'nothing changes') { for (const q of this.hints.openKeys || []) await this.act(`${name}, key ${k}, then key ${q}`, () => this.key(q), { quiet: true }); await this.act(`${name}, key ${k}, then key Escape`, () => this.key('Escape'), { quiet: true }); } }
    }
  }
  // Every ordered pair of the controls that change the same part of the page, each straight after the other.
  async pairs() {
    const stateful = [...this.changed].filter(([name]) => !/ link "|^(#am|#share|#po |#site-|button "(Menu|Close menu|Share))|am-band/.test(name) && !this.hints.noPairs?.some((x) => new RegExp(x).test(name)));
    const groups = [];
    for (const [name, places] of stateful) { if (!places.size && !/ field /.test(name)) continue; const hit = groups.filter((g) => [...places].some((p) => g.places.has(p))); const g = { names: [name], places: new Set(places) }; for (const h of hit) { g.names.unshift(...h.names); h.places.forEach((p) => g.places.add(p)); groups.splice(groups.indexOf(h), 1); } groups.push(g); }
    for (const g of groups) {
      const n = g.names.length; if (n < 2) continue;
      if (n > 14) { this.note(`${n} controls that change the same part of the page (${g.names.slice(0, 2).join(', ')} and others) make ${n * n} pairs: each was used once, one after another, and not every pair`); continue; }
      // From each state the next pair that was not tried is taken, as far as the page allows: a piece that goes one way only is loaded
      // anew. Where nothing new can follow, a known step leads on, without a word.
      const tried = new Set(), stores = new Set(), met = new Set(); let last = 'the start', idle = 0, loads = 0;
      await this.open({});
      for (let k = 0; k < n * n * 4 + 40 && loads < 5; k++) {
        const there = new Map((await this.controls()).filter((c) => !c.disabled).map((c) => [c.name, c.n])), can = g.names.filter((x) => there.has(x) && met.add(x)), fresh = can.filter((x) => !tried.has(last + '|' + x));
        const open = (x) => g.names.filter((y) => !tried.has(x + '|' + y)).length, name = fresh[0] || (idle++ < n && can.sort((x, y) => open(y) - open(x))[0]);
        if (!name) { if (last === 'the start') break; await this.open({}); last = 'the start'; idle = 0; loads++; if (!g.names.some((x) => !tried.has('the start|' + x)) && loads > 3) break; continue; }
        if (!fresh.length) { await this.redo(name, 3000); last = name; continue; }
        const what = `after ${last}: ${name}`; tried.add(last + '|' + name); idle = 0; loads = 0;
        const r = await this.press(there.get(name), what, { patience: this.hints.patience ?? 5000 }); if (r.over) this.write(what, [`${r.over} lies over it`]);
        last = name; this.last = [name, 1];
        if (r.stored && stores.size < 6 && !stores.has(r.sign)) { stores.add(r.sign); await this.reloaded(`after ${name}`); }
      }
      const m = met.size, pairs = [...met].flatMap((x) => [...met].map((y) => x + '|' + y)).filter((x) => tried.has(x)).length;
      if (pairs < m * m) this.note(`${[...met].slice(0, 2).join(', ')}${m > 2 ? ` and ${m - 2} more` : ''}: ${pairs} of ${m * m} pairs can follow each other on the page, and each of those was tried`);
    }
    // Two sliders on one track: each at every place of the other.
    const s = this.sliders || [];
    for (let i = 0; i < s.length; i++) for (let j = 0; j < s.length; j++) if (i !== j && s[i].c.where === s[j].c.where) {
      const [a, b] = [s[i], s[j]], na = a.hi - a.lo + 1, nb = b.hi - b.lo + 1; if (na * nb > 200) { this.note(`${a.name} and ${b.name} have ${na * nb} pairs of places`); continue; }
      await this.open({}); const A = await this.number(a.name), B = await this.number(b.name), go = async (n, k) => { await this.in((n) => siteEyes.find(n).focus({ preventScroll: true }), n); await this.key(k); };
      await this.in(() => siteStep.ready()); await go(A, 'Home'); await go(B, 'Home'); await this.in(() => siteStep.done({ patience: 0 }));
      const down = (x) => x.up === 'ArrowUp' ? 'ArrowDown' : 'ArrowLeft';
      for (let y = 0; y < nb; y++) { if (y) await this.act(`${b.name} goes to place ${y + 1} while ${a.name} is at ${(y - 1) % 2 ? 1 : na}`, () => go(B, b.up), { patience: 0, by: b.c }); for (let x = 1; x < na; x++) await this.act(`${a.name} goes to place ${y % 2 ? na - x : x + 1} while ${b.name} is at ${y + 1}`, () => go(A, y % 2 ? down(a) : a.up), { patience: 0, by: a.c }); }
    }
  }
  // What the page kept for the reader stands there again after a reload, and nothing else.
  async reloaded(what) {
    const had = await this.in(() => siteStep.look().lines.filter((l) => /^(text|control|mark|set)$/.test(l[1])).map((l) => l.join('\u0001')));
    await this.keep(); this.guard = false; await this.p.reload({ waitUntil: 'load' }); this.guard = true; await this.in(() => document.fonts.ready.then(() => siteClock.settle(2500)));
    const now = await this.in((had) => { const h = new Set(had), l = siteStep.look().lines; return l.filter((x) => /^(text|control|mark|set)$/.test(x[1]) && !h.has(x.join('\u0001')) && !siteStep.ticking.has(x[0] + ' ' + x[1])).map((x) => `${x[0]} ${x[1] === 'text' ? `"${x[2].slice(0, 120)}"` : x[1] + ' ' + x[2]}`); }, had);
    if (this.ticks) await this.in((l) => l.forEach((x) => siteStep.ticking.add(x)), this.ticks);
    this.write(`the page is loaded again ${what}`, now.length ? now : ['all that was there is there again']);
  }
  // A whole game with the answers of one reader, as the page's file describes them.
  async game({ name, steps }) {
    await this.open({});
    const find = (q) => this.in((q) => { const l = siteEyes.controls(); const e = document.querySelector(q); return l.find((c) => siteEyes.find(c.n) === e) || null; }, q);
    for (const s of steps) {
      if (s.wait) { await this.in((ms) => siteClock.settle(ms, 250), s.wait); await this.in(() => siteStep.look()); continue; }
      // A place that the walk's eyes do not take for a control, such as a card that listens as a whole.
      if (s.tap) { const p = await this.in((q) => { const e = document.querySelector(q); if (!e) return null; e.scrollIntoView({ block: 'nearest' }); const r = e.getBoundingClientRect(); return [r.left + r.width / 2, r.top + r.height / 2]; }, s.tap); if (p) await this.act(`${name}: ${s.tap} pressed`, () => this.click(...p)); else this.write(`${name}: ${s.tap}`, ['it is not there to be pressed']); continue; }
      if (s.key && !await this.in((q) => !!document.querySelector(q), s.on)) { this.write(`${name}: ${s.on}`, ['it is not there to be moved']); continue; }
      if (s.key) { await this.act(`${name}: key ${s.key}, ${s.times} times, on ${s.on}`, async () => { await this.in((q) => document.querySelector(q).focus({ preventScroll: true }), s.on); for (let k = 0; k < s.times; k++) await this.key(s.key); }); continue; }
      const q = Array.isArray(s) ? s[0] : typeof s === 'string' ? s : s.type || s.choose || s.press, c = await find(q);
      if (!c) { this.write(`${name}: ${q}`, ['it is not there to be pressed']); continue; }
      if (s.type) { await this.act(`${name}: ${c.name}, "${s.words.slice(0, 30)}" typed`, () => this.type(c, s.words), { by: c }); continue; }
      if (s.choose) { await this.act(`${name}: ${c.name}, ${s.cc} chosen`, () => this.in(([q, cc]) => { const e = document.querySelector(q); e.selectedIndex = [...e.options].findIndex((o) => o.dataset.cc === cc); e.dispatchEvent(new Event('change', { bubbles: true })); }, [q, s.cc]), { by: c }); continue; }
      if (Array.isArray(s.at)) { const b = await this.spot(c.n), [u, v] = s.at; await this.act(`${name}: ${c.name}, pressed at ${u * 100}% across and ${v * 100}% down`, () => this.click(b.l + b.w * u, b.t + b.h * v), { by: c }); continue; }
      const r = await this.press(c.n, `${name}: ${c.name}`, { by: c }); if (r.over) this.write(`${name}: ${c.name}`, [`${r.over} lies over it`]);
    }
  }

  // Words of the page that no act brought out. The page is opened once more in other widths first: what stands there alone is no
  // loss when it is a label or a figure's own set of words. A whole sentence that a phone does not get is one.
  async never() {
    await this.open({}); const own = this.p.viewportSize(), left = await this.in((l) => siteEyes.unmet(l), [...this.met]);
    if (!left.length) return [];
    for (const width of [375, 820, 1280]) { await this.p.setViewportSize({ width, height: own.height }); await this.in(() => siteClock.settle(600)); await this.in(() => { siteStep.look(); }); }
    // What a script made and never showed is no part of the page's text. On a phone a label that only a pointer brings out is no loss.
    const still = new Set((await this.in((l) => siteEyes.unmet(l), [...this.met])).map((x) => x.where + x.words)), flat = (s) => s.normalize('NFC').replace(/[^\p{L}\p{N}]+/gu, ''), file = flat(words(this.t.site.text(this.t.page)));
    return left.filter((x) => (still.has(x.where + x.words) ? x.letters >= 12 && (x.prose || !this.t.touch) : x.prose && x.letters >= 30) && file.includes(flat(x.words)) && !this.hints.unmet?.test(x.where));
  }
  async result(unmet) {
    const names = [...this.info.keys()], acted = names.filter((x) => this.done.get(x)), not = names.filter((x) => !this.done.get(x)).map((x) => { const k = this.skipped(x); return { what: x, why: k ? k.why : this.missed.get(x) || 'it went out of sight before it could be used', known: !!k }; });
    return { seconds: Math.round((Date.now() - this.began) / 1000), acts: this.acts, found: names.length, acted: acted.length, not, notes: [...(this.notes || [])], rules: this.rules, fits: this.fits, boxes: this.boxes, lays: this.lays, read: this.read, opened: [...this.opened], saw: [...this.saw], unmet, canvases: this.canvases, trouble: this.t.trouble, outside: this.t.outside };
  }
}
