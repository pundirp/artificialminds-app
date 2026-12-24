// More that can be read in the files with no browser: the facts against the reviewed list, the files that hold the site up,
// what search engines and feed readers get, and private things. Same shape as in files.mjs.
import fs from 'node:fs';
import path from 'node:path';
import { compare, factsOf, literalOf, PAGE } from './lib/facts.mjs';
import { ADDRESS, inside, parts, tags, unescape, words } from './lib/site.mjs';

export const TRUTH = JSON.parse(fs.readFileSync(new URL('truth.json', import.meta.url), 'utf8'));
const FIXED = TRUTH.fixed;
const WHAT = { articles: 'the menu row that leads to', cards: 'the front page card that leads to', pages: 'the page', pictures: 'the picture', books: 'the book', states: 'the state', groups: 'the group of states', light: 'the answer at place', things: 'the thing in the column, number', marker: 'the answer to the marker', grammar: 'the sentence number', sentences: 'the sentence number', mirror: 'the line number', gaps: 'the row number', models: 'the model', scores: 'the text scored by Pangram, number', twain: 'the sentence number', moves: 'the move number' };
const HOME = { articles: 'index.html', cards: 'index.html', pictures: 'stillpoint/data.js', books: PAGE.canon, states: PAGE.law, groups: PAGE.law, light: PAGE.light, things: PAGE.light, marker: PAGE.light, grammar: PAGE.grammar, sentences: PAGE.reports, mirror: PAGE.mirror, gaps: PAGE.movie, models: PAGE.truck, scores: PAGE.story, twain: PAGE.story, moves: PAGE.story };
const cut = (x) => { const s = typeof x === 'string' ? x : JSON.stringify(x); return s.length > 70 ? s.slice(0, 70) + '...' : s; };

// A small reader of XML: every tag closed in its order, every & the start of a sign. Gives back what is wrong, or null.
export function brokenXml(text) {
  const open = [];
  const bare = /&(?!(?:amp|lt|gt|quot|apos|#\d+|#x[0-9a-fA-F]+);)/.exec(text.replace(/<!--[\s\S]*?-->|<!\[CDATA\[[\s\S]*?\]\]>/g, ''));
  if (bare) return `a bare & stands in it, near "${text.replace(/<!--[\s\S]*?-->/g, '').slice(Math.max(0, bare.index - 25), bare.index + 15).replace(/\s+/g, ' ')}"`;
  const rest = text.replace(/<!--[\s\S]*?-->|<!\[CDATA\[[\s\S]*?\]\]>|<\?[\s\S]*?\?>|<!DOCTYPE[^>]*>/g, '');
  for (const m of rest.matchAll(/<(\/?)([\w:.-]+)((?:\s+[\w:.-]+\s*=\s*(?:"[^"<]*"|'[^'<]*'))*)\s*(\/?)>|</g)) {
    if (!m[2]) return `a "<" stands in it that opens no tag, near "${rest.slice(m.index, m.index + 40).replace(/\s+/g, ' ')}"`;
    if (m[4]) continue;
    if (!m[1]) open.push(m[2]); else { const was = open.pop(); if (was !== m[2]) return `</${m[2]}> closes <${was || 'nothing'}>`; }
  }
  return open.length ? `<${open.at(-1)}> is never closed` : null;
}
function jpegSize(b) {
  if (b[0] !== 0xff || b[1] !== 0xd8) return b.readUInt32BE(0) === 0x89504e47 ? [b.readUInt32BE(16), b.readUInt32BE(20)] : null;
  for (let i = 2; i < b.length - 9;) { if (b[i] !== 0xff) return null; const k = b[i + 1], n = b.readUInt16BE(i + 2); if (k >= 0xc0 && k <= 0xcf && ![0xc4, 0xc8, 0xcc].includes(k)) return [b.readUInt16BE(i + 7), b.readUInt16BE(i + 5)]; i += 2 + n; }
  return null;
}
// A photo that says where it was taken: the GPS part (0x8825) in the first list of its Exif block.
function saysPlace(b) {
  const at = b.indexOf('Exif\0\0', 0, 'latin1'); if (at < 0 || at > 200000 || at + 20 > b.length) return false;
  const t = at + 6, le = b.toString('latin1', t, t + 2) === 'II', n16 = (o) => le ? b.readUInt16LE(o) : b.readUInt16BE(o), n32 = (o) => le ? b.readUInt32LE(o) : b.readUInt32BE(o);
  try { const list = t + n32(t + 4), n = n16(list); for (let i = 0; i < n; i++) if (n16(list + 2 + i * 12) === 0x8825) return true; } catch { return false; }
  return false;
}

export const more = {
  // Every fact against the reviewed list. A longer text that was mended is told and passes; one that became another fails.
  'site-facts': (s) => {
    const faults = [], notes = [], now = factsOf(s), was = TRUTH.facts; let n = 0;
    const hint = '. If that is meant, see "truth.json" in Tests/site/README.md';
    for (const [kind, list] of Object.entries(was)) {
      if (kind === 'counts') continue;
      for (const [id, fact] of Object.entries(list)) {
        const here = now[kind]?.[id], page = kind === 'pages' ? id : HOME[kind], who = `${WHAT[kind]} ${fact.title ? `"${fact.title}"` : fact.name || id}`;
        n++;
        if (here === undefined) { faults.push({ page: kind === 'pages' ? 'the files' : page, says: `${who} is gone${hint}`, key: `GONE ${kind} ${id}` }); continue; }
        if (typeof fact !== 'object') { if (here !== fact) faults.push({ page, says: `${who} was "${cut(fact)}" and is "${cut(here)}"${hint}`, key: `OTHER ${kind} ${id}` }); continue; }
        for (const f of Object.keys(fact)) {
          n++;
          if (kind === 'pages' && f === 'has') { const lost = fact.has.split(' ').filter((x) => x && !here.has.split(' ').includes(x)); if (lost.length) faults.push({ page, says: `the page lost its ${lost.join(' and its ')}${hint}`, key: `LOST ${lost.join(' ')}` }); continue; }
          const how = compare(fact[f], here[f]);
          if (how === 'other') faults.push({ page, says: `${who}: its ${f} was "${cut(fact[f])}" and is "${cut(here[f] ?? 'gone')}"${hint}`, key: `OTHER ${kind} ${id} ${f}` });
          else if (how === 'edited') notes.push({ page, says: `${who}: its ${f} was edited, and truth.json still holds the words before` });
        }
      }
      for (const id of Object.keys(now[kind] || {})) if (!(id in list)) notes.push({ page: kind === 'pages' ? id : HOME[kind], says: `${WHAT[kind]} ${id} is new and nobody has reviewed it: run Tests/site/truth.mjs` });
    }
    for (const [k, v] of Object.entries(was.counts)) if (now.counts[k] < v) faults.push({ page: HOME[k] || 'the files', says: `${v} ${k} were counted and ${now.counts[k]} are left${hint}`, key: `COUNT ${k}` });
    for (const [i, who] of Object.entries(FIXED.twain)) if (/^\d$/.test(i) && now.twain[i]?.writer !== who) faults.push({ page: PAGE.story, says: `sentence ${+i + 1} is given to ${now.twain[i]?.writer}, and ${who} wrote it`, key: `TWAIN ${i}` });
    return [n, faults, notes];
  },

  // Files of the site that hold the same fact twice agree, and a number in a sentence is the number of things there are.
  'site-facts-agree': (s) => {
    const faults = [], f = factsOf(s), bad = (page, says) => faults.push({ page, says }); let n = 0;
    const said = (html) => unescape(html.replace(/<[^>]+>/g, '')).replace(/\s+/g, ' ').replaceAll('\u2014', '-').trim();
    // The canon: the open book, the card, the table, canon-data.json and book-asins.json.
    const asins = JSON.parse(s.text('AI-future-canon/book-asins.json')), canon = s.text(PAGE.canon);
    const data = JSON.parse(s.text('AI-future-canon/canon-data.json')), list = Object.fromEntries([...data.fiction.map((b, i) => ['f' + i, b]), ...data.nonfiction.map((b, i) => ['n' + i, b]), ...data.rest.map((b, i) => ['r' + i, b])]);
    const rows = [...canon.slice(canon.indexOf('id="full-table"')).matchAll(/<tr role="row">((?:<td[\s\S]*?<\/td>)+)<\/tr>/g)].map((m) => [...m[1].matchAll(/<td[^>]*>([\s\S]*?)<\/td>/g)].map((c) => said(c[1])));
    const cards = Object.fromEntries(canon.split(/(?=<\w+[^>]*class="card[ "][^>]*data-id=")/).slice(1).map((c) => [/data-id="([^"]+)"/.exec(c)[1], c.slice(0, 6000)]));
    for (const [id, b] of Object.entries(f.books)) {
      n++;
      const a = asins.find((x) => x.id === id), d = list[id], row = rows.find((r) => r[2] === b.title && r[0] === b.shelf), card = cards[id] || '';
      if (!a || a.asin !== b.buy || said(a.title) !== b.title) bad(PAGE.canon, `the way to buy "${b.title}" is ${b.buy}, and book-asins.json gives ${a ? a.asin : 'nothing'}`);
      if (!d) bad(PAGE.canon, `"${b.title}" (${id}) is not in canon-data.json`); else if (said(d.title) !== b.title || d.year !== b.year || said(d.author) !== b.author) bad(PAGE.canon, `"${b.title}" by ${b.author}, ${b.year}, and canon-data.json has "${d.title}" by ${d.author}, ${d.year}`);
      if (!row || row[3] !== b.author || +row[4] !== b.year || row[5] !== b.kind || row[6] !== b.power + '%' || row[7] !== b.preparation + '%' || '#' + row[1] !== b.rank) bad(PAGE.canon, `the full table says of "${b.title}" ${row ? row.slice(1).join(', ') : 'nothing'}, and the open book ${b.rank}, ${b.author}, ${b.year}, ${b.kind}, ${b.power}%, ${b.preparation}%`);
      if (!said(/aria-label="([^"]*)"/.exec(card)?.[1] || '').endsWith(b.title)) bad(PAGE.canon, `the card of "${b.title}" carries another name`);
      const alt = said(/<img[^>]* alt="([^"]*)"/.exec(card)?.[1] || ''); if (alt && alt !== `Cover of ${b.title}`) bad(PAGE.canon, `the card of "${b.title}" shows the "${alt}"`);
    }
    // The law: a state in the key stands in the group that its line in the list gives.
    const law = s.text(PAGE.law);
    for (const m of law.matchAll(/class="fm-tile ([\w-]+)" data-st="(\w\w)"[^>]*aria-label="([^"]+)"/g)) { n++; const st = f.states[m[2]]; if (!st || st.group !== m[1] || st.name !== m[3]) bad(PAGE.law, `the key puts ${m[3]} in the group ${m[1]}, and the list of all states has ${st?.name} in ${st?.group}`); }
    for (const m of law.matchAll(/<use class="fm-st ([\w-]+)[^"]*"[^>]*data-st="(\w\w)"/g)) { n++; if (f.states[m[2]] && m[1] !== f.states[m[2]].group) bad(PAGE.law, `the map colours ${f.states[m[2]].name} as ${m[1]}, and its line in the list is ${f.states[m[2]].group}`); }
    // The canon: the open book has the words of canon-data.json, and the card the numbers of the book.
    const books = literalOf(canon, 'BOOKS'), big = (x) => new Set(said(String(x)).toLowerCase().match(/[\p{L}\p{N}]{3,}/gu)), near = (a, b) => { const p = big(a), q = big(b); return [...p].filter((v) => q.has(v)).length / Math.max(1, Math.min(p.size, q.size)); };
    for (const [id, b] of Object.entries(books)) {
      const d = list[id], card = (cards[id] || '').split('</article>')[0]; if (!d) continue; n++;
      const text = (x) => typeof x === 'string' ? x : x.q ?? x.quote ?? Object.values(x).filter((v) => typeof v === 'string').sort((p, q) => q.length - p.length)[0];
      for (const [what, mine, theirs] of [['praise', b.reviews, d.reviews], ['predictions', b.preds, d.key_predictions], ["elders' words", b.verdicts, d.elder_verdicts]]) if ((mine || []).length !== (theirs || []).length || (mine || []).some((x, i) => near(text(x), text(theirs[i])) < .5)) bad(PAGE.canon, `the ${what} of "${said(b.title)}" in the open book are not those of canon-data.json`);
      const scores = [...card.matchAll(/class="meter-val">(\d+)/g)].map((m) => +m[1]), year = /class="year">(\d+)/.exec(card)?.[1], bars = [...card.matchAll(/class="meter-fill[^"]*" style="width:(\d+)%/g)].map((m) => +m[1]), who = /class="book-author">([^<]*)/.exec(card)?.[1];
      if (scores.length && (scores[0] !== b.pp || scores[1] !== b.prep) || bars.length && (bars[0] !== b.pp || bars[1] !== b.prep) || year && +year !== b.year || who && !said(who).includes(said(b.author))) bad(PAGE.canon, `the card of "${said(b.title)}" says ${scores.join('% and ')}%${year ? ', ' + year : ''}, and its open book ${b.pp}% and ${b.prep}%, ${b.year}`);
    }
    // The gallery: the small pictures of the page against its list.
    const grid = [...s.text(PAGE.gallery).matchAll(/<figure[^>]*class="item[\s\S]*?<\/figure>/g)].map((m) => m[0]);
    Object.values(f.pictures).forEach((p, i) => { const g = grid[i]; n++; if (!g) { if (grid.length) bad(PAGE.gallery, `picture ${i + 1}, "${p.title}", has no place on the page`); return; } const src = unescape(/<img[^>]* src="([^"]+)"/.exec(g)?.[1] || ''), cap = said(/<figcaption[^>]*>([\s\S]*?)<\/figcaption>/.exec(g)?.[1] || ''); if (decodeURI(src) !== p.file || !cap.includes(p.title)) bad(PAGE.gallery, `under ${src.split('/').pop()}, picture ${i + 1}, stands ${cap}, and the list has "${p.title}", ${p.file}`); });
    // The makers named on the first page of the gallery are the makers of the pictures.
    const block = s.text(PAGE.still), from = block.indexOf('id="who-names"'), named = [...block.slice(from, block.indexOf('</p>', from)).matchAll(/<span(?: [^>]*)?>([^<]+)<\/span>/g)].map((m) => said(m[1])), makers = [...new Set(Object.values(f.pictures).flatMap((x) => x.artist.split(/ featuring | and |, /)))];
    n++; if (named.slice().sort().join() !== makers.sort().join()) bad(PAGE.still, `the list of the minds names ${named.join(', ')}, and the pictures were made by ${makers.join(', ')}`);
    // Numbers in sentences.
    const NUMBER = { six: 6, seven: 7, eight: 8, nine: 9, ten: 10, eleven: 11, twelve: 12, thirteen: 13, seventy: 70, fifty: 50, 'ninety-nine': 99, 'one hundred': 100 }, num = (x) => NUMBER[x.toLowerCase()] ?? +x;
    const counts = [[/\b(\d+|ninety-nine|one hundred) (?:AI )?(?:pictures|artworks)\b/gi, f.counts.pictures, 'pictures'], [/\b(\d\d|seventy) books\b/gi, f.counts.books, 'books'],
      [/\b(six|seven|eight|nine|ten|eleven|twelve|thirteen) (?:artificial minds|AI models|of these minds)\b/gi, f.counts.minds, 'minds who made pictures']];
    for (const page of [...s.pages, 'llms.txt', 'feed.xml'].filter((x) => s.files.has(x))) {
      const t = s.text(page), head = [...t.matchAll(/<title>([^<]*)|<meta[^>]+content="([^"]*)"/g)].map((m) => m[1] || m[2]).join(' . ');
      const all = page.endsWith('.html') ? words(t) + ' . ' + unescape(head) : unescape(t);
      for (const [re, right, what] of counts) for (const m of all.matchAll(re)) { n++; if ((what.startsWith('minds') || num(m[1]) > 20) && num(m[1]) !== right) bad(page, `it speaks of ${m[0]}, and there are ${right} ${what}`); }
    }
    return [n, faults];
  },

  // The menu is written into every page by a script. Here it is read in every page: the same rows everywhere, in the same
  // order, each leading to the page of its words, and the row of this page marked.
  'site-menu-files': (s) => {
    const faults = [], rowsOf = (page) => { const t = s.text(page), at = t.indexOf('id="am-mini"'); return at < 0 ? null : [...t.slice(at, t.indexOf('</nav>', at) + 1 || at + 60000).matchAll(/<a ([^>]*)>([\s\S]*?)<\/a>/g)].map((m) => ({ to: inside(unescape(/href="([^"]*)"/.exec(m[1])?.[1] || ''), page)?.file, words: unescape(m[2].replace(/<[^>]+>/g, '')).replace(/\s+/g, ' ').trim(), here: /aria-current="page"/.test(m[1]), article: /data-id="\d+"/.test(m[1]) })); };
    const f = factsOf(s), flat = (x) => x.toLowerCase().replace(/[^\p{L}\p{N}]+/gu, ''), first = rowsOf('index.html'); let n = 0;
    if (!first) return [1, [{ page: 'index.html', says: 'the front page has no menu' }]];
    for (const page of s.pages) {
      const rows = rowsOf(page); if (!rows) continue;           // that a page lost its menu is told by site-facts
      const bad = (says) => faults.push({ page, says });
      const arts = rows.filter((r) => r.article), want = first.filter((r) => r.article);
      if (arts.map((r) => r.words).join('|') !== want.map((r) => r.words).join('|')) bad(`its menu has other rows than the front page: ${arts.length} articles, ${want.length} on the front page`);
      for (const r of arts) {
        n++;
        const words = flat(r.words.replace(/^\d+/, '')), head = flat(f.pages[r.to]?.heading || '');
        if (!head || !words.startsWith(head)) bad(`its menu row "${r.words}" leads to ${f.pages[r.to] ? `"${f.pages[r.to].heading}"` : r.to || 'nowhere'}`);
        if (r.here !== (r.to === page)) bad(r.here ? `its menu marks "${r.words}" as the page the reader is on` : `its menu does not mark "${r.words}" as the page the reader is on`);
      }
    }
    return [n, faults];
  },

  // The files at the root that no page shows. Without .nojekyll GitHub leaves out every folder whose name starts with an
  // underscore, and the 99 pictures lie in one. Without CNAME the address stops.
  'site-root-files': (s) => {
    const faults = [], bad = (page, says) => faults.push({ page, says }); let n = 0;
    for (const f of FIXED['root files']) { n++; if (!s.files.has(f)) bad(f, { '.nojekyll': 'the file is gone: GitHub then leaves out every folder that starts with an underscore, and with it all pictures of Still Point', CNAME: 'the file is gone: the address of the site stops' }[f] || 'the file is gone'); }
    if (s.files.has('CNAME') && s.text('CNAME').trim() !== FIXED.domain) bad('CNAME', `it names ${s.text('CNAME').trim().slice(0, 60) || 'nothing'}, and the site is ${FIXED.domain}`);
    // robots.txt: read as a search engine does, for everyone (*) and for each engine that is named.
    if (s.files.has('robots.txt')) {
      let who = [], rules = false; const shut = [];
      for (const line of s.text('robots.txt').split(/\r?\n/)) { const m = /^\s*([\w-]+)\s*:\s*(.*?)\s*(?:#.*)?$/.exec(line); if (!m) continue; const k = m[1].toLowerCase(); if (k === 'user-agent') { if (rules) { who = []; rules = false; } who.push(m[2]); } else { rules = true; if (k === 'disallow' && m[2]) shut.push(`${who.join(', ')} from ${m[2]}`); } }
      for (const x of shut) bad('robots.txt', `it shuts out ${x}`);
    }
    for (const page of s.pages) { n++; for (const { tag, a } of tags(parts(s.text(page)).markup)) if (tag === 'meta' && /^(robots|googlebot|bingbot)$/i.test(a.name || '') && /noindex|none/i.test(a.content || '') && page !== '404.html' && page !== 'stats/stats.html') bad(page, 'it asks search engines to stay away'); }
    // The file that lets a link open in the app. Apple wants JSON, applinks.details, and appIDs of the form TEAM.bundle.
    const file = '.well-known/apple-app-site-association';
    if (s.files.has(file)) {
      let j = null; try { j = JSON.parse(s.text(file)); } catch { bad(file, 'it is no JSON, so no link opens the app'); }
      const d = j?.applinks?.details;
      if (j && !(Array.isArray(d) && d.length)) bad(file, 'it holds no applinks.details, so no link opens the app');
      if (Array.isArray(d)) {
        if (!d.some((x) => (x.appIDs || [x.appID]).includes(FIXED.app.id))) bad(file, `it does not name the app, ${FIXED.app.id}`);
        const named = new Set();
        for (const c of d.flatMap((x) => x.components || [])) { n++; const to = inside(c['/'] || '/', 'index.html'); named.add(to.file); if (!/[*?]/.test(c['/'] || '') && (!s.files.has(to.file) || s.redirects.includes(to.file))) bad(file, `it sends a page into the app that is not there: ${c['/']}`); }
        for (const a of Object.keys(factsOf(s).articles)) if (!named.has(a)) bad(file, `it misses an article of the menu, so its links stay in Safari: ${a}`);
      }
    }
    return [n, faults];
  },

  // What a search engine, a feed reader and another site's card get from each page.
  'site-heads': (s) => {
    const faults = [], seen = new Map(), bad = (page, says) => faults.push({ page, says }); let n = 0;
    const once = (kind, words, page) => { const k = kind + words; if (seen.has(k)) bad(page, `its ${kind} is the same as that of ${seen.get(k)}: "${words.slice(0, 60)}"`); else seen.set(k, page); };
    for (const page of s.pages) {
      n++;
      const p = parts(s.text(page)), meta = {}, links = []; for (const { tag, a } of tags(p.markup)) { if (tag === 'meta') { const k = a.name || a.property; if (k) (meta[k] ||= []).push(a.content || ''); } if (tag === 'link') links.push(a); }
      const titles = [...p.markup.replace(/<svg[\s\S]*?<\/svg>/gi, '').matchAll(/<title>([\s\S]*?)<\/title>/g)].map((m) => unescape(m[1]).replace(/\s+/g, ' ').trim());
      if (titles.length !== 1) bad(page, `it has ${titles.length} titles`);
      if (!titles[0] || titles[0].length < 10 || /^(untitled|new page|document|test|todo|lorem|index)\b/i.test(titles[0])) bad(page, `its title is "${titles[0] || ''}"`); else once('title', titles[0], page);
      if (FIXED['without title rules'].includes(page)) continue;
      const d = (meta.description || [])[0] || '';
      if (d.trim().length < 40) bad(page, d ? `its description for search engines is "${d.slice(0, 60)}"` : 'it has no description for search engines'); else once('description', d, page);
      if ((meta.description || []).length > 1) bad(page, 'it has two descriptions');
      const canon = links.filter((l) => /(^| )canonical( |$)/.test(l.rel || ''));
      const want = ADDRESS + (page === 'index.html' ? '' : page);
      if (canon.length !== 1 || canon[0].href !== want) bad(page, `it gives ${canon.length ? canon.map((l) => l.href).join(' and ') : 'nothing'} as its own address (canonical), and it is ${want}`);
      for (const k of ['og:title', 'og:description', 'og:image', 'og:url', 'twitter:card']) if (!(meta[k] || [''])[0].trim()) bad(page, `the card that other sites show of it lacks ${k}`);
      const card = (meta['og:image'] || [])[0], to = card && inside(card, page);
      if (to && !to.broken && s.files.has(to.file)) { const size = jpegSize(fs.readFileSync(path.join(s.root, to.file))), says = [+(meta['og:image:width'] || [])[0], +(meta['og:image:height'] || [])[0]]; if (size && says[0] && (size[0] !== says[0] || size[1] !== says[1])) bad(page, `the picture of its card is ${size.join(' by ')} and the page says ${says.join(' by ')}`); }
      else if (card) bad(page, `the picture of its card is not a file of this site: ${card.slice(0, 100)}`);
      const data = p.scripts.filter((x) => /ld\+json/.test(x.tag));
      for (const x of data) { n++; try { const j = JSON.parse(x.body), list = [].concat(j['@graph'] || j); if (!list.every((y) => y && (y['@type'] || y['@id']))) bad(page, 'a piece of its structured data has no @type'); } catch (e) { bad(page, `its structured data cannot be read: ${String(e.message).slice(0, 70)}`); } }
    }
    for (const f of ['feed.xml', 'sitemap.xml']) if (s.files.has(f)) { n++; const why = brokenXml(s.text(f)); if (why) bad(f, `no reader can read it: ${why}`); }
    // The feed's titles are the titles of the menu.
    const titles = factsOf(s).articles, flat = (x) => x.toLowerCase().replace(/[^\p{L}\p{N}]+/gu, '');
    if (s.files.has('feed.xml')) for (const m of s.text('feed.xml').matchAll(/<entry>([\s\S]*?)<\/entry>/g)) {
      n++; const id = /<id>([^<]+)/.exec(m[1])?.[1] || '', title = unescape(/<title[^>]*>([^<]+)/.exec(m[1])?.[1] || ''), to = inside(id, 'index.html')?.file;
      if (titles[to] && !flat(titles[to].title).startsWith(flat(title).slice(0, 12))) bad('feed.xml', `it calls ${to} "${title}", and the menu "${titles[to].title}"`);
      const d = /<updated>([^<]+)/.exec(m[1])?.[1]; if (!d || Number.isNaN(Date.parse(d))) bad('feed.xml', `the entry "${title}" has no date that can be read`);
    }
    return [n, faults];
  },

  // Every picture of Still Point is there in each of its sizes, and in the shape that the list gives.
  'site-picture-files': (s) => {
    const faults = [], page = 'stillpoint/data.js'; let n = 0;
    const t = s.text(page), list = JSON.parse(t.slice(t.indexOf('['), t.indexOf('}];') + 2)), ids = new Set(), used = new Map();
    for (const w of list) {
      if (ids.has(w.id)) faults.push({ page, says: `two pictures share the address #${w.id}` }); ids.add(w.id);
      if (used.has(w.src)) faults.push({ page, says: `"${w.title}" and "${used.get(w.src)}" show the same file` }); used.set(w.src, w.title);
      const own = w.src.split('/').pop().replace(/\.\w+$/, '');
      for (const [k, f] of [['', w.src], ...Object.entries(w.widths || {})]) {
        n++;
        if (!s.files.has('stillpoint/' + f)) { faults.push({ page, says: `the picture "${w.title}"${k && `, ${k} wide,`} is not there: stillpoint/${f}` }); continue; }
        if (!f.split('/').pop().startsWith(own)) faults.push({ page, says: `"${w.title}", ${k} wide, is the file of another picture: ${f}` });
        const size = jpegSize(fs.readFileSync(path.join(s.root, 'stillpoint', f)));
        if (size && Math.abs(size[0] / size[1] / (w.w / w.h) - 1) > .01) faults.push({ page, says: `"${w.title}"${k && `, ${k} wide,`} is ${size.join(' by ')}, and the list says ${w.w} by ${w.h}` });
        if (size && k && size[0] !== +k) faults.push({ page, says: `"${w.title}" is ${size[0]} wide in the file for ${k}` });
      }
    }
    return [n, faults];
  },
};

// Private things beyond an address in plain writing. What is found is never printed.
const SECRET = [[/\bgh[pousr]_[A-Za-z0-9]{30,}|\bgithub_pat_\w{30,}|\bsk-[\w-]{20,}|\bAKIA[0-9A-Z]{16}\b|\bxox[abp]-[\w-]{10,}|-----BEGIN [A-Z ]*PRIVATE KEY/, 'a key or token', 'TOKEN'], [/(?<![\w.\/])(?:\/Users\/|\/home\/|[A-Z]:\\Users\\)(?!you\b|name\b|username\b)[\w.-]+/, 'a path to a home folder', 'HOME-PATH'],
  [/[\w.+-]{2,}\s?[[({]\s?at\s?[\])}]\s?[\w-]+\s?(?:[[({]\s?dot\s?[\])}]|\.)\s?\w{2,}/i, 'an email address written out in words', 'EMAIL-WORDS'], [/(?<![\w=\/.+-])\+(?!1\b)\d{1,3}[ .()-]{1,2}\d[\d .()-]{6,}\d/, 'a telephone number of another country', 'PHONE-ABROAD']];
export function privateMore(s) {
  const faults = []; let n = 0;
  for (const f of s.files) {
    if (/\.(jpe?g|webp|png|avif)$/i.test(f)) { n++; if (saysPlace(fs.readFileSync(path.join(s.root, f)))) faults.push({ page: f, says: 'the picture holds the place where it was taken', key: 'GPS' }); continue; }
    if (!/\.(html|js|json|xml|txt|md|css|svg)$/.test(f)) continue;
    const t = unescape(s.text(f).replace(/data:[\w/+.;-]+;base64,[A-Za-z0-9+/=]+/g, ''));
    for (const [re, what, key] of SECRET) if (re.test(t)) faults.push({ page: f, says: `${what} stands in the file`, key });
  }
  return [n, faults];
}
