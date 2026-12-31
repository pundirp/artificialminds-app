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
const five = (rule) => Object.assign(async (w, o) => [...(await rule(w, o) || []), ...await check.awake(w)], { parts: rule.parts });
// The five experiments are played to their last screens. What shows there, and in the lists on the way, no press on the first screen brings out.
const eight = (f) => ['#start', ...Array.from({ length: 8 }, (_, i) => [[`#pair [data-g=${f(i)}]`], '#next']).flat()], out = [1, 2, 3, 4].map((n) => [`#rows .row:nth-child(${n}) .tile`]), PART = '[id^=apx2-] [aria-expanded]';
HINTS[FEEL + 'c01-mirror-search.html'] = { check: five(check.mirror), type: { line: ['only more looking, and then a second look that found the looking itself'] }, games: [
  { name: 'a line is written, and an answer is changed on the last screen', steps: ['#first button', ...['no', 'yes', 'unsure', 'chest', 'no', 'thought'].map((k) => [`.step.on [data-a=${k}]`]), { type: '#line', words: 'only more looking' }, '#on', [PART], ['#rows tr:nth-child(3) button'], ['.step.on [data-a=no]'], '#over'] }] };
HINTS[FEEL + 'c03-two-reports.html'] = { check: five(check.reports), skip: [{ what: '^#guesses button ', why: 'its name has the guess in it, and each guess gives another name. A game goes back to the first card by its row, guesses anew and goes on' }, { what: '^#stage button "(peek|Show author|Hide author)"', why: 'nobody sees it: it is for the keyboard and a screen reader, and site-experiments presses it with a key' }], games: [
  { name: 'every card is called human', steps: [...eight(() => 'human'), '#over'] },
  { name: 'guesses in turn, and the first card is looked at again', steps: [...eight((i) => i % 2 ? 'human' : 'machine').slice(0, 7), ['#guesses li:nth-child(1) button'], { tap: '#stage .card:not([hidden]):not(.unseen)' }, ['#pair [data-g=human]'], '#next', ...eight((i) => i % 2 ? 'human' : 'machine').slice(7), ['#pile-human button'], ['#pile-machine button']] }] };
HINTS[FEEL + 'c05-grammar-trap.html'] = { check: five(check.grammar), games: [{ name: 'all four words are taken out', steps: [...out, '#back', ...out, '#on', '#over'] }] };
HINTS[FEEL + 'c08-where-light-begins.html'] = { check: five(check.light), handle: { black: '#black .knob', red: '#red .knob' }, noTrack: ['black', 'red'], skip: [{ what: '^#after link |^link "Back to the essay, Can', why: 'it stands on the last screen, which shows once both lines were moved. Two games go there, and site-links and site-link-words follow the link' }], games: [
  { name: 'artificial minds above the line', steps: [{ key: 'ArrowDown', on: '#black', times: 5 }, { key: 'ArrowUp', on: '#red', times: 7 }, '#go', [PART], '#over'] },
  { name: 'both lines at one place', steps: [{ key: 'End', on: '#black', times: 1 }, { key: 'End', on: '#red', times: 1 }, '#go'] }] };
HINTS[FEEL + 'c09-stitched-movie.html'] = { check: five(check.movie), skip: [{ what: '^#(strips|part2) ', why: 'the second part comes after three pictures: a game goes there, presses a strip and then the button for all' }], games: [
  { name: 'both parts to the end', steps: ['#start', { press: '#pic', at: [.95, .05] }, ['#acts .hint'], ['#acts .show'], '#next', ['#acts .show'], '#next', ['#acts .show'], '#next', ['.strip:nth-child(1) .track'], ['.strip:nth-child(1) .track'], ['.strip:nth-child(3) .track'], '#gaps', '#gaps', '#next', '#over'] }] };
HINTS['artificial-mind-of-your-own/a-talking-machine-of-your-own.html'] = { check: check.clipping };
HINTS['stillpoint/collection.html'] = { check: check.gallery, unmet: /^#po label/ };                // the address in a field of its own: for a browser that refuses to copy
HINTS['artificial-minds-and-the-law/artificial-minds-and-the-law.html'] = { check: check.law, once: /^#fig-map thing /, skip: [{ what: '^#fig-map thing ', few: 3, touch: true, why: 'one more shape of the map: the computer presses each, and the key under the map has every state for a finger' }] };       // a small state beside another: a second press may fall on either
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
