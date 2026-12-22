// Opens every bundled page in WebKit with only the bundle behind it, as the app does, and writes what each asked for.
// Usage, from the repository root: node tools/fable-corners/load-pages.mjs PLAYWRIGHT_INDEX OUT.json
// No request leaves this machine: a file of the site is answered from Pages/, everything else is refused and listed.
import fs from 'fs';
import { createRequire } from 'module';
const { webkit } = createRequire(import.meta.url)(process.argv[2]);
const manifest = JSON.parse(fs.readFileSync('Pages/manifest.json')).pages;
const type = { html: 'text/html', css: 'text/css', js: 'text/javascript', json: 'application/json', woff2: 'font/woff2', webp: 'image/webp', png: 'image/png', jpg: 'image/jpeg', svg: 'image/svg+xml' };
const key = u => decodeURIComponent(new URL(u).pathname).slice(1);
const files = new Map(Object.entries(manifest).map(([a, v]) => [key(a), v.name]));
const out = {}, browser = await webkit.launch();
for (const [page, name] of files) {
  if (!name.endsWith('.html')) continue;
  const r = out[page] = { missing: [], outside: [], errors: [], ids: [], links: [], sideways: {} };
  const ids = new Set(), links = new Map();
  for (const [w, h, dpr] of [[320, 568, 2], [402, 874, 3], [1032, 1376, 2]]) {
    const c = await browser.newContext({ viewport: { width: w, height: h }, deviceScaleFactor: dpr, isMobile: w < 700, hasTouch: true });
    await c.route('**/*', route => {
      const u = new URL(route.request().url());
      if (u.protocol === 'data:' || u.protocol === 'blob:') return route.continue();
      if (u.hostname !== 'artificial-minds.org') { r.outside.push(u.origin + u.pathname); return route.abort(); }
      const f = files.get(key(u.href));
      if (!f) { if (!r.missing.includes(key(u.href))) r.missing.push(key(u.href)); return route.fulfill({ status: 404, body: '' }); }
      route.fulfill({ status: 200, contentType: type[f.split('.').pop()] || 'application/octet-stream', body: fs.readFileSync('Pages/' + f) });
    });
    const p = await c.newPage();
    p.on('pageerror', e => { if (!r.errors.includes(e.message)) r.errors.push(e.message); });
    await p.goto('https://artificial-minds.org/' + page.split('/').map(encodeURIComponent).join('/'), { waitUntil: 'load' });
    // To the end, a screen at a time, so what loads late is asked for.
    await p.evaluate(async () => { for (let y = 0; y < document.documentElement.scrollHeight; y += innerHeight) { scrollTo(0, y); await new Promise(f => setTimeout(f, 40)); } });
    await p.waitForTimeout(400);
    const d = await p.evaluate(() => ({
      ids: [...document.querySelectorAll('[id]')].map(e => e.id),
      links: [...document.querySelectorAll('a[href]')].map(a => [a.getAttribute('href'), !!a.closest('#site-menu,#site-menu-all,.site-menu,.runhead,#share-panel,nav.topnav,p.backnav,.menu-fallback,[data-site-chrome]')]),
      broken: [...document.images].filter(i => i.complete && !i.naturalWidth && i.currentSrc).map(i => i.currentSrc.slice(0, 160)),
      over: document.documentElement.scrollWidth - innerWidth }));
    d.ids.forEach(i => ids.add(i)); d.links.forEach(([h, x]) => links.set(h, x && (links.get(h) ?? true)));
    if (d.broken.length) r.errors.push(`broken pictures at ${w}: ` + d.broken.join(', '));
    r.sideways[w] = d.over;
    await c.close();
  }
  r.ids = [...ids]; r.links = [...links];
  console.log(page, 'missing', r.missing.length, 'outside', [...new Set(r.outside)].join(' ') || 'none', 'errors', r.errors.length, 'sideways', JSON.stringify(r.sideways));
}
await browser.close();
fs.writeFileSync(process.argv[3], JSON.stringify(out));
