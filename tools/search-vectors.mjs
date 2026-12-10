// Makes Contract/search-vectors.json: the website's own search.js run on a search index for a list
// of queries, so the Swift engine can be checked against it. The rule functions are taken from
// search.js as text, unchanged, so the vectors follow whatever the website ships.
// Usage: node tools/search-vectors.mjs <search.js> <search-index.json> <out.json>
import fs from 'node:fs';
const [,, jsPath, indexPath, outPath] = process.argv;
const src = fs.readFileSync(jsPath, 'utf8');
function between(a, b) {
  const i = src.indexOf(a), j = src.indexOf(b, i + 1);
  if (i < 0 || j < 0) throw new Error('marker not found: ' + a);
  return src.slice(i, j);
}
const rules = between('/* ---------------------------------------------------------------- folding', '/* ---------------------------------------------------------------- drawing');
const dir = between('  function directive(', '  /* ---------------------------------------------------------------- the index');
const load = between('  var PAGES = [];', '  /* ---------------------------------------------------------------- the field');
const run = between('    var res = lastRes = parse(q), groups = [], total = 0;', '    results.textContent = \'\';');
const siteRoot = 'https://artificial-minds.org/';
const factory = new Function('siteRoot', `
  ${rules}
  ${dir}
  ${load}
  var lastRes;
  function search(q) {
    var f = fold(q).trim();
    if (f.replace(/\\s+/g, '').length < 2) return { total: 0, groups: [] };
    ${run}
    return { total: total, groups: groups.map(function (g) {
      return { id: g.p.id, named: g.named, hits: g.hits.map(function (h) { return { t: h.l.t, head: h.l.head, sp: h.sp }; }) };
    }) };
  }
  return { fold: fold, load: load, search: search };
`);
const api = factory(new URL(siteRoot));
api.load(JSON.parse(fs.readFileSync(indexPath, 'utf8')));
const queries = ['thermostat', 'Harry Potter', 'Sutskever', "Verity's rule", "baby's brain", 'watermarks',
  'Experiment 3', 'What Lay Here', 'zzqxv', 'a', 'Jurgen', 'fine tuning', 'MONDAY lesson', 'Exhalation',
  'clockmaker', 'Prairie Mills', 'toddlers', 'abilities', 'fold', 'light', 'egret', 'grammar trap',
  '11,700,000', '"attention"', 'rank', 'boxes', 'İstanbul', 'naïve', 'LoRA', 'the'];
const out = { generatedBy: 'tools/search-vectors.mjs', searchJsBytes: src.length, cases: queries.map(q => {
  const r = api.search(q);
  return { q, total: r.total, groups: r.groups.map(g => ({ id: g.id, named: g.named, count: g.hits.length,
    first: g.hits.slice(0, 3).map(h => ({ t: h.t, sp: h.sp })) })) };
}), folds: ['Ünïcödé “quotes” — dash', 'İı ß ﬁ Æ', 'Jürgen’s naïve café'].map(s => ({ s, f: api.fold(s) })) };
fs.writeFileSync(outPath, JSON.stringify(out, null, 1));
console.log(out.cases.map(c => c.q + ': ' + c.total + ' in ' + c.groups.length).join('\n'));
