// Run from the repository root with Node or the JavaScriptCore shell.
// Deterministic layout doubles for the real reader bridge. WKWebView still needs device checks.
(function () {
  'use strict';
  const source = typeof require === 'function' ?
    require('fs').readFileSync('Contract/reader.js', 'utf8') : readFile('Contract/reader.js');
  const log = typeof print === 'function' ? print : console.log;
  let failed = 0;
  function check(label, actual, expected) {
    if (Math.abs(actual - expected) < 0.1) { log('PASS ' + label); return; }
    failed++;
    log('FAIL ' + label + ' expected ' + expected + ', got ' + actual);
  }
  function page() {
    let now = 10000;
    const pending = [], listeners = {}, posted = [];
    function later(fn, delay) {
      const job = { fn, at: now + delay };
      pending.push(job);
      return job;
    }
    function advance(ms) {
      const end = now + ms;
      while (pending.length) {
        pending.sort((a, b) => a.at - b.at);
        if (pending[0].at > end) break;
        const job = pending.shift();
        now = job.at;
        if (!job.cancelled) job.fn();
      }
      now = end;
    }
    function fire(name, event = {}) { (listeners[name] || []).forEach(fn => fn(event)); }
    function scroll(y) {
      if (y !== env.scrollY) {
        env.scrollY = y;
        fire('scroll');
      }
    }
    const body = {
      children: [], querySelector() { return null; }, append() {},
      contains(el) { return this.children.includes(el); },
      querySelectorAll(selector) {
        if (selector === '*' || selector.indexOf('[id]') !== -1) return [];
        return this.children.filter(el => !el.book || selector.includes('article.shelf-card'));
      }
    };
    const document = {
      body, readyState: 'loading',
      addEventListener(name, fn) { (listeners[name] || (listeners[name] = [])).push(fn); },
      documentElement: { getAttribute() { return null; }, style: { setProperty() {} }, setAttribute() {}, removeAttribute() {},
                         clientWidth: 740, scrollHeight: 40000 },
      querySelector() { return null; },
      createElement() { return { append() {}, setAttribute() {}, addEventListener() {} }; },
      querySelectorAll(selector) {
        return selector === 'h1, h2, h3, h4' ? body.children.filter(el => el.tagName === 'H2') : [];
      },
      getElementById(id) { return body.children.find(el => el.id === id); }
    };
    const env = {
      ResizeObserver: class {
        constructor(fn) { this.fn = fn; }
        observe() { env.layout = this.fn; }
      },
      document, innerHeight: 900, innerWidth: 740, scrollY: 0,
      webkit: { messageHandlers: { am: { postMessage(m) { posted.push(m); } } } },
      Date: { now: () => now },
      TextEncoder: class { encode(text) { return Array.from(text, c => c.charCodeAt(0)); } },
      addEventListener(name, fn) { (listeners[name] || (listeners[name] = [])).push(fn); },
      setTimeout: later, clearTimeout(job) { if (job) job.cancelled = true; },
      requestAnimationFrame(fn) { return later(fn, 16); },
      getComputedStyle() { return { fontSize: '17px', height: '0px' }; },
      scrollTo(opts) { scroll(opts.top); }
    };
    env.window = env;
    // Resolve live scrollY and innerWidth against the synthetic window.
    Function('env', 'with(env){(function(){' + source + '\n})();}')(env);
    function block(id, y, height, flags = {}) {
      const el = {
        id, y, height, ...flags, isConnected: true, parentElement: body, textContent: id,
        tagName: flags.book ? 'ARTICLE' : 'P',
        getBoundingClientRect() {
          const top = this.pinned ? this.y : this.y - env.scrollY;
          return { top, bottom: top + this.height, height: this.height };
        },
        matches(s) { return this.book && s === 'article.shelf-card'; },
        closest(s) { return this.pinned && s.includes('.shelf-sticky') ? this : null; },
        querySelector() { return null; }, getClientRects() { return [this.getBoundingClientRect()]; },
        hasAttribute() { return false; }, setAttribute() {}, removeAttribute() {}, focus() {}
      };
      body.children.push(el);
      return el;
    }
    function send(m) { env.__amReceive({ v: 1, ...m }); }
    function start() {
      send({ type: 'env', insets: { top: 64 } });
      fire('load');
      advance(50);
    }
    function jump(id) { send({ type: 'goto', steps: [{ kind: 'heading', id }], tint: true }); }
    return { env, block, start, jump, advance, send, fire, scroll, posted };
  }

  {
    const p = page();
    p.block('title', 480, 50);
    p.start();
    p.send({ type: 'text', factor: 1.35 });
    p.advance(1800);
    check('untouched illustration stays at top', p.env.scrollY, 0);
  }
  {
    const p = page();
    p.block('title', 480, 50);
    const eight = p.block('network8', 20080, 60);
    p.block('network9', 23080, 60);
    p.start();
    p.jump('network8');
    p.env.innerWidth = 1024;
    eight.y = 17080;
    p.fire('resize');
    p.advance(20);
    const saved = p.posted.filter(m => m.type === 'place').pop();
    check('early rotation preserves the jump in saved state', saved ? saved.path[0] : -1, 1);
    check('rotation before first debounced scroll keeps chapter', p.env.scrollY, 17000);
    p.scroll(23000);
    p.advance(2000);
    check('later viewport correction cannot capture chapter nine', p.env.scrollY, 17000);
    p.env.innerWidth = 740;
    p.fire('resize');
    p.fire('touchstart');
    p.scroll(23000);
    p.advance(2000);
    check('a finger cancels pending corrections', p.env.scrollY, 23000);
  }
  {
    const p = page();
    p.block('title', 480, 50);
    p.block('network8', 20080, 60);
    p.block('network9', 23080, 60);
    p.start();
    p.jump('network8');
    p.advance(2300);
    p.env.innerWidth = 1024;
    p.fire('resize');
    p.advance(30);
    p.jump('network9');
    p.advance(2000);
    check('later Contents selection wins', p.env.scrollY, 23000);
  }
  {
    const p = page();
    p.block('title', 480, 50);
    p.block('fiction', 70, 30, { pinned: true });
    p.block('book1', 1000, 400, { book: true });
    p.block('synopsis', 1220, 170);
    p.start();
    p.fire('touchstart');
    p.scroll(1040);
    p.advance(400);
    const place = p.posted.filter(m => m.type === 'place').pop();
    check('shelf saves book instead of sticky label', place.path[0], 2);
    p.scroll(0);
    p.send({ type: 'goto', steps: [{ kind: 'path', path: place.path, fraction: place.fraction }] });
    check('reopen exact shelf offset', p.env.scrollY, 1040);
  }
  {
    const p = page();
    p.block('opening', 200, 80);
    const passage = p.block('passage', 1040, 200);
    p.start();
    p.fire('touchstart');
    p.scroll(1060);
    p.advance(3000);
    p.send({ type: 'text', factor: 1.35 });
    passage.y = 1500;
    passage.height = 300;
    p.advance(1800);
    check('text reflow keeps the fraction of an actual passage', p.env.scrollY, 1570);
  }
  {
    // Slugs here correspond to two headings with no id in the bundled HTML.
    const chapters = [
      ['the-next-50', 'The Next 50'],
      ['veritys-rule-read-the-room-before-you-write-then-say-nothing-more',
       "Verity's rule: read the room before you write, then say nothing more"]
    ];
    for (const [id, title] of chapters) {
      const p = page();
      p.block('opening', 100, 80);
      const heading = p.block('', 1080, 30);
      heading.tagName = 'H2';
      heading.textContent = title;
      p.block('paragraph', 1120, 200);
      p.start();
      p.send({ type: 'ending', chapters: [id], links: [], sections: [] });
      p.jump(id);
      p.fire('touchstart');
      p.scroll(1100);
      p.advance(400);
      const saved = p.posted.filter(m => m.type === 'place').pop();
      check('sidebar id after scrolling in ' + id, Number(saved && saved.headingId === id), 1);
    }
  }
  {
    const p = page();
    const hit = p.block('match', 1080, 60);
    hit.textContent = 'a search result';
    p.block('other', 4080, 60);
    p.start();
    p.send({ type: 'find', words: ['search', 'result'] });
    p.advance(450);
    check('search lands on the match', p.env.scrollY, 1000);
    p.jump('other');
    p.advance(6500);
    check('Contents wins over delayed search', p.env.scrollY, 4000);
  }
  {
    const p = page();
    p.block('chapter', 1080, 60);
    p.block('other', 4080, 60);
    p.start();
    const steps = [{ kind: 'heading', id: 'chapter' }];
    p.send({ type: 'goto', steps, chosen: true });
    p.advance(300);
    p.jump('other');
    p.send({ type: 'goto', steps, unlessMoved: true });
    check('Contents wins over delayed fragment', p.env.scrollY, 4000);
  }
  // WebKit shows a page that has just jumped at its top for a moment. The next try lands at the chapter again, and says so.
  for (const ms of [40, 700, 1400]) {
    const p = page(), when = 'back at the top after ' + ms + ' ms: ';
    p.block('title', 90, 50);
    p.block('ch1', 1080, 60);
    p.block('ch2', 4080, 60);
    p.start();
    p.send({ type: 'ending', chapters: ['ch1', 'ch2'], links: [], sections: [] });
    p.env.scrollTo = opts => { p.env.scrollY = opts.top; };      // WebKit's event comes later
    const steps = [{ kind: 'heading', id: 'ch2' }], told = () => p.posted.filter(m => /^(place|passing|restoredPosition)$/.test(m.type));
    p.send({ type: 'goto', steps, chosen: true });
    p.advance(ms);
    p.scroll(0);
    p.advance(200);
    check(when + 'nothing is marked', Number(told().pop().headingId === null), 1);
    p.send({ type: 'goto', steps, unlessMoved: true });
    p.fire('scroll');
    check(when + 'the next try is at the chapter', p.env.scrollY, 4000);
    check(when + 'the chapter is marked again', Number(told().pop().headingId === 'ch2'), 1);
    check(when + 'and is the place that is kept', Number(p.posted.filter(m => m.type === 'place').pop().headingId === 'ch2'), 1);
    const count = told().length;
    p.advance(300);
    p.send({ type: 'goto', steps, unlessMoved: true });
    check(when + 'a try that finds the mark right says nothing', told().length, count);
  }
  {
    const p = page();
    p.block('saved', 1080, 60);
    p.block('other', 4080, 60);
    p.start();
    const steps = [{ kind: 'path', path: [0], fraction: 0 }];
    p.send({ type: 'goto', steps });
    p.advance(50);
    p.jump('other');
    p.send({ type: 'goto', steps });
    check('Contents wins over delayed saved place', p.env.scrollY, 4000);
  }
  // A finger lifts, the page glides, then rotation races the cache and persistence timers.
  for (const ms of [0, 60, 115, 125, 145, 155, 300]) {
    const p = page();
    p.block('hero', 500, 80);
    const paragraph = p.block('target', 1080, 200);
    p.block('following', 5000, 80);
    p.start();
    p.fire('touchstart');
    p.fire('touchend');
    p.scroll(1050);
    p.advance(ms);
    p.env.innerWidth = 980;
    paragraph.y = 850;
    p.fire('resize');
    p.advance(2500);
    check('rotation after ' + ms + ' ms of glide', p.env.scrollY, 820);
    const saved = p.posted.filter(m => m.type === 'place').pop();
    check('saved target and fraction after ' + ms + ' ms', Number(!!saved &&
      saved.path[0] === 1 && Math.abs(saved.fraction - 0.25) < 0.001), 1);
  }
  {
    const p = page();
    p.block('hero', 500, 80);
    const hit = p.block('match', 1080, 200);
    hit.textContent = 'a search result';
    p.start();
    p.send({ type: 'find', words: ['search', 'result'] });
    p.advance(125);
    p.env.innerWidth = 980;
    hit.y = 850;
    p.fire('resize');
    p.advance(7000);
    const saved = p.posted.filter(m => m.type === 'place').pop();
    check('saved quick search on rotation', saved ? saved.path[0] : -1, 1);
  }
  {
    // Exercise WebKit's fast hit-test path as well as the layout-only fallback above.
    const p = page();
    p.block('hero', 500, 80);
    const pinned = p.block('pinned', 70, 30, { pinned: true });
    const one = p.block('first', 1080, 200);
    const two = p.block('second', 1680, 400);
    const visible = [pinned, one, two];
    for (const el of visible) {
      const closest = el.closest.bind(el);
      el.closest = selector => selector.startsWith('p,') ? el : closest(selector);
    }
    p.env.document.elementsFromPoint = (x, y) => visible.filter(el => {
      const r = el.getBoundingClientRect();
      return r.top <= y && r.bottom > y;
    });
    p.start();
    p.fire('touchstart');
    p.scroll(1050);
    p.advance(15);
    p.scroll(1700);
    p.env.innerWidth = 980;
    two.y = 1410;
    two.height = 200;
    p.scroll(1100); // WebKit moved the page at its new width before resize.
    p.fire('resize');
    p.advance(2200);
    check('glide uses last actual block before layout', p.env.scrollY, 1380);
    const saves = p.posted.filter(m => m.type === 'place');
    check('glide saves once', saves.length, 1);
    check('saved final block rather than pinned text', saves.length ? saves[0].path[0] : -1, 3);
  }
  for (const [start, step, count] of [[1050, 1, 80], [1130, -1, 79], [1050, 0.5, 83]]) {
    const p = page();
    p.block('hero', 500, 80);
    const paragraph = p.block('target', 1080, 200);
    p.block('following', 5000, 80);
    p.start();
    p.fire('touchstart');
    p.scroll(start);
    p.advance(250);
    for (let i = 1; i <= count; i++) {
      p.fire('touchmove');
      p.scroll(start + step * i);
      p.advance(16);
    }
    p.fire('touchend');
    p.advance(50);
    p.env.innerWidth = 980;
    paragraph.y = 850;
    p.fire('resize');
    p.advance(2500);
    const final = start + step * count;
    const saves = p.posted.filter(m => m.type === 'place' && !m.moving);
    const label = 'slow scroll by ' + step + ' px';
    check(label + ' after rotation', p.env.scrollY, final - 230);
    check(label + ' saved once after first place', saves.length, 2);
    check(label + ' saved actual offset', saves.length ? saves.pop().fraction * 200 : -1, final - 1000);
  }
  {
    const p = page();
    p.block('hero', 500, 80);
    p.start();
    p.fire('touchstart');
    for (let i = 0; i < 10; i++) {
      p.scroll(1);
      p.advance(16);
      p.scroll(0);
      p.advance(16);
    }
    p.advance(300);
    check('drawing nudges never save a place', p.posted.filter(m => m.type === 'place').length, 0);
  }
  {
    // A long essay with 8 px gaps, no enclosing sections and 600 glide frames.
    // Count DOM calls rather than relying on the speed of the host machine.
    const p = page(), doc = p.env.document, paragraphs = [];
    let reads = 0, scans = 0, probes = 0;
    for (let i = 0; i < 1200; i++) {
      const el = p.block('p' + i, 40 * i, 32);
      const bounds = el.getBoundingClientRect.bind(el);
      el.getBoundingClientRect = () => { reads++; return bounds(); };
      el.closest = s => s.startsWith('p,') ? el : null;
      paragraphs.push(el);
    }
    const list = doc.body.querySelectorAll.bind(doc.body);
    doc.body.querySelectorAll = s => {
      if (s.includes('article.shelf-card')) scans++;
      return list(s);
    };
    doc.elementsFromPoint = (x, y) => {
      probes++;
      const pos = p.env.scrollY + y;
      return pos % 40 < 32 ? [paragraphs[Math.floor(pos / 40)]] : [];
    };
    p.start();
    reads = scans = probes = 0;
    p.fire('touchstart');
    const frames = [];
    for (let i = 0; i < 600; i++) {
      const start = p.posted.length;
      p.fire('touchmove');
      p.scroll(21202 + i * 23);
      for (const m of p.posted.slice(start)) if (m.type === 'place' && m.moving) frames.push(i);
      p.advance(16);
    }
    log('glide layout reads ' + reads + ', whole-essay scans ' + scans + ', hit tests ' + probes);
    check('no full scans during paragraph gaps', scans, 0);
    check('bounded geometry calls per frame', Number(reads <= 1200 && probes <= 1200), 1);
    p.advance(300);
    const saves = p.posted.filter(m => m.type === 'place' && !m.moving), onTheWay = p.posted.filter(m => m.type === 'place' && m.moving);
    check('long glide tells its place on the way, at most every 0.4 seconds', onTheWay.length === 23 && frames.length === 23 && frames.every((frame, i) => frame === (i + 1) * 25), true);
    check('and each time a later one', onTheWay.every((m, i) => !i || m.path[0] > onTheWay[i - 1].path[0]), true);
    check('long glide sends one final place', saves.length, 1);
    check('long glide saves the final paragraph', saves[0].path[0], Math.floor((21202 + 599 * 23 + 80) / 40));
    p.scroll(34995); // Reading line 35075 lies between paragraphs 876 and 877.
    p.advance(300);
    const inGap = p.posted.filter(m => m.type === 'place').pop();
    check('a gap keeps the following paragraph', inGap.path[0], 877);
    // The line stands 5 above the paragraph, and the place says so: the probe's own 8 is not in it.
    check('probe offset does not shift the saved reading line', inGap.fraction * 32, -5);
  }
  {
    function canon() {
      const p = page(), doc = p.env.document;
      p.block('heading', 40, 150);
      const book = p.block('Machinehood', 1400, 200);
      const chips = ['all', 'fiction', 'nonfiction'].map(kind => ({
        kind, selected: kind === 'all',
        getAttribute(key) { return key === 'data-filter' ? kind : String(this.selected); },
        closest(selector) { return selector === 'button[data-filter]' ? this : null; },
        click() {
          chips.forEach(c => { c.selected = c === this; });
          book.y = kind === 'fiction' ? 800 : 1400;
          p.fire('click', { target: this });
        }
      }));
      const query = doc.querySelectorAll;
      doc.querySelector = s => s === '#modal .modal-book' ? {} : null;
      doc.querySelectorAll = s => s === '.controls button.chip[data-filter]' ? chips : query(s);
      p.start();
      p.chips = chips;
      p.last = () => p.posted.filter(m => m.type === 'place').pop() || {};
      return p;
    }
    const a = canon();
    a.chips[1].click();
    check('Fiction saved without scrolling', Number(a.last().canonFilter === 'fiction'), 1);
    a.fire('touchstart');
    a.scroll(770);
    a.advance(300);
    const saved = a.last();
    check('Machinehood keeps Fiction', Number(saved.quote === 'Machinehood' && saved.canonFilter === 'fiction'), 1);
    const b = canon(), steps = [{ kind: 'path', path: saved.path, fraction: saved.fraction }];
    b.send({ type: 'goto', steps, canonFilter: saved.canonFilter });
    check('filter applied before positioning Machinehood', b.env.scrollY, 770);
    check('synthetic filter click does not overwrite saved place', b.posted.filter(m => m.type === 'place').length, 0);
    b.chips[2].click();
    check('Nonfiction saves immediately', Number(b.last().canonFilter === 'nonfiction'), 1);
    b.send({ type: 'goto', steps });
    check('delayed restore does not jump after a change', b.env.scrollY, 770);
    const non = canon();
    non.send({ type: 'goto', steps, canonFilter: b.last().canonFilter });
    check('Nonfiction restores its pressed state', Number(non.chips[2].selected), 1);
    b.chips[0].click();
    check('All clears the filter', Number(b.last().canonFilter === undefined), 1);
    const c = canon();
    c.send({ type: 'goto', steps });
    check('older places use All', Number(c.chips[0].selected), 1);
    c.send({ type: 'goto', steps, canonFilter: 'unknown' });
    check('unrecognized filter keeps All', Number(c.chips[0].selected), 1);
    c.send({ type: 'goto', steps, canonFilter: 'fiction', chosen: true });
    check('explicit link does not restore a filter', Number(c.chips[0].selected), 1);
  }
  // Law's section IDs live on divider wrappers. Simulate a previous block
  // extending across the reading line while a long jump settles. A fit to the
  // topmost block alone incorrectly assigns the divider to Section 2.
  for (const deferred of [false, true]) {
    const p = page();
    const second = p.block('sec2', 1080, 70);
    const before = p.block('previous', 3080, 1002);
    const third = p.block('sec3', 4080, 100);
    p.block('body', 4200, 300);
    p.block('sec4', 6080, 90);
    p.start();
    p.send({ type: 'ending', chapters: ['sec2', 'sec3', 'sec4'], links: [], sections: [] });
    if (deferred) p.env.scrollTo = opts => { p.env.scrollY = opts.top; };
    const steps = [{ kind: 'heading', id: third.id }];
    const current = () => p.posted.filter(m => m.type === 'place').pop();
    const isAt = id => Number(current() && current().headingId === id);
    p.send({ type: 'goto', steps, chosen: true });
    check('Law site map lands at section 3', third.getBoundingClientRect().top, 80);
    check('Law site map reports the resolved chapter immediately', isAt('sec3'), 1);
    if (deferred) p.fire('scroll');
    p.advance(200);
    check('Law programmatic scroll keeps the chapter', isAt('sec3'), 1);
    check('Law saves the divider instead of previous text', current().path[0], 2);
    p.env.innerWidth = 620;
    third.y = 3580;
    before.y -= 400;
    p.fire('resize');
    p.advance(1900);
    check('Law rotation keeps the selected divider', third.getBoundingClientRect().top, 80);
    p.jump('sec3');
    p.advance(300);
    check('Law repeat tap without a scroll event', isAt('sec3'), 1);
    p.jump('sec4');
    p.send({ type: 'goto', steps, unlessMoved: true });
    check('Law newer Contents choice beats site map retries', isAt('sec4'), 1);
    before.height = 750;
    p.jump('sec3');
    check('Law back from 4 to 3', isAt('sec3'), 1);
    p.fire('touchstart');
    p.scroll(second.y - 80);
    p.advance(300);
    check('Law manual return to 2 resumes geometry tracking', isAt('sec2'), 1);
  }
  // Continue Reading has no explicit fragment. A saved-place jump must update
  // Contents even before another gesture, without saving a newer place.
  for (const [id, title, kind] of [
    ['s4-5', 'Can they suffer?', 'path'],
    ['s4-6', 'Can suffering exist without anyone to suffer?', 'path'],
    ['s4-6', 'Can suffering exist without anyone to suffer?', 'key'],
    ['s4-6', 'Can suffering exist without anyone to suffer?', 'quote']
  ]) {
    function feel() {
      const p = page();
      const chapters = ['ch1', 'ch2', 'ch3', 'ch4'];
      chapters.forEach((chapter, i) => p.block(chapter, 180 + 2000 * i, 80));
      const sub = p.block(id, 8080, 100);
      sub.textContent = title;
      sub.tagName = 'H3';
      p.start();
      p.send({ type: 'ending', chapters, links: [], sections: [] });
      return p;
    }
    const first = feel();
    first.fire('touchstart');
    first.scroll(8025);
    first.advance(220);
    const saved = first.posted.filter(m => m.type === 'place').pop();
    check(kind + ' saved under IV', Number(saved.headingId === 'ch4'), 1);
    const p = feel();
    const steps = [{ kind, [kind]: saved[kind], fraction: saved.fraction }, { kind: 'top' }];
    const restore = { type: 'goto', steps, restore: true };
    p.send(restore);
    const positions = () => p.posted.filter(m => m.type === 'restoredPosition');
    const position = positions().pop() || {};
    check(kind + ' lands at the saved line', p.env.scrollY, 8025);
    check(kind + ' selects IV before any scroll', Number(position.headingId === 'ch4'), 1);
    check(kind + ' restores progress', position.progress * 39100, 8025);
    const retry = { ...restore, unlessMoved: true };
    for (const ms of [60, 140, 300]) { p.advance(ms); p.send(retry); }
    check(kind + ' restoration leaves saved place unchanged', p.posted.filter(m => m.type === 'place').length, 0);
    const count = positions().length;
    p.fire('touchstart');
    p.scroll(2100);
    p.send(retry);
    p.advance(250);
    check(kind + ' manual scroll beats late restore', p.env.scrollY, 2100);
    check(kind + ' no stale sidebar update', positions().length, count);
    const moved = p.posted.filter(m => m.type === 'place').pop();
    check(kind + ' next gesture saves II', Number(moved && moved.headingId === 'ch2'), 1);
    const q = feel();
    q.send(restore);
    q.jump('ch3');
    q.send(retry);
    check(kind + ' Contents beats late restore', q.env.scrollY, 4100);
  }
  {
    const p = page();
    p.block('ch1', 100, 80);
    p.block('ch4', 5080, 100);
    p.start();
    p.send({ type: 'ending', chapters: ['ch1', 'ch4'], links: [], sections: [] });
    const read = () => p.posted.filter(m => m.type === 'restoredPosition').pop() || {};
    p.send({ type: 'goto', restore: true, steps: [{ kind: 'quote', quote: 'missing' },
      { kind: 'heading', id: 'ch4' }, { kind: 'top' }] });
    check('edited page reports surviving heading', Number(read().headingId === 'ch4'), 1);
    p.send({ type: 'goto', restore: true, steps: [{ kind: 'top' }] });
    check('top fallback clears stale progress', read().progress, 0);
    check('top fallback reports first chapter', Number(read().headingId === 'ch1'), 1);
    check('fallback does not replace saved history', p.posted.filter(m => m.type === 'place').length, 0);
  }
  {
    const p = page(), body = p.env.document.body;
    p.block('chapter', 300, 80);
    p.start();
    const query = body.querySelectorAll;
    let vectorReads = 0, regularReads = 0;
    const drawing = { ownerSVGElement: {}, getBoundingClientRect() { vectorReads++; return { width: 0 }; } };
    const box = { getBoundingClientRect() { regularReads++; return { width: 0 }; } };
    body.querySelectorAll = s => s === '*' ? [box, ...Array(3000).fill(drawing)] : query.call(body, s);
    p.send({ type: 'text', factor: 1.35 });
    p.advance(1600);
    check('wide fitting still measures HTML boxes', regularReads, 1);
    check('wide fitting skips geometry of SVG descendants', vectorReads, 0);
  }

  // QA-001. Model the measured SE scroll offset, not any particular font
  // metrics. The figure shrinks as text above it wraps into fewer lines.
  for (const signal of ['normal', 'body', 'column', 'inset', 'intermediate', 'touch']) {
    const p = page(), env = p.env, doc = env.document.documentElement;
    env.innerWidth = doc.clientWidth = 375;
    env.innerHeight = 667;
    p.block('inside-one-layer', 6500, 80);
    const matrix = p.block('Figure 4', 9000, 1000);
    const later = p.block('Figure 7', 13100, 600);
    matrix.tagName = later.tagName = 'FIGURE';
    p.start();
    p.fire('DOMContentLoaded');
    env.layout();
    p.send({ type: 'insets', top: 68 });
    p.jump('inside-one-layer');
    p.advance(2000);
    p.fire('touchstart');
    p.scroll(9616);
    p.fire('touchend');
    p.advance(3500);
    p.send({ type: 'text', factor: 1.35 });
    matrix.y = 15033; matrix.height = 2000; later.y = 20000;
    env.layout();
    p.advance(3200);
    check(signal + ' enlarged portrait', env.scrollY, 16349);
    if (signal === 'intermediate') {
      env.innerWidth = 610;
      p.fire('resize');
    }
    if (signal === 'inset') p.fire('resize'); // before the new width
    if (signal !== 'column') env.innerWidth = 667;
    doc.clientWidth = 667; env.innerHeight = 375;
    matrix.y = 10000; matrix.height = 1000; later.y = 16441;
    if (signal === 'normal') p.fire('resize');
    if (signal === 'touch') {
      p.fire('touchstart');
      p.scroll(16480);
    }
    if (signal === 'inset' || signal === 'normal') p.send({ type: 'insets', top: 76 });
    else if (signal !== 'intermediate') env.layout();
    p.advance(31000);
    if (signal === 'touch') {
      check('new touch wins over a late width report', env.scrollY, 16480);
      continue;
    }
    const expected = signal === 'inset' || signal === 'normal' ? 10608 : 10616;
    check(signal + ' retains Figure 4 in landscape', env.scrollY, expected);
    doc.scrollHeight += 800;
    p.scroll(expected + 50);
    env.layout();
    p.advance(1900);
    check(signal + ' height-only report leaves the page alone', env.scrollY, expected + 50);
    env.innerWidth = doc.clientWidth = 375; env.innerHeight = 667;
    matrix.y = 15033; matrix.height = 2000; later.y = 20000;
    p.send({ type: 'insets', top: 68 });
    p.fire('resize');
    env.layout();
    p.advance(3000);
    check(signal + ' portrait again', env.scrollY, 16349);
  }
  // QA-003. Use the real capture and modal observer, including a queued resize
  // correction from the obscured shelf. All coordinates are CSS pixels.
  function detail(top, mini, trigger = 'pointerdown') {
    const p = page(), env = p.env, doc = env.document;
    const earlier = p.block('earlier', 3020, 500, { book: true });
    const card = p.block('rank5', 3000 + top - 40, 680, { book: true });
    const title = p.block('title', 3000 + top, 60);
    const label = p.block('Fiction', 64, 60, { pinned: true });
    p.block('next', 12500, 200);
    const column = { querySelector: () => label };
    card.querySelector = s => s === '.book-title' ? title : null;
    card.closest = s => s === '[data-id]' ? card : s === '.shelf-col' && !mini ? column : null;
    card.focus = () => {};
    let notify, open = false;
    const modal = {
      parentElement: doc.body, setAttribute() {}, removeAttribute() {},
      classList: { add() {}, contains: () => open },
      querySelector: () => ({ scrollTop: 0 })
    };
    env.MutationObserver = class { constructor(fn) { notify = fn; } observe() {} };
    doc.querySelector = s => s === '#modal .modal-book' ? { closest: () => modal } : null;
    p.start();
    p.send({ type: 'ending', chapters: [], links: [], sections: [] });
    p.scroll(3000);
    p.fire(trigger, { target: card });
    open = true;
    notify();
    return Object.assign(p, {
      title, earlier,
      close() { open = false; notify(); },
      move(y, height = 96) { title.y = y; title.height = height; card.y = y - 40; },
      turn() {
        env.innerWidth = doc.documentElement.clientWidth = 560;
        env.innerHeight = 660;
        p.send({ type: 'insets', top: 76, bottom: 32 });
        p.fire('resize');
      }
    });
  }
  {
    const p = detail(840);
    p.scroll(2400);
    p.close();
    p.advance(2000);
    check('unchanged shelf keeps exact offset', p.env.scrollY, 3000);
  }
  for (const delay of [0, 125, 1800]) {
    const p = detail(840);
    p.send({ type: 'text', factor: 1.35 });
    p.turn();
    p.move(8300);
    p.advance(delay);
    p.close();
    p.advance(2500);
    check('rank 5 title after Back at ' + delay, p.title.getBoundingClientRect().bottom, 616);
  }
  for (const mini of [false, true]) {
    const p = detail(10, mini);
    p.turn();
    p.move(1960);
    p.close();
    p.advance(2100);
    check('clear header and shelf ' + mini, p.title.getBoundingClientRect().top, mini ? 92 : 152);
  }
  {
    const p = detail(320);
    p.close();
    p.advance(100);
    p.turn();
    p.advance(280);
    p.move(8500);
    p.advance(2000);
    check('late reflow after Back', p.title.getBoundingClientRect().top, 320);
  }
  {
    const p = detail(320);
    p.move(8700);
    p.close();
    check('text-only reflow', p.title.getBoundingClientRect().top, 320);
    p.fire('touchstart');
    p.scroll(8900);
    p.move(9700);
    p.advance(2200);
    check('manual scroll wins after Back', p.env.scrollY, 8900);
  }
  {
    const p = detail(320);
    p.move(8700);
    p.close();
    p.jump('next');
    p.move(9700);
    p.advance(2200);
    check('Contents wins after Back', p.env.scrollY, 12420);
  }
  for (const trigger of ['click', 'keydown']) {
    const p = detail(340, false, trigger);
    p.move(5900);
    p.close();
    p.advance(1700);
    check(trigger + ' returns to title', p.title.getBoundingClientRect().top, 340);
  }
  {
    const p = detail(410);
    p.move(8600);
    p.close();
    p.advance(140);
    p.move(3410, 60);
    p.advance(2000);
    check('reversed reflow returns to original offset', p.env.scrollY, 3000);
    const saved = p.posted.filter(m => m.type === 'place').pop();
    check('reversed reflow updates the kept place', saved ? saved.path[0] : -1, 0);
  }
  {
    const p = detail(820);
    p.move(7600, 820);
    p.turn();
    p.close();
    p.advance(2000);
    check('oversized title begins below Fiction', p.title.getBoundingClientRect().top, 152);
  }
  {
    const p = detail(840);
    p.move(9400);
    p.title.isConnected = false;
    p.close();
    p.advance(2000);
    check('detached title falls back to original offset', p.env.scrollY, 3000);
  }
  // An update brought another page under a kept place. Steps are as RestoreStep.messages in AMCore writes them; the block
  // at 2000 points of 39100 stood under the reading line, which is 80 points down.
  function changed(height, chapters = []) {
    const p = page();
    p.env.document.documentElement.scrollHeight = height || 40000;
    p.add = (id, text, y, h, flags) => { const b = p.block(id, y, h, flags); b.textContent = text; return b; };
    p.open = steps => {
      p.start();
      p.send({ type: 'ending', chapters, links: [], sections: [] });
      p.send({ type: 'goto', steps, restore: true });
      return p.env.scrollY;
    };
    return p;
  }
  const words = 'Tennessee', stood = { fraction: 0.5, progress: 0.5, depth: 1 };
  const byWords = { kind: 'quote', quote: words, ...stood }, share = { kind: 'progress', progress: 0.5 }, top = { kind: 'top' };
  {
    const p = changed();
    const shut = p.add('list', words, 0, 20);
    shut.getClientRects = () => [];
    shut.getBoundingClientRect = () => ({ top: 0, bottom: 0, height: 0 });
    p.add('section', words, 21000, 40);
    check('a changed page: words with no box are passed over', p.open([byWords, top]), 20940);
  }
  {
    const p = changed();
    p.add('one', words, 3000, 40); p.add('two', words, 19000, 40); p.add('three', words, 33000, 40);
    check('a changed page: of the same words the nearest', p.open([byWords, top]), 18940);
  }
  {
    const p = changed(0, ['ch1', 'ch2']);
    p.add('ch1', 'First', 2000, 40); p.add('one', words, 3000, 40);
    p.add('ch2', 'Second', 18000, 40); p.add('two', words, 19000, 40);
    check('a changed page: the same words under the same heading', p.open([{ ...byWords, heading: 'ch1', progress: 0.1 }, top]), 2940);
  }
  {
    const p = changed(0, ['ch1', 'ch2']);
    p.add('ch1', 'First', 2000, 40); p.add('ch2', 'Second', 18000, 40); p.add('else', 'Other words', 19000, 40);
    const at = share => [byWords, { kind: 'heading', id: 'ch1', progress: share }, top];
    check('a changed page: the words are gone, as far under the heading', p.open(at(0.25)), 9775);
    p.send({ type: 'goto', steps: at(0.75), restore: true });
    check('a changed page: the heading, when that far is another chapter', p.env.scrollY, 1920);
  }
  {
    const p = changed();
    p.add('st-tennessee', 'New words', 5000, 400);
    check('a changed page: the part with an id of its own', p.open([byWords, { kind: 'anchor', id: 'st-tennessee', fraction: 0.5 }, share, top]), 5120);
    p.send({ type: 'goto', steps: [{ kind: 'anchor', id: 'gone', fraction: 0.5 }, share, top], restore: true });
    check('a changed page: nothing is left but how far', p.env.scrollY, 19550);
  }
  {
    const p = changed(3000);
    p.add('all', 'Other words', 500, 40);
    check('a much shorter page is not opened past its end', p.open([byWords, { kind: 'progress', progress: 1 }, top]), 2100);
  }
  {
    const p = changed();
    p.add('empty', '', 3000, 300);
    check('a changed page: a picture without words is not taken for another', p.open([{ kind: 'quote', quote: '', ...stood }, share, top]), 19550);
  }
  {
    const p = changed();
    p.add('dash', '\u2014', 19000, 40);
    check('a changed page: a dash alone is not taken for a picture',
      p.open([{ kind: 'key', key: '811c9dc5', fraction: 0.5, progress: 0.01, depth: 1 }, { kind: 'progress', progress: 0.01 }, top]), 391);
  }
  {
    const p = changed();
    const part = p.add('st-tennessee', 'New words', 5000, 400);
    part.contains = b => b === part;
    p.add('table', words, 13000, 40);
    check('a changed page: the same words outside the kept part are others',
      p.open([{ ...byWords, anchor: 'st-tennessee' }, { kind: 'anchor', id: 'st-tennessee', fraction: 0.5 }, top]), 5120);
  }
  for (const id of ['ch1', 'the-first-chapter']) {
    const p = changed(0, [id, 'ch2']);
    const first = p.add('ch1', 'The first chapter', 2000, 40), second = p.add('ch2', 'Second', 18000, 40);
    first.tagName = second.tagName = 'H2';
    p.add('else', words, 19000, 40);
    check('a changed page: the same words outside the kept chapter are others, ' + id,
      p.open([{ ...byWords, heading: id }, { kind: 'heading', id, progress: 0.25 }, top]), 9775);
  }
  // A place of an earlier build has no part. Its short words are followed near by and in sight alone.
  {
    const p = changed(0, ['ch1', 'ch2']);
    p.add('ch1', 'First', 2000, 40); p.add('ch2', 'Second', 30000, 40);
    const fold = { getClientRects: () => [1], getBoundingClientRect: () => ({ top: 19000 - p.env.scrollY, bottom: 19040 - p.env.scrollY, height: 40 }) };
    const row = p.add('row', words + ' and more', 26000, 40);
    row.closest = s => s === 'details:not([open])' ? fold : null;
    const at = [{ ...byWords, heading: 'ch1' }, { kind: 'heading', id: 'ch1', progress: 0.5 }, top];
    check('an old place: short words in a closed list near by are others', p.open(at), 19550);
    p.add('far', words, 26000, 40);
    p.send({ type: 'goto', steps: at, restore: true });
    check('an old place: short words far down the chapter are others', p.env.scrollY, 19550);
    p.add('near', words, 20000, 40);
    p.send({ type: 'goto', steps: at.map(s => s.kind === 'quote' ? { ...s, depth: 3 } : s), restore: true });
    check('an old place: short words at another depth are others', p.env.scrollY, 19550);
    p.send({ type: 'goto', steps: at, restore: true });
    check('an old place: short words near by are the kept ones', p.env.scrollY, 19940);
  }
  {
    const long = 'A whole line of words that no label on the page would ever hold';
    const kept = { kind: 'quote', quote: long.slice(0, 40), ...stood };
    const p = changed(0, ['ch1', 'ch2']);
    p.add('ch1', 'First', 2000, 40); p.add('ch2', 'Second', 30000, 40); p.add('moved', long, 26000, 40);
    check('an old place: a whole line is followed through its chapter', p.open([{ ...kept, heading: 'ch1' }, share, top]), 25940);
    p.send({ type: 'goto', steps: [kept, share, top], restore: true });
    check('an old place: and not far into another one', p.env.scrollY, 19550);
  }
  {
    const p = changed();
    p.add('one', 'Words that the page has changed by itself', 3000, 40);
    p.add('two', words, 19000, 40);
    check('an unchanged page: the path decides alone, whatever words stand there',
      p.open([{ kind: 'path', path: [0], fraction: 0.5 }, byWords, top]), 2940);
  }
  {
    const p = page();
    const part = p.block('part', 1000, 1000);
    p.env.document.body.contains = el => el === part;
    part.querySelectorAll = () => [];
    part.closest = s => s === '[id]' ? part : null;
    p.start();
    p.fire('touchstart');
    p.scroll(1420);
    part.y = 3000; part.height = 4000;          // a turn before the place is written down
    p.advance(200);
    const saved = p.posted.filter(m => m.type === 'place').pop();
    check('both fractions are of the same layout', saved.anchorFraction, saved.fraction);
    check('and of the one the reader saw', saved.anchorFraction, 0.5);
  }
  if (failed) throw Error(failed + ' reader place checks failed');
})();
