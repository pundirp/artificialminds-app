// Every page of the bundle at six window sizes, at its own text size and at the largest one Settings offers, and at three
// of the widths at every size between: nothing wider than the window, no word cut, none printed over another, none broken
// inside a figure, table or button. Exits 1 when it finds a fault.
//   node Tests/pages/layout-widths.mjs [--out DIR] [--pages id,id] [--root DIR]
// --out: numbers and pictures of faults, default artifacts/pages. --pages: a part, by hand. --root: another copy.
import path from 'node:path';
import { fileURLToPath } from 'node:url';

// The part of the screen left for a page. play: the experiments are played to their last screens in it. top and bottom: what the app's bar and the home indicator cover of an essay.
const windows = [
  { name: 'iPhone SE, zoomed display', width: 320, height: 460, top: 74, bottom: 16, every: true, play: true },
  { name: 'iPhone SE', width: 375, height: 560, top: 68, bottom: 16, every: true },
  { name: 'iPhone Pro Max', width: 440, height: 820, top: 116, bottom: 50 },
  { name: 'iPhone on its side', width: 740, height: 340, top: 44, bottom: 37, play: true },
  { name: 'iPad 11-inch upright', width: 834, height: 1050, top: 86, bottom: 36, every: true, play: true },
  { name: 'iPad 11-inch on its side', width: 1194, height: 740, top: 86, bottom: 36, play: true },
];

const rest = process.argv.slice(2), options = {};
for (let i = 0; i < rest.length; i += 2) {
  if (!['--out', '--pages', '--root'].includes(rest[i]) || !rest[i + 1]) { console.error('Unknown option ' + rest[i]); process.exit(2); }
  options[rest[i].slice(2)] = rest[i + 1];
}
const root = path.resolve(options.root || fileURLToPath(new URL('../..', import.meta.url)));
try {
  const { layout } = await import('./lib/layout.mjs');
  const r = await layout('layout-widths', windows, { root, out: path.resolve(options.out || path.join(root, 'artifacts/pages')), only: options.pages && options.pages.split(',') });
  r.lines.forEach((l) => console.log(l));
  console.log(`${r.ok ? 'PASS' : 'FAIL'} layout-widths: ${r.summary}`);
  process.exitCode = r.ok ? 0 : 1;
} catch (e) {
  // The check itself could not run. That is a failure, never a skip.
  console.log(`FAIL layout-widths: it could not run. ${String(e.message).replaceAll(root + path.sep, '')}`);
  process.exitCode = 1;
}
