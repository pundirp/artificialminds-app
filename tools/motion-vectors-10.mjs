// Vectors for CardKeys.greeting: the website's LENS numbers and functions from the mock's cardfx.js, unchanged,
// with card10's pose() arithmetic restated as numbers. Usage: node tools/motion-vectors-10.mjs > .../greeting-vectors.json
import fs from 'fs';
const src = fs.readFileSync('/home/claude/am-mock/app/cardfx.js', 'utf8');
const pick = (a, b) => src.slice(src.indexOf(a), src.indexOf(b));
const code = pick('  var LENS_CROP', '  function card10(');
const L = new Function(code + '; return { LENS, lensBump, lensFade };')();
const { LENS, lensBump, lensFade } = L;
const D = LENS.gesture, specD = D * LENS.specLen;
const capAt = Math.max(0, -LENS.offset), specAt = Math.max(0, LENS.offset);
const total = Math.max(capAt + D, specAt + specD), cycle = total + LENS.rest, edge = 0.06 * Math.min(D, specD);
function pose(clock) {
  let t = clock - LENS.first;
  if (t < 0) return null;
  t = t % cycle;
  if (!(t > 0 && t < total)) return null;
  const uc = (t - capAt) / D, us = (t - specAt) / specD, cl = Math.min(1, Math.max(0, uc));
  return { layer: Math.min(1, t / edge, (total - t) / edge), cap: -LENS.capAngle * lensBump(uc), spec: LENS.specAngle * lensBump(us),
    specPatch: Math.min(1, 4 * lensBump(us)), glass: LENS.glint * lensFade(uc), bandX: -140 + 280 * cl,
    viewfinder: LENS.vfGlint * lensFade(uc), viewfinderBandX: -280 + 560 * cl };
}
console.log(JSON.stringify([0.1, 0.5, 1.2, 2.0, 2.9, 3.4, 4.0, 7.0, 9.1, 15.3].map(t => ({ t, p: pose(t) }))));
