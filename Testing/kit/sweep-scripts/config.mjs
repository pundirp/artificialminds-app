// Pages the app opens in its reader (Starter/app.json at 253ceab + LinkRouter.readerPages) and the geometry it gives them.
const S = 'https://artificial-minds.org/';
export const PAGES = [
  ['2a', 'essay', 'can-artificial-minds-feel/can-artificial-minds-feel.html', 4],
  ['2b', 'essay', 'artificial-minds-and-the-law/artificial-minds-and-the-law.html', 9],
  ['3', 'essay', 'why-so-much-data/who-learns-faster-a-toddler-or-a-chatbot.html', 9],
  ['4', 'essay', 'did-ai-write-this/a-likely-story.html', 10],
  ['5', 'essay', 'artificial-mind-of-your-own/a-talking-machine-of-your-own.html', 8],
  ['6a', 'essay', 'A-Salon-of-Witnesses/who-killed-aldous-finch.html', 7],
  ['6b', 'essay', 'A-Salon-of-Witnesses/how-attention-works-in-a-transformer.html', 10],
  ['7', 'essay', 'AI-future-canon/ai-future-canon.html', 3],
  ['8', 'essay', 'feeding-an-ai-agent-the-facts/your-order-is-on-the-truck.html', 14],
  ['9', 'essay', 'folding-a-protein-folding-a-shirt/folding-a-protein-folding-a-shirt.html', 20],
  ['10', 'essay', 'lora-fine-tuning/same-camera-new-lens.html', 11],
  ['about', 'page', 'about/about.html', -1],
  ['privacy', 'page', 'privacy/privacy.html', -1],
  ['mirror-search', 'experiment', 'can-artificial-minds-feel/c01-mirror-search.html', 0],
  ['human-or-machine', 'experiment', 'can-artificial-minds-feel/c03-two-reports.html', 0],
  ['grammar-trap', 'experiment', 'can-artificial-minds-feel/c05-grammar-trap.html', 0],
  ['stitched-movie', 'experiment', 'can-artificial-minds-feel/c09-stitched-movie.html', 0],
  ['where-the-light-begins', 'experiment', 'can-artificial-minds-feel/c08-where-light-begins.html', 0],
].map(([id, kind, path, chapters]) => ({ id, kind, path, url: S + path, chapters }));

// w x h: the web view's own size in points. top: the bar's bottom (barTop); bottom: bottomInset + 16 (ReaderView).
// sitting-13: iPad bar bottom 86 (the engineer's trace, run 48699436712; was 74 in sweep 1). phones: status bar + a 54-point bar (the code's own figure: 116 on a 62-point status bar); landscape: no status bar,
// the side safe areas narrow the web view (ignoresSafeArea is vertical only); iPad: 24 + 50.
// col: the iPad's Contents column (30 % of the window, 240..320) stands beside the reader, open by default.
export const DEVICES = [
  ['p320', 'phone', 320, 568, 74, 16, 'iPhone SE (1st) / 320 portrait'],
  ['p375', 'phone', 375, 667, 74, 16, 'iPhone SE 375 portrait'],
  ['p390', 'phone', 390, 844, 101, 50, 'iPhone 390 portrait'],
  ['p393', 'phone', 393, 852, 113, 50, 'iPhone 393 portrait'],
  ['p402', 'phone', 402, 874, 116, 50, 'iPhone 402 portrait'],
  ['p430', 'phone', 430, 932, 113, 50, 'iPhone 430 portrait'],
  ['p440', 'phone', 440, 956, 116, 50, 'iPhone 440 portrait'],
  ['l568', 'phone', 568, 320, 44, 16, '320 landscape (568)'],
  ['l667', 'phone', 667, 375, 44, 16, '375 landscape (667)'],
  ['l844', 'phone', 750, 390, 44, 37, '390 landscape (844 - 2x47)'],
  ['l852', 'phone', 734, 393, 44, 37, '393 landscape (852 - 2x59)'],
  ['l874', 'phone', 750, 402, 44, 37, '402 landscape (874 - 2x62)'],
  ['l932', 'phone', 814, 430, 44, 37, '430 landscape (932 - 2x59)'],
  ['l956', 'phone', 832, 440, 44, 37, '440 landscape (956 - 2x62)'],
  ['duoC', 'phone', 382, 620, 54, 16, 'Duo closed 382x620 (repo figure)'],
  ['duoCL', 'phone', 620, 382, 44, 16, 'Duo closed turned 620x382'],
  ['foldP', 'phone', 700, 800, 78, 36, 'Fold inner ~700x800 (assumed)'],
  ['foldL', 'phone', 800, 700, 78, 36, 'Fold inner ~800x700 (assumed)'],
  ['i744', 'ipad', 744, 1133, 86, 36, 'iPad mini portrait, no column'],
  ['i820', 'ipad', 820, 1180, 86, 36, 'iPad Air portrait, no column'],
  ['i1024', 'ipad', 1024, 1366, 86, 36, 'iPad Pro 13 portrait, no column'],
  ['i1133', 'ipad', 1133, 744, 86, 36, 'iPad mini landscape, no column'],
  ['i1180', 'ipad', 1180, 820, 86, 36, 'iPad Air landscape, no column'],
  ['i1366', 'ipad', 1366, 1024, 86, 36, 'iPad Pro 13 landscape, no column'],
  ['c744', 'ipad', 504, 1133, 86, 36, 'iPad mini portrait beside Contents (240)', 240],
  ['c820', 'ipad', 574, 1180, 86, 36, 'iPad Air portrait beside Contents (246)', 246],
  ['c1024', 'ipad', 717, 1366, 86, 36, 'iPad Pro 13 portrait beside Contents (307)', 307],
  ['c1133', 'ipad', 813, 744, 86, 36, 'iPad mini landscape beside Contents (320)', 320],
  ['c1180', 'ipad', 860, 820, 86, 36, 'iPad Air landscape beside Contents (320)', 320],
  ['c1366', 'ipad', 1046, 1024, 86, 36, 'iPad Pro 13 landscape beside Contents (320)', 320],
  ['m320', 'ipad', 320, 1000, 86, 36, 'iPad multitasking 320'],
  ['m375', 'ipad', 375, 1000, 86, 36, 'iPad multitasking 375'],
  ['m507', 'ipad', 507, 1000, 86, 36, 'iPad multitasking 507'],
  ['m678', 'ipad', 678, 1000, 86, 36, 'iPad multitasking 678'],
].map(([id, kind, w, h, top, bottom, label, col]) => ({ id, kind, w, h, top, bottom, label, col: col || 0 }));

// Text: model.textFactor = min(textStep * DynamicType(body/17), textCeiling); textStep >= 1; textCeiling 1.35 (no piece sets textMax).
export const TEXT = [
  ['xs', 14 / 17, 'Dynamic Type xSmall (smallest)'],
  ['d', 1, 'default (Large)'],
  ['xxxl', 1.35, 'xxxLarge 23/17 = 1.353, clamped to 1.35'],
  // AX5 (53/17 = 3.1) and the app's own Larger (textStep up to 2.0) are both clamped to 1.35: same as xxxl.
].map(([id, f, label]) => ({ id, f, label }));
