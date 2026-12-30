// Runs the script of the site's button (Soft Press, 29 December 2026) as a bundled page has it, on a stand-in for a button and with a clock of
// its own, and writes how far down the face and the words are:
//   node AMCore/Tests/tools/press-vectors.mjs > AMCore/Tests/AMCoreTests/Fixtures/press-vectors.json
// SoftPressTests holds the app's port against these numbers.
import { readFileSync } from 'node:fs';
const page = JSON.parse(readFileSync('Pages/manifest.json', 'utf8')).pages['https://artificial-minds.org/did-ai-write-this/a-likely-story.html'].name;
const script = /<!-- soft-press begin -->[\s\S]*?<script>([\s\S]*?)<\/script>/.exec(readFileSync('Pages/' + page, 'utf8'))[1];
let now = 0, waits = [], id = 0;
const heard = {}, hear = (k, f) => { heard[k] = f; }, set = {}, has = new Set();
const button = { isConnected: true, matches: (s) => s === '.am-soft', contains: () => false, hasAttribute: () => false, closest: (s) => (s.startsWith('.am-soft') ? button : null),
  style: { setProperty: (k, v) => { set[k] = v; }, removeProperty: (k) => { delete set[k]; } },
  classList: { add: (c) => has.add(c), remove: (c) => has.delete(c), toggle: (c, on) => (on ? has.add(c) : has.delete(c)) } };
Object.defineProperty(globalThis, 'performance', { value: { now: () => now }, configurable: true });
Object.assign(globalThis, { window: globalThis, matchMedia: () => ({ matches: false, addEventListener() {} }), addEventListener: hear, document: { addEventListener() {}, querySelectorAll: () => [] },
  requestAnimationFrame(f) { waits.push([++id, f]); return id; }, cancelAnimationFrame(i) { waits = waits.filter((w) => w[0] !== i); } });
new Function(script)();
const at = (t) => {
  now = t; const all = waits; waits = []; all.forEach((w) => w[1](t));
  const by = (k) => (set[k] ? +/scale\(([\d.]+),/.exec(set[k])[1] : 1);
  return [(1 - by('--am-face-motion')) / 0.012, (1 - by('--am-label-motion')) / 0.082, has.has('am-held')];
};
const finger = { button: 0, isPrimary: true, pointerId: 1, pointerType: 'touch', target: button };
// Each press: how long the finger stayed, and the amounts at some moments after it came and after it left.
console.log(JSON.stringify([10, 40, 85, 400].map((held, n) => {
  const start = 1000 * (n + 1), down = [], up = [];
  now = start; heard.pointerdown(finger); down.push([0, ...at(start)]);
  for (let t = 5; t <= held; t += held > 100 ? 25 : 5) down.push([t, ...at(start + t)]);
  now = start + held; heard.pointerup({ ...finger, type: 'pointerup' });
  for (let t = 1; t <= 361; t += 8) up.push([t, ...at(start + held + t)]);
  return { held, down, up };
})));
