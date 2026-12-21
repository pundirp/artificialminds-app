// node passage-test.js path/to/a-likely-story.html (after both patches)
'use strict';
const page = require('node:fs').readFileSync(process.argv[2], 'utf8');
function check(ok, reason){ if (!ok) throw Error(reason); }
const start = page.indexOf("document.querySelectorAll('.pfig .pcard.clip')");
const end = page.indexOf("/* reset every row to 'not run' */", start);
check(start >= 0 && end > start, 'missing disclosure script');
check(!page.match(/\.pcard\.clip[^\n]*max-height/), 'unguarded clipping');
const cards = Array.from(page.matchAll(/<div class="pcard clip"><span class="tlabel">([^<]+)<\/span><p>(.*?)<\/p>/g), m => {
  const before = page.slice(0, m.index);
  const figure = before.slice(before.lastIndexOf('<figure'));
  const row = figure.slice(figure.lastIndexOf('data-row'));
  const rewrite = row.includes('class="prow out"');
  const heading = figure.match(/class="figtitle">([^<]+)/)[1];
  const original = rewrite && row.match(/class="tlabel">([^<]+)/)[1];
  const tail = m[2].match(/class="lead-in">[^<]+<\/span>([^<]+)(?:<\/span>)?$/)[1];
  const card = {
    rewrite, originalTail: tail,
    tail: {nodeType: 3, data: tail, after(span){ card.passage = span; }},
    title: {textContent:m[1], replaceWith(button){ card.button = button; }},
    querySelector(sel){
      if(sel === '.lead-in') return {nextSibling:this.tail};
      if(sel === '.tlabel') return this.title;
      if(sel === '.figtitle') return {textContent:heading};
      if(sel === '.full .tlabel') return {textContent:original};
    },
    closest(sel){ return sel === '.out' ? rewrite : this; }
  };
  return card;
});
check(cards.length === 6, 'expected six complete cards');
const document = {
  querySelectorAll(selector){ check(selector === '.pfig .pcard.clip', 'wrong selector'); return cards; },
  createElement(tag){
    if(tag === 'span') return {};
    check(tag === 'button', 'expected semantic button');
    return {
      setAttribute(k,v){ this[k] = v; }, getAttribute(k){ return this[k]; },
      addEventListener(k, fn){ this[k] = fn; }
    };
  }
};
new Function('document', page.slice(start, end))(document);
check(new Set(cards.map(c => c.passage.id)).size === cards.length, 'duplicate IDs');
check(new Set(cards.map(c => c.button['aria-label'])).size === 6, 'indistinguishable controls');
for(const c of cards){
  check(c.tail.data + c.passage.textContent === c.originalTail, 'lost passage content');
  check(c.tail.data.length < c.originalTail.length && c.tail.data.endsWith('.'), 'invalid preview');
  const b = c.button;
  check(b.type === 'button' && b.textContent === c.title.textContent, 'changed heading');
  check(b['aria-controls'] === c.passage.id && c.passage.hidden && b['aria-expanded'] === 'false', 'initial state');
  b.click();
  check(!c.passage.hidden && b['aria-expanded'] === 'true', 'cannot read');
  check(cards.filter(item => !item.passage.hidden).length === 1, 'unrelated passage opened');
  b.click();
  check(c.passage.hidden && b['aria-expanded'] === 'false', 'cannot collapse');
}
const focusCode = page.match(/var nb = r\.querySelector\('\.out \.pcard button\.tlabel'\).*\n\s*if\(nb\) nb\.focus\(\);/);
check(focusCode, 'missing rewrite focus');
for(const c of cards.filter(c => c.rewrite)){
  let focused = false;
  c.button.focus = () => { focused = true; };
  new Function('r', focusCode[0])({querySelector: sel => sel === '.out .pcard button.tlabel' ? c.button : null});
  check(focused, 'did not focus rewrite');
}
check(page.includes('--ink-faint:#666666') && page.includes('--tint:#f2f2f2') &&
  /\.dial \.idle\{[^}]*fill:var\(--ink-faint\)/.test(page), 'idle colors');
const lum = n => ((n / 255 + .055) / 1.055) ** 2.4;
const ratio = (lum(242) + .05) / (lum(102) + .05);
check(ratio > 4.5, 'idle contrast');
console.log('Six disclosure fixtures passed. Idle contrast ' + ratio.toFixed(2));
