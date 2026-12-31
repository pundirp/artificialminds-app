// What answers under a hand: a thing that is pointed at changes so that an eye sees it, and a quick press shows before the screen changes. The change is
// taken from two pictures of the place, and the press from what the browser draws, so no name of a class and no number of a design stands here.

// How much of the place is other in the second picture, in percent. A point counts when its lightness or its colour is other by 10 of 100. A black face
// that turns from #141414 to #000 is other by 6, and nobody notices that.
export const OTHER = async ([a, b, points]) => {
  const px = async (x) => { const i = new Image(); i.src = 'data:image/png;base64,' + x; await i.decode(); const c = document.createElement('canvas'); c.width = i.width; c.height = i.height; const g = c.getContext('2d'); g.drawImage(i, 0, 0); return g.getImageData(0, 0, c.width, c.height).data; };
  const lin = Array.from({ length: 256 }, (_, v) => (v /= 255) <= .04045 ? v / 12.92 : ((v + .055) / 1.055) ** 2.4), f = (v) => (v > .008856 ? Math.cbrt(v) : 7.787 * v + 16 / 116);
  const lab = (d, k) => { const r = lin[d[k]], g = lin[d[k + 1]], b = lin[d[k + 2]], x = f((.4124 * r + .3576 * g + .1805 * b) / .9505), y = f(.2126 * r + .7152 * g + .0722 * b), z = f((.0193 * r + .1192 * g + .9505 * b) / 1.089); return [116 * y - 16, 500 * (x - y), 200 * (y - z)]; };
  const p = await px(a), q = await px(b); let n = 0; if (p.length !== q.length) return 100;
  for (let k = 0; k < p.length; k += 4) { if (p[k] === q[k] && p[k + 1] === q[k + 1] && p[k + 2] === q[k + 2]) continue; const u = lab(p, k), v = lab(q, k); if (Math.hypot(u[0] - v[0], u[1] - v[1], u[2] - v[2]) >= 10) n++; }
  return points ? n : Math.round(n / (p.length / 4) * 1000) / 10;
};
// Whether the place is dark before: on a dark face an eye needs the whole face to change, on a light one the frame or the letters are enough.
const DARK = async (a) => { const i = new Image(); i.src = 'data:image/png;base64,' + a; await i.decode(); const c = document.createElement('canvas'); c.width = c.height = 16; const g = c.getContext('2d'); g.drawImage(i, 0, 0, 16, 16); const d = g.getImageData(0, 0, 16, 16).data; let n = 0; for (let k = 0; k < d.length; k += 4) n += d[k] + d[k + 1] + d[k + 2] < 240; return n > 128; };
// Points at the thing and gives the share of its place that changes. The mouse comes from beside it.
export async function pointed(t, sel) {
  const l = t.at(sel); await t.reach(sel); await t.pause(150); const b = await l.boundingBox(); if (!b) return null;
  const clip = { x: Math.max(0, b.x - 3), y: Math.max(0, b.y - 3), width: b.width + 6, height: b.height + 6 }, shot = async (all) => (await t.p.screenshot(all ? {} : { clip })).toString('base64');
  await t.p.mouse.move(2, 2); await t.pause(420); const before = await shot(), page = await shot(true); await t.p.mouse.move(b.x + b.width / 2 - 5, b.y + b.height / 2); await t.p.mouse.move(b.x + b.width / 2, b.y + b.height / 2); await t.pause(420);
  // What answers may stand beside it: the empty place of a red word gets its frame. So many points of the whole window are other.
  const share = await t.p.evaluate(OTHER, [before, await shot()]); return { share, dark: await t.p.evaluate(DARK, before), beside: share < 1 ? await t.p.evaluate(OTHER, [page, await shot(true), true]) : 0 };
}
// Presses for 30 thousandths of a second, as a quick hand does, and gives in how many pictures the thing stood pressed before it went or the screen changed.
const WATCH = (e) => {
  const parts = [e, ...e.querySelectorAll('*')].flatMap((x) => [null, '::before', '::after'].map((p) => getComputedStyle(x, p))), deep = () => Math.max(0, ...parts.map((s) => { const m = /matrix\(([^)]*)\)/.exec(s.transform), [a, , , d, , f] = m ? m[1].split(',').map(Number) : [1, 0, 0, 1, 0, 0], z = (s.scale === 'none' ? '1' : s.scale).split(' ').map(Number); return Math.max(Math.abs(1 - a), Math.abs(1 - d), Math.abs(f) / 40, ...z.map((v) => Math.abs(1 - v))); }));
  const sum = () => location.hash + [...document.querySelectorAll('main h1,main h2,main p,main button')].filter((x) => x !== e && !e.contains(x) && x.checkVisibility({ visibilityProperty: true })).map((x) => x.id + x.textContent.length).join();
  const was = sum(), rest = deep(), from = e.getBoundingClientRect(), name = e.textContent, w = window.siteTestPress = { after: 0, went: () => { if (!e.closest('#rows')) return false; const r = e.getBoundingClientRect(); return e.isConnected && e.textContent === name && r.width > 0 && Math.hypot(r.left - from.left, r.top - from.top) > 8; }, seen: 0, all: 0, deep: 0, changed: false, down: false };
  addEventListener('pointerdown', () => { w.down = performance.now(); }, { capture: true, once: true });
  const look = () => { if (w.down && !w.changed) { w.all++; w.changed = !e.isConnected || !e.checkVisibility({ visibilityProperty: true, opacityProperty: true }) || sum() !== was; const d = e.isConnected ? Math.abs(deep() - rest) : 0; if (w.changed) w.after = performance.now() - w.down; else { w.deep = Math.max(w.deep, d); if (d >= .03) w.seen++; } } requestAnimationFrame(look); }; requestAnimationFrame(look);
};
export async function quickly(t, sel) {
  await t.at(sel).evaluate(WATCH); await t.p.mouse.down(); await t.pause(30); await t.p.mouse.up(); await t.pause(300);
  return t.p.evaluate(() => { const w = window.siteTestPress; return { ...w, went: w.went() }; });
}
// A thing with a face of its own (a ground or a frame) goes down under a press, or leaves for another place as a red word does. Words alone answer in
// another way.
const FACE = (e) => [null, '::before'].some((p) => { const s = getComputedStyle(e, p); return (!p || s.content !== 'none') && (/^rgb\(|, (0?\.[3-9]|1)\)$/.test(s.backgroundColor) && !/, 0\)$/.test(s.backgroundColor) || parseFloat(s.borderTopWidth) >= .5 && s.borderTopStyle !== 'none'); });
// Presses the thing as a quick hand does, and tells when it answers to neither. Each thing is looked at once on a page, by its words.
export async function answers(t, sel) {
  const l = t.at(sel); await l.waitFor({ state: 'visible' }); const name = (await l.textContent()).replace(/\s+/g, ' ').trim().slice(0, 40), key = t.page + name, seen = (t.answered ||= new Set()); if (seen.has(key) || !await l.evaluate((e) => e.matches('button,a[href]'))) return t.press(sel); seen.add(key);
  const face = await l.evaluate(FACE), p = await pointed(t, sel), q = await quickly(t, sel); if (process.env.SITE_SHOW) console.log(`"${name}": pointed at ${p.share}%${p.dark ? ' of a dark face' : ''}${p.beside ? ` and ${p.beside} points beside it` : ''}, a quick press is seen in ${q.seen} of ${q.all} pictures, ${Math.round(q.after)} ms${q.went ? ', and it goes to another place' : ''}`);
  await t.expect(p.share >= (p.dark ? 30 : 1) || !p.dark && p.beside >= 100, `the mouse on "${name}" changes ${p.share} percent of it, and nobody notices that`, { key: `POINTED "${name}"` });
  // Two pictures, or a tenth of a second: on a busy machine the browser draws less often, and the page still waits for the press.
  if (face) await t.expect(q.seen >= 2 || q.after >= 100 || q.went, `a quick press on "${name}" shows in ${q.seen} picture(s) before the screen changes after ${Math.round(q.after)} thousandths of a second, and nobody knows that it was pressed`, { key: `PRESSED "${name}"` });
}
