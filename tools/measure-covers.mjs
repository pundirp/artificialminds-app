// Writes Starter/covers.json: where each essay's page sets its title and lead picture, per reader width, measured
// in WebKit on the live pages as the reader shows them (reader.css, the reader's chrome rules and reader.js tidyTop
// applied, --am-top 0, text at 1). y is from the page's own top; the app adds its bar (ReaderView.coverBoxes).
// Sitting 9: replaces the mock's measures, which were taken with the running head the reader now hides.
// Usage: node tools/measure-covers.mjs <playwright index.js> [out.json]
import fs from 'node:fs';
import { createRequire } from 'node:module';
const require = createRequire(import.meta.url);
const { webkit } = require(process.argv[2]);
const out = process.argv[3] || 'Starter/covers.json';
const css = fs.readFileSync('Contract/reader.css', 'utf8');
const swift = fs.readFileSync('App/Reader/SiteWebView.swift', 'utf8');
const chrome = swift.split('static let chromeCSS = """')[1].split('"""')[0];
const js = fs.readFileSync('Contract/reader.js', 'utf8');
const tidy = js.split('/* am-top-begin */')[1].split('/* am-top-end */')[0];
const old = JSON.parse(fs.readFileSync('Starter/covers.json', 'utf8'));
const WIDTHS = [320, 322, 330, 340, 350, 360, 375, 382, 390, 393, 402, 414, 430, 440, 560, 574, 588, 600, 744, 768, 810, 820, 834, 1024, 1180];   // 574: the iPad at 820 beside its Contents column
const br = await webkit.launch();
const pages = {};
for (const url of Object.keys(old.pages)) {
  const p = await br.newPage({ viewport: { width: 402, height: 900 } });
  await p.goto(url, { waitUntil: 'load', timeout: 60000 });
  await p.addStyleTag({ content: chrome + css });
  await p.evaluate('(function(){' + tidy + '\n tidyTop(); document.documentElement.style.setProperty("--am-top","0px"); })()');
  await p.evaluate(() => document.fonts.ready);
  const at = [];
  let title = null;
  for (const w of WIDTHS) {
    await p.setViewportSize({ width: w, height: 900 });
    await p.waitForTimeout(250);
    const m = await p.evaluate(() => {
      const hs = [...document.querySelectorAll('h1')].filter(h => h.getBoundingClientRect().height > 0 && !h.closest('nav'));
      const h = hs[0]; if (!h) return null;
      const b = h.getBoundingClientRect(), cs = getComputedStyle(h);
      const pl = parseFloat(cs.paddingLeft) || 0, pt = parseFloat(cs.paddingTop) || 0;
      const r = { left: b.left + pl, top: b.top + pt, width: h.clientWidth - pl - (parseFloat(cs.paddingRight) || 0),
                  height: h.clientHeight - pt - (parseFloat(cs.paddingBottom) || 0) };   /* the content box */
      const lh = parseFloat(cs.lineHeight) || parseFloat(cs.fontSize) * 1.1;
      const ls = parseFloat(cs.letterSpacing) || 0, al = /center/.test(cs.textAlign) ? 'c' : 'l';
      let pic = null, src = null;
      for (const img of document.querySelectorAll('header img, .hero img, figure img, img')) {
        const b = img.getBoundingClientRect();
        if (b.width >= 120 && (img.compareDocumentPosition(h) & Node.DOCUMENT_POSITION_FOLLOWING)) { pic = b; src = [img.currentSrc, img.src].find(u => /^https?:/.test(u || '')) || null; break; }
      }
      const y = window.scrollY;
      return { t: h.textContent.replace(/\s+/g, ' ').trim(),
               ti: [[r.left, r.top + y, r.width, r.height, parseFloat(cs.fontSize), lh]],
               p: pic ? [pic.left, pic.top + y, pic.width, pic.height] : null, src, ls, al };
    });
    if (!m) continue;
    title = title || m.t;
    const r1 = v => Math.round(v * 10) / 10;
    at.push({ fw: w, ti: m.ti.map(a => a.map(r1)), p: m.p ? m.p.map(r1) : null, src: m.src, ls: Math.round(m.ls * 100) / 100, al: m.al });
  }
  pages[url] = { title: title || old.pages[url].title, at };   // the page's own words, as its h1 has them
  console.log(url.replace('https://artificial-minds.org/', ''), at.length, at.find(a => a.fw === 402)?.p?.[1], at.find(a => a.fw === 402)?.ti?.[0]?.[1]);
  await p.close();
}
await br.close();
fs.writeFileSync(out, JSON.stringify({ made: 'tools/measure-covers.mjs, WebKit on the live pages as the reader shows them, ' + new Date().toISOString().slice(0, 10), pages }));
