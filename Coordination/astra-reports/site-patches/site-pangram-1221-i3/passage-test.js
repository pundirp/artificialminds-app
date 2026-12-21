// node passage-test.js path/to/a-likely-story.html (after both patches)
'use strict';
const page = require('node:fs').readFileSync(process.argv[2], 'utf8');
function check(ok, reason){ if (!ok) throw Error(reason); }
const start = page.indexOf("document.querySelectorAll('.pfig .pcard.clip')");
const end = page.indexOf("/* reset every row to 'not run' */", start);
check(start >= 0 && end > start, 'missing disclosure script');
check(!page.includes('.pcard.clip{max-height') && page.includes('.pcard.clip.preview p{max-height'), 'unguarded clipping');
const cards = Array.from(page.matchAll(/<div class="pcard clip"><span class="tlabel">([^<]+)<\/span><p>(.*?)<\/p>/g), m => {
  const card = {
    passage: {textContent:m[2]}, title: {textContent:m[1], replaceWith(button){ card.button = button; }},
    querySelector(sel){ return sel === '.tlabel' ? this.title : sel === 'p' ? this.passage : null; },
    classList: {toggle(name, on){ check(name === 'preview', 'unexpected class'); card.preview = on; }}
  };
  return card;
});
check(cards.length === 6, 'expected six complete cards');
const document = {
  querySelectorAll(selector){ check(selector === '.pfig .pcard.clip', 'wrong selector'); return cards; },
  createElement(tag){
    check(tag === 'button', 'expected semantic button');
    return {
      setAttribute(k,v){ this[k] = v; }, getAttribute(k){ return this[k]; },
      addEventListener(k, fn){ this[k] = fn; }
    };
  }
};
new Function('document', page.slice(start, end))(document);
check(new Set(cards.map(c => c.passage.id)).size === cards.length, 'duplicate IDs');
for(const c of cards){
  const b = c.button;
  check(b.type === 'button' && b.textContent === c.title.textContent, 'changed heading');
  check(b['aria-controls'] === c.passage.id && c.preview && b['aria-expanded'] === 'false', 'initial state');
  b.click();
  check(!c.preview && b['aria-expanded'] === 'true', 'cannot read');
  check(cards.filter(item => !item.preview).length === 1, 'unrelated passage opened');
  b.click();
  check(c.preview && b['aria-expanded'] === 'false', 'cannot collapse');
}
check(page.includes('--ink-faint:#666666') && page.includes('--tint:#f2f2f2') &&
  /\.dial \.idle\{[^}]*fill:var\(--ink-faint\)/.test(page), 'idle colors');
const lum = n => ((n / 255 + .055) / 1.055) ** 2.4;
const ratio = (lum(242) + .05) / (lum(102) + .05);
check(ratio > 4.5, 'idle contrast');
console.log('Six disclosure fixtures passed. Idle contrast ' + ratio.toFixed(2));
