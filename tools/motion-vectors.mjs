// Vectors for CardMotion: the website's handPose, taken from the mock's cardfx.js as text and run unchanged.
// Usage: node tools/motion-vectors.mjs > AMCore/Tests/AMCoreTests/Fixtures/motion-vectors.json
import fs from 'fs';
const src = fs.readFileSync('/home/claude/am-mock/app/cardfx.js', 'utf8');
const pick = (a, b) => src.slice(src.indexOf(a), src.indexOf(b));
const code = pick('  function bezier(', '  /* ---------- the shared frame loop') + pick('  var HAND = {', '  function handCss(');
const f = new Function(code + '; return { handPose, easeInOut };')();
const out = { hand: [] };
for (const t of [0, 0.4, 1.1, 2.9, 3.31, 7.5, 14.0, 14.4, 20.3, 28.7, 31.2]) out.hand.push({ t, ...f.handPose(t) });
console.log(JSON.stringify(out));
