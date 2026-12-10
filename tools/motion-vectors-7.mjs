// Vectors for CardKeys.footAngle: the website's readerAngle from the mock's cardfx.js, unchanged, with its
// clock started at 0.85 s as the card does. Usage: node tools/motion-vectors-7.mjs > .../Fixtures/foot-vectors.json
import fs from 'fs';
const src = fs.readFileSync('/home/claude/am-mock/app/cardfx.js', 'utf8');
const pick = (a, b) => src.slice(src.indexOf(a), src.indexOf(b));
const code = pick('  function bezier(', '  /* ---------- the shared frame loop') + pick('  var READER_CROP', '  function card7(');
const f = new Function(code + '; return { readerAngle };')();
console.log(JSON.stringify([0, 0.3, 0.9, 1.7, 2.6, 4.1, 9.99].map(t => ({ t, a: f.readerAngle(t + 0.85) }))));
