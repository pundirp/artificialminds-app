// Vectors for Gust: the website's card8 signals from the mock's cardfx.js, unchanged, stepped 90 frames of 1/60 s
// after the 20-second warm-up, as card8's build() and tick do. Usage: node tools/motion-vectors-8.mjs > .../gust-vectors.json
import fs from 'fs';
const src = fs.readFileSync('/home/claude/am-mock/app/cardfx.js', 'utf8');
const a = src.indexOf('    var W = 1371, H = 1021'), b = src.indexOf("    var VS = 'attribute");
const state = src.slice(src.indexOf('      var tau = 0, bt = 0, age = 0;'), src.indexOf('      function draw() {'));
const code = src.slice(a, b) + state.replace(/^      /gm, '') +
  `; tau = 20; for (var i = 0; i < 240 * 20; i++) { var tt = i * STEP; stepOsc(VAN, tt, STEP); stepOsc(AWN, tt, STEP); stepOsc(APR, tt, STEP); }
  updateState(); var out = [];
  for (var k = 1; k <= 90; k++) { advance(1 / 60); if (k % 15 === 0) out.push(Object.assign({ frame: k }, S)); }
  return out;`;
console.log(JSON.stringify(new Function(code)()));
