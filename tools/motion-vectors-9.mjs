// Vectors for CardKeys.shakeAngles: card 9's angles() from the mock's cardfx.js, unchanged.
// Usage: node tools/motion-vectors-9.mjs > AMCore/Tests/AMCoreTests/Fixtures/shake-vectors.json
import fs from 'fs';
const src = fs.readFileSync('/home/claude/am-mock/app/cardfx.js', 'utf8');
const pick = (a, b) => src.slice(src.indexOf(a), src.indexOf(b));
const code = pick('    var A = 0.3,', '    var VS = "attribute');
const f = new Function('document', code + '; return { angles, finished };')({ hidden: false });
let end = 0; while (!f.finished(end)) end += 1 / 240;
console.log(JSON.stringify({ end, v: [0, 0.01, 0.05, 0.1, 0.3, 0.7, 1.5, 2.4].map(t => ({ t, th: f.angles(t)[0], ph: f.angles(t)[1] })) }));
