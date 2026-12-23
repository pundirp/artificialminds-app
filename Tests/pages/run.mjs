// Runs one page check and exits 1 when it finds a fault.
//   node Tests/pages/run.mjs layout-widths | layout-text-sizes | page-scripts
// Options: --out DIR (numbers and pictures of faults, default artifacts/pages), --pages id,id (a part, by hand),
//   --root DIR (another copy of the repository).
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const CHECKS = ['layout-widths', 'layout-text-sizes', 'page-scripts'];
const [check, ...rest] = process.argv.slice(2), options = {};
for (let i = 0; i < rest.length; i += 2) {
  if (!['--out', '--pages', '--root'].includes(rest[i]) || !rest[i + 1]) { console.error('Unknown option ' + rest[i]); process.exit(2); }
  options[rest[i].slice(2)] = rest[i + 1];
}
if (!CHECKS.includes(check)) { console.error('Name a check: ' + CHECKS.join(', ')); process.exit(2); }
const root = path.resolve(options.root || fileURLToPath(new URL('../..', import.meta.url)));

try {
  const r = check === 'page-scripts' ? (await import('./page-scripts.mjs')).pageScripts({ root })
    : await (await import('./layout.mjs')).layout(check, { root, out: path.resolve(options.out || path.join(root, 'artifacts/pages')), only: options.pages && options.pages.split(',') });
  r.lines.forEach((l) => console.log(l));
  console.log(`${r.ok ? 'PASS' : 'FAIL'} ${check}: ${r.summary}`);
  process.exitCode = r.ok ? 0 : 1;
} catch (e) {
  // The check itself could not run. That is a failure, never a skip.
  console.log(`FAIL ${check}: it could not run. ${String(e.message).replaceAll(root + path.sep, '')}`);
  process.exitCode = 1;
}
