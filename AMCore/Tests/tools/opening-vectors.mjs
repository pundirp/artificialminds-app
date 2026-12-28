// Runs Astra's 03-opening.js (her ten movements, 28 December 2026) as it is, on a stand-in for the drawing, and writes what it draws at a dozen and more times:
//   node AMCore/Tests/tools/opening-vectors.mjs <03-opening.js> > AMCore/Tests/AMCoreTests/Fixtures/opening-vectors.json
// LogoOpeningTests holds the app's port against these numbers.
import { readFileSync } from 'node:fs';
const source = readFileSync(process.argv[2], 'utf8');
const { mountOpening } = await import('data:text/javascript;base64,' + Buffer.from(source).toString('base64'));
const part = () => ({ style: {}, at: {}, setAttribute(k, v) { this.at[k] = String(v); }, removeAttribute(k) { delete this.at[k]; } });
const groups = Array.from({ length: 18 }, part), bridge = part();
globalThis.document = { createElementNS: () => bridge };
const render = mountOpening({ children: groups, insertBefore() {} });
const numbers = s => (s.match(/-?\d+(\.\d+)?(e-?\d+)?/g) || []).map(Number);
const times = [0, 150, 300, 450, 520, 560, 600, 660, 720, 780, 900, 1000, 1100, 1200, 1250, 1273, 1297.7, 1310, 1316, 1340.7, 1356.6, 1399.6, 1420, 1440, 1500, 1618, 1640, 1642.7, 1701.6, 1720, 1772, 1800, 1819, 1821, 1900, 2009, 2100, 2265, 2300, 2450, 2515, 2520, 2545, 2560];
console.log(JSON.stringify(times.map(ms => {
  const { progress, fade } = render(ms);
  return {
    ms, progress, fade, letters: groups[0].style.opacity,
    // x, y with what it sinks as its i gives way, how much wider and taller than the dot at rest
    drops: groups.slice(15).map((g, i) => {
      const d = g.at.transform ? numbers(g.at.transform).slice(0, 4) : [[547, 981, 1664][i], 53, 1, 1], sunk = numbers(g.style.translate)[1];
      return [d[0], d[1] + sunk, d[2], d[3]];
    }),
    // the three i's: the point each is scaled about, and how much wider and shorter it is
    stems: [3, 7, 11].map(i => numbers(groups[i].at.transform).slice(0, 4)),
    necks: bridge.at.d.split('Z').filter(Boolean).map(numbers),
  };
})));
