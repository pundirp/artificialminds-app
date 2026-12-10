// Mock screenshots for the screens added in sitting 4, named as the UI tests name theirs.
// Serve the mock first (see tools/mock-shots.mjs). Usage: node tools/mock-shots-4.mjs <out-dir>
import { createRequire } from 'module';
const require = createRequire('/home/claude/am-mock/node_modules/');
const { webkit } = require('playwright');
const out = process.argv[2];
const B = 'http://127.0.0.1:8765/app/index.html';
const LAW = 'artificial-minds-and-the-law/artificial-minds-and-the-law.html';
const b = await webkit.launch();
async function shot(dev, w, h, name, url, act, wait = 3500) {
  const ctx = await b.newContext({ viewport: { width: w, height: h }, deviceScaleFactor: 2 });
  const p = await ctx.newPage();
  try {
    await p.goto(url); await p.waitForTimeout(wait);
    if (act) await act(p);
    await p.screenshot({ path: `${out}/${dev}-${name}.png` });
  } catch (e) { console.log(dev, name, String(e).slice(0, 160)); }
  await ctx.close();
}
for (const [dev, w, h] of [['iphone', 402, 874], ['ipad', 820, 1180], ['duo', 466, 678]]) {
  await shot(dev, w, h, '10-first-launch-offline', B + '?net=first-offline#/');
  // offline after keeping: the mock keeps what was opened; open the law essay online first in the same context
  const ctx = await b.newContext({ viewport: { width: w, height: h }, deviceScaleFactor: 2 });
  const p = await ctx.newPage();
  await p.goto(B + '#/read?u=' + LAW); await p.waitForTimeout(5000);
  for (const [name, route] of [['10-offline-home', '#/'], ['10-offline-latest', '#/latest'], ['10-offline-gallery', '#/stillpoint'], ['10-offline-reader', '#/read?u=' + LAW]]) {
    await p.goto(B + '?net=offline' + route); await p.waitForTimeout(3500);
    await p.screenshot({ path: `${out}/${dev}-${name}.png` });
  }
  await p.goto(B + '?net=offline#/search'); await p.waitForTimeout(2000); await p.keyboard.type('thermostat'); await p.waitForTimeout(2500);
  await p.screenshot({ path: `${out}/${dev}-10-offline-search.png` });
  await ctx.close();
}
// the Duo turned (951 x 669 is the open phone turned; closed and turned is 678 x 466)
await shot('duo', 678, 466, '11-turned-home', B + '#/');
await shot('duo', 678, 466, '11-turned-reader-scrolled', B + '#/read?u=' + LAW, async p => { await p.mouse.wheel(0, 900); await p.waitForTimeout(800); });
await shot('duo', 466, 678, '11-upright-reader-scrolled', B + '#/read?u=' + LAW, async p => { await p.mouse.wheel(0, 900); await p.waitForTimeout(800); });
await b.close();
