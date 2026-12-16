// In-page measurement. Called as page.evaluate(measure, opts). Returns compact JSON.
(opts) => {
  const vw = document.documentElement.clientWidth, vh = innerHeight;
  const sx = scrollX, sy = scrollY;
  const out = { vw, vh, docSW: document.documentElement.scrollWidth, bodySW: document.body.scrollWidth, docH: document.documentElement.scrollHeight };
  const cssPath = (el) => {
    const parts = [];
    for (let e = el; e && e.nodeType === 1 && parts.length < 4; e = e.parentElement) {
      let s = e.tagName.toLowerCase();
      if (e.id) { s += '#' + e.id; parts.unshift(s); break; }
      const c = (typeof e.className === 'string' ? e.className : (e.getAttribute('class') || '')).trim().split(/\s+/).filter(Boolean).slice(0, 2);
      if (c.length) s += '.' + c.join('.');
      parts.unshift(s);
    }
    return parts.join('>');
  };
  const cs = (e) => getComputedStyle(e);
  const visible = (e) => {
    const s = cs(e);
    if (s.display === 'none' || s.visibility === 'hidden' || +s.opacity === 0) return false;
    const r = e.getBoundingClientRect();
    return r.width > 0.5 && r.height > 0.5;
  };
  // whether any ancestor hides the element (display none handled by zero rect)
  const hiddenByAncestor = (e) => { for (let a = e; a; a = a.parentElement) { const s = cs(a); if (s.visibility === 'hidden' || +s.opacity === 0) return true; } return false; };
  const all = Array.from(document.body.querySelectorAll('*'));
  const scrollAnc = (e) => {
    for (let a = e.parentElement; a && a !== document.body; a = a.parentElement) {
      const s = cs(a);
      if (s.overflowX !== 'visible') return { el: a, ox: s.overflowX };
    }
    return null;
  };
  // 1. elements leaving the viewport horizontally
  const off = [], seen = new Set();
  const scrollers = [], clipped = [];
  for (const e of all) {
    if (['SCRIPT', 'STYLE', 'BR', 'WBR'].includes(e.tagName)) continue;
    const r = e.getBoundingClientRect();
    if (r.width < 0.5 || r.height < 0.5) continue;
    const s = cs(e);
    if (s.position === 'fixed' && (s.visibility === 'hidden' || +s.opacity === 0)) continue;
    if (s.overflowX !== 'visible' && e.scrollWidth > e.clientWidth + 2 && e.clientWidth > 0) {
      const item = { sel: cssPath(e), sw: e.scrollWidth, cw: e.clientWidth, ox: s.overflowX, top: Math.round(r.top + sy), h: Math.round(r.height) };
      if (s.overflowX === 'auto' || s.overflowX === 'scroll') scrollers.push(item);
      else if (!(s.textOverflow === 'ellipsis')) clipped.push(Object.assign(item, { kind: 'x' }));
      else clipped.push(Object.assign(item, { kind: 'ellipsis' }));
    }
    if ((s.overflowY === 'hidden' || s.overflowY === 'clip') && e.scrollHeight > e.clientHeight + 3 && e.clientHeight > 0 && e.tagName !== 'HTML' && e.tagName !== 'BODY') {
      if (visible(e) && (e.innerText || '').trim().length > 0) clipped.push({ sel: cssPath(e), kind: 'y', sh: e.scrollHeight, ch: e.clientHeight, top: Math.round(r.top + sy) });
    }
    if (r.right > vw + 1 || r.left < -1) {
      if (!visible(e) || hiddenByAncestor(e)) continue;
      let skip = false;
      for (const p of seen) if (p.contains(e)) { skip = true; break; }
      if (skip) continue;
      const a = scrollAnc(e);
      if (a) {
        const ar = a.el.getBoundingClientRect();
        if (ar.right <= vw + 1 && ar.left >= -1) continue; // contained by a clipping or scrolling box inside the viewport
      }
      seen.add(e);
      off.push({ sel: cssPath(e), l: Math.round(r.left), r: Math.round(r.right), top: Math.round(r.top + sy), h: Math.round(r.height), pos: s.position, txt: (e.innerText || e.getAttribute('alt') || '').trim().slice(0, 50) });
    }
  }
  out.off = off.slice(0, 30); out.offN = off.length;
  out.scrollers = scrollers.slice(0, 30); out.clipped = clipped.slice(0, 30); out.clippedN = clipped.length;
  // 2. fixed and sticky
  out.fixed = [];
  for (const e of all) {
    const s = cs(e);
    if ((s.position === 'fixed' || s.position === 'sticky') && visible(e) && !hiddenByAncestor(e)) {
      const r = e.getBoundingClientRect();
      out.fixed.push({ sel: cssPath(e), pos: s.position, x: Math.round(r.left), y: Math.round(r.top), w: Math.round(r.width), h: Math.round(r.height), z: s.zIndex, txt: (e.innerText || '').trim().slice(0, 40) });
    }
  }
  // 3. tap targets
  const taps = [];
  for (const e of document.body.querySelectorAll('a[href], button, input:not([type=hidden]), select, textarea, summary, [role=button], [role=tab], [role=slider], [tabindex="0"]')) {
    if (!visible(e) || hiddenByAncestor(e)) continue;
    const r = e.getBoundingClientRect();
    // inline link in running text: a link inside a text block with more text than the link
    const blk = e.closest('p, li, td, dd, figcaption, blockquote, h1, h2, h3, h4');
    const inline = e.tagName === 'A' && blk && blk.textContent.trim().length > e.textContent.trim().length + 2;
    const sup = !!e.closest('sup');
    if (r.width < 44 || r.height < 44) taps.push({ sel: cssPath(e), tag: e.tagName, w: Math.round(r.width), h: Math.round(r.height), inline, sup, top: Math.round(r.top + sy), txt: (e.textContent || e.value || e.getAttribute('aria-label') || '').trim().slice(0, 30) });
  }
  out.tapsSmall = taps.filter(t => !t.inline && !t.sup).slice(0, 60); out.tapsSmallN = taps.filter(t => !t.inline && !t.sup).length;
  out.tapsInlineN = taps.filter(t => t.inline || t.sup).length;
  out.tapsSupSample = taps.filter(t => t.sup).slice(0, 3);
  // 4. overlaps: text line boxes of unrelated elements, and text over pictures
  if (opts.overlap) {
    const boxes = [];
    const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
    const rng = document.createRange();
    let n;
    while ((n = walker.nextNode())) {
      if (!n.textContent.trim()) continue;
      const el = n.parentElement;
      if (!el || ['SCRIPT', 'STYLE', 'NOSCRIPT', 'TITLE'].includes(el.tagName)) continue;
      if (el.closest('svg')) continue;
      if (!visible(el) || hiddenByAncestor(el)) continue;
      rng.selectNodeContents(n);
      for (const r of rng.getClientRects()) if (r.width > 2 && r.height > 2) boxes.push({ el, t: 'text', x: r.left, y: r.top + sy, w: r.width, h: r.height });
    }
    for (const e of document.body.querySelectorAll('img, svg, canvas, video, input, button, select, textarea, iframe')) {
      if (e.closest('svg') && e.tagName !== 'svg') continue;
      if (!visible(e) || hiddenByAncestor(e)) continue;
      const r = e.getBoundingClientRect();
      boxes.push({ el: e, t: e.tagName.toLowerCase(), x: r.left, y: r.top + sy, w: r.width, h: r.height });
    }
    const bins = new Map(), B = 40;
    boxes.forEach((b, i) => { for (let k = Math.floor(b.y / B); k <= Math.floor((b.y + b.h) / B); k++) { if (!bins.has(k)) bins.set(k, []); bins.get(k).push(i); } });
    const hits = [], done = new Set();
    for (const [, list] of bins) for (let i = 0; i < list.length; i++) for (let j = i + 1; j < list.length; j++) {
      const a = boxes[list[i]], b = boxes[list[j]];
      if (a.el === b.el || a.el.contains(b.el) || b.el.contains(a.el)) continue;
      if (a.t !== 'text' && b.t !== 'text') continue;
      const ix = Math.min(a.x + a.w, b.x + b.w) - Math.max(a.x, b.x), iy = Math.min(a.y + a.h, b.y + b.h) - Math.max(a.y, b.y);
      if (ix < 4 || iy < Math.min(a.h, b.h) * 0.35) continue;
      // a text box on a picture that is the text's own background (both inside one figure with the text absolutely placed) is still reported; the reader decides
      const key = cssPath(a.el) + '|' + cssPath(b.el);
      if (done.has(key)) continue; done.add(key);
      hits.push({ a: cssPath(a.el), at: a.t === 'text' ? (a.el.textContent || '').trim().slice(0, 30) : a.t, b: cssPath(b.el), bt: b.t === 'text' ? (b.el.textContent || '').trim().slice(0, 30) : b.t, y: Math.round(Math.max(a.y, b.y)), x: Math.round(Math.max(a.x, b.x)), ix: Math.round(ix), iy: Math.round(iy) });
    }
    out.overlaps = hits.slice(0, 40); out.overlapsN = hits.length;
  }
  // 5. the top of the page
  const pick = (q) => { const e = document.querySelector(q); if (!e || !visible(e)) return null; const r = e.getBoundingClientRect(); return { sel: cssPath(e), x: Math.round(r.left), y: Math.round(r.top + sy), w: Math.round(r.width), h: Math.round(r.height), txt: (e.innerText || '').trim().replace(/\s+/g, ' ').slice(0, 80) }; };
  let h1 = null; for (const e of document.querySelectorAll('h1')) if (visible(e) && !e.closest('nav, #site-menu, #site-menu-all')) { h1 = e; break; }
  out.top = { h1: h1 ? pick('h1') : null };
  if (h1) {
    // the first ten visible blocks from the top of the page
    const blocks = [];
    for (const e of document.body.querySelectorAll('h1, h2, p, figure, img, time, .dateline, .am-belongs, header > *, .byline, .dek, .standfirst, .sub, .lede, .runhead, nav')) {
      if (!visible(e) || hiddenByAncestor(e)) continue;
      const r = e.getBoundingClientRect();
      if (r.top + sy > (h1.getBoundingClientRect().bottom + sy) + 500) continue;
      blocks.push({ sel: cssPath(e), x: Math.round(r.left), y: Math.round(r.top + sy), w: Math.round(r.width), h: Math.round(r.height), ta: cs(e).textAlign, txt: (e.innerText || e.getAttribute('alt') || '').trim().replace(/\s+/g, ' ').slice(0, 60) });
    }
    out.top.blocks = blocks.slice(0, 16);
  }
  out.belongs = Array.from(document.querySelectorAll('.am-belongs')).map(e => { const r = e.getBoundingClientRect(); return { y: Math.round(r.top + sy), x: Math.round(r.left), w: Math.round(r.width), h: Math.round(r.height), txt: e.innerText.trim(), visible: visible(e) }; });
  // first visible pixel content: the top of the first visible element with content
  let first = 1e9; for (const e of document.body.querySelectorAll('img, svg, h1, h2, p, figure, canvas')) { if (!visible(e) || hiddenByAncestor(e)) continue; const r = e.getBoundingClientRect(); first = Math.min(first, r.top + sy); }
  out.firstContentY = Math.round(first);
  // 8. the site's own chrome that must not show in the reader (menu, share panel, arrow image, home links)
  const chromeSel = '.menu-open, .site-menu, #site-menu, #site-menu-all, #share-panel, .sp-end, .sp-endbtn, .sp-endmail, .m2-share, .m2-util, [popover], .am-ar, img[src*="am-back"], img[src*="am-menu"], img[src*="am-share"], .runhead, .topnav, .backnav';
  out.chrome = [];
  for (const e of document.querySelectorAll(chromeSel)) {
    if (!visible(e) || hiddenByAncestor(e)) continue;
    const r = e.getBoundingClientRect();
    out.chrome.push({ sel: cssPath(e), y: Math.round(r.top + sy), x: Math.round(r.left), w: Math.round(r.width), h: Math.round(r.height), txt: (e.innerText || e.getAttribute('aria-label') || e.getAttribute('src') || '').trim().replace(/\s+/g, ' ').slice(0, 50) });
  }
  out.chrome = out.chrome.slice(0, 30);
  out.homeLinks = [];
  for (const a of document.querySelectorAll('a[href]')) {
    let u; try { u = new URL(a.href); } catch (e) { continue; }
    if (!/^\/(index\.html)?$/.test(u.pathname) || u.hash) continue;
    if (!visible(a) || hiddenByAncestor(a)) continue;
    const r = a.getBoundingClientRect();
    out.homeLinks.push({ sel: cssPath(a), y: Math.round(r.top + sy), txt: (a.innerText || '').trim().slice(0, 40) });
  }
  // 9. the end of the page: where the last text ends, against the document's end
  {
    let last = 0, lastTxt = '';
    const w2 = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT); const rg = document.createRange(); let n2;
    while ((n2 = w2.nextNode())) {
      if (!n2.textContent.trim()) continue; const el = n2.parentElement;
      if (!el || ['SCRIPT', 'STYLE', 'NOSCRIPT'].includes(el.tagName)) continue;
      if (!visible(el) || hiddenByAncestor(el)) continue;
      if (getComputedStyle(el).position === 'fixed') continue;
      rg.selectNodeContents(n2); const r = rg.getBoundingClientRect();
      if (r.height > 1 && r.bottom + sy > last) { last = r.bottom + sy; lastTxt = n2.textContent.trim().slice(0, 50); }
    }
    out.end = { lastTextBottom: Math.round(last), lastTxt, docH: document.documentElement.scrollHeight };
  }
  // 6. fonts
  out.fontsBad = Array.from(document.fonts || []).filter(f => f.status === 'error').map(f => f.family + ' ' + f.weight + ' ' + f.style);
  const fam = (q) => { const e = document.querySelector(q); return e ? cs(e).fontFamily.split(',')[0] + ' ' + cs(e).fontSize : null; };
  out.fontUse = { p: fam('main p, article p, p'), h1: h1 ? cs(h1).fontFamily.split(',')[0] + ' ' + cs(h1).fontSize : null, root: cs(document.documentElement).fontSize };
  // 7. broken images (loaded ones that failed)
  out.brokenImg = Array.from(document.images).filter(i => i.complete && i.naturalWidth === 0 && (i.currentSrc || i.src) && visible(i)).map(i => (i.currentSrc || i.src).slice(-80));
  return out;
}
