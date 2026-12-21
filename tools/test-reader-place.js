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
    function fire(name) { (listeners[name] || []).forEach(fn => fn({})); }
    function scroll(y) {
      if (y !== env.scrollY) {
        env.scrollY = y;
        fire('scroll');
      }
    }
    const body = {
      children: [], querySelector() { return null; }, append() {},
      querySelectorAll(selector) {
        if (selector === '*' || selector.indexOf('[id]') !== -1) return [];
        return this.children.filter(el => !el.book || selector.includes('article.shelf-card'));
      }
    };
    const document = {
      body, readyState: 'loading', addEventListener() {},
      documentElement: { style: { setProperty() {} }, setAttribute() {}, removeAttribute() {},
                         clientWidth: 740, scrollHeight: 40000 },
      querySelector() { return null; },
      createElement() { return { append() {}, setAttribute() {}, addEventListener() {} }; },
      querySelectorAll(selector) {
        return selector === 'h1, h2, h3, h4' ? body.children.filter(el => el.tagName === 'H2') : [];
      },
      getElementById(id) { return body.children.find(el => el.id === id); }
    };
    const env = {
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
  if (failed) throw Error(failed + ' reader place checks failed');
})();
