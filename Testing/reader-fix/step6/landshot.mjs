// Step 6 fixer: one search line landed and photographed. U=<page path> I=<line number> DEV=p393. Prints whether 4's first answer (#rev1) stays hidden.
import * as L from './lib.mjs';
import { DEVICES } from './config.mjs';
import { frags, words } from './searchfrag.mjs';
import fs from 'node:fs';
const idx = JSON.parse(fs.readFileSync(L.REPO_DIR + 'Starter/search-index.json', 'utf8'));
const sp = idx.pieces.find(x => x.u === process.env.U);
const f = frags(sp)[+process.env.I]; const wd = words(f.frag);
const d = DEVICES.find(x => x.id === (process.env.DEV || 'p393'));
const b = await L.browser();
const ctx = await L.context(b, { w: d.w, h: d.h, kind: d.kind }, null);
const page = await L.open(ctx, 'https://artificial-minds.org/' + sp.u, 'reader', { text: 1, textMax: 1.35, insets: { top: d.top, bottom: d.bottom, side: 0 } }, null, { settle: 600, findWords: wd.w, prefixCount: wd.pc, within: wd.within });
await page.waitForTimeout(1500);
console.log(f.text, JSON.stringify(await page.evaluate(() => { const r = document.querySelector('#rev1'); return { rev1Shown: !!(r && r.getClientRects().length), tint: (document.querySelector('[data-am-tint]') || {}).className }; })));
await L.band(page, d.top); await page.screenshot({ scale: 'css', path: L.D + 'land.png' }); await b.close();
