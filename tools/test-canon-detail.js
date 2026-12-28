// Run from the repository root with Node or JavaScriptCore.
// Reuse the reader's deterministic WebKit doubles. Only the modal and the
// site's own click handlers below are simulated. The app bridge runs intact.
(function () {
  'use strict';
  const read = typeof require === 'function' ? p => require('fs').readFileSync(p, 'utf8') : readFile;
  const harness = read('tools/test-reader-place.js');
  const start = harness.indexOf('function page()');
  const end = harness.indexOf('\n  }', start);
  if (start < 0 || end < 0) throw Error('Missing page fixture');
  const page = Function('source', 'return ' + harness.slice(start, end + 4))(read('Contract/reader.js'));
  let passed = 0;
  function check(value, label) {
    if (!value) throw Error(label);
    passed++;
  }
  function fixture(name = 'Code Dependent') {
    const p = page(), env = p.env, doc = env.document;
    const card = p.block('rank32', 2900, 450, {book:true});
    const title = p.block(name, 3150, 60);
    const chip = { selected:false, getAttribute(k) { return k === 'data-filter' ? 'nonfiction' : String(this.selected); },
      click() { this.selected = true; } };
    let open = false, notify;
    const events = {};
    const dialog = {
      top: 900, scrollTop: 0, clientHeight: 500, scrollHeight: 2500,
      getBoundingClientRect() { return {top:64}; },
      closest() { return open ? modal : null; },
      addEventListener(key, callback) { events[key] = callback; },
      querySelectorAll() { return [{ textContent:'What it predicted', getBoundingClientRect() {
        const top = 64 + dialog.top - dialog.scrollTop;
        return {top, height:120, bottom:top+120};
      }}]; }
    };
    const modal = { parentElement:doc.body, classList:{add(){}, contains:()=>open},
      setAttribute(){}, removeAttribute(){}, querySelector:()=>dialog };
    env.MutationObserver = class { constructor(fn) { this.fn = fn; } observe(what) { if (what === modal) notify = this.fn; } };
    card.querySelector = s => s === '.book-title' ? title : null;
    card.closest = s => s === '[data-id]' ? card : null;
    card.getAttribute = () => 'r11';
    card.click = () => {
      p.fire('click', {target:card});
      open = true;
      env.setTimeout(notify, 0);
    };
    const query = doc.querySelectorAll, byId = doc.getElementById;
    doc.getElementById = s => s === 'modalTitle' ? title : byId(s);
    doc.querySelector = s => s === '#modal .modal-book' ? {closest:()=>modal} : null;
    doc.querySelectorAll = s => s === '.controls button.chip[data-filter]' ? [chip] :
      s === '.card[data-id]' ? [card] : query(s);
    p.start();
    p.send({type:'ending', chapters:[], links:[], sections:[]});
    return Object.assign(p, { card, chip, dialog, events, open:()=>open,
      close() { open = false; notify(); },
      last:()=>p.posted.filter(m => m.type === 'place').pop(),
      restore(saved, extra={}) {
        p.send({type:'goto', restore:true, canonBook:saved.canonBook, canonFilter:saved.canonFilter,
          steps:[{kind:'path', path:saved.path, fraction:saved.fraction}], ...extra});
        p.advance(10);
      }
    });
  }
  const a = fixture();
  a.chip.click();
  a.scroll(3000);
  a.card.click();
  a.advance(10);
  check(a.last() && a.last().canonBook && a.last().canonBook.progress === 0, 'opening saves the top');
  a.dialog.scrollTop = 944;
  a.events.scroll();
  a.send({type:'pause'});
  const saved = a.last();
  check(saved.canonFilter === 'nonfiction' && saved.canonBook.fraction === 0.5, 'pause before debounce');
  for (const delay of [0, 100, 475, 950]) {
    const b = fixture();
    b.restore(saved);
    check(b.open() && b.chip.selected && b.dialog.scrollTop === 944, 'first landing');
    b.advance(delay);
    b.dialog.top += 100;
    b.advance(1300);
    check(b.dialog.scrollTop === 1044, 'late movement');
    b.close();
    b.advance(1800);
    check(!b.last().canonBook && b.last().canonFilter === 'nonfiction' && b.env.scrollY === 3000, 'Back');
    const c = fixture();
    c.restore(b.last());
    check(!c.open(), 'closed book stays closed');
  }
  for (const action of ['touchstart','wheel','keydown','pointerdown']) {
    const b = fixture();
    b.restore(saved);
    b.events[action]();
    b.dialog.scrollTop = 1312;
    b.events.scroll();
    b.advance(1800);
    check(b.dialog.scrollTop === 1312, 'manual action wins');
    const c = fixture();
    c.restore(b.last());
    check(c.dialog.scrollTop === 1312, 'second cold launch');
  }
  for (const delay of [0, 80, 400]) {
    const b = fixture();
    b.restore(saved);
    b.advance(delay);
    b.dialog.scrollTop = 1170;
    b.events.scroll();
    b.close();
    b.restore(saved, {unlessMoved:true});
    b.advance(1800);
    check(!b.open() && !b.last().canonBook, 'Back cancels pending inner saves and retries');
    b.card.click();
    b.advance(1500);
    check(b.dialog.scrollTop === 0, 'a fresh open starts at the top');
  }
  const bottom = fixture();
  bottom.restore(saved);
  bottom.env.getComputedStyle = () => ({ getPropertyValue: () => '64px' });
  bottom.send({type:'scroll', page:false, down:true});
  bottom.advance(1400);
  check(bottom.dialog.scrollTop === 992 && bottom.env.scrollY === 3000, 'keyboard moves detail alone');
  bottom.dialog.scrollTop = 2000;
  bottom.events.scroll();
  bottom.advance(150);
  const again = fixture();
  again.dialog.scrollHeight += 600;
  again.restore(bottom.last());
  check(again.dialog.scrollTop === 2600, 'last line still at end after reflow');
  const changed = fixture('Replacement');
  changed.restore(saved);
  check(!changed.open(), 'never reopen a reassigned card ID');
  for (const flags of [{chosen:true}, {tint:true}, {unlessMoved:true}]) {
    const b = fixture();
    b.restore(saved, flags);
    check(!b.open(), 'explicit route or late retry');
  }
  (typeof print === 'function' ? print : console.log)(passed + ' Canon detail checks passed');
})();
