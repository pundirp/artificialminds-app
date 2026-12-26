// Cross-checks that need no recording: what a page shows after a press against what the site's own files say it must show. A
// fault that stood on the site on the day it was recorded is found here. Each gives a list of what is wrong, in a reader's words.
import { plain } from '../lib/site.mjs';
import { FIXED } from '../files-more.mjs';
import { fits } from './words.mjs';

const touched = (r, re) => (r.lines || []).some((l) => re.test(l.replace(/^after [\d.]+ seconds: /, '')));
const flat = (x) => plain(String(x ?? '')).replaceAll('\u2014', '-');

// ---- the open book against canon-data.json: every word and number
const canonData = (w) => w.t.site.canonData ||= (() => { const d = JSON.parse(w.t.site.text('AI-future-canon/canon-data.json')); return Object.fromEntries([...d.fiction.map((b, i) => ['f' + i, b]), ...d.nonfiction.map((b, i) => ['n' + i, b]), ...d.rest.map((b, i) => ['r' + i, b])].map(([k, b]) => [flat(b.title), { ...b, id: k }])); })();
export async function canon(w, { what, r }) {
  if (!touched(r, /^#modal/) || touched(r, /^gone: #modalTitle/)) return;
  const is = await w.in(() => { const t = (q) => [...document.querySelectorAll(q)].filter((e) => e.checkVisibility()).map((e) => e.textContent.replace(/\s+/g, ' ').trim()); return { title: t('#modalTitle')[0], by: t('#modalByline')[0], shelf: t('#modalShelf')[0], story: t('#modalSynopsis')[0], power: t('#mPPv')[0], prep: t('#mPrepv')[0], bars: ['mPP', 'mPrep'].map((i) => parseFloat(document.getElementById(i).style.width)), preds: t('#modalPreds li'), reviews: t('#modalReviews .review p'), from: t('#modalReviews .review cite'), elders: t('#modalVerdicts .verdict p'), buy: document.getElementById('modalBuy').href, asked: window.siteAsked }; });
  if (!is.title) return;
  const { t } = w, b = canonData(w)[flat(is.title)], own = Object.values(t.facts.books).find((x) => t.same(x.title, is.title)), bad = [];
  if (!b || !own) return [`the open book is called "${is.title}", and the site's data has no such book`];
  // The card that was pressed and the book that opens.
  const asked = /Open details for (.+?)"(?:,|$)/.exec(what)?.[1]; if (asked && !t.starts(flat(is.title), asked.slice(0, 40))) bad.push(`"${asked}" was pressed and "${is.title}" opens`);
  const say = (part, ok, shown, right) => { if (!ok) bad.push(`its ${part} is "${String(shown).slice(0, 70)}", and the site's data has "${String(right).slice(0, 70)}"`); };
  say('author', t.same(is.by.replace(/^by /, ''), b.author), is.by, b.author);
  say('year and kind', is.shelf.includes(String(b.year)) && is.shelf.toLowerCase().split(/\W+/).includes(b.kind), is.shelf, `${b.kind}, ${b.year}`);
  say('story', t.same(is.story, flat(b.synopsis)) || t.starts(is.story, own.story), is.story, b.synopsis);
  say('predictive power', is.power === b.predictive_power + '%' && Math.round(is.bars[0]) === b.predictive_power, `${is.power}, drawn ${is.bars[0]}`, b.predictive_power + '%');
  say('preparation', is.prep === b.preparation_value + '%' && Math.round(is.bars[1]) === b.preparation_value, `${is.prep}, drawn ${is.bars[1]}`, b.preparation_value + '%');
  const texts = (l) => l.map((x) => typeof x === 'string' ? x : x.q ?? x.quote ?? x.text ?? x.verdict ?? x.note ?? Object.values(x).filter((v) => typeof v === 'string').sort((p, q) => q.length - p.length)[0]);
  const near = (a, x) => { const f = (s) => new Set(flat(s).toLowerCase().match(/[\p{L}\p{N}]{3,}/gu)), p = f(a), q = f(x); return [...p].filter((v) => q.has(v)).length / Math.max(1, Math.min(p.size, q.size)); };
  for (const [part, shown, right] of [['list of predictions', is.preds, texts(b.key_predictions)], ['praise', is.reviews, texts(b.reviews)], ['words of the elders', is.elders, texts(b.elder_verdicts)]]) {
    if (shown.length !== right.length) { bad.push(`its ${part} has ${shown.length} entries, and the site's data ${right.length}`); continue; }
    const i = shown.findIndex((x, i) => near(x, right[i]) < .5); if (i >= 0) bad.push(`its ${part} reads "${shown[i].slice(0, 70)}", and the site's data has "${flat(right[i]).slice(0, 70)}"`);
  }
  if (!new RegExp(`/dp/${own.buy}\\b`).test(is.buy)) bad.push(`its way to buy is ${is.buy}, and the site's list has ${own.buy}`);
  return bad.map((x) => `the open book "${is.title}": ${x}`);
}

// ---- the large picture against the gallery's list
export async function gallery(w, { what, r }) {
  if (!touched(r, /^#(bcap|bimg|bf|read|said|measure)/) || touched(r, /^gone: #bcap/)) return;
  const is = await w.in(() => { if (!document.getElementById('box').classList.contains('open')) return null; const i = document.getElementById('bimg'), bf = document.getElementById('bf'); return { id: location.hash.slice(1), name: document.querySelector('#bcap .nm').textContent, note: document.getElementById('bnote').textContent, file: decodeURI(i.currentSrc || i.src), whole: decodeURI(i.src), alt: i.alt, number: +document.getElementById('measure').getAttribute('aria-valuenow'), artist: bf.getAttribute('data-artist'), tip: document.getElementById('gttl').textContent, read: document.getElementById('read')?.innerText.replace(/\s+/g, ' ').trim() }; });
  if (!is) return;
  const { t } = w, ids = Object.keys(t.facts.pictures), id = ids[is.number - 1], p = t.facts.pictures[id], bad = [];
  if (!p) return [`the ruler says picture ${is.number}, and there are ${ids.length}`];
  // Its note and its maker show at a press on a small sign: here they are written down for each picture, so that a change is told.
  if (w.write && !(w.pictures ||= new Set()).has(id)) { w.pictures.add(id); w.write(`what stands with "${p.title}"`, [`note "${is.note}"`, `made by ${is.artist}`]); }
  const own = p.file.replace(/\.\w+$/, '');
  if (!t.same(is.name, `"${p.title}"`)) bad.push(`it is called ${is.name}`);
  if (/its track pressed at \d+%$/.test(what) && is.tip && !t.same(is.tip, p.title)) bad.push(`the ruler called it "${is.tip}"`);
  if (!t.same(is.note, p.note)) bad.push(`its note reads "${is.note.slice(0, 60)}"`);
  if (!is.file.replace(/-\d+w(?=\.\w+$)/, '').replace(/\.\w+$/, '').endsWith(own)) bad.push(`the file ${is.file.split('/').pop()} shows, and its own is ${p.file}`);
  if (!is.whole.endsWith('/' + p.file)) bad.push(`its whole picture is ${is.whole.split('/').pop()}`);
  if (!t.same(is.alt, p.title)) bad.push(`a screen reader says "${is.alt}"`);
  if (is.artist && !t.same(is.artist, p.artist)) bad.push(`it carries the name ${is.artist}, and ${p.artist} made it`);
  if (is.read && /^\d+ of \d+$/.test(is.read) && is.read !== `${is.number} of ${ids.length}`) bad.push(`the number under it reads "${is.read}"`);
  if (is.id && ids.includes(is.id) && is.id !== id) bad.push(`the address names #${is.id}`);
  const asked = /^#gallery button "(.+), [^,]+"$/.exec(what)?.[1]; if (asked && !t.starts(p.title, asked.slice(0, 45))) bad.push(`"${asked}" was pressed`);
  // Pointed at on the ruler: the name that shows is that of the picture with the number beside it.
  return bad.map((x) => `picture ${is.number}, "${p.title}" by ${p.artist}: ${x}`);
}

// ---- the state that shows against the list of all fifty
export async function law(w, { what, r }) {
  if (!touched(r, /^#fm-(read|sheet)/)) return;
  const is = await w.in(() => ['#fm-sheet', '#fm-read .fm-s.on'].map((q) => document.querySelector(q)).filter((b) => b && b.checkVisibility() && b.querySelector('.fm-name')).map((b) => ({ name: b.querySelector('.fm-name').textContent, group: b.querySelector('.fm-cat').textContent, stories: [...b.querySelectorAll('.fm-pt')].map((e) => e.textContent), colour: b.querySelector('.fm-sw')?.getAttribute('class') || '' }))[0]);
  if (!is) return;
  const { t } = w, s = Object.values(t.facts.states).find((x) => t.same(x.name, is.name)), bad = [];
  if (!s) return [`the map tells of "${is.name}", and the list has no such state`];
  const asked = / (?:thing|button) "([^"]+)"(?:, p\w+ [^:]*)?$/.exec(what)?.[1], other = asked && !t.same(asked, is.name) && Object.values(t.facts.states).some((x) => t.same(x.name, asked)); if (other) return [`${asked} was asked for, and the story is that of ${is.name}`];
  const group = t.facts.groups[s.group].name.replace(/\.$/, '');
  if (!t.same(is.group, group) || !is.colour.split(' ').includes(s.group)) bad.push(`it stands under "${is.group}", and its group is "${group}"`);
  if (!t.starts(is.stories[0], s.law)) bad.push(`its story about personhood reads "${(is.stories[0] || '').slice(0, 60)}"`);
  if (!t.starts(is.stories[1], s.chatbots)) bad.push(`its story about chatbots reads "${(is.stories[1] || '').slice(0, 60)}"`);
  return bad.map((x) => `${s.name}: ${x}`);
}

// ---- Where the Light Begins: both answers worked out from the two places
export async function light(w, { what, r }) {
  if (what === 'the page opens' || !touched(r, /^#(line|title|body|amark|ptitle|pbody|psource|row|scar)/)) return;
  const { t } = w, is = await w.in(() => { const x = (i) => document.getElementById(i).textContent, a = document.getElementById('amark'), l = document.getElementById('line'); return { line: +l.getAttribute('aria-valuenow'), placed: !!x('title').trim() && document.getElementById('title').checkVisibility(), title: x('title'), body: x('body'), source: x('source'), scar: document.getElementById('scar').hidden ? '' : x('scar'), lit: [...document.querySelectorAll('.cell.inside')].map((e) => +e.dataset.i).sort((a, b) => a - b).join(), mark: a.getAttribute('aria-valuenow') === null ? null : +a.getAttribute('aria-valuenow'), ptitle: x('ptitle'), pbody: x('pbody'), psource: x('psource'), says: a.getAttribute('aria-valuetext') || '', here: [...document.querySelectorAll('li.here[data-g]')].map((e) => +e.dataset.g) }; });
  if (!is.placed) return;
  const L = t.facts.light[is.line], N = t.facts.things, bad = [], words = is.line === 0 ? 'everything is inside' : is.line === 10 ? 'nothing is inside' : `from the ${N[is.line]} up`;
  if (!t.same(is.title, L.title)) bad.push(`the answer is headed "${is.title}"`);
  if (!t.starts(is.body, L.body)) bad.push(`the answer reads "${is.body.slice(0, 70)}"`);
  if (!t.same(is.source, L.source)) bad.push(`its source is "${is.source}"`);
  if (!t.same(is.scar, L.scar) && !(L.scar.length > 150 && t.starts(is.scar, L.scar))) bad.push(`the line about its history reads "${is.scar.slice(0, 60)}"`);
  if (is.lit !== Array.from({ length: 10 }, (_, i) => i).filter((i) => i >= is.line).join()) bad.push(`the things ${is.lit || 'none'} are lit`);
  if (is.here.some((g) => g !== is.line)) bad.push(`the list of old lines lights the line at ${is.here.join()}`);
  if (is.ptitle.trim() && /Artificial minds go/.test(is.says)) {
    const m = is.mark, M = t.facts.marker[m > is.line ? 'inside' : m < is.line ? 'outside' : 'edge'], at = m === 0 ? 'below the stone' : m === 10 ? 'above the adult' : `between the ${N[m - 1]} and the ${N[m]}`;
    if (!t.same(is.ptitle, M.title) || !t.starts(is.pbody, M.body)) bad.push(`with the marker ${at}, its answer is "${is.ptitle}"`);
    if (!t.same(is.psource, `The line: ${words}. The marker: ${at}.`)) bad.push(`the words under the marker are "${is.psource}"`);
  }
  return bad.map((x) => `the red line stands ${words}: ${x}`);
}

// ---- Human or Machine: the score is counted from the marked answers
export async function reports(w, { r }) {
  if (!touched(r, /^(#tally|#score|#grid|#bar|#after)/) && !touched(r, /tally|score/i)) return;
  const { t } = w, is = await w.in(() => ({ cards: [...document.querySelectorAll('#grid .card')].map((c) => ({ pick: c.querySelector('.choice[aria-pressed=true]')?.dataset.choice || c.dataset.guess || '', guess: c.querySelector('.guess')?.textContent.trim() || '', verdict: c.querySelector('.verdict')?.textContent.trim() || '' })), tally: document.getElementById('tally').textContent.trim(), score: document.getElementById('score').checkVisibility() ? document.getElementById('score').textContent.replace(/\s+/g, ' ').trim() : '', after: !!document.querySelector('.front[aria-hidden=true]') }));
  const chosen = is.cards.filter((c) => c.pick).length, right = is.cards.filter((c, i) => c.pick && c.pick === t.facts.sentences[i + 1].writer).length, bad = [];
  if (!is.after) { if (is.tally !== `${chosen} of ${is.cards.length} chosen`) bad.push(`${chosen} sentences are answered, and the bar says "${is.tally}"`); return bad; }
  if (is.score && !is.score.startsWith(`Your score: ${right} of ${chosen}`)) bad.push(`${right} of ${chosen} answers are right, and the page says "${is.score.slice(0, 40)}"`);
  if (/score/.test(is.tally) && is.tally !== `Your score: ${right} of ${chosen}`) bad.push(`${right} of ${chosen} answers are right, and the bar at the foot says "${is.tally}"`);
  is.cards.forEach((c, i) => { const f = t.facts.sentences[i + 1]; if (c.verdict !== (f.writer === 'person' ? 'Human.' : 'Machine.')) bad.push(`the back of sentence ${i + 1} says "${c.verdict}"`); if (c.pick && c.guess && !c.guess.includes(c.pick === 'person' ? 'Human' : 'Machine')) bad.push(`sentence ${i + 1} was answered ${c.pick}, and its back says "${c.guess}"`); });
  return bad;
}

// ---- A Likely Story: the answer to the guess, and Twain's four sentences
export async function story(w, { r }) {
  if (!touched(r, /^#(pick1|sure1|rev1|twain|rev4|twline|ex\d|pangram)/)) return;
  const { t } = w, is = await w.in(() => { const on = (q) => document.querySelector(q + ' button.on'), line = (i) => { const e = document.getElementById(i); return e && e.checkVisibility() ? e.innerText.replace(/\s+/g, ' ').trim() : ''; }; return { p: on('#pick1')?.dataset.p, s: on('#sure1')?.dataset.s, says: line('rev1line'), tw: line('twline'), sent: [...document.querySelectorAll('#twain .sent')].map((e) => [e.getAttribute('aria-pressed') === 'true' || e.classList.contains('pk'), e.classList.contains('tw')]) }; }), bad = [];
  if (is.says && is.p && is.s) {
    const right = FIXED.quiz['the machine wrote'], sure = is.s === 'sure', ok = is.p === right;
    if (!is.says.startsWith(`You picked Passage ${is.p} and said you were ${sure ? 'sure' : 'not sure'}. The machine wrote Passage ${right}, so your pick was ${ok ? 'right' : 'wrong'}.`)) bad.push(`Passage ${is.p} and "${sure ? 'sure' : 'not sure'}" are marked, and the answer reads "${is.says.slice(0, 130)}"`);
  }
  // Pangram's dials: the number is the score that the page keeps for that text, and nothing shows before it was run.
  const dials = await w.in(() => [...document.querySelectorAll('[data-row] .dcol .dial')].map((e) => ({ idle: e.classList.contains('isidle'), num: e.querySelector('.num')?.textContent || '', word: e.querySelector('.cw')?.textContent || '', ai: parseFloat(e.querySelector('.arc.ai')?.getAttribute('stroke-dasharray')) })));
  dials.forEach((d, i) => { const f = t.facts.scores[i + 1]; if (d.idle || !f) return; const n = Math.round(f.word === 'AI' ? f.machine : f.human); if (!d.num.startsWith(String(n)) || !t.same(d.word, f.word) || Math.abs(d.ai - f.machine) > 4) bad.push(`the dial of text ${i + 1} shows ${d.num} ${d.word}, its ring ${d.ai}%, and its score is ${n} ${f.word}, ${f.machine}%`); });
  if (is.tw) is.sent.forEach(([, tw], i) => { if (tw !== (FIXED.twain[i] === 'Mark Twain')) bad.push(`sentence ${i + 1} is marked as ${tw ? "Twain's" : "the model's"}, and ${FIXED.twain[i]} wrote it`); });
  return bad;
}

// ---- the box about weights: the share worked out from the model that is marked
export async function weights(w, { what, r }) {
  if (!touched(r, /^#wk-share/) && what !== 'the page opens') return;
  const { t } = w, is = await w.in(() => { const b = document.querySelector('#wk-share .wk-live button[aria-pressed=true]'); return b && { name: b.textContent.replace(/\s+/g, ' ').trim(), src: document.querySelector('#wk-share .wk-note a')?.getAttribute('href'), pct: document.querySelector('#wk-share .wk-pct').textContent.trim(), note: document.querySelector('#wk-share .wk-note').textContent.replace(/\s+/g, ' ').trim(), side: document.querySelector('.wk-kept').getBoundingClientRect().width / document.querySelector('.wk-sq').getBoundingClientRect().width }; });
  if (!is) return ['no model is marked in the box about weights'];
  const m = t.facts.models[is.name], box = FIXED['weights box']; if (!m) return [`"${is.name}" is not in the figure's own list`];
  const right = (m.weights * box['bits in a number'] / 8) / (m.tokens * box['bytes in a token']) * 100, bad = [];
  if (is.pct !== String(Number(right.toPrecision(2))) + '%') bad.push(`it says ${is.pct}, and its numbers give ${Number(right.toPrecision(2))}%`);
  if (!t.starts(is.note, `${m.full}, ${m.maker}, ${m.date}:`)) bad.push(`the note reads "${is.note.slice(0, 70)}"`);
  if (is.src !== '#src-' + m.src) bad.push(`its source is ${is.src}, and the list has #src-${m.src}`);
  if (Math.abs(Math.sqrt(right / 100) - is.side) > .02) bad.push(`the small square is drawn to ${Math.round(is.side * is.side * 1e4) / 100}%`);
  return bad.map((x) => `the box about weights, ${is.name}: ${x}`);
}

// ---- the search: the number of results, and each title against the page it opens
export async function search(w, { r }) {
  if (!touched(r, /ams-count|ams-g\d|#map|ams-/)) return;
  const is = await w.in(() => ({ n: document.querySelector('.ams-count')?.checkVisibility() ? document.querySelector('.ams-count').textContent : '', groups: [...document.querySelectorAll('.ams-group')].map((g) => ({ lines: g.querySelectorAll('li').length, rest: +(/\d+/.exec(g.querySelector('.ams-more')?.textContent || '')?.[0] || 0) })), links: [...document.querySelectorAll('.ams-group a[href]')].map((a) => [a.textContent.replace(/\s+/g, ' ').trim(), a.getAttribute('href'), a.className]) }));
  const { t } = w, bad = [], count = +(/\d+/.exec(is.n)?.[0] || (/one|1/i.test(is.n) ? 1 : 0));
  const total = is.groups.reduce((s, g) => s + (g.lines + g.rest || 1), 0);
  // A heading that is a result and its first sentence share a line now and then, so a hair is left open.
  if (is.n && total && Math.abs(count - total) > Math.max(1, total * .08) && !is.groups.some((g) => g.lines === 0 && g.rest)) bad.push(`the search says "${is.n}", and ${total} can be counted`);
  const { inside } = await import('../lib/site.mjs');
  for (const [words, href, cls] of is.links) { if (/ams-line/.test(cls)) continue; const to = inside(href.replace(t.base, '/'), t.page), f = to && fits(t.site, { words, to }); if (f && f.best < .5) bad.push(`the search result "${words.slice(0, 60)}" opens "${f.there.slice(0, 60)}"`); }
  return [...new Set(bad)].slice(0, 5);
}

// ---- the form: the code beside the number is the code of the chosen country
export async function form(w, { what, r }) {
  const sent = w.sent?.some((x) => x.startsWith('the form: ')), wrong = await w.in(() => [...document.querySelectorAll('#msg [id^=e-]')].filter((e) => e.checkVisibility() && e.textContent.trim()).map((e) => e.textContent.trim()));
  if (sent && wrong.length) return [`a message left the page while it says "${wrong[0]}"`];
  if (!touched(r, /^#(f-|msg)/)) return;
  const is = await w.in(() => { const s = document.getElementById('f-country'); return s && { list: [...s.options].map((o) => [o.textContent.trim(), o.value]), code: document.getElementById('f-code').textContent.trim(), on: s.selectedOptions[0]?.value }; }); if (!is) return;
  const bad = is.list.filter(([n, v]) => (/\(\+([\d ]+)\)/.exec(n)?.[1] || '').replace(/ /g, '') !== v.replace(/\D/g, '')).slice(0, 3).map(([n, v]) => `the list of countries has "${n}" and gives +${v}`);
  if (is.code !== '+' + is.on) bad.push(`the code beside the number is ${is.code}, and the chosen country has +${is.on}`);
  return bad;
}

// ---- the front page: a card has one title, closed and open, and it is the title of the page it opens
export async function home(w, { r }) {
  if (!touched(r, /^#[bp]-\d/)) return;
  const is = await w.in(() => [...document.querySelectorAll('.col')].map((c, i) => ({ i: i + 1, closed: c.querySelector('.c-title')?.textContent.replace(/\s+/g, ' ').trim(), open: c.querySelector('.title .tt,.title a')?.textContent.replace(/\s+/g, ' ').trim(), on: c.classList.contains('is-open') })));
  // The open card holds its words and shows its drawing.
  const loose = await w.in(() => [...document.querySelectorAll('.col.is-open')].flatMap((c, i) => { const q = c.querySelector('.words'), b = c.getBoundingClientRect(), r = q?.getBoundingClientRect(), n = c.id; return [r && q.checkVisibility({ opacityProperty: true }) && (r.left < b.left - 2 || r.right > b.right + 2 || r.right > innerWidth + 1) && `the words of the open card ${n} run out of it`, [...c.querySelectorAll('.art img')].some((m) => m.checkVisibility() && m.complete && !m.naturalWidth) && `the open card ${n} shows no drawing`].filter(Boolean); }));
  const { t } = w; return loose.concat(is.filter((c) => c.closed && c.open && !t.starts(c.open.replace(/^\d+\s*/, ''), c.closed.slice(0, 18)) && !t.starts(c.closed, c.open.replace(/^\d+\s*/, '').slice(0, 18))).map((c) => `closed, card ${c.i} is called "${c.closed}", and open it is "${c.open}"`));
}

// ---- the Stitched Movie: the blinks, the eye jumps and the time not seen, worked out from the time on the page
export async function movie(w, { what }) {
  // The clock of the search goes on where it stood when the reader paused.
  const look = await w.in(() => (/(\d+):(\d+)/.exec(document.getElementById('fTimer').textContent) || []).slice(1).reduce((n, x) => n * 60 + +x, 0)), had = w.looked; w.looked = look;
  if (/button "Resume"$/.test(what) && look < had) return [`the clock stood at ${had} seconds, and goes on from ${look}`];
  const R = FIXED.movie, t = await w.in(() => ['mTime', 'mBlinks', 'mSacc', 'mLost'].map((i) => document.getElementById(i).textContent.trim())), [m, s] = t[0].split(':').map(Number), secs = m * 60 + s;
  const round = (n) => n < 100 ? Math.round(n) : n < 1000 ? Math.round(n / 10) * 10 : Math.round(n / 100) * 100, lost = parseFloat(t[3]) * (/minute/.test(t[3]) ? 60 : 1);
  // The page may have counted a second further than it shows.
  const near = (a, f, slack) => [secs, secs + 1].some((x) => Math.abs(a - f(x)) <= slack + 1e-6), blinks = (x) => x / 60 * R['blinks in a minute'], jumps = (x) => x * R['eye jumps in a second'];
  if (near(+t[1], (x) => round(blinks(x)), 1) && near(+t[2], (x) => round(jumps(x)), secs < 30 ? 3 : 10) && near(lost, (x) => blinks(x) * R['seconds of a blink'] + jumps(x) * R['seconds of an eye jump'], /minute/.test(t[3]) ? 3.1 : 1)) return;
  return [`after ${t[0]} on the page it counts ${t[1]} blinks, ${t[2]} eye jumps and ${t[3]} not seen, and the rates give ${round(blinks(secs))}, ${round(jumps(secs))} and ${Math.round(blinks(secs) * R['seconds of a blink'] + jumps(secs) * R['seconds of an eye jump'])} seconds`];
}
// ---- the old newspaper page opens at its full size
export async function clipping(w) {
  const small = await w.in(() => { const b = document.getElementById('clip-box'); if (!b || !b.checkVisibility()) return 0; const s = b.querySelector('.clip-box-scroll'), i = s.querySelector('img'); return i.complete && (i.naturalWidth < 2000 || s.scrollWidth <= s.clientWidth) ? i.naturalWidth || 1 : 0; });
  if (small) return [`the old newspaper page opens ${small} points wide and not at its full size`];
}
// ---- Mirror Search: the report that is filed is the one that was written
export async function mirror(w, { what }) {
  const typed = /, "([^"]+)"(?: \(\d+ letters\))? typed$/.exec(what)?.[1]; if (typed) w.typed = typed; if (!w.typed || !/, then key Enter$/.test(what)) return;
  const is = await w.in(() => document.getElementById('yourstext').textContent); if (!is.includes(w.typed.slice(0, 40))) return [`"${w.typed}" was written, and the report reads "${is.slice(0, 60)}"`];
}
// ---- the Grammar Trap: the word that was lifted is the last in the tray
export async function grammar(w, { what }) {
  const word = /button "Lift the subject: ([^"]+)"$/.exec(what)?.[1], is = word && await w.in(() => [...document.querySelectorAll('.tray-item')].at(-1)?.textContent); if (word && is !== word) return [`"${word}" was lifted, and "${is}" lies in the tray`];
}
