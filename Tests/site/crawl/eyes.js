// Runs in the page after clock.js. What a reader sees, as a list of lines, and the things a reader can act on.
(() => {
  if (window.siteEyes) return;
  const squash = (s) => String(s ?? '').normalize('NFC').replace(/[\u200b\u00ad]/g, '').replace(/\u2014/g, '-').replace(/[\s\u00a0]+/g, ' ').trim();
  const hash = (s) => { let h = 5381; for (let i = 0; i < s.length; i++) h = (Math.imul(h, 33) ^ s.charCodeAt(i)) >>> 0; return h.toString(36); };
  const author = (() => { let a; return () => a ??= document.querySelector('meta[name=author]')?.content || ''; })();
  const own = (s) => { s = squash(s); const a = author(); return a ? s.replaceAll(a, 'the author').replaceAll(a.split(' ').pop(), 'the author') : s; };
  // A very long text is kept by its first words, its length and a sum of all its letters.
  const short = (s, n = 4000) => { s = own(s); return s.length <= n + 30 ? s : `${s.slice(0, n)}\u2026 [${s.length} letters, ${hash(s)}]`; };
  const tag = (e) => e.localName;
  const cls = (e) => (e.getAttribute('class') || '').trim().split(/\s+/).filter((c) => c && !/^(on|off|is-|has-|open|hid|show|here|now|done|active|sel|cur|in$|out$|pre$|inside|justout|placed|ghost|dragging|t-|r-)/.test(c));
  // Where a thing stands: the nearest name (id) around it, and what it is. A name that a script counts up is no name.
  const home = (e) => { for (let a = e; a && a !== document.body; a = a.parentElement) if (a.id && !/^(app|page|main|content|wrap|root)$/i.test(a.id)) return a; return null; };
  const place = (e) => { const h = home(e), what = tag(e) + (cls(e)[0] ? '.' + cls(e)[0] : ''); return h === e ? '#' + e.id : (h ? '#' + h.id + ' ' : '') + what; };

  const file = (u) => {
    if (!u) return 'nothing';
    if (u.startsWith('data:')) return 'a drawing ' + hash(u);
    if (u.startsWith('blob:')) return 'a drawing made here';
    try { const x = new URL(u, document.baseURI); return decodeURI(x.origin === location.origin ? x.pathname.slice(1) : x.href).replace(/-\d+w(?=\.\w+$)/, '').replace(/\.(webp|avif)$/, '').replace(/icons\/\d+\//, 'icons/'); } catch { return u; }
  };
  const to = (a) => { const raw = a.getAttribute('href') ?? a.getAttribute('xlink:href'); if (raw === null) return ''; try { const x = new URL(raw, document.baseURI); return x.origin === location.origin ? decodeURI(x.pathname.slice(1) || 'index.html') + (x.search ? decodeURI(x.search) : '') + decodeURIComponent(x.hash.replace(/%(?![0-9a-f]{2})/gi, '%25')) : x.href.replace(/^mailto:.*/, (m) => 'a letter ' + hash(m)); } catch { return raw; } };

  const colour = (c) => { const m = /rgba?\(([\d.]+), ?([\d.]+), ?([\d.]+)(?:, ?([\d.]+))?\)/.exec(c); if (!m) return c; if (m[4] !== undefined && +m[4] < .02) return ''; return '#' + [1, 2, 3].map((i) => Math.round(+m[i]).toString(16).padStart(2, '0')).join('') + (m[4] !== undefined && +m[4] < .98 ? '/' + (+m[4]).toFixed(1) : ''); };
  // How a link or a button looks changes under the hand: that is told by its state, not by its look.
  const handled = (e) => !!e.closest('a[href],button,summary,[role=button],label');
  const look = (e, s) => { if (handled(e)) return ''; let b = ''; for (let a = e, k = 0; a && a !== document.body && !b && k < 3; a = a.parentElement, k++) b = colour((a === e ? s : getComputedStyle(a)).backgroundColor); const d = s.textDecorationLine; return [colour(s.color), +s.fontWeight >= 600 ? 'bold' : '', s.fontStyle === 'italic' ? 'italic' : '', other(s), d && d !== 'none' ? d + ' ' + colour(s.textDecorationColor) : '', b && b !== '#ffffff' ? 'on ' + b : '', parseFloat(s.borderBottomWidth) > 0 && s.borderBottomStyle !== 'none' ? 'line ' + colour(s.borderBottomColor) : ''].filter(Boolean).join(' '); };
  // The typeface and the size of the letters, where they are other than those of the page.
  const face = (s) => `${s.fontFamily.split(',')[0].replace(/["']/g, '')} ${Math.round(parseFloat(s.fontSize) * 2) / 2}`; let usual = '';
  const type = () => usual = face(getComputedStyle(document.body)), other = (s) => { const f = face(s); return f === (usual || type()) ? '' : f; };
  const neat = (v) => String(v).replace(/-?\d+\.\d+/g, (n) => String(Math.round(n * 100) / 100)).replace(/\s+/g, ' ').trim();
  // What a movement leaves behind when it is over: moved by nothing, turned by nothing.
  const idle = (x) => x === 'opacity: 1' || x === 'transform: none' || /^transform: /.test(x) && !/[1-9]/.test(x.slice(11).replace(/3d|scale\(1(, 1)?\)/g, ''));
  const long = (v) => { v = neat(v); return v.length > 90 ? `${v.slice(0, 40)}\u2026 ${v.length} ${hash(v)}` : v; };

  // Words that a style writes before or behind a thing.
  let written = null;
  const styled = () => {
    if (written) return written;
    written = [];
    for (const s of document.styleSheets) { let rules; try { rules = s.cssRules; } catch { continue; } const go = (l) => { for (const r of l) { if (r.cssRules && !r.selectorText) go(r.cssRules); else if (r.style && /::?(before|after)/.test(r.selectorText || '') && /attr\(|["'][^"']*[\p{L}\p{N}]/u.test(r.style.content || '')) for (const q of r.selectorText.split(',')) { const m = /^(.*?)::?(before|after)/.exec(q.trim()); if (m) written.push([m[1] || '*', m[2]]); } } }; go(rules); }
    return written;
  };

  const INLINE = /^(inline|contents|ruby|ruby-text)$/, SKIP = /^(script|style|template|noscript|head|title|meta|link|defs|symbol|clippath|lineargradient|radialgradient|mask|pattern|filter|desc|option|optgroup|datalist)$/;
  const CONTROL = 'a[href],button,input:not([type=hidden]),select,textarea,summary,[role=button],[role=slider],[role=tab],[role=switch],[role=checkbox],[role=option],[role=link],[tabindex]:not([tabindex="-1"])';
  const state = (e) => {
    const l = [], a = (n) => e.getAttribute(n);
    for (const [n, yes, no] of [['aria-pressed', 'pressed', 'not pressed'], ['aria-expanded', 'open', 'closed'], ['aria-selected', 'chosen', 'not chosen'], ['aria-checked', 'ticked', 'not ticked']]) if (a(n) !== null) l.push(a(n) === 'true' ? yes : no);
    if (a('aria-current') && a('aria-current') !== 'false') l.push('current');
    if (e.disabled) l.push('cannot be used');
    if (a('aria-invalid') === 'true') l.push('marked as wrong');
    if (tag(e) === 'input' && /^(checkbox|radio)$/.test(e.type)) l.push(e.checked ? 'ticked' : 'not ticked');
    else if (/^(input|textarea)$/.test(tag(e))) { if (e.value) l.push(`holds "${short(e.value, 90)}"`); if (e.placeholder) l.push(`hint "${own(e.placeholder)}"`); }
    else if (tag(e) === 'select') l.push(`chosen "${own(e.selectedOptions[0]?.textContent)}" of ${e.options.length} (${hash([...e.options].map((o) => o.value + '=' + squash(o.textContent) + (o.dataset.cc || '')).join('|'))})`);
    if (a('aria-valuenow') !== null) l.push(`at ${a('aria-valuenow')} of ${a('aria-valuemin') ?? 0} to ${a('aria-valuemax') ?? 100}${a('aria-valuetext') ? `, "${short(a('aria-valuetext'), 120)}"` : ''}`);
    return l.join(', ');
  };

  // Every piece of text that has shown so far, whatever brought it out, and at the end those of the page that never did. A drawing's
  // spare set of letters, words for a screen reader alone and one point high boxes are no part of it.
  const SPARED = '#am-mini,#site-menu,#site-menu-all,#share-panel,.sp-endmail,.skip,.nojs,.scroll-note,.scroll-cue,.apx2-gone';      // walked on three pages, for a reader without scripts, or judged with the layout
  const met = new Set(), letters = (x) => x.replace(/[\s\u00a0\u00ad\u200b]+/g, '');
  const unmet = (list) => {
    const had = new Set(list), out = new Map(), walk = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
    for (let n; (n = walk.nextNode());) {
      const e = n.parentElement, w = letters(n.data); if (w.length < 4 || had.has(w) || met.has(w) || e.closest('script,style,noscript,template,option,title,desc,metadata,defs,symbol,mask,clipPath,' + SPARED)) continue;
      const top = e.closest('p,li,h1,h2,h3,h4,figcaption,td,th,dd,dt,blockquote,button,a,text,label') || e, k = place(top), o = out.get(top) || { where: k, words: '', letters: 0, prose: top.matches('p,li,h1,h2,h3,h4,dd,dt,blockquote') && !top.closest('figure,svg,aside,button,nav') }; o.words += n.data; o.letters += w.length; out.set(top, o);
    }
    return [...out.values()].map((o) => ({ ...o, words: own(o.words) }));
  };

  // The page as lines. Each: [place, kind, words, look]. Kinds: text, picture, control, drawing, shape, set (what a script set), canvas.
  // What a style writes on a control when a pointer rests there stays for a moment after a finger's press or not: the computer's walk has it.
  const TOUCH = matchMedia('(hover: none)').matches || 'ontouchstart' in window;
  const see = () => {
    const out = [], shapes = [];
    const extra = new Map();
    for (const [q, side] of styled()) { let l; try { l = document.querySelectorAll(q); } catch { continue; } for (const e of l) { if (!extra.has(e)) extra.set(e, {}); extra.get(e)[side] = true; } }
    const pseudo = (e, side) => { if (TOUCH && handled(e)) return ''; const c = getComputedStyle(e, '::' + side), v = c.content; if (!v || v === 'none' || v === 'normal' || c.display === 'none' || c.visibility === 'hidden' || +c.opacity < .05) return ''; return v.replace(/attr\(([\w-]+)\)/g, (_, n) => e.getAttribute(n) || '').replace(/^"|"$/g, '').replace(/" "/g, ''); };
    const add = (e, kind, words, l) => { if (words) out.push([place(e), kind, words, l || '']); };
    const svg = (root) => {
      const list = [];
      const go = (e, up) => {
        if (SKIP.test(tag(e).toLowerCase())) return;
        const s = getComputedStyle(e); if (s.display === 'none' || +s.opacity < .04) return;
        const hidden = s.visibility !== 'visible';
        if (tag(e) === 'text') { if (!hidden) { const w = document.createTreeWalker(e, NodeFilter.SHOW_TEXT); for (let n; (n = w.nextNode());) met.add(letters(n.data)); const t = own(e.textContent); if (t) add(e, 'text', short(t), colour(s.fill) + (+s.fontWeight >= 600 ? ' bold' : '')); } return; }
        const at = ['transform', 'd', 'points', 'x', 'y', 'x1', 'y1', 'x2', 'y2', 'cx', 'cy', 'r', 'rx', 'width', 'height', 'stroke-dasharray', 'stroke-dashoffset', 'offset', 'href'].map((n) => { const v = e.getAttribute(n); return v === null || v === '' || e === root ? '' : `${n} ${n === 'href' ? file(v) : long(v)}`; }).filter(Boolean).join('; ');
        const paint = [colour(s.fill) === '#000000' ? '' : colour(s.fill), s.stroke !== 'none' ? 'line ' + colour(s.stroke) + ' ' + Math.round(parseFloat(s.strokeWidth) * 10) / 10 : '', +s.opacity < .97 ? 'pale ' + (+s.opacity).toFixed(1) : '', e.style && e.style.transform ? neat(e.style.transform) : ''].filter(Boolean).join(' ');
        const label = e.getAttribute('data-st') || e.getAttribute('aria-label') || e.id || Object.values(e.dataset || {})[0] || e.querySelector(':scope > title')?.textContent || up;
        if (!e.firstElementChild || tag(e) === 'g' && (at || e.getAttribute('data-st'))) { if (!hidden) list.push([squash(label).slice(0, 40), tag(e), at, paint]); }
        for (const c of e.children) go(c, label);
      };
      go(root, '');
      return list;
    };
    const walk = (e, run) => {                                  // run: the line of text that inline parts add to
      if (SKIP.test(tag(e).toLowerCase())) return;
      if (tag(e) === 'svg') { if (!e.checkVisibility({ opacityProperty: true })) return; const l = svg(e); if (l.length) shapes.push([place(e), l]); const n = e.getAttribute('aria-label'); if (n) add(e, 'heard', short(n)); return; }
      const s = getComputedStyle(e);
      if (s.display === 'none' || +s.opacity < .04 || s.contentVisibility === 'hidden') return;
      if (e.checkVisibility && s.display !== 'contents' && !e.checkVisibility()) return;
      if (/hidden|clip/.test(s.overflowY) && s.position !== 'absolute' && e.getBoundingClientRect().height < .5) return;                                  // folded shut
      if (s.backfaceVisibility === 'hidden' && e.getAttribute('aria-hidden') === 'true') return;                 // the back of a card that was not turned
      const seen = s.visibility === 'visible', t = tag(e), inline = INLINE.test(s.display) && run && !e.matches('button,input,select,textarea,img,canvas,[role=button],[role=slider]');
      let line = run;
      const flush = (l) => { const w = squash(l.words.join('')); if (w) out.push([l.place, l.heard ? 'heard' : 'text', short(w), [...l.looks].join(' | ')]); l.words = []; l.looks = new Set(); };
      if (!inline) { if (run) flush(run); const r = e.getBoundingClientRect(); line = { place: place(e), words: [], looks: new Set(), heard: (r.width <= 1.5 || r.height <= 1.5) && s.overflow === 'hidden' }; }
      if (seen) {
        if (t === 'img') add(e, 'picture', `${file(e.currentSrc || e.src)}${e.complete && !e.naturalWidth && (e.currentSrc || e.src) ? ' (it did not load)' : ''}${e.alt ? `, told as "${short(e.alt, 90)}"` : ''}`);
        else if (t === 'canvas') add(e, 'canvas', 'a drawing that is made here');
        if (e.matches(CONTROL)) { const st = state(e), n = e.getAttribute('aria-label'); if ((st || n && !squash(e.textContent)) && !(t === 'a' && !squash(e.textContent))) add(e, 'control', [n ? `"${own(n)}"` : '', st].filter(Boolean).join(' is ')); }
        else { const n = e.getAttribute('role') && e.getAttribute('aria-label'); if (n) add(e, 'heard', short(n)); }
        const b = s.backgroundImage; if (b && b.includes('url(')) add(e, 'picture', 'behind: ' + [...b.matchAll(/url\("?([^")]+)"?\)/g)].map((m) => file(m[1])).join(', '));
        const st = e.getAttribute('style');
        // How far down the reader is, drawn as a line: it follows every scroll by a hair.
        if (st && !e.matches('.apx2-prog') && !handled(e) && !/^(display|visibility): ?\w+;?$/.test(st.trim())) { const w = st.split(';').map((x) => x.trim()).filter((x) => x && !/^(transition|will-change|animation|cursor|touch-action|--am|overflow|user-select|-webkit-|-moz-|height: 0|view-transition)/.test(x) && !idle(x)).map((x) => x.replace(/url\("?([^")]*)"?\)/g, (_, u) => 'url ' + file(u))).map(long).join('; '); if (w) out.push([place(e) + cls(e).slice(1, 3).map((c) => '.' + c).join(''), 'set', w, '']); }
        if (!e.firstChild && !handled(e) && t !== 'img' && t !== 'canvas' && t !== 'br' && t !== 'input') { const l = [colour(s.backgroundColor), parseFloat(s.borderTopWidth) > 0 && s.borderTopStyle !== 'none' ? 'line ' + colour(s.borderTopColor) : '', +s.opacity < .97 ? 'pale ' + (+s.opacity).toFixed(1) : ''].filter(Boolean).join(' '); if (l) { const r = e.getBoundingClientRect(); if (r.width > 1 && r.height > 1) out.push([place(e), 'mark', l, '']); } }
      }
      const x = extra.get(e);
      if (x?.before && seen) { const w = pseudo(e, 'before'); if (w) { line.words.push(w + ' '); } }
      const link = t === 'a' && seen && (e.hasAttribute('href'));
      const from = line.words.length;
      for (const c of e.childNodes) {
        if (c.nodeType === 3) { if (seen && c.data.trim()) { met.add(letters(c.data)); line.words.push(c.data); const k = look(e, s); if (k) line.looks.add(k); } else if (/\s/.test(c.data)) line.words.push(' '); }
        else if (c.nodeType === 1) walk(c, line);
      }
      if (x?.after && seen) { const w = pseudo(e, 'after'); if (w) line.words.push(' ' + w); }
      if (link) { const had = line.words.length > from; if (had) line.words.push(` {to ${to(e)}} `); else { flush(line); out.push([place(e), 'control', `${e.getAttribute('aria-label') ? `"${own(e.getAttribute('aria-label'))}" ` : ''}{to ${to(e)}}`, '']); } }
      if (t === 'br') line.words.push(' ');
      if (!inline) flush(line);
    };
    walk(document.body, null);
    return { lines: out, shapes, scroll: Math.round(scrollY), address: location.hash };
  };

  // ---- what a reader can act on
  const PRESS = ['click', 'pointerdown', 'mousedown', 'touchstart', 'pointerup'];
  const spelled = (e) => { let w = ''; const go = (x) => { for (const c of x.childNodes) if (c.nodeType === 3) w += c.data; else if (c.nodeType === 1 && !SKIP.test(tag(c).toLowerCase())) { const gap = !/^(b|i|em|strong|sup|sub|u|small|cite)$/.test(tag(c)); if (gap) w += ' '; go(c); if (gap) w += ' '; } }; go(e); return squash(w); };
  const words = (e) => { const lab = e.labels && e.labels[0]; return own(e.getAttribute('aria-label') || (/^(select|textarea|input)$/.test(tag(e)) ? '' : spelled(e)) || (lab && spelled(lab)) || e.title || e.placeholder || e.querySelector?.('img[alt]')?.alt || e.id || cls(e)[0] || tag(e)).slice(0, 80); };
  const known = new WeakMap(); let count = 0;
  const kindOf = (e) => { const t = tag(e), r = e.getAttribute('role'); if (r === 'slider' || t === 'input' && e.type === 'range') return 'slider'; if (t === 'a' && e.hasAttribute('href')) return 'link'; if (t === 'select') return 'list'; if (t === 'textarea' || t === 'input' && !/^(checkbox|radio|submit|button|range|image|reset)$/.test(e.type)) return 'field'; if (t === 'input' && /checkbox|radio/.test(e.type)) return 'tick'; if (t === 'button' || t === 'summary' || r === 'button' || r === 'tab' || r === 'switch') return 'button'; return 'thing'; };
  const visible = (e) => { if (!e.isConnected || !e.checkVisibility({ visibilityProperty: true, opacityProperty: true })) return false; const r = e.getBoundingClientRect(); return r.width > .5 && r.height > .5 || e.getAttribute('role') === 'slider' && [...e.children].some(visible); };      // a line that is dragged has no height, and its handle has
  // A thing in a box that is folded shut has a place and a size, and nobody sees it.
  const folded = (e) => { let r = e.getBoundingClientRect(), l = r.left, t = r.top, x = r.right, y = r.bottom; for (let a = e.parentElement; a && a !== document.body; a = a.parentElement) { const s = getComputedStyle(a); if (s.position === 'fixed') break; if (/hidden|clip/.test(s.overflowX + s.overflowY)) { const q = a.getBoundingClientRect(); if (/hidden|clip/.test(s.overflowX)) { l = Math.max(l, q.left); x = Math.min(x, q.right); } if (/hidden|clip/.test(s.overflowY)) { t = Math.max(t, q.top); y = Math.min(y, q.bottom); } if (x - l < 2 || y - t < 2) return true; } } return false; };
  const controls = () => {
    const set = new Set(document.querySelectorAll(CONTROL));
    for (const [e, types] of siteClock.heard) {
      if (!e.isConnected || e === document.body || e === document.documentElement || !PRESS.some((t) => types.has(t))) continue;
      if (set.has(e)) continue;
      // A box that listens for what is in it: the things in it are the controls. With none in it, it is one itself.
      if (e.querySelector(CONTROL)) { for (const c of e.querySelectorAll('[data-st],[data-id],[data-i],[data-k],[data-p],[data-n]')) if (!set.has(c) && !c.closest(CONTROL) && !c.querySelector(CONTROL) && getComputedStyle(c).cursor === 'pointer') set.add(c); } else if (!(e.parentElement && [...set].some((x) => x !== e && x.contains(e)))) set.add(e);
    }
    const list = [];
    for (const e of set) {
      if (tag(e) === 'svg' && e.closest('a,button')) continue;
      if (!visible(e) || folded(e)) continue;
      list.push(e);
    }
    list.sort((a, b) => a.compareDocumentPosition(b) & 4 ? -1 : 1);
    named(); give(list);
    return list;
  };
  const around = (e) => { const h = home(e); return h && h !== e ? '#' + h.id : h === e && e.parentElement && home(e.parentElement) ? '#' + home(e.parentElement).id : ''; };
  // Every thing has one name, given when it is first there, seen or not: where it stands, what it is, its words. Things of the
  // same name are told apart by where they lead, then by their order on the page. One that a script makes anew in the place
  // of another takes over its name.
  const names = new WeakMap(), holder = new Map();
  const give = (all) => {
    const groups = new Map();
    for (const e of all) if (!names.has(e)) { const b = `${around(e) ? around(e) + ' ' : ''}${kindOf(e)} "${words(e).slice(0, 60)}"`; if (!groups.has(b)) groups.set(b, []); groups.get(b).push(e); }
    for (const [b, l] of groups) {
      const by = l.length > 1 && l.some((e) => to(e) !== to(l[0])) ? (e) => `${b} to ${to(e).split('/').pop().slice(0, 60) || 'the front'}` : () => b, used = new Map();
      for (const e of l) { const x = by(e); let k = (used.get(x) || 0) + 1, name; for (;; k++) { name = k > 1 ? `${x}, number ${k}` : x; const h = holder.get(name)?.deref(); if (!h || !h.isConnected) break; } used.set(x, k); names.set(e, name); holder.set(name, new WeakRef(e)); known.set(e, ++count); }
    }
  };
  const named = () => { give(document.querySelectorAll(CONTROL)); };
  const describe = (e) => ({ n: known.get(e), name: names.get(e), kind: kindOf(e), words: words(e), where: around(e), id: e.id || '', cls: cls(e)[0] || '', href: tag(e) === 'a' ? to(e) : '', listens: [...(siteClock.heard.get(e) || [])], disabled: !!e.disabled });
  const byNumber = (n) => { for (const e of document.querySelectorAll('*')) if (known.get(e) === n) return e; return null; };
  const at = new Map();
  const find = (n) => { const c = at.get(n)?.deref(); if (c && c.isConnected) return c; const e = byNumber(n); if (e) at.set(n, new WeakRef(e)); return e; };

  // A point of the thing that a finger can hit, after it was brought into the window. Else what lies over it.
  const spot = (n) => {
    const e = find(n), y0 = scrollY; if (!e || !visible(e)) return { gone: true };
    const r0 = e.getBoundingClientRect();
    if (r0.top < 90 || r0.bottom > innerHeight - 90) { let fixed = false, slides = false; for (let a = e; a; a = a.parentElement) { const s = getComputedStyle(a); if (a !== e && /auto|scroll/.test(s.overflowY) && a.scrollHeight > a.clientHeight + 1) slides = true; if (/fixed|sticky/.test(s.position)) { fixed = true; break; } } if (!fixed || slides || r0.bottom < 0 || r0.top > innerHeight) e.scrollIntoView({ block: r0.height > innerHeight * .7 ? 'start' : 'center', inline: 'nearest' }); }
    const r1 = e.getBoundingClientRect(); if (r1.right < 4 || r1.left > innerWidth - 4) e.scrollIntoView({ block: 'nearest', inline: 'center' });
    const ears = (x) => { for (let a = x; a; a = a.parentElement) if (siteClock.heard.has(a) && a !== document.body && a !== document.documentElement) return a; return null; };
    const list = [...e.getClientRects()].filter((r) => r.width > 1 && r.height > 1).concat(e.getBoundingClientRect()); let over = null;
    const other = (h) => { const c = h.closest(CONTROL); return c && c !== e && !c.contains(e) && !e.contains(c); };
    for (const r of list) for (const [u, v] of [[.5, .5], [.3, .5], [.7, .5], [.5, .25], [.5, .75], [.1, .5], [.9, .5], [.5, .1], [.1, .1], [.9, .9]]) {
      const x = r.left + r.width * u, y = r.top + r.height * v; if (x < 0 || y < 0 || x > innerWidth || y > innerHeight) continue;
      const h = document.elementFromPoint(x, y); if (!h) continue;
      if (h === e || e.contains(h) && !other(h) || h.closest('label')?.control === e || (!other(h) && h.closest('[data-st]') && e.dataset.st && h.closest('[data-st]').dataset.st === e.dataset.st)) return { x, y, w: r.width, h: r.height, l: r.left, t: r.top, moved: scrollY !== y0 };
      over ||= h;
    }
    const ear = ears(e), h = document.elementFromPoint(list[0].left + list[0].width / 2, list[0].top + list[0].height / 2);
    if (h && ear && ear.contains(h) && ear !== e && !other(h)) return { x: list[0].left + list[0].width / 2, y: list[0].top + list[0].height / 2, w: list[0].width, h: list[0].height, l: list[0].left, t: list[0].top };
    return { over: over ? place(over) : 'the edge of the window' };
  };

  // Where the reader stands: the heading at or before the first words in the window, and those words.
  const heading = (y, e) => { let best = null; for (const h of document.querySelectorAll('h1,h2,h3,h4')) { if (!visible(h) || h.closest('[popover],dialog,nav.cr')) continue; if (e ? h === e || e.contains(h) || h.compareDocumentPosition(e) & 4 : h.getBoundingClientRect().top <= y) { if (e && e.contains(h) && e !== h) { best = h; break; } best = h; } } return best ? own(best.innerText) : 'the top of the page'; };
  const landing = () => {
    const name = decodeURIComponent(location.hash.slice(1).split(':~:')[0] || ''); const e = name && (document.getElementById(name) || document.getElementsByName(name)[0]);
    const title = own(document.title), head = own(document.querySelector('h1')?.innerText || '');
    const open = [...document.querySelectorAll('[popover]:popover-open,dialog[open],[aria-modal=true]')].find(visible);
    const o = { title, h1: head };
    if (open) o.opens = short(open.innerText, 90);
    // A part of the appendix stands behind a row that opens it. The reader comes out at the row: what counts is that it is open, and which.
    const part = /^apx2-/.test(name) ? name : e && e.dataset?.apx2Part ? 'apx2-' + e.dataset.apx2Part : '', row = part && document.getElementById(part);
    if (row && visible(row)) { const x = row.querySelector('[aria-expanded]')?.getAttribute('aria-expanded') === 'true'; let n = row.nextElementSibling; while (n && !visible(n)) n = n.nextElementSibling; o.heading = `appendix ${own(row.innerText)}`; if (x && n) o.words = short(n.innerText || '', 70); if (!x) o.shut = true; const r = row.getBoundingClientRect(); if (r.top > innerHeight - 20 || r.bottom < 0) o.away = true; }
    else if (e && visible(e)) { const r = e.getBoundingClientRect(); o.heading = heading(0, e); o.words = short(e.innerText || e.textContent || e.nextElementSibling?.innerText || '', 70); if (r.top > innerHeight - 20 || r.bottom < 0) o.away = true; }
    else { o.heading = scrollY > 40 ? heading(innerHeight * .4) : 'the top of the page'; if (name) o.lost = true; }
    return o;
  };

  // A drawing on a canvas as 64 grey steps, for a comparison that forgives a hair.
  const grey = (c) => { try { const k = document.createElement('canvas'); k.width = k.height = 8; const g = k.getContext('2d', { willReadFrequently: true }); g.fillStyle = '#fff'; g.fillRect(0, 0, 8, 8); g.imageSmoothingQuality = 'high'; g.drawImage(c, 0, 0, 8, 8); const d = g.getImageData(0, 0, 8, 8).data; let s = ''; for (let i = 0; i < d.length; i += 4) s += Math.round((d[i] * .3 + d[i + 1] * .59 + d[i + 2] * .11) / 17).toString(16); return s; } catch { return 'cannot be read'; } };
  const canvases = () => [...document.querySelectorAll('canvas')].filter(visible).map((c) => [place(c), grey(c)]);
  // What stays over a third of the window or more, whatever the reader scrolls to.
  const covered = () => { const takes = new Map(); let n = 0; for (let y = 5; y < innerHeight; y += innerHeight / 12) for (let x = 5; x < innerWidth; x += innerWidth / 8) { n++; for (let e = document.elementFromPoint(x, y); e && e !== document.body; e = e.parentElement) if (getComputedStyle(e).position === 'fixed') { takes.set(e, (takes.get(e) || 0) + 1); break; } } const [e, k] = [...takes].sort((a, b) => b[1] - a[1])[0] || [0, 0]; return k / n > .33 ? `"${short(e.innerText || place(e), 60)}" lies over ${Math.round(k / n * 20) * 5} percent` : ''; };
  const overlays = () => [...document.querySelectorAll('[popover],dialog,[aria-modal=true],[role=dialog]')].filter(visible);
  // A box that lies over the page is whole: inside the window or able to scroll, its pictures there, no word cut or run out.
  const fits = () => {
    const root = overlays().at(-1); if (!root) return null;
    const bad = [], range = document.createRange(), walk = document.createTreeWalker(root, NodeFilter.SHOW_TEXT), W = innerWidth, cut = (n, by) => bad.push(`"${own(n.data).slice(0, 50)}" is cut or runs out by ${Math.round(by)} points`);
    const slides = (e, way) => { for (let p = e; p && p !== document.body; p = p.parentElement) if (/auto|scroll/.test(getComputedStyle(p)['overflow' + way])) return true; return false; };
    let read = 0;
    for (let n; (n = walk.nextNode()) && bad.length < 3;) {
      const e = n.parentElement; if (!n.data.trim() || !e.checkVisibility({ opacityProperty: true, visibilityProperty: true }) || e.closest('script,style,svg')) continue;
      const s = getComputedStyle(e); if (/rect\(0|inset\(50/.test(s.clip + s.clipPath) || e.offsetWidth <= 2 && s.display !== 'inline') continue;
      range.selectNodeContents(n); read++;
      for (const r of range.getClientRects()) {
        if (r.width < 2) continue;
        let by = Math.max(r.right - W, -r.left), scrolls = false;
        for (let p = e; p && root.contains(p); p = p.parentElement) { const q = getComputedStyle(p), c = p.getBoundingClientRect(); if (q.display === 'inline') continue; if (/auto|scroll/.test(q.overflowX) && p.scrollWidth > p.clientWidth + 1) scrolls = true; if (!scrolls && q.overflowX !== 'visible' && q.textOverflow !== 'ellipsis') by = Math.max(by, r.right - c.right, c.left - r.left); }
        if (by > 2 && !scrolls) { cut(n, by); break; }
      }
      if (s.whiteSpace === 'nowrap' && s.overflowX === 'hidden' && s.textOverflow !== 'ellipsis' && e.scrollWidth > e.clientWidth + 2) cut(n, e.scrollWidth - e.clientWidth);
    }
    const box = [root, ...root.querySelectorAll('*')].find((e) => { const s = getComputedStyle(e), r = e.getBoundingClientRect(); return r.width > 40 && r.height > 40 && (s.backgroundColor !== 'rgba(0, 0, 0, 0)' || parseFloat(s.borderTopWidth) > 0); }) || root, r = box.getBoundingClientRect();
    if (r.left < -1 || r.right > W + 1) bad.push('it stands partly beside the window');
    if ((r.top < -1 || r.bottom > innerHeight + 2) && !slides(box, 'Y') && ![...box.querySelectorAll('*')].some((e) => /auto|scroll/.test(getComputedStyle(e).overflowY))) bad.push('its end cannot be reached');
    for (const i of root.querySelectorAll('img')) if (visible(i) && i.complete && !i.naturalWidth && (i.currentSrc || i.src)) bad.push(`its picture ${file(i.currentSrc || i.src)} does not show`);
    return { box: place(root), name: root.id ? '#' + root.id : place(root), bad, read };
  };
  window.siteEyes = { covered, type, met: () => [...met], unmet, fits, named, overlays, see, controls: () => controls().map(describe), describe: (n) => { const e = find(n); return e && describe(e); }, find, spot, landing, canvases, visible, short, own, hash, words, place };
})();
