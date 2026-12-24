// Before a publish: which pages a list of changed files touches, and the cut of the tests that a publish has time for.
import fs from 'node:fs';
import path from 'node:path';

// The list: one file on each line, written from the site's folder. A file that was taken away stands as "D folder/file". A page
// that changed only in what a script stamps into every page (the menu, the print view) stands as "S folder/page.html".
// A name that is not there is a mistake in the list, and a wrong list would test nothing that changed: so the run stops.
export function chosenPages(file, site, stop) {
  const touched = new Set(), shared = new Set(), remarks = [];
  if (!file) return { touched, shared, remarks };
  const lines = fs.readFileSync(file, 'utf8').split(/\r?\n/).map((x) => x.trim()).filter(Boolean);
  if (!lines.length) stop(`the list of changed files, ${path.basename(file)}, is empty`);
  const lower = new Map([...site.files].map((f) => [f.toLowerCase(), f])), missing = [];
  // Every file that names another, for the pages behind a font or a picture: page -> style sheet -> font.
  const texts = [...site.files].filter((f) => /\.(html|css|js|json)$/.test(f) && f !== 'search-index.json' && f !== 'sitemap.xml');
  const namers = (f) => { const name = f.split('/').pop(), same = [...site.files].filter((x) => x.split('/').pop() === name).length > 1, what = same ? f.split('/').slice(-2).join('/') : name; return texts.filter((x) => x !== f && [what, encodeURI(what)].some((w) => site.text(x).includes(w))); };
  for (const line of lines) {
    const gone = /^(?:D|-)\s+(.+)$/.exec(line), f = (gone ? gone[1] : line).replace(/^\.?\//, '');
    if (gone) { if (site.files.has(f)) stop(`the list says that ${f} was taken away, and it is there`); remarks.push(`${f} was taken away: every link of the site is checked`); continue; }
    const stamp = /^S\s+(.+)$/.exec(line);
    if (stamp && site.pages.includes(stamp[1])) { shared.add(stamp[1]); continue; }
    if (site.pages.includes(f)) { touched.add(f); continue; }
    if (!site.files.has(f)) { if (fs.existsSync(path.join(site.root, f)) && /^(\.git|\.github|scripts)\//.test(f)) { remarks.push(`${f} is no part of a page`); continue; } missing.push(lower.has(f.toLowerCase()) ? `${f} (is it ${lower.get(f.toLowerCase())}?)` : f); continue; }
    const users = new Set(), seen = new Set([f]), ask = [f];
    while (ask.length) for (const x of namers(ask.shift())) if (!seen.has(x)) { seen.add(x); if (site.pages.includes(x)) users.add(x); else if (/\.(css|js|json)$/.test(x)) ask.push(x); }
    if (f === 'search-index.json') users.add('site-map/site-map.html').add('404.html');
    if (users.size > 8) { users.forEach((p) => shared.add(p)); remarks.push(`${f} is used by ${users.size} pages: every one of them is tested`); }
    else if (users.size) users.forEach((p) => touched.add(p));
    else remarks.push(`no page names ${f}: the checks of the files look at it, and no page is opened for it`);
  }
  if (missing.length) stop(`the list of changed files names what is not in the folder: ${missing.slice(0, 5).join(', ')}. Write each name from the folder with index.html, and a file that was taken away as "D name"`);
  return { touched, shared, remarks };
}

// The cut: Safari's engine as a phone and Chrome's as a computer, so that each engine and each of the two sizes is seen once;
// a changed page is looked at in all four. What every page shares is pressed on one page.
const PAIR = { webkit: 375, chromium: 1280 };
const ONE_PAGE = ['site-menu', 'site-bar', 'site-share'];                         // on one changed page, or on the front page
export const LATER = ['site-focus', 'site-scripts-off', 'site-other-sizes', 'site-later', 'site-redirects', 'site-menu-keys', 'site-wrong-address', 'site-search-field', 'site-more-articles', 'site-moving-drawings'];   // the hourly run has them
export function inCut(t, common, page, width, engine, { first, extra }) {
  // The walk: a changed page whole, in Safari's engine as a phone and in Chrome's as a computer. Of the others the opening alone, as a computer.
  if (t.id === 'site-outcomes') return extra.has(page) && page !== first ? engine === 'chromium' && width === 1280 : width === PAIR[engine];
  if (t.id === 'site-landings') return engine === 'chromium';
  if (LATER.includes(t.id)) return false;
  if (t.id === 'site-loads' && !extra.has(page)) return width !== 768;
  if (ONE_PAGE.includes(t.id) && page !== first) return false;
  if (t.id === 'site-search') return engine === 'chromium' && width === 1280;
  if (width === PAIR[engine]) return true;
  // A test of one width alone runs there, in Chrome's engine.
  return t.widths.length === 1 && engine === 'chromium' && width === t.widths[0];
}
