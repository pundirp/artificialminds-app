// Runs inside a page that has been read through once. It compares the letters that stand in the page with the letters that a
// reader can see, and gives back { letters, seen, lost: [{ why, where, words, letters, box }] }, one entry for each part of
// the page whose words cannot be seen. `waiting` holds the places whose words wait for the reader's act: waiting.json.
// A line of words is seen when it has a size, stands inside the page's sides and its boxes, is not see-through, and nothing
// that paints lies over it. The page is moved a window at a time, and every line is judged where it stands then.
(async (waiting) => {
  const flat = (s) => s.replace(/[\s\u00a0\u00ad\u200b]+/g, ' ').trim(), css = new Map(), style = (e) => { let s = css.get(e); if (!s) css.set(e, s = getComputedStyle(e)); return s; };
  const place = (e) => { const own = e.id ? '#' + e.id : (e.getAttribute('class') || '').trim() ? '.' + e.getAttribute('class').trim().split(/\s+/)[0] : e.tagName.toLowerCase(), home = e.parentElement && e.parentElement.closest('[id]'); return (home ? '#' + home.id + ' > ' : '') + own; };
  const root = document.documentElement, W = root.clientWidth, lost = new Map(), range = document.createRange();
  let letters = 0, seen = 0;
  const waits = waiting.filter((x) => !x.pair).map((x) => x.where).join(',') || null, pairs = waiting.filter((x) => x.pair).map((x) => x.where).join(',') || null;
  // A figure drawn twice, for a wide window and for a narrow one: one of the two must show.
  const twin = (e) => { const d = pairs && e.closest(pairs); if (!d) return false; for (let up = d.parentElement, k = 0; up && k < 4; up = up.parentElement, k++) if ([...up.querySelectorAll('svg,table,img,.wide')].some((x) => x !== d && !d.contains(x) && !x.contains(d) && !x.closest('[aria-hidden=true] svg') && x.checkVisibility() && x.getBoundingClientRect().width > 150)) return true; return false; };
  const add = (why, e, n, words, box) => {
    const k = why + place(e), had = lost.get(k);
    letters += n;
    if (had) { had.letters += n; return; }
    lost.set(k, { why, where: place(e), words: words.slice(0, 60), letters: n, box });
  };
  // How much of a thing shows through its own see-through ancestors.
  const solid = new Map(), clear = (e) => { if (!e || e === root) return 1; if (solid.has(e)) return solid.get(e); const v = +style(e).opacity * clear(e.parentElement); solid.set(e, v); return v; };
  const paints = (e) => { const s = getComputedStyle(e); if (+s.opacity < .6 || s.visibility !== 'visible') return false; if (/^(IMG|VIDEO|CANVAS)$/.test(e.tagName)) return true; const m = /rgba?\(([^)]+)\)/.exec(s.backgroundColor), a = m ? (m[1].split(',')[3] ?? 1) : 0; return +a > .85 || /url\(/.test(s.backgroundImage) && a > .5; };

  const lines = [], walk = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
  for (let n; (n = walk.nextNode());) {
    const e = n.parentElement, words = flat(n.data), count = words.replace(/\s/g, '').length;
    if (!count || !e || e.closest('script,style,noscript,template,option,title,desc,metadata,defs,symbol,mask,clipPath') || (waits && e.closest(waits))) continue;
    // The part that hides the words: the highest one that is hidden, so that a lost section is one fault and not a hundred.
    if (!e.checkVisibility()) { let top = e; while (top.parentElement && !top.parentElement.checkVisibility()) top = top.parentElement; if (twin(top) || twin(e)) continue; add('is not shown', top, count, words); continue; }
    if (style(e).visibility !== 'visible') { add('is hidden', e, count, words); continue; }
    if (clear(e) < .15) { let top = e; while (top.parentElement && clear(top.parentElement) < .15) top = top.parentElement; const r = top.getBoundingClientRect(); add('is see-through', top, count, words, [r.left + scrollX, r.top + scrollY, r.width, Math.min(r.height, 900)].map(Math.round)); continue; }
    // One point wide for a screen reader's ear alone: by design.
    let ear = false; for (let p = e; p && p !== document.body; p = p.parentElement) { const s = style(p); if (/rect\(0|rect\(1px|inset\(50/.test(s.clip + s.clipPath) || (s.overflowX !== 'visible' && s.position === 'absolute' && (p.offsetWidth <= 1 || p.offsetHeight <= 1))) { ear = true; break; } }
    if (ear || e.closest('[aria-hidden=true]') && e.closest('[inert]')) continue;
    if (parseFloat(style(e).fontSize) < 6 && !e.ownerSVGElement) { add('is smaller than six points', e, count, words); continue; }
    // (WebKit gives the lines of an upright text in a drawing in the wrong place, so a drawing's words are taken as one box.)
    range.selectNodeContents(n);
    const list = (e.ownerSVGElement ? [e.getBoundingClientRect()] : [...range.getClientRects()]).filter((r) => r.width > .5 && r.height > .5);
    // A drawing that holds two sets of labels, for a wide window and for a narrow one, puts one of them away.
    if (!list.length && e.ownerSVGElement && [...e.ownerSVGElement.querySelectorAll('text')].some((x) => x.textContent.trim() === e.textContent.trim() && x !== e && x.getBoundingClientRect().width > 1)) continue;
    if (!list.length) { add('has no size', e, count, words); continue; }
    const all = list.reduce((s, r) => s + r.width, 0);
    list.forEach((r, k) => lines.push({ e, n: n, k, words, count: count * r.width / all, y: r.top + scrollY }));
  }

  // Every line where it stands. Words in a strip that slides sideways count when a reader can bring them in.
  const all = document.createElement('style'); all.textContent = '*{pointer-events:auto!important}html{scroll-behavior:auto!important}'; document.head.append(all);
  const slides = (e) => { for (let p = e; p && p !== document.body; p = p.parentElement) { const s = style(p); if (/auto|scroll/.test(s.overflowX + s.overflowY) && (p.scrollWidth > p.clientWidth + 1 || p.scrollHeight > p.clientHeight + 1)) return p; } return null; };
  lines.sort((a, b) => a.y - b.y);
  // The boxes that cut what runs over them, and give a reader no way to it.
  const cutters = (e) => { const list = []; let free = false; for (let p = e; p && p !== document.body; p = p.parentElement) { const s = style(p); if (free && s.position === 'static' && s.transform === 'none') continue; if (/hidden|clip/.test(s.overflowX + s.overflowY) && !/auto|scroll/.test(s.overflowX + s.overflowY)) list.push([p.getBoundingClientRect(), s.overflowX, s.overflowY]); free = s.position === 'absolute' || (free && s.position === 'static'); } return list; };
  const clamped = (e) => { for (let p = e; p && p !== document.body; p = p.parentElement) if (style(p).webkitLineClamp && style(p).webkitLineClamp !== 'none') return true; return false; };
  const good = (l) => { letters += l.count; seen += l.count; };
  // Judges a line where it stands now. Gives back false when it does not stand in the window.
  const judge = (l, last) => {
    range.selectNodeContents(l.n);
    const r = (l.e.ownerSVGElement ? [l.e.getBoundingClientRect()] : [...range.getClientRects()]).filter((q) => q.width > .5 && q.height > .5)[l.k];
    if (!r) { add('has no size', l.e, l.count, l.words); return true; }
    const y = r.top + r.height / 2, strip = slides(l.e);
    if (r.right < 1 || r.left > W - 1) { if (strip) good(l); else add('stands beside the page', l.e, l.count, l.words); return true; }
    if ((y < 2 || y > innerHeight - 4) && !last) return false;
    if (y < 1 || y > innerHeight - 1) { if (strip) good(l); else add('cannot be reached', l.e, l.count, l.words); return true; }
    const box = [r.left + scrollX, r.top + scrollY, r.width, r.height].map(Math.round);
    let over = null;
    for (const u of [.2, .5, .8]) {
      const x = r.left + r.width * u; if (x < 1 || x > W - 1) continue;
      const stack = document.elementsFromPoint(x, y), i = stack.findIndex((q) => q === l.e || l.e.contains(q));
      const up = (i < 0 ? stack : stack.slice(0, i)).find((q) => !q.contains(l.e) && !l.e.contains(q) && paints(q));
      const cut = cutters(l.e).some(([c, ox, oy]) => (ox !== 'visible' && (x < c.left - 1 || x > c.right + 1)) || (oy !== 'visible' && (y < c.top - 1 || y > c.bottom + 1)));
      if (cut) over ||= 'cut'; else if (up) over ||= up; else { good(l); return true; }
    }
    if (!over) { good(l); return true; }
    // Words cut to a number of lines, and words in a strip that a finger can move, are not lost.
    if (clamped(l.e) || strip) { good(l); return true; }
    // A bar that stays at the foot or the head of the window lies over every line for a moment: such a line is judged again,
    // later, in the middle of the window.
    if (!last) return false;
    if (over === 'cut') { add('is cut away', l.e, l.count, l.words, box); return true; }
    const k = 'lies under ' + place(over), had = lost.get(k); letters += l.count;
    if (had) had.letters += l.count; else lost.set(k, { why: k, where: place(over), words: l.words.slice(0, 60), letters: l.count, box });
    return true;
  };
  const back = scrollY, step = Math.max(200, Math.round(innerHeight * .75));
  let left = lines;
  for (let top = 0; left.length; top += step) {
    scrollTo({ top, behavior: 'instant' });
    await new Promise((f) => setTimeout(f, 12));
    const low = scrollY + innerHeight + 300;
    left = left.filter((l) => l.y > low || !judge(l, false));
    if (top + innerHeight >= root.scrollHeight) break;
  }
  // What moves with the window, such as a note in the side column, is brought in by itself.
  for (const l of left) { l.e.scrollIntoView({ block: 'center', behavior: 'instant' }); judge(l, true); }
  // How much of the window is taken by things that stay in place while the page moves.
  scrollTo({ top: Math.min(root.scrollHeight - innerHeight, innerHeight * 1.5), behavior: 'instant' }); await new Promise((f) => setTimeout(f, 60));
  const pinned = (e) => { for (let p = e; p && p !== document.body; p = p.parentElement) if (style(p).position === 'fixed') return p; return null; };
  const takes = new Map(); let spots = 0;
  for (let y = 10; y < innerHeight; y += innerHeight / 20) for (let x = W * .1; x < W; x += W * .2) { spots++; const q = document.elementsFromPoint(x, y).find(paints), p = q && pinned(q); if (p) takes.set(p, (takes.get(p) || 0) + 1); }
  for (const [p, k] of takes) if (k / spots > .3) lost.set('takes' + place(p), { why: `takes ${Math.round(k / spots * 20) * 5} percent of the window and stays there while the page moves`, where: place(p), words: p.textContent.trim().slice(0, 60), letters: 9999 });
  all.remove(); scrollTo({ top: back, behavior: 'instant' });
  const out = [...lost.values()].map((x) => ({ ...x, letters: Math.round(x.letters) }));
  return { letters: Math.round(letters), seen: Math.round(seen), lost: out.sort((a, b) => b.letters - a.letters) };
})
