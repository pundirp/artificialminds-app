// Runs inside the page. Returns { faults: [{kind, where, words, by, box}], labels: [[words, size]], texts }.
// The whole page, or the elements in window.__measureOnly alone (an open part of the appendix).
// Kinds:
//   SIDEWAYS  the document is wider than its window, whether or not the reader clips it
//   OFFSCREEN words past the window's side, with no box a finger could scroll
//   BOX       a button, table, field, figure or panel past the window's side
//   CUT       words cut by a box that hides what runs over it, or by the edge of their drawing
//   OVER      words printed over other words
//   BROKEN    a word broken in its middle inside a figure, a table or a button
//   SPILL     words that run out of the side of their button
(() => {
  const roots = window.__measureOnly || [document.body];
  const W = document.documentElement.clientWidth, faults = [], texts = [], range = document.createRange(), css = new Map();
  const style = (e) => { let s = css.get(e); if (!s) css.set(e, s = getComputedStyle(e)); return s; };
  const add = (kind, e, words, by, r) => faults.push({ kind, where: name(e), words: words.replace(/\s+/g, ' ').trim().slice(0, 60), by: Math.round(by * 10) / 10, box: [r.left, r.top + scrollY, r.right - r.left, r.bottom - r.top].map(Math.round) });
  // The nearest thing with a name: "#fig-3 > .bar-label"
  function name(e) {
    const own = e.id ? '#' + e.id : (e.getAttribute('class') || '').trim() ? '.' + e.getAttribute('class').trim().split(/\s+/)[0] : e.tagName.toLowerCase();
    const home = e.parentElement && e.parentElement.closest('[id]');
    return (home ? '#' + home.id + ' > ' : '') + own;
  }
  // #unseen, in the loop over the words: Human or Machine? lays all its cards on top of each other there, unseen, for the height of the tallest.
  // #stage .front .band: the author, who waits under the words of the card until there is a guess. Passed over only while the page hides that band.
  // Not for the eye, or not part of the page as the app shows it: hidden, see-through, one point wide for VoiceOver,
  // or laid out of flow over the page (a pinned bar stands over words by design).
  const hidden = new Map();
  function out(e) {
    if (!e || e === document.documentElement) return false;
    if (hidden.has(e)) return hidden.get(e);
    const s = style(e), r = e.getBoundingClientRect();
    const v = s.display === 'none' || s.visibility !== 'visible' && !e.children.length || +s.opacity < .1 || s.position === 'fixed' || s.position === 'sticky'
      || /rect\(0|rect\(1px|inset\(50/.test(s.clip + s.clipPath) || ((r.width <= 2 || r.height <= 2) && s.overflowX !== 'visible')
      || e.matches('#site-menu, #site-menu-all, #share-panel, .am-hide, .menu-open, .modal, script, style, noscript') || out(e.parentElement);
    hidden.set(e, v);
    return v;
  }
  // The boxes that can cut e: every ancestor that hides or scrolls what runs over it and really holds e.
  const holders = new Map();
  function cutters(e) {
    if (holders.has(e)) return holders.get(e);
    const list = [];
    let free = style(e).position === 'absolute', lines = false;
    for (let p = e; p && p !== document.body && p !== document.documentElement; p = p.parentElement) {
      const s = style(p);
      if (s.webkitLineClamp && s.webkitLineClamp !== 'none') lines = true;       // cut to a number of lines, by design
      if (p === e && s.display === 'inline') continue;
      if (free && p !== e && s.position === 'static' && s.transform === 'none') continue;
      if (p.ownerSVGElement) continue;
      if (/hidden|clip/.test(s.overflowX + s.overflowY) || /auto|scroll/.test(s.overflowX + s.overflowY)) {
        if (!(p.tagName.toLowerCase() === 'svg')) list.push({ p, r: p.getBoundingClientRect(), x: s.overflowX, y: s.overflowY, fades: fades(p, s), dots: s.textOverflow === 'ellipsis' });
      }
      if (p !== e || s.position !== 'static') free = s.position === 'absolute' ? true : s.position === 'static' ? free && s.transform === 'none' : false;
    }
    const v = { list, lines };
    holders.set(e, v);
    return v;
  }
  // A box that fades its last line out shows a part of a longer text by design (A Likely Story's folded passages).
  function fades(p, s) {
    if (/gradient/.test(s.webkitMaskImage || s.maskImage || '')) return true;
    return ['::before', '::after'].some((x) => { const q = getComputedStyle(p, x); return q.content !== 'none' && q.position === 'absolute' && q.bottom === '0px' && /gradient/.test(q.backgroundImage); });
  }
  // The part of a line's box that holds its letters, from the top of a capital to the foot of a "g". The box itself is as
  // tall as the font asks for, 1.2 to 1.4 times the size, and the boxes of two lines set close touch where no ink does.
  const pen = document.createElement('canvas').getContext('2d'), inks = new Map();
  function ink(e, q) {
    const s = style(e), key = [s.fontStyle, s.fontWeight, '100px', s.fontFamily].join(' ');
    if (!inks.has(key)) { pen.font = key; const m = pen.measureText('Hg'), all = m.fontBoundingBoxAscent + m.fontBoundingBoxDescent; inks.set(key, [(m.fontBoundingBoxAscent - 70) / all, (m.fontBoundingBoxAscent + 21) / all]); }
    const [from, to] = inks.get(key), high = q.bottom - q.top;
    return [q.top + high * from, q.top + high * to];
  }
  const outerSVG = (e) => { let o = e.ownerSVGElement; while (o && o.parentElement && o.parentElement.closest('svg')) o = o.parentElement.closest('svg'); return o; };
  const turned = (e) => { const m = e.ownerSVGElement && e.getScreenCTM && e.getScreenCTM(); return !!m && Math.abs(m.b) > .02; };

  // The reader clips a page at its sides, so that it never pans. The clip hides a part that is too wide and does not
  // cure it, so the document's width is read with the clip lifted for a moment.
  const lift = document.createElement('style');
  lift.textContent = 'html, body { overflow-x: visible !important; }';
  document.head.append(lift);
  const full = document.documentElement.scrollWidth;
  if (full > W + 1) {
    // Every part that runs past the side, and not the widest alone: one that is known must not hide another. A part
    // inside such a part counts when it reaches further still.
    const reach = new Map();
    let found = false;
    for (const e of document.body.querySelectorAll('*')) {
      const up = reach.get(e.parentElement) || W;
      reach.set(e, up);
      if (e.ownerSVGElement || out(e)) continue;
      const r = e.getBoundingClientRect(), x = r.width ? Math.min(r.right, ...cutters(e.parentElement).list.filter((c) => c.x !== 'visible').map((c) => c.r.right)) : 0;
      if (x > up + 1) { reach.set(e, x); found = true; add('SIDEWAYS', e, 'runs past the side', x - W, r); }
    }
    if (!found) add('SIDEWAYS', document.body, 'the page is wider than its window', full - W, document.body.getBoundingClientRect());
  }
  lift.remove();

  const words = roots.flatMap((root) => { const all = [], walk = document.createTreeWalker(root, NodeFilter.SHOW_TEXT); for (let n; (n = walk.nextNode());) all.push(n); return all; });
  for (const n of words) {
    const e = n.parentElement;
    if (!n.data.trim() || !e || out(e) || e.closest('#unseen')) continue;
    const author = e.closest('#stage .front .band');
    if (author && style(author).visibility === 'hidden') continue;
    range.selectNodeContents(n);
    const drawing = outerSVG(e), { list, lines } = cutters(drawing ? drawing.parentElement : e), tilt = turned(e);
    if (lines) continue;
    for (const q of range.getClientRects()) {
      if (q.width < 2 || q.height < 4) continue;
      const before = faults.length;
      let l = q.left, r = q.right, [a, b] = tilt ? [q.top, q.bottom] : ink(e, q), gone = false, scrolls = false, dots = false;
      if (drawing) {
        const d = drawing.getBoundingClientRect(), over = Math.max(r - d.right, d.left - l), down = Math.max(b - d.bottom, d.top - a);
        if (style(drawing).overflowX !== 'visible' && (over > 3 || down > (b - a) * .2 + 1)) add('CUT', e, n.data, Math.max(over, down), q);
      }
      for (const c of list) {
        const across = /auto|scroll/.test(c.x), along = /auto|scroll/.test(c.y);
        if (b <= c.r.top + 2 || a >= c.r.bottom - 2 || r <= c.r.left + 1 || l >= c.r.right - 1) { gone = true; if (across || along) scrolls = true; break; }
        if (!across && c.x !== 'visible' && !scrolls && !c.dots) { const by = Math.max(r - c.r.right, c.r.left - l); if (by > 2) add('CUT', e, n.data, by, q); }
        if (!along && c.y !== 'visible' && !scrolls && !c.fades) { const by = Math.max(b - c.r.bottom, c.r.top - a); if (by > (b - a) * .15 + 1) add('CUT', e, n.data, by, q); }
        if (across || along) scrolls = true;
        if (c.dots && c.p.matches('.pile .bit')) dots = true;      // the first words of a card end in dots, on the last screen of Human or Machine?
        l = Math.max(l, c.r.left); r = Math.min(r, c.r.right); a = Math.max(a, c.r.top); b = Math.min(b, c.r.bottom);
      }
      if (gone) continue;
      const right = dots ? r : q.right;
      if (!scrolls && faults.length === before && (right > W + 1 || q.left < -1)) add('OFFSCREEN', e, n.data, Math.max(right - W, -q.left), q);
      texts.push({ e, n, t: n.data, l, r, a, b, tilt, svg: !!drawing, home: e.closest('figure, table, .panel, .stage, .choices') || drawing });
    }
    if (!drawing && style(e).hyphens !== 'auto' && e.closest('figure, table, button')) {
      for (const m of n.data.matchAll(/[\p{L}\p{N}\u2019']{2,}/gu)) {
        range.setStart(n, m.index); range.setEnd(n, m.index + m[0].length);
        const q = [...range.getClientRects()].filter((x) => x.width > 0);
        // a drop cap is a box of its own, taller than its word
        if (q.length > 1 && q[0].height < q[q.length - 1].height * 1.4 && q[q.length - 1].top - q[0].top > 6) add('BROKEN', e, m[0], q.length, q[0]);
      }
    }
  }

  texts.sort((x, y) => x.a - y.a);
  for (let i = 0; i < texts.length; i++) for (let j = i + 1; j < texts.length && texts[j].a < texts[i].b - 1; j++) {
    const x = texts[i], y = texts[j];
    if (x.n === y.n || x.tilt || y.tilt || (!x.svg && (x.e.contains(y.e) || y.e.contains(x.e)))) continue;
    if (x.e.closest('sup, sub, rt') || y.e.closest('sup, sub, rt')) continue;
    const wide = Math.min(x.r, y.r) - Math.max(x.l, y.l), high = Math.min(x.b, y.b) - y.a;
    if (wide <= 3 || high <= .25 * Math.min(x.b - x.a, y.b - y.a)) continue;
    if (x.t.trim() === y.t.trim() && Math.abs(x.l - y.l) < 2 && Math.abs(x.a - y.a) < 2) continue;      // the same words twice, one the other's edge
    add('OVER', x.e, x.t.trim().slice(0, 28) + ' / ' + y.t.trim().slice(0, 28), wide, { left: Math.min(x.l, y.l), right: Math.max(x.r, y.r), top: x.a, bottom: Math.max(x.b, y.b) });
  }

  const boxes = 'button, summary, input, textarea, table, [role=slider], figure, figcaption, figure svg, h1, .panel, .stage, .choices, .xc';
  for (const e of roots.flatMap((root) => [root, ...root.querySelectorAll(boxes)]).filter((x) => x.matches(boxes))) {
    if (out(e) || cutters(e.parentElement).list.some((c) => /auto|scroll/.test(c.x))) continue;
    const r = e.getBoundingClientRect();
    if (r.width && r.height && (r.right > W + 2 || r.left < -2)) add('BOX', e, e.textContent || e.tagName, Math.max(r.right - W, -r.left), r);
  }
  for (const t of texts) {
    const e = t.svg ? null : t.e.closest('button'), r = e && e.getBoundingClientRect(), by = e ? Math.max(t.r - r.right, r.left - t.l) : 0;
    if (by > 2) add('SPILL', e, t.t, by, r);
  }
  const labels = roots.flatMap((root) => [...root.querySelectorAll('svg text')]).map((t) => [t.textContent.trim().slice(0, 40), out(t) ? 0 : parseFloat(getComputedStyle(t).fontSize), name(t)]);
  return { faults, labels, texts: texts.length };
})()
