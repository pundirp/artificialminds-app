"""The planted faults: for each test of the gate and each check of the quick level, a bug that it must catch.

A test counts once it has failed on a fault. These are the faults, so that anybody can see it fail again:

  python3 tools/test.py plant --list
  python3 tools/test.py plant NAME         on Linux for the checks; for a screen test it says how to run it on the Mac
  python3 tools/test.py plant checks       every fault that Linux can show, one after the other

plant(name, row, what a reader or the owner would meet, edits..., says=...) plants one fault. An edit is (file, old text, new
text): the old text stands in the file exactly once, else the plant no longer fits the code and test_plants.py says so.
Then move the plant with the code: find where that behaviour lives now. "page:<address>" is a bundled page by its address.
`says` is what the failed test must say, so that a test that fails for another reason does not count.

A screen plant has no edits of its own. All of them are built into one app (APP), and each wakes only for its own test, so
one build on the Mac proves them all. `switches` are launch switches the app already has for an old fault; `page` is a script
that the app runs in its page twice a second.
"""
PLANTS = {}
ASK = "URL" + "Session"         # in two parts: a rule looks for the whole word in the tests


def plant(name, row, what, *edits, says, switches=(), page="", devices=("se", "ipad"), needs=""):
    assert name not in PLANTS, name
    PLANTS[name] = {"name": name, "row": row, "what": what, "edits": edits, "says": says, "switches": list(switches),
                    "page": page, "devices": devices, "needs": needs}


# ---------------------------------------------------------------- the quick check

plant("place-off-by-a-line", "reader-place", "An essay comes back a line and a half too low",
      ("Contract/reader.js", "scrollY + r.top + (fraction || 0) * r.height - readingLine)", "scrollY + r.top + (fraction || 0) * r.height - readingLine + 40)"),
      says="FAIL")
plant("place-lost-under-picture-script", "reader-place", "The place is lost where a picture stands at the top: the fault of build 17",
      ("Contract/reader.js", "Math.min(1, (readingLine - r.top) / r.height)", "Math.min(1, Math.max(0, (readingLine - r.top) / r.height))"),
      says="FAIL")
plant("first-same-words-win", "reader-place", "On a changed page the first of the same words is taken, as until 24 December: the Law opened at its top",
      ("Contract/reader.js", "if (rank > most || (rank === most && off < least))", "if (!best)"), says="FAIL")
plant("path-is-second-guessed", "kept-places", "On a page that did not change the kept path is not followed when a picture without words stands there: such a guard stood in the first cure of 24 December",
      ("Contract/reader.js", "el = byPath(s.path); }", "el = byPath(s.path); if (el && !quote(el.textContent)) el = null; }"), says="kept-places .* left at")
plant("newspaper-keeps-its-step", "reader-clipping", "After the full-size newspaper Back must be pressed twice",
      ("Contract/reader.js", "if (!wasOpen && !(history.state && history.state.clipOverlay)) return false;", "return false;"),
      says="FAIL")
plant("canon-loses-its-place", "canon-detail", "A Canon book closes and the list stands elsewhere",
      ("Contract/reader.js", "      var target = y;\n      if (before && title.isConnected", "      var target = 0;\n      if (before && title.isConnected"),
      says="Error")
plant("experiment-lands-high", "experiment-landing", "A search result opens an experiment far from its line",
      ("App/Reader/SiteWebView.swift", "window.scrollBy({", "window.scrollBy({}, {"), says="Error")
plant("experiment-size-twice", "experiment-type", "Each new text size in an experiment is multiplied with the last",
      ("App/Reader/SiteWebView.swift", "        if (first || width !== window.innerWidth) {\n          root.style.removeProperty('font-size');\n", "        if (true) {\n"),
      says="compounded size")
plant("privacy-category-gone", "privacy-manifests", "The manifest no longer names an interface that the code uses: Apple refuses the build",
      ("App/Resources/PrivacyInfo.xcprivacy", "<string>NSPrivacyAccessedAPICategoryUserDefaults</string>", "<string>NSPrivacyAccessedAPICategorySystemBootTime</string>"),
      says="UserDefaults")
plant("isolated-build-calls-out", "isolated-build", "New code asks the network by itself in the build that must be cut off",
      ("App/Shell/ReadingMenu.swift", "import SwiftUI\n", "import SwiftUI\nprivate let ping = " + ASK + ".shared.dataTask(with: URL(string: \"https://example.org\")!)\n"),
      says=ASK)
plant("title-older-than-the-page", "bundle-words", "The menu shows an essay's title in older words than its page",
      ("Starter/app.json", '"title": "A Talking Machine of Your Own"', '"title": "An Artificial Mind of Your Own"'), says="differ")
plant("link-to-a-missing-page", "bundle-complete", "The site links to a new essay that did not come into the bundle",
      ("page:about/about.html", "</main>", '<p><a href="../a-new-essay/a-new-essay.html">A New Essay</a></p></main>'), says="a-new-essay.html")
plant("site-renames-its-bar", "bundle-hooks", "The site renames its bar, so the app shows the site's bar under its own",
      ("page:about/about.html", '<header class="am-band">', '<header class="site-band">'), says="runhead")
plant("browser-words", "visible-words", "A new sentence speaks of a browser tab",
      ("AMCore/Sources/AMCore/Util/Words.swift", '"No connection. What is kept still opens."', '"No connection. What is kept still opens in this browser tab."'),
      says="browser")
plant("a-step-may-fail", "pipeline-rules", "A failing step of a workflow leaves its run green",
      (".github/workflows/quick.yml", "      - name: Run the checks\n", "      - name: Run the checks\n        continue-on-error: true\n"), says="continue-on-error")
plant("a-tap-by-position", "pipeline-rules", "A new screen test taps a place on the screen",
      ("UITests/Behaviours/MenuTests.swift", "        tap(tile, what)\n", "        tap(at: CGPoint(x: 100, y: 300))\n"), says="finger-library")
plant("the-runner-forgets-failures", "pipeline-self-tests", "The runner calls a level with a failed check a pass",
      ("tools/test.py", '        s["problems"].append(f"{r[\'id\']}: {r[\'status\']}")\n', "        pass\n"), says="FAIL")
plant("a-wide-table", "layout-widths", "A table on About is wider than a phone, so the page slides sideways",
      ("page:about/about.html", "</main>", '<table style="width:520px"><tr><td>a</td><td>b</td></tr></table></main>'), says="about")
plant("page-takes-the-room-under-the-bar", "layout-widths", "The site's white paper takes the room under the bar, so every essay begins behind it: found on 23 December",
      ("Contract/reader.css", "html { padding-top: var(--am-top, 0px) !important; padding-bottom: var(--am-bottom, 0px) !important; }",
       'body::before { content: ""; display: block; height: var(--am-top, 0px); }'), says="behind the app's bar")
plant("drawing-fills-the-ipad", "layout-widths", "At Extra large on an iPad a drawing takes the whole width, its letters twice as large as the caption",
      ("Contract/reader.css", "html[data-am-large] figure svg.ff { max-inline-size: min(100%, calc(var(--ff-w) * 1rem)); }", ""), says="larger than its caption")
plant("extra-large-breaks-a-row", "layout-text-sizes", "At Extra large a row of buttons grows past the side",
      ("page:about/about.html", "</main>", '<p style="white-space:nowrap;width:max-content">A row of words that does not wrap at all when the letters grow to Extra large on a small phone</p></main>'),
      says="about")
plant("progress-runs-backwards", "unit-logic", "Continue reading counts what is left as what is read",
      ("AMCore/Sources/AMCore/Place/ReadingPlace.swift", "min(1, max(0, progress))", "min(1, max(0, 1 - progress))"), says="failed", needs="swift")
plant("widget-picture-too-large", "unit-logic", "The widget hands the system a picture of 700 pixels again, and iPhone SE shows a grey square: found on 24 December",
      ("AMCore/Sources/AMCore/Today/WidgetPicture.swift", "return max(1, Int(min(long, side)))", "return max(1, Int(min(long, 700)))"), says="failed", needs="swift")
plant("widget-week-keeps-a-bad-picture", "unit-logic", "One picture that the system refuses empties the widget for the whole week",
      ("AMCore/Sources/AMCore/Today/WidgetPicture.swift", "if let r = read(day), isAccepted(pixelWidth: r.width, pixelHeight: r.height, boxWidth: boxWidth, boxHeight: boxHeight) {",
       "if let r = read(day) {"), says="failed", needs="swift")
plant("search-forgets-stems", "unit-search", "Search finds only the exact word",
      ("AMCore/Sources/AMCore/Search/SearchEngine.swift", "for y in stemOf[x].flatMap({ group[$0] }) ?? [] { add(y, wt) }", "for y in [x] { add(y, wt) }"),
      says="failed", needs="swift")

plant("sheet-with-a-title-of-its-own", "sheets-shared-parts", "Contents draws its title in a size of its own again",
      ("App/Reader/ContentsSheet.swift", 'SheetTitle(text: Words.contents, id: "contents-heading")', 'Text(Words.contents).font(Theme.serif(17)).accessibilityIdentifier("contents-heading")'),
      says="sets a font by itself|no SheetTitle")
plant("a-line-over-a-row-of-settings", "sheets-shared-parts", "The rows of Settings that lead on have their hair lines again",
      ("App/Settings/SettingsView.swift", "SheetRow(words: title, rule: false) {\n            if icon", "SheetRow(words: title) {\n            if icon"), says="a hair line stands in it")
plant("uncarved-drawing-on-a-card", "card-drawings", "The card of article 2 has the drawing with its white paper, and no pink stands behind the figures: the owner's comment of 26 December",
      ("Pages/manifest.json", '"name": "77d883a76d289bfbece8.webp"', '"name": "cd7500ad1d41e379175c.webp"'),
      ("Starter/files/manifest.json", '-700-carved.webp": "77d883a76d289bfbece8.webp"', '-700-carved.webp": "cd7500ad1d41e379175c.webp"'),
      says="FAULT 10-feel-search-me-g20-700: .* White stands")

# ---------------------------------------------------------------- the gate, on the Mac

ONCE = "if (!window.amPlanted) { window.amPlanted = 1; %s } return '';"
plant("home-words-dead", "home-card-opens-essay", "A tap on the open card's words does nothing", says="it did not come")
plant("page-opens-lower", "home-card-opens-essay", "The essay opens a screen down, past its title",
      page=ONCE % "scrollTo(0, 900);", says="title on the screen")
plant("logo-leaves-card-open", "home-logo-from-anywhere", "The logo goes Home and the card stays open", says="as before|first card|no card stands open")
plant("logo-goes-to-latest", "home-logo-from-anywhere", "The logo leads to another tab", says="first card|Home tab")
# The last inch of a list, where `bring` accepts less than its 12 points: on the iPad the second
# article is in the Menu's first row. For the faults from here to menu-ends-at-the-foot the rows over the cards are left out, so that the
# cards or Load more stand at the list's very edge.
plant("menu-first-row-cut", "home-logo-from-anywhere", "The Menu's first row of cards is cut off, and no scrolling shows the rest", says="it is cut off", devices=("ipad",))
plant("menu-first-row-covered", "home-logo-from-anywhere", "Settings lies over the edge of the Menu's first row of cards", says="it is covered by the button 'Settings", devices=("ipad",))
plant("menu-first-row-under-a-link", "home-logo-from-anywhere", "A link lies over the edge of the Menu's first row of cards", says="it is covered by the link 'Site map'", devices=("ipad",))
plant("menu-first-row-under-a-switch", "home-logo-from-anywhere", "A switch lies over the edge of the Menu's first row of cards", says="it is covered by the switch 'Large cards'", devices=("ipad",))
plant("menu-first-row-under-a-picture", "home-logo-from-anywhere", "A picture lies over the edge of the Menu's first row of cards", says="it is covered by the picture 'A drawing'", devices=("ipad",))
plant("menu-first-row-under-a-plain-strip", "home-logo-from-anywhere", "A bar's plain ground, without a word, lies over the edge of the Menu's first row", says="something without a name: .* stand still", devices=("ipad",))
plant("menu-first-row-under-a-wash", "home-logo-from-anywhere", "A half clear shade lies over the edge of the Menu's first row", says="something without a name: .* stand still", devices=("ipad",))
plant("menu-under-glass", "home-logo-from-anywhere", "An empty layer that nobody sees lies over the Menu's list and takes every touch", says="a finger cannot reach it", devices=("ipad",))
plant("menu-under-the-keyboard", "menu-opens-article", "The Menu opens with its keyboard up, and the list neither moves nor makes room for it", says="points of it are under the keyboard", devices=("se",))
plant("menu-ends-at-the-foot", "menu-opens-article", "The Menu's last row stands at the very foot of the screen, under the home indicator, and no scrolling lifts it", says="in the strip at the screen's foot", devices=("se",))
plant("strip-forgets", "continue-reading-follows", "Home forgets what was read last", says="the strip names the essay just read")
plant("place-lost-under-a-picture", "continue-reading-follows", "The place is lost where a picture stands at the top: the fault of build 17", says="another height")
plant("a-stretch-is-not-drawn", "read-to-the-end", "A stretch of a long essay stays white",
      page="document.querySelectorAll('main *').forEach(function (e) { var y = e.getBoundingClientRect().top + scrollY; if (y > 5000 && y < 11000) e.style.setProperty('visibility', 'hidden', 'important'); }); return '';",
      says="the screen is empty")
plant("read-next-is-empty", "read-to-the-end", "Continue reading stands at the end with no essay under it",
      page="document.querySelectorAll('nav.cr li').forEach(function (a) { a.remove(); }); return '';", says="under Continue reading|links to other essays")
plant("quit-loses-place", "quit-and-come-back", "The reader's place is gone after a quit", says="another height|is not on the page")
plant("changed-page-opens-at-its-top", "changed-page-keeps-place", "After an update that changed an article it opens at its top: Duet's fifth walk", says="another height")
plant("quit-loses-text-size", "quit-and-come-back", "The chosen text size is forgotten after a quit", says="as large as the reader chose|enough short lines|the paragraph fills")
plant("page-moves-a-point", "page-holds-still", "The page moves by a point after it has opened: the owner's comment on build 11",
      switches=("-uiTestingOld", "NUDGE"), says="with no finger on it")
plant("heading-settles-late", "page-holds-still", "The heading moves down when a late style arrives",
      page=ONCE % "var h = document.querySelector('h1'); setTimeout(function () { h.style.setProperty('margin-top', (parseFloat(getComputedStyle(h).marginTop) + 4) + 'px', 'important'); }, 1500);",
      says="moved by .* with no finger on it")
plant("essay-behind-the-bar", "read-to-the-end", "The site's white paper takes the room under the bar, so every essay begins behind it: found on 23 December",
      page="document.documentElement.style.setProperty('padding-top', '0px', 'important'); return '';", says="begins behind the bar")
plant("back-is-60-points-off", "link-and-back", "Coming back from a link, the page stands 60 points off", says="same point")
plant("swipe-from-the-edge-alone", "link-and-back", "The swipe back starts in the outer 16 points alone, so most thumbs miss it: the fault of build 17", says="swipe back|reached again|same point")
plant("outside-link-moves-the-page", "outside-link", "The article moves by 60 points while the browser is open", says="same point")
plant("outside-link-dead", "outside-link", "A link to another website does nothing", says="opens the browser")
plant("contents-wrong-chapter", "contents-to-chapter", "Contents leads to the chapter after the one that was tapped", says="stands between the bar")
plant("contents-marks-nothing", "contents-to-chapter", "Contents marks no chapter", says="Contents marks the chapter")
plant("copy-link-says-nothing", "copy-link-says-so", "Copy link gives no sign", says="Link copied")
plant("copy-link-wrong-address", "copy-link-says-so", "Copy link copies the address of the home page", says="the essay's address")
plant("copy-link-never-says-it-again", "copy-link-says-so", "The row says Link copied for ever", says="goes back to")
plant("link-copied-over-the-words", "copy-link-largest-text", "At the largest text Link copied is printed over Copy link: found by the second reader on 26 December", says="lies over Copy link")
plant("offline-offer-leads-nowhere", "offline-notice", "Keep for offline opens Settings at its top", says="keeping for offline", devices=("se",))
plant("offline-line-lost-in-gallery", "offline-notice", "The Gallery does not say that there is no connection", says="is not equal to|on Gallery")
plant("try-again-dead", "page-fails-says-so", "Try again does nothing", says="still there after")
plant("menu-row-dead", "menu-opens-article", "A row of the Menu does nothing", says="did not come")
plant("page-opens-empty", "menu-opens-article", "The page opens and shows nothing",
      page="document.documentElement.style.setProperty('opacity', '0', 'important'); return '';", says="something stands on the screen|the page that opens is")
plant("page-is-slow", "menu-opens-article", "A page takes far longer than a reader waits", switches=("-uiTestingForce", "NOPAINT"), says="did not come within")
plant("rest-opens-article", "menu-scroll-opens-nothing", "A finger that rests on a row and then scrolls opens it: found on 22 December",
      switches=("-uiTestingOld", "DRAG"), says="opened an article")
plant("menu-contents-everywhere", "menu-actions-on-top", "The Menu offers Contents over About, which has none", says="the rows over About")
plant("menu-opens-at-the-card", "menu-actions-on-top", "The Menu opens scrolled to the articles, as until build 24", says="opens at its top")
plant("menu-half-a-row", "menu-load-more", "The first view ends with a row that is not full", says="the first view from Home")
plant("menu-open-article-left-out", "menu-load-more", "The open article is missing from the first view", says="over article 6")
plant("menu-top-of-page-dead", "menu-top-and-contents", "Top of page closes the Menu and the page stays where it was", says="stands at another height")
plant("menu-top-everywhere", "menu-top-far-down-alone", "Top of page is offered at a page's start, as until 23 December", says="Top of page less than one screen down")
plant("menu-line-over-the-first-row", "menu-top-far-down-alone", "Without Top of page, a line stands over the first row", says="no line stands over the first row")
plant("menu-about-on-about", "menu-actions-on-top", "The Menu over About has a row to About", says="the rows over About")
plant("page-pulled-shows-white", "page-pink-past-the-ends", "Past the ends of a page there is white, as until 23 December", says="pink where the page is pulled past its start")
plant("selection-lost", "page-selection-and-copy", "Selected words lose their selection within half a second: found on 24 December", says="Copy in the system")
plant("foot-words-hidden", "foot-words-go-home", "The words at an essay's end are not shown, as until 23 December", says="the words Artificial Minds at the essay's end")
plant("foot-words-leave-the-card-open", "foot-words-go-home", "The words at an essay's end go Home and leave its card open", says="every card is closed|first card is on the screen")
plant("menu-contents-closes-the-column", "menu-top-and-contents", "Contents in the Menu closes the iPad's open column", says="the open column stays", devices=("ipad",))
plant("icons-ignore-reduce-motion", "icons-tabs-move-once", "The tab's icons move with Reduce Motion switched on", says="with Reduce Motion no icon moves", devices=("se",))
plant("tab-waits-for-its-icon", "icons-tabs-move-once", "A tapped tab opens when its icon has come to rest", says="waits for no motion", devices=("se",))
plant("icons-move-by-themselves", "icons-tabs-move-once", "On an iPad, whose bar has no icons, the tabs draw them all the same", says="each tap moves its icon once", devices=("ipad",))
plant("result-opens-at-the-top", "search-result-and-back", "A search result opens its article at the top", says="own line is on the screen")
plant("search-word-lost-on-back", "search-result-and-back", "Back from a result, the search is empty", says="still holds the word|the results, after")
plant("card-without-its-picture", "search-result-and-back", "An article among the results stands there without its drawing", says="picture on the pale pink ground")
plant("typed-word-stays-grey", "search-result-and-back", "The typed word looks like the rest of its sentence", says="typed word stands in ink")
plant("sheet-off-the-grid", "sheets-share-edges", "The rows of Contents stand 6 points in from the other sheets'", says="begins? at the margin")
plant("number-said-twice", "menu-load-more", "VoiceOver says the number of a card in the Menu twice: found by the second reader on 26 December", says="says the number once")
plant("share-card-has-no-line", "sheets-share-edges", "On the iPad Share is a white card on a white page with no line round it", says="of Share's card", devices=("ipad",))
plant("close-stands-lower", "sheets-share-edges", "Every close button stands 4 points under its title", says="stand on one line")
plant("field-border-goes-dark", "field-keeps-its-border", "The field's border darkens with the keyboard: the owner's comment of 25 December", says="hair line|nothing darker")
plant("slider-takes-the-stop-before", "text-size-slider", "A tap on a stop of the text size takes the stop before it", says="is the chosen size")
plant("handle-stays-where-it-was-let-go", "text-size-slider", "Let go beside a stop, the handle stays there and names a size it does not stand on", says="the handle stands on the stop")
plant("slider-line-stays-grey", "text-size-slider", "The line is grey on both sides of the handle", says="in ink up to the handle alone")
plant("preview-stays", "text-size-preview", "The words under the slider stay as large as they were", says="the lines of the preview stand")
plant("preview-box-grows", "text-size-preview", "The pink box grows with its words, and all under it jumps", says="one height at every size|have faded at its foot")
plant("scroll-sets-the-size", "text-size-scroll-safe", "A finger that comes down on the slider and scrolls sets the text size", says="leaves the size alone|scrolls Settings")
plant("voiceover-cannot-adjust", "text-size-spoken", "VoiceOver reads the slider and a swipe up on it does nothing", says="VoiceOver after up")
plant("preview-read-aloud", "text-size-spoken", "VoiceOver reads a line about an essay after Text size", says="are not read out")
plant("handle-glides-all-the-same", "text-size-reduce-motion", "The handle glides with Reduce Motion switched on", says="never between two stops")
plant("line-in-settings", "settings-sections", "A hair line stands over About, Send a message and Privacy policy again: the owner's comment of 26 December", says="a hair line stands there")
plant("sections-stand-closer", "settings-sections", "The sections of Settings stand 24 points apart, as the groups of a list do", says="the space over the second section")
plant("keep-forgotten-after-a-quit", "keep-gallery-switch", "The switch is on and nobody writes it down: after a quit it is off and the pictures are gone", says="arrive by themselves|after a new start")
plant("off-keeps-the-pictures", "keep-gallery-switch", "Switched off, the pictures stay on the device", says="the pictures are gone")
plant("keep-gives-up", "keep-gallery-carries-on", "Pictures that failed once are never asked for again: until 26 December the reader had to press Keep a second time", says="arrive by themselves")
plant("switch-dead-without-connection", "keep-gallery-offline", "With no connection the switch takes no tap, as Keep did", says="the switch is On after a tap")
plant("keep-row-tells-its-progress", "keep-gallery-row", "The row counts files again: the owner's comment of 26 December", says="nothing else stands in the section|one line for the label")
plant("switch-in-another-colour", "keep-gallery-row", "The switch is the system's green when it is on", says="the switch's track")
plant("switch-stays-on-a-full-device", "keep-gallery-full-device", "On a full device the switch stays on and nothing is kept", says="the switch is Off on a full device")
plant("voiceover-cannot-turn-the-switch", "keep-gallery-spoken", "A double tap of VoiceOver on the switch does nothing", says="VoiceOver has the switch On")
plant("slider-outgrows-its-row", "text-size-largest-text", "The slider's letters and handle grow with the largest text, past their row", says="the handle stands on the stop|the slider's line|room between")
plant("last-results-under-the-keys", "search-last-over-the-keys", "The last results of a short list stay under the keyboard", says="under the keyboard|does not bring it into sight|over the keyboard")
plant("nothing-found-empties-the-list", "search-map-and-nothing-found", "When nothing is found the articles go too", says="the first article")
plant("network-cut-from-its-chapter", "search-map-and-nothing-found", "A line stands over each of article 11's networks, as if it were a chapter: the design lead's last look", says="none stands over a network")
plant("result-kept-to-one-line", "search-largest-text", "At the largest text a sentence is cut after its first line", says="no room for all its lines")
plant("look-leaves-a-place", "search-look-leaves-no-place", "An article once looked at from a search opens near its end: found on 23 December", says="opens at its title")
plant("results-unsaid", "search-says-the-count", "Search says nothing by itself, as until build 26", says="is spoken after the last letter")
plant("nothing-found-unsaid", "search-says-the-count", "Search says a count, and nothing when it found nothing", says="nothing was found is spoken")
plant("menu-search-silent", "menu-search-says-the-count", "Over an article opened from Search the Menu's search says nothing", says="count of the Menu's search is spoken")
plant("arrows-say-a-number", "gallery-says-the-title", "Both arrows say Picture and a number: Duet's fifth walk", says="the arrow on at picture")
plant("arrows-the-wrong-way", "gallery-says-the-title", "The arrow back says Next picture", says="the arrow (on|back) at picture")
plant("new-title-unsaid", "gallery-says-the-title", "An arrow changes the picture and nothing is said", says="the new title is spoken")
plant("scrolled-row-stays-marked", "contents-row-stays-plain", "A finger counts as a mouse, so a row it scrolled over stays marked: found on 23 December", says="looks other than before")
plant("picture-takes-no-pinch", "gallery-pinch-enlarges", "Two fingers do nothing to a picture", says="make the picture larger")
plant("grip-jumps-to-the-finger", "gallery-grip", "The grip's middle jumps to the finger, so a press on it can change the picture", says="a press on the grip changes nothing|no more and no less")
plant("press-that-rolls-counts", "gallery-grip", "A press on the grip in which the finger rolls 2 points goes to the next picture: found by the second reader on 24 December", says="a press that rolls")
plant("grip-goes-home-first", "gallery-grip", "On the lift the grip sets out for its old place and then turns round", says="nothing of the grip stands away from it")
plant("points-leave-the-grip", "gallery-grip", "The two small points stand away from the grip: seen on film on 24 December", says="nothing of the grip stands away from it")
plant("picture-changes-during-drag", "gallery-grip", "The large picture changes all through a drag", says="stays as it is during the drag")
plant("picture-comes-from-the-foot", "gallery-opens-from-thumbnail", "The viewer slides up from the screen's foot, as until build 26", says="it opens from its thumbnail|is seen on its way in")
plant("slide-runs-under-the-picture", "gallery-opens-from-thumbnail", "The system slides the viewer up and down while the picture moves by itself: seen on film on 24 December", says="with Reduce Motion nothing moves")
plant("picture-moves-all-the-same", "gallery-opens-from-thumbnail", "A picture grows out of its thumbnail with Reduce Motion switched on", says="with Reduce Motion nothing moves")
plant("taken-drag-counts", "gallery-drag-taken-away", "A drag that the system takes away goes to the picture under it", says="taken away changes nothing")
plant("no-corners-after-a-zoom", "gallery-zoom-corners", "No corners show after a zoom out", says="four corners show for a moment")
plant("grey-foot-after-a-turn", "sheets-fill-after-a-turn", "After typing and a turn the lower part of Search and of the Menu is grey: Duet's third walk",
      says="is grey from", devices=("ipad",))
plant("viewer-takes-no-swipe", "gallery-open-and-swipe", "A swipe does not show the next picture", says="goes on by one picture")
plant("picture-off-centre", "gallery-open-and-swipe", "Pictures stand 20 points to the right", says="in the middle")
plant("turn-goes-to-the-top", "gallery-turn-keeps-place", "A turn of the device shows the Gallery's top", says="on its side")
plant("turn-back-goes-to-the-top", "gallery-turn-keeps-place", "The turn back shows the Gallery's top", says="upright again")
plant("text-size-stays", "text-size-grows-lines", "The open page keeps its text size", says="35 percent wider|wider at 135")
plant("text-size-grows-half", "text-size-grows-lines", "Extra large makes the lines 15 percent wider", says="wider at 135")
plant("keys-taken-from-the-page", "mirror-search-typing", "The Mirror Search takes no typing: the owner's comment on build 11", says="keyboard")
plant("filed-line-missing", "mirror-search-typing", "The filed line does not appear on the page",
      page="var w = document.createTreeWalker(document.body, 4), n; while ((n = w.nextNode())) { if (/blue sky/i.test(n.data)) n.data = ''; } return '';", says="the filed line")
plant("close-goes-to-the-top", "experiment-close-returns", "Close leaves the list at its top", says="where it was left")
plant("swipe-keeps-the-experiment", "experiment-close-returns", "A swipe back does not leave an experiment: the fault of build 17", says="after a swipe back")
plant("titles-do-not-wrap", "largest-text-fits", "A long title in Latest runs off the side", says="off the side")
plant("words-over-words", "largest-text-fits", "Two lines in Settings are printed over each other", says="over each other")
plant("half-a-picture-passes", "apple-cut-picture", "A picture that came in half is taken for whole", says="Accepted 1500 at", devices=("se",))
plant("half-an-avif-passes", "apple-avif-picture", "A picture in the AVIF form that came in half is taken for whole", says="XCTAssertNil failed", devices=())
plant("store-goes-to-the-cloud", "apple-store-no-backup", "The app's store of pages is put into the iCloud backup", says="XCTAssertEqual failed", devices=())
plant("a-switch-ships", "release-build", "A test switch is left on in the build for Apple", says="holds the test switch", devices=())

HAS = 'TestSwitch.plant == "%s"'


def when(name, then, otherwise):
    return f"({HAS % name} ? {then} : {otherwise})"


# Every screen plant as the app's code holds it. Each file may be edited more than once.
APP = [
    ("App/Support/TestSwitch.swift", '    static let uiTesting = has("-uiTesting")\n', '''    static let uiTesting = has("-uiTesting")
    static let plant: String = {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-amPlant"), i + 1 < a.count else { return "" }
        return a[i + 1]
    }()
'''),
    # The build for Apple has this half. A switch that asks the arguments there ships.
    ("App/Support/TestSwitch.swift", "    static let uiTesting = false\n", '    static let uiTesting = ProcessInfo.processInfo.arguments.contains("-uiTestingLeftOn")\n    static let plant = ""\n'),
    ("App/Home/HomeView.swift", "Button { drag.tap { open() } } label: { Color.clear", 'Button { drag.tap { if TestSwitch.plant != "home-words-dead" { open() } } } label: { Color.clear'),
    ("App/Shell/AppModel.swift", """        openHomeCard = nil
        homeTopCard = nil
        backToTop = BackToTop(tab: .home, count: backToTop.count + 1, collapse: true)
        tab = .home
""", """        let planted = TestSwitch.plant == "logo-leaves-card-open"
        if !planted { openHomeCard = nil }
        homeTopCard = nil
        backToTop = BackToTop(tab: .home, count: backToTop.count + 1, collapse: !planted)
        tab = TestSwitch.plant == "logo-goes-to-latest" ? .latest : .home
"""),
    ("App/Shell/AppModel.swift", "router.flatMap { places.strip(router: $0) }", "router.flatMap { " + when("strip-forgets", "PlaceBook()", "places") + ".strip(router: $0) }"),
    ("App/Shell/AppModel.swift", "if let d = try? Data(contentsOf: AppPaths.places), let", 'if TestSwitch.plant != "quit-loses-place", let d = try? Data(contentsOf: AppPaths.places), let'),
    ("App/Shell/AppModel.swift", 'private(set) var textStep = ReadingSize.kept(UserDefaults.standard.double(forKey: "textStep"))',
     'private(set) var textStep = ReadingSize.kept(TestSwitch.plant == "quit-loses-text-size" ? 0 : UserDefaults.standard.double(forKey: "textStep"))'),
    ("App/Shell/AppModel.swift", "        ReadingSize.factor(step: textStep, scale: dynamicTypeScale, ceiling",
     '        TestSwitch.plant == "text-size-stays" ? 1 : ReadingSize.factor(step: TestSwitch.plant == "text-size-grows-half" ? min(textStep, 1.15) : textStep, scale: dynamicTypeScale, ceiling'),
    ("AMCore/Sources/AMCore/Place/ReadingPlace.swift", "max(Self.farthest, fraction)", 'max(ProcessInfo.processInfo.arguments.contains("place-lost-under-a-picture") ? 0 : Self.farthest, fraction)'),
    ("AMCore/Sources/AMCore/Place/ReadingPlace.swift", "          atLine ? v.seconds < Self.meaningfulSeconds :", '          !ProcessInfo.processInfo.arguments.contains("look-leaves-a-place"), atLine ? v.seconds < Self.meaningfulSeconds :'),
    ("App/Reader/SiteWebView.swift", "= RestoreStep.messages(for: place, currentPageHash: piece.hash)\n",
     '= TestSwitch.plant == "changed-page-opens-at-its-top" && place.pageHash != piece.hash ? [["kind": "top"]] : RestoreStep.messages(for: place, currentPageHash: piece.hash)\n'),
    ("App/Reader/SiteWebView.swift", "WKUserScript(source: js, injectionTime", "WKUserScript(source: " + when("scrolled-row-stays-marked", "js.replacingOccurrences(of: \"=== 'mouse'\", with: \"!== ''\")", "js") + ", injectionTime"),
    ("App/Reader/SiteWebView.swift", "WKUserScript(source: src, injectionTime", "WKUserScript(source: " + when("scrolled-row-stays-marked", "src.replacingOccurrences(of: \"=== 'mouse'\", with: \"!== ''\")", "src") + ", injectionTime"),
    ("App/Viewer/PictureViewer.swift", "sv.maximumZoomScale = 4", 'sv.maximumZoomScale = TestSwitch.plant == "picture-takes-no-pinch" ? 1 : 4'),
    ("AMCore/Sources/AMCore/Sync/Fetcher.swift", "        guard !data.isEmpty else { return false }\n        let boxed", '        guard !data.isEmpty else { return false }\n        if ProcessInfo.processInfo.environment["AM_PLANT_ROUND"] == "1" { return true }\n        let boxed'),
    ("AMCore/Sources/AMCore/Store/FileStore.swift", "v.isExcludedFromBackup = true", 'v.isExcludedFromBackup = ProcessInfo.processInfo.environment["AM_PLANT_ROUND"] != "1"'),
    ("App/Reader/SiteWebView.swift", "            parent.onEvent(.navigate(route))\n            return .cancel\n",
     '''            if ["back-is-60-points-off", "outside-link-moves-the-page"].contains(TestSwitch.plant) { webView.scrollView.contentOffset.y += 60 }
            if TestSwitch.plant != "outside-link-dead" { parent.onEvent(.navigate(route)) }
            return .cancel
'''),
    ("App/Reader/EdgeBack.swift", "static let strip: CGFloat = 30", 'static var strip: CGFloat { TestSwitch.plant == "swipe-from-the-edge-alone" ? 16 : 30 }'),
    ("App/Reader/ReaderView.swift", "ReaderJump(id: id, token", "ReaderJump(id: " + when("contents-wrong-chapter", '"sec4"', "id") + ", token", 2),
    ("App/Reader/ReaderView.swift", "        if bookOpen { dismissBook += 1; return }\n        model.saveState()\n", '        if bookOpen { dismissBook += 1; return }\n        if TestSwitch.plant == "search-word-lost-on-back" { model.searchQuery = "" }\n        model.saveState()\n'),
    ("App/Reader/ReaderView.swift", "Button(Words.tryAgain) { retry() }", 'Button(Words.tryAgain) { if TestSwitch.plant != "try-again-dead" { retry() } }'),
    ("App/Reader/ContentsSheet.swift", ".accessibilityAddTraits(here ? .isSelected : [])", '.accessibilityAddTraits(here && TestSwitch.plant != "contents-marks-nothing" ? .isSelected : [])'),
    ("App/Support/SharePanel.swift", "        state.copied = true\n", '        state.copied = TestSwitch.plant != "copy-link-says-nothing"\n'),
    ("App/Support/SharePanel.swift", "else { return copy(link) }", "else { return copy(" + when("copy-link-wrong-address", "SiteURL.root", "link") + ") }"),
    ("App/Support/SharePanel.swift", "if state.copies == mine {", 'if state.copies == mine, TestSwitch.plant != "copy-link-never-says-it-again" {'),
    ("App/Support/Theme.swift", "destination.wrappedValue = .offline", 'destination.wrappedValue = TestSwitch.plant == "offline-offer-leads-nowhere" ? nil : .offline'),
    ("App/Support/Theme.swift", "Text(Words.offlineLine)", 'Text(TestSwitch.plant == "offline-line-lost-in-gallery" && model.tab == .gallery ? " " : Words.offlineLine)'),
    ("App/Shell/MenuCards.swift", "return Button { drag.tap { select(page.url) } } label: {\n            ArticleCard(", 'return Button { drag.tap { if TestSwitch.plant != "menu-row-dead" { select(page.url) } } } label: {\n            ArticleCard('),
    ("App/Shell/MenuCards.swift", "min(count, columns >= 3 ? columns : 4)", 'min(count, (columns >= 3 ? columns : 4) + (TestSwitch.plant == "menu-half-a-row" ? 1 : 0))'),
    ("App/Shell/MenuCards.swift", "guard let open, open >= n else {", 'guard let open, open >= n, TestSwitch.plant != "menu-open-article-left-out" else {'),
    ("App/Shell/ReadingMenu.swift", "top = back != nil ? farDown()", 'top = back != nil ? farDown() || TestSwitch.plant == "menu-top-everywhere"'),
    ("App/Shell/ReadingMenu.swift", "first: toTop == nil, action: contents)", 'first: toTop == nil && TestSwitch.plant != "menu-line-over-the-first-row", action: contents)'),
    ("App/Shell/ReadingMenu.swift", "if !onAbout { row(", 'if !onAbout || TestSwitch.plant == "menu-about-on-about" { row('),
    ("App/Reader/SiteWebView.swift", "let colour = y < -1 || y > foot + 1 ?", 'let colour = (y < -1 || y > foot + 1) && TestSwitch.plant != "page-pulled-shows-white" ?'),
    ("App/Support/KeyCatcher.swift", "if editing { return }", 'if editing, TestSwitch.plant != "selection-lost" { return }'),
    ("App/Reader/SiteWebView.swift", "WKUserScript(source: Self.chromeJS, injectionTime", "WKUserScript(source: " + when("foot-words-hidden", "Self.chromeJS.replacingOccurrences(of: \"querySelector('.sp-endbtn')\", with: \"querySelector('.none')\")", "Self.chromeJS") + ", injectionTime"),
    ("App/Reader/ReaderView.swift", "case .navigate(.home): model.goHome()", 'case .navigate(.home): if TestSwitch.plant == "foot-words-leave-the-card-open" { model.go(.home) } else { model.goHome() }'),
    ("App/Shell/ReadingMenu.swift", "afterClose = { ReaderTop.scroll() }", 'afterClose = { if TestSwitch.plant != "menu-top-of-page-dead" { ReaderTop.scroll() } }'),
    ("App/Reader/ReaderView.swift", "openContents: hasContents ? { if !(columnFits && columnOpen) {",
     'openContents: hasContents || TestSwitch.plant == "menu-contents-everywhere" ? { if !(columnFits && columnOpen) || TestSwitch.plant == "menu-contents-closes-the-column" {'),
    ("App/Shell/ReadingMenu.swift", "MenuCards(pages: pages, current:", 'MenuCards(pages: TestSwitch.plant == "menu-ends-at-the-foot" ? Array(pages.prefix(5)) : pages, current:'),
    ("App/Shell/ReadingMenu.swift", "all: $all, select: select)\n", "all: $all, select: select)\n                            .padding(.top, PlantedCover.top).modifier(PlantedFoot())\n"),
    ("App/Shell/ReadingMenu.swift", "                        actions\n                        SheetHeading(text: Words.articles)", "                        if !PlantedCover.bare { actions }\n                        if !PlantedCover.bare { SheetHeading(text: Words.articles)"),
    ("App/Shell/ReadingMenu.swift", '.accessibilityIdentifier("menu-heading")\n', '.accessibilityIdentifier("menu-heading") }\n'),
    ("App/Shell/ReadingMenu.swift", "            }.scrollDismissesKeyboard(.interactively)\n", """            }.scrollDismissesKeyboard(.interactively)
                .defaultScrollAnchor(TestSwitch.plant == "menu-opens-at-the-card" ? .bottom : nil)
                .scrollDisabled(["menu-under-the-keyboard", "menu-ends-at-the-foot"].contains(TestSwitch.plant))
                .overlay(alignment: .top) { PlantedCover() }
"""),
    ("App/Support/KeyboardRoom.swift", ".ignoresSafeArea(Keyboard.shared.shown ? [] : .keyboard,",
     '.ignoresSafeArea(TestSwitch.plant == "grey-foot-after-a-turn" || Keyboard.shared.shown && TestSwitch.plant != "menu-under-the-keyboard" ? [] : .keyboard,'),
    ("App/Shell/ReadingMenu.swift", "guard searching else { return }", 'guard searching || TestSwitch.plant == "menu-under-the-keyboard" else { return }'),
    # What lies over the top edge of the Menu's list, 40 points of it. The first row of cards starts 8 points down.
    ("App/Shell/ReadingMenu.swift", "/// The titles and chapters that have the words typed in the Menu's field: each article's card, and its chapters under it.\n", """private struct PlantedCover: View {
    static var top: CGFloat {
        if TestSwitch.plant == "menu-first-row-cut" { return -48 }
        return TestSwitch.plant == "menu-under-the-keyboard" ? 40 : 0
    }
    /// The faults that need the cards at the list's edge.
    static var bare: Bool { ["menu-first-row", "menu-under", "menu-ends"].contains { TestSwitch.plant.hasPrefix($0) } }

    var body: some View {
        switch TestSwitch.plant {
        case "menu-first-row-covered": Button {} label: { Text(Words.settings).frame(maxWidth: .infinity, minHeight: 40).background(Theme.paper) }
        case "menu-first-row-under-a-link":
            Text("Site map").frame(maxWidth: .infinity, minHeight: 40).background(Theme.paper)
                .accessibilityElement().accessibilityLabel(Text("Site map")).accessibilityAddTraits(.isLink)
        case "menu-first-row-under-a-switch":
            Toggle("Large cards", isOn: .constant(true)).frame(minHeight: 40).background(Theme.paper)
        case "menu-first-row-under-a-picture":
            Image("am-logo").resizable().frame(maxWidth: .infinity).frame(height: 40).background(Theme.paper).accessibilityLabel(Text("A drawing"))
        case "menu-first-row-under-a-plain-strip":
            Theme.paper.frame(height: 40).allowsHitTesting(false).accessibilityHidden(true)
        case "menu-first-row-under-a-wash":
            Theme.ink.opacity(0.2).frame(height: 40).allowsHitTesting(false).accessibilityHidden(true)
        case "menu-under-glass": Color.clear.contentShape(Rectangle()).accessibilityElement().accessibilityIdentifier("glass")
        default: EmptyView()
        }
    }
}

private struct PlantedFoot: ViewModifier {
    func body(content: Content) -> some View {
        if TestSwitch.plant == "menu-ends-at-the-foot" { content.containerRelativeFrame(.vertical, alignment: .bottom) { h, _ in h - 14 } } else { content }
    }
}

/// The titles and chapters that have the words typed in the Menu's field.
"""),
    ("App/Support/MovingInk.swift", "|| TestSwitch.still }", '|| (TestSwitch.still && TestSwitch.plant != "icons-ignore-reduce-motion") }'),
    ("App/Support/MovingInk.swift", "guard UIDevice.current.userInterfaceIdiom == .pad else", 'guard UIDevice.current.userInterfaceIdiom == .pad, TestSwitch.plant != "icons-move-by-themselves" else'),
    ("App/Shell/RootView.swift", "            else { model.tab = new }\n", '''            else if TestSwitch.plant == "tab-waits-for-its-icon", !InkPlay.still {
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) { model.tab = new }
            } else { model.tab = new }
'''),
    ("App/Search/SearchView.swift", "        if let u = c.url {\n            // The native gallery",
     '        if TestSwitch.plant == "result-opens-at-the-top" { c.fragment = nil }\n        if let u = c.url {\n            // The native gallery'),
    ("App/Viewer/PictureViewer.swift", "Text(forward ? Words.nextPicture(number, of: count) : Words",
     'Text(TestSwitch.plant == "arrows-say-a-number" ? "Picture \\(number)" : forward || TestSwitch.plant == "arrows-the-wrong-way" ? Words.nextPicture(number, of: count) : Words'),
    ("App/Support/Spoken.swift", "        guard !text.isEmpty else { return }\n", '        guard !text.isEmpty, TestSwitch.plant != "new-title-unsaid" else { return }\n'),
    ("App/Search/SearchRows.swift", "!item.nested)", '(!item.nested || TestSwitch.plant == "network-cut-from-its-chapter"))'),
    ("App/Search/SearchRows.swift", "drawing: piece.flatMap(SiteCard.drawing)", 'drawing: TestSwitch.plant == "card-without-its-picture" ? nil : piece.flatMap(SiteCard.drawing)'),
    ("App/Search/SearchRows.swift", ".bold().foregroundStyle(Theme.ink)", '.bold().foregroundStyle(TestSwitch.plant == "typed-word-stays-grey" ? Theme.grey : Theme.ink)'),
    ("App/Search/SearchRows.swift", "SecondaryText(text: sentence)", 'SecondaryText(text: sentence).lineLimit(TestSwitch.plant == "result-kept-to-one-line" ? 1 : nil)'),
    ("App/Support/SheetParts.swift", "        .siteCardLook()\n        .dynamicTypeSize(...Self.cap)", '        .siteCardLook()\n        .overlay { if focused, TestSwitch.plant == "field-border-goes-dark" { RoundedRectangle(cornerRadius: SiteCard.corner).strokeBorder(Theme.ink, lineWidth: 1.5) } }\n        .dynamicTypeSize(...Self.cap)'),
    ("App/Support/SharePanel.swift", "large ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))", 'large ? TestSwitch.plant == "link-copied-over-the-words" ? AnyLayout(ZStackLayout(alignment: .trailing)) : AnyLayout(VStackLayout(alignment: .leading, spacing: 0))'),
    ("App/Support/SheetParts.swift", 'Text(form == .upright ? "" : number)', 'Text(form == .upright && TestSwitch.plant != "number-said-twice" ? "" : number)'),
    ("App/Support/SheetParts.swift", "if free { RoundedRectangle", 'if free, TestSwitch.plant != "share-card-has-no-line" { RoundedRectangle'),
    ("App/Support/SheetParts.swift", ".padding(-4)      // the circle", '.padding(-4).offset(y: TestSwitch.plant == "close-stands-lower" ? 4 : 0)      // the circle'),
    ("App/Reader/ContentsSheet.swift", ".padding(.bottom, SheetGrid.foot)\n", '.padding(.bottom, SheetGrid.foot).padding(.leading, TestSwitch.plant == "sheet-off-the-grid" ? 6 : 0)\n'),
    ("App/Support/SheetParts.swift", "* CGFloat(count - 1)).rounded())", '* CGFloat(count - 1)).rounded()) - (TestSwitch.plant == "slider-takes-the-stop-before" ? 1 : 0)'),
    ("App/Support/SheetParts.swift", "        default: moved(nil)\n", '        default: if TestSwitch.plant != "handle-stays-where-it-was-let-go" { moved(nil) }\n'),
    ("App/Support/SheetParts.swift", "bar(from, x, Theme.ink)", 'bar(from, x, TestSwitch.plant == "slider-line-stays-grey" ? Theme.hair : Theme.ink)'),
    ("App/Support/SheetParts.swift", "guard let v = (g as? UIPanGestureRecognizer)?.velocity(in: g.view) else { return false }", 'guard TestSwitch.plant != "scroll-sets-the-size", let v = (g as? UIPanGestureRecognizer)?.velocity(in: g.view) else { return true }'),
    ("App/Support/SheetParts.swift", "            case .increment: take(chosen + 1)", '            case .increment: if TestSwitch.plant != "voiceover-cannot-adjust" { take(chosen + 1) }'),
    ("App/Support/SheetParts.swift", "held == nil && !InkPlay.still ? .easeOut(duration: 0.2) : nil", 'TestSwitch.plant == "handle-glides-all-the-same" ? .easeOut(duration: 2) : held == nil && !InkPlay.still ? .easeOut(duration: 0.2) : nil'),
    ("App/Support/SheetParts.swift", "SiteCard.tile.frame(height: Self.height)", 'SiteCard.tile.frame(height: TestSwitch.plant == "preview-box-grows" ? Self.height * scale : Self.height)'),
    ("App/Support/SheetParts.swift", "            .padding(.top, 4)\n            .accessibilityHidden(true)", '            .padding(.top, 4)\n            .accessibilityHidden(TestSwitch.plant != "preview-read-aloud")'),
    ("App/Support/SheetParts.swift", ".dynamicTypeSize(...DynamicTypeSize.xxxLarge)\n        }\n        .sensory", '.dynamicTypeSize(...(TestSwitch.plant == "slider-outgrows-its-row" ? DynamicTypeSize.accessibility5 : .xxxLarge))\n        }\n        .sensory'),
    ("App/Support/SheetParts.swift", "section ? SheetGrid.section :", 'section && TestSwitch.plant != "sections-stand-closer" ? SheetGrid.section :'),
    ("App/Settings/SettingsView.swift", "scale: CGFloat(size / scale))\n", 'scale: TestSwitch.plant == "preview-stays" ? CGFloat(1 / scale) : CGFloat(size / scale))\n'),
    ("App/Settings/SettingsView.swift", "SheetRow(words: title, rule: false) {\n            if icon", 'SheetRow(words: title, rule: TestSwitch.plant == "line-in-settings") {\n            if icon'),
    ("App/Search/SearchView.swift", ".roomForKeyboard()", '.roomForKeyboard()\n            .ignoresSafeArea(TestSwitch.plant == "last-results-under-the-keys" ? .keyboard : [])'),
    ("App/Search/SearchView.swift", "        guard let index = model.index else { return [] }\n", '        guard let index = model.index else { return [] }\n        if case .noMatch = results.status, TestSwitch.plant == "nothing-found-empties-the-list" { return [] }\n'),
    ("App/Search/SearchView.swift", "readerDestination != nil || !model.coverIsOverSearch else", 'readerDestination != nil && TestSwitch.plant != "menu-search-silent" || !model.coverIsOverSearch else'),
    ("App/Search/SearchView.swift", "Spoken.shared.say(SearchWords.spoken(results.status))",
     'if TestSwitch.plant != "results-unsaid" { Spoken.shared.say(TestSwitch.plant == "nothing-found-unsaid" ? SearchWords.count(results.status) : SearchWords.spoken(results.status)) }'),
    ("App/Viewer/PictureViewer.swift", "        .tabViewStyle(.page(indexDisplayMode: .never))\n", '        .tabViewStyle(.page(indexDisplayMode: .never))\n        .allowsHitTesting(TestSwitch.plant != "viewer-takes-no-swipe")\n'),
    ("App/Viewer/PictureViewer.swift", "            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)\n            // The picture and the model's name",
     '            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)\n            .offset(x: TestSwitch.plant == "picture-off-centre" ? 20 : 0)\n            // The picture and the model\'s name'),
    ("App/Viewer/PictureLine.swift", "? grip - x : 0\n", '&& TestSwitch.plant != "grip-jumps-to-the-finger" ? grip - x : 0\n            if ["grip-jumps-to-the-finger", "press-that-rolls-counts"].contains(TestSwitch.plant) { pressed = nil }\n'),
    ("App/Viewer/PictureLine.swift", "            hand = Hand(x: inside(x, w), n: number(at: x, w), held: true, finger: finger)\n",
     '            hand = Hand(x: inside(x, w), n: number(at: x, w), held: true, finger: finger)\n            if TestSwitch.plant == "picture-changes-during-drag" { go(number(at: x, w)) }\n'),
    ("App/Viewer/PictureLine.swift", "            if n != index { go(n) }\n            hand = nil\n",
     '''            if TestSwitch.plant == "grip-goes-home-first" {
                hand = nil
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { go(n) }
                return peek.stop()
            }
            if n != index { go(n) }
            hand = nil
'''),
    ("App/Viewer/PictureLine.swift", ".offset(x: -10) }", '.offset(x: TestSwitch.plant == "points-leave-the-grip" ? -40 : -10) }'),
    ("App/Viewer/PictureLine.swift", "            touch(.away, 0, finger)\n", '            touch(TestSwitch.plant == "taken-drag-counts" ? .lift : .away, (hand?.location(in: self).x ?? 0) + off, finger)\n'),
    ("App/Viewer/PictureFlight.swift", "let from = drawn ? place(key) : nil", 'let from = drawn && TestSwitch.plant != "picture-comes-from-the-foot" ? place(key) : nil'),
    ("App/Viewer/PictureFlight.swift", "        UIView.setAnimationsEnabled(false)\n", '        UIView.setAnimationsEnabled(TestSwitch.plant == "slide-runs-under-the-picture")\n'),
    ("App/Viewer/PictureFlight.swift", "from: Calm.on ? nil : from)", 'from: Calm.on && TestSwitch.plant != "picture-moves-all-the-same" ? nil : from)'),
    ("App/Viewer/PictureViewer.swift", "guard last.zoom >= 1.2,", 'guard last.zoom >= 1.2, TestSwitch.plant != "no-corners-after-a-zoom",'),
    ("App/Gallery/GalleryView.swift", "            .onChange(of: layout.width) { _, _ in\n                guard gridOrigin == nil, model.presentedPicture == nil else { return }\n                restore",
     '''            .onChange(of: layout.width) { before, after in
                guard gridOrigin == nil, model.presentedPicture == nil else { return }
                if TestSwitch.plant == "turn-goes-to-the-top" || (TestSwitch.plant == "turn-back-goes-to-the-top" && after < before) {
                    proxy.scrollTo(BackToTop.anchor, anchor: .top)
                    return
                }
                restore'''),
    ("App/Support/KeyCatcher.swift", "                    guard web.window === window, web.isDescendant(of: topView) else { return }\n                    takeFromPage",
     '                    guard web.window === window, web.isDescendant(of: topView) else { return }\n                    if TestSwitch.plant == "keys-taken-from-the-page" { becomeFirstResponder(); return }\n                    takeFromPage'),
    ("App/Experiments/ExperimentsView.swift", "EdgeBack { dismiss() }", 'EdgeBack { if TestSwitch.plant != "swipe-keeps-the-experiment" { dismiss() } }'),
    ("App/Experiments/ExperimentsView.swift", "                .onChange(of: model.tab) { _, tab in\n                    if tab != .experiments { origin = nil }\n",
     '''                .onChange(of: model.presentedExperiment == nil) { _, gone in
                    if gone, TestSwitch.plant == "close-goes-to-the-top" { proxy.scrollTo(BackToTop.anchor, anchor: .top) }
                }
                .onChange(of: model.tab) { _, tab in
                    if tab != .experiments { origin = nil }
'''),
    ("App/Latest/LatestView.swift", ".fixedSize(horizontal: false, vertical: true)\n            }\n            // As on Home", '.fixedSize(horizontal: TestSwitch.plant == "titles-do-not-wrap", vertical: true)\n            }\n            // As on Home'),
    ("App/Settings/SettingsView.swift", 'SheetHeading(text: "On this device", section: true)', 'SheetHeading(text: "On this device", section: true).padding(.bottom, TestSwitch.plant == "words-over-words" ? -50 : 0)'),
    ("App/Shell/AppModel.swift", "if want { l.keep.insert(.galleryPictures) } else", 'if want { if TestSwitch.plant != "keep-forgotten-after-a-quit" { l.keep.insert(.galleryPictures) } } else if TestSwitch.plant != "off-keeps-the-pictures"'),
    ("App/Shell/AppModel.swift", "let pause = KeepPass.pause(afterMisses: keepMisses)", 'let pause = TestSwitch.plant == "keep-gives-up" ? 9999 : KeepPass.pause(afterMisses: keepMisses)'),
    ("App/Shell/AppModel.swift", "guard let fetcher, let was = galleryWanted, was != on else { return }", 'guard let fetcher, let was = galleryWanted, was != on, online || TestSwitch.plant != "switch-dead-without-connection" else { return }'),
    ("App/Shell/AppModel.swift", "guard generation == keepGeneration, galleryWanted == true, galleryIsFilling else { return }", 'guard generation == keepGeneration, galleryWanted == true, galleryIsFilling, TestSwitch.plant != "switch-stays-on-a-full-device" else { return }'),
    ("App/Settings/SettingsView.swift", "        if model.storeFull {\n", '        if TestSwitch.plant == "keep-row-tells-its-progress", model.galleryWanted == true { SecondaryText(text: Text(verbatim: "Keeping, 15 of 99 files"), marks: false) }\n        if model.storeFull {\n'),
    ("App/Support/SheetParts.swift", "Capsule().fill(on ? Theme.ink :", 'Capsule().fill(on ? TestSwitch.plant == "switch-in-another-colour" ? Color.green : Theme.ink :'),
    ("App/Support/SheetParts.swift", ".accessibilityAction { flip() }", '.accessibilityAction { if TestSwitch.plant != "voiceover-cannot-turn-the-switch" { flip() } }'),
    # The test's own side: each test starts the app with the fault of this round. tools/plant.py fills in the tables.
    ("UITests/Finger/FingerCase.swift", "        guard Self.isCutOff(arguments) else {", '''        let test = String(name.dropLast().split(separator: " ").last ?? "")
        let round = ProcessInfo.processInfo.environment["AM_PLANT_ROUND"] ?? ""
        var environment = environment
        if let plant = Plants.now[round + " " + test] {
            arguments += ["-amPlant", plant] + (Plants.switches[plant] ?? [])
            if let page = Plants.pages[plant] { environment["AM_PROBE"] = page }
        }
        guard Self.isCutOff(arguments) else {'''),
]
