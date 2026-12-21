// Run from the repository root with Node or JavaScriptCore. No network.
// Use the place suite's page double and the bundled viewer's actual open/close logic.
(function () {
  'use strict';
  const read = typeof require === 'function' ? p => require('fs').readFileSync(p, 'utf8') : readFile;
  const log = typeof print === 'function' ? print : console.log;
  const source = read('Contract/reader.js'), suite = read('tools/test-reader-place.js');
  const start = suite.indexOf('  function page() {'), end = suite.indexOf('\n  }\n', start);
  if (start < 0 || end < 0) throw Error('Missing reader place fixture');
  const page = Function('source', suite.slice(start, end + 5) + '\nreturn page;')(source);
  const pages = JSON.parse(read('Pages/manifest.json')).pages;
  const name = Object.keys(pages).find(key => key.endsWith('/a-talking-machine-of-your-own.html'));
  const html = read('Pages/' + pages[name].name);
  const script = html.indexOf('(function(){', html.indexOf('/* The whole page at full size.'));
  const stop = html.indexOf('</script>', script);
  if (script < 0 || stop < 0) throw Error('Missing newspaper viewer');
  const viewer = Function('document', 'window', 'location', 'history', html.slice(script, stop));
  let failed = 0;
  function check(label, ok) {
    if (!ok) failed++;
    log((ok ? 'PASS ' : 'FAIL ') + label);
  }

  function fixture(mode, backDelay = 65, restoreDelay = 0) {
    const p = page(), w = p.env, d = w.document;
    p.block('ch1', 580, 80);
    p.block('ch4', 6080, 80);
    p.block('glossary', 12080, 80);
    p.start();
    p.send({type: 'ending', chapters: ['ch1', 'ch4', 'glossary'], links: [], sections: []});
    p.scroll(500);
    const handlers = {};
    function element() {
      const events = {};
      return {
        classList: { add() {}, remove() {} },
        focus() { d.activeElement = this; },
        addEventListener(type, fn) { events[type] = fn; },
        click() { events.click({ preventDefault() {} }); },
        dispatchEvent(event) { handlers[event.type](event); },
        appendChild(child) { if (!this.firstChild) this.firstChild = child; }
      };
    }
    const fig = element(), box = element(), more = element(), pic = element();
    const close = element(), link = element(), sc = element(), cap = element();
    box.hidden = true;
    box.getClientRects = () => box.hidden ? [] : [{}];
    box.getAttribute = () => null;
    box.querySelector = s => ({ '.clip-box-inner': element(), '.clip-box-cap': cap,
      '.clip-close': close, '.clip-box-scroll': sc })[s];
    fig.querySelector = s => ({ '.clip-more': more, '.clip-pic img': pic, figcaption: cap })[s];
    more.querySelector = () => link;
    d.documentElement.classList = box.classList;
    const byID = d.getElementById;
    d.getElementById = id => id === 'clip-box' ? box : id === 'fig-clipping' ? fig : byID(id);
    d.querySelector = s => s === '#clip-box.clip-box' ? box : null;
    const all = d.querySelectorAll;
    d.querySelectorAll = s => s.includes('aria-modal') ? [box] : all(s);
    d.createElement = () => ({ complete: true });
    d.addEventListener = (event, fn) => { handlers[event] = fn; };
    w.KeyboardEvent = class {
      constructor(type, init) { this.type = type; this.key = init.key; }
      preventDefault() { this.defaultPrevented = true; }
    };
    p.backCount = 0;
    w.history = mode === 'none' ? null : {
      state: null, pushState(s) { this.state = s; },
      back() {
        p.backCount++;
        if (mode === 'blocked') return;
        w.setTimeout(() => {
          this.state = null;
          p.fire('popstate', { state: null });
          const restore = () => p.scroll(mode === 'different' ? 1500 : 500);
          if (restoreDelay) w.setTimeout(restore, restoreDelay);
          else restore();
        }, backDelay);
      }
    };
    viewer(d, w, { href: 'local' }, w.history);
    return Object.assign(p, { box, link, pic, close });
  }

  for (const opener of ['pic', 'link']) {
    const p = fixture();
    p[opener].click();
    p.jump('glossary');
    check(opener + ' dismisses the full-size viewer', p.box.hidden);
    p.advance(200);
    check(opener + ' reaches glossary after Back', p.env.scrollY === 12000 && p.backCount === 1 &&
      p.posted.some(m => m.type === 'place' && m.headingId === 'glossary'));
    p.jump('ch4');
    p.advance(1000);
    check(opener + ' later chapter persists', p.env.scrollY === 6000);
  }
  {
    const p = fixture();
    p.pic.click();
    p.jump('glossary');
    p.jump('ch4');
    p.send({ type: 'goto', restore: true, steps: [{ kind: 'heading', id: 'ch1' }] });
    p.advance(900);
    check('rapid selection closes once and last choice wins', p.box.hidden && p.backCount === 1 && p.env.scrollY === 6000);
    const places = p.posted.filter(m => m.type === 'place');
    check('only final chapter saved', places.length === 1 && places[0].headingId === 'ch4');
    check('no native back action', !p.posted.some(m => m.type === 'key'));
  }
  {
    const p = fixture();
    p.pic.click();
    p.env.history.state = null;
    p.jump('ch4');
    p.advance(900);
    check('missing history marker does not strand the selection', p.box.hidden && p.env.scrollY === 6000);
  }
  for (const mode of ['none', 'blocked']) {
    const p = fixture(mode);
    p.link.click();
    p.jump('ch4');
    p.advance(900);
    check(mode + ' history still reaches chapter', p.box.hidden && p.env.scrollY === 6000);
  }
  {
    const p = fixture();
    p.pic.click();
    p.close.click();
    p.jump('glossary');
    p.advance(900);
    check('selection during explicit Close survives pending Back', p.backCount === 1 && p.env.scrollY === 12000);
  }
  {
    const p = fixture();
    p.pic.click();
    p.send({ type:'goto', restore:true, steps:[{kind:'heading', id:'ch1'}] });
    check('passive restore leaves the viewer alone', !p.box.hidden && !p.backCount);
    p.jump('ch4');
    p.fire('pagehide');
    p.advance(900);
    check('no deferred landing after pagehide', p.env.scrollY === 500);
  }
  // Bracket the fallback boundary and emulate scroll restoration one frame later.
  for (const delay of [65, 499, 500, 501, 900]) {
    for (const lag of [0, 16]) {
      const p = fixture('normal', delay, lag);
      p.link.click();
      p.jump('ch4');
      p.advance(10);
      p.jump('glossary');
      p.advance(1400);
      const saves = p.posted.filter(m => m.type === 'place');
      check('history ' + delay + ' ms, restore +' + lag + ' ms', p.env.scrollY === 12000 &&
        p.box.hidden && p.backCount === 1 && saves.length === 1 && saves[0].headingId === 'glossary');
    }
  }
  for (const event of ['touchstart', 'wheel']) {
    for (const delay of [65, 900]) {
      const p = fixture('normal', delay, 16);
      p.pic.click();
      p.jump('glossary');
      p.advance(20);
      p.fire(event);
      p.scroll(6000);
      p.advance(1400);
      const saves = p.posted.filter(m => m.type === 'place');
      check(event + ' before Back ' + delay, p.env.scrollY === 6000 &&
        saves.length > 0 && saves.every(m => m.headingId === 'ch4'));
    }
  }
  {
    const p = fixture('normal', 900, 16);
    p.link.click();
    p.jump('glossary');
    p.advance(600);
    p.jump('ch4');
    p.advance(700);
    check('choice after fallback wins', p.env.scrollY === 6000 && p.backCount === 1);
  }
  for (const lag of [0, 16]) {
    const p = fixture('normal', 65, lag);
    p.link.click();
    p.jump('glossary');
    p.advance(70);
    p.fire('touchstart');
    p.scroll(6000);
    p.advance(800);
    check('gesture during paint wins with lag ' + lag, p.env.scrollY === 6000);
  }
  {
    const p = fixture('different', 900);
    p.link.click();
    p.jump('glossary');
    p.advance(1400);
    check('unrelated offset left alone', p.env.scrollY === 1500);
  }
  if (failed) throw Error(failed + ' clipping checks failed');
})();
