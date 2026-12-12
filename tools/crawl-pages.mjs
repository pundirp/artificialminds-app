// Lists every file each page asks for when it is shown, the way a reader sees it: tools/bundle-pages.py runs it so
// that the bundle holds what scripts, style sheets and SVG <image> elements load too, not only what the HTML names
// (sweep D4, N4-01: 56 files were missing, so 7's hero and The Stitched Movie showed a broken picture offline).
// Each page is loaded in WebKit at several widths and pixel densities, at its own text size and at 1.35, and scrolled
// to its end so that lazy pictures load.
// Usage: node tools/crawl-pages.mjs <playwright index.js> <base URL serving the site copy> <pages.json> <out.json>
//   pages.json: a list of page paths relative to the site's root. out.json: the sorted list of requested paths.
import fs from 'node:fs';
import { createRequire } from 'node:module';
const require = createRequire(import.meta.url);
const [, , pw, base, pagesFile, out] = process.argv;
const { webkit } = require(pw);
const pages = JSON.parse(fs.readFileSync(pagesFile, 'utf8'));
const seen = new Set();
const host = new URL(base).host;
const browser = await webkit.launch();
const sizes = [[390, 3], [820, 2], [1024, 2], [1366, 2], [320, 2]];
for (const path of pages) {
  for (const [w, dpr] of sizes) {
    for (const f of [1, 1.35]) {
      const ctx = await browser.newContext({ viewport: { width: w, height: 900 }, deviceScaleFactor: dpr });
      const p = await ctx.newPage();
      p.on('request', r => { try { const u = new URL(r.url()); if (u.host === host) seen.add(decodeURIComponent(u.pathname)); } catch (e) {} });
      try {
        await p.goto(base + path, { waitUntil: 'load', timeout: 60000 });
        if (f > 1) await p.evaluate(f => { const r = document.documentElement; r.style.fontSize = parseFloat(getComputedStyle(r).fontSize) * f + 'px'; }, f);
        const h = await p.evaluate(() => document.documentElement.scrollHeight);
        for (let y = 0; y < h; y += 700) { await p.evaluate(y => scrollTo(0, y), y); await p.waitForTimeout(40); }
        await p.waitForLoadState('networkidle', { timeout: 15000 }).catch(() => {});
      } catch (e) { console.error('page', path, w, String(e).slice(0, 120)); }
      await ctx.close();
    }
  }
  console.error('crawled', path, seen.size);
}
await browser.close();
fs.writeFileSync(out, JSON.stringify([...seen].sort(), null, 0));
