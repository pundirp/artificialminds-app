// node grammar-rounds.js path/to/c05-grammar-trap.html
// Runs only the local exercise, without page resources or a browser.
'use strict';
const page = require('node:fs').readFileSync(process.argv[2], 'utf8');
const begin = page.lastIndexOf('<script>', page.indexOf('var LINES = ['));
const end = page.indexOf('</script>', begin);
if (begin < 0 || end < 0) throw Error('Missing exercise');
const exercise = new Function('document', 'window', 'requestAnimationFrame', page.slice(begin + 8, end));
function check(value, why) { if (!value) throw Error(why); }

function fixture(reduced) {
  const ids = {}, tasks = [];
  let now = 0, hasReset = false;
  function schedule(fn, ms) { tasks.push({fn, at: now + ms}); }
  function advance(ms) {
    const until = now + ms;
    while (tasks.length) {
      tasks.sort((a, b) => a.at - b.at);
      if (tasks[0].at > until) break;
      const task = tasks.shift();
      now = task.at;
      task.fn();
    }
    now = until;
  }
  function element(tag) {
    const attrs = {}, classes = new Set();
    return {
      tag, style: {}, children: [], className: '',
      classList: {add: k => classes.add(k), remove: k => classes.delete(k), contains: k => classes.has(k)},
      set id(v) { ids[v] = this; },
      set innerHTML(s) { check(s === '', 'Unexpected HTML'); this.children = []; },
      appendChild(node) { this.children.push(node); node.parentNode = this; },
      removeChild(node) { this.children.splice(this.children.indexOf(node), 1); node.parentNode = null; },
      addEventListener(key, fn) { this[key] = fn; },
      setAttribute(k, v) { attrs[k] = v; },
      removeAttribute(k) { delete attrs[k]; },
      getAttribute(k) { return attrs[k]; },
      querySelectorAll(key) {
        const [tag, cls] = key.split('.');
        return this.children.filter(c => (!tag || tag === c.tag) && c.className.split(' ').includes(cls));
      },
      querySelector(key) { return this.querySelectorAll(key)[0]; },
      getBoundingClientRect() { return {left: 40, top: 100}; }
    };
  }
  for (const id of ['lines','tray','trayEmpty','summary','restore','note','hint']) ids[id] = element('div');
  ids.summary.hidden = true;
  ids.tray.appendChild(ids.trayEmpty);
  exercise({createElement: element, body: element('body'), getElementById: key => ids[key]},
    {matchMedia: () => ({matches: reduced}), getComputedStyle: () => ({font:'16px serif'}), setTimeout:schedule},
    fn => schedule(fn, 16));
  const button = i => ids['sent-' + i].querySelector('button.tok');
  function state(count, explanation) {
    const items = ids.tray.querySelectorAll('.tray-item');
    check(items.length === count, 'Tray count at ' + count);
    check([0,1,2,3].filter(button).length === 4-count, 'Subject controls at ' + count);
    check(ids.summary.hidden === !(count === 4 || explanation), 'Stale summary at ' + count);
    check(ids.summary.classList.contains('show') === !ids.summary.hidden, 'Summary transition');
    check(ids.note.classList.contains('show') === explanation, 'Reset note visibility');
    if (count === 4 && hasReset) check(ids.note.getAttribute('aria-hidden') === 'true', 'Reset note exposed early');
    if (explanation) check(ids.note.getAttribute('aria-hidden') !== 'true', 'Reset note inaccessible');
  }
  return {button, advance, state, reset: () => { ids.restore.click(); hasReset = true; }};
}

function orders(list) {
  if (!list.length) return [[]];
  return list.flatMap(i => orders(list.filter(j => i !== j)).map(rest => [i, ...rest]));
}
for (const reduced of [false, true]) {
  for (const order of orders([0,1,2,3])) {
    const f = fixture(reduced);
    f.state(0, false);
    for (const i of [3,2,1,0]) f.button(i).click();
    f.advance(3000);
    f.state(4, false);
    f.reset();
    f.advance(3000);
    f.state(0, true);
    for (let i = 0; i < order.length; i++) {
      f.button(order[i]).click();
      f.advance(1500);
      f.state(i+1, false);
    }
    f.reset();
    f.state(0, true);
    f.button(1).click();
    f.state(1, false);
    for (const i of [3,3,0,2]) f.button(i).click();
    f.advance(3000);
    f.state(4, false);
  }
}
console.log('48 three-round sequences passed');
