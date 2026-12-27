// The words of a link against the place where it leads, read from the files. This needs no recording: a link that was wrong
// on the day the site was recorded is found as well.
import { inside, parts, plain } from '../lib/site.mjs';

const SMALL = new Set('the a an and or of to in on for with by from at is are was be it its this that these those as you your our we how what why who when where does do did can not no into than then them they their there here more read back see page part chapter section number new next'.split(' '));
export const bare = (s) => (String(s || '').normalize('NFKD').replace(/[\u0300-\u036f\u2019']/g, '').toLowerCase().match(/[\p{L}\p{N}]+/gu) || []).filter((w) => !SMALL.has(w)).map((w) => w.length > 4 ? w.replace(/(ing|ed|es|s|ly)$/, '') : w);
// How much of the shorter text's words stand in the other: 0 to 1.
export function shared(a, b) { const x = [...new Set(bare(a))], y = new Set(bare(b)); if (!x.length || !y.size) return 0; const n = x.filter((w) => y.has(w) || [...y].some((v) => w.length > 5 && v.length > 5 && (v.startsWith(w.slice(0, 5)) && w.startsWith(v.slice(0, 5))))).length; return n / Math.min(x.length, y.size); }

const cache = new WeakMap();
// Every place of a page that has a name: the heading it is or stands under, the first heading in it, and its first words.
export function placesOf(site, file) {
  if (!cache.has(site)) cache.set(site, new Map());
  const c = cache.get(site); if (c.has(file)) return c.get(file);
  const m = parts(site.text(file)).markup, heads = [...m.matchAll(/<h([1-6])\b[^>]*>([\s\S]*?)<\/h\1>/g)].map((x) => ({ at: x.index, end: x.index + x[0].length, words: plain(x[2]) })), out = new Map();
  const title = plain(/<title>([\s\S]*?)<\/title>/.exec(site.text(file))?.[1] || ''), h1 = heads[0]?.words || '';
  out.set('', { title, h1, before: h1, inside: h1, words: '' });
  for (const x of m.matchAll(/<(\w+)\b[^>]*?\sid="([^"]+)"[^>]*>/g)) {
    const end = x.index + x[0].length, own = heads.find((h) => h.at === x.index), before = heads.filter((h) => h.end <= x.index).at(-1), after = heads.find((h) => h.at >= x.index);
    // For a place inside a heading, or a paragraph, the heading around or before it counts.
    const around = heads.find((h) => h.at < x.index && h.end > x.index);
    out.set(x[2], { title, h1, before: (around || before)?.words || h1, inside: own?.words || (after && plain(m.slice(end, after.at)).length < 240 ? after.words : ''), words: plain(m.slice(end, end + 2500)).slice(0, 260) });
  }
  c.set(file, out); return out;
}
// The links of a page that promise where they lead: in lists, cards, menus and rows, never in the middle of a sentence.
export function* promises(site, page) {
  const m = parts(site.text(page)).markup;
  for (const x of m.matchAll(/<a\b([^>]*)>([\s\S]*?)<\/a>/g)) {
    const href = /\bhref="([^"]*)"/.exec(x[1])?.[1]; if (href === undefined) continue;
    const label = /aria-label="([^"]*)"/.exec(x[1])?.[1], words = plain(label || x[2].replace(/<(svg|script)\b[\s\S]*?<\/\1>/g, '').replace(/<(?!\/?(?:b|i|em|strong|sup|sub|cite)\b)[^>]+>/g, ' ')); const to = inside(href, page);
    const before = plain(m.slice(Math.max(0, m.lastIndexOf('>', x.index - 1) + 1), x.index)), rest = m.slice(x.index + x[0].length), after = plain(rest.slice(0, Math.max(0, rest.indexOf('<'))));
    yield { words, to, href: href, prose: !!(before || /^[ ]?[\w(]/.test(after)), at: x.index, sup: /<sup[^>]*>\s*$/.test(m.slice(Math.max(0, x.index - 60), x.index)) };
  }
}
export function fits(site, l) {
  if (!l.to || l.to.broken || !l.to.file.endsWith('.html') || !site.files.has(l.to.file)) return null;
  const P = placesOf(site, l.to.file), id = decodeURIComponent(l.to.hash.split(':~:')[0]), p = P.get(id) || P.get('');
  const words = l.words.replace(/^\s*[\dIVX]{1,4}[.:]?\s+/, ''); if (!bare(words).length) return null;
  const list = id && P.has(id) ? [p.inside || p.before, p.before, p.words] : [p.h1, p.title];
  const best = Math.max(...list.map((x) => shared(words, x)));
  return { best, there: id && P.has(id) ? p.inside || p.before || p.words.slice(0, 60) : p.h1 || p.title };
}

// The number of a note is the number of its source in the list at the end.
export function noteOrder(site, file) {
  const m = parts(site.text(file)).markup, l = [...m.matchAll(/<(li|p|div)\b[^>]*\sid="(src-[^"]+)"[^>]*>/g)].map((x) => x[2]);
  return new Map(l.map((id, i) => [id, i + 1]));
}
export const linkWords = (honest) => (s) => {
  const faults = []; let n = 0;
  for (const page of s.pages) {
    const notes = noteOrder(s, page), first = new Map();
    // The list of contents names the chapters in the order in which they stand, each once.
    const m = parts(s.text(page)).markup, from = m.indexOf('id="contents"'); let was = -1;
    if (from > 0) for (const x of m.slice(from, m.indexOf('</ol>', from)).matchAll(/<a [^>]*href="#([^"]+)"[^>]*>([\s\S]*?)<\/a>/g)) { n++; const at = m.indexOf(` id="${x[1]}"`); if (at >= 0 && at <= was) faults.push({ page, says: `in the list of contents "${plain(x[2]).slice(0, 60)}" leads to #${x[1]}, which stands before or at the chapter named above it` }); was = Math.max(was, at); }
    for (const l of promises(s, page)) {
      if (!l.to || l.to.broken || !s.files.has(l.to.file)) continue;
      const id = l.to.hash;
      if (/^\d+$/.test(l.words) && id.startsWith('src-') && l.to.file === page) {
        n++; const is = notes.get(id); if (is === undefined) continue;                 // site-links tells of a source that is not there
        const by = first.get(l.words); if (by && by !== id) faults.push({ page, says: `note ${l.words} leads to two different sources, ${by} and ${id}` }); first.set(l.words, by || id);
        if (is !== +l.words) faults.push({ page, says: `note ${l.words} leads to source ${is} of the list (${id})` });
        continue;
      }
      if (l.prose) continue;
      const f = fits(s, l); if (!f) continue;
      n++; if (f.best >= .5) continue;
      if (honest.some((h) => h.words === l.words && h.to === l.to.file + (id ? '#' + id : '') && (!h.page || h.page === page))) continue;
      if (/^(\u2191 )?Top of page$/.test(l.words) && l.to.file === page && !id) continue;
      faults.push({ page, says: `the link "${l.words.slice(0, 80)}" leads to "${f.there.slice(0, 80)}" (${l.to.file}${id ? '#' + id : ''}): the words and the place do not fit`, key: `WORDS ${l.words.slice(0, 80)} to ${l.to.file}#${id}` });
    }
  }
  return [n, faults];
};
