// The articles' drawings on the app's cards are carved: the card's pink stands behind the figures. A drawing with a box of
// solid white round its figures hides it, as the subway of article 2 did until 26 December 2026.
//   Each drawing is opened in WebKit and its points are counted: solid (alpha 250 or more) and near white (all three
//   colours 245 or more), as a share of the whole picture.
//   The names come from the app's own table, App/Support/SiteCards.swift, and both copies in the app must be the same.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { launch, site } from './lib/harness.mjs';

const MOST = 15;
// Drawings of white things: the share that is white by right, looked at one by one on 26 December 2026.
const WHITE = {
  '11-writing-ink-hands-700': [36, 'the sheet of paper that the hands write on'],
  '14-mind-brain-ink-700': [22, 'the brain'],
  'f3d0c8c8af4f9039': [19, 'the pages'],
  '26-folding-arm-shirt-700': [25, 'the shirt and the arm'],
};

async function run({ root, only }) {
  const code = fs.readFileSync(path.join(root, 'App/Support/SiteCards.swift'), 'utf8');
  const table = code.match(/filled = \[([\s\S]*?)\n    \]/), names = table ? [...table[1].matchAll(/"[^"]+": "([^"]+)"/g)].map((m) => m[1]) : [];
  if (names.length !== 12) throw new Error(`SiteCards.swift names ${names.length} carved drawings and not 12`);
  const lost = Object.keys(WHITE).filter((n) => !names.includes(n));
  if (lost.length) throw new Error('WHITE names a drawing that no card has: ' + lost.join(', '));
  const shelf = Object.fromEntries(Object.entries(JSON.parse(fs.readFileSync(path.join(root, 'Starter/files/manifest.json'), 'utf8')).files));
  const { files } = site(root), lines = [], browser = await launch();
  let bad = 0;
  try {
    const page = await browser.newPage();
    for (const name of only || names) {
      const url = `https://artificial-minds.org/img/carved/${name}-carved.webp`;
      if (!files[url] || !shelf[url]) { bad++; lines.push(`FAULT ${name}: it is not in both folders of the app`); continue; }
      const bytes = fs.readFileSync(path.join(root, files[url]));
      if (!bytes.equals(fs.readFileSync(path.join(root, 'Starter/files', shelf[url])))) { bad++; lines.push(`FAULT ${name}: its two copies in the app differ`); }
      const share = await page.evaluate(async (src) => {
        const im = new Image();
        im.src = src;
        await im.decode();
        const c = document.createElement('canvas');
        c.width = im.naturalWidth; c.height = im.naturalHeight;
        const g = c.getContext('2d');
        g.drawImage(im, 0, 0);
        const p = g.getImageData(0, 0, c.width, c.height).data;
        let white = 0, clear = 0;
        for (let i = 0; i < p.length; i += 4) {
          if (p[i + 3] >= 250 && Math.min(p[i], p[i + 1], p[i + 2]) >= 245) white++;
          if (p[i + 3] <= 5) clear++;
        }
        return { white: 400 * white / p.length, clear: 400 * clear / p.length };
      }, 'data:image/webp;base64,' + bytes.toString('base64'));
      const [most, why] = WHITE[name] || [MOST, ''], ok = share.white <= most;
      if (!ok) bad++;
      lines.push(`${ok ? 'ok' : 'FAULT'} ${name}: ${share.white.toFixed(1)}% solid white of at most ${most}%${why ? ' for ' + why : ''}, ${share.clear.toFixed(1)}% clear${ok ? '' : '. White stands where the card should show its pink'}`);
    }
  } finally { await browser.close(); }
  return { ok: !bad, lines, summary: `${(only || names).length} drawings, ${bad} faults` };
}

const root = path.resolve(fileURLToPath(new URL('../..', import.meta.url))), names = process.argv.slice(2);
try {
  const r = await run({ root, only: names.length ? names : null });
  r.lines.forEach((l) => console.log(l));
  console.log(`${r.ok ? 'PASS' : 'FAIL'} card-drawings: ${r.summary}`);
  process.exitCode = r.ok ? 0 : 1;
} catch (e) {
  // The check itself could not run. That is a failure, never a skip.
  console.log(`FAIL card-drawings: it could not run. ${String(e.message).replaceAll(root + path.sep, '')}`);
  process.exitCode = 1;
}
