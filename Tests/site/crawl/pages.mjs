// What the walk must be told about a page: words to type, whole games to play, and what is left alone, with the reason.
// `skip`: a pattern of names, and why. With `few` the first ones of a kind are used and the rest are not.
import fs from 'node:fs';
import * as check from './checks.mjs';

// The bar, the menu and the share card are written into every page by one script, and the site's publish script proves that all are
// alike. So they are walked on three pages: the front page, an essay and an experiment.
export const SHARED = /^((#am-mini|#share-panel) |(button|link) "(Menu|Close menu|Share this (page|article)|Artificial Minds, home|Search the site)")/;
export const THREE = ['index.html', 'lora-fine-tuning/same-camera-new-lens.html', 'can-artificial-minds-feel/c05-grammar-trap.html'];

const ALWAYS = [
  { what: '^link "Skip to ', why: 'it shows for a reader with a keyboard alone: site-focus looks at it' },
];
const LONG = 'I read the essay twice, on a train and then at home, and one thing stayed with me: the part about the toddler. ' .repeat(9) + 'That was the end of my long message.';
// The message form: the Worker is played here, and what would leave is written down. Nothing leaves.
const worker = async (w) => {
  const action = await w.p.evaluate(() => document.getElementById('msg')?.action || ''); if (!/^https:/.test(action)) return;
  await w.p.route((u) => u.href.startsWith(new URL(action).origin), async (route) => {
    const q = route.request(), open = { 'access-control-allow-origin': '*', 'access-control-allow-headers': 'content-type', 'access-control-allow-methods': 'POST' };
    if (q.method() === 'OPTIONS') return route.fulfill({ status: 204, headers: open });
    const b = q.postDataJSON() || {}; (w.sent ||= []).push(`the form: ${Object.entries(b).map(([k, v]) => `${k} ${typeof v === 'string' && v.length > 60 ? `"${v.slice(0, 30)}\u2026${v.slice(-20)}" of ${v.length} letters` : JSON.stringify(v)}`).join(', ')}`);
    return route.fulfill({ status: 200, headers: open, contentType: 'application/json', body: '{"ok":true}' });
  });
};
const FEEL = 'can-artificial-minds-feel/';
const HINTS = {
  'site-map/site-map.html': { check: check.search, type: { '*': ['toddler', 'watermark', 'Klara', 'Ohio', 'zzqx', '10', 'LoRA', 'sure'] }, skip: [{ what: '^#(map|ams-g\\d+) link ', few: 9, why: 'one more line of the search: its words and its address stand under the word that was typed, and site-landings opens the address' }] },
  '404.html': { check: check.search, type: { '*': ['toddler', 'zzqx', 'sure'] }, skip: [{ what: '^#(map|ams-g\\d+|am-search) link ', few: 9, why: 'one more line of the search: its words and its address stand under the word that was typed, and site-landings opens the address' }] },
  'about/about.html': { ticks: ['#globe svg.mark drawing'], check: check.form, stub: worker, type: { 'f-email': ['reader@example', 'reader@example.com'], 'f-phone': ['12ab', '5550', '2025550143'], 'f-message': ['Hello', LONG] }, skip: [{ what: 'field "(Website|f-website|Leave)', why: 'the hidden trap for machines that fill in every field: no reader sees it' }],
    games: [{ name: 'a message is sent', steps: [{ type: '#f-email', words: 'reader@example.com' }, { choose: '#f-country', cc: 'DE' }, { type: '#f-phone', words: '3012345678' }, { type: '#f-message', words: LONG }, { wait: 6000 }, '#f-send'] },
      { name: 'a message with no telephone, and the box ticked', steps: [{ type: '#f-email', words: 'reader@example.com' }, { type: '#f-message', words: 'Hello there.\nTwo lines.' }, { press: '#f-public' }, { wait: 6000 }, '#f-send'] }] },
};
HINTS['AI-future-canon/ai-future-canon.html'] = { check: check.canon, skip: [{ what: '^#modal thing "modalBackdrop"|^thing "modalBackdrop"', why: 'the open book lies in a layer above it, so a press beside the book falls on that layer: the walk makes that press' }] };
const answers = (f) => Array.from({ length: 10 }, (_, i) => [`#grid .card:nth-of-type(${i + 1}) .choice[data-choice=${f(i)}]`]);
HINTS[FEEL + 'c03-two-reports.html'] = { check: check.reports, noPairs: ['^#grid '], games: [
  { name: 'every sentence is called human', steps: [...answers(() => 'person'), '#revealBtn', '#revealBtn'] },
  { name: 'every sentence is called machine', steps: [...answers(() => 'machine'), '#revealBtn'] },
  { name: 'answers in turn', steps: [...answers((i) => i % 2 ? 'person' : 'machine'), ...answers((i) => i % 3 ? 'person' : 'machine').slice(0, 4), '#revealBtn'] }] };
HINTS[FEEL + 'c05-grammar-trap.html'] = { check: check.grammar };
HINTS[FEEL + 'c01-mirror-search.html'] = { check: check.mirror, type: { rep: ['only more looking, and then a second look that found the looking itself'] }, enter: true };
HINTS[FEEL + 'c09-stitched-movie.html'] = { check: check.movie, games: [{ name: 'the shelf is looked for', steps: ['#fStart', { press: '#scene', at: [.9, .9] }, { press: '#scene', at: [.2, .65] }, { press: '#scene', at: [.2, .26] }] }] };
HINTS['artificial-mind-of-your-own/a-talking-machine-of-your-own.html'] = { check: check.clipping };
HINTS['stillpoint/collection.html'] = { check: check.gallery, unmet: /^#po label/ };                // the address in a field of its own: for a browser that refuses to copy
HINTS['artificial-minds-and-the-law/artificial-minds-and-the-law.html'] = { check: check.law, once: /^#fig-map thing /, skip: [{ what: '^#fig-map thing ', few: 3, touch: true, why: 'one more shape of the map: the computer presses each, and the key under the map has every state for a finger' }] };       // a small state beside another: a second press may fall on either
HINTS[FEEL + 'c08-where-light-begins.html'] = { check: check.light };
HINTS['did-ai-write-this/a-likely-story.html'] = { check: check.story };
HINTS['feeding-an-ai-agent-the-facts/your-order-is-on-the-truck.html'] = { check: check.weights };
HINTS['index.html'] = { check: check.home };
// The numbers of the stats page are new every day. The walk gives the page one fixed file of numbers, so that its drawing and its
// sentences can be compared; site-stats-figures looks at the numbers of the day.
const NUMBERS = fs.readFileSync(new URL('stats-data.json', import.meta.url), 'utf8');
HINTS['stats/stats.html'] = { before: async (w) => { await w.t.context.route('**/stats/data.json*', (route) => route.fulfill({ status: 200, contentType: 'application/json', body: NUMBERS })); } };
// The same thing said in two ways: which one shows hangs on the width of the machine's letters.
const ALIKE = [[/hint "Search( Artificial Minds)?"/, 'hint "Search"']];
export function hintsFor(page) { const h = HINTS[page] || {}; return { ...h, alike: ALIKE, skip: [...ALWAYS, ...(THREE.includes(page) ? [] : [{ what: SHARED.source, why: `the same on every page: it is walked on ${THREE.length} of them` }]), ...(h.skip || [])], type: h.type || {} }; }
