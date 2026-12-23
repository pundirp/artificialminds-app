// The tests of the page's own scripts (reader.js and the experiment scripts in SiteWebView.swift) that need no browser.
// They run where they stand, in tools/. A new tools/test-*.js file is picked up by itself; one of these five that is
// gone fails the check.
import fs from 'node:fs';
import path from 'node:path';
import { spawnSync } from 'node:child_process';

const KNOWN = ['test-canon-detail.js', 'test-experiment-landing.js', 'test-experiment-type.js', 'test-reader-clipping.js', 'test-reader-place.js'];

export function pageScripts({ root }) {
  const started = Date.now(), dir = path.join(root, 'tools');
  const found = fs.readdirSync(dir).filter((f) => /^test-.*\.js$/.test(f)), lines = [];
  for (const f of KNOWN) if (!found.includes(f)) lines.push(`FAULT tools/${f} is gone, so what it checked is checked no more`);
  for (const f of found.sort()) {
    const r = spawnSync(process.execPath, [path.join(dir, f)], { cwd: root, encoding: 'utf8', timeout: 60000 });
    const said = (r.stdout + r.stderr).trim().split('\n');
    if (r.status === 0 && said.join('').length) continue;
    // Node prints the error between the source line and the stack; that line is the one to read.
    const why = r.error ? r.error.message : r.status === 0 ? 'it ended without a word, so nothing shows that it checked anything'
      : said.find((l) => /^\w*Error\b|^FAIL/.test(l)) || said[0];
    lines.push(`FAULT tools/${f}: ${why}`, ...said.filter((l) => /^\s+at .*(tools|Contract)\b/.test(l)).slice(0, 2).map((l) => '  ' + l.trim().replaceAll(root + path.sep, '')));
  }
  return { ok: !lines.length, lines, summary: `${found.length} script tests, ${lines.filter((l) => l.startsWith('FAULT')).length} faults, ${((Date.now() - started) / 1000).toFixed(1)} s` };
}
