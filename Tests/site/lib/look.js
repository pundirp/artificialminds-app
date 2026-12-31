// Runs inside a page and gives back lists of faults, each { kind, where, words, by, box }.
// (The measuring of the layout itself is Tests/pages/lib/measure.js, shared with the app's pages.)
(() => {
  const css = new Map(), style = (e) => { let s = css.get(e); if (!s) css.set(e, s = getComputedStyle(e)); return s; };
  const seen = (e) => e.checkVisibility({ opacityProperty: true, visibilityProperty: true }) && !e.closest('[aria-hidden=true]');
  const drawn = (e) => { const r = e.getBoundingClientRect(); return e.checkVisibility({ visibilityProperty: true }) && r.width > 1 && r.height > 1; };
  const flat = (s) => (s || '').replace(/[\s\u00a0]+/g, ' ').trim();
  const place = (e) => {
    const own = e.id ? '#' + e.id : (e.getAttribute('class') || '').trim() ? '.' + e.getAttribute('class').trim().split(/\s+/)[0] : e.tagName.toLowerCase();
    const home = e.parentElement && e.parentElement.closest('[id]');
    return (home ? '#' + home.id + ' > ' : '') + own;
  };
  const item = (kind, e, words, by) => { const r = e.getBoundingClientRect(); return { kind, where: place(e), words: flat(words).slice(0, 70), ...(by === undefined ? {} : { by }), box: [r.left + scrollX, r.top + scrollY, r.width, r.height].map(Math.round) }; };
  const out = { pictures: [], names: [], headings: [], contrast: [], colours: [], odd: [], pale: [], type: [], unjudged: 0, texts: 0, images: 0, named: 0, heads: 0, asked: 0, states: 0 };

  // A picture that is kept in the page has no file name: the words beside it stand for it.
  const count = new Map(), numbered = (w) => { count.set(w, (count.get(w) || 0) + 1); return count.get(w) > 1 ? `${w} (${count.get(w)})` : w; };
  const beside = (e) => { for (let p = e.parentElement; p; p = p.parentElement) { const w = flat(p.textContent); if (w.length > 12) return w.slice(0, 40); } return ''; };

  // ---- pictures: loaded, and drawn in their own shape
  for (const i of document.images) {
    if (!i.currentSrc && !i.getAttribute('src')) { if (drawn(i)) out.pictures.push(item('EMPTY', i, i.alt || 'a picture with no file')); continue; }
    if (!drawn(i)) continue;
    out.images++;
    const file = i.currentSrc.startsWith('data:') ? numbered(`kept in the page, ${i.alt.slice(0, 40) || 'beside ' + beside(i)}`) : decodeURI(i.currentSrc.split('/').pop());
    if (!i.complete || !i.naturalWidth) { out.pictures.push({ ...item('LOST', i, file), index: [...document.images].indexOf(i) }); continue; }
    const s = style(i), w = i.clientWidth - parseFloat(s.paddingLeft) - parseFloat(s.paddingRight), h = i.clientHeight - parseFloat(s.paddingTop) - parseFloat(s.paddingBottom);
    if (s.objectFit !== 'fill' || w < 8 || h < 8) continue;
    const off = Math.abs((w / h) / (i.naturalWidth / i.naturalHeight) - 1), slack = Math.max(.03, 1.6 / Math.min(w, h));
    if (off > slack) out.pictures.push(item('STRETCHED', i, file, Math.round(off * 100)));
  }

  // ---- names: what a screen reader says of a control or a picture
  const named = (e) => {
    const by = e.getAttribute('aria-labelledby');
    if (by && flat(by.split(/\s+/).map((x) => document.getElementById(x)?.textContent).join(' '))) return true;
    if (flat(e.getAttribute('aria-label')) || flat(e.getAttribute('title'))) return true;
    if (e.labels && [...e.labels].some((l) => flat(l.textContent))) return true;
    if (e.matches('input,select,textarea')) return false;
    if (flat(e.textContent)) return true;
    return [...e.querySelectorAll('img,[aria-label],svg title')].some((x) => flat(x.getAttribute('alt') || x.getAttribute('aria-label') || (x.tagName === 'title' ? x.textContent : '')));
  };
  for (const i of document.images) if (!i.hasAttribute('alt') && !i.closest('[aria-hidden=true]') && i.getAttribute('role') !== 'presentation') out.names.push(item('NO-ALT', i, (i.currentSrc || i.src).startsWith('data:') ? 'a picture kept in the page' : i.src.split('/').pop()));
  const control = 'a[href],button,summary,input:not([type=hidden]),select,textarea,[role=button],[role=slider],[role=tab],[role=checkbox],[role=switch],[role=link]';
  for (const e of document.querySelectorAll(control)) {
    if (e.closest('[aria-hidden=true]') || !drawn(e)) continue;
    out.named++;
    if (!named(e)) out.names.push(item('NO-NAME', e, e.outerHTML.replace(/\s+/g, ' ').slice(0, 70)));
  }
  for (const e of document.querySelectorAll('svg[role=img],[role=img]')) if (drawn(e) && !e.closest('[aria-hidden=true]') && !named(e)) out.names.push(item('NO-NAME', e, 'a drawing'));

  // ---- headings in order
  let last = 0, ones = 0;
  for (const h of document.querySelectorAll('h1,h2,h3,h4,h5,h6,[role=heading]')) {
    if (!h.checkVisibility() || !flat(h.textContent) || h.closest('[popover],[aria-hidden=true],[role=dialog]')) continue;
    const n = +(h.getAttribute('aria-level') || h.tagName[1]); out.heads++;
    if (n === 1) ones++;
    if (last && n > last + 1) out.headings.push(item('SKIPPED', h, `${h.textContent.slice(0, 50)}: level ${n} after level ${last}`));
    last = n;
  }
  if (!ones) out.headings.push({ kind: 'NO-H1', where: 'the page', words: 'no heading of the first level' });

  // ---- contrast of the words against the ground behind them, and purple
  const probe = document.createElement('canvas').getContext('2d', { willReadFrequently: true }), known = new Map();
  const rgba = (c) => {
    if (known.has(c)) return known.get(c);
    const m = /^rgba?\(([\d.]+),\s*([\d.]+),\s*([\d.]+)(?:,\s*([\d.]+))?\)$/.exec(c);
    let v = m ? [+m[1], +m[2], +m[3], m[4] === undefined ? 1 : +m[4]] : null;
    if (!v) { probe.clearRect(0, 0, 1, 1); probe.fillStyle = '#000'; probe.fillStyle = c; probe.fillRect(0, 0, 1, 1); const d = probe.getImageData(0, 0, 1, 1).data; v = [d[0], d[1], d[2], d[3] / 255]; }
    known.set(c, v); return v;
  };
  const over = (a, b) => { const k = a[3]; return [0, 1, 2].map((i) => a[i] * k + b[i] * (1 - k)).concat(1); };
  const light = (c) => { const f = (v) => { v /= 255; return v <= .04045 ? v / 12.92 : ((v + .055) / 1.055) ** 2.4; }; return .2126 * f(c[0]) + .7152 * f(c[1]) + .0722 * f(c[2]); };
  const ratio = (a, b) => { const [x, y] = [light(a), light(b)].sort((p, q) => q - p); return (x + .05) / (y + .05); };
  function ground(e) {
    const layers = [];
    let faint = 1;
    for (let p = e; p; p = p.parentElement) {
      const s = style(p);
      faint *= +s.opacity;
      if (s.backgroundImage !== 'none' || (p !== e && s.mixBlendMode !== 'normal')) return null;      // a picture behind words cannot be judged from its colours
      // A page can carry its colour on a layer of its own that lies behind its words and over its own ground.
      // The face of the site's button is such a layer. What a style calls its width leaves out its outline.
      const l = getComputedStyle(p, '::before'), more = (...n) => l.boxSizing === 'border-box' ? 0 : n.reduce((x, k) => x + (parseFloat(l[k]) || 0), 0);
      if (l.content !== 'none' && l.position === 'absolute' && +l.zIndex < 0 && s.isolation === 'isolate' && l.visibility === 'visible' && l.display !== 'none' && parseFloat(l.width) + more('borderLeftWidth', 'borderRightWidth', 'paddingLeft', 'paddingRight') >= p.clientWidth - 1 && parseFloat(l.height) + more('borderTopWidth', 'borderBottomWidth', 'paddingTop', 'paddingBottom') >= p.clientHeight - 1 && parseFloat(l.top) <= 0 && parseFloat(l.left) <= 0) {
        if (l.backgroundImage !== 'none') return null;
        const v = rgba(l.backgroundColor), k = v[3] * +l.opacity;
        if (k > 0) { layers.push([v[0], v[1], v[2], k]); if (k === 1) break; }
      }
      const c = rgba(s.backgroundColor);
      if (c[3] > 0) { layers.push(c); if (c[3] === 1) break; }
    }
    let base = [255, 255, 255, 1];
    for (const c of layers.reverse()) base = over(c, base);
    return { base, faint };
  }
  const faces = new Map(), prose = new Map(), lowest = new Map(), walk = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
  for (let n; (n = walk.nextNode());) {
    const e = n.parentElement;
    if (!flat(n.data) || !e || e.closest('script,style,noscript,option,[aria-hidden=true]') || !seen(e) || !drawn(e)) continue;
    // Words that a script left when it had nothing to say, and words nobody can read.
    const odd = /\[object \w+\]|\bundefined\b(?=\s*(?:$|NaN|\[object|[,.]?\s*undefined))|\bNaN\b/.exec(n.data);
    if (odd && !e.closest('code,pre')) out.odd.push(item('ODD', e, n.data));
    if (!e.ownerSVGElement && parseFloat(style(e).fontSize) < 7 && flat(n.data).length > 2) out.odd.push(item('TINY', e, n.data, Math.round(parseFloat(style(e).fontSize) * 10) / 10));
    // The first typeface that is asked for is one of the site's own: any other name, a misspelt one too, gives the reader a fallback.
    const face = style(e).fontFamily.split(',')[0].replace(/["']/g, '').trim(); if (!FACES.includes(face) && faces.set(face, (faces.get(face) || 0) + 1).get(face) === 1) out.type.push(item('FACE', e, n.data, face));
    const p = e.closest('p'); if (p && !p.closest('figure,aside')) prose.set(face, (prose.get(face) || 0) + n.data.length);
    if (e.ownerSVGElement && !e.closest('[disabled]')) { const f = style(e).fill, g = f && !f.startsWith('url') && ground(e.ownerSVGElement); if (g) { const c = rgba(f), r = ratio(over([c[0], c[1], c[2], c[3] * +style(e).fillOpacity], g.base), g.base); if (r < 1.25) out.pale.push(item('INKLESS', e, n.data)); } }
    if (e.ownerSVGElement || e.closest('[disabled],[aria-disabled=true]')) { out.unjudged++; continue; }
    const s = style(e), g = ground(e);
    if (!g || s.position === 'absolute' && s.zIndex !== 'auto') { out.unjudged++; continue; }
    out.texts++;
    const c = rgba(s.color), size = parseFloat(s.fontSize), large = size >= 24 || (size >= 18.66 && +s.fontWeight >= 700);
    const r = ratio(over([c[0], c[1], c[2], c[3] * g.faint], g.base), g.base), need = large ? 3 : 4.5;
    if (r < need - .02) { const key = place(e) + s.color; const had = lowest.get(key); if (had) had.more++; else lowest.set(key, { ...item('FAINT', e, n.data, Math.round(r * 100) / 100), need, more: 0, colour: s.color }); }
  }
  const most = [...prose].sort((a, b) => b[1] - a[1])[0]; if (most && FACES.includes(most[0]) && !prose.has(FACES[0])) out.type.push({ kind: 'FACE', where: 'the page', words: 'its running text', by: most[0] });
  for (const f of document.fonts) if (f.status === 'error') out.type.push({ kind: 'FACE', where: 'the page', words: `the file of ${f.family} did not load`, by: f.family });
  for (const e of document.querySelectorAll('p,li,dd,blockquote')) { const s = style(e), high = parseFloat(s.lineHeight), by = Math.round(high / parseFloat(s.fontSize) * 100) / 100; if (by < 1.2 && e.innerText.length > 80 && seen(e) && e.getBoundingClientRect().height > high * 1.8) { out.type.push(item('CRAMPED', e, e.innerText, by)); break; } }
  // A page that a reader can scroll, copy from and read without losing the line. A script can scroll a page that a finger cannot.
  const [html, body] = [document.documentElement, document.body].map(style), held = /hidden|clip/, whole = (kind, words, by) => out.type.push({ kind, where: 'the page', words, by });
  if ((held.test(html.overflowY) || html.overflowY === 'visible' && held.test(body.overflowY)) && Math.max(document.documentElement.scrollHeight, document.body.scrollHeight) > innerHeight + 50) whole('HELD', 'overflow');
  let before = null, tight = 0, gaps = 0, copy = 0, wide = 0, ps = 0;
  for (const e of document.querySelectorAll('p')) {
    if (e.closest('figure,aside,svg,table') || flat(e.innerText).length < 80 || !seen(e)) { before = null; continue; }
    const s = style(e), r = e.getBoundingClientRect(), size = parseFloat(s.fontSize), rows = Math.round((r.height - parseFloat(s.paddingTop) - parseFloat(s.paddingBottom)) / parseFloat(s.lineHeight)); ps++;
    if (s.userSelect === 'none' || s.webkitUserSelect === 'none') copy++;
    if (flat(e.innerText).length / Math.max(1, rows) > 110) wide++;
    if (before && e.previousElementSibling === before) { gaps++; if (r.top - before.getBoundingClientRect().bottom < size * .15 && parseFloat(s.textIndent) < size / 2) tight++; }
    before = e;
  }
  if (tight > gaps / 2) whole('JOINED', `${tight} of ${gaps} paragraphs`); if (copy > ps / 2) whole('NO-COPY', `${copy} of ${ps} paragraphs`); if (wide > ps / 3) whole('WIDE', `${wide} of ${ps} paragraphs`);
  // A finger that rests on a button marks its word, and Safari brings up Copy and Look Up. A line that opens a part and a state on the map of the law
  // are buttons too. A sentence of the text, a name or a title of a book that also listens can be marked, since a reader may want to copy it. Every
  // piece of text in a button is asked, also in one that is not in sight yet, and each kind of button is told once. Firefox and Chrome say "auto" for
  // a piece that has no word of its own: then the thing around it decides.
  // Passed over is what no finger can meet: a button for the keyboard and a screen reader alone, clipped away whole, or at most 2 by 2 points large.
  // A button in a part that is folded has no size, and is asked.
  const marked = new Map(), away = (e) => { const s = style(e), r = e.getBoundingClientRect(); return s.clipPath === 'inset(50%)' || s.clip === 'rect(0px, 0px, 0px, 0px)' && /^(absolute|fixed)$/.test(s.position) || r.width > 0 && r.height > 0 && r.width <= 2 && r.height <= 2; };
  const marks = (e) => { for (; e; e = e.parentElement) { const s = style(e), v = s.userSelect || s.webkitUserSelect; if (v && v !== 'auto') return v !== 'none'; } return true; };
  for (const e of document.querySelectorAll('button,summary,#fig-map .fm-l')) {
    if (away(e)) continue; out.asked++; if (e.matches('.fm-l')) out.states++;
    const n = document.createTreeWalker(e, NodeFilter.SHOW_TEXT); let k, hit = '';
    while (!hit && (k = n.nextNode())) { let p = k.parentElement, off = false; if (!flat(k.data) || p.closest('script,style')) continue; for (; p !== e && !off; p = p.parentElement) off = style(p).display === 'none'; if (!off && marks(k.parentElement)) hit = flat(k.data).slice(0, 40); }
    if (!hit) continue; const name = e.localName + [...e.classList].slice(0, 2).map((c) => '.' + c).join('');
    if (marked.has(name)) marked.get(name).by++; else marked.set(name, { kind: 'MARKS', where: name, words: hit, by: 1 });
  }
  out.type.push(...marked.values());
  // A picture stands the way it was drawn. The back of a card is turned, and nobody sees it.
  for (const e of document.querySelectorAll('img,svg,canvas')) {
    if (!drawn(e)) continue; let m = new DOMMatrix(), back = false;
    for (let p = e; p && !back; p = p.parentElement) { const s = style(p), k = new DOMMatrix(s.transform === 'none' ? '' : s.transform); back = s.backfaceVisibility === 'hidden'; if (s.scale && s.scale !== 'none') k.preMultiplySelf(new DOMMatrix(`scale(${s.scale.split(' ').slice(0, 2)})`)); if (s.rotate && /^[-\d.]+deg$/.test(s.rotate)) k.preMultiplySelf(new DOMMatrix(`rotate(${s.rotate})`)); m = k.multiply(m); }
    if (!back && e.clientWidth > 60 && (m.d < 0 || m.a < 0 || Math.abs(m.b) > Math.abs(m.a))) out.pictures.push(item('TURNED', e, e.getAttribute('alt') || e.getAttribute('aria-label') || ''));
  }
  // The key of a pale place holds its words and how many such places there are: one more pale word is another fault.
  out.contrast = [...lowest.values()];
  const purple = (c) => {
    const [r, g, b, a] = rgba(c); if (a < .1) return false;
    const hi = Math.max(r, g, b), lo = Math.min(r, g, b), d = hi - lo; if (d < 38 || d / hi < .2) return false;
    const h = (hi === r ? ((g - b) / d + 6) % 6 : hi === g ? (b - r) / d + 2 : (r - g) / d + 4) * 60;
    return h >= 255 && h <= 325;
  };
  const once = new Set();
  for (const e of document.body.querySelectorAll('*')) {
    if (!e.checkVisibility()) continue;
    const s = style(e), list = [s.color, s.backgroundColor, s.borderTopWidth !== '0px' && s.borderTopColor, s.borderBottomWidth !== '0px' && s.borderBottomColor];
    if (e.ownerSVGElement) list.push(s.fill, s.stroke);
    for (const c of list) if (c && c !== 'none' && !c.startsWith('url') && purple(c) && !once.has(place(e) + c)) { once.add(place(e) + c); out.colours.push(item('PURPLE', e, c)); }
  }

  return out;
})()
