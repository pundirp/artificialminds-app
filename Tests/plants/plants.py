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

plant('uncarved-drawing-on-a-card', 'card-drawings', 'The card of article 2 has its drawing with the white paper: the owner, 26 December',
      ('Pages/manifest.json', '"name": "77d883a76d289bfbece8.webp"', '"name": "cd7500ad1d41e379175c.webp"'),
      ('Starter/files/manifest.json', '-700-carved.webp": "77d883a76d289bfbece8.webp"', '-700-carved.webp": "cd7500ad1d41e379175c.webp"'),
      says='FAULT 10-feel-search-me-g20-700: .* White stands')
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

# Shown once, on a branch that is never merged.
T = 'TestSwitch.plant == "%s"'
def shown(name, of, what, file, old, new, says):
    plant(name, of, what, (file, old, new.replace('PLANT', T % name)), says=says)
PARTS, MODEL, VIEW = 'App/Support/SheetParts.swift', 'App/Shell/AppModel.swift', 'App/Settings/SettingsView.swift'
S, K = 'SettingsTests/', 'KeepGalleryTests/'
shown('words-set-a-size', S + 'testTheFourSizesAtEverySystemText', 'A tap on the words over the slider sets a size', PARTS, 'guard abs(p.y - middle) <= Self.band / 2 else', 'guard (PLANT && percent == 100) || abs(p.y - middle) <= Self.band / 2 else', 'beside the slider.s line')
shown('preview-stays', S + 'testTheFourSizesAtEverySystemText', 'The preview keeps its size', VIEW, 'scale: CGFloat(size / scale))\n', 'scale: PLANT ? CGFloat(1 / scale) : CGFloat(size / scale))\n', 'the lines of the preview stand')
shown('handle-glides-all-the-same', S + 'testTheFourSizesAtEverySystemText', 'The handle glides with Reduce Motion', PARTS, '.animation(held == nil && !InkPlay.still ? .easeOut(duration: 0.2) : nil', '.animation(PLANT ? .easeOut(duration: 1) : held == nil && !InkPlay.still ? .easeOut(duration: 0.2) : nil', 'never between two stops')
shown('scroll-sets-the-size', S + 'testAFingerThatScrollsSettingsSetsNothing', 'A scroll that starts on the slider sets a size', PARTS, 'return abs(p.x - down.x) > abs(p.y - down.y)', 'return PLANT || abs(p.x - down.x) > abs(p.y - down.y)', 'chose none|scrolls Settings')
shown('line-in-settings', 'SheetsTests/testTheFiveSheetsShareTheirEdges', 'A hair line over the last rows', VIEW, 'SheetRow(words: title, rule: false) {\n            if icon', 'SheetRow(words: title, rule: PLANT) {\n            if icon', 'a hair line stands there')
shown('sections-stand-closer', 'SheetsTests/testTheFiveSheetsShareTheirEdges', '40 over the heading after the box', PARTS, 'over == .box ? SheetGrid.box', 'over == .box && !(PLANT) ? SheetGrid.box', 'the space over the second section')
shown('preview-read-aloud', 'SpokenTests/testEveryControlHasItsNameItsSizeAndItsPlace', 'VoiceOver reads the preview', PARTS, '            .padding(.top, 4)\n            .accessibilityHidden(true)', '            .padding(.top, 4)\n            .accessibilityHidden(!(PLANT))', 'are not read out')
shown('voiceover-cannot-turn-the-switch', 'SpokenTests/testEveryControlHasItsNameItsSizeAndItsPlace', 'A double tap does nothing', PARTS, '.accessibilityAction { flip() }', '.accessibilityAction { if !(PLANT) { flip() } }', 'VoiceOver after press')
shown('off-leaves-the-bytes', K + 'testTheSwitchTakesThePicturesAndFreesThem', 'Off forgets the choice and every byte stays', 'AMCore/Sources/AMCore/Store/KeepPass.swift', 'subtracting(standIns) { store.remove(h) }', 'subtracting(standIns) where !ProcessInfo.processInfo.arguments.contains("off-leaves-the-bytes") { store.remove(h) }', 'Off frees what On took')
shown('keep-forgotten-after-a-quit', K + 'testTheDownloadCarriesOnByItself', 'The choice is not written down', MODEL, 'if want { l.keep.insert(.galleryPictures) }', 'if want { if !(PLANT) { l.keep.insert(.galleryPictures) } }', 'after a new start')
shown('keep-gives-up', K + 'testTheDownloadCarriesOnByItself', 'What failed once is never asked for again', MODEL, 'let pause = KeepPass.pause(afterMisses: keepMisses)', 'let pause = PLANT ? 9999 : KeepPass.pause(afterMisses: keepMisses)', 'arrive by themselves')
shown('short-push-does-nothing', K + 'testTheRowSaysOnlyItsNameAndTheSize', 'A push counts from 28 points on', PARTS, 'if slide.lifted, (slide.now.x', 'if slide.lifted, !(PLANT) || abs(slide.now.x - slide.start.x) > 28, (slide.now.x', 'after a push of 20')
shown('row-tells-its-progress', K + 'testTheRowSaysOnlyItsNameAndTheSize', 'The row counts files again', VIEW, '        if model.storeFull {\n', '        if PLANT, model.galleryWanted == true { SecondaryText(text: Text(verbatim: "Keeping, 15 of 99 files"), marks: false) }\n        if model.storeFull {\n', 'nothing else stands in the section')
shown('switch-stays-on-a-full-device', K + 'testTheRowSaysOnlyItsNameAndTheSize', 'On a full device the switch stays on', MODEL, 'galleryWanted == true, galleryIsFilling else { return }', 'galleryWanted == true, galleryIsFilling, !(PLANT) else { return }', 'on a full device')

# What wakes a screen test's fault: the app reads its name from the launch, and each test starts the app with the fault of
# this round. tools/plant.py writes the tables.
APP = [
    ('App/Support/TestSwitch.swift', '    static let uiTesting = has("-uiTesting")\n', '    static let uiTesting = has("-uiTesting")\n    static let plant: String = {\n        let a = ProcessInfo.processInfo.arguments\n        guard let i = a.firstIndex(of: "-amPlant"), i + 1 < a.count else { return "" }\n        return a[i + 1]\n    }()\n'),
    ('App/Support/TestSwitch.swift', '    static let uiTesting = false\n', '    static let uiTesting = false\n    static let plant = ""\n'),
    ('UITests/Finger/FingerCase.swift', '        guard Self.isCutOff(arguments) else {', '        let test = String(name.dropLast().split(separator: " ").last ?? "")\n        let round = ProcessInfo.processInfo.environment["AM_PLANT_ROUND"] ?? ""\n        var environment = environment\n        if let plant = Plants.now[round + " " + test] {\n            arguments += ["-amPlant", plant] + (Plants.switches[plant] ?? [])\n            if let page = Plants.pages[plant] { environment["AM_PROBE"] = page }\n        }\n        guard Self.isCutOff(arguments) else {'),
]
