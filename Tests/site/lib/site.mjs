// The site as files on disk: its pages, what each names, and a small server that gives them out as GitHub Pages does.
import { createHash } from 'node:crypto';
import fs from 'node:fs';
import http from 'node:http';
import path from 'node:path';

export const ADDRESS = 'https://artificial-minds.org/';
const TYPES = { html: 'text/html; charset=utf-8', css: 'text/css; charset=utf-8', js: 'text/javascript; charset=utf-8', json: 'application/json', xml: 'application/xml', txt: 'text/plain; charset=utf-8',
  md: 'text/plain; charset=utf-8', webp: 'image/webp', avif: 'image/avif', jpg: 'image/jpeg', jpeg: 'image/jpeg', png: 'image/png', svg: 'image/svg+xml', gif: 'image/gif', ico: 'image/x-icon', woff2: 'font/woff2', mp4: 'video/mp4' };

export function readSite(root) {
  const files = new Set();
  (function walk(dir) {
    for (const e of fs.readdirSync(path.join(root, dir), { withFileTypes: true })) {
      const at = dir ? dir + '/' + e.name : e.name;
      if (e.isDirectory()) { if (!['.git', '.github', 'node_modules', 'scripts'].includes(e.name)) walk(at); } else files.add(at);
    }
  })('');
  const texts = new Map(), text = (f) => { if (!texts.has(f)) texts.set(f, fs.readFileSync(path.join(root, f), 'utf8')); return texts.get(f); };
  const html = [...files].filter((f) => f.endsWith('.html')).sort();
  const redirects = html.filter((f) => /<meta[^>]+http-equiv=["']?refresh/i.test(text(f).slice(0, 5000)));
  // Not for readers: the word a search company looks for, and the samples of the letters.
  const aside = html.filter((f) => /^google[0-9a-f]+\.html$/.test(f) || f.startsWith('design/'));
  const pages = html.filter((f) => !redirects.includes(f) && !aside.includes(f));
  if (!pages.includes('index.html')) throw new Error('the folder holds no index.html, so it is not the website');
  return { root, files, text, html, redirects, aside, pages };
}

const MARK = { acute: '\u0301', grave: '\u0300', uml: '\u0308', circ: '\u0302', tilde: '\u0303', cedil: '\u0327', ring: '\u030a', caron: '\u030c' };
const SIGN = { times: '\u00d7', thinsp: '\u2009', ensp: ' ', emsp: ' ', hellip: '\u2026', bull: '\u2022', rarr: '\u2192', larr: '\u2190', minus: '\u2212', deg: '\u00b0', shy: '', zwj: '', zwnj: '' };
export const unescape = (s) => s.replace(/&#(\d+);/g, (_, n) => String.fromCodePoint(+n)).replace(/&#x([0-9a-f]+);/gi, (_, n) => String.fromCodePoint(parseInt(n, 16)))
  .replace(/&quot;/g, '"').replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&nbsp;/g, '\u00a0').replace(/&rsquo;/g, '\u2019').replace(/&lsquo;/g, '\u2018').replace(/&ldquo;/g, '\u201c').replace(/&rdquo;/g, '\u201d')
  .replace(/&middot;/g, '\u00b7').replace(/&ndash;/g, '\u2013').replace(/&([a-zA-Z])(acute|grave|uml|circ|tilde|cedil|ring|caron);/g, (_, l, m) => (l + MARK[m]).normalize('NFC')).replace(/&(times|thinsp|ensp|emsp|hellip|bull|rarr|larr|minus|deg|shy|zwj|zwnj);/g, (_, n) => SIGN[n])
  .replace(/&amp;/g, '&');

// Everything of the site that a page uses: its scripts, styles, data and pictures, and what those name in their turn. `sign` is a
// sum of it all: a page whose sign is the same is the same page for a reader.
const NAME = /[^\s"'`()<>,=\\]+\.(?:css|js|json|webp|avif|jpe?g|png|svg|gif|ico|woff2|mp4)\b/gi, DAILY = /^(stats\/data|search-index)\.json$/;
export function uses(site, page) {
  const cache = (site.uses ||= { tails: null, named: new Map() });
  if (!cache.tails) { cache.tails = new Map(); for (const f of site.files) { const k = f.split('/').pop(); cache.tails.set(k, [...(cache.tails.get(k) || []), f]); } }
  const named = (f) => {
    if (!cache.named.has(f)) cache.named.set(f, [...new Set((site.text(f).replace(/data:[\w/+.;-]+,[^"')\s]*/g, '').match(NAME) || []).flatMap((x) => { let n = x; try { n = decodeURI(x); } catch { /* as it stands */ } const l = cache.tails.get(n.split('/').pop()) || [], two = n.split('/').slice(-2).join('/'), near = l.filter((y) => y.endsWith('/' + two)); return near.length ? near : l; }))]);
    return cache.named.get(f);
  };
  const all = new Set([page]); for (const f of all) if (/\.(html|css|js|json)$/.test(f) && (f === page || !f.endsWith('.html'))) for (const x of named(f)) if (!DAILY.test(x)) all.add(x);
  return [...all].sort();
}
const sumOf = (site, f) => { const sums = (site.sums ||= new Map()); if (!sums.has(f)) sums.set(f, createHash('sha256').update(fs.readFileSync(path.join(site.root, f))).digest('hex')); return sums.get(f); };
export const signOf = (site, page) => createHash('sha256').update(uses(site, page).map((f) => (f === page ? '' : f) + sumOf(site, f)).join()).digest('hex').slice(0, 20);
// What the menu's script writes into a page stands between these signs, its styles and scripts too. Nothing else may be other on a page of
// `menu`: outside the signs it is the same byte for byte, and each file that it uses is the same file, or a new one that the new menu alone names. Its version of the menu is the exact list of
// lines that came or went between the signs, in their order, with ../ taken off. One more letter in a script there, and it is another version.
const BLOCK = /<!-- site-menu begin -->[\s\S]*?<!-- site-menu end -->|\/\* site-menu begin \*\/[\s\S]*?\/\* site-menu end \*\//g;
const kinds = (block) => new Set([...block.replace(/<(style|script)\b[\s\S]*?<\/\1>/g, '').matchAll(/\sclass="([^"]*)"/g)].flatMap((m) => m[1].split(/\s+/)).filter(Boolean));
// The lines that are other in b than in a, in their order: "- gone" and "+ new", and before each change "= " with the last three lines that stayed,
// so that one new line at two places is two changes. The shortest way from a to b (Myers), and nothing where they have next to nothing in common.
function lineDiff(a, b) {
  const n = a.length, m = b.length, far = new Map([[1, 0]]), trail = [], back = [], out = [], most = 6000; let d = 0, done = false;
  for (; d <= Math.min(n + m, most) && !done; d++) {
    trail.push(new Map(far));
    for (let k = -d; k <= d && !done; k += 2) { let x = k === -d || k !== d && far.get(k - 1) < far.get(k + 1) ? far.get(k + 1) : far.get(k - 1) + 1; while (x < n && x - k < m && a[x] === b[x - k]) x++; far.set(k, x); done = x >= n && x - k >= m; }
  }
  if (!done) return null;
  for (let x = n, y = m, e = d - 1; e >= 0; e--) {
    const f = trail[e], k = x - y, up = k === -e || k !== e && f.get(k - 1) < f.get(k + 1), from = up ? k + 1 : k - 1, px = f.get(from), py = px - from;
    while (x > px && y > py) { back.push('= ' + a[--x]); y--; } if (e) back.push(up ? '+ ' + b[--y] : '- ' + a[--x]);
  }
  let stayed = []; for (const l of back.reverse()) if (l[0] === '=') stayed = [...stayed.slice(-2), l]; else { out.push(...stayed, l); stayed = []; }
  return out;
}
function menuAlone(old, site, page) {
  if (!old.pages.includes(page)) return null;
  const [was, now] = [old, site].map((s) => ({ all: s.text(page), rest: s.text(page).replace(BLOCK, '<!-- the menu -->'), block: (s.text(page).match(BLOCK) || []).join('\n') }));
  if (was.all === now.all || was.rest !== now.rest) return null;
  for (const f of new Set([...uses(old, page), ...uses(site, page)])) if (f !== page && (!site.files.has(f) || (old.files.has(f) ? sumOf(old, f) !== sumOf(site, f) : was.all.includes(f.split('/').pop()) || !now.block.includes(f.split('/').pop())))) return null;
  const lines = (x) => x.block.split('\n').map((l) => l.replaceAll('../', '').trim()), a = kinds(was.block), b = kinds(now.block), other = lineDiff(lines(was), lines(now)); if (!other) return null;
  return { version: createHash('sha256').update(other.join('\n')).digest('hex').slice(0, 12), parts: [...b].filter((x) => !a.has(x)).concat([...a].filter((x) => !b.has(x)).map((x) => '-' + x)).sort().join(' ') };
}
// The pages that are other than in the old site. `menu`: those where the menu alone is other, in groups by the kinds of parts (classes) that came
// into it or left it. Of each version one page is played `whole`, and of each group two at least: first a page of `first`, where the walk presses the
// menu itself, and the page of middle length, so that a full article is among them. `alike`: those that have only what changed on many pages at
// once. `own`: all others, each with a change of its own.
export function changed(old, site, first = []) {
  const list = site.pages.filter((p) => !old.pages.includes(p) || signOf(old, p) !== signOf(site, p)), count = new Map(), what = new Map();
  // What changed on a page: the lines that came or went, two that change places too, and the files that it uses.
  const lines = (s, p) => s.text(p).split('\n').map((l) => l.replaceAll('../', '').trim()), files = (s, p) => new Set(uses(s, p).filter((f) => f !== p).map((f) => f + ' ' + sumOf(s, f)));
  for (const p of list) {
    const before = old.pages.includes(p), now = files(site, p), was = before ? files(old, p) : new Set(), text = before ? lineDiff(lines(old, p), lines(site, p)) : null;
    const l = [...new Set([...(text ? text.filter((x) => x[0] !== '=') : ['a page of its own ' + p]), ...[...now].filter((x) => !was.has(x)), ...[...was].filter((x) => !now.has(x)).map((x) => 'gone ' + x)])]; what.set(p, l); for (const x of l) count.set(x, (count.get(x) || 0) + 1);
  }
  const groups = new Map(), size = new Map(); for (const p of list) { const m = menuAlone(old, site, p); if (m) { groups.set(m.parts, [...(groups.get(m.parts) || []), { page: p, ...m }]); size.set(p, words(site.text(p)).length); } }
  const menu = [...groups].map(([parts, all]) => {
    const long = [...all].sort((x, y) => size.get(x.page) - size.get(y.page)), middle = long[long.length >> 1].page, rank = (x) => (first.includes(x.page) ? first.indexOf(x.page) : x.page === middle ? first.length : first.length + 1);
    const line = [...long].sort((x, y) => rank(x) - rank(y)), one = line.filter((x, i) => rank(x) <= first.length || line.findIndex((y) => y.version === x.version) === i), whole = one.concat(line.filter((x) => !one.includes(x)).slice(0, Math.max(0, 2 - one.length)));
    return { parts, versions: new Set(all.map((x) => x.version)).size, pages: all.map((x) => x.page), whole: whole.map((x) => x.page) };
  });
  const taken = new Set(menu.flatMap((g) => g.pages)), alike = list.filter((p) => !taken.has(p) && old.pages.includes(p) && what.get(p).every((x) => count.get(x) > 5));
  return { own: list.filter((p) => !taken.has(p) && !alike.includes(p)), alike, menu };
}

// A page's source in parts: its markup without scripts, styles and comments, and those three apart.
export function parts(source) {
  const comments = [], scripts = [], styles = [];
  let rest = source.replace(/<!--([\s\S]*?)-->/g, (_, c) => { comments.push(c); return ''; });
  rest = rest.replace(/(<script\b[^>]*>)([\s\S]*?)<\/script>/gi, (_, tag, body) => { scripts.push({ tag, body }); return tag + '</script>'; });
  rest = rest.replace(/(<style\b[^>]*>)([\s\S]*?)<\/style>/gi, (_, tag, body) => { styles.push(body); return ''; });
  return { markup: rest, comments, scripts, styles };
}

// Every tag of the markup with its attributes.
export function* tags(markup) {
  for (const m of markup.matchAll(/<([a-zA-Z][\w-]*)((?:\s+[^\s=>\/]+(?:\s*=\s*(?:"[^"]*"|'[^']*'|[^\s>]+))?)*)\s*\/?>/g)) {
    const a = {};
    for (const q of m[2].matchAll(/([^\s=>\/]+)(?:\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+)))?/g)) a[q[1].toLowerCase()] = unescape(q[2] ?? q[3] ?? q[4] ?? '');
    yield { tag: m[1].toLowerCase(), a };
  }
}

// The words of a page as a reader could find them, for a link that points at a sentence.
export function words(source) {
  return unescape(parts(source).markup.replace(/<(?!\/?(?:a|b|i|em|strong|span|sup|sub|cite|q|abbr|code|mark|small)\b)[^>]+>/gi, ' ').replace(/<[^>]+>/g, '')).replace(/[\s\u00a0]+/g, ' ');
}

// The words of a small piece of markup, each entity turned into its sign.
export const plain = (html) => unescape(html.replace(/<!--[\s\S]*?-->/g, '').replace(/<br\s*\/?>/g, ' ').replace(/<[^>]+>/g, '')).replace(/[\s\u00a0]+/g, ' ').trim();

// An address as written on a page: null when it leads outside, else the file it names and what follows the #.
export function inside(href, from) {
  let u;
  try { u = new URL(href, ADDRESS + from); } catch { return { file: href, hash: '', broken: true }; }
  if (!/^https?:$/.test(u.protocol) || u.host !== new URL(ADDRESS).host) return null;
  let file;
  try { file = decodeURIComponent(u.pathname).slice(1); } catch { return { file: u.pathname, hash: '', broken: true }; }
  if (file === '' || file.endsWith('/')) file += 'index.html';
  return { file, hash: u.hash.slice(1) };
}

export function serve(site) {
  const lost = fs.existsSync(path.join(site.root, '404.html')) ? '404.html' : null;
  const server = http.createServer((q, r) => {
    let f;
    try { f = decodeURIComponent(new URL(q.url, 'http://x').pathname).slice(1); } catch { f = '?'; }
    if (f === '' || f.endsWith('/')) f += 'index.html';
    const there = site.files.has(f), file = there ? f : lost;
    r.writeHead(there ? 200 : 404, { 'content-type': file ? TYPES[file.split('.').pop()] || 'application/octet-stream' : 'text/plain', 'cache-control': 'max-age=600' });
    if (!file || q.method === 'HEAD') return r.end();
    fs.createReadStream(path.join(site.root, file)).on('error', () => r.destroy()).pipe(r);
  });
  return new Promise((ok, no) => { server.on('error', no); server.listen(0, '127.0.0.1', () => ok({ base: `http://127.0.0.1:${server.address().port}/`, close: () => { server.closeAllConnections(); server.close(); } })); });
}
