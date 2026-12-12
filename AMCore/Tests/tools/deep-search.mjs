// Makes the fixtures of DeepSearchTests: query families the older parity fixtures miss, each answered by the
// website's own site-map/search.js, in up to three passes (t: typing, p: paused, e: entered), as a hash of the whole
// answer (status kind, both lines, count, every page with its number, context and marks, every line with its text,
// link, chapter and marks). Deterministic (seeded), so the files are the same on every run.
// Usage: node deep-search.mjs <search.js> <Fixtures folder>
// Writes deep-search-expected.json (the query families) and deep-search-text.json (folding, spaces, links, cuts,
// rows).
import fs from 'node:fs';
import { createRequire } from 'node:module';
const require = createRequire(import.meta.url);
const [,, jsPath, fx] = process.argv;
const S = require(jsPath);
const W = S.WORDS;
const load = f => JSON.parse(fs.readFileSync(fx + '/' + f, 'utf8'));
const NOW = load('search-index.json'), NEXT = load('search-index-next.json');
const engines = { now: S.Engine(load('search-index.json')), next: S.Engine(load('search-index-next.json')) };

// ---- the answer, as one string (must match DeepSearchSupport.canonical in Swift)
function state(E, q, pass) {
  const final = pass !== 't', complete = pass === 'e';
  E.needs(q, final, complete).forEach(f => f());
  const pl = E.plan(q, final, complete);
  const f = E.fold(q).replace(/\s+/g, '');
  if (f.length < 2) return { kind: 'tooShort', note: '', count: '', total: 0, groups: [], pl };
  if (!final && !pl.terms.length) return { kind: 'quiet', note: '', count: '', total: 0, groups: [], pl };
  const r = pl.terms.length ? E.score(pl) : { groups: [], T: 0 };
  if (!final && !r.groups.length) return { kind: 'quiet', note: '', count: '', total: 0, groups: [], pl };
  let total = 0; r.groups.forEach(g => total += g.hits.length || 1);
  let first = total && pl.fixed ? W.showing(pl.shown) : '';
  const loose = !total ? '' : pl.lost ? W.closest : r.T < 2 ? '' : !r.all ? W.closest : !r.whole ? W.chapters : '';
  if (loose && final) first = (first ? first + ' ' : '') + loose;
  const many = pl.words > 1 || pl.phrases.length > 0;
  return { kind: total ? 'results' : 'noMatch', note: total === 0 ? (many ? W.noneMany : W.none) : first,
    count: total === 0 ? '' : total === 1 ? W.one : W.many(total), total, groups: r.groups, pl };
}
// UTF-16 places to Unicode scalar places, as SearchEngine.scalarSpans
function scalar(text, sp) {
  const map = []; let k = 0;
  for (let i = 0; i < text.length; i++) {
    const c = text.charCodeAt(i);
    map.push(k);
    if (c >= 0xd800 && c <= 0xdbff && i + 1 < text.length) { const d = text.charCodeAt(i + 1); if (d >= 0xdc00 && d <= 0xdfff) { map.push(k); i++; } }
    k++;
  }
  map.push(k);
  return sp.map(s => map[Math.min(s[0], map.length - 1)] + '-' + map[Math.min(s[1], map.length - 1)]).join(',');
}
const A = '\u0001', G = '\u0002', H = '\u0003';
function canonical(E, st) {
  let out = st.kind + A + st.note + A + st.count + A + st.total;
  for (const g of st.groups) {
    const p = g.p;
    out += G + p.id + A + g.hits.length + A + (g.named ? 1 : 0) + A + (p.num || '') + A + p.context + A +
      scalar(p.title, E.spans(p.ftitle, st.pl)) + A + scalar(p.context, E.spans(E.fold(p.context), st.pl));
    for (const x of g.hits) {
      const l = x.l;
      out += H + l.t + A + (l.frag || '') + A + (l.head ? 1 : 0) + A + (l.card ? 1 : 0) + A + (l.ch ? l.ch.t : '') + A +
        (l.ch ? l.ch.link : '') + A + scalar(l.t, E.spans(l.f, st.pl));
    }
  }
  return out;
}
function hash(s) {   // FNV-1a, 32 bits, over UTF-16 code units
  let h = 0x811c9dc5;
  for (let i = 0; i < s.length; i++) { h ^= s.charCodeAt(i); h = Math.imul(h, 0x01000193) >>> 0; }
  return h.toString(16).padStart(8, '0');
}

// ---- seeded choices
let seed = 20261213;
const rnd = () => ((seed = (seed * 1103515245 + 12345) >>> 0) / 4294967296);
const pick = a => a[Math.floor(rnd() * a.length)];
const E0 = engines.now;
const VOCAB = Object.keys(E0.vocab).sort();
const AZ = VOCAB.filter(w => /^[a-z]+$/.test(w));
const byFreq = AZ.slice().sort((a, b) => E0.vocab[b].n - E0.vocab[a].n || (a < b ? -1 : 1));
const sentences = [];
NOW.pieces.forEach(p => p.s.forEach(s => sentences.push(s[0])));
const sentence = () => pick(sentences);
const swords = s => s.split(/\s+/).filter(Boolean);
const typo = w => {
  if (w.length < 4) return w;
  const i = 1 + Math.floor(rnd() * (w.length - 2));
  switch (Math.floor(rnd() * 4)) {
    case 0: return w.slice(0, i) + w.slice(i + 1);
    case 1: return w.slice(0, i) + w[i + 1] + w[i] + w.slice(i + 2);
    case 2: return w.slice(0, i) + pick('aeiourstln') + w.slice(i);
    default: return w.slice(0, i) + pick('aeiourstln') + w.slice(i + 1);
  }
};

const families = [];
function family(name, index, passes, qs) {
  const E = engines[index], seen = new Set(), cases = [];
  for (const q of qs) {
    if (typeof q !== 'string' || !q.isWellFormed() || seen.has(q)) continue;
    seen.add(q);
    cases.push([q, ...passes.split('').map(p => hash(canonical(E, state(E, q, p))))]);
  }
  families.push({ name, index, passes, cases });
}

// 1. every word of the index's vocabulary on its own, entered and typed
family('vocabulary', 'now', 'et', VOCAB);
// 2. every prefix of the 250 commonest words of three letters or more, in all three passes
{
  const qs = [];
  byFreq.filter(w => w.length >= 3).slice(0, 250).forEach(w => { for (let k = 1; k <= w.length; k++) qs.push(w.slice(0, k)); });
  family('prefixes', 'now', 'tpe', qs);
}
// 3. accents, diacritics, case and look-alike letters
{
  const acc = { a: 'áàâäåãā', e: 'éèêëē', i: 'íìîïī', o: 'óòôöõøō', u: 'úùûüū', y: 'ýÿ', n: 'ñ', c: 'çč', s: 'šś', z: 'žź' };
  const qs = [];
  for (let i = 0; i < 160; i++) {
    const w = pick(AZ.filter(x => x.length >= 4));
    const at = [...w].map((c, j) => acc[c] ? j : -1).filter(j => j >= 0);
    if (!at.length) continue;
    const j = pick(at), c = w[j], a = pick([...acc[c]]);
    qs.push(w.slice(0, j) + a + w.slice(j + 1));                                  // precomposed
    qs.push(w.slice(0, j) + c + '́' + w.slice(j + 1));                        // combining mark
    qs.push((w.slice(0, j) + a + w.slice(j + 1)).toUpperCase());                   // capital with accent
    qs.push(w.slice(0, j) + c + '̧́̈' + w.slice(j + 1));            // stacked marks
    qs.push(w[0].toUpperCase() + w.slice(1));
    qs.push(w.normalize('NFD') + ' ' + pick(AZ));
  }
  qs.push('naïve', 'naive', 'NAÏVE', 'café', 'café', 'Ångström', 'ångström', 'Gödel', 'godel', 'Schrödinger', 'Fröhlich',
    'Zürich', 'São Paulo', 'Erdős', 'İstanbul', 'ıstanbul', 'straße', 'STRASSE', 'œuvre', 'Œuvre', 'æther', 'ﬁnal', 'ﬂow',
    'ｍｉｎｄ', 'ＭＩＮＤ', 'mіnd' /* Cyrillic i */, 'minḋ', 'Μind', 'ΣΟΦΙΑ', 'σοφια', 'ǅemal', 'ǈ', 'Ⅻ', 'ⅻ', 'Ω', 'Ω', 'K',
    'Å', 'ﬀ', 'ﬃx', 'résumé', 'resume', 'déjà vu', 'deja vu', 'fiancée', 'coöperate', 'Brontë', 'Noël', 'piñata', 'jalapeño',
    'Dvořák', 'Łódź', 'Ærø', 'Þór', 'ðe', 'ŋ', 'ʃ', 'ǿ', 'ẞ', 'ß', 'ſ', 'ﬆ', 'ı', 'İ', 'Ⓜind', 'm̲i̲n̲d̲', 'm̶ind');
  family('accents', 'now', 'tpe', qs);
}
// 4. punctuation inside words
{
  const seps = ['-', '.', "'", '’', '_', '/', '@', '—', '–', '‐', '·', '&', '+', ',', ';', ':', '!', '?',
    '..', '--', "''", '-.', '.-', '#', '*', '=', '~', '^', '|', '\\', '%', '$', '­', '​', '‍', '⁠'];
  const qs = [];
  for (let i = 0; i < 70; i++) {
    const a = pick(AZ), b = pick(AZ), s = pick(seps);
    qs.push(a + s + b, a + s + ' ' + b, s + a, a + s, a.slice(0, 2) + s + a.slice(2), a + "'s " + b, a + '’s', a + "s'");
  }
  for (const w of ['self-aware', 'e-mail', 'email', 'e.mail', 'co-op', 'coop', "don't", 'dont', "rock'n'roll", 'gpt-4', 'GPT-4o',
    'gpt4', 'gpt 4', 'chat-gpt', 'ChatGPT', 'ai-future', 'AI-Future canon', 'karpathy.ai', 'davidhume.org', 'www.anthropic.com',
    'doi.org', 'arunachala.org/docs', 'a.i.', 'A.I.', 'u.s.', 'U.S.A.', 'Mr. Finch', "Finch's", 'Finch’s', "finches'", 'toddler.chatbot',
    'toddler-chatbot', 'toddler/chatbot', 'toddler_chatbot', 'protein—folding', 'protein–folding', 'protein‐folding', 'mind…', '…mind',
    '(mind)', '[mind]', '{mind}', '<mind>', '«mind»', '„mind“', '"mind"', '“mind”', "'mind'", '‘mind’', '`mind`', '´mind´', 'mind!',
    'mind?', '¿mind?', '¡mind!', 'mind.', '.mind', 'mind,art', 'mind;art', 'mind:art', 'mind/art', 'mind\\art', 'mind|art', 'mind&art',
    'mind&amp;art', 'mind&#39;s', 'mind<br>art', '<i>toddler</i> poem', 'a<b', 'x>y', '<', '>', '&', '&;', '&#;', '&x', 'ninety-nine',
    'Ninety-Nine', 'high-resolution', 'crane-fly', 'Carhart-Harris', 'Logico-Philosophicus', 'ego-dissolution', 'alignment-faking',
    'self-preservation', 'twenty-five', 'short-lived', 'seed-head', 'lime-washed', 'knotted-cord', 'who-ai', 'sn/sn', 'than.html'])
    qs.push(w);
  family('punctuation', 'now', 'tpe', qs);
}
// 5. numbers
{
  const qs = VOCAB.filter(w => /[0-9]/.test(w));
  qs.push('0', '00', '007', '1', '01', '1.0', '3.14', '3,14', '4.8', '4,8', '1,000', '1 000', '11,700,000', '11700000', '1e9', '1E9',
    '-1', '+1', '#1', 'No. 1', 'no1', '1st', '2nd', '3rd', '21st century', '1990s', "1990's", '2026', '2026s', 'December 2026',
    '10x', 'x10', '0.5', '.5', '5.', '½', '¾', '²', '³', '¹', '⁴', '₂', 'Ⅻ', 'Ⅳ', '①', '١٢٣', '٢٠٢٦', '१२३', '１２３', '१', '2a', '2A',
    '6b', '6 b', '2 a', 'Experiment 3', 'experiment 03', 'Experiment three', '3 experiment', 'gpt4o', '4o', 'o1', 'h100', 'H100',
    '3blue1brown', 'a1b2c3', '1a2b', '99999999999999999999', '4294967295', '4294967296', '9007199254740993', '0x1F', '1/2', '50%',
    '100 %', '$100', '£5', '€5', '5€', '1:1', '24/7', '9-5', '2019-2026', '2019–2026', '3.14.15', '1.2.3.4', 'v2', 'v2.0', 'ios26');
  family('numbers', 'now', 'tpe', qs);
}
// 6. quoted phrases from real sentences
{
  const qs = [];
  for (let i = 0; i < 150; i++) {
    const w = swords(sentence());
    if (w.length < 3) continue;
    const n = 2 + Math.floor(rnd() * Math.min(4, w.length - 1)), s = Math.floor(rnd() * (w.length - n + 1));
    const ph = w.slice(s, s + n).join(' ');
    const v = Math.floor(rnd() * 8);
    qs.push(['"' + ph + '"', '“' + ph + '”', '"' + ph, ph + '"', '«' + ph + '»', '"' + ph + '" ' + pick(AZ),
      pick(AZ) + ' "' + ph + '"', '"' + w.slice(s, s + n).reverse().join(' ') + '"'][v]);
    if (i % 5 === 0) qs.push('"' + ph + '"', '"' + ph.toUpperCase() + '"');
  }
  qs.push('"artificial minds"', '"minds artificial"', '"the"', '"of the"', '"a" "b"', '"" ""', '"   "', '"mind" "art"', '"mind""art"',
    '""mind""', '"""', '"\'"', '"toddler poem', 'toddler "poem', '"who killed" "aldous finch"', '"who killed" -"aldous"',
    '“who killed”', '„who killed“', '″who killed″', '"who  killed"', '"who\tkilled"', '"who\nkilled"',
    '"who-killed"', '"who.killed"', '"gpt 4"', '"gpt4"', '"4.8"', '"december 2026"', '"2026 december"');
  family('phrases', 'now', 'tpe', qs);
}
// 7. operators other search fields know (search.js has none: they are words or punctuation)
{
  const qs = [];
  const ops = [w => '-' + w, (w, v) => w + ' -' + v, (w, v) => w + ' OR ' + v, (w, v) => w + ' or ' + v, (w, v) => w + ' AND ' + v,
    (w, v) => w + ' and ' + v, w => 'NOT ' + w, w => 'not ' + w, w => '+' + w, (w, v) => '+' + w + ' +' + v, w => w + '*', w => w + '?',
    w => w.slice(0, 2) + '*' + w.slice(2), w => 'title:' + w, w => 'site:artificialminds ' + w, w => '(' + w + ')',
    (w, v) => w + '|' + v, (w, v) => w + ' && ' + v, (w, v) => w + ' || ' + v, w => '~' + w, w => w + '~2', w => w + '^2',
    w => '/' + w + '/', (w, v) => '"' + w + '" -"' + v + '"', (w, v) => '(' + w + ' OR ' + v + ') AND NOT ' + w, w => 'intitle:' + w,
    w => w + ':', w => '!' + w, w => '-' + w + '-', w => '--' + w];
  for (let i = 0; i < 150; i++) qs.push(pick(ops)(pick(byFreq.slice(0, 3000)), pick(byFreq.slice(0, 3000))));
  family('operators', 'now', 'tpe', qs);
}
// 8. spaces of every kind between and around words
{
  const spaces = ['\t', '\n', '\r\n', '\r', '\u000b', '\u000c', ' ', ' ', ' ', ' ', '　', ' ', ' ',
    ' ', ' ', ' ', ' ', ' ', '﻿', '​', '‌', '‍', '⁠', '᠎', '  ', ' \t ', '\u0085'];
  const qs = [];
  const base = load('queries.json').queries.map(x => x.q).filter(q => / /.test(q) && !/"/.test(q));
  for (let i = 0; i < 160; i++) {
    const q = pick(base), s = pick(spaces);
    const v = Math.floor(rnd() * 4);
    qs.push(v === 0 ? q.split(' ').join(s) : v === 1 ? s + q + s : v === 2 ? q + s : s + q);
  }
  for (const s of spaces) qs.push('toddler' + s + 'poem', s + 'toddler', 'toddler' + s, s + s, s + 'a' + s + 'b' + s);
  family('spaces', 'now', 'tpe', qs);
}
// 9. long queries
{
  const qs = [];
  for (let i = 0; i < 12; i++) { const s = sentence(); if (s.length > 80) { qs.push(s, '"' + s + '"', s.toUpperCase()); } }
  for (const n of [10, 25, 50, 100]) qs.push(Array.from({ length: n }, () => pick(AZ)).join(' '));
  for (const n of [10, 25]) qs.push(Array.from({ length: n }, () => typo(pick(AZ.filter(w => w.length >= 8)))).join(' '));
  qs.push('a'.repeat(61), 'mind'.repeat(16), 'consciousness'.repeat(5), 'x'.repeat(1000), 'abcdefghij'.repeat(30),
    Array.from({ length: 60 }, (_, i) => byFreq[i]).join(' '), Array.from({ length: 30 }, (_, i) => byFreq[i * 7]).join('-'),
    Array.from({ length: 30 }, (_, i) => byFreq[i * 11]).join('.'), ('toddler ').repeat(80).trim(), ('"toddler" ').repeat(40).trim());
  family('long', 'now', 'tpe', qs);
}
// 10. typos, run in the paused pass the website's own test never runs
{
  const qs = [];
  for (let i = 0; i < 260; i++) { const w = pick(AZ.filter(x => x.length >= 4)); qs.push(typo(w)); }
  for (let i = 0; i < 60; i++) qs.push(pick(byFreq.slice(0, 2000)) + ' ' + typo(pick(AZ.filter(x => x.length >= 5))));
  for (let i = 0; i < 40; i++) { const a = pick(AZ), b = pick(AZ); if (a.length + b.length >= 6) qs.push(a + b); }
  family('typos', 'now', 'tpe', qs);
}
// 11. scripts, emoji, right-to-left, joiners, line ends
{
  const qs = ['🧠', '🧠🧠', '🧠 mind', 'mind 🧠', 'mind🧠', '🧠mind', '👩🏽‍🔬', '🏳️‍🌈', '🇬🇧', '🇬🇧 law', '1️⃣', '©', '®', '™', '🤝', '🤝 law', '↗',
    '×', '·', '· ·', 'law · mind', 'عقل', 'العقل الاصطناعي', 'שכל', 'שכל מלאכותי', 'mind ‏עقل', '‏mind', 'mind‎', '‮mind',
    '⁦mind⁩', 'μυαλό', 'разум', 'マインド', '人工知能', '人工 知能', 'हिन्दी', 'मन', '한국어', '한국어 mind', 'ไทย', 'ქართული', 'Ελληνικά',
    'line\r\nend', 'line\rend', 'line\nend', '\r\n\r\n', 'mi\u0000nd', 'mi\u0007nd', '\u0000\u0000', 'z̵̶̷̸̡̢̧̨̛̖̗̘̙̜̝̞̟̠̣̤̥̦̩̪̫̬̭̮̯̰̱̲̳̹̺̻̼͇͈͉͍͎̀́̂̃̄̅̆̇̈̉̊̋̌̍̎̏̐̑̒̓̔̽̾̿̀́͂̓̈́͆͊͋͌̕̚ͅ͏͓͔͕͖͙͚͐͑͒͗͛ͣͤͥͦͧͨͩͪͫͬͭͮͯ͘͜͟͢͝͞͠͡',
    'é́́', '́́', '́mind', 'mind́', '️', 'mind️', '\u{1F9E0}\u{1F9E0}\u{1F9E0} toddler',
    '𝐦𝐢𝐧𝐝', '𝓂𝒾𝓃𝒹', '𝔪𝔦𝔫𝔡', 'ⓜⓘⓝⓓ', '🅼🅸🅽🅳', 'm̵i̵n̵d̵', '\u{E0041}mind', 'mind\u{E007F}', '𝄞'];
  family('scripts', 'now', 'tpe', qs);
}
// 12. random queries on the next index (the file the website publishes next), all passes
{
  const qs = [];
  for (let i = 0; i < 250; i++) {
    const n = 1 + Math.floor(rnd() * 3), parts = [];
    for (let j = 0; j < n; j++) { const w = pick(AZ), r = rnd(); parts.push(r < 0.6 ? w : r < 0.8 ? typo(w) : w.slice(0, 1 + Math.floor(rnd() * w.length))); }
    qs.push(parts.join(' '));
  }
  load('queries.json').queries.forEach(x => qs.push(x.q));
  family('next', 'next', 'tpe', qs);
}

// ---- text rules: folding, spaces, links, cut lines, rows
const fold = [];
for (let c = 0; c < 0x10000; c++) { const f = S.fold(String.fromCharCode(c)); if (f.length !== 1 || f.charCodeAt(0) !== c) fold.push([c, f.length === 1 ? f.charCodeAt(0) : -1]); }
const spaceList = [];
for (let c = 0; c < 0x10000; c++) if (/\s/.test(String.fromCharCode(c))) spaceList.push(c);
const enc = s => encodeURIComponent(s).replace(/-/g, '%2D');
const encCases = [];
{
  let all = ''; for (let c = 32; c < 127; c++) all += String.fromCharCode(c);
  const list = [all, 'café', 'naïve résumé', ' ', '—', '’', '🧠', '👩🏽‍🔬', '人工知能', 'a b-c', '%20', '́', 'ﬁ', ' ', '﻿'];
  for (let i = 0; i < 40; i++) list.push(sentence());
  list.forEach(s => encCases.push([s, enc(s)]));
}
// search.js `landing` and `directive`, run on odd inputs
const src = fs.readFileSync(jsPath, 'utf8');
const grab = name => { const i = src.indexOf('  function ' + name + '('); const j = src.indexOf('\n  }\n', i); return src.slice(i, j + 4); };
const landing = new Function(grab('landing') + '; return landing;')();
const directive = new Function(grab('directive') + '; return directive;')();
const landCases = [];
for (const words of ['One two three four five', 'One', 'Drop cap opens here.', 'a  b', 'Self-aware AI, they said: “yes”.']) {
  for (const x of ['', 'p3', [], ['p3', '', 2, 0], ['p3', 'and the', 3, 2], ['', '', 0, 0], ['id', 'pre-fix', 1, 1], ['id', '', 9, 9], ['id', '', 5, 0], ['id', '', 0, 5]])
    landCases.push([words, x, landing(x, words)]);
  for (const k of [1, 2, 3, 5, 9, -1, -2, -4, -9]) for (const pre of ['', 'the', 'well-known']) landCases.push([words, k, pre, directive(words, k, pre)]);
}
// cut lines: search.js `marked` with a stand-in for the page
const marked = new Function('el', 'var SNIP = 240;' + grab('marked') + '; return marked;')((tag, cls, text) => ({ mark: true, text }));
function cut(text, sp) {
  const parts = []; const parent = { appendChild: n => parts.push(n) };
  marked(parent, text, sp, true);
  let out = '', marks = [];
  for (const n of parts) { if (n.mark) { marks.push([out.length, out.length + n.text.length]); out += n.text; } else out += n.data; }
  return [out, marks];
}
global.document = { createTextNode: t => ({ data: t }) };
const cuts = [];
{
  const letters = 'abcdefghijklmnopqrstuvwxyz';
  for (let i = 0; i < 400; i++) {
    let text = '';
    const len = 200 + Math.floor(rnd() * 500);
    while (text.length < len) { const n = 1 + Math.floor(rnd() * 9); for (let j = 0; j < n; j++) text += letters[Math.floor(rnd() * 26)]; text += rnd() < 0.08 ? '  ' : ' '; }
    if (rnd() < 0.3) text = text.trimEnd();
    if (rnd() < 0.1) text = text.replace(/ /g, '');   // one very long word
    const sp = []; let at = Math.floor(rnd() * Math.min(text.length - 1, rnd() < 0.5 ? 120 : text.length));
    const k = 1 + Math.floor(rnd() * 4);
    for (let j = 0; j < k && at < text.length; j++) { const e = Math.min(text.length, at + 1 + Math.floor(rnd() * (rnd() < 0.1 ? 260 : 12))); sp.push([at, e]); at = e + 1 + Math.floor(rnd() * 80); }
    cuts.push([text, sp, ...cut(text, sp)]);
  }
  // the real long sentences, cut around real matches
  for (const s of sentences.filter(s => s.length > 240 && !/[\ud800-\udfff]/.test(s)).slice(0, 120)) {
    const w = swords(s), q = pick(w.slice(Math.floor(w.length / 2)));
    const sp = E0.spans(E0.fold(s), E0.plan(q.replace(/[^A-Za-z]/g, '') || 'the', true, true));
    if (sp.length) cuts.push([s, sp, ...cut(s, sp)]);
  }
}
// rows: search.js `put` for every line of the first groups, as data
function rows(E, st) {
  const out = [];
  for (const g of st.groups.slice(0, 4)) {
    let key = null; const rs = [];
    for (const hit of g.hits) {
      const l = hit.l, own = l.head && !l.ch, ch = own ? { t: l.t, link: l.frag, i: 'h' + l.at } : l.ch;
      const k = ch ? (own ? 'h' + l.at : 'h' + ch.i) : 'top', fresh = k !== key;
      key = k;
      const same = !own && ch && E.fold(l.t).trim() === E.fold(ch.t).trim();
      if ((own || same) && !fresh) continue;
      if (own || same) { rs.push([ch.t, own ? 1 : 0, null, own ? scalar(l.t, E.spans(l.f, st.pl)) : '']); continue; }
      const [t, m] = cut(l.t, E.spans(l.f, st.pl));
      rs.push([fresh && ch ? ch.t : null, 0, t, scalar(t, m)]);
    }
    out.push(rs.map(r => (r[0] === null ? '\u0000' : r[0]) + A + r[1] + A + (r[2] === null ? '\u0000' : r[2]) + A + r[3]).join(H));
  }
  return out.join(G);
}
const rowCases = [];
{
  const qs = load('queries.json').queries.map(x => x.q);
  for (let i = 0; i < 120; i++) qs.push(pick(byFreq.slice(0, 1500)));
  for (const q of qs) {
    const st = state(E0, q, 'e');
    // lines over 240 characters are cut (DeepSearchTests checks the cut on its own); lines with characters past U+FFFF
    // are cut by UTF-16 units on the website and by scalars in the app, on purpose
    if (st.groups.some(g => g.hits.some(h => h.l.t.length > 240 || /[\ud800-\udfff]/.test(h.l.t)))) continue;
    rowCases.push([q, hash(rows(E0, st))]);
  }
}

const about = 'Made by Tests/tools/deep-search.mjs from the website\'s site-map/search.js (' + fs.statSync(jsPath).size + ' bytes). Hashes: FNV-1a 32 of DeepSearchSupport.canonical.';
fs.writeFileSync(fx + '/deep-search-expected.json', JSON.stringify({ about, families }));
fs.writeFileSync(fx + '/deep-search-text.json', JSON.stringify({ about, fold, spaces: spaceList, enc: encCases, landing: landCases, cuts, rows: rowCases }));
for (const f of families) console.log(f.name, f.index, f.passes, f.cases.length);
console.log('fold', fold.length, 'spaces', spaceList.length, 'enc', encCases.length, 'landing', landCases.length, 'cuts', cuts.length, 'rows', rowCases.length);
