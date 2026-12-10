// Screenshots of the mock (round 9) at the sizes of CI's simulators, named as the UI tests name theirs.
// Serve the mock first: cd /home/claude/am-mock && python3 -m http.server 8765 --bind 127.0.0.1
// Usage: node tools/mock-shots.mjs <out-dir> [screen-prefix]   (needs Playwright from /home/claude/am-mock/node_modules)
import { createRequire } from 'module';
const require = createRequire('/home/claude/am-mock/node_modules/');
const { webkit } = require('playwright');
const out = process.argv[2];
const only = process.argv[3];
const B = 'http://127.0.0.1:8765/app/index.html';
const LAW = 'artificial-minds-and-the-law/artificial-minds-and-the-law.html';
// The slow and failed states need a page the mock has not kept by itself (it keeps the three newest).
const ATT = 'A-Salon-of-Witnesses/how-attention-works-in-a-transformer.html';
const sizes = [['iphone', 402, 874], ['ipad', 820, 1180], ['duo', 466, 678]];
const shots = [
  ['01-home', '#/', null],
  ['01-home-open', '#/', async p => { await p.click('#hm-b-2'); await p.waitForTimeout(1500); }],
  ['02-latest', '#/latest', null],
  ['02-gallery', '#/stillpoint', null],
  ['02-experiments', '#/experiments', null],
  ['03-reader', '#/read?u=' + LAW, null],
  ['03-reader-contents', '#/read?u=' + LAW, async p => { await p.click('#r-contents'); await p.waitForTimeout(1200); }],
  ['04-search', '#/search', async p => { await p.keyboard.type('thermostat'); await p.waitForTimeout(2500); }],
  ['06-viewer', '#/picture/1', null],
  ['07-settings', '#/settings', null],
  ['07-message', '#/message', null],
  ['05-offline', '#/', null, '?net=offline'],
  ['08-reader-slow', '#/latest', async p => { await p.evaluate(() => AMNet.setMode('slow')); await p.evaluate(l => { location.hash = '#/read?u=' + l; }, ATT); await p.waitForTimeout(1200); }],
  ['08-reader-failed', '#/latest', async p => { await p.evaluate(() => AMNet.setMode('fail')); await p.evaluate(l => { location.hash = '#/read?u=' + l; }, ATT); await p.waitForTimeout(2500); }],
];
const b = await webkit.launch();
for (const [dev, w, h] of sizes) {
  for (const [name, route, act, q, wait] of shots) {
    if (only && !name.startsWith(only)) continue;
    const ctx = await b.newContext({ viewport: { width: w, height: h }, deviceScaleFactor: 2 });
    const p = await ctx.newPage();
    try {
      await p.goto(B + (q || '') + route);
      await p.waitForTimeout(wait || 3500);
      if (act) await act(p);
      await p.screenshot({ path: `${out}/${dev}-${name}.png` });
    } catch (e) { console.log(dev, name, String(e).slice(0, 200)); }
    await ctx.close();
  }
}
await b.close();
