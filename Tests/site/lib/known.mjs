// The faults of the site that the owner knows of: known-faults.json, one row for one cause. They are printed and do not fail.
//   id, says, date   the test, what a reader sees, since when
//   page             a page, or * for a cause that shows on many
//   key or like      the fault's own key letter for letter, or a pattern of keys
//   by, within       its size: a pale word that got paler and a picture squeezed further are other faults, and they fail
//   times            how many faults of one visit the row answers for (1 when it is not there): one more is new
// A row is for a broken rule alone. What an act shows, and where a link comes out, is never written down as right.
import fs from 'node:fs';
const WITHIN = { FAINT: .06, STRETCHED: 1, TINY: .2, BROKEN: .5 }, NEVER = ['site-outcomes', 'site-landings', 'site-cross', 'site-link-words'];
export const rows = JSON.parse(fs.readFileSync(new URL('../known-faults.json', import.meta.url), 'utf8'));
export const wrongRow = rows.find((k) => !/^\d{4}-\d\d-\d\d$/.test(k.date || '') || !k.says || !k.id || !k.page || !k.key === !k.like || NEVER.includes(k.id));
const matches = (k, f) => k.id === f.id && (k.page === '*' || k.page === f.page) && (k.key ? k.key === f.key : new RegExp(k.like).test(f.key))
  && (f.by === undefined || k.by === undefined ? f.by === k.by || k.like : Math.abs(f.by - k.by) <= (k.within ?? WITHIN[f.key.split(' ').find((x) => /^[A-Z-]{3,}$/.test(x))] ?? 2.5) + 1e-9);
// Marks the known ones among the faults of a run, and gives back the numbers of the rows that were met.
export function mark(faults) {
  const spent = new Map(), met = new Set();
  for (const f of faults) for (const [i, k] of rows.entries()) {
    const visit = [i, f.page, f.engine, f.width].join('|'); if (!matches(k, f) || (spent.get(visit) || 0) >= (k.times || 1)) continue;
    spent.set(visit, (spent.get(visit) || 0) + 1); met.add(i); f.known = `since ${k.date}: ${k.says}`; break;
  }
  return [...met];
}
