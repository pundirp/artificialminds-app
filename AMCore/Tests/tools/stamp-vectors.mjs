// Runs Astra's ink-stamp.js (28 December 2026) as it is, on a stand-in for the header's logo and with a clock of its own, and writes how far down the logo is:
//   node AMCore/Tests/tools/stamp-vectors.mjs <ink-stamp.js> > AMCore/Tests/AMCoreTests/Fixtures/stamp-vectors.json
// InkStampTests holds the app's port against these numbers.
import { readFileSync } from 'node:fs';
let now = 0, waits = [], id = 0;
const style = { setProperty(k, v) { this[k] = v; }, getPropertyValue: () => '' }, heard = {}, hear = (k, f) => { heard[k] = f; };
Object.defineProperty(globalThis, 'performance', { value: { now: () => now }, configurable: true });
Object.assign(globalThis, { window: globalThis, matchMedia: () => ({ matches: false, addEventListener() {} }), addEventListener: hear, document: { addEventListener() {} },
  requestAnimationFrame(f) { waits.push([++id, f]); return id; }, cancelAnimationFrame(i) { waits = waits.filter((w) => w[0] !== i); } });
const home = { tagName: 'A', querySelector: () => ({ style }), addEventListener: hear };
new Function('home', readFileSync(process.argv[2], 'utf8') + '\nmountInkStamp(home);')(home);
const at = (t) => { now = t; const all = waits; waits = []; all.forEach((w) => w[1](t)); return style.transform ? +/scale\(([\d.]+)\)/.exec(style.transform)[1] : 1; };
const finger = { button: 0, isPrimary: true, pointerId: 1, pointerType: 'touch' }, amount = (scale) => (1 - scale) / 0.033;
// Each press: how long the finger stayed, and the amounts at some moments after it came and after it left.
console.log(JSON.stringify([10, 30, 53, 61, 400].map((held, n) => {
  const start = 1000 * (n + 1), down = [], up = [];
  at(start); heard.pointerdown(finger);
  for (let t = 0; t <= held; t += held > 100 ? 25 : 5) down.push([t, amount(at(start + t))]);
  const from = amount(at(start + held));
  heard.pointerup({ ...finger, type: 'pointerup' });
  for (let t = 0; t <= 240; t += 6) up.push([t, amount(at(start + held + t))]);
  return { held, from, down, up };
})));
