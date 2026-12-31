// Runs in the page after eyes.js: what one act changed for a reader, in lines of words.
(() => {
  if (window.siteStep) return;
  const E = window.siteEyes, C = window.siteClock;
  Object.defineProperty(Event.prototype, 'siteStop', { value: Event.prototype.preventDefault });
  const left = [];                                              // where a press would lead: noted, and the reader stays here
  const note = (href, tab) => { let u; try { u = new URL(href, document.baseURI); } catch { u = null; } const a = document.createElement('a'); a.setAttribute('href', href); left.push({ url: u && u.origin === location.origin ? decodeURI(u.pathname.slice(1) || 'index.html') + decodeURI(u.search) + u.hash : href.startsWith('mailto:') ? 'a letter ' + E.hash(href) : href, tab }); };
  const last = (e) => {
    const a = e.target.closest && e.target.closest('a[href]');
    if (e.defaultPrevented || !a || !/^(https?|mailto|tel|blob):/.test(a.href)) return;
    if (a.hasAttribute('download')) { Event.prototype.siteStop.call(e); left.push({ url: 'the file ' + decodeURI(a.href.replace(location.origin + '/', '')).replace(/^blob:.*/, 'made here'), file: true }); return; }
    if (a.origin === location.origin && a.pathname === location.pathname && a.search === location.search && a.hash && a.target !== '_blank') return;      // a place on this page: the browser goes there
    Event.prototype.siteStop.call(e); note(a.getAttribute('href'), a.target === '_blank' || e.metaKey || e.ctrlKey);
  };
  // It must hear the click after everything of the page has: so it is put in line anew at the start of each click.
  addEventListener('click', () => { removeEventListener('click', last); addEventListener('click', last); }, true);
  // A page that keeps a click to itself would let the browser leave without a word: so it is looked at in that moment too.
  const stop = Event.prototype.preventDefault;
  for (const k of ['stopPropagation', 'stopImmediatePropagation']) { const f = Event.prototype[k]; Event.prototype[k] = function () { if (this.type === 'click' && !this.siteTold) { const n = left.length; last(this); if (left.length > n) this.siteTold = left[left.length - 1]; } return f.call(this); }; }
  Event.prototype.preventDefault = function () { if (this.siteTold) { const i = left.indexOf(this.siteTold); if (i >= 0) left.splice(i, 1); this.siteTold = null; } return stop.call(this); };
  // A finger's press and a key reach the page a little later than the hand has made them, on a busy machine much later: they are counted.
  const came = { click: 0, keydown: 0 }; for (const k in came) addEventListener(k, () => { came[k]++; }, true);
  const arrived = async (k, n) => { for (const end = C.real.now() + 4000; came[k] === n && C.real.now() < end;) await new Promise((f) => C.real.set(f, 8)); return came[k] !== n; };
  window.open = (u) => { if (u) note(String(u), true); return null; };
  window.print = () => { left.push({ url: 'the print panel' }); };
  const copy = (x) => { left.push({ url: `the clipboard, with "${E.short(String(x), 200)}"` }); return Promise.resolve(); };
  try { Object.defineProperty(navigator, 'clipboard', { configurable: true, value: { writeText: copy, write: () => copy('a picture'), readText: () => Promise.resolve('') } }); } catch { /* it stays the browser's own */ }
  try { Object.defineProperty(navigator, 'share', { configurable: true, value: undefined }); Object.defineProperty(navigator, 'canShare', { configurable: true, value: undefined }); } catch { /* the same */ }
  for (const k of ['back', 'forward', 'go']) { const f = history[k]; history[k] = function (...a) { C.hold(new Promise((ok) => { addEventListener('popstate', () => C.real.set(ok, 0), { once: true }); C.real.set(ok, 700); })); return f.apply(history, a); }; }

  let was = null; const ticking = new Set();
  // A sum of lines that forgives another size of a box: what a script set in points is no part of it.
  const sum = (l) => E.hash(l.map((x) => / (set|drawing:) /.test(x) ? x.replace(/-?\d+(\.\d+)?/g, '0') : x).join('\n'));
  const ticks = (l) => ticking.has(l[0] + ' ' + l[1]);
  const key = (l) => l.join('\u0001');
  const compare = (a, b) => {                                   // the lines of b that are not in a, in b's order, and the other way round
    const A = a.map(key), B = b.map(key); let s = 0, e = 0;
    while (s < A.length && s < B.length && A[s] === B[s]) s++;
    while (e < A.length - s && e < B.length - s && A[A.length - 1 - e] === B[B.length - 1 - e]) e++;
    const x = A.slice(s, A.length - e), y = B.slice(s, B.length - e), gone = [], came = [];
    if (x.length * y.length > 6e6) { const X = new Set(x), Y = new Set(y); x.forEach((v, i) => Y.has(v) || gone.push(a[s + i])); y.forEach((v, i) => X.has(v) || came.push(b[s + i])); return { gone, came }; }
    const W = y.length + 1, t = new Uint16Array((x.length + 1) * W);
    for (let i = x.length - 1; i >= 0; i--) for (let j = y.length - 1; j >= 0; j--) t[i * W + j] = x[i] === y[j] ? t[(i + 1) * W + j + 1] + 1 : Math.max(t[(i + 1) * W + j], t[i * W + j + 1]);
    let i = 0, j = 0;
    while (i < x.length || j < y.length) if (i < x.length && j < y.length && x[i] === y[j]) { i++; j++; } else if (j >= y.length || i < x.length && t[(i + 1) * W + j] >= t[i * W + j + 1]) gone.push(a[s + i++]); else came.push(b[s + j++]);
    return { gone, came };
  };
  const tell = ([where, kind, words]) => `${where} ${kind === 'text' ? '' : kind + ' '}${kind === 'text' ? `"${words}"` : words}`;
  const changes = (a, b) => {
    const { gone, came } = compare(a.lines, b.lines), out = [], keep = (l) => !ticks(l);
    const spent = new Set();
    for (const l of came.filter(keep)) {
      const i = gone.findIndex((g, i) => !spent.has(i) && g[0] === l[0] && g[1] === l[1] && g[2] === l[2]);
      if (i >= 0) { spent.add(i); if (gone[i][3] !== l[3]) out.push(`${l[0]} "${l[2].slice(0, 60)}" now looks ${l[3] || 'plain'}`); else out.push(`${l[0]} "${l[2].slice(0, 60)}" stands in another order`); } else out.push(tell(l) + (l[3] && l[1] === 'text' && gone.some((g) => g[0] === l[0] && g[1] === l[1] && g[3] !== l[3]) ? ` and looks ${l[3]}` : ''));
    }
    const full = new Set(came.map((l) => l[0] + l[1])), lost = gone.filter((g, i) => keep(g) && !spent.has(i) && !full.has(g[0] + g[1])).map((g) => `gone: ${tell([g[0], g[1], g[2].slice(0, 80)])}`);
    out.push(...lost);
    // The drawings: the shapes that changed, by their names.
    const S = new Map(); a.shapes.forEach(([p, l], i) => S.set(p + '#' + a.shapes.slice(0, i).filter((x) => x[0] === p).length, l));
    b.shapes.forEach(([p, l], i) => {
      if (ticking.has(p + ' drawing')) return;
      const id = p + '#' + b.shapes.slice(0, i).filter((x) => x[0] === p).length, w = S.get(id); S.delete(id);
      if (!w) { if (l.length > 3) out.push(`${p} a drawing of ${l.length} shapes comes (${E.hash(JSON.stringify(l))})`); return; }
      const c = []; if (w.length === l.length) l.forEach((x, k) => { if (key(x) !== key(w[k])) c.push(`${x[0] || x[1]} ${x[2] !== w[k][2] ? x[2] : ''}${x[3] !== w[k][3] ? ' is ' + (x[3] || 'plain') : ''}`.trim()); }); else c.push(`it has ${l.length} shapes (${E.hash(JSON.stringify(l))}), ${w.length} before`);
      if (c.length) out.push(...c.slice(0, 40).map((x) => `${p} drawing: ${x}`), ...(c.length > 40 ? [`${p} drawing: ${c.length - 40} more shapes (${sum(c)})`] : []));
    });
    return out;
  };
  const LIMIT = 1000;
  const cut = (l) => l.length <= LIMIT ? l : [...l.slice(0, LIMIT), `and ${l.length - LIMIT} more lines (${sum(l.slice(LIMIT))})`];
  // The words of the page without its numbers: whether a state was seen before.
  const sign = (s) => E.hash(s.lines.filter((l) => !ticks(l)).map((l) => key(l).replace(/\d+/g, '0')).join('\n') + JSON.stringify(s.shapes.filter((x) => !ticking.has(x[0] + ' drawing'))).replace(/\d+/g, '0'));
  const store = () => { try { return E.hash(JSON.stringify([{ ...localStorage }, { ...sessionStorage }])); } catch { return ''; } };
  let mark = null;
  // Before an act: where the reader stands and what is written so far.
  let looked = -1;
  const ready = (anew) => { C.align(); if (!was || anew || C.moved !== looked) was = E.see(); looked = C.moved; left.length = 0; mark = { moved: C.moved, scroll: scrollY, hash: location.hash, store: store(), focus: document.activeElement }; };
  // After it: lets the time run on and tells what changed. `patience`: how long a reader waits for what still comes by itself.
  const done = async ({ ms = 1500, patience = 12000, link = false } = {}) => {
    const res = { lines: [], leaves: null };
    if (link) { await null; if (left.length && C.moved === mark.moved && location.hash === mark.hash) { res.leaves = left.splice(0); res.same = true; return res; } }
    const calm = await C.settle(ms);
    let now = E.see(); const old = was; res.lines = changes(old, now); was = now;
    // A drawing that goes on moving by itself is no outcome of the act: what moves again in the next moment is left out.
    if (res.lines.some((l) => / (set|drawing:|mark|canvas) /.test(l) && !/^gone/.test(l))) {
      C.run(300, 50); await C.frame(); const next = E.see(), d = compare(now.lines, next.lines), more = [...d.came, ...d.gone].filter((x) => /^(set|canvas|mark)$/.test(x[1])).map((x) => x[0] + ' ' + x[1]).concat(next.shapes.filter((x, i) => now.shapes[i] && now.shapes[i][0] === x[0] && key(x[1].map(key)) !== key(now.shapes[i][1].map(key))).map((x) => x[0] + ' drawing')).filter((x) => !ticking.has(x));
      if (more.length) { more.forEach((x) => ticking.add(x)); res.lines = changes(old, now); }
      if (d.came.length || d.gone.length) res.lines.push(...changes(now, next).filter((l) => !res.lines.includes(l)));
      now = was = next;
    }
    if (!calm) res.lines.push('the page does not come to rest');
    // What was set for later: a reply that comes by itself, a line that offers to go on.
    const again = {}; let restless = '';
    for (let t = ms, k = 0; !restless && t < patience && C.next() < patience && k < 40; k++) {
      const n = C.moved, step = Math.min(patience - t, Math.max(100, Math.ceil(C.next() / 100) * 100)); await C.settle(step, 250); t += step;
      if (C.moved !== n) { now = E.see(); const more = changes(was, now); was = now; for (const l of more) { const w = l.replace(/^gone: /, '').split(' ').slice(0, 2).join(' '); if ((again[w] = (again[w] || 0) + 1) === 4) restless = w; }
        res.lines.push(...more.map((l) => `after ${Math.round(t / 100) / 10} seconds: ${l}`)); if (restless) res.lines.push(`and so it goes on by itself: ${restless}`); }
    }
    res.lines = cut(res.lines);
    const far = Math.abs(scrollY - mark.scroll) > (link ? 40 : 300);                 // a page moves a little to make room for what opens
    if (far || location.hash !== mark.hash) { const l = E.landing(); res.stands = { scroll: far, heading: l.heading, words: l.words || '', away: l.away, lost: l.lost, shut: l.shut, hash: decodeURIComponent(location.hash) }; }
    res.address = location.hash !== mark.hash; if (left.length) res.leaves = left.splice(0);
    looked = C.moved; res.sign = sign(was); res.lay = E.overlays().length; res.stored = store() !== mark.store;
    return res;
  };
  // Parts that change by themselves, such as a clock: found in a wait, told once, and left out of what an act changed.
  const waits = async (ms, step) => {
    const a = E.see(); await C.settle(ms, step); const b = E.see(), d = compare(a.lines, b.lines), moves = (x) => /^(set|canvas|mark)$/.test(x[1]); was = b; looked = C.moved;
    const places = [...new Set([...d.came, ...d.gone].filter((x) => moves(x) || x[0].includes('#')).map((x) => x[0] + ' ' + x[1]).concat(b.shapes.filter((x, i) => a.shapes[i] && key(x[1].map(key)) !== key(a.shapes[i][1].map(key))).map((x) => x[0] + ' drawing')))];
    // Words that change are told. What only moves is named once: how far it has moved at a moment is nothing to compare.
    const drop = (l) => [...l.filter((x) => !moves(x))]; const l = changes({ lines: drop(a.lines), shapes: [] }, { lines: drop(b.lines), shapes: [] });
    return { lines: cut(l), places, moving: places.filter((x) => / (set|canvas|mark|drawing)$/.test(x)) };
  };
  // What an act did, as sentences.
  const phrase = (r, sent = []) => [...r.lines, ...(r.leaves || []).map((l) => l.file || !/[./]/.test(l.url.split(',')[0]) || /^(the|a letter) /.test(l.url) ? `leads to ${l.url}` : `opens ${l.url}${l.tab ? ' in a new tab' : ''}`), ...sent.map((x) => `sends ${x}`),
    ...(r.stands && (r.stands.scroll || r.stands.hash) ? [`the reader stands at "${r.stands.heading}"${r.stands.words ? `, "${r.stands.words}"` : ''}${r.stands.away ? ', and the place itself is out of the window' : ''}${r.stands.shut ? ', and it is shut' : ''}${r.stands.lost ? ', and the place is not on the page' : ''}`] : [])];
  // Many plain links, one after another: each is brought into the window, a finger can reach it, and it is pressed.
  const links = async (list, patience) => {
    const out = [];
    let many = 0;
    for (const n of list) {
      let s = E.spot(n); if (!many) many = E.controls().length;
      if (s.moved || s.over) { await C.settle(s.over ? 600 : 100); s = E.spot(n); }
      if (s.x === undefined) { out.push({ n, over: s.over || 'it is gone' }); continue; }
      ready(); E.find(n).click();
      const r = await done({ link: true, ms: 400, patience: 0 }), lines = phrase(r);
      out.push({ n, lines: lines.length ? lines : ['nothing changes'], lay: r.lay, same: r.same });
      if (!r.same && E.controls().length !== many) break;       // a panel closed or something new is there
    }
    return out;
  };
  window.siteStep = { came, arrived, sum, phrase, links, ready, done, waits, changes, cut, ticking, sign: () => sign(was || (was = E.see())), look: () => (was = E.see()), left };
})();
