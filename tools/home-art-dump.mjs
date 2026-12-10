import { createRequire } from 'module';
import fs from 'fs';
const require = createRequire('/home/claude/am-mock/node_modules/');
const { webkit } = require('playwright');
const b = await webkit.launch();
const p = await b.newPage({ viewport: { width: 402, height: 874 } });
await p.goto('http://127.0.0.1:8765/app/index.html');
await p.waitForTimeout(2000);
const d = await p.evaluate(async () => {
  const base = '/site/';
  return await window.AMBuildContent({
    get: (path) => fetch(base + path).then(r => r.ok ? r.text() : null, () => null),
    parse: (h) => new DOMParser().parseFromString(h, 'text/html'),
    warn: () => {}
  });
});
fs.writeFileSync(process.argv[2], JSON.stringify(d));
await b.close();
