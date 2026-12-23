// Writes Starter/covers.json: where each essay's page sets its title and the pictures over it, per reader width, measured
// in WebKit on the app's own copies of the pages (Pages/) as the reader shows them (reader.css, the reader's chrome rules and reader.js tidyTop
// applied, --am-top 0, text at 1). y is from the page's own top; the app adds its bar (ReaderView.coverBoxes).
// Sitting 9: replaces the mock's measures, which were taken with the running head the reader now hides.
// Reduce Motion is on, so a drawing that moves is measured where it rests. `more` holds the pictures after the first
// (A Talking Machine's second drawing, A Likely Story's second hand); `wrap` is "n" where the page does not balance its
// title's lines; `soft` is the paper a page lays over its picture's edges; a line break in the title is a block of its own on the page.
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
const art = JSON.parse(fs.readFileSync('Starter/home-art.json', 'utf8')).cards;
const copies = JSON.parse(fs.readFileSync('Pages/manifest.json', 'utf8')).pages;
const SITE = 'https://artificial-minds.org';
const WIDTHS = [320, 322, 330, 340, 350, 360, 375, 382, 390, 393, 402, 414, 430, 440, 480, 504, 530, 560, 574, 584, 588, 600, 615, 626, 628, 660, 700, 722, 744, 768, 810, 820, 834, 1024, 1180];   // 504, 574, 584 and 722: the iPads upright beside their Contents column; 626 and 628: where the sheet stops growing
const br = await webkit.launch();
const pages = {};
for (const url of Object.keys(old.pages)) {
  /* About and Privacy: their cover draws no title, and their name here is the one Share gives them */
  if (!art.some(c => c.address === url)) { pages[url] = old.pages[url]; continue; }
  const p = await br.newPage({ viewport: { width: 402, height: 900 }, reducedMotion: 'reduce' });
  await p.route('**/*', r => {
    const f = copies[SITE + new URL(r.request().url()).pathname];
    if (!f) return r.abort();
    return r.fulfill({ body: fs.readFileSync('Pages/' + f.name), contentType: /html$/.test(f.name) ? 'text/html; charset=utf-8' : /css$/.test(f.name) ? 'text/css' : undefined });
  });
  await p.goto(url, { waitUntil: 'load', timeout: 60000 });
  /* a picture written into the page itself has no address: Home's drawing of the same article stands for it */
  const own = (art.find(c => c.address === url)?.pics || []).map(x => x.url);
  await p.addStyleTag({ content: chrome + css });
  await p.evaluate('(function(){' + tidy + '\n tidyTop(); document.documentElement.style.setProperty("--am-top","0px"); })()');
  await p.evaluate(() => document.fonts.ready);
  const at = [];
  let title = null, wrap = 'b';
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
      const pics = [];
      for (const img of document.querySelectorAll('img')) {
        const b = img.getBoundingClientRect();
        if (b.width < 120 || b.height < 40 || b.top >= r.top + r.height || !img.checkVisibility({ opacityProperty: true, visibilityProperty: true })) continue;
        const src = [img.currentSrc, img.src].find(u => /^https?:/.test(u || '')) || null;
        if (!pics.some(q => q.src === src && src)) pics.push({ b: [b.left, b.top + window.scrollY, b.width, b.height], src });
      }
      /* paper the page lays over its picture: shadows of paper from the edges in ([spread, blur]), a haze from the foot */
      const soft = { edges: [], foot: [] }, hero = document.querySelector('.hero');
      for (const q of hero ? ['::before', '::after'] : []) {
        const s = getComputedStyle(hero, q);
        if (s.content === 'none') continue;
        for (const x of s.boxShadow.matchAll(/0px 0px ([\d.]+)px ([\d.]+)px inset/g)) soft.edges.push([+x[2], +x[1]]);
        if (/^linear-gradient\(to top, /.test(s.backgroundImage))
          for (const x of s.backgroundImage.matchAll(/rgba\(255, 255, 255, ([\d.]+)\) ([\d.]+)%/g)) soft.foot.push([+x[2] / 100, +x[1]]);
      }
      const y = window.scrollY;
      const words = [...h.childNodes].map(n => (n.nodeType === 1 && getComputedStyle(n).display === 'block' ? '\n' : '') + n.textContent.replace(/\s+/g, ' ')).join('');
      return { t: words.replace(/ *\n */g, '\n').trim(), wrap: /balance/.test(cs.textWrapStyle || cs.textWrap || '') ? 'b' : 'n',
               ti: [[r.left, r.top + y, r.width, r.height, parseFloat(cs.fontSize), lh]],
               pics, ls, al, soft };
    });
    if (!m) continue;
    title = title || m.t;
    wrap = m.wrap;
    m.pics.forEach((q, k) => { q.src = q.src || own[k] || null; });
    const r1 = v => Math.round(v * 10) / 10;
    const [first, ...rest] = m.pics;
    const o = { fw: w, ti: m.ti.map(a => a.map(r1)), p: first ? first.b.map(r1) : null, src: first?.src || null, ls: Math.round(m.ls * 100) / 100, al: m.al };
    if (m.soft.edges.length || m.soft.foot.length) o.soft = m.soft;
    if (rest.length) o.more = rest.map(q => ({ p: q.b.map(r1), src: q.src }));
    at.push(o);
  }
  pages[url] = { title: title || old.pages[url].title, ...(wrap === 'n' ? { wrap } : {}), at };   // the page's own words, as its h1 has them
  console.log(url.replace('https://artificial-minds.org/', ''), at.length, at.find(a => a.fw === 402)?.p?.[1], at.find(a => a.fw === 402)?.ti?.[0]?.[1]);
  await p.close();
}
await br.close();
fs.writeFileSync(out, JSON.stringify({ made: 'tools/measure-covers.mjs, WebKit on the app\'s copies of the pages as the reader shows them, ' + new Date().toISOString().slice(0, 10), pages }));
