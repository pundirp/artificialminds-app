// The recording of a page: what each act showed when the owner last looked at the site. Reading, comparing, writing.
// A file in Tests/site/outcomes/ holds one page. Each act has the lines it showed; where a browser or a width shows something
// else, those lines stand beside it under the name of the browser and the width. `in` says where an act takes place.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

// The bar, the menu, the share card: the same on every page, written into each by a script.
export const SHARED = /^((after .*?: )?(#am-mini|#share-panel) |(after .*?: )?(button|link) "(Menu|Close menu|Share this (page|article)|Artificial Minds, home|Search the site)")/;

const HERE = path.dirname(fileURLToPath(import.meta.url));
export const FOLDER = process.env.SITE_OUTCOMES || path.join(HERE, '../outcomes');
export const WALKS = ['chromium 1280', 'webkit 1280', 'firefox 1280', 'chromium 375', 'webkit 375', 'firefox 375'];
export const fileOf = (page) => path.join(FOLDER, page.replace(/\.html$/, '').replaceAll('/', '--') + '.json');
// In the file an act that showed what an earlier one showed says so: "the same as: ...", and `but` holds the lines that differ,
// each with its number in the list: "7 - gone from there", "7 + there now".
const known = new Map();
const patch = (a, b) => {
  const W = b.length + 1, t = new Uint16Array((a.length + 1) * W), out = [];
  for (let i = a.length - 1; i >= 0; i--) for (let j = b.length - 1; j >= 0; j--) t[i * W + j] = a[i] === b[j] ? t[(i + 1) * W + j + 1] + 1 : Math.max(t[(i + 1) * W + j], t[i * W + j + 1]);
  for (let i = 0, j = 0; i < a.length || j < b.length;) if (i < a.length && j < b.length && a[i] === b[j]) { i++; j++; } else if (j >= b.length || i < a.length && t[(i + 1) * W + j] >= t[i * W + j + 1]) out.push(`${i++} - `); else out.push(`${i} + ${b[j++]}`);
  return out;
};
const mend = (a, but) => { const out = [], cut = new Set(), more = {}; for (const x of but) { const m = /^(\d+) ([-+]) ?([\s\S]*)$/.exec(x); if (m[2] === '-') cut.add(+m[1]); else (more[m[1]] ||= []).push(m[3]); } for (let i = 0; i <= a.length; i++) { out.push(...(more[i] || [])); if (i < a.length && !cut.has(i)) out.push(a[i]); } return out; };
export function load(page) {
  const f = fileOf(page); if (known.has(f)) return known.get(f); if (!fs.existsSync(f)) return null;
  const rec = JSON.parse(fs.readFileSync(f, 'utf8')), first = (w) => { const a = rec.acts[w]; return Array.isArray(a) ? a : a.lines; };
  const full = (v, own) => Array.isArray(v) ? v : mend(v['the same as'] === undefined ? own : first(v['the same as']), v.but || []);
  for (const [what, a] of Object.entries(rec.acts)) if ('the same as' in a) rec.acts[what] = full(a); else if (!Array.isArray(a)) { a.lines = full(a.lines); for (const k of Object.keys(a)) if (k !== 'in' && k !== 'lines') a[k] = full(a[k], a.lines); }
  known.set(f, rec); return rec;
}
function folded(rec) {
  const acts = {}, firsts = [], by = new Map();
  const least = (l, own) => {                                    // the shortest way to say it
    if (own) { const p = patch(own, l); return p.join('').length < l.join('').length * .6 ? { but: p } : l; }
    if (l.length < 4) return l;
    let best = l, size = l.join('').length * .6; const near = new Set([0, 1, 2, l.length >> 1, l.length - 2].flatMap((i) => (by.get(l[i]) || []).slice(-3)));
    for (const k of near) { const [what, a] = firsts[k]; if (Math.abs(a.length - l.length) > l.length * .5) continue; const p = patch(a, l), n = p.join('').length; if (n < size) { size = n; best = p.length ? { 'the same as': what, but: p } : { 'the same as': what }; } }
    return best;
  };
  for (const [what, a] of Object.entries(rec.acts)) {
    const lines = Array.isArray(a) ? a : a.lines, said = least(lines);
    acts[what] = Array.isArray(a) ? said : { ...a, lines: said, ...Object.fromEntries(Object.entries(a).filter(([k]) => k !== 'in' && k !== 'lines').map(([k, v]) => [k, least(v, lines)])) };
    if (said === lines && lines.length > 3) { firsts.push([what, lines]); for (const l of new Set(lines)) { if (!by.has(l)) by.set(l, []); by.get(l).push(firsts.length - 1); } }
  }
  return { ...rec, acts };
}

// Two lines say the same: letter for letter, and in the places of drawn things a hair apart is the same place.
const NUMBER = /-?\d+(?:\.\d+)?/g, LOOSE = /^(?:after ([\d.]+) seconds: )?(?:gone: )?\S+(?: \S+)? (?:set |drawing: )/;
export function same(a, b) {
  if (a === b) return true;
  const t = /^after ([\d.]+) seconds: /, x = t.exec(a), y = t.exec(b);
  if (x && y) { if (Math.abs(x[1] - y[1]) > Math.max(.45, x[1] * .04)) return false; a = a.slice(x[0].length); b = b.slice(y[0].length); if (a === b) return true; } else if (x || y) return false;
  if (!LOOSE.test(a) || a.replace(NUMBER, '0') !== b.replace(NUMBER, '0')) return false;
  // Letters differ by a hair from machine to machine, and boxes and drawings grow with them: a tenth for a size in points, a fortieth
  // for the rest.
  const p = [...a.matchAll(/(-?\d+(?:\.\d+)?)(px)?/g)], q = b.match(NUMBER);
  return p.every(([, n, px], i) => Math.abs(n - q[i]) <= Math.max(1.2, Math.abs(n) * (px ? .1 : .025)));
}
export const alike = (a, b) => a.length === b.length && a.every((l, i) => same(l, b[i]));
// What the first list has and the second has not.
const without = (a, b) => { const left = b.slice(); return a.filter((l) => { const i = left.findIndex((x) => same(l, x)); if (i < 0) return true; left.splice(i, 1); return false; }); };

const place = (e, w) => `${e} ${w}`;
const where = (act) => Array.isArray(act) || !act.in ? WALKS : act.in.split(', ').flatMap((x) => /^\d+$/.test(x) ? WALKS.filter((w) => w.endsWith(' ' + x)) : [x]);
export const linesOf = (act, walk) => Array.isArray(act) ? act : act[walk] || act.lines;

// ---- the page as walked now against its recording. `title` gives a page's name for its address.
export function compare(rec, walk, engine, width, title = (x) => x, only = () => true) {
  const here = place(engine, width), out = [], was = new Map(Object.entries(rec.acts).filter(([what, a]) => where(a).includes(here) && only(what))), now = new Map(walk.acts.filter((a) => only(a.what)).map((a) => [a.what, a.lines]));
  const clean = (w) => w.replace(/^#(\S+) /, (_, id) => `(${id}) `), say = (l) => l.replace(/^(opens|sends the reader to) (\S+)/, (_, v, u) => { const t = title(u.split('#')[0]); return `opens ${t ? `"${t}"` : u}${t && u.includes('#') ? `, at #${u.split('#')[1]}` : ''}`; });
  const list = (l, n = 3) => l.length ? l.slice(0, n).map((x) => say(x).slice(0, 220)).join('; ') + (l.length > n ? `; and ${l.length - n} more` : '') : 'nothing';
  const gone = [...was.keys()].filter((w) => !now.has(w)), fresh = [...now.keys()].filter((w) => !was.has(w));
  // A thing with other words in the same place: told as one change, and what follows from it is not told again.
  const root = (w) => w.replace(/^after (?:the start|.*?"): (?=#|\w+ ")/, '').replace(/(, (pressed|key|dragged|pointed|its track|"|then).*| \(\d+\))$/, ''), kind = (w) => /^(#\S+ )?(link|button|thing|slider|field|list|tick) /.exec(w)?.[0];
  const G = [...new Set(gone.map(root))].filter((r) => kind(r)), F = [...new Set(fresh.map(root))].filter((r) => kind(r) && ![...was.keys()].some((w) => root(w) === r)), told = new Set();
  for (const f of F) {
    const i = G.findIndex((g) => kind(g) === kind(f) && ![...now.keys()].some((w) => root(w) === g));
    if (i >= 0) { const g = G.splice(i, 1)[0]; const [a, b] = [was.get(g), now.get(f)]; told.add(g).add(f); out.push({ what: g, says: `where ${clean(g)} stood, ${clean(f)} stands now${a && b && !alike(linesOf(a, here), b) ? `; pressed, it now shows: ${list(without(b, linesOf(a, here)))} (was: ${list(without(linesOf(a, here), b))})` : ''}` }); }
    else { told.add(f); out.push({ what: f, says: `new control, no recording: ${clean(f)}. Run the accept step when it is meant. It shows: ${list(now.get(f) || [], 2)}` }); }
  }
  for (const g of G) if (![...now.keys()].some((w) => root(w) === g)) { told.add(g); out.push({ what: g, says: `${clean(g)} is gone: a reader could press it before, and it showed: ${list(linesOf(was.get(g) || [], here) || [], 2)}` }); }
  for (const [what, lines] of now) {
    const a = was.get(what); if (!a) { if (!told.has(root(what))) out.push({ what, says: `${clean(what)}: no recording of this. It shows: ${list(lines, 2)}`, late: true }); continue; }
    const old = linesOf(a, here); if (alike(old, lines)) continue;
    const came = without(lines, old), went = without(old, lines);
    out.push({ what, says: `${clean(what)}: ${came.length || went.length ? `now ${list(came)} (was: ${list(went)})` : 'the same words in another order'}`, late: what !== 'the page opens' && told.size > 0 && /^after |\(\d+\)$/.test(what) });
  }
  for (const w of gone) if (!told.has(root(w))) out.push({ what: w, says: `${clean(w)}: this can no longer be done. It showed: ${list(linesOf(was.get(w), here), 2)}`, late: true });
  // Drawings: 64 grey steps, a hair of difference allowed.
  const c = rec.canvases?.[here] || [];
  walk.canvases.forEach(([p, g], i) => { const o = c[i]; if (!o) out.push({ what: 'canvas ' + p, says: `new drawing, no recording: ${p}` }); else if (far(o[1], g)) out.push({ what: 'canvas ' + p, says: `the drawing in ${p} looks different when the page opens (${far(o[1], g)})` }); });
  if (c.length > walk.canvases.length) out.push({ what: 'canvas', says: `${c.length - walk.canvases.length} drawing(s) that were there when the page opened are gone` });
  return [...out.filter((x) => !x.late), ...out.filter((x) => x.late)];
}
export function far(a, b) {
  if (a === b) return ''; if (a.length !== 64 || b.length !== 64) return 'it could be read before, or can be now';
  let sum = 0, most = 0; for (let i = 0; i < 64; i++) { const d = Math.abs(parseInt(a[i], 16) - parseInt(b[i], 16)); sum += d; most = Math.max(most, d); }
  return sum / 64 > .8 || most > 5 ? `${Math.round(sum / 64 / 15 * 100)} percent on average, ${Math.round(most / 15 * 100)} at most` : '';
}

// ---- writing. Walks that were not made this time keep what they had.
export function merge(old, page, walks) {
  const by = {}, order = [];
  const all = Object.fromEntries(WALKS.map((w) => [w, null]));
  if (old) for (const w of WALKS) { const l = Object.entries(old.acts).filter(([, a]) => where(a).includes(w)).map(([what, a]) => [what, linesOf(a, w)]); if (l.length) all[w] = l; }
  // A walk of a part (the bar and the menu, the opening) takes the place of that part alone.
  for (const w of walks) {
    const k = place(w.engine, w.width), now = w.acts.map((a) => [a.what, a.lines]), was = all[k];
    if (!was || !w.part || w.part === 'whole') { all[k] = now; continue; }
    const covered = (what) => what === 'the page opens' || w.part === 'shared' && SHARED.test(what), fresh = new Map(now.filter(([what]) => covered(what))), out = [];
    for (const [what, lines] of was) if (!covered(what)) out.push([what, lines]); else if (fresh.has(what)) { out.push([what, fresh.get(what)]); fresh.delete(what); }
    all[k] = [...out, ...fresh];
  }
  for (const w of WALKS) { let last = -1; for (const [what, lines] of all[w] || []) { if (!by[what]) { by[what] = {}; order.splice(++last, 0, what); } else last = Math.max(last, order.indexOf(what)); by[what][w] = lines; } }
  const made = WALKS.filter((w) => all[w]), acts = {};
  for (const what of order) {
    const v = by[what], at = Object.keys(v), lines = v[at[0]], act = {};
    if (at.length !== made.length) { const wide = ['1280', '375'].filter((x) => { const l = made.filter((w) => w.endsWith(' ' + x)); return l.length && l.every((w) => at.includes(w)); }); act.in = [...wide, ...at.filter((w) => !wide.some((x) => w.endsWith(' ' + x)))].join(', '); }
    act.lines = lines; for (const w of at) if (!alike(lines, v[w])) act[w] = v[w];
    acts[what] = Object.keys(act).length === 1 ? lines : act;
  }
  const canvases = { ...(old?.canvases || {}) }, reach = { ...(old?.reach || {}) };
  for (const w of walks) { const k = place(w.engine, w.width); canvases[k] = w.canvases; if (!w.canvases.length) delete canvases[k]; if (w.part && w.part !== 'whole' && reach[k]) continue; const why = {}; for (const n of w.not) why[n.why] = (why[n.why] || 0) + 1; reach[k] = { found: w.found, acted: w.acted, left: why, notes: w.notes }; }
  return { page, reach, canvases, acts };
}
export function save(rec) { fs.mkdirSync(FOLDER, { recursive: true }); fs.writeFileSync(fileOf(rec.page), JSON.stringify(folded(rec), null, 1) + '\n'); known.delete(fileOf(rec.page)); }
export const pagesRecorded = () => fs.existsSync(FOLDER) ? fs.readdirSync(FOLDER).filter((f) => f.endsWith('.json') && f !== 'places.json').map((f) => JSON.parse(fs.readFileSync(path.join(FOLDER, f), 'utf8')).page) : [];
