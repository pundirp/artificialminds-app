// Vectors for SliceFrame: the mock's frameB (copied from the website's home script), run on Starter/home-art.json.
// Usage: node tools/slice-vectors.mjs Starter/home-art.json > AMCore/Tests/AMCoreTests/Fixtures/slice-vectors.json
import fs from 'fs';
function hclamp(x, lo, hi) { return Math.min(hi, Math.max(lo, x)); }
function frameB(w, h, nw, nh, sub, ink, cover, fill) {
  sub = sub || [0, 0, 1, 1]; ink = ink || [0, 0, 1, 1];
  var sw = (sub[2] - sub[0]) * nw, sh = (sub[3] - sub[1]) * nh;
  var sMin = cover ? Math.max(w / nw, h / nh) : 0;
  if (fill) sMin = Math.max(sMin, w / ((ink[2] - ink[0]) * nw), h / ((ink[3] - ink[1]) * nh));
  var s0 = Math.max(fill ? Math.max(h / sh, w / sw) : Math.min(h / sh, w / sw), sMin);
  var cx0 = (sub[0] + sub[2]) / 2, cy0 = (sub[1] + sub[3]) / 2;
  var hx = w / (2 * s0 * nw), hy = h / (2 * s0 * nh);
  var cx = (2 * hx >= ink[2] - ink[0]) ? (ink[0] + ink[2]) / 2 : hclamp(cx0, ink[0] + hx, ink[2] - hx);
  var cy = (2 * hy >= ink[3] - ink[1]) ? (ink[1] + ink[3]) / 2 : hclamp(cy0, ink[1] + hy, ink[3] - hy);
  return { s: s0, x: w / 2 - s0 * cx * nw, y: h / 2 - s0 * cy * nh };
}
const art = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
const out = [];
for (const [w, h] of [[136.4, 69.95], [111.8, 86], [180, 92]]) {
  for (const c of art.cards) {
    if (c.kind === 'mosaic') {
      c.pics.forEach((p, i) => {
        const f = c.frames[i] || {};
        const cw = (w * 1.7 - 5) / 6;
        const r = frameB(cw, h, p.w, p.h, f.ss || f.bs, [0, 0, 1, 1], true, !!f.ss);
        out.push({ n: c.n, cell: i, w: cw, h, ...r });
      });
    } else {
      const p = c.pics[0], f = c.frame || {};
      const r = frameB(w, h, p.w, p.h, f.ss || f.bs, f.bink || f.ink, false, !!f.ss);
      out.push({ n: c.n, w, h, ...r });
    }
  }
}
console.log(JSON.stringify(out));
