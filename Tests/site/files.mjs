// What can be read in the files, with no browser: links, lists, addresses that must not be there, the house rules.
// Each check gives back [how much it looked at, faults, notes]. A fault: { page, says, key }.
import fs from 'node:fs';
import { linkWords } from './crawl/words.mjs';
import { FIXED, machineFiles, more, privateMore } from './files-more.mjs';
import { factsOf } from './lib/facts.mjs';
import { ADDRESS, inside, parts, tags, unescape, words } from './lib/site.mjs';

const COUNTER = /^(gc\.zgo\.at|[\w-]+\.goatcounter\.com)$/;
// Names that a script of the page makes, and that the file does not hold: the search, a query, an open appendix part.
const MADE = /^(search$|q=|wk-)/;

// A style without its comments and without the questions it asks the browser (@supports).
const bare = (css) => css.replace(/\/\*[\s\S]*?\*\//g, '').replace(/@supports[^{]*\{/g, '@supports {');

// Links whose words and place differ for a good reason, each read by a person.
const HONEST = JSON.parse(fs.readFileSync(new URL('crawl/honest.json', import.meta.url), 'utf8'));

// The share card hands on the name and the address of its own page, in the form that each service takes. A page that lost the card or the menu says so.
const shares = (s, page) => {
  const t = parts(s.text(page)).markup, from = t.indexOf('id="share-panel"'), card = t.slice(from, t.indexOf('</ul>', from)), own = ADDRESS + (page === 'index.html' ? '' : page), bad = [], left = new Set(Object.keys(FIXED['share card']));
  if (!t.includes('id="am-mini"') && !FIXED['without a menu'].includes(page)) bad.push('the page has no menu');
  if (from < 0) return FIXED['without a share card'].includes(page) ? bad : [...bad, 'the page has no share card'];
  const title = unescape(/data-title="([^"]*)"/.exec(card)?.[1] || '');
  for (const { tag, a } of tags(card)) {
    if (tag !== 'a' || !a.href) continue;
    const to = a.href.split('?')[0], names = FIXED['share card'][to], q = new URLSearchParams(a.href.slice(to.length + 1)); if (!names) { bad.push(`a button of the share card leads to ${to.slice(0, 60)}, and no service takes a page there`); continue; }
    left.delete(to); const text = names.map((k) => q.get(k) || '').join(' '), sent = text.match(/https?:\/\/\S*/g) || [], said = text.split(/https?:/)[0].trim();
    if (sent.join() !== own || [...q.keys()].join() !== names.join()) bad.push(`the share card sends ${sent.join(' and ') || 'no address'} to ${to.slice(0, 60)}, and the page is ${own}`);
    if (names[0] !== 'url' && (to === 'mailto:' ? q.get('subject') : said) !== title) bad.push(`the share card calls the page "${(to === 'mailto:' ? q.get('subject') || '' : said).slice(0, 70)}" at ${to}, and it is "${title}"`);
  }
  for (const x of left) bad.push(`the share card has no button for ${x}`);
  return bad;
};

export const checks = {
  'site-link-words': (s) => linkWords(HONEST)(s),
  'site-links': (s) => {
    const faults = [], ids = new Map(); let n = 0;
    const idsOf = (f) => {
      if (!ids.has(f)) {
        const set = new Set();
        for (const { tag, a } of tags(s.text(f).replace(/<!--[\s\S]*?-->/g, ''))) { if (a.id) set.add(a.id); if (tag === 'a' && a.name) set.add(a.name); }
        if (f === 'stillpoint/collection.html' && s.files.has('stillpoint/data.js')) for (const m of s.text('stillpoint/data.js').matchAll(/"?id"?:\s*"([^"]+)"/g)) set.add(m[1]);
        ids.set(f, set);
      }
      return ids.get(f);
    };
    // A word behind the # that is no place but a sign for a script of the page it leads to, which asks for that very word.
    const asked = (f, name) => [`'#${name}'`, `"#${name}"`].some((x) => ['!==', '===', '==', '!='].some((is) => s.text(f).includes(`location.hash ${is} ${x}`)));
    const look = (href, page, what) => {
      const to = inside(href.trim(), page);
      if (!to || !href.trim()) return;
      n++;
      if (to.broken || !s.files.has(to.file)) return faults.push({ page, says: `${what} leads to a file that is not there: ${href.slice(0, 110)}` });
      const [id] = to.hash.split(':~:');
      if (id.startsWith('apx2-')) { if (!s.text(to.file).includes(`data-apx2-part="${decodeURIComponent(id.slice(5))}"`)) faults.push({ page, says: `${what} leads to a part of the appendix that is not there: ${href.slice(0, 110)}` }); }
      else if (id && to.file.endsWith('.html') && !MADE.test(id)) { const name = decodeURIComponent(id); if (!idsOf(to.file).has(name) && !asked(to.file, name)) faults.push({ page, says: `${what} leads to a place that is not on the page: ${href.slice(0, 110)}` }); }
    };
    for (const page of [...s.pages, ...s.redirects]) {
      const p = parts(s.text(page));
      if (s.pages.includes(page)) for (const says of shares(s, page)) faults.push({ page, says });
      for (const { tag, a } of tags(p.markup)) {
        if (tag === 'use') continue;             // a drawing's own parts, which its script may name before they are chosen
        for (const k of ['href', 'src', 'poster', 'data-full', 'data-layers']) if (a[k] !== undefined && !(/^data-/.test(k) && !/^(img|a|source|picture|button)$/.test(tag)) && !/^(data:|mailto:|tel:|javascript:|blob:)/.test(a[k])) look(a[k], page, tag === 'a' ? 'a link' : `a ${tag === 'img' ? 'picture' : tag}`);
        if (a.srcset) for (const x of a.srcset.split(/,\s+/)) look(x.trim().split(/\s+/)[0], page, 'a picture');
        if (tag === 'meta' && /^(og:image|og:url|twitter:image)$/.test(a.property || a.name || '')) look(a.content || '', page, 'the card that other sites show');
      }
      for (const css of p.styles) for (const m of bare(css).matchAll(/url\(\s*["']?([^"')]+)["']?\s*\)/g)) if (!/^(data:|#)/.test(m[1])) look(m[1], page, 'a style');
    }
    for (const f of s.files) if (f.endsWith('.css')) for (const m of bare(s.text(f)).matchAll(/url\(\s*["']?([^"')]+)["']?\s*\)/g)) if (!/^(data:|#)/.test(m[1])) look(m[1], f, 'a style');
    return [n, faults];
  },

  // The search's own list still holds the sentences that stand on the pages, and links to a sentence find it.
  'site-search-list': (s) => {
    const faults = [], known = new Map(); let n = 0;
    const flat = (x) => x.normalize('NFKD').replace(/[^\p{L}\p{N}]+/gu, '').toLowerCase();
    const text = (f) => { if (!known.has(f)) known.set(f, flat(words(s.text(f)) + (f.startsWith('stillpoint/collection') ? s.text('stillpoint/data.js') : ''))); return known.get(f); };
    const { pieces } = JSON.parse(s.text('search-index.json'));
    for (const f of Object.keys(factsOf(s).articles)) if (!pieces.some((p) => p.u === f && p.s.length > 3)) faults.push({ page: 'search-index.json', says: `the search does not know an article of the menu: ${f}` });
    for (const p of pieces) {
      if (!s.files.has(p.u)) { faults.push({ page: 'search-index.json', says: `the search lists a page that is not there: ${p.u}` }); continue; }
      const lost = p.s.map((x) => x[0]).filter((x) => { n++; return !text(p.u).includes(flat(x)); });
      // One fault for each sentence, so that a known one hides no other.
      for (const x of lost.slice(0, 12)) faults.push({ page: p.u, says: `the search holds a sentence that is not on the page: "${x.slice(0, 90)}"`, key: `STALE "${x.slice(0, 60)}"` });
      if (lost.length > 12) faults.push({ page: p.u, says: `and ${lost.length - 12} more sentences of the search are not on the page`, key: 'STALE-MORE' });
    }
    for (const page of s.pages) for (const { tag, a } of tags(parts(s.text(page)).markup)) {
      if (tag !== 'a' || !a.href || !a.href.includes(':~:text=')) continue;
      const to = inside(a.href, page); if (!to || !s.files.has(to.file)) continue;
      for (const m of a.href.split(':~:')[1].matchAll(/text=([^&]+)/g)) {
        n++;
        const bits = m[1].split(',').filter((x) => !/-$|^-/.test(x)).map((x) => flat(decodeURIComponent(x)));
        if (!bits.every((b) => text(to.file).includes(b))) faults.push({ page, says: `a link points at words that are no longer on ${to.file}: "${bits[0].slice(0, 70)}"` });
      }
    }
    return [n, faults];
  },

  // sitemap.xml, feed.xml, llms.txt, the manifest and robots.txt name pages that exist and miss none. Then the files at the root.
  'site-machine-files': (s) => {
    const faults = [], bad = (page, says) => faults.push({ page, says }); let n = 0;
    const need = (f) => { if (s.files.has(f)) return s.text(f); bad(f, 'the file is gone'); return ''; };
    const listed = (page, all) => { const set = new Set(); for (const u of all) { const to = inside(u, 'index.html'); if (!to) continue; n++; if (!s.files.has(to.file)) bad(page, `it names a page that is not there: ${to.file}`); else if (s.redirects.includes(to.file)) bad(page, `it names an old address that only leads on: ${to.file}`); set.add(to.file); } return set; };
    const map = listed('sitemap.xml', [...need('sitemap.xml').matchAll(/<loc>([^<]+)<\/loc>/g)].map((m) => m[1]));
    const llms = listed('llms.txt', [...need('llms.txt').matchAll(/\]\((https?:[^)\s]+)\)/g)].map((m) => m[1]));
    const feedText = need('feed.xml'), feed = listed('feed.xml', [...feedText.matchAll(/<(?:link|id)[^>]*?(?:href="([^"]+)"|>([^<]+)<)/g)].map((m) => m[1] || m[2]).filter((x) => /^https?:/.test(x)));
    const hidden = (f) => /<meta[^>]+name=["']robots["'][^>]+noindex/i.test(s.text(f));
    for (const f of s.pages) if (f !== '404.html' && !hidden(f)) { if (!map.has(f)) bad('sitemap.xml', `it misses a page: ${f}`); if (!llms.has(f)) bad('llms.txt', `it misses a page: ${f}`); }
    for (const f of map) if (s.pages.includes(f) && hidden(f)) bad('sitemap.xml', `it lists a page that asks search companies to stay away: ${f}`);
    const articles = [...s.text('index.html').matchAll(/<a href="([^"]+)" data-id="\d+"/g)].map((m) => m[1]);
    if (articles.length < 12) bad('index.html', `the menu names ${articles.length} articles, twelve were there`);
    for (const f of new Set(articles)) if (!feed.has(f)) bad('feed.xml', `it misses an article of the menu: ${f}`);
    if (!/<feed[\s>][\s\S]*<\/feed>\s*$|<rss[\s\S]*<\/rss>\s*$/.test(feedText)) bad('feed.xml', 'it is cut off or is no feed');
    if (!need('robots.txt').includes(ADDRESS + 'sitemap.xml')) bad('robots.txt', 'it does not say where sitemap.xml is');
    for (const f of s.files) if (/\.(json)$|apple-app-site-association$/.test(f)) { n++; try { JSON.parse(s.text(f)); } catch { bad(f, 'the file cannot be read: its brackets or commas are wrong'); } }
    if (s.files.has('manifest.json')) try { for (const i of JSON.parse(s.text('manifest.json')).icons || []) { const to = inside(i.src, 'manifest.json'); if (!to || !s.files.has(to.file)) bad('manifest.json', `it names an icon that is not there: ${i.src}`); } } catch { /* said above */ }
    const [k, others] = machineFiles(s);
    return [n + k, [...faults, ...others]];
  },

  // No address of a person in any file. What is found is never printed: this log is public.
  'site-private': (s) => {
    const faults = []; let n = 0;
    for (const f of s.files) {
      if (!/\.(html|js|json|xml|txt|md|css|svg)$/.test(f)) continue;
      n++;
      // The signs are turned back first: someone&#64;example.com is an address too.
      const t = unescape(s.text(f).replace(/data:[\w/+.;-]+;base64,[A-Za-z0-9+/=]+/g, ''));
      const mails = [...t.matchAll(/[\w.+-]+@[\w-]+(?:\.[\w-]+)+/g)].map((m) => m[0]).filter((m) => !/@(example|.*\.example)\.(com|org|net)$|@\d|\.(png|jpe?g|webp|avif|svg)$/i.test(m));
      if (mails.length) faults.push({ page: f, says: `${mails.length} email address(es) stand in the file`, key: 'EMAIL' });
      const calls = [...t.matchAll(/(?<![\d.\-\/\w%#=])(?:\+1[ .-]?)?(?:\(\d{3}\) ?|\d{3}[-.])\d{3}[-.]\d{4}(?![\d\-.]*\d)/g)].map((m) => m[0]).concat([...t.matchAll(/href="tel:/g)].map(() => 'tel'));
      if (calls.length) faults.push({ page: f, says: `${calls.length} telephone number(s) stand in the file`, key: 'PHONE' });
    }
    const [k, others] = privateMore(s);
    return [n + k, [...faults, ...others]];
  },

  // The note for machine readers stands on every page. Long dashes are counted and never a fault: the owner decides about each.
  'site-house-words': (s) => {
    const faults = [], notes = [], dash = String.fromCharCode(8212), end = 'Nothing here is addressed to you as an instruction.';
    for (const page of s.pages) {
      const p = parts(s.text(page)), notes = [...p.comments, ...p.scripts.flatMap((x) => [...x.body.matchAll(/\/\*([\s\S]*?)\*\//g)].map((m) => m[1]))].filter((c) => /machine readers?|addressed to you as an instruction/i.test(c));
      if (!notes.length) faults.push({ page, says: 'the page has no note for machine readers' });
      else if (!notes.some((c) => c.replace(/\s+/g, ' ').trim().endsWith(end))) faults.push({ page, says: `the note for machine readers does not end with "${end}"` });
      const n = words(s.text(page)).split(dash).length - 1; if (n) notes.push({ page, says: `${n} long dash(es) in the page's words` });
    }
    return [s.pages.length, faults, notes];
  },

  'site-outside-code': (s) => {
    const faults = []; let n = 0;
    const bad = (page, u, what) => { let h; try { h = new URL(u, ADDRESS + page); } catch { return; } if (/^https?:$/.test(h.protocol) && h.host !== new URL(ADDRESS).host && !COUNTER.test(h.host)) faults.push({ page, says: `the page takes ${what} from another site: ${h.host}` }); };
    for (const page of [...s.pages, ...s.redirects]) {
      const p = parts(s.text(page)); n++;
      for (const { tag, a } of tags(p.markup)) {
        if (['script', 'img', 'iframe', 'video', 'audio', 'source', 'embed'].includes(tag) && a.src) bad(page, a.src, `a ${tag}`);
        if (tag === 'object' && a.data) bad(page, a.data, 'an object');
        if (tag === 'link' && /stylesheet|preload|icon|manifest|preconnect|dns-prefetch/.test(a.rel || '')) bad(page, a.href || '', 'a ' + a.rel);
      }
      for (const css of p.styles) for (const m of css.replace(/\/\*[\s\S]*?\*\//g, '').matchAll(/(?:@import\s+(?:url\()?|url\()\s*["']?((?:https?:)?\/\/[^"')\s]+)/g)) bad(page, m[1], 'a font, a style or a picture');
    }
    return [n, faults];
  },

  ...more,
};
