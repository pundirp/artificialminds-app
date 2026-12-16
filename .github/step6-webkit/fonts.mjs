// Which of the pages' fonts this WebKit has (brief 4.5: Linux draws the serif in a fallback about 18 percent wider than
// the iPhone's Iowan Old Style). A font is present when a line set in it differs in width from the same line in the
// generic fallback alone. Also: the width of one sample line in the pages' own serif and sans stacks.
import * as L from './lib.mjs';
import { PAGES, DEVICES } from './config.mjs';
const b = await L.browser();
const d = DEVICES.find(x => x.id === 'p390');
const ctx = await L.context(b, { w: d.w, h: d.h, kind: d.kind }, null);
const page = await L.open(ctx, PAGES.find(p => p.id === '3').url, 'reader', { text: 1, textMax: 1.35, insets: { top: d.top, bottom: d.bottom, side: 0 } }, null, { settle: 300 });
const r = await page.evaluate(() => {
  const c = document.createElement('canvas').getContext('2d');
  const s = 'Who Learns Faster, a Toddler or a Chatbot? 45 million words against 11.7 trillion';
  const w = (f) => { c.font = '20px ' + f; return Math.round(c.measureText(s).width * 10) / 10; };
  const names = ['Iowan Old Style', 'Palatino Linotype', 'Palatino', 'Book Antiqua', 'Charter', 'Georgia', 'Times New Roman', 'Helvetica Neue', 'Helvetica', 'Arial', 'SF Mono', 'Menlo', 'Liberation Serif', 'DejaVu Serif', 'Liberation Sans', 'DejaVu Sans'];
  const have = {};
  for (const n of names) have[n] = w(`"${n}", monospace`) !== w('monospace') || w(`"${n}", serif`) !== w('serif');
  const p = document.querySelector('main p, p'), h = document.querySelector('h1');
  return { have, serifStack: w('"Iowan Old Style","Palatino Linotype",Palatino,"Book Antiqua",Georgia,serif'), sansStack: w('-apple-system,BlinkMacSystemFont,"Segoe UI","Helvetica Neue",Helvetica,Arial,sans-serif'), pFont: p && getComputedStyle(p).fontFamily.slice(0, 80), h1Font: h && getComputedStyle(h).fontFamily.slice(0, 80) };
});
console.log('S6W fonts', process.platform, JSON.stringify(r));
await ctx.close(); await b.close();
