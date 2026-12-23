import fs from 'node:fs'; import path from 'node:path';
import { site, open, launch } from './lib/harness.mjs';
const [root, out] = process.argv.slice(2), SITE = 'https://artificial-minds.org';
const walk = (d, rel = '') => fs.readdirSync(path.join(d, rel), { withFileTypes: true }).flatMap((e) => e.name === '.git' ? [] : e.isDirectory() ? walk(d, rel + '/' + e.name) : [rel + '/' + e.name]);
const lines = []; const say = (t) => { console.log(t); lines.push(t); };
const b = await launch();
const phone = { width: 402, height: 874, top: 108, bottom: 34 };
const all = site(root);
fs.mkdirSync(`${out}/top`, { recursive: true });
for (const v of ['bundle', 'site-old', 'site-new']) {
  const s = { ...all, files: { ...all.files } };
  if (v !== 'bundle') for (const f of walk(path.join(root, v))) s.files[SITE + f] = v + f;
  for (const t of all.pages.filter((p) => ['essay', 'experiment'].includes(p.kind) || p.id === 'privacy')) {
    let p; try { p = await open(b, s, t, phone, 1, 'no-preference'); } catch (e) { say(`${v}|${t.id}|FAILED ${String(e.message).slice(0, 120)}`); continue; }
    const m = await p.page.evaluate(() => {
      const c = getComputedStyle(document.body, '::before');
      const vis = [...document.querySelectorAll('h1,p,img,svg,figure')].filter((e) => { const r = e.getBoundingClientRect(); return r.width > 40 && r.height > 8 && getComputedStyle(e).visibility !== 'hidden'; });
      const h = document.querySelector('h1');
      return { before: [c.position, c.display, c.height, c.backgroundColor].join(' '), first: Math.round(Math.min(...vis.map((e) => e.getBoundingClientRect().top))),
        h1: h ? Math.round(h.getBoundingClientRect().top) : null, body: getComputedStyle(document.body).backgroundColor };
    });
    say(`${v}|${t.id}|first thing at ${m.first}, h1 at ${m.h1}, body::before ${m.before}, body ${m.body}|${p.notes.slice(0, 3).join(' ; ')}`);
    // A tint where the app's bar stands, so the picture shows what lies under it.
    await p.page.evaluate(() => { const d = document.createElement('div'); d.style.cssText = 'position:fixed;left:0;right:0;top:0;height:108px;background:rgba(195,38,28,.18);border-bottom:1px solid #c3261c;z-index:99999;pointer-events:none'; document.documentElement.appendChild(d); });
    await p.page.waitForTimeout(300);
    await p.page.screenshot({ path: `${out}/top/${t.id}-${v}.jpg`, type: 'jpeg', quality: 70, scale: 'css' });
    await p.close();
  }
}
fs.writeFileSync(`${out}/lines.txt`, lines.join('\n') + '\n');
await b.close();
