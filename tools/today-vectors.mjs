// Makes today-vectors.json: today's picture for a run of dates, by the mock's rule (app/app.js,
// mulberry32 shuffle, seed 20260101, days from 1 January 2026) over app.json's pictures in their
// published order, and by the proposed rotation rule (outside/today.js) with the same order as ids.
// Usage: node tools/today-vectors.mjs <app.json> <out.json>
import fs from 'node:fs';
const [,, appPath, outPath] = process.argv;
const pics = JSON.parse(fs.readFileSync(appPath, 'utf8')).pictures;
function mulberry32(a) {
  return function () {
    a |= 0; a = a + 0x6D2B79F5 | 0;
    var t = Math.imul(a ^ a >>> 15, 1 | a);
    t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t;
    return ((t ^ t >>> 14) >>> 0) / 4294967296;
  };
}
const order = pics.map((_, i) => i);
const rnd = mulberry32(20260101);
for (let i = order.length - 1; i > 0; i--) { const j = Math.floor(rnd() * (i + 1)); const t = order[i]; order[i] = order[j]; order[j] = t; }
const ids = order.map(i => pics[i].id);
function days(ymd) { const p = ymd.split('-').map(Number); return (Date.UTC(p[0], p[1] - 1, p[2]) - Date.UTC(2026, 0, 1)) / 864e5; }
const dates = ['2025-12-31', '2026-01-01', '2026-01-02', '2026-03-29', '2026-12-08', '2026-12-09', '2027-04-07', '2028-02-29', '2031-06-15'];
const out = { seed: 20260101, start: '2026-01-01', count: pics.length, shuffledIds: ids,
  cases: dates.map(d => { const n = days(d), k = ((n % ids.length) + ids.length) % ids.length; return { date: d, id: ids[k], title: pics[order[k]].title }; }) };
fs.writeFileSync(outPath, JSON.stringify(out, null, 1));
console.log(out.cases.map(c => c.date + ' ' + c.title).join('\n'));
