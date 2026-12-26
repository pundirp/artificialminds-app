// Two walks of one page, before and after a change of the site: what is other for a reader, in plain words.

// Two lines say the same: letter for letter, and in the places of drawn things a hair apart is the same place.
const NUMBER = /-?\d+(?:\.\d+)?/g, LOOSE = /^(?:after ([\d.]+) seconds: )?(?:gone: )?\S+(?: \S+)? (?:set |drawing: )/;
export function same(a, b) {
  if (a === b) return true;
  const t = /^after ([\d.]+) seconds: /, x = t.exec(a), y = t.exec(b);
  // What comes at the end of the first moment stands now with its time and now without.
  if (!x !== !y && +(x || y)[1] <= 3.5) return same(x ? a.slice(x[0].length) : a, y ? b.slice(y[0].length) : b);
  if (x && y) { if (Math.abs(x[1] - y[1]) > Math.max(.45, x[1] * .04)) return false; a = a.slice(x[0].length); b = b.slice(y[0].length); if (a === b) return true; } else if (x || y) return false;
  if (!LOOSE.test(a) || a.replace(NUMBER, '0') !== b.replace(NUMBER, '0')) return false;
  const q = b.match(NUMBER) || []; return (a.match(NUMBER) || []).every((n, i) => Math.abs(n - q[i]) <= Math.max(1.2, Math.abs(n) * .01));
}
const alike = (a, b) => a.length === b.length && a.every((l, i) => same(l, b[i]));
// What the first list has and the second has not.
const without = (a, b) => { const left = b.slice(); return a.filter((l) => { const i = left.findIndex((x) => same(l, x)); if (i < 0) return true; left.splice(i, 1); return false; }); };

// `title` gives a page's name for its address.
export function compare(before, after, title = () => '') {
  const out = [], was = new Map(before.acts.map((a) => [a.what, a.lines])), now = new Map(after.acts.map((a) => [a.what, a.lines]));
  const clean = (w) => w.replace(/^#(\S+) /, (_, id) => `(${id}) `), say = (l) => l.replace(/^(opens|sends the reader to) (\S+)/, (_, v, u) => { const t = title(u.split('#')[0]); return `opens ${t ? `"${t}"` : u}${t && u.includes('#') ? `, at #${u.split('#')[1]}` : ''}`; });
  const list = (l, n = 3) => l.length ? l.slice(0, n).map((x) => say(x).slice(0, 220)).join('; ') + (l.length > n ? `; and ${l.length - n} more` : '') : 'nothing';
  // What differs between two lists of lines, one entry for each thing. Two lines of the same place that differ in the middle are one: the
  // words round the first and the last letter that differ.
  const spot = (l) => /^(?:after [\d.]+ seconds: )?(?:gone: )?(?:#\S+ )?\S+ (?:(?:set|picture|control|heard|mark|drawing:?) )?/.exec(l)?.[0] || '';
  const two = (x, y) => {
    if (/shapes \(\w+\)/.test(x) && /shapes \(\w+\)/.test(y)) return `now ${spot(x)}a drawing with other lines, places or colours`;
    if (x.length < 90 && y.length < 90) return `now ${say(x)} (was: ${say(y)})`;
    let a = 0, b = 0; while (a < x.length && x[a] === y[a]) a++; while (b < Math.min(x.length, y.length) - a && x[x.length - 1 - b] === y[y.length - 1 - b]) b++;
    const cut = (s) => { const from = Math.max(0, a - 30), to = Math.min(s.length, s.length - b + 30); return `${from ? '...' : ''}${s.slice(from, to).slice(0, 200)}${to < s.length ? '...' : ''}`; };
    return `now ${a > 30 ? spot(x) : ''}${cut(x)} (was: ${cut(y)})`;
  };
  const differ = (a, b) => { const left = without(a, b), l = []; for (const x of without(b, a)) { const i = left.findIndex((y) => spot(x) === spot(y)); l.push(i < 0 ? `now also ${say(x).slice(0, 220)}` : two(x, left.splice(i, 1)[0])); } return [...l, ...left.map((y) => `no longer ${say(y).slice(0, 220)}`)]; };
  // The same thing changed under many acts is told once, and counted.
  const known = new Set(), short = (s) => s.replace(/after [\d.]+ seconds: |gone: /g, ''); let again = 0;
  const news = (l) => { const n = l.filter((s) => !known.has(short(s)) && known.add(short(s))); return n.length > 4 ? [...n.slice(0, 4), `and ${n.length - 4} more`] : n; };
  const gone = [...was.keys()].filter((w) => !now.has(w)), fresh = [...now.keys()].filter((w) => !was.has(w));
  // A thing with other words in the same place: told as one change, and what follows from it is not told again.
  const root = (w) => w.replace(/^after (?:the start|.*?"): (?=#|\w+ ")/, '').replace(/(, (pressed|key|dragged|pointed|its track|"|then).*| \(\d+\))$/, ''), kind = (w) => /^(#\S+ )?(link|button|thing|slider|field|list|tick) /.exec(w)?.[0];
  const names = (m) => new Set([...m.keys()].map(root)), W = names(was), N = names(now), told = new Set();
  const G = [...new Set(gone.map(root))].filter((r) => kind(r) && !N.has(r)), F = [...new Set(fresh.map(root))].filter((r) => kind(r) && !W.has(r));
  for (const f of F) {
    const i = G.findIndex((g) => kind(g) === kind(f)); told.add(f);
    if (i < 0) { out.push({ says: `new: ${clean(f)}. It shows: ${list(now.get(f) || [], 2)}` }); continue; }
    const g = G.splice(i, 1)[0], a = was.get(g), b = now.get(f); told.add(g);
    out.push({ says: `where ${clean(g)} stood, ${clean(f)} stands now${a && b && !alike(a, b) ? `; pressed, it shows ${news(differ(a, b)).join('; ') || 'the same changes'}` : ''}` });
  }
  for (const g of G) { told.add(g); out.push({ says: `gone: ${clean(g)}. It showed: ${list(was.get(g) || [], 2)}` }); }
  for (const [what, lines] of now) {
    const old = was.get(what); if (!old) { if (!told.has(root(what))) out.push({ says: `new: ${clean(what)}. It shows: ${list(lines, 2)}`, late: true }); continue; }
    if (alike(old, lines)) continue;
    const l = differ(old, lines), n = news(l); if (!l.length && [...lines, ...old].some((x) => /^after [\d.]+ seconds: /.test(x))) continue; if (l.length && !n.length) { again++; continue; }
    out.push({ says: `${clean(what)}: ${n.join('; ') || 'the same words in another order'}`, late: what !== 'the page opens' && told.size > 0 && /^after |\(\d+\)$/.test(what) });
  }
  for (const w of gone) if (!told.has(root(w))) out.push({ says: `${clean(w)}: this can no longer be done. It showed: ${list(was.get(w), 2)}`, late: true });
  // Drawings that a script makes: 64 grey steps, a hair of difference allowed.
  after.canvases.forEach(([p, g], i) => { const o = before.canvases[i], d = o && far(o[1], g); if (!o) out.push({ says: `new drawing: ${p}` }); else if (d) out.push({ says: `the drawing in ${p} looks different when the page opens (${d})` }); });
  if (before.canvases.length > after.canvases.length) out.push({ says: `${before.canvases.length - after.canvases.length} drawing(s) that were there when the page opened are gone` });
  const all = [...new Set([...out.filter((x) => !x.late), ...out.filter((x) => x.late)].map((x) => x.says))];
  return again && all.length ? [...all, `the same changes show after ${again} more act(s)`] : all;
}
function far(a, b) {
  if (a === b) return ''; if (a.length !== 64 || b.length !== 64) return 'it could be read before, or can be now';
  let sum = 0, most = 0; for (let i = 0; i < 64; i++) { const d = Math.abs(parseInt(a[i], 16) - parseInt(b[i], 16)); sum += d; most = Math.max(most, d); }
  return sum / 64 > .8 || most > 5 ? `${Math.round(sum / 64 / 15 * 100)} percent on average, ${Math.round(most / 15 * 100)} at most` : '';
}
