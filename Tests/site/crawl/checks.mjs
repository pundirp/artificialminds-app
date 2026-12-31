// Cross-checks that need no recording: what a page shows after a press against what the site's own files say it must show. A
// fault that stood on the site on the day it was recorded is found here. Each gives a list of what is wrong, in a reader's words.
import { plain } from '../lib/site.mjs';
import { FIXED } from '../files-more.mjs';
import { fits } from './words.mjs';

const touched = (r, re) => (r.lines || []).some((l) => re.test(l.replace(/^after [\d.]+ seconds: /, '')));
// A rule that finds nothing says nothing, so each notes the parts of the page that it met. Those named under it must all be met on one walk.
const met = (w, part) => { (w.saw ||= new Set()).add(part); };
const flat = (x) => plain(String(x ?? '')).replaceAll('\u2014', '-');

// ---- the open book against canon-data.json: every word and number
const canonData = (w) => w.t.site.canonData ||= (() => { const d = JSON.parse(w.t.site.text('AI-future-canon/canon-data.json')); return Object.fromEntries([...d.fiction.map((b, i) => ['f' + i, b]), ...d.nonfiction.map((b, i) => ['n' + i, b]), ...d.rest.map((b, i) => ['r' + i, b])].map(([k, b]) => [flat(b.title), { ...b, id: k }])); })();
export async function canon(w, { what, r }) {
  if (!touched(r, /^#modal/) || touched(r, /^gone: #modalTitle/)) return;
  const is = await w.in(() => { const t = (q) => [...document.querySelectorAll(q)].filter((e) => e.checkVisibility()).map((e) => e.textContent.replace(/\s+/g, ' ').trim()); return { title: t('#modalTitle')[0], by: t('#modalByline')[0], shelf: t('#modalShelf')[0], story: t('#modalSynopsis')[0], power: t('#mPPv')[0], prep: t('#mPrepv')[0], bars: ['mPP', 'mPrep'].map((i) => parseFloat(document.getElementById(i).style.width)), preds: t('#modalPreds li'), reviews: t('#modalReviews .review p'), from: t('#modalReviews .review cite'), elders: t('#modalVerdicts .verdict p'), buy: document.getElementById('modalBuy').href, asked: window.siteAsked }; });
  if (!is.title) return;
  met(w, 'an open book');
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
  met(w, 'a large picture');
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
  met(w, 'the story of a state');
  const { t } = w, s = Object.values(t.facts.states).find((x) => t.same(x.name, is.name)), bad = [];
  if (!s) return [`the map tells of "${is.name}", and the list has no such state`];
  const asked = / (?:thing|button) "([^"]+)"(?:, p\w+ [^:]*)?$/.exec(what)?.[1], other = asked && !t.same(asked, is.name) && Object.values(t.facts.states).some((x) => t.same(x.name, asked)); if (other) return [`${asked} was asked for, and the story is that of ${is.name}`];
  const group = t.facts.groups[s.group].name.replace(/\.$/, '');
  if (!t.same(is.group, group) || !is.colour.split(' ').includes(s.group)) bad.push(`it stands under "${is.group}", and its group is "${group}"`);
  if (!t.starts(is.stories[0], s.law)) bad.push(`its story about personhood reads "${(is.stories[0] || '').slice(0, 60)}"`);
  if (!t.starts(is.stories[1], s.chatbots)) bad.push(`its story about chatbots reads "${(is.stories[1] || '').slice(0, 60)}"`);
  return bad.map((x) => `${s.name}: ${x}`);
}

// ---- The five experiments. Each rule looks at the page as it stands and asks the page's own list of words what must stand there. (A page of
// before 30 December 2026 has none of these parts, and no rule: it is walked as the page that was.)
const SEEN = `const T = (q, r = document) => { const e = typeof q === 'string' ? r.querySelector(q) : q; return e && e.checkVisibility() ? e.textContent.replace(/\\s+/g, ' ').trim() : ''; }, L = (q, r = document) => [...r.querySelectorAll(q)].filter((e) => e.checkVisibility());`;
const asks = (w, code) => w.in(`(() => { ${SEEN} ${code} })()`);

// ---- Where the Light Begins: the words beside each line are those of its place, and the last screen tells where both were left
export async function light(w) {
  const { t } = w, is = await asks(w, `if (!document.getElementById('black')) return null; const v = (i) => { const e = document.getElementById(i); return { at: +e.getAttribute('aria-valuenow'), told: e.getAttribute('aria-valuetext'), moved: !e.classList.contains('wait') }; };
    return { b: v('black'), r: v('red'), said: ['#sayb', '#sayr', '#one'].map((q) => { const e = document.querySelector(q); return T(q) && !e.matches('.off,.wait') ? T(q) : ''; }), go: document.getElementById('go').getAttribute('aria-disabled') !== 'true', left: T('#left'), wide: !!L('#sayb').length,
      head: T('#rh'), list: [...document.querySelectorAll('#out > li')].map((e) => e.matches('.mk') ? L('.l', e).map((l) => l.matches('.b') ? 'b' : 'r').join('') : e.matches('.it') ? '.' : '').join('') };`);
  if (!is) return;
  met(w, 'the two lines'); if (is.said.some(Boolean)) met(w, 'the words beside a line'); if (is.head) met(w, 'the last screen');
  const F = t.facts.lines, N = F.things.map((x) => x.toLowerCase()), bad = [], where = (k) => k === 0 ? 'above the adult' : k === 10 ? 'below the stone' : `between the ${N[k - 1]} and the ${N[k]}`, both = is.b.moved && is.r.moved;
  for (const [n, l] of [['black', is.b], ['red', is.r]]) if (l.told !== (l.moved ? '' : 'Not moved yet, ') + where(l.at)) bad.push(`a screen reader hears of the ${n} line "${l.told}", and it stands ${where(l.at)}`);
  if (is.go !== both) bad.push(is.go ? 'What does this mean? can be pressed before both lines were moved' : 'both lines were moved, and What does this mean? stays off');
  const own = [F.facts[is.b.at], is.b.at === is.r.at ? '' : is.r.at < is.b.at ? F.above : F.below], known = new Set([...F.facts, F.above, F.below].map((x) => x.toLowerCase()));
  // With one line moved, the words about the other one stay on the screen. On a phone they are the half of the hint that spoke of it.
  if (is.b.moved !== is.r.moved && !is.head) { const [black, red] = F.hint.split('. '), next = is.b.moved ? (is.wide ? 'Now move the red line.' : red) : is.wide ? 'Now move the black line.' : black + '.'; if (is.left !== next) bad.push(`one line has moved, and beside the button stands "${is.left}" where "${next}" is meant`); }
  // What stands beside a line that moved is a sentence of its place. One about other places is the fault that no reader could see.
  for (const x of is.said) if (x && known.has(x.toLowerCase()) && !(is.b.moved && t.same(x, own[0])) && !(both && t.same(x, own[1]))) bad.push(`beside the lines stands "${x.slice(0, 70)}", which belongs to another place`);
  if (is.head) {
    const a = (k) => (k ? 'a ' : 'an ') + N[k], first = is.b.at === 0 ? 'You think nothing on this list can feel.' : is.b.at === 10 ? 'You think everything on this list can feel, even a stone.' : `You think ${a(is.b.at - 1)} can feel and ${a(is.b.at)} can\u2019t.`, then = is.r.at < is.b.at ? 'You think artificial minds can feel.' : is.r.at > is.b.at ? 'You think artificial minds can\u2019t feel.' : `You put artificial minds ${is.b.at === 0 ? 'at the top too.' : is.b.at === 10 ? 'at the bottom too.' : 'right where feeling ends.'}`;
    if (!t.same(is.head, `${first} ${then}`)) bad.push(`the last screen is headed "${is.head}", and "${first} ${then}" is what the lines say`);
    const at = (n) => is.list.slice(0, is.list.indexOf(n)).replace(/[^.]/g, '').length;
    for (const [n, l, says] of [['b', is.b, 'black'], ['r', is.r, 'red']]) if (!is.list.includes(n) || at(n) !== l.at) bad.push(`the ${says} line is drawn ${is.list.includes(n) ? where(at(n)) : 'nowhere'} on the last screen`);
  }
  return bad.map((x) => `the black line stands ${where(is.b.at)} and the red line ${where(is.r.at)}: ${x}`);
}

// ---- Human or Machine: the author who comes under a card's words is the one who wrote them, and the score is counted from the two lists
export async function reports(w) {
  const { t } = w, is = await asks(w, `if (!document.getElementById('pile-human')) return null; const up = L('#stage .card:not(.unseen)').at(-1);
    return { at: +(/Card (\\d+) of/.exec(T('#where')) || [])[1], text: up ? T('.say', up) : '', author: !!up && up.matches('.back'), name: up ? T('.name', up) : '', job: up ? T('.job', up) : '', note: up ? T('.note', up) : '', verdict: up ? T('.verdict', up) : '', peek: T('#peek'), heard: T('#live'), chosen: L('#pair [aria-pressed=true]').map((b) => b.dataset.g)[0] || '',
      line: T('#line'), piles: ['human', 'machine'].map((g) => ({ g, head: T('#pile-' + g + ' h3'), rows: [...document.querySelectorAll('#pile-' + g + ' li')].map((l) => ({ off: l.matches('.off'), name: l.querySelector('.nm').textContent.trim(), text: l.querySelector('.foldbody .text').textContent, from: l.querySelector('.foldbody .small').textContent })) })) };`);
  if (!is) return;
  if (is.at) met(w, 'a card'); if (is.author) met(w, 'an author'); if (is.line && is.piles.some((p) => p.rows.length)) met(w, 'the score and the two lists');
  const C = t.facts.cards, bad = [], of = (text) => C.find((c) => t.same(c.text, text));
  // The words stay on the card, with the author and without.
  const c = is.at && of(is.text); if (is.at && !c) return [`card ${is.at} reads "${is.text.slice(0, 60)}", and no such card is in the list`];
  if (is.at && is.author) {
    if (is.name !== c.name || !is.job.endsWith(String(c.year)) || !t.same(is.note, c.note)) bad.push(`${c.name}, ${c.year}, wrote card ${is.at}, and under its words stands ${is.name}, ${is.job}`);
    if (is.chosen && is.verdict !== (is.chosen === c.by ? 'Right' : 'Not quite')) bad.push(`card ${is.at} is by a ${c.by}, it was called ${is.chosen}, and under it stands "${is.verdict}"`);
  }
  if (is.at && is.peek && is.peek !== (is.author ? 'Hide author' : 'Show author')) bad.push(`the unseen button says "${is.peek}" while the author ${is.author ? 'shows' : 'does not show'}`);
  // What a screen reader was told of a card goes with that card.
  const told = is.at && C.find((x) => is.heard.includes(`. ${x.name}. `)); if (told && (!is.author || told.name !== c.name)) bad.push(`a screen reader still hears of ${told.name} on card ${is.at}`);
  if (is.line) {
    let right = 0, all = 0;
    for (const p of is.piles) {
      const n = p.rows.length; all += n;
      if (p.head !== (n ? `You said ${p.g} ${n === 1 ? 'once' : n + ' times'}` : `You never said ${p.g}`)) bad.push(`${n} cards stand under "${p.head}"`);
      for (const r of p.rows) { const c = of(r.text), ok = c?.by === p.g; right += ok; if (!c || !r.name.startsWith(`${c.name}, ${c.year}`) || !t.same(r.from, c.source)) bad.push(`"${r.text.slice(0, 50)}" stands under the name ${r.name}`); if (ok === r.off) bad.push(`${r.name} was called ${p.g} and is marked ${r.off ? 'wrong' : 'right'}`); }
    }
    if (all !== C.length || is.line !== `You got ${right} of ${C.length} right`) bad.push(`${right} of ${all} guesses are right, and the page says "${is.line}"`);
  }
  return bad;
}

// ---- A Likely Story: the answer to the guess, and Twain's four sentences
export async function story(w, { r }) {
  if (!touched(r, /^#(pick1|sure1|rev1|twain|rev4|twline|ex\d|pangram)/)) return;
  const { t } = w, is = await w.in(() => { const on = (q) => document.querySelector(q + ' button.on'), line = (i) => { const e = document.getElementById(i); return e && e.checkVisibility() ? e.innerText.replace(/\s+/g, ' ').trim() : ''; }; return { p: on('#pick1')?.dataset.p, s: on('#sure1')?.dataset.s, says: line('rev1line'), tw: line('twline'), sent: [...document.querySelectorAll('#twain .sent')].map((e) => [e.getAttribute('aria-pressed') === 'true' || e.classList.contains('pk'), e.classList.contains('tw')]) }; }), bad = [];
  if (is.says && is.p && is.s) {
    met(w, 'the answer to the guess');
    const right = FIXED.quiz['the machine wrote'], sure = is.s === 'sure', ok = is.p === right;
    if (!is.says.startsWith(`You picked Passage ${is.p} and said you were ${sure ? 'sure' : 'not sure'}. The machine wrote Passage ${right}, so your pick was ${ok ? 'right' : 'wrong'}.`)) bad.push(`Passage ${is.p} and "${sure ? 'sure' : 'not sure'}" are marked, and the answer reads "${is.says.slice(0, 130)}"`);
  }
  // Pangram's dials: the number is the score that the page keeps for that text, and nothing shows before it was run.
  const dials = await w.in(() => [...document.querySelectorAll('[data-row] .dcol .dial')].map((e) => ({ idle: e.classList.contains('isidle'), num: e.querySelector('.num')?.textContent || '', word: e.querySelector('.cw')?.textContent || '', ai: parseFloat(e.querySelector('.arc.ai')?.getAttribute('stroke-dasharray')) })));
  dials.forEach((d, i) => { const f = t.facts.scores[i + 1]; if (d.idle || !f) return; met(w, 'a dial that was run'); const n = Math.round(f.word === 'AI' ? f.machine : f.human); if (!d.num.startsWith(String(n)) || !t.same(d.word, f.word) || Math.abs(d.ai - f.machine) > 4) bad.push(`the dial of text ${i + 1} shows ${d.num} ${d.word}, its ring ${d.ai}%, and its score is ${n} ${f.word}, ${f.machine}%`); });
  if (is.tw) met(w, 'the four sentences'); if (is.tw) is.sent.forEach(([, tw], i) => { if (tw !== (FIXED.twain[i] === 'Mark Twain')) bad.push(`sentence ${i + 1} is marked as ${tw ? "Twain's" : "the model's"}, and ${FIXED.twain[i]} wrote it`); });
  return bad;
}

// ---- the box about weights: the share worked out from the model that is marked
export async function weights(w, { what, r }) {
  if (!touched(r, /^#wk-share/) && what !== 'the page opens') return;
  const { t } = w, is = await w.in(() => { const b = document.querySelector('#wk-share .wk-live button[aria-pressed=true]'); return b && { name: b.textContent.replace(/\s+/g, ' ').trim(), src: document.querySelector('#wk-share .wk-note a')?.getAttribute('href'), pct: document.querySelector('#wk-share .wk-pct').textContent.trim(), note: document.querySelector('#wk-share .wk-note').textContent.replace(/\s+/g, ' ').trim(), side: document.querySelector('.wk-kept').getBoundingClientRect().width / document.querySelector('.wk-sq').getBoundingClientRect().width }; });
  if (!is) return ['no model is marked in the box about weights'];
  met(w, 'the box about weights');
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
  if (is.n) met(w, 'the number of results'); if (is.links.length) met(w, 'a result');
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
  if (is.list.length > 100) met(w, 'the list of countries');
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
  if (is.some((c) => c.on && c.open && c.closed)) met(w, 'an open card');
  const { t } = w; return loose.concat(is.filter((c) => c.closed && c.open && !t.starts(c.open.replace(/^\d+\s*/, ''), c.closed.slice(0, 18)) && !t.starts(c.closed, c.open.replace(/^\d+\s*/, '').slice(0, 18))).map((c) => `closed, card ${c.i} is called "${c.closed}", and open it is "${c.open}"`));
}

// ---- The Stitched Movie: the answer is that of the picture, a strip's words fit its gaps, and the score is counted from the three pictures
export async function movie(w, { what }) {
  const { t } = w, is = await asks(w, `const lab = document.getElementById('lab'); if (!lab || !lab.dataset.state) return null; const at = (e, k) => Math.abs(parseFloat(e.style.left) - e.dataset[k]) < .01;
    return { state: lab.dataset.state, at: +(/Picture (\\d) of/.exec(T('#where')) || [])[1], clock: T('#clock').split(':').reduce((n, x) => n * 60 + +x, 0), ask: T('#ask'), file: document.getElementById('imA').src.split('/').pop(), other: document.getElementById('imB').src.split('/').pop(), ring: !!L('#ring').length, next: T('#next'), hold: !!L('#hold').length && getComputedStyle(document.getElementById('hold')).visibility === 'visible', hand: lab.matches('.hand'), heard: T('#live'), nextOn: document.getElementById('next').getAttribute('aria-disabled') !== 'true',
      strips: lab.dataset.state === 'strips' ? L('.strip').map((d) => { const p = d.querySelector('.then'), s = [...d.querySelectorAll('.track span')]; return { words: T(p), shut: s.every((e) => at(e, 'shut')), open: s.every((e) => at(e, 'open')), says: [p.dataset.shut, p.dataset.open] }; }) : [], all: T('#gaps'),
      head: T('#mh'), three: L('#three li').map((l) => [T('.tm', l), T('.small', l)]) };`);
  if (!is) return;
  if (is.state === 'look') met(w, 'a picture that blinks'); if (is.state === 'found') met(w, 'a picture that is solved'); if (is.strips.length === 3) met(w, 'the three strips'); if (is.head) met(w, 'the last screen');
  const P = t.facts.changes, bad = [], had = w.looked; w.looked = is.clock;
  if (/button "hold"(, pressed \d+ times)?$/.test(what) && is.clock < had) bad.push(`the clock stood at ${had} seconds, was held, and goes on from ${is.clock}`);
  if (is.state === 'look' || is.state === 'found') {
    const own = ['eggs', 'word', 'door'][is.at - 1], says = P[is.at - 1].says;
    if (!is.file.startsWith('c09-' + own) || !is.other.startsWith(`c09-${own}-gone`)) bad.push(`picture ${is.at} shows ${is.file} and ${is.other}`);
    if (is.ask.includes(says) !== (is.state === 'found') || is.ring !== (is.state === 'found')) bad.push(is.state === 'found' ? `picture ${is.at} was solved, and the page says "${is.ask.slice(0, 70)}"` : `the answer to picture ${is.at} stands there before anyone asked`);
    if (is.next !== (is.at === 3 ? 'Go to part 2' : 'Next picture')) bad.push(`after picture ${is.at} the way on is called "${is.next}"`);
    if (is.hold === is.hand) bad.push(is.hand ? 'nothing blinks, and there is a button to pause it' : 'the button that holds the picture still is gone');
    if (is.nextOn !== (is.state === 'found')) bad.push(`the way on is ${is.nextOn ? 'open' : 'shut'} while picture ${is.at} is ${is.state === 'found' ? 'solved' : 'looked at'}`);
  }
  if ((is.strips.length || is.head) && P.some((p) => is.heard.includes(p.says))) bad.push(`a screen reader still hears "${is.heard}" of the part before`);
  for (const [i, s] of is.strips.entries()) if (!(s.shut || s.open) || s.words !== s.says[s.shut ? 0 : 1].replace(/\s+/g, ' ')) bad.push(`strip ${i + 1} has its gaps ${s.shut ? 'closed' : s.open ? 'open' : 'neither open nor closed'}, and beside it stands "${s.words}"`);
  if (is.strips.length && (is.all === 'Open all the gaps') !== is.strips.every((s) => s.shut)) bad.push(`the button under the strips says "${is.all}"`);
  if (is.head) {
    const n = is.three.filter(([time]) => time !== 'Shown').length;
    if (is.head !== (n ? `You found ${n} of 3 changes` : 'Here are the Three Changes')) bad.push(`${n} of the three pictures have a time beside them, and the page says "${is.head}"`);
    is.three.forEach(([, name], i) => { if (!name.startsWith(P[i].name)) bad.push(`picture ${i + 1} is called "${name}" on the last screen`); });
  }
  return bad;
}
// ---- the old newspaper page opens at its full size
export async function clipping(w) {
  const small = await w.in(() => { const b = document.getElementById('clip-box'); if (!b || !b.checkVisibility()) return 0; const s = b.querySelector('.clip-box-scroll'), i = s.querySelector('img'); return i.complete && (i.naturalWidth < 2000 || s.scrollWidth <= s.clientWidth) ? i.naturalWidth || 1 : i.complete ? -1 : 0; });
  if (small) met(w, 'the old newspaper page');
  if (small > 0) return [`the old newspaper page opens ${small} points wide and not at its full size`];
}
// ---- The five experiments: a way on that cannot be pressed yet is not there. No button stands grey and dead, but for the two guesses while the
// author of a card shows: the one that was not chosen is pale then (the owner, 30 December 2026).
export async function awake(w) {
  return w.in(() => { const pale = (e) => { let o = 1; for (let a = e; a && a !== document.body; a = a.parentElement) o *= +getComputedStyle(a).opacity; return o; };
    // Words of a grey between #828282 and #ebebeb.
    const grey = (e) => { const x = [...e.querySelectorAll('*'), e].find((y) => [...y.childNodes].some((n) => n.nodeType === 3 && n.data.trim())) || e, [r, g, b] = getComputedStyle(x).color.match(/[\d.]+/g).map(Number); return Math.max(r, g, b) - Math.min(r, g, b) < 12 && r >= 130 && r <= 235; };
    return [...document.querySelectorAll('main button, #after button, #after a')].filter((e) => e.checkVisibility({ visibilityProperty: true }) && !(e.closest('#pair') && document.querySelector('#stage .card.back')) && (e.disabled || e.getAttribute('aria-disabled') === 'true' || pale(e) < .7 || grey(e)) && e.getBoundingClientRect().width > 2).map((e) => `the button "${e.textContent.replace(/\s+/g, ' ').trim().slice(0, 40)}" stands there and cannot be pressed`); });
}
// ---- The Mirror Search: each row of the last screen has a real answer to its step and what the page's own list says of that answer
export async function mirror(w, { what }) {
  const typed = /, "([^"]+)"(?: \(\d+ letters\))? typed$/.exec(what)?.[1]; if (typed) w.typed = typed;
  const { t } = w, is = await asks(w, `if (!document.getElementById('steps')) return null; const on = document.querySelector('.step.on');
    return { run: L('#run').length, step: on && L('#run').length ? [...document.querySelectorAll('#steps .step')].indexOf(on) + 1 : 0, says: document.getElementById('where').checkVisibility() ? T('#where') : null, asks: on ? T('h2', on) : '', done: L('#list .done').length, list: [...document.querySelectorAll('#list li')].map((x) => ({ done: x.matches('.done'), name: x.querySelector('.w')?.textContent || '' })), end: !!L('#found').length, yours: T('#yours'), by: T('#yoursby'), rows: [...document.querySelectorAll('#rows tr')].map((r) => ['th', '.said', '.note'].map((q) => r.querySelector(q).textContent.trim())) };`);
  if (!is) return;
  if (is.step) met(w, 'a step'); if (is.list.some((x) => x.done)) met(w, 'an answered step in the list'); if (is.end) met(w, 'the last screen');
  const S = t.facts.steps, bad = [];
  if (is.run && !is.step) bad.push('the steps have begun, and none of them is open');
  // A small phone leaves out the line with the step.
  if (is.step && is.says !== null && is.says !== `Step ${is.step} of ${S.length}`) bad.push(`step ${is.step} is open, and over it stands "${is.says}"`);
  if (is.step && !t.same(is.asks, S[is.step - 1].asks)) bad.push(`step ${is.step} asks "${is.asks}"`);
  // The list beside the question names a step once it is answered. The others have their number alone.
  is.list.forEach((x, i) => { if (is.step && !t.same(x.name, x.done ? S[i].name : '')) bad.push(`step ${i + 1} is ${x.done ? '' : 'not '}answered, and the list calls it "${x.name}"`); });
  if (!is.end) return bad;
  if (is.rows.length !== S.length) return [`the last screen has ${is.rows.length} answers to ${S.length} steps`];
  is.rows.forEach(([name, said, note], i) => { const a = S[i].answers.find((x) => t.same(x.label, said)); if (!t.same(name, S[i].name) || !a || !t.same(note, a.says)) bad.push(`the answer to step ${i + 1}, "${said}", stands beside "${name}" and "${note.slice(0, 60)}"`); });
  const line = t.same(is.rows[6][1], S[6].answers[0].label);
  if (line ? w.typed && !is.yours.startsWith(w.typed.slice(0, 40)) || is.by !== 'Written by you, just now' : !t.same(is.yours, is.rows[4][1]) || !t.same(is.by, `Your answer to \u201c${S[4].asks}\u201d`)) bad.push(`in the reader's box stands "${is.yours.slice(0, 60)}", ${is.by}`);
  return bad;
}

// ---- The Grammar Trap: a sentence without its word is the one that the page's list has, and the way on opens with the fourth word
export async function grammar(w) {
  const { t } = w, is = await asks(w, `if (!document.querySelector('.rows .tile')) return null;
    return { rows: L('#rows .row').map((r) => ({ out: r.matches('.out'), word: r.querySelector('.tile').textContent, lies: !!r.querySelector('.slot .tile'), rest: r.querySelector('.words .vh').textContent, drawn: [...r.querySelectorAll('.words .w')].map((x) => [...x.querySelectorAll('.pc')].map((p) => (p.querySelector('.new') || p.firstChild).textContent).join('')).join(' '), why: r.querySelector('.why').textContent, tells: r.querySelector('.tile').getAttribute('aria-label') })),
      on: document.getElementById('on').getAttribute('aria-disabled') !== 'true', read: !!L('#read').length };`);
  if (!is) return;
  if (is.rows.length === 4) met(w, 'the four sentences'); if (is.rows.some((r) => r.out)) met(w, 'a word that is out');
  const F = t.facts.lifted, bad = [];
  is.rows.forEach((r, i) => {
    const f = F[i], must = r.out ? f.after : f.before;
    if (r.word !== f.word || r.lies !== r.out || !t.same(r.rest, must) || !t.same(r.drawn, must)) bad.push(`"${f.word}" is ${r.out ? 'out' : 'in'}, it lies ${r.lies ? 'beside' : 'in'} the sentence, and the rest reads "${r.drawn}"`);
    if (!t.same(r.why, f.says)) bad.push(`under sentence ${i + 1} stands "${r.why.slice(0, 60)}"`);
    if (!r.tells.startsWith(r.out ? 'Put' : 'Lift out')) bad.push(`a screen reader hears "${r.tells}" of a word that is ${r.out ? 'out' : 'in'}`);
  });
  if (new Set(is.rows.map((r) => r.tells)).size < is.rows.length) bad.push('a screen reader hears one name for two of the red words');
  if (is.rows.length && is.on !== is.rows.every((r) => r.out)) bad.push(`What does this mean? is ${is.on ? 'open' : 'shut'} with ${is.rows.filter((r) => r.out).length} words out`);
  return bad;
}
canon.parts = ['an open book']; gallery.parts = ['a large picture']; law.parts = ['the story of a state']; story.parts = ['the answer to the guess', 'a dial that was run', 'the four sentences'];
light.parts = ['the two lines', 'the words beside a line', 'the last screen']; reports.parts = ['a card', 'an author', 'the score and the two lists']; mirror.parts = ['a step', 'an answered step in the list', 'the last screen'];
movie.parts = ['a picture that blinks', 'a picture that is solved', 'the three strips', 'the last screen']; grammar.parts = ['the four sentences', 'a word that is out'];
weights.parts = ['the box about weights']; search.parts = ['the number of results', 'a result']; form.parts = ['the list of countries']; home.parts = ['an open card']; clipping.parts = ['the old newspaper page'];
