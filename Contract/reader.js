/* reader.js: the app's script inside every page the reader shows (bridge version 1).

   It runs in the app's own script world ("am") from document start, so the page's scripts share
   the DOM but cannot see this script or post to its handler (technical design, section 4).
   Messages are {v: 1, type, ...}; either side ignores what it does not know. The website's
   publish check runs this same file over every live page, so a page that breaks it is caught
   before readers see it. No outside code. */
(function () {
  'use strict';
  var V = 1;
  var handler = window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.am;
  var markedChapter;   /* the chapter the app was told last */
  function post(type, body) {
    if (!handler) return;
    var m = { v: V, type: type };
    for (var k in body) m[k] = body[k];
    if (type === 'place' || type === 'restoredPosition' || type === 'passing') markedChapter = m.headingId;
    try { handler.postMessage(m); } catch (e) {}
  }

  /* ------------------------------------------------------------ the place key
     The same as PlaceKey in AMCore (Swift): fold to letters and digits, first 80, FNV-1a 32 over UTF-8. */
  var KEEP = /[\p{Alphabetic}\p{N}]/u, MARK = /\p{Mn}/u;
  function normalise(text) {
    var out = [], s = String(text || '').normalize('NFD');
    for (var ch of s) {
      if (MARK.test(ch)) continue;
      if (KEEP.test(ch)) { for (var l of ch.toLowerCase()) out.push(l); }
      if (out.length >= 80) break;
    }
    return out.slice(0, 80).join('');
  }
  function placeKey(text) {
    var bytes = new TextEncoder().encode(normalise(text)), h = 0x811c9dc5;
    for (var i = 0; i < bytes.length; i++) { h ^= bytes[i]; h = Math.imul(h, 0x01000193) >>> 0; }
    return ('00000000' + h.toString(16)).slice(-8);
  }
  function quote(text) { return String(text || '').replace(/\s+/g, ' ').trim().slice(0, 40); }

  /* ------------------------------------------------------------ state */
  var env = { text: 1, insets: { top: 0, bottom: 0, side: 0 }, reduceMotion: false, assistive: false };
  var baseRoot = 0, textMax = 2, readingLine = 0, lastY = 0, userScrolled = false, appendixIds = {};
  var BLOCKS = 'p, li, h1, h2, h3, h4, h5, h6, blockquote, figure, figcaption, pre, table, td, th, dt, dd';

  /* the page's text: its <main>; a page with none (7) and several <article> cards is read whole (sweep D-F05) */
  function article() {
    var m = document.querySelector('[data-piece] main, main');
    if (m) return m;
    var a = document.querySelectorAll('article');
    return a.length === 1 ? a[0] : document.body;
  }

  function setRoot(f) {
    var root = document.documentElement;
    if (!baseRoot) {
      root.style.fontSize = '';
      baseRoot = parseFloat(getComputedStyle(root).fontSize) || 17;
    }
    curFactor = Math.min(f, textMax);
    root.style.fontSize = (baseRoot * curFactor) + 'px';
    if (curFactor > 1.05) root.setAttribute('data-am-large', ''); else root.removeAttribute('data-am-large');
    root.style.setProperty('--am-factor', String(curFactor));
    if (!settling) requestAnimationFrame(fitWide);
  }
  /* A figure set in words and boxes has columns as narrow as the site's own letters need. At a larger size on a phone
     its words broke inside ("Ontolo / gy", "Run Pangra / m") or a button stood out of its panel (B1). Such a figure
     keeps the site's own size: inside it a rem is the site's rem. Its caption still grows, and SVG figures keep
     their size in reader.css. */
  var remNames = null, held = [];
  function heldRem() {
    if (remNames) return;
    var seen = {};
    function walk(rules) {
      for (var i = 0; i < rules.length; i++) {
        var r = rules[i];
        if (r.style && /\drem\b/.test(r.style.cssText)) {
          r.style.cssText = r.style.cssText.replace(/(-?(?:\d+\.?\d*|\.\d+))rem\b/g, 'calc($1 * var(--am-rem, 1rem))');
          for (var k = 0; k < r.style.length; k++) if (/^--/.test(r.style[k])) seen[r.style[k]] = true;
        }
        if (r.cssRules) walk(r.cssRules);
      }
    }
    for (var j = 0; j < document.styleSheets.length; j++) {
      var owner = document.styleSheets[j].ownerNode;
      if (owner && owner.hasAttribute && owner.hasAttribute('data-am')) continue;
      try { walk(document.styleSheets[j].cssRules); } catch (e) {}
    }
    remNames = Object.keys(seen);
  }
  function hold(el) {
    var before = [], put = function (name, value) {
      before.push([name, el.style.getPropertyValue(name), el.style.getPropertyPriority(name)]);
      el.style.setProperty(name, value, name === 'font-size' ? 'important' : '');
    };
    var size = parseFloat(getComputedStyle(el).fontSize), rem = 'calc(1rem / ' + curFactor + ')';
    /* a size the page sets on its root is worked out there, so it is set again here */
    remNames.forEach(function (name) {
      var v = getComputedStyle(el).getPropertyValue(name);
      if (/\brem\b|1rem/.test(v)) put(name, v.replace(/\b1rem\b/g, rem));
    });
    put('--am-rem', rem);
    put('overflow-wrap', 'normal');   /* a word that fills its box to a hair stays whole, as on the site */
    if (Math.abs(parseFloat(getComputedStyle(el).fontSize) - size) < 0.1) put('font-size', size / curFactor + 'px');
    held.push([el, before]);
  }
  function crowded(fig) {
    /* boxes joined by drawn lines: the lines are placed for the site's letters, and larger labels cross them */
    if (fig.querySelector('.fc-label')) return true;
    var end = Math.min(fig.getBoundingClientRect().right, document.documentElement.clientWidth);
    var walk = document.createTreeWalker(fig, NodeFilter.SHOW_TEXT), range = document.createRange(), node;
    while ((node = walk.nextNode())) {
      var el = node.parentElement, text = node.nodeValue;
      if (!text.trim() || el.ownerSVGElement || el.closest('figcaption, script, style')) continue;
      range.selectNodeContents(node);
      var lines = range.getClientRects();
      /* words past the edge of their own block, or of a box drawn round them */
      for (var box = el, near = true; box && box !== fig; box = box.parentElement) {
        var cs = getComputedStyle(box);
        if (/^inline$|^contents$/.test(cs.display)) continue;
        if (/auto|scroll|hidden|clip/.test(cs.overflowX)) break;
        if (near || parseFloat(cs.borderRightWidth) > 0 || !/^(rgba\(0, 0, 0, 0\)|transparent)$/.test(cs.backgroundColor)) {
          var edge = box.getBoundingClientRect();
          for (var n = 0; n < lines.length && edge.width > 3; n++) {
            if (lines[n].width > 2 && (lines[n].right > edge.right + 1.5 || lines[n].left < edge.left - 1.5)) return true;
          }
        }
        near = false;
      }
      /* a column pushed out of the figure, or off the screen, by its longest word */
      if (box === fig) for (var k = 0; k < lines.length; k++) if (lines[k].width > 2 && lines[k].right > end + 1.5) return true;
      /* one line of words cannot hold a broken one */
      if (lines.length < 2 || getComputedStyle(el).hyphens === 'auto') continue;
      var words = /[\p{L}\p{N}\u2019']{2,}/gu, m;
      while ((m = words.exec(text))) {
        range.setStart(node, m.index);
        range.setEnd(node, m.index + m[0].length);
        var r = Array.prototype.filter.call(range.getClientRects(), function (x) { return x.width > 0; });
        /* a drop cap is a box of its own, taller than its word */
        if (r.length > 1 && r[r.length - 1].top - r[0].top > r[0].height / 2 && r[0].height < r[r.length - 1].height * 1.4) return true;
      }
    }
    var boxes = fig.querySelectorAll('table, button');
    for (var i = 0; i < boxes.length; i++) {
      var b = boxes[i].getBoundingClientRect();
      if (b.width < 3) continue;
      for (var p = boxes[i].parentElement; p; p = p === fig ? null : p.parentElement) {
        var ps = getComputedStyle(p);
        if (/auto|scroll/.test(ps.overflowX)) break;
        if (b.right > p.getBoundingClientRect().right - (parseFloat(ps.paddingRight) || 0) - (parseFloat(ps.borderRightWidth) || 0) + 1) return true;
      }
    }
    return false;
  }
  /* A line of words in a drawing that runs past the drawing's edge is set smaller until it fits. A Likely Story's
     "The upright line on each bar" was cut on every phone, at the site's own size too. */
  function fitLabels() {
    var fitted = document.querySelectorAll('text[data-am-fit]');
    for (var i = 0; i < fitted.length; i++) { fitted[i].style.removeProperty('font-size'); fitted[i].removeAttribute('data-am-fit'); }
    var small = [], list = document.querySelectorAll('figure svg text');
    for (var j = 0; j < list.length; j++) {
      var t = list[j], svg = t.ownerSVGElement, r = t.getBoundingClientRect();
      if (!r.width || r.height > r.width || svg.closest('.am-wide, .scroller, .scroll')) continue;
      while (svg.ownerSVGElement) svg = svg.ownerSVGElement;
      var edge = svg.getBoundingClientRect(), room = edge.right - r.left;
      if (r.right > edge.right + 3 && r.left > edge.left && room > r.width / 2) small.push([t, room / r.width]);
    }
    /* Figure 7 of the Attention essay: the lines in the dashed "KV cache" box ran over its edge and its arrow. The lines
       of one box keep one size. */
    var boxes = [];
    document.querySelectorAll('.fig.f6 svg').forEach(function (svg) {
      if (!svg.getClientRects().length) return;
      var rects = Array.prototype.map.call(svg.querySelectorAll('rect'), function (e) { return e.getBoundingClientRect(); });
      svg.querySelectorAll('text').forEach(function (t) {
        var r = t.getBoundingClientRect(), mid = r.top + r.height / 2, best = null;
        rects.forEach(function (b) {
          if (b.left <= r.left + 1 && b.right > r.left + 4 && b.top <= mid && b.bottom >= mid &&
              (!best || b.width * b.height < best.width * best.height)) best = b;
        });
        if (!best) return;
        var group = boxes.find(function (g) { return g.box === best; });
        if (!group) boxes.push(group = { box: best, fit: 1, lines: [] });
        group.lines.push(t);
        if (r.right > best.right - 2) group.fit = Math.min(group.fit, (best.right - 6 - r.left) / r.width);
      });
    });
    boxes.forEach(function (g) {
      if (g.fit < 1 && g.fit > 0.6) g.lines.forEach(function (t) { small.push([t, g.fit]); });
    });
    small.forEach(function (s) {
      s[0].style.setProperty('font-size', parseFloat(getComputedStyle(s[0]).fontSize) * s[1] * 0.985 + 'px', 'important');
      s[0].setAttribute('data-am-fit', '');
    });
  }
  function holdFigures(mine) {
    held = held.filter(function (h) {
      if (mine && !mine(h[0])) return true;
      h[1].reverse().forEach(function (was) {
        if (was[1]) h[0].style.setProperty(was[0], was[1], was[2]); else h[0].style.removeProperty(was[0]);
      });
      return false;
    });
    if (curFactor <= 1.001) return;
    var tight = [], figs = document.querySelectorAll('figure, table');
    for (var j = 0; j < figs.length; j++) {
      if (figs[j].parentElement.closest('figure, table') || !figs[j].getClientRects().length || (mine && !mine(figs[j]))) continue;
      if (crowded(figs[j])) tight.push(figs[j]);
    }
    if (tight.length) heldRem();
    tight.forEach(function (fig) {
      if (/^table$/i.test(fig.tagName)) hold(fig);
      else Array.prototype.forEach.call(fig.children, function (c) { if (!/^(figcaption|script|style)$/i.test(c.tagName)) hold(c); });
    });
  }
  /* One text column (B6, B7). Past 1000 points the site's essay layout keeps a side column for its small headings and
     word notes, and the text stands to the right of it. On an iPad that side is blank on most screens, and opening
     Contents changed the layout under the reader. The reader always uses the layout the site itself has at 1000
     points and under. Only the essay sheet's own breakpoint is moved; every other rule of the page keeps its own. */
  function oneColumn() {
    if (!document.querySelector('.sheet .leaf, .sheet > .col')) return;
    function walk(rules) {
      for (var i = 0; i < rules.length; i++) {
        var r = rules[i];
        /* the appendix's slim bar stands on the text column by its own rule */
        if (r.media && r.cssRules[0] && /^\.apx2-bar/.test(r.cssRules[0].selectorText || '')) continue;
        if (r.media && /\b100[01](\.\d+)?px/.test(r.media.mediaText)) {
          r.media.mediaText = r.media.mediaText.replace(/\b1000(\.\d+)?px/g, '20000px').replace(/\b1001px/g, '20001px');
        }
        if (r.cssRules) walk(r.cssRules);
      }
    }
    for (var j = 0; j < document.styleSheets.length; j++) {
      try { walk(document.styleSheets[j].cssRules); } catch (e) {}
    }
  }
  /* At a larger text size a figure or panel can grow past the screen's edge (sweep D-F07). Each such box, the
     outermost one that sticks out, keeps its size and scrolls sideways inside itself; nothing is cut or scaled. */
  var curFactor = 1;
  /* `mine`: which elements to look at, for a part of the appendix that has just opened. Else the whole page. */
  function fitWide(mine) {
    if (typeof mine !== 'function') mine = null;      /* a frame's or an event's callback */
    var W = document.documentElement.clientWidth;
    var all = document.querySelectorAll('.am-wide');
    for (var i = 0; i < all.length; i++) if (!mine || mine(all[i])) all[i].classList.remove('am-wide', 'am-wide-in');
    /* Only for a text set larger than the page's own: at its own size the page's layout is the site's, and a picture
       that bleeds past its frame does so on purpose (sweep D2-05: 6a's manor was cut; D2-14, 5's torn edge). */
    holdFigures(mine);
    fitLabels();
    if (curFactor <= 1.001) return;
    var list = document.body.querySelectorAll('*');
    for (var j = 0; j < list.length; j++) {
      var el = list[j];
      // A drawing's paths and labels are never independent scrolling boxes.
      // Skip them before measuring, especially in long illustrated essays.
      if (el.ownerSVGElement || (mine && !mine(el))) continue;
      var r = el.getBoundingClientRect();
      if (!r.width || (r.right <= W + 1 && r.left >= -1)) continue;
      /* a box that bleeds only to the left does so by design; anything past the right edge scrolls inside its box, so
         the page itself never pans sideways (sweep D4, N4-02; the page is also clipped at its edges by reader.css) */
      if (r.right <= W + 1) continue;
      if (el.closest('.am-wide') || getComputedStyle(el).position === 'fixed') continue;
      var p = el.parentElement, pr = p ? p.getBoundingClientRect() : null;
      if (!(pr && pr.right <= W + 1 && pr.left >= -1)) continue;
      /* pictures and drawings are left as the site sets them; a table scrolls in its box */
      if (/^(svg|img|canvas|video|picture)$/i.test(el.tagName) || el.closest('svg, picture, figure.hero, .hero-shot, .hero')) continue;
      if (!(el.textContent || '').trim()) continue;
      var box = /^table$/i.test(el.tagName) && p !== document.body ? p : el;
      box.classList.add('am-wide');
      /* one that also bled left (5's torn sheet) starts at the column's edge, so its left is not cut (sweep D3) */
      if (box.getBoundingClientRect().left < -1) box.classList.add('am-wide-in');
    }
  }
  /* The place is kept by content, not by offset, when the window changes size: a turn, the iPad's Contents column
     opening or closing (tester B-01, B-02). The place before the change is the last one read while scrolling. */
  var keptPlace = null, keptEl = null, lastW = 0, lastClientWidth = 0;
  // WebKit can report a turn before the final layout width is available.
  // Track the document's client width as well as the window viewport.
  function widthChanged() {
    return lastW && (innerWidth !== lastW || document.documentElement.clientWidth !== lastClientWidth);
  }
  function rememberWidth() {
    lastW = innerWidth;
    lastClientWidth = document.documentElement.clientWidth;
  }
  var keepT = 0, layoutGeneration = 0, settling = false;
  /* A resize can produce several scroll events as the viewport, columns and pictures
     change. None of those events should become the source of the next correction. */
  var bookReturn = null, bottomInset = 0;
  function cancelLayout() { layoutGeneration++; settling = false; bookReturn = null; }
  /* Only the reader's own scrolling (a finger, a wheel, a key, and the glide after a finger) or the app's jumps move the
     kept place. A scroll WebKit makes by itself as the page gets shorter (the iPad's Contents column closing at "The final
     reply": the page clamped into the appendix, tester B retest B-02) is not a place the reader chose. */
  /* A touch, wheel or key after a turn whose resize WebKit has not sent yet (it can come late on a long page) starts the
     reader's new place there: the turn then puts nothing back over it. */
  var scrolledSinceTurn = false;
  /* WebKit sends scroll events only from its rendering updates. Before its first ones (a cold start) or while the
     page is busy, the reader's scroll has moved the page and no event has come, so a turn put back the place kept
     at load: 2a's title (step 6, D2-08). After the reader's own input the place is also read on a timer, a few
     times, whenever the page has moved since it was last kept and no scroll event has come in the meantime.
     The app is told of that place too. An event that came more than 2.5 s after the touch was no longer the reader's to
     onScroll, so the place was lost when the page then stood still (31 December 2026). atRest: where the page stood when
     the reader touched it or the app put it there. A place there is not the reader's own, and is not told. byHand: a finger has
     moved, or a wheel or a key came. After a tap alone the page has moved by itself. */
  var keptY = -1, scrollSeen = 0, pollT = 0, atRest = -9, byHand = false;
  function tellPolled() {
    if (!keptPlace || !movedSinceGoto || !byHand || pendingLine || Math.abs(scrollY - atRest) <= 1) return;
    if (settling || clippingJump || (clippingBack && clippingBack.returning) || (canonDetail && canonDetail.showing())) return;
    atRest = -9;
    post('place', keptPlace);
  }
  function poll(n) {
    clearTimeout(pollT);
    if (n <= 0) return;
    pollT = setTimeout(function () {
      if (!lastW) rememberWidth();
      if (!widthChanged() && Math.abs(scrollY - keptY) > 1 && Date.now() - scrollSeen > 150) { keep(); tellPolled(); }
      poll(n - 1);
    }, 200);
  }
  var userUntil = 0, byUser = function (e) {
    if (clippingBack) yieldClipping();
    cancelLayout();
    if (Date.now() > userUntil) { atRest = scrollY; byHand = false; }
    if (e && /move|wheel|key/.test(e.type)) byHand = true;
    userUntil = Date.now() + 2500;
    if (widthChanged()) scrolledSinceTurn = true;
    poll(14);
  };
  ['touchstart', 'touchmove', 'touchend', 'wheel', 'keydown'].forEach(function (t) { addEventListener(t, byUser, { passive: true }); });
  /* The place is kept with its block itself, so a turn puts back that very block (step 4,
     D2-08). The width is taken at the reader's first scroll if the page's "load" has not come yet (a slow picture):
     before, no place was kept until then, and a turn could not put it back. */
  function keep(chapter) { keptPlace = currentPlace(null, chapter); keptEl = keptPlace ? placeEl : null; keptY = scrollY; }
  addEventListener('scroll', function () {
    scrollSeen = Date.now();
    if (!lastW) rememberWidth();
    if (settling || widthChanged()) return;
    if (Date.now() > userUntil && Date.now() > jumpUntil) return;
    clearTimeout(keepT);
    keepT = setTimeout(function () {
      // A jump can have saved the exact destination since this event.
      if (!widthChanged() && (!keptPlace || scrollY !== keptY)) keep();
    }, 120);
  }, { passive: true });
  function putBack(p, el) {
    jumpUntil = Date.now() + 700;
    /* At the very top, restoring the first text block can scroll an illustrated
       opening under the bar. Keep the actual top through the width change.
       Further down, continue to follow the same block and fraction. */
    if (!oldPlace && p === keptPlace && keptY >= 0 && keptY <= 1.5) {
      if (scrollY > 0) scrollTo({ top: 0, behavior: 'instant' });
      return;
    }
    if (el && el.isConnected && el.getClientRects().length) scrollToEl(el, p.fraction);
    else applySteps([{ kind: 'path', path: p.path, fraction: p.fraction }]);
    keptPlace = p; keptEl = el; keptY = atRest = scrollY;
  }
  function retainThroughLayout() {
    clearTimeout(keepT);
    clearTimeout(pollT);
    flushPlace();
    if (!keptPlace && document.body) keep();
    var generation = ++layoutGeneration, width = innerWidth;
    settling = true;
    function restore() {
      if (generation !== layoutGeneration || (!keptPlace && !bookReturn)) return;
      if (widthChanged()) { reconcileWidth(); return; }
      if (bookReturn) bookReturn();
      else putBack(keptPlace, keptEl);
    }
    requestAnimationFrame(function () {
      if (document.body && width === innerWidth) fitWide();
      restore();
    });
    [150, 400, 900, 1600].forEach(function (ms) {
      setTimeout(function () {
        restore();
        if (ms === 1600 && generation === layoutGeneration) { settling = false; bookReturn = null; }
      }, ms);
    });
  }
  function reconcileWidth() {
    if (!widthChanged()) return;
    rememberWidth();
    if (scrolledSinceTurn) {
      scrolledSinceTurn = false;
      cancelLayout();
      clearTimeout(pollT);
      requestAnimationFrame(function () { fitWide(); keep(); });
    } else retainThroughLayout();
  }
  addEventListener('resize', function () {
    if (widthChanged()) reconcileWidth();
    else requestAnimationFrame(fitWide);
  });
  addEventListener('load', function () {
    if (!lastW) rememberWidth();
    else reconcileWidth();
    if (!keptPlace) keep();
  });
  var contentsChosen = false, movedSinceGoto = false, markMoved = function () { movedSinceGoto = true; };
  addEventListener('touchstart', markMoved, { passive: true });
  addEventListener('wheel', markMoved, { passive: true });
  addEventListener('keydown', markMoved, { passive: true });
  /* Escape and Command-[ while the page holds the keys (a tap on the words makes WebKit's view the first responder):
     the app goes back (tester B retest B-19). The app's own key commands do not see a key the simulator synthesizes,
     nor, now and then, one WebKit takes first; the page always gets it. Not while a field of the page is being typed
     in, and not when the page has used the key itself (a pop-up closing). */
  /* Escape while a pop-up of the page is open (7's book card) is the pop-up's: it closes and the reader stays (step 4,
     S4-webkit-02). The site's own handler runs before this one and does not mark the key as used, so whether a pop-up
     was open is taken when the key goes down, before any handler of the page. */
  var escForPopup = false;
  /* One press can come to the page itself and by the app's own key command: what it has closed once is enough. */
  var escUsed = 0, partWas = false, asked = false;
  addEventListener('keydown', function (e) {
    escForPopup = e.key === 'Escape' && !!openDialog();
    partWas = !!document.querySelector('.apx2-row.apx2-open');
  }, true);
  addEventListener('keydown', function (e) {
    var back = e.key === 'Escape' || (e.key === '[' && e.metaKey && !e.altKey && !e.ctrlKey);
    /* The site closes the open part of the appendix with this key and marks it as used. */
    if (e.key === 'Escape' && e.defaultPrevented) { escUsed = Date.now(); if (partWas) readerTurnedAPart(); }
    if (!back || asked || e.defaultPrevented || (e.key === 'Escape' && (escForPopup || Date.now() - escUsed < 400))) return;
    var t = e.target;
    if (t && (t.isContentEditable || /^(INPUT|TEXTAREA|SELECT)$/.test(t.tagName || ''))) return;
    post('key', { key: 'escape' });
  });
  function setInsets(i) {
    var s = document.documentElement.style;
    s.setProperty('--am-top', (i.top || 0) + 'px');
    s.setProperty('--am-bottom', (i.bottom || 0) + 'px');
    s.setProperty('--am-side', (i.side || 0) + 'px');
    if (i.side > 0) document.documentElement.setAttribute('data-am-side', ''); else document.documentElement.removeAttribute('data-am-side');
    readingLine = (i.top || 0) + 16;
    bottomInset = i.bottom || 0;
    document.documentElement.style.scrollPaddingTop = ((i.top || 0) + 12) + 'px';   /* sweep D-F09: the real bar */
    if (stickies) { try { fixSticky(); } catch (e) {} }   /* a turn changes the bar (sweep D-P06) */
    /* the bars' inset can arrive after the page said where its title is (the Duo, sitting 9): say it again */
    if (lastW) requestAnimationFrame(reconcileWidth);
    if (headSent) requestAnimationFrame(function () { requestAnimationFrame(postHead); });
  }

  /* ------------------------------------------------------------ where the reader is */
  /* A block's box, or for one with no block inside it, the box of its words: a heading set beside its text in a grid
     column (2a's shoulder headings on the iPad) stretches to the whole section's height, and the reader is reading the
     text beside it, not the heading (step 4, D2-08: 2a's place was that heading, and a turn lost it). */
  function textBox(el) {
    var r = el.getBoundingClientRect();
    if (r.height < innerHeight * 0.5 || el.querySelector(BLOCKS) || !/^H[1-6]$/.test(el.tagName)) return r;
    var g = document.createRange(); g.selectNodeContents(el);
    var t = g.getBoundingClientRect();
    return t.height > 0 ? t : r;
  }
  /* The Canon's shelf label stays pinned while a book passes underneath.
     Keep the book and its fractional offset, including the gaps between its text. */
  var placeBlocks = BLOCKS + ', article.shelf-card';
  /* Words folded away in a closed box have a height all the same: WebKit lays them out without drawing them. The
     last screen of the Canon then took a row of its closed ranking table as the place, and coming back to that row
     opened the table (second walk, 7). The closed box that holds the words, or null. */
  function folded(el) {
    if (el.closest('.apx2-off, .apx2-gone')) return partRow(el);        /* a part of the appendix: its row */
    var d = el.closest('details:not([open])');
    return d && !el.closest('summary') ? d : null;
  }
  /* The site's Continue reading and its last line are not the article: with the reading line among them, the place is
     the end of the article's own last block. */
  function past(el) { return !!el.closest('nav.cr, .endlink'); }
  function blockAt(y, scope) {
    var list = (scope || article()).querySelectorAll(placeBlocks), best = null, last = null;
    for (var i = 0; i < list.length; i++) {
      var r = textBox(list[i]);
      if (r.height === 0 || past(list[i])) continue;
      if (r.bottom <= y) { if (!folded(list[i])) last = list[i]; continue; }
      if (list[i].closest('.shelf-sticky') || folded(list[i])) continue;
      var side = list[i].closest('.netside > .stick');
      if (side && getComputedStyle(side).position === 'sticky') continue;
      if (list[i].matches('article.shelf-card') && r.top <= y) return list[i];
      if (r.top <= y && r.bottom > y) { best = list[i]; if (!list[i].querySelector(BLOCKS)) break; }
      if (r.top > y) { best = best || list[i]; break; }
    }
    return best || (document.querySelector('nav.cr') ? last : null);
  }
  function pathOf(el) {
    var path = [], root = article();
    while (el && el !== root && el.parentElement) {
      path.unshift(Array.prototype.indexOf.call(el.parentElement.children, el));
      el = el.parentElement;
    }
    return path;
  }
  function byPath(path) {
    var el = article();
    for (var i = 0; i < path.length && el; i++) el = el.children[path[i]];
    return el || null;
  }
  function headingAbove(el) {
    var hs = article().querySelectorAll('h1[id], h2[id], h3[id], [data-chapter][id]'), found = null;
    var top = el.getBoundingClientRect().top;
    for (var j = 0; j < anchors.length; j++) {
      if (anchors[j].getClientRects().length && anchors[j].getBoundingClientRect().top <= top + 1) found = anchors[j];
    }
    if (found) return found;
    for (var i = 0; i < hs.length; i++) { if (!hs[i].getClientRects().length || past(hs[i])) continue; if (hs[i].getBoundingClientRect().top <= top + 1) found = hs[i]; else break; }
    return found;
  }
  function inBack(el) {
    var end = document.querySelector('[data-end]');
    if (end && (end.compareDocumentPosition(el) & Node.DOCUMENT_POSITION_FOLLOWING)) return true;
    var h = headingAbove(el);
    return !!(h && appendixIds[h.id]);
  }
  var placeEl = null;   /* the block of the last place worked out (kept beside it: a place goes to the app as data) */
  /* Below 0 when the block starts under the line, as the words under a picture do: the picture then comes back too. */
  function fractionAt(r) {
    return r.height ? Math.min(1, (readingLine - r.top) / r.height) : 0;
  }
  /* The width and block heights have already changed by the time resize fires.
     Sample only the node and geometry during a glide. Defer path, key, heading
     and the Swift message until scrolling stops or a layout change intervenes. */
  function sampleLine() {
    var el = null, section = null;
    if (document.elementsFromPoint) {
      var root = article();
      /* Blank lines are common during a glide. Look just below the gap for
         the next block before resorting to a walk from the top of the page.
         Fractions still refer to the original reading line. */
      for (var offset = 0; !el && offset <= 24; offset += 8) {
        var hits = document.elementsFromPoint(innerWidth / 2, readingLine + offset);
        for (var i = 0; i < hits.length; i++) {
          if (!section && root.contains(hits[i])) section = hits[i].closest('section');
          var block = hits[i].closest('article.shelf-card') || hits[i].closest(BLOCKS);
          if (!block || !root.contains(block) || block.closest('.shelf-sticky') || past(block)) continue;
          var side = block.closest('.netside > .stick');
          if (side && getComputedStyle(side).position === 'sticky') continue;
          el = block;
          break;
        }
      }
    }
    /* In a paragraph gap prefer the nearby section over walking a whole essay. */
    if (!el && section && root.contains(section)) el = blockAt(readingLine, section);
    if (!el) el = blockAt(readingLine);
    return el ? { el: el, fraction: fractionAt(el.getBoundingClientRect()), anchor: anchorAt(el), y: scrollY,
      progress: share(), atEnd: atEnd() } : null;
  }
  /* The Canon closes back to the exact shelf offset unless the title moved
     during detail. After a reflow keep its old screen position where possible,
     clear of the pinned shelf heading, toolbar and home indicator. */
  function rememberBook(card) {
    var y = scrollY, title = card && card.querySelector('.book-title');
    var before = title && title.getBoundingClientRect();
    var width = innerWidth, height = innerHeight, line = readingLine, bottom = bottomInset;
    var previous;
    return function () {
      var target = y;
      if (before && title.isConnected && title.getClientRects().length) {
        var rect = title.getBoundingClientRect(), top = scrollY + rect.top;
        if (width !== innerWidth || height !== innerHeight || line !== readingLine || bottom !== bottomInset ||
            Math.abs(top - y - before.top) > 1 || Math.abs(rect.height - before.height) > 1) {
          var column = card.closest('.shelf-col');
          var label = column && column.querySelector('.shelf-sticky');
          var start = readingLine + (label ? label.getBoundingClientRect().height : 0);
          var end = innerHeight - bottomInset - 12 - rect.height;
          target = Math.max(0, top - Math.max(start, Math.min(before.top, end)));
        }
      }
      if (target === previous) return;
      var changed = previous !== undefined || Math.abs(target - y) > 1;
      previous = target;
      scrollTo({ top: target, behavior: 'instant' });
      if (changed) {
        pendingLine = sampleLine();
        flushPlace();
      } else keep();
    };
  }
  /* The Canon's Next 50 filter changes which cards surround the saved block.
     Let the page's own buttons update both the grid and their pressed states. */
  var canonChips = null, restoringFilter = false;
  /* The Canon detail scrolls inside the page. Keep its anchor separate from
     the underlying article, including the genre and the exact Back target. */
  var canonDetail = null;
  function bookPlaces(dialog) {
    var shelf, active, pending, saveTimer, generation = 0;
    function blocks() { return dialog.querySelectorAll('h5, p, li, .verdict-head'); }
    function save() {
      clearTimeout(saveTimer);
      if (!active) return;
      var maximum = Math.max(1, dialog.scrollHeight - dialog.clientHeight);
      var progress = Math.max(0, Math.min(1, dialog.scrollTop / maximum));
      var line = dialog.getBoundingClientRect().top + 16;
      var key = '', fraction = 0;
      if (progress > 0 && progress < 1) {
        var list = blocks();
        for (var i = 0; i < list.length; i++) {
          var r = list[i].getBoundingClientRect();
          if (r.height && r.top <= line && line < r.bottom) {
            key = placeKey(list[i].textContent);
            fraction = (line - r.top) / r.height;
            break;
          }
        }
      }
      post('place', Object.assign({}, shelf, { canonBook: {
        id: active.id, title: active.title, block: key, fraction: fraction, progress: progress
      }}));
    }
    function cancel() { generation++; }
    ['touchstart', 'wheel', 'keydown', 'pointerdown'].forEach(function (name) {
      dialog.addEventListener(name, cancel, { passive: true });
    });
    dialog.addEventListener('scroll', function () {
      if (!active) return;
      tellFar();
      clearTimeout(saveTimer);
      saveTimer = setTimeout(save, 120);
    }, { passive: true });
    function identity(card) {
      var heading = card && card.querySelector('.book-title');
      return heading && { id: card.getAttribute('data-id'), title: heading.textContent.trim() };
    }
    return {
      capture: function () { shelf = currentPlace(); },
      reopen: function (saved) {
        if (active || !saved) return;
        // IDs are positional. Do not open another title if the list changed.
        var cards = document.querySelectorAll('.card[data-id]');
        for (var i = 0; i < cards.length; i++) {
          var card = cards[i], info = identity(card);
          if (!info || info.id !== saved.id || info.title !== saved.title || !card.getClientRects().length) continue;
          card.click();
          if (dialog.closest('.am-book.open')) pending = saved;
          return;
        }
      },
      open: function (card) {
        active = shelf && identity(card);
        var saved = pending, token = ++generation;
        pending = null;
        if (!active || !saved || active.id !== saved.id || active.title !== saved.title) { save(); return; }
        function restore() {
          if (!active || token !== generation) return;
          var y = saved.progress * Math.max(0, dialog.scrollHeight - dialog.clientHeight);
          if (saved.block) {
            var list = blocks();
            for (var i = 0; i < list.length; i++) {
              if (placeKey(list[i].textContent) !== saved.block) continue;
              var r = list[i].getBoundingClientRect();
              if (!r.height) continue;
              y = dialog.scrollTop + r.top - dialog.getBoundingClientRect().top - 16 + saved.fraction * r.height;
              break;
            }
          }
          dialog.scrollTop = y;
        }
        restore();
        requestAnimationFrame(restore);
        [150, 500, 1200].forEach(function (ms) { setTimeout(restore, ms); });
      },
      close: function () {
        cancel();
        clearTimeout(saveTimer);
        active = pending = shelf = null;
      },
      save: save,
      showing: function () { return !!active; },
      top: function () { return dialog.scrollTop; },
      scroll: function (dy) { cancel(); dialog.scrollTop += dy; }
    };
  }

  function setupCanon() {
    if (canonChips || !document.querySelector('#modal .modal-book')) return;
    canonChips = Array.from(document.querySelectorAll('.controls button.chip[data-filter]'));
    if (!canonChips.length) return;
    addEventListener('click', function (event) {
      if (restoringFilter || !event.target.closest) return;
      var chip = event.target.closest('button[data-filter]');
      if (canonChips.indexOf(chip) === -1) return;
      /* The site's click handler has just run. A choice without another scroll
         must survive Back, including a change to All during a restore retry. */
      contentsChosen = movedSinceGoto = true;
      cancelLayout();
      pendingLine = null;
      keep();
      if (keptPlace) post('place', keptPlace);
    });
  }
  function restoreCanon(filter) {
    if (!canonChips || (filter !== 'fiction' && filter !== 'nonfiction')) return;
    var chip = canonChips.find(function (c) { return c.getAttribute('data-filter') === filter; });
    if (!chip || chip.getAttribute('aria-pressed') === 'true') return;
    restoringFilter = true;
    try { chip.click(); } finally { restoringFilter = false; }
  }
  /* The end of the essay's own text is on the screen: what follows it (the first heading of the appendix or the
     sources, or the site's Continue reading) has come up over the screen's foot. The app then counts the essay as read,
     however much back matter the page still has (Home's Continue reading). */
  function atEnd() {
    var after = Object.keys(appendixIds).map(function (id) { return document.getElementById(id); });
    after.push(document.querySelector('[data-end]'), document.querySelector('nav.cr'));
    return after.some(function (el) {
      if (!el || !el.getClientRects().length) return false;
      return el.getBoundingClientRect().top <= innerHeight;
    });
  }
  function currentPlace(sample, chapter) {
    var el = sample ? sample.el : blockAt(readingLine);
    // A resolved chapter is authoritative on a direct jump. The first block at
    // the rule can still belong to the previous section while layout settles.
    if (chapter && (!el || headingAbove(el) !== chapter)) el = chapter;
    placeEl = el;
    if (!el) return null;
    var h = chapter || headingAbove(el);
    /* With a sample, all that is measured is of the layout it was taken in: a turn can come before this. In the new
       layout the page still stands at its old offset for a moment. The essay's end looked reached there from the middle
       of an essay, or far off from inside its sources, and either way the essay counted as read (28 December 2026). */
    var end = sample ? sample.atEnd : atEnd();
    if (sample && !end) looking = false;
    var anchor = sample && sample.el === el ? sample.anchor : anchorAt(el);
    if (!saysWhere(anchor)) anchor = null;
    var place = {
      anchor: anchor && anchor.el.id, anchorFraction: anchor && anchor.fraction,
      key: placeKey(el.textContent), path: pathOf(el), quote: quote(el.textContent),
      headingId: h ? (chapterIDs.get(h) || h.id) : null,
      fraction: sample ? sample.fraction : fractionAt(el.getBoundingClientRect()),
      progress: sample ? sample.progress : share(), inBack: looking || inBack(el), atEnd: !looking && end
    };
    if (canonChips) {
      var active = canonChips.find(function (c) { return c.getAttribute('aria-pressed') === 'true'; });
      var filter = active && active.getAttribute('data-filter');
      if (filter === 'fiction' || filter === 'nonfiction') place.canonFilter = filter;
    }
    return place;
  }

  /* ------------------------------------------------------------ going back to a place */
  var jumpUntil = 0;
  /* Until this time a scroll the app makes is one the reader asked for (a Contents jump, a search landing, a chapter's
     address): where it lands is a place to keep. A place put back on load, after a turn, or a page WebKit moves by itself
     is not posted, so the place kept stays the one the reader chose (step 7, S7-firstrun-04: the essay came back at its
     top on the second launch). `oldPlace` (the app's -uiTestingOld S704) posts every scroll, as before. */
  var chosenUntil = 0, oldPlace = false;
  /* The index's Contents ids for 6a and 7 are not on their pages (their h2s carry none: sweep D2-01); the id is the
     heading's words, slugged, so the heading is found by them. */
  function slug(t) { return (t || '').toLowerCase().replace(/[\u2018\u2019']/g, '').replace(/[^a-z0-9]+/g, '-').replace(/^-+|-+$/g, ''); }
  function headingBySlug(id) {
    var want = slug(id); if (!want) return null;
    var hs = document.querySelectorAll('h1, h2, h3, h4');
    for (var i = 0; i < hs.length; i++) {
      var s = slug(hs[i].textContent);
      if (s && (s === want || s.indexOf(want) === 0 || want.indexOf(s) === 0) && hs[i].getClientRects().length) return hs[i];
    }
    return null;
  }
  function landOn(el) { scrollToEl(el, 0, true); }
  function scrollToEl(el, fraction, jump) {
    reveal(el);
    el = landing(el);
    jumpUntil = Date.now() + 700;   /* a jump is not the reader scrolling: the bars stay (tester B-04) */
    var r = el.getBoundingClientRect();
    /* instant, even on pages that set scroll-behavior: smooth (4, 5, 8): a smooth jump outlived the 700 ms and hid
       the bars, and a restore after a turn was dropped (sweep D2-08, D2-09) */
    scrollTo({ top: Math.max(0, scrollY + r.top + (fraction || 0) * r.height - readingLine - (jump ? slimBar(el) : 0)), behavior: 'instant' });
  }
  function headingID(el) { var h = headingAbove(el); return h ? (chapterIDs.get(h) || h.id) : null; }
  function rendered(el) { return !!el && el.getClientRects().length > 0; }
  /* The part of the page with an id of its own around a block (the Law's section "st-tennessee"), and how far down it
     the reading line is. Its id outlives an edit of its words. A part that holds chapters says too little. */
  function anchorAt(el) {
    var a = el.closest('[id]'), r = a && a.getBoundingClientRect();
    return r && r.height ? { el: a, fraction: Math.min(1, Math.max(0, (readingLine - r.top) / r.height)) } : null;
  }
  function saysWhere(anchor) {
    var root = article();
    return !!anchor && anchor.el !== root && root.contains(anchor.el) && anchor.el.querySelectorAll('h1, h2').length <= 1;
  }
  /* The block with the words of a kept place. A page can hold the same words many times: the Law has "Tennessee" in its
     closed list of the states, over the section and in a table, and an update that changed the page opened it at its top,
     because the first of them has no box (Duet's fifth walk, December 2026). So: a block with no box is none, and of the
     others the first choice stands in the same part, then under the same heading, then in sight, then as deep in the
     page as the old one, and then nearest to how far down the reader was. Where that part or that heading is still on
     the page, the same words outside it are other words: the kept ones were changed. */
  function findPlace(s, test) {
    var list = article().querySelectorAll(placeBlocks), part = s.anchor ? document.getElementById(s.anchor) : null;
    var chapter = !part && !!s.heading && rendered(landing(document.getElementById(s.heading) || headingBySlug(s.heading)));
    var goal = s.progress * closedEnd(), best = null, most = -1, least = 0;
    for (var i = 0; i < list.length; i++) {
      var b = list[i];
      if (!test(b) || past(b)) continue;
      var shut = folded(b), at = shut || b;
      if (!rendered(at)) continue;
      var rank = (part && part.contains(b) ? 8 : 0) + (s.heading && headingID(at) === s.heading ? 4 : 0);
      if (part ? !part.contains(b) : !rank && chapter) continue;
      /* a picture has no words, and a cell with a dash alone has the same key: any other would do as well */
      if (!rank && !normalise(b.textContent)) continue;
      var level = !s.depth || pathOf(b).length === s.depth;
      var r = at.getBoundingClientRect(), off = Math.abs(scrollY + r.top + (shut ? 0 : s.fraction * r.height) - readingLine - goal);
      /* No part to go by, as in a place of an earlier build. A label or a small heading is easily found again elsewhere:
         with "Tennessee" reworded, the row of the closed list was opened, seven thousand points down. So short words
         count in sight, as deep in the page as they were and within two screens of there. A whole line of words may have
         moved any way inside its chapter, and two screens outside it. If nothing is left, the heading and how far down
         the reader was say more. A part of the appendix is no such box: it stands under
         its own heading, and every place in it was kept as being as far down as its row. */
      if (!part && s.progress !== undefined) {
        var inPart = rank && partRow(b), near = inPart || off <= 2 * innerHeight, short = (s.quote || quote(b.textContent)).length < 40;
        if (short ? (shut && !inPart) || !level || !near : !near && (headingID(at) || undefined) !== s.heading) continue;
      }
      rank += (!shut && seen(b) ? 2 : 0) + (s.depth && level ? 1 : 0);
      if (rank > most || (rank === most && off < least)) { best = b; most = rank; least = off; }
    }
    return best;
  }
  function scrollToShare(progress) {
    jumpUntil = Date.now() + 700;
    scrollTo({ top: progress * closedEnd(), behavior: 'instant' });
  }
  /* A kept place whose words are gone: as far down the page as the reader was, if that is still under the heading. */
  function underHeading(el, progress) {
    var y = progress * closedEnd();
    var line = y - scrollY + readingLine, top = el.getBoundingClientRect().top;
    if (line <= top) return false;
    /* The headings of its own kind: a chapter ends at the next chapter, not at its own next heading. */
    var hs = anchors.indexOf(el) >= 0 ? anchors : article().querySelectorAll('h1[id], h2[id], h3[id], [data-chapter][id]');
    for (var i = 0; i < hs.length; i++) {
      if (hs[i] === el || !rendered(hs[i]) || past(hs[i])) continue;
      var t = hs[i].getBoundingClientRect().top;
      if (t > top + 1 && t <= line) return false;
    }
    return true;
  }
  function applySteps(steps) {
    for (var i = 0; i < steps.length; i++) {
      var s = steps[i], el = null;
      if (s.kind === 'path') { el = byPath(s.path); }
      else if (s.kind === 'key') { el = findPlace(s, function (b) { return placeKey(b.textContent) === s.key; }); }
      else if (s.kind === 'quote') { el = findPlace(s, function (b) { return quote(b.textContent).indexOf(s.quote) === 0; }); }
      else if (s.kind === 'anchor') { el = document.getElementById(s.id); if (!el || !rendered(folded(el) || el)) el = null; }
      else if (s.kind === 'heading') {
        el = document.getElementById(s.id) || headingBySlug(s.id);
        if (el && s.progress !== undefined) {
          if (!rendered(el = landing(el))) el = null;
          else if (underHeading(el, s.progress)) { scrollToShare(s.progress); return { kind: 'progress' }; }
        }
      }
      else if (s.kind === 'progress') { scrollToShare(s.progress); return { kind: 'progress' }; }
      else if (s.kind === 'top') { scrollTo({ top: 0, behavior: 'instant' }); return { kind: 'top' }; }
      if (el) { scrollToEl(el, s.fraction, s.fraction === undefined); look(el); return { kind: s.kind, el: landing(el) }; }
    }
    return null;
  }
  function tint(el, hold) {
    if (!el) return;
    el.setAttribute('data-am-tint', '');
    var off = function () { el.removeAttribute('data-am-tint'); };
    if (hold) {
      /* a search landing stays marked until the reader touches the page, as the website's highlighted line stays
         (tester A retest R2-a-04: gone 1.6 s after landing, before anyone could see it) */
      setTimeout(function () {
        addEventListener('touchstart', off, { once: true, passive: true });
        addEventListener('wheel', off, { once: true, passive: true });
      }, 1500);
    } else setTimeout(off, 1600);
    if (el.tabIndex < 0 && !el.hasAttribute('tabindex')) el.setAttribute('tabindex', '-1');
    try { el.focus({ preventScroll: true }); } catch (e) {}
  }
  /* A block the reader can see: it has a box and is not set invisible. One inside a closed <details>, or in a closed part of
     the appendix, counts, because find opens it. A hidden copy of the words (2b's map keeps one for the state it shows) or an answer the page
     shows only after a press (4's quiz) is passed over (step 6, S6-webkit-01). */
  function seen(b) {
    if (b.closest('.apx2-off')) return getComputedStyle(b).visibility !== 'hidden';
    if (b.getClientRects().length) return getComputedStyle(b).visibility !== 'hidden';
    var d = b.parentElement && b.parentElement.closest('details');
    return !!(d && !d.open && seen(d));
  }
  function big(b) { var r = b.getBoundingClientRect(); return r.height > innerHeight * 0.6 || /^(section|article|main|body)$/i.test(b.tagName); }
  /* When no block holds the words (6a's placards and cast cards, a chapter's eyebrow): the innermost element that
     does, through elements the reader can see. Words the reader cannot see yet are never shown by a landing: the
     page lands on the nearest element around them that can be seen, or, when that is too big to mark, on the one
     just before them (4's answer: the question above it). */
  function innermost(root, test) { var r = reach(root, test); return r && r.el; }
  /* the way down to the words: {el: the element to land on, or null; hid: the words are only in what cannot be seen} */
  function reach(root, test) {
    if (!root || !test(root)) return null;
    var e = root, c, any, hid = null;
    for (;;) {
      any = null;
      for (c = e.firstElementChild; c; c = c.nextElementSibling) {
        if (/^(SCRIPT|STYLE|TEMPLATE|NOSCRIPT)$/.test(c.tagName) || !test(c)) continue;
        if (seen(c)) break;
        any = any || c;
      }
      if (!(c = c || any)) break;
      e = c;
    }
    while (e && e !== root && !seen(e)) { hid = e; e = e.parentElement; }
    var out = { el: null, hid: !!hid };
    if (!e || e === root || e === document.body) return out;
    if (hid && big(e)) {
      for (var s = hid.previousElementSibling; s && !out.el; s = s.previousElementSibling) if (seen(s) && !big(s)) out.el = s;
      return out;
    }
    out.el = e;
    return out;
  }
  /* the innermost block holding the words (never the figure or table around them: sweep D-F06) */
  function findDeepest(test) {
    var list = article().querySelectorAll(BLOCKS), hit = null;
    for (var i = 0; i < list.length; i++) {
      if (!test(list[i])) continue;
      if (hit && hit.contains(list[i])) { hit = list[i]; continue; }
      if (!hit) hit = list[i];
    }
    return hit;
  }
  /* An id that names a chapter's header standing before its chapter (3's <header class="chapter" id="ch3">): the
     chapter is every block after it, up to the next element of its kind (step 4, F14: Figure 9's caption was looked
     for only inside the header, and the page landed on the header). The first block that holds the words, its
     innermost part. */
  function chapterAfter(start, test) {
    var FOLLOW = Node.DOCUMENT_POSITION_FOLLOWING, end = null;
    var kind = start.tagName.toLowerCase() + (start.classList[0] ? '.' + start.classList[0].replace(/[^\w-]/g, '') : '');
    var same = article().querySelectorAll(kind);
    for (var k = 0; k < same.length && !end; k++) if ((start.compareDocumentPosition(same[k]) & FOLLOW) && !start.contains(same[k])) end = same[k];
    var list = article().querySelectorAll(BLOCKS), hit = null;
    for (var i = 0; i < list.length; i++) {
      var b = list[i];
      if (!(start.compareDocumentPosition(b) & FOLLOW) || start.contains(b)) continue;
      if (end && !(b.compareDocumentPosition(end) & FOLLOW)) break;
      if (hit && !hit.contains(b)) break;
      if (test(b)) hit = b;
    }
    return hit;
  }
  /* A search landing is put back as the page settles (pictures above it arriving push it down), until the reader moves
     the page, as a chapter's address is (step 4, F15: the line was below the screen 3 and 7 s after the landing). */
  var holdT = [];
  function holdLanding(el) {
    holdT.forEach(clearTimeout); holdT = [];
    movedSinceGoto = false;
    var again = function () { if (!movedSinceGoto && el.isConnected) landOn(el); };
    [150, 400, 800, 1500, 2500, 4000, 6000].forEach(function (ms) { holdT.push(setTimeout(again, ms)); });
    if (document.readyState !== 'complete') addEventListener('load', function () { requestAnimationFrame(again); }, { once: true });
  }
  function find(words, prefixCount, within) {
    var ws = (words || []).map(function (w) { return String(w).toLowerCase(); });
    var norm = function (b) { return b.textContent.replace(/\s+/g, ' ').replace(/[\u2018\u2019]/g, "'").replace(/[\u201C\u201D]/g, '"').toLowerCase(); };
    ws = ws.map(function (w) { return w.replace(/[\u2018\u2019]/g, "'").replace(/[\u201C\u201D]/g, '"'); });
    var phrase = ws.join(' '), start = ws.slice(prefixCount || 0).join(' ');
    /* The block the search line named (its id, or its chapter): the words are looked for there first, and with no
       match the page lands on that block with nothing marked, never in another paragraph (sweep D3). */
    var scope = within ? (document.getElementById(within) || headingBySlug(within)) : null;
    if (scope) reveal(scope);
    if (scope && /^h[1-6]$/i.test(scope.tagName)) scope = scope.closest('section, article') || null;
    /* Only a block where the reader can see the words (step 6, S6-webkit-01): 2b's map figure holds a hidden copy of
       the state it shows, and the words are looked for after it, in the list of the states. */
    var deep = function (raw) {
      var test = function (b) { if (!raw(b) || !seen(b)) return false; var r = reach(b, raw); return !(r && r.hid); };
      if (!scope) return findDeepest(test);
      var hit = test(scope) ? scope : null, list = scope.querySelectorAll(BLOCKS);
      for (var i = 0; i < list.length; i++) if (test(list[i]) && (!hit || hit.contains(list[i]))) hit = list[i];
      return hit || chapterAfter(scope, test);
    };
    var one = ws.length - (prefixCount || 0) < 2;
    if (one && !scope && !(prefixCount > 0)) return false;   /* one word, no block named: no guess */
    /* the prefix and start in order; then the start alone (a prefix taken from the block before); then every word,
       but not for a line of one word, which would land on that word's first use anywhere */
    var byPhrase = function (b) { return norm(b).indexOf(phrase) >= 0; };
    var byStart = start && start !== phrase ? function (b) { return norm(b).indexOf(start) >= 0; } : null;
    var byAll = one && !scope ? null : function (b) { var t = norm(b); return ws.slice(prefixCount || 0).every(function (w) { return t.indexOf(w) >= 0; }); };
    var el = deep(byPhrase) || (byStart ? deep(byStart) : null) || (byAll ? deep(byAll) : null);
    if (!el) {
      var root = scope || article();
      el = innermost(root, byPhrase) || (byStart ? innermost(root, byStart) : null) || (byAll ? innermost(root, byAll) : null);
    }
    var named = document.getElementById(within) || scope;
    if (!el && (scope || partRow(named))) { landOn(named); look(named); return false; }
    if (el) {
      reveal(el);
      /* A block holding the line only because the line's words run across several of its parts (2a's experiment
         cards, 7's columns) is not marked whole: the part where the line starts is marked if it is small, else nothing
         is, and the page lands where the line starts (sweep D4, N4-03). */
      var mark = el;
      if (big(el)) {
        var head = ws.slice(prefixCount || 0, (prefixCount || 0) + 3).join(' ');
        var part = null, list = el.querySelectorAll(BLOCKS + ', a, span, div, button');
        for (var i = 0; i < list.length && head; i++) {
          if (norm(list[i]).indexOf(head) >= 0 && (!part || part.contains(list[i])) && seen(list[i])) part = list[i];
        }
        mark = part && !big(part) ? part : null;
        landOn(part || el);
        holdLanding(part || el);
      } else {
        landOn(el);
        holdLanding(el);
      }
      look(el);
      if (mark) tint(mark, true);
    }
    return !!el;
  }


  /* The site folds its appendix (22 December 2026): each part stands behind a row, and one part is open at a time. The
     page's own script does it, in the app too (the owner, 27 December 2026), and this script goes by what that one
     leaves on the page: the row `#apx2-<key>` in the place of each heading that has `data-apx2-part`, the mark
     `apx2-off` on what is folded away, and the frame `.apx2-box` round the open part.
     The row of the part a block belongs to: the block is in it, is its heading, or is a box round that heading alone. */
  function partRow(el) {
    if (!el || !document.querySelector('.apx2-row')) return null;
    var row = el.closest('.apx2-row');
    if (row) return row;
    var PART = '[data-apx2-part]', MARKS = PART + ', [data-apx2-head], [data-apx2-end]', head = null;
    var after = function (a, b) { return !!(a.compareDocumentPosition(b) & Node.DOCUMENT_POSITION_FOLLOWING); };
    var marks = el.matches(MARKS) ? [el] : el.querySelectorAll(MARKS);
    if (marks.length) head = marks.length === 1 && marks[0].matches(PART) ? marks[0] : null;
    else {
      var heads = document.querySelectorAll(PART), end = document.querySelector('[data-apx2-end]');
      for (var i = 0; i < heads.length && after(heads[i], el); i++) head = heads[i];
      if (end && (end.contains(el) || after(end, el))) head = null;
    }
    return head ? document.getElementById('apx2-' + head.getAttribute('data-apx2-part')) : null;
  }
  /* The site's script measures the page as it makes the rows: the grid column of each heading, and the gap over it. So the
     one column of the app stands before it runs. Set later, on a page wider than 1000 points the rows stayed in the side
     column that was gone, squeezed at the right. The change is seen before the script at the page's end. */
  if (document.readyState === 'loading' && typeof MutationObserver === 'function') {
    var early = new MutationObserver(function () {
      if (!document.querySelector('[data-apx2-part]')) return;
      early.disconnect();
      try { oneColumn(); } catch (e) {}
    });
    early.observe(document, { childList: true, subtree: true });
    document.addEventListener('DOMContentLoaded', function () { early.disconnect(); });
  }
  function isOpen(row) { return row.classList.contains('apx2-open'); }
  /* Where a landing on this element goes: for a part's heading, or the box round it, the part's row. The heading itself
     is never drawn, open or closed. */
  function landing(el) {
    var row = partRow(el);
    return row && (el.matches('[data-apx2-part]') || el.querySelector('[data-apx2-part]')) ? row : el;
  }
  /* The site opens a part without its movement when the browser's own search has found words in it. That is the word it
     listens for, and the rows stand still for the landing that follows. */
  function openPart(el) {
    var row = partRow(el);
    if (row && !isOpen(row)) row.dispatchEvent(new Event('beforematch', { bubbles: true }));
  }
  /* The site's slim bar pins over an open part once its row has gone up. A landing inside a part leaves room for it. */
  function slimBar(el) {
    var bar = document.querySelector('.apx2-bar'), row = partRow(el);
    if (!bar || !row || row.contains(el)) return 0;
    var was = bar.hidden;
    bar.hidden = false;
    var high = bar.offsetHeight;
    bar.hidden = was;
    return high;
  }
  /* How far down the page, as if every part were closed: an open part makes the page longer, and the essay's own share of
     it must not change by that (Home's Continue reading, and what counts as read to the end). */
  function openLength() {
    var row = document.querySelector('.apx2-row.apx2-open'), frame = row && document.querySelector('.apx2-box');
    return frame && !frame.hidden ? Math.max(0, (parseFloat(frame.style.height) || 0) - row.offsetHeight) : 0;
  }
  function closedEnd() { return Math.max(1, document.documentElement.scrollHeight - innerHeight - openLength()); }
  function share() {
    var y = scrollY, more = openLength();
    if (more) {
      var top = y + document.querySelector('.apx2-row.apx2-open').getBoundingClientRect().top;
      if (y > top) y = Math.max(top, y - more);
    }
    return Math.min(1, Math.max(0, y / closedEnd()));
  }
  /* A look: the reader was brought into the appendix by Contents, a search result, a link or an address, and did not read
     the essay to its end. It lasts, also with the part closed again and the list under the eye, until the reader is back
     in the essay, with its end off the screen: by a scroll of the reader's own (currentPlace), or by "Back to the essay".
     A turn does not end it. Till then no place is the essay's, and none counts as its end. */
  var looking = false;
  function look(el) { looking = inAppendix(el); }
  /* A part, or the heading "Appendix" over the parts, or a box that begins with that heading. */
  function inAppendix(el) {
    if (partRow(el)) return true;
    var head = document.querySelector('[data-apx2-head]');
    if (!el || !head) return false;
    if (head.contains(el)) return true;
    if (!el.contains(head)) return false;
    var before = document.createRange();
    before.setStart(el, 0);
    before.setEndBefore(head);
    return !before.toString().trim();
  }
  /* A part opened or closed under the reader's finger (or VoiceOver's, which sends a click alone): nothing still on its
     way may move the page, the move of the page by the site's script is no scroll of the reader's, and the place is
     read anew, since the block it was kept by can be folded away now. */
  function readerTurnedAPart(target, back) {
    byUser(); movedSinceGoto = true;
    pendingLine = null; clearTimeout(placeT); clearTimeout(keepT);
    jumpUntil = Date.now() + 700;
    requestAnimationFrame(function () {
      if (target) { landOn(target); look(target); }
      else if (back && !atEnd()) looking = false;
      pendingLine = null; clearTimeout(placeT);
      lastY = scrollY;
      keep();
      if (keptPlace) post('place', keptPlace);
    });
  }
  /* The site draws its frame round the open part anew when the window's size changes, or the part's. */
  function drawFrame() { dispatchEvent(new Event('resize')); }
  /* A page that grew or shrank above the open part has moved the part away from its frame: a turn, when a drawing further
     up takes its new height later than the window does. */
  var frameT = 0;
  function keepFrame() {
    if (!document.querySelector('.apx2-row.apx2-open')) return;
    clearTimeout(frameT);
    frameT = setTimeout(function () {
      var row = document.querySelector('.apx2-row.apx2-open'), frame = document.querySelector('.apx2-box');
      if (row && frame && Math.abs(frame.getBoundingClientRect().top - row.getBoundingClientRect().top) > 1) drawFrame();
    }, 400);
  }
  /* What a closed part holds is not measured. Once it is open, its tables and figures are fitted to the window as the
     page's others were, and the site then draws its frame anew round them. The app is told, for the Escape key. */
  function watchParts() {
    var rows = document.querySelectorAll('.apx2-row');
    if (!rows.length || typeof MutationObserver !== 'function') return;
    var told = false;
    function inPart(row) {
      var next = rows[Array.prototype.indexOf.call(rows, row) + 1] || document.querySelector('[data-apx2-end]');
      return function (el) {
        return !!(row.compareDocumentPosition(el) & Node.DOCUMENT_POSITION_FOLLOWING) &&
          (!next || !!(next.compareDocumentPosition(el) & Node.DOCUMENT_POSITION_PRECEDING) && !el.contains(next));
      };
    }
    var turned = new MutationObserver(function () {
      var open = document.querySelector('.apx2-row.apx2-open');
      if (!!open !== told) { told = !!open; post('part', { open: told }); }
      if (!open) return;
      try { fitWide(inPart(open)); } catch (e) {}
      if (curFactor > 1.001) setTimeout(drawFrame, 400);
    });
    for (var i = 0; i < rows.length; i++) turned.observe(rows[i], { attributes: true, attributeFilter: ['class'] });
  }

  /* ------------------------------------------------------------ from the app */
  var anchors = [], chapterIDs = new WeakMap();
  function reveal(el) {
    openPart(el);
    for (var node = el; node; node = node.parentElement) {
      if (node.tagName === 'DETAILS') node.open = true;
    }
  }
  /* "Share this article" at the site's own end of the page opens the app's panel, which looks as the site's does. The
     page's script would open the site's, so the tap stops here, before it. */
  document.addEventListener('click', function (e) {
    var share = e.target.closest && e.target.closest('.sp-endbtn');
    if (!share) return;
    e.preventDefault();
    e.stopImmediatePropagation();
    var r = share.getBoundingClientRect();
    if (e.isTrusted) post('shareArticle', { rect: [r.left, r.top, r.width, r.height] });
  }, true);
  var ended = false;
  function ending(m) {
    if (ended) return;
    ended = true;
    var root = article(), used = new Set();
    /* Finch and the Canon use index slugs, with no id on the actual headings.
       Keep the index identity for the sidebar without changing the page's DOM. */
    anchors = m.chapters.map(function (id) {
      var el = document.getElementById(id);
      if (el) return el;
      el = headingBySlug(id);
      if (!el || slug(el.textContent) !== slug(id)) return null;
      chapterIDs.set(el, id);
      return el;
    }).filter(Boolean);
    /* The back matter's headings are known here: a place in it does not count as reading on, and Contents can mark it.
       A part that the site folds is known by its row, under the id the index has for it. */
    function addBack(el) {
      var at = landing(el);
      if (at !== el) chapterIDs.set(at, el.id);
      appendixIds[at.id] = true;
      anchors.push(at);
    }
    var sources = root.querySelector('div.chapter#sources');
    if (sources && sources.nextElementSibling && sources.nextElementSibling.querySelector('ol.notes')) {
      used.add(sources);
      addBack(sources);
    }
    m.sections.forEach(function (entry) {
      var el = document.getElementById(entry.id);
      if (!el || !root.contains(el) || used.has(el) ||
          entry.title === 'Appendix' || /^(s-)?appendi(x|ces)$/.test(entry.id)) return;
      used.add(el);
      addBack(el);
    });
    watchParts();
    document.addEventListener('click', function (e) {
      var a = e.target.closest && e.target.closest('a[href^="#"]');
      if (a) {
        try {
          var to = document.getElementById(decodeURIComponent(a.hash.slice(1)));
          /* The site's script has opened the part by now and lands in the next frame, by its own bar's height. The app's
             landing comes right after it, by the app's bar. */
          if (inAppendix(to)) readerTurnedAPart(to);
          reveal(to);
        } catch (_) {}
      }
    }, true);
    var book = document.querySelector('#modal .modal-book');
    if (book) {
      var modal = book.closest('#modal');
      modal.classList.add('am-book');
      // Use the site's book data with the reader's Back and a separate scroll position.
      var dialog = modal.querySelector('.modal-dialog');
      var returnToShelf, origin, hiddenSiblings = [], opened = false;
      var remember = function (event) {
        if (opened) return;
        origin = event.target.closest && event.target.closest('[data-id]');
        returnToShelf = origin ? rememberBook(origin) : null;
        if (canonDetail && origin) canonDetail.capture();
      };
      document.addEventListener('pointerdown', remember, true);
      document.addEventListener('keydown', remember, true);
      document.addEventListener('click', remember, true);
      modal.setAttribute('role', 'main');
      modal.removeAttribute('aria-modal');
      var title = document.getElementById('modalTitle');
      if (title && dialog) canonDetail = bookPlaces(dialog);
      var notify = function () {
        var open = modal.classList.contains('open');
        if (open === opened) return;
        opened = open;
        if (open) {
          cancelLayout();
          for (var p = modal; p && p !== document.body; p = p.parentElement) {
            Array.from(p.parentElement.children).forEach(function (s) {
              if (s !== p && !s.inert) { s.inert = true; hiddenSiblings.push(s); }
            });
          }
          movedSinceGoto = true;
          pendingLine = null;
          dialog.scrollTop = 0;
          if (canonDetail) canonDetail.open(origin);
          if (title) { title.tabIndex = -1; title.focus({ preventScroll: true }); }
        } else {
          if (canonDetail) canonDetail.close();
          hiddenSiblings.forEach(function (s) { s.inert = false; });
          hiddenSiblings = [];
          if (origin && origin.isConnected) origin.focus({ preventScroll: true });
          if (returnToShelf) {
            // Supersede restoration of the unrelated paragraph behind the detail.
            // The normal layout retries handle late WebKit reflow, and user input cancels them.
            cancelLayout();
            pendingLine = null;
            scrolledSinceTurn = false;
            bookReturn = returnToShelf;
            returnToShelf = null;
            retainThroughLayout();
            bookReturn();
            if (canonDetail && keptPlace) post('place', keptPlace);
          }
        }
        post('book', { open: open });
        tellFar();
      };
      new MutationObserver(notify).observe(modal, { attributes: true, attributeFilter: ['class'] });
      notify();
    }
  }

  /* The full-size newspaper closes through the page's own Escape handler. Its
     history.back() can restore the old scroll position after popstate. Wait for
     that traversal before landing, keeping only the last Contents choice. */
  var clippingJump = null, clippingBack = null;
  function yieldClipping() {
    // A gesture or a newer action supersedes the queued sidebar selection.
    if (clippingJump) clearTimeout(clippingJump.timer);
    clippingJump = null;
  }
  function afterClipping(m) {
    if (clippingJump) { clippingJump.message = m; return true; }
    var box = document.querySelector('#clip-box.clip-box');
    if (!box) return false;
    var wasOpen = !box.hidden;
    if (!wasOpen && clippingBack) return false;
    if (wasOpen) window.__amEscape();
    if (!box.hidden || !window.history || !history.pushState) return false;
    // Close may already have hidden the scan while its Back is still pending.
    if (!wasOpen && !(history.state && history.state.clipOverlay)) return false;
    clippingBack = { from: scrollY, box: box };
    var pending = clippingJump = { message: m };
    function land() {
      if (clippingJump !== pending) return;
      clippingJump = null;
      if (box.hidden) receive(pending.message, true);
    }
    // A blocked history traversal must not strand the reader.
    pending.timer = setTimeout(land, 500);
    pending.land = land;
    return true;
  }
  addEventListener('popstate', function () {
    var back = clippingBack, pending = clippingJump;
    if (!back || back.returning) return;
    if (pending) clearTimeout(pending.timer);
    back.returning = true;
    back.beforeRestore = scrollY;
    // WebKit may restore scroll on the next paint. If Back arrived after
    // the fallback or a gesture, undo only a return to the clipping's origin.
    requestAnimationFrame(function () { requestAnimationFrame(function () {
      if (clippingBack !== back) return;
      clippingBack = null;
      if (pending && pending === clippingJump) pending.land();
      else if (back.box.hidden && Math.abs(scrollY - back.from) <= 1 && Math.abs(back.beforeRestore - scrollY) > 1) {
        lastY = back.beforeRestore;
        scrollTo({ top: back.beforeRestore, behavior: 'instant' });
      }
    }); });
  });
  addEventListener('pagehide', function () { yieldClipping(); clippingBack = null; });

  function receive(m, afterHistory) {
    if (!m || m.v !== V) return;
    switch (m.type) {
      case 'ending': ending(m); break;
      case 'dismissBook': {
        var close = document.querySelector('.am-book.open #modalClose');
        if (close) close.click(); else post('book', { open: false });
        break;
      }
      case 'env':
        setupCanon();
        env = m; textMax = m.textMax || 2; oldPlace = !!m.oldPlace;
        if (m.insets) setInsets(m.insets);
        setRoot(m.text || 1);
        break;
      case 'text': {
        /* Keep the illustrated opening at zero. A change of type can also
           change the iPad sidebar width before the resize event arrives. */
        if (document.body && !settling && !widthChanged() && Date.now() < userUntil) keep();
        if (document.body) retainThroughLayout();
        setRoot(m.factor || 1);
        if (openLength()) setTimeout(drawFrame, 400);      /* the slim bar takes its width from the column then */
        break;
      }
      case 'insets': setInsets(m); break;
      case 'goto': {
        /* A native Contents jump sends tint but never touches the web view.
           Stop outstanding search, fragment and saved-place retries on this page.
           A fresh explicit destination can always supersede the previous one. */
        if (!m.tint && !m.chosen && (clippingJump || contentsChosen || (m.unlessMoved && movedSinceGoto))) break;
        if (m.tint || m.chosen) contentsChosen = movedSinceGoto = !!m.tint;
        if (m.tint || m.chosen) chosenUntil = Date.now() + 1500;
        cancelLayout();
        pendingLine = null;
        if (!afterHistory && (m.tint || m.chosen) && afterClipping(m)) break;
        if (!m.tint && !m.chosen) restoreCanon(m.canonFilter);
        var how = applySteps(m.steps || []);
        /* An immediate turn may precede the first scroll event after a Contents
           jump. Cache the destination synchronously, even on a long page. */
        if (how) {
          var chapter = how.kind === 'heading' && anchors.indexOf(how.el) !== -1 &&
            how.el.getClientRects().length && article().contains(how.el) ? how.el : null;
          if (chapter) {
            // WebKit can deliver the programmatic scroll before or after this
            // call. Neither should overwrite the destination with a second sample.
            pendingLine = null;
            lastY = scrollY;
          }
          keep(chapter);
          atRest = scrollY;
          if ((m.tint || m.chosen) && keptPlace) post('place', keptPlace);
          else if (m.restore && keptPlace) {
            // Update the visible chapter without making a layout retry a new reading place.
            post('restoredPosition', { headingId: keptPlace.headingId, progress: keptPlace.progress });
          }
          /* A later try for a chapter's address. After the first jump WebKit can show the page at its top for some 60 ms.
             When the scroll event fell into them, the app was told of no chapter, and Contents marked none until the
             reader scrolled (29 December 2026). */
          else if (m.unlessMoved && keptPlace && keptPlace.headingId !== markedChapter) post('place', keptPlace);
        }
        if (canonDetail && m.restore && !m.unlessMoved && !m.tint && !m.chosen) canonDetail.reopen(m.canonBook);
        var button = how && how.el && how.el.matches('.apx2-row') && how.el.querySelector('.apx2-rowbtn');
        if (m.tint && how && how.kind !== 'top') tint(button || keptEl || blockAt(readingLine));
        break;
      }
      case 'find': yieldClipping(); cancelLayout(); chosenUntil = Date.now() + 6500; find(m.words, m.prefix || 0, m.within || ''); break;
      /* a key in the app (B-19): a screen less the bar, or a line */
      case 'scroll': {
        movedSinceGoto = true; byUser(); byHand = true;
        var top = parseFloat(getComputedStyle(document.documentElement).getPropertyValue('--am-top')) || 0;
        var by = m.page ? Math.max(40, innerHeight - top - 48) : 48;
        if (canonDetail && canonDetail.showing()) { canonDetail.scroll(m.down ? by : -by); break; }
        scrollBy({ top: m.down ? by : -by, behavior: 'instant' });
        break;
      }
      case 'top': toTop(); break;
      /* What the app did with its bar: boxes the page pins follow its foot. */
      case 'bar':
        barTold = m.up ? 'up' : 'down'; barSum = 0; barAway = m.up ? 0 : (m.height || 0);
        document.documentElement.style.setProperty('--am-away', barAway + 'px');   /* the site's slim bar (reader.css) */
        document.documentElement.style.setProperty('--am-corner', (m.corner || 0) + 'px');
        if (stickies && stickies.length) { try { fixSticky(); } catch (e) {} }
        break;
      case 'pause': if (canonDetail) canonDetail.save(); document.documentElement.setAttribute('data-am-paused', ''); pauseMedia(); break;
      case 'resume': document.documentElement.removeAttribute('data-am-paused'); break;
      case 'getSelection': sendSelection(); break;
    }
  }
  function pauseMedia() {
    var m = document.querySelectorAll('video, audio');
    for (var i = 0; i < m.length; i++) try { m[i].pause(); } catch (e) {}
  }
  function sendSelection() {
    var s = getSelection(), text = s ? String(s).replace(/\s+/g, ' ').trim() : '';
    if (!text) return;
    var q = text.slice(0, 300), words = q.split(' ');
    post('selection', { quote: q, fragment: ':~:text=' + encodeURIComponent(words.slice(0, 8).join(' ')).replace(/-/g, '%2D') });
  }
  window.__amReceive = receive;

  /* ------------------------------------------------------------ to the app */
  var placeT = 0, pendingLine = null, movingSince = 0;
  /* Contents follows the page while it moves. The place itself is worked out once the page rests, so a reader who
     kept swiping saw the chapter of the last rest marked, or none (second walk, 3). Only the mark and the progress go
     to the app here, and only when the chapter changes; no place is kept. */
  var markedAt = 0;
  function markChapter(now, sample) {
    if (!sample || now - markedAt < 200) return;
    markedAt = now;
    var h = headingAbove(sample.el), id = h ? (chapterIDs.get(h) || h.id) : null;
    if (id === markedChapter) return;
    post('passing', { headingId: id, progress: sample.progress });
  }
  function flushPlace() {
    clearTimeout(placeT);
    var sample = pendingLine;
    pendingLine = null;
    if (!sample || !sample.el.isConnected) return;
    keptPlace = currentPlace(sample);
    keptEl = sample.el;
    keptY = sample.y;
    atRest = -9;
    if (keptPlace) post('place', keptPlace);
  }
  /* A page that goes on moving tells its place on the way too. It was told at rest alone, and an app that ended within two seconds of a scroll had an
     older one or none (Duet's twentieth walk). The place that a turn puts back stays the one of the last rest. */
  function tellMoving(now) {
    if (now - movingSince < 400 || !pendingLine || !pendingLine.el.isConnected) return;
    movingSince = now;
    var p = currentPlace(pendingLine);
    if (p) { p.moving = true; post('place', p); }
  }
  function onScroll() {
    if (canonDetail && canonDetail.showing()) return;
    var y = scrollY, dy = y - lastY;
    if (clippingBack && clippingBack.returning) {
      if (Math.abs(y - clippingBack.from) <= 1) return;
      clippingBack.beforeRestore = y;
    }
    if (settling || clippingJump) { lastY = y; return; }
    /* Compare with the last accepted reading position. Isolated one-pixel
       drawing nudges return to it, while slow swipes accumulate real travel.
       Once a save is pending, keep the final small step of the gesture too. */
    if (!pendingLine && Math.abs(dy) <= 1.5) return;
    lastY = y;
    userScrolled = true;
    var now = Date.now();
    /* a glide after the finger keeps the reader's scroll going past the 2.5 s after the touch */
    if (now < userUntil) userUntil = Math.max(userUntil, now + 600);
    if (!oldPlace && now >= userUntil && now >= chosenUntil) return;
    if (widthChanged() && !scrolledSinceTurn) return;
    clearTimeout(keepT);
    clearTimeout(placeT);
    if (!pendingLine) movingSince = now;
    pendingLine = sampleLine();
    markChapter(now, pendingLine);
    placeT = setTimeout(flushPlace, 150);
    tellMoving(now);
  }
  /* The app's bar slides away as the reader reads on and comes back on a small scroll up, as the website's band does
     (the owner, 22 December 2026): 8 points down in one go hide it, 4 points up show it. It stands at the top of the
     page and at its end. A jump, a place put back, a turn or a page that moves by itself does not hide it. The app has
     the last word (VoiceOver, an open sheet): each turn of the scroll says it again. */
  var barY = 0, barSum = 0, barTold = 'up';
  function tellBar(way) {
    if (barTold === way) return;
    barTold = way;
    post('bars', { up: way === 'up' });
  }
  function atFoot() {
    var end = document.querySelector('nav.cr');
    if (end && end.getClientRects().length) return end.getBoundingClientRect().top <= innerHeight - bottomInset;
    return scrollY + innerHeight >= document.documentElement.scrollHeight - 2;
  }
  function moveBar() {
    var y = scrollY, d = y - barY, now = Date.now();
    barY = y;
    if (y <= 48 || atFoot()) { barSum = 0; tellBar('up'); return; }
    if (!d) return;
    if (settling || clippingJump || now < jumpUntil) { barSum = 0; return; }
    if ((d > 0) !== (barSum > 0)) { barSum = 0; barTold = ''; }
    barSum += d;
    if (barSum < -4) tellBar('up');
    else if (barSum > 8 && now < userUntil) tellBar('down');
  }
  /* More than one screen down the page, or down an open book of the Canon: the app's Menu offers Top of page there alone,
     as the website's does (the owner, 23 December 2026). */
  var farTold = null;
  function tellFar() {
    var y = canonDetail && canonDetail.showing() ? canonDetail.top() : scrollY, far = y > innerHeight;
    if (farTold === far) return;
    farTold = far;
    post('far', { far: far });
  }
  /* Back to the top of the article: the row in the app's menu, and a tap on the clock. Where it ends is a place the
     reader chose, and nothing on its way there (a place still being put back) may stop it. */
  function toTop() {
    yieldClipping();
    cancelLayout();
    movedSinceGoto = true;
    contentsChosen = false;
    if (canonDetail && canonDetail.showing()) { canonDetail.scroll(-1e7); return; }
    chosenUntil = Date.now() + 3000;
    var asked = userUntil;
    scrollTo({ top: 0, behavior: env.reduceMotion ? 'instant' : 'smooth' });
    setTimeout(function () {
      if (userUntil === asked && scrollY > 0) scrollTo({ top: 0, behavior: 'instant' });
    }, 1200);
  }
  function onClick(e) {
    if (restoringFilter) return;
    var part = e.target.closest && e.target.closest('.apx2-rowbtn, .apx2-xb, .apx2-back, .apx2-bback');
    if (part) { readerTurnedAPart(null, part.matches('.apx2-back, .apx2-bback')); return; }
    var a = e.target.closest && e.target.closest('a[href]');
    if (a) {
      var href = a.getAttribute('href') || '';
      /* footnote marks open the app's note sheet */
      if (href.charAt(0) === '#' && (a.closest('sup') || a.getAttribute('role') === 'doc-noteref')) {
        var id = href.slice(1);
        try { id = decodeURIComponent(id); } catch (e) {}   /* a stray % (review R-26) */
        var note = document.getElementById(id);
        if (note) {
          e.preventDefault();
          e.stopPropagation();       /* the site's script would open the Sources under the note and go there */
          var links = Array.prototype.map.call(note.querySelectorAll('a[href]'), function (l) { return { text: l.textContent, href: l.href }; });
          post('note', { heading: '', items: [note.textContent.replace(/\s+/g, ' ').trim()], links: links });
        }
      }
      return;
    }
    var img = e.target.closest && e.target.closest('img');
    if (img && !img.closest('[data-interactive], [data-no-zoom], a, button')) {
      var r = img.getBoundingClientRect();
      post('picture', { src: img.currentSrc || img.src, alt: img.alt || '', width: img.naturalWidth, height: img.naturalHeight,
                        rect: { x: r.left, y: r.top, w: r.width, h: r.height } });
      return;
    }
  }
  /* ------------------------------------------------------------ the top of the page (sitting 8, the owner's words)
     No running head above the page: the site's home link and menu go (the app's bar does that), and a line that
     sits there to say what the page belongs to ("A reading list for the age of AI") moves
     to after the date line, or, on a page with none, to the end of the title's block, in small capitals. Obsolete project labels are dropped. The website's page is not changed; only the reader's copy. */
  /* am-top-begin */
  /* A link to Amazon leaves the app without the part of its address that names an affiliate, and the sentence about
     earning by such links is not shown (the owner, 28 December 2026). The website keeps both. The link itself is made
     plain, since a copy of the words and a drag take the address from the page, and it is made plain again when the
     page's script gives it a new one. LinkRouter.plainShop does the same to an address on its way out. */
  function plainShop() {
    function plain(href) {
      var u;
      try { u = new URL(href, document.baseURI); } catch (e) { return href; }
      if (!/^https?:$/.test(u.protocol) || !/(^|\.)(amazon|amzn)\.(com?\.)?[a-z]{2,3}$/.test(u.hostname) || /(^|\.)aws\./.test(u.hostname)) return href;
      var parts = u.search.slice(1).split('&'), kept = parts.filter(function (p) {
        var name = p.split('=')[0];
        try { name = decodeURIComponent(name); } catch (e) {}
        return !/^(tag|ref_?|link_?code|linkid|ascsubtag|asc_.*|creative|creativeasin|camp|subscriptionid|maas)$/i.test(name);
      });
      var path = u.pathname.replace(/\/ref=[^\/]*/gi, '');
      if (kept.length === parts.length && path === u.pathname) return href;
      u.pathname = path;
      u.search = kept.join('&');
      return u.href;
    }
    function clean(a) {
      var href = a.getAttribute && a.getAttribute('href'), to = href && plain(href);
      if (to !== href) a.setAttribute('href', to);
    }
    function all(root) {
      clean(root);
      if (root.querySelectorAll) Array.prototype.forEach.call(root.querySelectorAll('a[href], area[href]'), clean);
    }
    all(document);
    new MutationObserver(function (list) {
      list.forEach(function (m) {
        if (m.type === 'attributes') clean(m.target); else Array.prototype.forEach.call(m.addedNodes, all);
      });
    }).observe(document, { subtree: true, childList: true, attributes: true, attributeFilter: ['href'] });
    var words = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT), node, line = /\s*\bAs an Amazon Associate,?\s+I earn from qualifying purchases\.?/gi;
    while ((node = words.nextNode())) {
      if (node.nodeValue.search(line) < 0 || node.parentElement.closest('script, style')) continue;
      node.nodeValue = node.nodeValue.replace(line, '');
      /* a paragraph that held this sentence alone goes with its space */
      if (!node.parentElement.textContent.trim()) node.parentElement.style.setProperty('display', 'none', 'important');
    }
  }
  function tidyTop() {
    try { plainShop(); } catch (e) {}
    /* An experiment has no reader.css: the site's bar and menu (22 December 2026) go here. */
    Array.prototype.forEach.call(document.querySelectorAll('.am-band, #am-mini'), function (e) {
      e.style.setProperty('display', 'none', 'important');
    });
    var rh = document.querySelector('.runhead'), lines = [];
    if (rh) {
      if (rh.hasAttribute('data-am-moved')) return;
      Array.prototype.forEach.call(rh.children, function (c) {
        if (c.matches('button, .menu-open, .menu-fallback, .home, .am-hide, [data-site-chrome], #site-menu, #site-menu-all')) return;
        var t = (c.textContent || '').replace(/\s+/g, ' ').trim();
        if (!t || /^\u2190/.test(t)) return;                     /* "← Artificial Minds": the app's bar goes home */
        /* the same link since 11 December 2026: Astra's arrow image and no "←" in its text; known by where it goes */
        var href = c.getAttribute && c.getAttribute('href');
        if (href && /^(\.\.\/|\/)?(index\.html)?$/.test(href.split('#')[0])) return;
        if (c.matches('.companion, .rh-comp') || /^(?:a )?companion to\b/i.test(t)) {
          c.classList.add('am-hide');
          return;
        }
        lines.push(c);
      });
    } else {
      /* An experiment: "← Can artificial minds feel? Search me." above its picture (nav.topnav or p.backnav). */
      rh = document.querySelector('nav.topnav, p.backnav');
      if (!rh || rh.hasAttribute('data-am-moved')) return;
      var a = rh.querySelector('a');
      if (a) {
        a.textContent = 'From the essay ' + a.textContent.replace(/^[\s\u2190]+/, '').trim();   /* draft words */
        a.removeAttribute('aria-label');   /* the site's own words for it, "Back to the essay", are no longer what stands there */
        lines.push(a);
      }
    }
    rh.setAttribute('data-am-moved', '');
    if (!lines.length) return;
    var line = document.createElement('p');
    line.className = 'am-belongs';
    lines.forEach(function (c, i) {
      if (i) line.appendChild(document.createTextNode(' \u00B7 '));
      c.removeAttribute('class');
      c.style.display = 'inline';
      line.appendChild(c);
    });
    var h1 = null, hs = document.querySelectorAll('h1');
    for (var i = 0; i < hs.length && !h1; i++) if (!hs[i].closest('nav, #site-menu, #site-menu-all')) h1 = hs[i];
    if (!h1) { rh.parentNode.insertBefore(line, rh.nextSibling); return; }
    var head = h1.closest('.hero-text, .page-head, .hero-plate, header, .hero') || null;
    var date = (head || h1.parentNode).querySelector('.dateline, time, .date, .when');
    if (date && (h1.compareDocumentPosition(date) & Node.DOCUMENT_POSITION_FOLLOWING)) {
      date.parentNode.insertBefore(line, date.nextSibling);
    } else if (head && head !== rh && !head.contains(rh)) {
      head.appendChild(line);
    } else {
      var after = h1.nextElementSibling;
      if (after && /byline|sub|dek|standfirst|deck|lede/.test(after.className || '')) h1 = after;
      h1.parentNode.insertBefore(line, h1.nextSibling);
    }
    /* Never inside a box that clips or that lies over a picture (6a's title plate on the manor, sweep D-F01): the line
       goes after the outermost such box. */
    /* In a header laid out as a grid or a row (The Grammar Trap), the line takes the whole width under it, never a column
       of its own beside the title (sweep N3-01, D4: the title broke over three lines at 700 pt and wider) */
    var pcs = line.parentElement && getComputedStyle(line.parentElement);
    if (pcs && /grid/.test(pcs.display)) line.style.gridColumn = '1 / -1';
    if (pcs && /flex/.test(pcs.display) && !/column/.test(pcs.flexDirection)) {
      var row = line.parentElement; row.parentNode.insertBefore(line, row.nextSibling);   /* under the row, not in it */
    }
    /* Only a box that is placed over the page, or that really cuts the line off: a page-wide sheet that clips its
       decoration only (2a, 2b) keeps the line under the title (sweep D2-04: it went to the very end of the page). */
    var out = null, lr = line.getBoundingClientRect();
    for (var a = line.parentElement; a && a !== document.body; a = a.parentElement) {
      var cs = getComputedStyle(a);
      if (cs.position === 'absolute' || cs.position === 'fixed') { out = a; continue; }
      if (/hidden|clip/.test(cs.overflow + cs.overflowX + cs.overflowY)) {
        /* the frame that holds a plate laid over its picture (6a), or a box that cuts the line off */
        var ar = a.getBoundingClientRect();
        if (out || lr.bottom > ar.bottom + 1 || lr.top < ar.top - 1 || lr.right > ar.right + 1 || lr.left < ar.left - 1) out = a;
        /* a frame whose picture lies under the words, placed in it absolutely (6a since site commit aa3ec31: its title
           band is in the frame's flow, so the band is no longer the absolute box) */
        else for (var k = a.firstElementChild; k; k = k.nextElementSibling)
          if (!k.contains(line) && getComputedStyle(k).position === 'absolute' && k.querySelector('img, picture')) { out = a; break; }
      }
    }
    if (out) {
      out.parentNode.insertBefore(line, out.nextSibling);
      /* line it up with the page's text column below it */
      var ps = document.querySelectorAll('p'), col = null;
      for (var k = 0; k < ps.length && !col; k++)
        if ((line.compareDocumentPosition(ps[k]) & Node.DOCUMENT_POSITION_FOLLOWING) && ps[k].textContent.trim()) col = ps[k];
      var x = col ? col.getBoundingClientRect().left - line.getBoundingClientRect().left : 0;
      if (x > 0) { line.style.paddingLeft = x + 'px'; line.style.paddingRight = x + 'px'; }
    }
  }
  /* am-top-end */

  /* The drawings on A Likely Story's old paper load with the page and are decoded as they are drawn. Asked for late and
     decoded apart, they had arrived and were still not drawn, a different set on every visit (second walk, 2). The
     sheet keeps its own layer: without it hairlines show where the pieces of its torn edge meet. */
  function steadyPictures() {
    document.querySelectorAll('.paper img').forEach(function (i) { i.decoding = 'sync'; i.loading = 'eager'; });
  }

  /* A finger that scrolls leaves WebKit's :hover on the row it touched, so the row stayed underlined, and red in an
     experiment, as if it had been chosen. The page's hover styles count for a mouse or a trackpad alone. An experiment
     gets this part too (SiteWebView). */
  /* am-mouse-begin */
  function stylesForAMouseAlone() {
    var mouse = ':hover:where([data-am-pointer] *)', root = document.documentElement;
    function walk(rules) {
      for (var i = 0; i < rules.length; i++) {
        var r = rules[i];
        if (r.selectorText && /:hover(?!:where\(\[data-am-pointer\])/.test(r.selectorText)) {
          r.selectorText = r.selectorText.replace(/:hover(?!:where\(\[data-am-pointer\])/g, mouse);
        }
        if (r.cssRules) walk(r.cssRules);
      }
    }
    function all() {
      for (var j = 0; j < document.styleSheets.length; j++) {
        try { walk(document.styleSheets[j].cssRules); } catch (e) {}
      }
    }
    function by(e) {
      var is = e.pointerType === 'mouse';
      if (is !== root.hasAttribute('data-am-pointer')) root.toggleAttribute('data-am-pointer', is);
    }
    all();
    addEventListener('load', all);   /* a style sheet that came late */
    ['pointerdown', 'pointermove'].forEach(function (t) { addEventListener(t, by, { capture: true, passive: true }); });
  }
  /* am-mouse-end */
  function ready() {
    setupCanon();
    try { stylesForAMouseAlone(); } catch (e) {}
    try { steadyPictures(); } catch (e) {}
    /* 'ready' is posted even if the page's markup surprises tidyTop (review R-14) */
    try { oneColumn(); } catch (e) {}
    try { tidyTop(); } catch (e) {}
    /* headings the reader hides (About's "Send a message") are not offered in Contents (tester B-25) */
    var shown = Array.prototype.filter.call(article().querySelectorAll('h1[id], h2[id], h3[id]'), function (h) { return h.getClientRects().length > 0 && !past(h); });
    var heads = shown.map(function (h) {
      return { id: h.id, text: h.textContent.replace(/\s+/g, ' ').trim(), level: +h.tagName.charAt(1) };
    });
    var root = document.documentElement;
    post('ready', {
      piece: root.getAttribute('data-piece'), exp: root.getAttribute('data-exp'), headings: heads,
      markers: { end: !!document.querySelector('[data-end]'), siteChrome: !!document.querySelector('[data-site-chrome]'),
                 interactive: !!document.querySelector('[data-interactive]') }
    });
    farTold = null;      /* a page loaded again in the same view says it anew */
    tellFar();
    var ro = new ResizeObserver(function () {
      // A page reflow can finish without another window resize. Height-only
      // changes (e.g. opening a disclosure) must not move the reading line.
      reconcileWidth();
      keepFrame();
      post('layout', { height: document.documentElement.scrollHeight });
    });
    ro.observe(document.body);
  }

  /* Where the page set its title and lead picture, in page coordinates, once its pictures and fonts have
     arrived: the app's cover glides its own title and picture there and then lifts away (mock round 9, the seam). */
  function box(el) {
    if (!el) return null;
    var r = el.getBoundingClientRect();
    if (!r.width || !r.height) return null;
    return [r.left + scrollX, r.top + scrollY, r.width, r.height];
  }
  /* the title's content box: the cover sets its lines inside it (covers.json measures the same box) */
  function contentBox(el) {
    var b = box(el); if (!b) return null;
    var cs = getComputedStyle(el), pl = parseFloat(cs.paddingLeft) || 0, pt = parseFloat(cs.paddingTop) || 0;
    return [b[0] + pl, b[1] + pt, el.clientWidth - pl - (parseFloat(cs.paddingRight) || 0), el.clientHeight - pt - (parseFloat(cs.paddingBottom) || 0)];
  }
  /* the top of each line of the title's text, in page coordinates (for the trace of the seam) */
  function lineTops(el) {
    var r = document.createRange(); r.selectNodeContents(el);
    var out = [], rs = r.getClientRects();
    for (var i = 0; i < rs.length; i++) {
      var t = Math.round((rs[i].top + scrollY) * 10) / 10;
      if (rs[i].width > 1 && (!out.length || Math.abs(t - out[out.length - 1]) > 4)) out.push(t);
    }
    return out;
  }
  function postHead() {
    var h = null, hs = document.querySelectorAll('h1');
    for (var i = 0; i < hs.length && !h; i++) if (hs[i].getBoundingClientRect().height > 0) h = hs[i];
    var pic = null;
    if (h) {
      var imgs = document.querySelectorAll('header img, .hero img, figure img, img');
      for (var j = 0; j < imgs.length && !pic; j++) {
        var r = imgs[j].getBoundingClientRect();
        if (r.width >= 120 && (imgs[j].compareDocumentPosition(h) & Node.DOCUMENT_POSITION_FOLLOWING)) pic = imgs[j];
      }
    }
    post('head', { title: contentBox(h), picture: box(pic), lines: h ? lineTops(h) : [], top: parseFloat(getComputedStyle(document.documentElement).paddingTop) || 0, sy: scrollY });
  }
  var headSent = false;
  function headOnce() { if (headSent) return; headSent = true; postHead(); }
  /* Boxes the page pins while it scrolls (9's side cards, 7's shelf heads) pin below the app's bar, not under it
     (sweep D-P06). Their own top is kept and the bar's height added to it. */
  var stickies = null, barAway = 0;
  function fixSticky() {
    var top = Math.max(0, (parseFloat(getComputedStyle(document.documentElement).getPropertyValue('--am-top')) || 0) - barAway);
    if (!stickies) {
      stickies = [];
      var all = document.body ? document.body.querySelectorAll('*') : [];
      for (var i = 0; i < all.length; i++) {
        var cs = getComputedStyle(all[i]);
        if (cs.position === 'sticky' && !all[i].closest('.modal, .clip-box, [aria-modal]')) stickies.push([all[i], parseFloat(cs.top) || 0]);
      }
    }
    for (var j = 0; j < stickies.length; j++) {
      var st = stickies[j][0];
      st.style.setProperty('top', (stickies[j][1] + top) + 'px', 'important');
      /* a pinned box taller than the room under the bar scrolls inside itself, never off the screen (sweep D3, 9) */
      var room = innerHeight - top - stickies[j][1] - 8;
      if (st.getBoundingClientRect().height > room) { st.style.setProperty('max-height', room + 'px', 'important'); st.style.setProperty('overflow-y', 'auto', 'important'); }
    }
  }
  addEventListener('load', function () {
    try { fitWide(); } catch (e) {}
    try { fixSticky(); } catch (e) {}
    if (document.fonts && document.fonts.ready) document.fonts.ready.then(headOnce, headOnce); else headOnce();
    setTimeout(headOnce, 1200);
  });

  /* A pop-up of the page's own (page 7's book cards: role=dialog, aria-modal) stops the page from scrolling, so the
     bars could never come back by scrolling: when one opens, the bars show, so Back is always there (testers C-23,
     D-F08). Only changes on dialogs and the body are looked at. */
  var dialogOpen = false;
  function openDialog() {
    var ds = document.querySelectorAll('[aria-modal="true"], dialog[open]');
    for (var i = 0; i < ds.length; i++) {
      var cs = getComputedStyle(ds[i]);
      if (cs.display !== 'none' && cs.visibility !== 'hidden' && parseFloat(cs.opacity || '1') > 0.05 && ds[i].getClientRects().length > 0) return ds[i];
    }
    return null;
  }
  function checkDialog() {
    var open = !!openDialog();
    if (open && !dialogOpen) post('bars', { up: true });
    dialogOpen = open;
  }
  /* The app's own Escape (its key command takes the key before the page sees it, on a device with a keyboard) asks
     here first: with a pop-up of the page open, the key goes to the page, which closes it, and the app stays on the
     page. True when the page used the key (step 4, S4-webkit-02). */
  window.__amEscape = function () {
    var closeBook = document.querySelector('.am-book.open #modalClose');
    if (closeBook) { closeBook.click(); return true; }
    var d = openDialog();
    if (!d) {
      if (Date.now() - escUsed < 400) return true;
      if (!document.querySelector('.apx2-row.apx2-open')) return false;
      asked = true;
      try { return !document.body.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', code: 'Escape', bubbles: true, cancelable: true })); }
      finally { asked = false; }
    }
    var state = function () { return [d.className, d.hidden, d.open, d.getAttribute('style'), !!openDialog()].join('|'); };
    var was = state(), t = document.activeElement || document.body;
    var ev = new KeyboardEvent('keydown', { key: 'Escape', code: 'Escape', bubbles: true, cancelable: true });
    t.dispatchEvent(ev);
    return ev.defaultPrevented || state() !== was;
  };
  function watchDialogs() {
    if (!window.MutationObserver || !document.documentElement) return;
    new MutationObserver(function (list) {
      for (var i = 0; i < list.length; i++) {
        var t = list[i].target;
        if (t === document.body || (t.matches && t.matches('[aria-modal], dialog, .modal, .modal-backdrop'))) { setTimeout(checkDialog, 60); return; }
      }
    }).observe(document.documentElement, { attributes: true, subtree: true, attributeFilter: ['class', 'style', 'open', 'hidden'] });
  }
  if (document.documentElement) watchDialogs(); else document.addEventListener('DOMContentLoaded', watchDialogs);

  addEventListener('scroll', onScroll, { passive: true });
  addEventListener('scroll', moveBar, { passive: true });
  addEventListener('scroll', tellFar, { passive: true });
  addEventListener('resize', tellFar);
  addEventListener('click', onClick, true);
  addEventListener('error', function (e) { post('error', { message: String(e.message || ''), source: String(e.filename || '') }); });
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', ready); else ready();

  /* For the tests in AMCore (node): the key functions, nothing else. */
  if (typeof module === 'object' && module.exports) module.exports = { placeKey: placeKey, normalise: normalise, quote: quote };
})();
