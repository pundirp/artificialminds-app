// The website's Copy link icon at moments of its motion, by WebKit's own word: how CopyLinkMotionTests hold the app's against it.
// The page's transitions are stopped at each moment and its computed styles are read.
//   node AMCore/Tests/tools/copy-link-vectors.mjs SITE_FOLDER > AMCore/Tests/AMCoreTests/Fixtures/copy-link-vectors.json
import { createRequire } from 'module';
import path from 'path';
const { webkit } = createRequire(path.resolve('Tests/pages/x.js'))('playwright');
const site = path.resolve(process.argv[2]);
const browser = await webkit.launch();
const page = await browser.newPage({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 3 });
await page.goto('file://' + site + '/index.html');
const out = await page.evaluate(async () => {
  const row = document.querySelector('#share-panel .sp-copy'), q = s => row.querySelector(s), cs = e => getComputedStyle(e);
  for (let e = row; e; e = e.parentElement) { e.hidden = false; if (cs(e).display === 'none') e.style.setProperty('display', 'block', 'important'); }
  const num = (v, i, none) => v === 'none' ? none : parseFloat(v.split(' ')[i] ?? none);
  const at = [];
  const pose = () => {
    const red = parseInt(cs(q('.sp-link')).color.match(/\d+/)[0]);
    return {
      scale: num(cs(q('.sp-link')).scale, 0, 1), lift: num(cs(q('.sp-link')).translate, 1, 0), fall: num(cs(q('.sp-fall')).translate, 1, 0),
      line: parseFloat(cs(q('.sp-link path')).strokeWidth), red: red / 195,
      board: cs(q('.sp-board')).opacity === '0' ? 0 : 1 - parseFloat(cs(q('.sp-half')).strokeDashoffset),
      clip: num(cs(q('.sp-clip')).translate, 1, 0), clear: cs(q('.sp-board')).opacity === '0' ? 0 : parseFloat(cs(q('.sp-clip')).opacity),
      dip: num(cs(q('.sp-chain')).translate, 1, 0) * 128 / 24 / (cs(q('.sp-chain')).translate.includes('%') ? 100 / 24 : 1),
    };
  };
  const walk = (way, moments) => {
    row.classList.toggle('sp-copied', way === 'onto');
    const all = row.getAnimations({ subtree: true });
    all.forEach(a => a.pause());
    for (const t of moments) { all.forEach(a => { a.currentTime = t; }); at.push({ way, t, ...pose() }); }
    all.forEach(a => a.finish());
  };
  pose();
  walk('onto', [0, 30, 70, 110, 159, 200, 250, 290, 330, 360, 400, 430, 460, 500, 529]);
  walk('back', [0, 30, 60, 90, 120, 149, 180, 210, 239]);
  return at;
});
await browser.close();
console.log('[\n' + out.map(o => JSON.stringify(o, (k, v) => typeof v === 'number' ? Math.round(v * 1e4) / 1e4 : v)).join(',\n') + '\n]');
