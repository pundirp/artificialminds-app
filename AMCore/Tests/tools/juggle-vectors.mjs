// Runs Astra's 01-02-header.js (her ten movements, 28 December 2026) as it is, on a stand-in for the header, and writes what it hands to the browser:
//   node AMCore/Tests/tools/juggle-vectors.mjs <01-02-header.js> > AMCore/Tests/AMCoreTests/Fixtures/juggle-vectors.json
// LogoJuggleTests holds the app's port against these numbers.
import { readFileSync } from 'node:fs';
const calls = [], heard = {};
class Part {
  constructor(name) { this.name = name; this.children = []; this.attributes = {}; }
  hasAttribute(k) { return k in this.attributes; }
  removeAttribute(k) { delete this.attributes[k]; }
  put(x) { if (x.parentNode) x.parentNode.children = x.parentNode.children.filter((c) => c !== x); x.parentNode = this; }
  appendChild(x) { this.put(x); this.children.push(x); return x; }
  before(x) { const p = this.parentNode; p.put(x); p.children.splice(p.children.indexOf(this), 0, x); }
  replaceWith(x) { const p = this.parentNode; p.put(x); p.children.splice(p.children.indexOf(this), 1, x); }
  cloneNode() { const c = new Part(this.name); this.children.forEach((x) => c.appendChild(x.cloneNode())); return c; }
  animate(frames, how) { calls.push({ of: this, frames, how }); return { cancel() {} }; }
}
const mark = new Part('mark'), use = mark.appendChild(new Part('use')), master = new Part('master');
for (let i = 0; i < 15; i++) master.appendChild(new Part('letter ' + i));
const dots = [0, 1, 2].map((j) => { const g = mark.appendChild(new Part('place')); g.attributes.transform = ''; return g.appendChild(new Part('dot ' + j)); });
const home = { querySelectorAll: () => dots, querySelector: () => use, addEventListener: (k, f) => { heard[k] = f; }, matches: () => false };
Object.assign(globalThis, { window: globalThis, matchMedia: () => ({ matches: false, addEventListener() {} }), addEventListener() {}, cancelAnimationFrame() {},
  document: { hidden: false, getElementById: () => master, createElementNS: () => new Part('g'), addEventListener() {} } });
new Function('home', readFileSync(process.argv[2], 'utf8') + '\nmountHeaderMotion(home, false);')(home);
heard.pointerenter({ pointerType: 'mouse' });
const numbers = (s) => (s.match(/-?\d+(\.\d+)?(e-?\d+)?/g) || []).map(Number), at = (c, k) => c.how.delay + k.offset * c.how.duration;
const thrown = calls.filter((c) => c.of.name.startsWith('dot')), stems = calls.filter((c) => c.of.children[0]?.name.startsWith('letter')), carried = calls.filter((c) => c.of.children[0]?.name.startsWith('dot'));
if (calls.length !== 9 || [thrown, stems, carried].some((l) => l.length !== 3)) throw new Error('nine parts were to move, and ' + calls.length + ' do');
const some = (c, of) => c.frames.map((k, i) => [k, i]).filter(([, i]) => i % of === 0 || i === c.frames.length - 2).map(([k]) => k);
console.log(JSON.stringify({
  letters: stems.map((c) => +c.of.children[0].name.split(' ')[1]), ends: Math.max(...calls.map((c) => c.how.delay + c.how.duration)),
  // ms, x, y, how much wider and taller than the dot at rest
  thrown: thrown.map((c) => some(c, 4).filter((k) => k.offset < 1).map((k) => { const n = numbers(k.transform); return [at(c, k), n[0], n[1], n[4], n[5]]; })),
  // ms, the point it stands on, and the matrix about that point
  stems: stems.map((c) => some(c, 5).map((k) => [at(c, k), ...numbers(k.transform).slice(0, 8)])),
  // ms, x, y
  carried: carried.map((c) => some(c, 5).map((k) => [at(c, k), ...numbers(k.transform)])),
}));
