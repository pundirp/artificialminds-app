// The pages are set in fonts that come with iOS: Iowan Old Style, San Francisco and SF Mono. No Linux machine has
// them, and what a machine puts in their place decides where every line breaks. So the tests bring their own stand-ins,
// pinned in package-lock.json, and every machine measures the same page.
//   Iowan Old Style   TeX Gyre Pagella. Nine lines of the app's pages measured on pictures of an iPhone 17 Pro
//                     simulator (22 December 2026) are 0.98 to 1.02 times as wide as here.
//   San Francisco     Inter. A button's words on the same pictures: 0.98 times.
//   SF Mono           JetBrains Mono, set 3 percent larger: SF Mono's letters are 0.618 of its size wide, these 0.600.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const HOME = path.join(path.dirname(fileURLToPath(import.meta.url)), '../node_modules');
const MARK = '/page-tests-font/';
const SETS = [
  { names: ['Iowan Old Style'], from: 'typeface-tex-gyre-pagella', css: ['index.css'] },
  { names: ['-apple-system', 'BlinkMacSystemFont', 'system-ui'], from: '@fontsource/inter', css: ['400', '400-italic', '500', '600', '700', '700-italic', '800'].map((w) => w + '.css') },
  { names: ['ui-monospace', 'SF Mono', 'Menlo'], from: '@fontsource/jetbrains-mono', css: ['400', '400-italic', '500', '600', '700'].map((w) => w + '.css'), adjust: '103%' },
];

export function standIns() {
  let css = '';
  for (const set of SETS) for (const sheet of set.css) {
    const file = path.join(HOME, set.from, sheet);
    if (!fs.existsSync(file)) throw new Error(`the stand-in fonts are not installed (${set.from}). Run npm ci in Tests/pages first.`);
    for (const [, face] of fs.readFileSync(file, 'utf8').matchAll(/@font-face\s*{([^}]*)}/g)) {
      const get = (name) => (new RegExp(name + ':\\s*([^;]+);').exec(face) || [])[1], woff = /url\(['"]?\.\/(files\/[^'")]+\.woff2)/.exec(face);
      if (!woff || !fs.existsSync(path.join(HOME, set.from, woff[1]))) throw new Error(`${set.from}/${sheet} names a font file that is not there`);
      const range = get('unicode-range');
      for (const name of set.names) css += `@font-face{font-family:"${name}";font-style:${get('font-style')};font-weight:${get('font-weight')};src:url(${MARK}${set.from}/${woff[1]}) format("woff2");${range ? `unicode-range:${range};` : ''}${set.adjust ? `size-adjust:${set.adjust};` : ''}}\n`;
    }
  }
  return css;
}

// The file behind one of the addresses above, or null.
export function fontFile(at) {
  if (!at.startsWith(MARK)) return null;
  const file = path.normalize(path.join(HOME, decodeURIComponent(at.slice(MARK.length))));
  return file.startsWith(HOME) && fs.existsSync(file) ? file : null;
}
