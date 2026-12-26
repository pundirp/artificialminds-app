"""The planted faults: for each test of the gate and each check of the quick level, a bug that it must catch.

  python3 tools/test.py plant --list
  python3 tools/test.py plant NAME         on Linux for the checks; for a screen test it says how to run it on the Mac
  python3 tools/test.py plant checks       every fault that Linux can show, one after the other

plant(name, of, what a reader or the owner would meet, edits..., says=...) plants one fault. `of` is the id of a check in
checks.json, or a screen test as Class/testName. An edit is (file, old text, new text): the old text stands in the file
once, or the fault no longer fits and has to move with the code. "page:<address>" is a bundled page by its address. `says`
is what the failed test must say, so that a test that fails for another reason does not count.

One fault for each test is enough: the bug that somebody really made, or the likeliest one. The faults of all screen tests
are built into one app, and each wakes for its own test alone (TestSwitch.plant), so one build on the Mac proves them all.
`on` names the simulators when the fault shows on one alone (se, ipad). `switches` are launch switches the app already has for an
old fault; `page` is a script the app runs in its page twice a second.
"""
PLANTS = {}


def plant(name, of, what, *edits, says, switches=(), page="", on=(), needs=""):
    assert name not in PLANTS, name
    PLANTS[name] = {"name": name, "of": of, "what": what, "edits": edits, "says": says, "switches": list(switches), "page": page, "on": on, "needs": needs}


# ---------------------------------------------------------------- the quick check, on Linux

plant('place-lost-under-picture-script', 'reader-place', 'The place is lost where a picture stands at the top: the fault of build 17',
      ('Contract/reader.js', 'Math.min(1, (readingLine - r.top) / r.height)', 'Math.min(1, Math.max(0, (readingLine - r.top) / r.height))'),
      says='FAIL')
plant('path-is-second-guessed', 'kept-places', 'On a page that did not change the kept path is not followed where a picture without words stands: the first cure of 24 December',
      ('Contract/reader.js', 'el = byPath(s.path); }', 'el = byPath(s.path); if (el && !quote(el.textContent)) el = null; }'),
      says='kept-places .* left at')
plant('newspaper-keeps-its-step', 'reader-clipping', 'After the full-size newspaper Back must be pressed twice',
      ('Contract/reader.js', 'if (!wasOpen && !(history.state && history.state.clipOverlay)) return false;', 'return false;'),
      says='FAIL')
plant('canon-loses-its-place', 'canon-detail', 'A Canon book closes and the list stands elsewhere',
      ('Contract/reader.js', '      var target = y;\n      if (before && title.isConnected', '      var target = 0;\n      if (before && title.isConnected'),
      says='Error')
plant('experiment-lands-high', 'experiment-landing', 'A search result opens an experiment far from its line',
      ('App/Reader/SiteWebView.swift', 'window.scrollBy({', 'window.scrollBy({}, {'),
      says='Error')
plant('experiment-size-twice', 'experiment-type', 'Each new text size in an experiment is multiplied with the last',
      ('App/Reader/SiteWebView.swift', "        if (first || width !== window.innerWidth) {\n          root.style.removeProperty('font-size');\n", '        if (true) {\n'),
      says='compounded size')
plant('privacy-category-gone', 'privacy-manifests', 'The manifest no longer names an interface that the code uses: Apple refuses the build',
      ('App/Resources/PrivacyInfo.xcprivacy', '<string>NSPrivacyAccessedAPICategoryUserDefaults</string>', '<string>NSPrivacyAccessedAPICategorySystemBootTime</string>'),
      says='UserDefaults')
plant('isolated-build-calls-out', 'isolated-build', 'New code asks the network by itself in the build that must be cut off',
      ('App/Shell/ReadingMenu.swift', 'import SwiftUI\n', 'import SwiftUI\nprivate let ping = URL' + 'Session.shared.dataTask(with: URL(string: "https://example.org")!)\n'),
      says='URL' + 'Session')
plant('title-older-than-the-page', 'bundle-words', "The menu shows an essay's title in older words than its page",
      ('Starter/app.json', '"title": "A Talking Machine of Your Own"', '"title": "An Artificial Mind of Your Own"'),
      says='differ')
plant('link-to-a-missing-page', 'bundle-complete', 'The site links to a new essay that did not come into the bundle',
      ('page:about/about.html', '</main>', '<p><a href="../a-new-essay/a-new-essay.html">A New Essay</a></p></main>'),
      says='a-new-essay.html')
plant('site-renames-its-bar', 'bundle-hooks', "The site renames its bar, so the app shows the site's bar under its own",
      ('page:about/about.html', '<header class="am-band">', '<header class="site-band">'),
      says='runhead')
plant('browser-words', 'visible-words', 'A new sentence speaks of a browser tab',
      ('AMCore/Sources/AMCore/Util/Words.swift', '"No connection. What is kept still opens."', '"No connection. What is kept still opens in this browser tab."'),
      says='browser')
plant('a-step-may-fail', 'pipeline-rules', 'A failing step of a workflow leaves its run green',
      ('.github/workflows/quick.yml', '      - name: Run the checks\n', '      - name: Run the checks\n        continue-on-error: true\n'),
      says='continue-on-error')
plant('a-tap-by-position', 'pipeline-rules', 'A new screen test taps a place on the screen',
      ('UITests/Behaviours/MenuTests.swift', '        tap(tile, what)\n', '        tap(at: CGPoint(x: 100, y: 300))\n'),
      says='finger-library')
plant('the-runner-forgets-failures', 'pipeline-self-tests', 'The runner calls a level with a failed check a pass',
      ('tools/test.py', '        s["problems"].append(f"{r[\'id\']}: {r[\'status\']}")\n', '        pass\n'),
      says='FAIL')
plant('a-wide-table', 'layout-widths', 'A table on About is wider than a phone, so the page slides sideways',
      ('page:about/about.html', '</main>', '<table style="width:520px"><tr><td>a</td><td>b</td></tr></table></main>'),
      says='about')
plant('page-takes-the-room-under-the-bar', 'layout-widths', "The site's white paper takes the room under the bar, so every essay begins behind it: found on 23 December",
      ('Contract/reader.css', 'html { padding-top: var(--am-top, 0px) !important; padding-bottom: var(--am-bottom, 0px) !important; }', 'body::before { content: ""; display: block; height: var(--am-top, 0px); }'),
      says="behind the app's bar")
plant('drawing-fills-the-ipad', 'layout-widths', 'At Extra large on an iPad a drawing takes the whole width, its letters twice as large as the caption',
      ('Contract/reader.css', 'html[data-am-large] figure svg.ff { max-inline-size: min(100%, calc(var(--ff-w) * 1rem)); }', ''),
      says='larger than its caption')
plant('progress-runs-backwards', 'unit-logic', 'Continue reading counts what is left as what is read',
      ('AMCore/Sources/AMCore/Place/ReadingPlace.swift', 'min(1, max(0, progress))', 'min(1, max(0, 1 - progress))'),
      says='failed', needs='swift')
plant('search-forgets-stems', 'unit-search', 'Search finds only the exact word',
      ('AMCore/Sources/AMCore/Search/SearchEngine.swift', 'for y in stemOf[x].flatMap({ group[$0] }) ?? [] { add(y, wt) }', 'for y in [x] { add(y, wt) }'),
      says='failed', needs='swift')

plant('sheet-with-a-title-of-its-own', 'sheets-shared-parts', 'Contents draws its title in a size of its own again',
      ('App/Reader/ContentsSheet.swift', 'SheetTitle(text: Words.contents, id: "contents-heading")', 'Text(Words.contents).font(Theme.serif(17)).accessibilityIdentifier("contents-heading")'),
      says='sets a font by itself|no SheetTitle')

# ---------------------------------------------------------------- the gate, on the Mac

plant('home-words-dead', 'HomeTests/testACardOpensAndItsWordsOpenTheEssay', "A tap on the open card's words does nothing",
      ('App/Home/HomeView.swift', 'Button { drag.tap { open() } } label: { Color.clear', 'Button { drag.tap { if TestSwitch.plant != "home-words-dead" { open() } } } label: { Color.clear'),
      says='it did not come')
plant('logo-leaves-card-open', 'HomeTests/testTheLogoGoesHomeFromTheSecondArticleWithEveryCardClosed', 'The logo goes Home and the card stays open',
      ('App/Shell/AppModel.swift', '        openHomeCard = nil\n        homeTopCard = nil\n        backToTop = BackToTop(tab: .home, count: backToTop.count + 1, collapse: true)\n        tab = .home\n', '        let planted = TestSwitch.plant == "logo-leaves-card-open"\n        if !planted { openHomeCard = nil }\n        homeTopCard = nil\n        backToTop = BackToTop(tab: .home, count: backToTop.count + 1, collapse: !planted)\n        tab = .home\n'),
      says='as before|first card|no card stands open')
plant('place-lost-under-a-picture', 'ContinueReadingTests/testHomeOffersTheEssayLastReadWhereItWasLeft', 'The place is lost where a picture stands at the top: the fault of build 17',
      ('AMCore/Sources/AMCore/Place/ReadingPlace.swift', 'max(Self.farthest, fraction)', 'max(ProcessInfo.processInfo.arguments.contains("place-lost-under-a-picture") ? 0 : Self.farthest, fraction)'),
      says='another height')
plant('a-stretch-is-not-drawn', 'ReadingTests/testAnEssayCanBeReadToItsEnd', 'A stretch of a long essay stays white',
      says='the screen is empty', page="document.querySelectorAll('main *').forEach(function (e) { var y = e.getBoundingClientRect().top + scrollY; if (y > 5000 && y < 11000) e.style.setProperty('visibility', 'hidden', 'important'); }); return '';")
plant('quit-loses-place', 'ReadingTests/testAQuitKeepsThePlaceAndTheTextSize', "The reader's place is gone after a quit",
      ('App/Shell/AppModel.swift', 'if let d = try? Data(contentsOf: AppPaths.places), let', 'if TestSwitch.plant != "quit-loses-place", let d = try? Data(contentsOf: AppPaths.places), let'),
      says='another height|is not on the page')
plant('page-moves-a-point', 'ReadingTests/testAPageHoldsStillAfterItOpens', "The page moves by a point after it has opened: the owner's comment on build 11", says='with no finger on it', switches=('-uiTestingOld', 'NUDGE'))
plant('back-is-60-points-off', 'LinksTests/testALinkToAnotherEssayComesBackToTheSamePoint', 'Coming back from a link, the page stands 60 points off',
      ('App/Reader/SiteWebView.swift', '            parent.onEvent(.navigate(route))\n            return .cancel\n', '            if TestSwitch.plant == "back-is-60-points-off" { webView.scrollView.contentOffset.y += 60 }\n            parent.onEvent(.navigate(route))\n            return .cancel\n'),
      says='same point')
plant('contents-marks-nothing', 'ContentsTests/testAChapterLandsUnderTheBarAndIsMarked', 'Contents marks no chapter',
      ('App/Reader/ContentsSheet.swift', '.accessibilityAddTraits(here ? .isSelected : [])', '.accessibilityAddTraits(here && TestSwitch.plant != "contents-marks-nothing" ? .isSelected : [])'),
      says='Contents marks the chapter')
plant('copy-link-says-nothing', 'ShareTests/testShareAtAnEssaysEndCopiesTheLinkAndSaysSo', 'Copy link gives no sign',
      ('App/Support/SharePanel.swift', '        state.copied = true\n', '        state.copied = TestSwitch.plant != "copy-link-says-nothing"\n'),
      says='Link copied')
plant('try-again-dead', 'ConnectionTests/testAPageThatDoesNotLoadSaysSoAndTriesAgain', 'Try again does nothing',
      ('App/Reader/ReaderView.swift', 'Button(Words.tryAgain) { retry() }', 'Button(Words.tryAgain) { if TestSwitch.plant != "try-again-dead" { retry() } }'),
      says='still there after')
plant('rest-opens-article', 'MenuTests/testAFingerThatRestsAndThenScrollsOpensNothing', 'A finger that rests on a row and then scrolls opens it: found on 22 December', says='opened an article', switches=('-uiTestingOld', 'DRAG'))
plant('result-opens-at-the-top', 'SearchTests/testAResultOpensAtItsLineAndComesBackToTheResults', 'A search result opens its article at the top',
      ('App/Search/SearchView.swift', '        if let u = c.url {\n            // The native gallery', '        if TestSwitch.plant == "result-opens-at-the-top" { c.fragment = nil }\n        if let u = c.url {\n            // The native gallery'),
      says='own line is on the screen')
plant('viewer-takes-no-swipe', 'GalleryTests/testAPictureOpensAndASwipeShowsTheNext', 'A swipe does not show the next picture',
      ('App/Viewer/PictureViewer.swift', '        .tabViewStyle(.page(indexDisplayMode: .never))\n', '        .tabViewStyle(.page(indexDisplayMode: .never))\n        .allowsHitTesting(TestSwitch.plant != "viewer-takes-no-swipe")\n'),
      says='goes on by one picture')
plant('turn-goes-to-the-top', 'GalleryTests/testATurnKeepsThePicturesInSight', "A turn of the device shows the Gallery's top",
      ('App/Gallery/GalleryView.swift', '            .onChange(of: layout.width) { _, _ in\n                guard gridOrigin == nil, model.presentedPicture == nil else { return }\n                restore', '            .onChange(of: layout.width) { _, _ in\n                guard gridOrigin == nil, model.presentedPicture == nil else { return }\n                if TestSwitch.plant == "turn-goes-to-the-top" {\n                    proxy.scrollTo(BackToTop.anchor, anchor: .top)\n                    return\n                }\n                restore'),
      says='on its side')
plant('grey-foot-after-a-turn', 'SearchTests/testSearchAndTheMenuFillTheirSheetsAfterTypingAndATurn', 'After typing and a turn the lower part of Search and of the Menu is grey: found on 23 December',
      ('App/Support/KeyboardRoom.swift', '.ignoresSafeArea(Keyboard.shared.shown ? [] : .keyboard,', '.ignoresSafeArea(TestSwitch.plant == "grey-foot-after-a-turn" || Keyboard.shared.shown ? [] : .keyboard,'),
      says='is grey from')
plant('low-card-stays-low', 'HomeTests/testALowCardOpensWholeAndInSight', 'A card that stands low on Home opens out of sight',
      ('App/Home/HomeView.swift', '                guard open == id, drag.touches == touches else { return }\n                withAnimation(Theme.change(HomeMotion.sliceFade))', '                guard open == id, drag.touches == touches, TestSwitch.plant != "low-card-stays-low" else { return }\n                withAnimation(Theme.change(HomeMotion.sliceFade))'),
      says='the card is in sight|Read stands over the tab bar|the title is in sight')
plant('rest-sets-a-size', 'SettingsTests/testAFingerThatScrollsSettingsSetsNothing', 'A finger that rests on a row of Settings and then scrolls sets or opens it', says='opened a page|chose none', switches=('-uiTestingOld', 'DRAG'))
plant('text-size-stays', 'SettingsTests/testALargerTextSizeMakesTheLinesOfTheOpenArticleGrow', 'The open page keeps its text size',
      ('App/Shell/AppModel.swift', '        ReadingSize.factor(step: textStep, scale: dynamicTypeScale, ceiling', '        TestSwitch.plant == "text-size-stays" ? 1 : ReadingSize.factor(step: textStep, scale: dynamicTypeScale, ceiling'),
      says='35 percent wider|wider at 135')
plant('keys-taken-from-the-page', 'ExperimentsTests/testTheMirrorSearchTakesATypedLineAndFilesIt', "The Mirror Search takes no typing: the owner's comment on build 11",
      ('App/Support/KeyCatcher.swift', '                    guard web.window === window, web.isDescendant(of: topView) else { return }\n                    takeFromPage', '                    guard web.window === window, web.isDescendant(of: topView) else { return }\n                    if TestSwitch.plant == "keys-taken-from-the-page" { becomeFirstResponder(); return }\n                    takeFromPage'),
      says='keyboard')
plant('titles-do-not-wrap', 'LargestTextTests/testNothingIsWiderThanTheScreen', 'A long title in Latest runs off the side',
      ('App/Latest/LatestView.swift', '.fixedSize(horizontal: false, vertical: true)\n            }\n            // As on Home', '.fixedSize(horizontal: TestSwitch.plant == "titles-do-not-wrap", vertical: true)\n            }\n            // As on Home'),
      says='off the side')
# The finger library's own proof: `bring` sees a bar's plain ground, which has no name, over a thing it is about to tap.
plant('menu-first-row-under-a-plain-strip', 'HomeTests/testTheLogoGoesHomeFromTheSecondArticleWithEveryCardClosed', "A bar's plain ground, without a word, lies over the edge of the Menu's first row",
      ('App/Shell/ReadingMenu.swift', '                        actions\n                        SheetHeading(text: Words.articles)', '                        if TestSwitch.plant != "menu-first-row-under-a-plain-strip" { actions }\n                        if TestSwitch.plant != "menu-first-row-under-a-plain-strip" { SheetHeading(text: Words.articles)'),
      ('App/Shell/ReadingMenu.swift', '.accessibilityIdentifier("menu-heading")\n', '.accessibilityIdentifier("menu-heading") }\n'),
      ('App/Shell/ReadingMenu.swift', '            }.scrollDismissesKeyboard(.interactively)\n', '            }.scrollDismissesKeyboard(.interactively)\n                .overlay(alignment: .top) { if TestSwitch.plant == "menu-first-row-under-a-plain-strip" { Theme.paper.frame(height: 40).allowsHitTesting(false).accessibilityHidden(true) } }\n'),
      says='something without a name: .* stand still', on=('ipad',))
plant('half-an-avif-passes', 'apple-pictures', 'A picture that came in half is taken for whole',
      ('AMCore/Sources/AMCore/Sync/Fetcher.swift', '        guard !data.isEmpty else { return false }\n        let boxed', '        guard !data.isEmpty else { return false }\n        if ProcessInfo.processInfo.environment["AM_PLANT_ROUND"] == "1" { return true }\n        let boxed'),
      says='XCTAssertNil failed|Accepted 1500 at')
plant('store-goes-to-the-cloud', 'apple-store-no-backup', "The app's store of pages is put into the iCloud backup",
      ('AMCore/Sources/AMCore/Store/FileStore.swift', 'v.isExcludedFromBackup = true', 'v.isExcludedFromBackup = ProcessInfo.processInfo.environment["AM_PLANT_ROUND"] != "1"'),
      says='XCTAssertEqual failed')
plant('a-switch-ships', 'release-build', 'A test switch is left on in the build for Apple',
      ('App/Support/TestSwitch.swift', '    static let uiTesting = false\n', '    static let uiTesting = ProcessInfo.processInfo.arguments.contains("-uiTestingLeftOn")\n'),
      says='holds the test switch')

# The faults of the claims that came back, never to be merged: each test shows its fault once, on this scratch branch.
def mine(name, of, what, *edits, says, **more):
    plant(name, of, what, *edits, says=says, **{'on': ('se', 'ipad'), **more})


mine('card-date-wrong', 'HomeTests/testAnyPartOfTheOpenCardOpensTheEssay', 'The open card shows the date of another essay',
     ('App/Home/HomeView.swift', '[art?.when ?? monthLine(card.piece.date), ', '[TestSwitch.plant == "card-date-wrong" ? "May 2026" : (art?.when ?? monthLine(card.piece.date)), '),
     says="the essay's own date")
mine('card-has-no-drawing', 'HomeTests/testALowCardOpensWholeAndInSight', 'The open card has an empty place where its drawing belongs',
     ('App/Home/HomeView.swift', '                .frame(maxWidth: drawingHeight * CGFloat(art.far > 0 ? art.far : 1.5))\n', '                .frame(maxWidth: drawingHeight * CGFloat(art.far > 0 ? art.far : 1.5)).opacity(TestSwitch.plant == "card-has-no-drawing" ? 0 : 1)\n'),
     says='its drawing stands over the title', on=('se',))
mine('logo-from-latest-leaves-the-card', 'HomeTests/testTheLogoGoesHomeFromEverywhereElse', 'The logo over an essay from Latest goes Home and a card stands open',
     ('App/Shell/AppModel.swift', '        openHomeCard = nil\n        homeTopCard = nil\n        backToTop = BackToTop(tab: .home, count: backToTop.count + 1, collapse: true)\n', '        let planted = TestSwitch.plant == "logo-from-latest-leaves-the-card" && tab == .latest\n        if !planted { openHomeCard = nil }\n        homeTopCard = nil\n        backToTop = BackToTop(tab: .home, count: backToTop.count + 1, collapse: !planted)\n'),
     says='from an essay in Latest')
mine('note-stays-for-the-next', 'ViewerTests/testTheNoteOpensWholeOverTheArrows', 'The arrow with the note open leaves the note open over the next picture',
     ('App/Viewer/PictureViewer.swift', '            showNote = false\n            place.zoomed = false\n', '            if TestSwitch.plant != "note-stays-for-the-next" { showNote = false }\n            place.zoomed = false\n'),
     says='the note of the picture before')
mine('note-of-another-picture', 'ViewerTests/testTheNoteOpensWholeOverTheArrows', 'The note under a picture speaks of another picture',
     ('App/Viewer/PictureViewer.swift', 'if showNote, let note = Self.noteText(p) {', 'if showNote, let note = TestSwitch.plant == "note-of-another-picture" ? Optional("Light catches the curved waist of a violin.") : Self.noteText(p) {'),
     says='is its own')
mine('todays-picture-is-empty', 'ViewerTests/testTodaysPictureAndTheIntroduction', "Today's picture is an empty place",
     ('App/Gallery/GalleryView.swift', '                    .opacity(PictureFlight.shared.away == PictureFlight.today ? 0 : 1)\n', '                    .opacity(PictureFlight.shared.away == PictureFlight.today || TestSwitch.plant == "todays-picture-is-empty" ? 0 : 1)\n'),
     says="today's picture is drawn")
mine('epigraph-gone', 'ViewerTests/testTodaysPictureAndTheIntroduction', 'The introduction has lost its epigraph',
     ('App/Gallery/GalleryView.swift', 'Text(intro.epigraph).italic()', 'Text(TestSwitch.plant == "epigraph-gone" ? " " : intro.epigraph).italic()'),
     says='the introduction has')
mine('large-picture-stands-fast', 'GalleryTests/testAPinchMakesThePictureLarger', 'An enlarged picture cannot be moved about',
     ('App/Viewer/PictureViewer.swift', '        sv.bouncesZoom = true\n', '        sv.bouncesZoom = true\n        if TestSwitch.plant == "large-picture-stands-fast" { sv.isScrollEnabled = false }\n'),
     says='moves the large picture about')
mine('experiment-shares-the-front-page', 'ShareTests/testShareInTheBarOpensTheSamePanelEverywhere', 'Share over an experiment shares the front page',
     ('App/Experiments/ExperimentsView.swift', 'ShareIcon(piece: piece, url: piece.url)', 'ShareIcon(piece: piece, url: TestSwitch.plant == "experiment-shares-the-front-page" ? SiteURL.root : piece.url)'),
     says='LinkedIn over an experiment leads to')
mine('picture-is-shared-once', 'ShareTests/testAPictureIsSharedFromItsViewer', 'Share in the picture viewer works once and then no more',
     ('App/Viewer/PictureViewer.swift', '                        shareTarget = t\n', '                        if TestSwitch.plant != "picture-is-shared-once" || !model.trace(has: "share asked again") { shareTarget = t }\n                        model.trace("share asked again")\n'),
     ('App/Shell/AppModel.swift', '    func trace(_ line: String) {', '    static var planted: [String] = []\n    func trace(has line: String) -> Bool { defer { Self.planted.append(line) }; return Self.planted.contains(line) }\n    func trace(_ line: String) {'),
     says='a second time')
mine('end-shares-another-name', 'ShareTests/testShareAtAnEssaysEndCopiesTheLinkAndSaysSo', "The share card at an essay's end names another page",
     ('App/Support/SharePanel.swift', '        title = Self.title(of: piece) ?? ', '        title = (TestSwitch.plant == "end-shares-another-name" ? "Privacy" : nil) ?? Self.title(of: piece) ?? '),
     says='their card names this essay')
mine('months-upside-down', 'LatestTests/testEveryPieceStandsUnderItsMonth', 'Latest starts with the oldest month',
     ('App/Latest/LatestView.swift', 'ForEach(sections, id: \\.key) { section in', 'ForEach(TestSwitch.plant == "months-upside-down" ? Array(sections.reversed()) : sections, id: \\.key) { section in'),
     says='the newest first')
mine('tab-forgets-its-place', 'ComingBackTests/testATabComesBackWhereItWasLeft', 'Latest starts at its top after a look at another tab',
     ('App/Latest/LatestView.swift', '                    if tab != .latest { origin = nil }\n', '                    if tab != .latest { origin = nil }\n                    if tab == .latest, TestSwitch.plant == "tab-forgets-its-place" { proxy.scrollTo(BackToTop.anchor, anchor: .top) }\n'),
     says='Latest stands where it was')
mine('map-has-no-way-back', 'MenuTests/testTheMenusSiteMapIsSearchs', 'Articles over the site map does not go back to the articles',
     ('App/Shell/ReadingMenu.swift', 'id: "menu-articles", first: true) { map = false }', 'id: "menu-articles", first: true) { map = TestSwitch.plant == "map-has-no-way-back" }'),
     says='the articles again')
mine('an-article-is-marked-over-home', 'MenuTests/testTheFirstViewHoldsFullRowsAndLoadMoreShowsTheRest', 'The Menu over Home marks an article as open',
     ('App/Shell/MenuCards.swift', '        let active = current == page.id\n', '        let active = current == page.id || (TestSwitch.plant == "an-article-is-marked-over-home" && current == nil && number == 1)\n'),
     says='no article is marked over Home')
mine('about-is-not-found', 'MenuTests/testTypingInTheMenuFindsArticlesAndChapters', "The Menu's field does not find About by its name",
     ('App/Shell/ReadingMenu.swift', '        let showAbout = !filter.isEmpty && ', '        let showAbout = TestSwitch.plant != "about-is-not-found" && !filter.isEmpty && '),
     says='About Artificial Minds, by its name')
mine('logo-has-no-name', 'GoingBackTests/testTheArrowGoesBackOnePage', 'VoiceOver calls the logo in a page by another name',
     ('App/Shell/ReadingMenu.swift', 'BarLogo(label: back == nil ? Words.appName : Words.Tab.home,', 'BarLogo(label: back == nil || TestSwitch.plant == "logo-has-no-name" ? Words.appName : Words.Tab.home,'),
     says='what VoiceOver calls the logo')
mine('show-more-shows-nothing', 'SearchTests/testNewQueryStartsAtFirstArticle', 'Show more goes and no sentence comes',
     ('App/Search/SearchView.swift', 'OutlineLayout.matches(outline, results, expanded: expanded)', 'OutlineLayout.matches(outline, results, expanded: TestSwitch.plant == "show-more-shows-nothing" ? [] : expanded).filter { TestSwitch.plant != "show-more-shows-nothing" || $0.kind != .more || !expanded.contains($0.articleID) }'),
     says='a sentence stands where')
mine('no-word-that-some-words-are-missing', 'SearchTests/testTypingShrinksTheSameRows', 'Search does not say that no page has all the words',
     ('App/Search/SearchView.swift', 'let note = SearchWords.note(status), count', 'let note = TestSwitch.plant == "no-word-that-some-words-are-missing" ? "" : SearchWords.note(status), count'),
     says='no page has all the words')
mine('experiment-sentence-is-dead', 'SearchTests/testEachKindOfFindOpensItsPlace', 'A sentence of an experiment in Search opens nothing',
     ('App/Search/SearchView.swift', '        if showIntroduction(page, line: line.text) { return }\n', '        if showIntroduction(page, line: line.text) { return }\n        if TestSwitch.plant == "experiment-sentence-is-dead", page.url.absoluteString.contains("/c0") { return }\n'),
     says='the experiment of the sentence')
mine('second-line-of-the-introduction-is-lost', 'SearchTests/testEachKindOfFindOpensItsPlace', "A second sentence of the Gallery's introduction is not shown",
     ('App/Search/SearchView.swift', '            let galleryLine = page.id == "stillpoint" ? line.text : nil\n', '            let galleryLine = page.id == "stillpoint" && !(TestSwitch.plant == "second-line-of-the-introduction-is-lost" && line.text.contains("Quartets")) ? line.text : nil\n'),
     says='four quartets')
mine('size-120-acts-as-110', 'SettingsTests/testTheFourSizesAtEverySystemText', 'At 120 percent the page is as at 110',
     ('App/Shell/AppModel.swift', '        ReadingSize.factor(step: textStep, scale: dynamicTypeScale, ceiling', '        ReadingSize.factor(step: TestSwitch.plant == "size-120-acts-as-110" && textStep > 1.15 && textStep < 1.25 ? 1.1 : textStep, scale: dynamicTypeScale, ceiling'),
     says='larger on the page than 110')
mine('a-network-is-not-marked', 'ContentsTests/testContentsHoldsTheArticlesCardAndItsParts', 'The network that was tapped in Contents is not marked',
     ('App/Reader/ContentsSheet.swift', '.accessibilityAddTraits(here ? .isSelected : [])', '.accessibilityAddTraits(here && !(TestSwitch.plant == "a-network-is-not-marked" && r.id == "n1") ? .isSelected : [])'),
     says='the network tapped is marked')
mine('keep-for-offline-is-low', 'ConnectionTests/testTheOfflineNoticeLeadsToKeepForOffline', 'Keep for offline is too low for a finger',
     ('App/Support/Theme.swift', "                    Text(Words.keepForOffline).font(Theme.sans(15)).underline()\n                        .frame(minWidth: 44, minHeight: 44)", "                    Text(Words.keepForOffline).font(Theme.sans(15)).underline()\n                        .frame(minWidth: 44, minHeight: 44).frame(height: TestSwitch.plant == \"keep-for-offline-is-low\" ? 20 : nil)"),
     says="Keep for offline is a finger's size")
mine('a-lost-load-is-not-asked-again', 'ConnectionTests/testAPageThatNeverStartsIsAskedForAgain', 'A page whose load is lost waits for the second web view',
     ('App/Reader/SiteWebView.swift', 'asked again", after))\n                    self.issueLoad()\n', 'asked again", after))\n                    if TestSwitch.plant != "a-lost-load-is-not-asked-again" { self.issueLoad() }\n'),
     says='asking again is enough', on=('se',))
mine('message-icon-stands-still', 'IconMotionTests/testATappedIconMovesOnceAndTheTapWaitsForNothing', 'The icon beside Send a message does not move',
     ('App/Settings/SettingsView.swift', 'icon: "am-open-external", plays: outsidePlays)', 'icon: "am-open-external", plays: TestSwitch.plant == "message-icon-stands-still" ? 0 : outsidePlays)'),
     says='each tap moves its icon once')
mine('an-answer-is-missing', 'ExperimentsTests/testTheMirrorSearchTakesATypedLineAndFilesIt', "The Mirror Search's question has no No",
     says='the answer No', page="Array.from(document.querySelectorAll('button')).forEach(function (b) { if (b.textContent.trim() === 'No') b.remove(); }); return '';")
mine('no-link-at-the-end', 'ExperimentsTests/testAnEssayAndItsExperimentLeadToEachOther', "An experiment's end does not lead back to its essay",
     says="Back to the essay stands at the experiment's end", page="Array.from(document.querySelectorAll('.expnav .back')).forEach(function (b) { b.remove(); }); return '';")

# What wakes a screen test's fault: the app reads its name from the launch, and each test starts the app with the fault of
# this round. tools/plant.py writes the tables.
APP = [
    ('App/Support/TestSwitch.swift', '    static let uiTesting = has("-uiTesting")\n', '    static let uiTesting = has("-uiTesting")\n    static let plant: String = {\n        let a = ProcessInfo.processInfo.arguments\n        guard let i = a.firstIndex(of: "-amPlant"), i + 1 < a.count else { return "" }\n        return a[i + 1]\n    }()\n'),
    ('App/Support/TestSwitch.swift', '    static let uiTesting = false\n', '    static let uiTesting = false\n    static let plant = ""\n'),
    ('UITests/Finger/FingerCase.swift', '        guard Self.isCutOff(arguments) else {', '        let test = String(name.dropLast().split(separator: " ").last ?? "")\n        let round = ProcessInfo.processInfo.environment["AM_PLANT_ROUND"] ?? ""\n        var environment = environment\n        if let plant = Plants.now[round + " " + test] {\n            arguments += ["-amPlant", plant] + (Plants.switches[plant] ?? [])\n            if let page = Plants.pages[plant] { environment["AM_PROBE"] = page }\n        }\n        guard Self.isCutOff(arguments) else {'),
]
