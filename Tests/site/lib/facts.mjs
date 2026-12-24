// The facts of the website that a reader must not find exchanged: which caption belongs to which picture, which story to
// which book, which law to which state. They are read from the site's files, never from a page in a browser, and they are
// compared with truth.json, the reviewed list. A test then asks a page for what the file says, not for what the page says.
import { inside, plain, tags } from './site.mjs';

// (A long dash is written as a short one: this repository holds none.)
const flat = (s) => plain(String(s ?? '')).replaceAll('\u2014', '-');
// The author's own name stands in many titles, and no person's name stands in this repository.
const unnamed = (s, x) => { const who = /<meta name="author" content="([^"]+)"/.exec(s.text('index.html'))?.[1]; return who ? x.replaceAll(who, 'the author') : x; };
const file = (x) => x.split('/').pop();
const start = (s, n = 160) => flat(s).slice(0, n);
const must = (m, what) => { if (!m) throw new Error(`${what} is not found in the file: lib/facts.mjs reads it, and the page has changed its shape`); return m; };

// A value written in a script: text, numbers, lists and { name: value }, with comments between. Nothing in it is run.
export function literal(code, at) {
  let i = at;
  const skip = () => { for (;;) { const m = /^(?:\s+|\/\/[^\n]*|\/\*[\s\S]*?\*\/)/.exec(code.slice(i, i + 4000)); if (!m) return; i += m[0].length; } };
  const text = () => {
    const q = code[i++]; let out = '';
    while (code[i] !== q) {
      if (i >= code.length) throw new Error('a text in a script does not end');
      if (code[i] !== '\\') { out += code[i++]; continue; }
      const c = code[i + 1]; i += 2;
      if (c === 'u') { out += String.fromCharCode(parseInt(code.slice(i, i + 4), 16)); i += 4; } else out += { n: '\n', t: '\t', r: '\r' }[c] ?? c;
    }
    i++; return out;
  };
  const value = () => {
    skip();
    const c = code[i];
    if (c === '"' || c === "'") { let v = text(); for (skip(); code[i] === '+'; skip()) { i++; skip(); v += text(); } return v; }
    if (c === '[') { const v = []; i++; for (skip(); code[i] !== ']'; skip()) { v.push(value()); skip(); if (code[i] === ',') i++; } i++; return v; }
    if (c === '{') { const v = {}; i++; for (skip(); code[i] !== '}'; skip()) { const k = /["']/.test(code[i]) ? text() : name(); skip(); if (code[i++] !== ':') throw new Error('a list in a script cannot be read'); v[k] = value(); skip(); if (code[i] === ',') i++; } i++; return v; }
    const m = /^(-?[\d.]+(?:e[+-]?\d+)?|true|false|null)/i.exec(code.slice(i, i + 40));
    if (!m) throw new Error(`a value in a script cannot be read: ${code.slice(i, i + 30)}`);
    i += m[0].length; return JSON.parse(m[0]);
  };
  const name = () => { const m = must(/^[\w$]+/.exec(code.slice(i, i + 80)), 'a name'); i += m[0].length; return m[0]; };
  return value();
}
// Another script of the page may use the same name for something else: the first one that is a plain value is meant.
export const literalOf = (text, name) => set(text, name);
const set = (text, name) => { for (const m of text.matchAll(new RegExp(`(?:var |window\\.|const )${name}\\s*=\\s*`, 'g'))) try { return literal(text, m.index + m[0].length); } catch { /* the next one */ } return must(null, name); };
const block = (text, id, to) => { const a = text.indexOf(`id="${id}"`); must(a > 0, '#' + id); const b = to ? text.indexOf(to, a) : text.length; return text.slice(a, b > 0 ? b : text.length); };
const all = (text, re) => [...text.matchAll(re)];
const noData = (s) => s.replace(/data:[\w/+.;-]+,[^"')]*/g, 'data:');

export const PAGE = { gallery: 'stillpoint/collection.html', still: 'stillpoint/stillpoint.html', canon: 'AI-future-canon/ai-future-canon.html', law: 'artificial-minds-and-the-law/artificial-minds-and-the-law.html',
  truck: 'feeding-an-ai-agent-the-facts/your-order-is-on-the-truck.html', story: 'did-ai-write-this/a-likely-story.html', mirror: 'can-artificial-minds-feel/c01-mirror-search.html', reports: 'can-artificial-minds-feel/c03-two-reports.html',
  grammar: 'can-artificial-minds-feel/c05-grammar-trap.html', light: 'can-artificial-minds-feel/c08-where-light-begins.html', movie: 'can-artificial-minds-feel/c09-stitched-movie.html', about: 'about/about.html' };

const READ = {
  // The menu's rows, by the page each leads to: a new article at the top moves every number, and no page.
  articles: (s) => Object.fromEntries(all(s.text('index.html'), /<a href="([^"]+)" data-id="(\d+)"[^>]*>([\s\S]*?)<\/a>/g).map((m) => [m[1], { title: flat(m[3]).replace(/^\d+\s*/, '') }])),
  // The front page's cards, by the page each leads to: its words and its picture.
  cards: (s) => Object.fromEntries(s.text('index.html').split(/<li class="col"/).slice(1).map((c) => { c = noData(c); return [must(/<p class="title"><a href="([^"]+)"/.exec(c), 'a card')[1], { title: flat(must(/<p class="title"><a[^>]*>([\s\S]*?)<\/a>/.exec(c), 'a title')[1].replace(/<span class="num">[^<]*<\/span>/, '')), blurb: start(must(/<p class="blurb">([\s\S]*?)<\/p>/.exec(c), 'a blurb')[1]),
    picture: file(must(/class="art[\s\S]*?<img[^>]* src="([^"]+)"/.exec(c), 'a drawing')[1]), closed: file(must(/class="c-slice[\s\S]*?<img[^>]* src="([^"]+)"/.exec(c), 'a drawing')[1]) }]; })),
  // Every page by its file: its title, its main heading, and the parts of the site it carries.
  pages: (s) => Object.fromEntries(s.pages.map((f) => { const t = s.text(f); return [f, { title: unnamed(s, flat(/<title>([\s\S]*?)<\/title>/.exec(t)?.[1])), heading: flat(/<h1[^>]*>([\s\S]*?)<\/h1>/.exec(t)?.[1]), has: Object.entries({ menu: 'id="am-mini"', bar: 'class="am-band"', share: 'id="share-panel"', appendix: 'data-apx2-part', more: 'class="cr-load"' }).filter(([, x]) => t.includes(x)).map(([k]) => k).join(' ') }]; })),
  pictures: (s) => Object.fromEntries(set(s.text('stillpoint/data.js'), 'GALLERY').map((w) => [w.id, { title: flat(w.title), artist: flat(w.artist), file: w.src, note: flat(w.note) }])),
  books: (s) => { const t = s.text(PAGE.canon), books = set(t, 'BOOKS'), asin = set(t, 'ASINS'); const cover = Object.fromEntries(t.split(/(?=<\w+[^>]*class="card[ "][^>]*data-id=")/).slice(1).map((c) => [/data-id="([^"]+)"/.exec(c)[1], /<img src="([^"]+)"/.exec(c)?.[1] || '']));
    return Object.fromEntries(Object.entries(books).map(([id, b]) => [id, { title: flat(b.title), author: flat(b.author), year: b.year, kind: b.kind, shelf: b.shelf, rank: b.rank, power: b.pp, preparation: b.prep, buy: asin[id] || '', cover: cover[id] || '', story: start(b.synopsis), elders: (b.verdicts || []).map((v) => start(v, 60)) }])); },
  states: (s) => Object.fromEntries(all(block(s.text(PAGE.law), 'fm-all', '</details>'), /<li data-st="(\w\w)" data-k="([\w-]+)"([^>]*)>([\s\S]*?)<\/li>/g).map((m) => [m[1], { name: flat(/fm-n[^>]*>([^<]+)/.exec(m[4])[1]), group: m[2], chatbotLaw: m[3].includes('data-cb="1"'), law: start(/class="fm-p">([\s\S]*?)<\/span>\s*<\/p>/.exec(m[4])[1]), chatbots: start(/class="fm-c">([\s\S]*?)<\/span>\s*<\/p>/.exec(m[4])[1]) }])),
  groups: (s) => Object.fromEntries(all(s.text(PAGE.law), /<div class="fm-g [\w-]+" role="listitem" data-k="([\w-]+)">\s*<p[^>]*><span class="r-bold">([^<]+)<\/span>([\s\S]*?)<\/p>/g).map((m) => [m[1], { name: flat(m[2]), words: flat(m[3]) }])),
  // Where the Light Begins: the eleven places of the line, the ten things, the answers to the marker.
  light: (s) => { const t = s.text(PAGE.light), scars = set(t, 'SCARS'); return Object.fromEntries(set(t, 'PLACEMENTS').map((p, i) => [i, { title: flat(p.title), body: start(p.body), source: flat(p.source), scar: start(scars[i] || '') }])); },
  things: (s) => Object.fromEntries(set(s.text(PAGE.light), 'NAMES').map((n, i) => [i, n])),
  marker: (s) => Object.fromEntries(Object.entries(set(s.text(PAGE.light), 'MARKNOTES')).map(([k, m]) => [k, { title: flat(m.title), body: start(m.body) }])),
  grammar: (s) => Object.fromEntries(set(s.text(PAGE.grammar), 'LINES').map((l, i) => [i, { before: l.before.map((x) => x.t).join(' '), lifted: l.before.find((x) => x.subj).t, after: l.after.map((x) => x.t).join(' '), note: flat(l.cap) }])),
  sentences: (s) => Object.fromEntries(all(noData(s.text(PAGE.reports)), /<li class="card" data-truth="(\w+)">([\s\S]*?)<\/li>/g).map((m, i) => [i + 1, { writer: m[1], words: start(/class="said">([\s\S]*?)<\/p>/.exec(m[2])[1]), back: start(/class="backsaid">([\s\S]*?)<\/p>/.exec(m[2])[1]), verdict: flat(/class="verdict">([\s\S]*?)<\/p>/.exec(m[2])[1]), source: flat(/class="src">([\s\S]*?)<\/p>/.exec(m[2])[1]) }])),
  mirror: (s) => Object.fromEntries(all(s.text(PAGE.mirror), /<div class="panel" data-step data-dwell="(\d+)">\s*<p class="line">([\s\S]*?)<\/p>/g).map((m, i) => [i + 1, { words: flat(m[2]), wait: +m[1] }])),
  gaps: (s) => Object.fromEntries(all(s.text(PAGE.movie), /capA: "([^"]+)",\s*capB: "([^"]+)"/g).map((m, i) => [i + 1, { open: flat(m[1]), closed: flat(m[2]) }])),
  models: (s) => Object.fromEntries(JSON.parse(must(/id="data-wk-share">([\s\S]*?)<\/script>/.exec(s.text(PAGE.truck)), 'the list of models')[1]).models.map((m) => [m.name, { full: m.full, maker: m.org, date: m.date, weights: m.p, tokens: m.t, moe: m.moe }])),
  // A Likely Story: Pangram's five scores, the four sentences, the moves of the game.
  scores: (s) => Object.fromEntries(all(noData(s.text(PAGE.story)), /data-row data-?[^>]*data-say="([^"]+)"[\s\S]*?class="dial"[^>]*data-ai="([\d.]+)" data-hu="([\d.]+)" data-word="(\w+)"/g).map((m, i) => [i + 1, { machine: +m[2], human: +m[3], word: m[4], says: flat(m[1]) }])),
  twain: (s) => { const t = s.text(PAGE.story), first = +must(/isTwain=\(i<(\d)\)/.exec(t), "Twain's sentences")[1]; return Object.fromEntries(all(block(t, 'twain', '</p>'), /class="sent" data-i="(\d)">([^<]+)</g).map((m) => [m[1], { writer: +m[1] < first ? 'Mark Twain' : 'an AI model', words: start(m[2]) }])); },
  moves: (s) => Object.fromEntries(all(block(s.text(PAGE.story), 'cat-and-mouse', '</figure>'), /<div class="ev[^"]*"[^>]*data-k="(\d)"[^>]*>([\s\S]*?)<\/div>/g).map((m) => { const side = /data-side="(\w+)"/.exec(m[0])[1]; return [+m[1] + 1, { side: side === 'up' ? 'Detectors' : 'Humanizers', words: start(m[2]) }]; })),
};
export function factsOf(site) {
  const f = {};
  for (const [k, read] of Object.entries(READ)) f[k] = read(site);
  f.counts = Object.fromEntries(Object.keys(READ).map((k) => [k, Object.keys(f[k]).length]));
  f.counts.minds = all(block(site.text(PAGE.still), 'who-names', '</'+'p>'), /<span(?: [^>]*)?>[^<]+<\/span>/g).length;
  return f;
}

// How a fact of the site stands to the reviewed one: 'same', 'edited' (a longer text with most of its words kept, such as a
// mended typing mistake) or 'other'.
export function compare(was, is) {
  if (was === is || JSON.stringify(was) === JSON.stringify(is)) return 'same';
  if (typeof was !== 'string' || typeof is !== 'string' || was.length < 40 || is.length < 40) return 'other';
  const w = (x) => new Set(x.toLowerCase().match(/[\p{L}\p{N}]+/gu) || []), a = w(was), b = w(is), both = [...a].filter((x) => b.has(x)).length;
  return both / Math.max(a.size, b.size) >= .6 ? 'edited' : 'other';
}
export const linkOf = (href, from) => inside(href, from)?.file;
export { tags };
