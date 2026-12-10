// Makes Fixtures/search-expected.json: the website's own search.js, run on its search-index.json for every query
// of queries.json, in the same way as the website's test (notes/f-search/tests/queries-node.js, function state).
// Usage: node search-expected.mjs <search.js> <search-index.json> <queries.json> <out.json>
import fs from 'node:fs';
import { createRequire } from 'node:module';
const require = createRequire(import.meta.url);
const [,, jsPath, indexPath, queriesPath, outPath] = process.argv;
const { Engine, WORDS } = require(jsPath);
const E = Engine(JSON.parse(fs.readFileSync(indexPath, 'utf8')));
const Q = JSON.parse(fs.readFileSync(queriesPath, 'utf8')).queries;
function state(q, final) {
  E.needs(q, final, final).forEach(f => f());
  const pl = E.plan(q, final, final);
  const f = E.fold(q).replace(/\s+/g, '');
  if (f.length < 2) return { kind: 'tooShort', note: '', count: '', total: 0, groups: [] };
  if (!final && !pl.terms.length) return { kind: 'quiet', note: '', count: '', total: 0, groups: [] };
  const r = pl.terms.length ? E.score(pl) : { groups: [], T: 0 };
  if (!final && !r.groups.length) return { kind: 'quiet', note: '', count: '', total: 0, groups: [] };
  let total = 0; r.groups.forEach(g => total += g.hits.length || 1);
  let first = total && pl.fixed ? WORDS.showing(pl.shown) : '';
  const loose = !total ? '' : pl.lost ? WORDS.closest : r.T < 2 ? '' : !r.all ? WORDS.closest : !r.whole ? WORDS.chapters : '';
  if (loose && final) first = (first ? first + ' ' : '') + loose;
  const many = pl.words > 1 || pl.phrases.length > 0;
  return { kind: total ? 'results' : 'noMatch', note: total === 0 ? (many ? WORDS.noneMany : WORDS.none) : first,
    count: total === 0 ? '' : total === 1 ? WORDS.one : WORDS.many(total), total,
    groups: r.groups.map(g => ({ id: g.p.id, n: g.hits.length, named: !!g.named,
      first: g.hits.slice(0, 3).map(x => ({ t: x.l.t, frag: x.l.frag || '', sp: E.spans(x.l.f, pl) })) })) };
}
const out = { generatedBy: 'AMCore/Tests/tools/search-expected.mjs', searchJsBytes: fs.statSync(jsPath).size,
  cases: Q.map(t => ({ q: t.q, typing: !!t.typing, ...state(t.q, !t.typing) })) };
fs.writeFileSync(outPath, JSON.stringify(out));
console.log(out.cases.length + ' cases');
