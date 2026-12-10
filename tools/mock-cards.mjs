// The mock's Home with each of cards 2 to 10 opened, four frames 0.7 s apart, named as the app's testCardMotions.
// Usage: node tools/mock-cards.mjs <out-dir> [device width height]
import { createRequire } from 'module';
const require = createRequire('/home/claude/am-mock/node_modules/');
const { webkit } = require('playwright');
const [out, dev = 'iphone', w = '402', h = '874'] = process.argv.slice(2);
const b = await webkit.launch();
const ctx = await b.newContext({ viewport: { width: +w, height: +h }, deviceScaleFactor: 2 });
const p = await ctx.newPage();
await p.goto('http://127.0.0.1:8765/app/index.html#/'); await p.waitForTimeout(3500);
for (let n = 2; n <= 10; n++) {
  await p.click('#hm-b-' + n); await p.waitForTimeout(2000);
  for (let i = 1; i <= 4; i++) {
    await p.screenshot({ path: `${out}/${dev}-17-card${String(n).padStart(2, '0')}-${String(i).padStart(2, '0')}.png` });
    await p.waitForTimeout(700);
  }
}
await b.close();
