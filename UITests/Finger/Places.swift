import XCTest

/// The ways through the app, each as a reader takes it.
extension FingerCase {
    static let tabs = ["Home", "Latest", "Gallery", "Experiments"]
    static let site = "https://artificial-minds.org/"

    struct Essay {
        let id: String, title: String, path: String
        static let law = Essay(id: "2b", title: "Artificial Minds and the Law", path: "artificial-minds-and-the-law/artificial-minds-and-the-law.html")
        static let toddler = Essay(id: "3", title: "Who Learns Faster, a Toddler or a Chatbot?", path: "why-so-much-data/who-learns-faster-a-toddler-or-a-chatbot.html")
        static let likelyStory = Essay(id: "4", title: "A Likely Story", path: "did-ai-write-this/a-likely-story.html")
        static let talkingMachine = Essay(id: "5", title: "A Talking Machine of Your Own", path: "artificial-mind-of-your-own/a-talking-machine-of-your-own.html")
        static let finch = Essay(id: "6a", title: "Who Killed Aldous Finch?", path: "A-Salon-of-Witnesses/who-killed-aldous-finch.html")
        static let searchMe = Essay(id: "2a", title: "Can Artificial Minds Feel? Search Me.", path: "can-artificial-minds-feel/can-artificial-minds-feel.html")
        static let attention = Essay(id: "6b", title: "How Attention Works in a Transformer", path: "A-Salon-of-Witnesses/how-attention-works-in-a-transformer.html")
        static let canon = Essay(id: "7", title: "The AI-Future Canon", path: "AI-future-canon/ai-future-canon.html")
        static let truck = Essay(id: "8", title: "Your Order Is on the Truck", path: "feeding-an-ai-agent-the-facts/your-order-is-on-the-truck.html")
        static let folding = Essay(id: "9", title: "Folding a Protein, Folding a Shirt", path: "folding-a-protein-folding-a-shirt/folding-a-protein-folding-a-shirt.html")
        static let camera = Essay(id: "10", title: "Same Camera, New Lens", path: "lora-fine-tuning/same-camera-new-lens.html")
        /// Every essay of the bundle.
        static let all = [searchMe, law, toddler, likelyStory, talkingMachine, finch, attention, canon, truck, folding, camera]
        var address: String { FingerCase.site + path }
    }

    // MARK: Tabs and lists

    func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        if inBar.exists { return inBar.firstMatch }
        let b = app.buttons[name].firstMatch
        return b.exists || !app.cells[name].exists ? b : app.cells[name].firstMatch     // an iPad's sidebar has rows
    }

    func goTo(_ name: String, file: StaticString = #filePath, line: UInt = #line) {
        tap(tab(name), "the \(name) tab", file: file, line: line)
        until("the \(name) tab is chosen", file: file, line: line) { tab(name).isSelected }
    }

    /// How long a reader waits for a page after a tap before it counts as broken. Every opening writes its time in the log:
    /// 1.0 to 1.1 seconds on both devices when this was set, on 23 December 2026, with the Mac at work on two at once.
    static let patience = 5.0
    /// The same when the app starts first and then opens the page by itself.
    static let patienceAtStart = 12.0

    /// Opens an essay from its row in Latest.
    func openEssay(_ essay: Essay, file: StaticString = #filePath, line: UInt = #line) {
        goTo("Latest", file: file, line: line)
        let row = app.buttons["latest-" + essay.id].firstMatch, what = "\(essay.title) in Latest"
        bring(row, what, file: file, line: line)
        tap(row, what, file: file, line: line)
        pageShown(essay, file: file, line: line)
    }

    /// Opens an experiment from its row and returns where the row stood.
    @discardableResult
    func openExperiment(_ id: String, file: StaticString = #filePath, line: UInt = #line) -> CGRect {
        goTo("Experiments", file: file, line: line)
        let row = app.buttons["experiment-" + id].firstMatch
        let stood = bring(row, "the experiment \(id) in its list", file: file, line: line)
        tap(row, "the experiment \(id)", file: file, line: line)
        let shown = app.staticTexts.matching(NSPredicate(format: "identifier == 'experiment-trace' AND label CONTAINS 'cover lifted'")).firstMatch
        appears(shown, "the page of the experiment \(id)", within: Self.patience, file: file, line: line)
        return stood
    }

    /// The Mirror Search, open at its first screen: Start, and an answer to each question but the last, which asks for a line.
    func answerTheSixQuestions(file: StaticString = #filePath, line: UInt = #line) {
        let page = app.webViews, start = page.buttons["Start"].firstMatch
        XCTAssertTrue(isInReach(start), "Start can be pressed without a scroll", file: file, line: line)
        tap(start, "Start in The Mirror Search", file: file, line: line)
        for (question, answer) in [("Find the voice that is reading this to you.", "Found it"), ("Find the feeling of paying attention.", "Found it"),
                                   ("Find the next thought that comes to you.", "Found it"), ("Find the spot where you seem to be.", "Behind my eyes"),
                                   ("Now find the one doing the looking.", "Found it"), ("Lift one finger, whenever you like.", "Me")] {
            appears(page.staticTexts[question].firstMatch, "the question '\(question)'", file: file, line: line)
            let b = page.buttons[answer].firstMatch
            bring(b, "\(answer), under '\(question)'", file: file, line: line)
            tap(b, "\(answer), under '\(question)'", file: file, line: line)
        }
        say("six questions are answered")
    }

    /// The closed card of an essay on Home. On a phone an open card has none.
    func card(_ essay: Essay) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'band-' AND label BEGINSWITH %@", essay.title)).firstMatch
    }

    /// The way in of an essay's open card.
    func readOfCard(_ essay: Essay) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "identifier == 'open-card-read' AND label CONTAINS %@", essay.title)).firstMatch
    }

    /// Opens an essay's card on Home and returns its way in.
    @discardableResult
    func openCard(_ essay: Essay, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let card = card(essay), read = readOfCard(essay)
        bring(card, "the card of \(essay.title)", file: file, line: line)
        tap(card, "the card of \(essay.title)", file: file, line: line)
        appears(read, "the open card's way in, which names \(essay.title)", file: file, line: line)
        return read
    }

    /// Opens an essay by its card on Home.
    func openFromItsCard(_ essay: Essay, file: StaticString = #filePath, line: UInt = #line) {
        let read = openCard(essay, file: file, line: line)
        bring(read, "the open card's Read", file: file, line: line)
        tap(read, "the open card's Read", file: file, line: line)
        pageShown(essay, file: file, line: line)
    }

    /// The names of Home's closed cards. A closed list holds them all at once.
    func cards() -> Set<String> { Set(everything().map(\.id).filter { $0.hasPrefix("band-") && !$0.hasPrefix("band-title-") }) }

    /// Home as it is when nobody has touched it: on its tab, every card closed, nothing over it and no page left.
    func homeIsFresh(_ what: String, file: StaticString = #filePath, line: UInt = #line) {
        goes(app.readerLogo, "\(what): the page", file: file, line: line)
        let top = any("band-1")
        until("\(what): Home's first card is on the screen and nothing covers it", file: file, line: line) { isInReach(top) }
        settledLook(readable)
        XCTAssertTrue(tab("Home").isSelected, "\(what): it leads to the Home tab", file: file, line: line)
        XCTAssertEqual(app.webViews.count, 0, "\(what): no article is left under Home", file: file, line: line)
        XCTAssertFalse(app.textFields["search-field"].exists, "\(what): no search comes back", file: file, line: line)
        // An iPad always shows a card beside the list: the first one, when the reader has chosen none.
        if isPad { XCTAssertTrue(top.isSelected, "\(what): the first card shows beside the list, as on a new Home", file: file, line: line) }
        else { XCTAssertFalse(any("open-card-read").exists, "\(what): no card stands open", file: file, line: line) }
    }

    // MARK: Pages

    /// Whether the page in front is this essay, by its own first words: the page sets its title there, in one line or two.
    func isPage(_ essay: Essay) -> Bool {
        func plain(_ s: String) -> String { String(s.lowercased().unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) }) }
        let words = pageItems().filter { $0.type == .staticText && !$0.label.isEmpty }.prefix(10).map(\.label)
        return plain(words.joined()).contains(plain(essay.title))
    }

    /// The page of this essay is drawn, and no other, within the time a reader would wait, and the screen is not empty.
    func pageShown(_ essay: Essay, within seconds: Double = FingerCase.patience, file: StaticString = #filePath, line: UInt = #line) {
        articleShown("\(essay.title), its page", within: seconds, file: file, line: line)
        until("the page that opens is \(essay.title)", within: seconds, file: file, line: line) { isPage(essay) }
        usleep(600_000)                      // the cover fades over the page
        until("\(essay.title): something stands on the screen", within: 3, file: file, line: line) { look(pagePart).ink > Self.blankInk }
    }

    /// The reader says that its page is drawn, within the time a reader would wait.
    func articleShown(_ what: String, within seconds: Double = FingerCase.patience, file: StaticString = #filePath, line: UInt = #line) {
        let asked = Date()
        let shown = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'state: shown'")).firstMatch
        appears(shown, what, within: seconds, file: file, line: line)
        say("\(what): shown after \(String(format: "%.1f", Date().timeIntervalSince(asked))) s")
    }

    /// Out of the reader, from its first page, to the tabs.
    func leaveTheReader(file: StaticString = #filePath, line: UInt = #line) {
        goBack()
        goes(app.readerLogo, "the reader, after a swipe back", file: file, line: line)
    }

    /// The reader's bar, brought back by a small pull when reading on has sent it away.
    func showTheBar(file: StaticString = #filePath, line: UInt = #line) {
        if !isInReach(app.readerLogo) { drag(40, from: CGPoint(x: pagePart.midX, y: window.midY), speed: 300) }
        until("the reader's bar is there", file: file, line: line) { isInReach(app.readerLogo) }
    }

    /// Reads as a finger does: a slow drag every two to three seconds.
    func read(for seconds: Double) {
        let end = Date().addingTimeInterval(seconds)
        while Date() < end { drag(-0.45 * readable.height, speed: 500); sleep(2) }
    }

    /// Contents, open. On an iPad it can already stand beside the page.
    func openContents(file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let list = app.scrollViews["contents-list"].firstMatch
        if !list.exists {
            showTheBar(file: file, line: line)
            tap(app.buttons["Contents"].firstMatch, "Contents", file: file, line: line)
        }
        appears(list, "the list of contents", file: file, line: line)
        atRest(list)
        return list
    }

    /// Goes to a chapter by its row in Contents.
    func goToChapter(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let list = openContents(file: file, line: line)
        let row = list.buttons["contents-" + id].firstMatch, what = "the chapter \(id) in Contents"
        bring(row, what, in: list.frame.intersection(window), file: file, line: line)
        tap(row, what, file: file, line: line)
        if !isPad { goes(list, "Contents, after a tap on a chapter", file: file, line: line) }
        settledLook(pagePart)
    }

    // MARK: The Menu and Settings

    /// Opens the Menu and returns the part of the screen its list has.
    @discardableResult
    func openMenu(file: StaticString = #filePath, line: UInt = #line) -> CGRect {
        if app.readerLogo.exists { showTheBar(file: file, line: line) }
        tap(inFront(buttons("Menu")), "the Menu button", file: file, line: line)
        let first = app.buttons["tile-1"].firstMatch
        appears(first, "the Menu's articles", file: file, line: line)
        atRest(first)
        return listAround(app.scrollViews.containing(.button, identifier: "tile-1"))
    }

    /// Load more in the open Menu: all twelve articles. The first view has full rows alone, and the open article in the last place.
    func loadMoreArticles(in list: CGRect, file: StaticString = #filePath, line: UInt = #line) {
        let more = app.buttons["menu-more"].firstMatch, what = "Load more in the Menu"
        bring(more, what, in: list, file: file, line: line)
        tap(more, what, file: file, line: line)
        goes(more, "Load more, after a tap on it", file: file, line: line)
    }

    /// Opens an article from the Menu, over whatever is open.
    func openFromTheMenu(_ essay: Essay, file: StaticString = #filePath, line: UInt = #line) {
        let list = openMenu(file: file, line: line), tile = app.buttons["tile-" + essay.id].firstMatch, what = "the Menu's tile of \(essay.title)"
        if app.buttons["menu-more"].firstMatch.exists, !tile.exists { loadMoreArticles(in: list, file: file, line: line) }
        bring(tile, what, in: list, file: file, line: line)
        tap(tile, what, file: file, line: line)
        pageShown(essay, file: file, line: line)
    }

    /// Opens the Menu and its site map, and returns the part of the screen that the map has.
    @discardableResult
    func openTheMenusMap(file: StaticString = #filePath, line: UInt = #line) -> CGRect {
        let list = openMenu(file: file, line: line), map = app.buttons["menu-map"].firstMatch
        bring(map, "Full site map in the Menu", in: list, file: file, line: line)
        tap(map, "Full site map in the Menu", file: file, line: line)
        appears(app.buttons["menu-articles"].firstMatch, "the site map, with its way back", file: file, line: line)
        return list
    }

    func closeMenu(file: StaticString = #filePath, line: UInt = #line) {
        tap(inFront(buttons("Close")), "Close in the Menu", file: file, line: line)
        goes(app.buttons["tile-1"].firstMatch, "the Menu, after Close", file: file, line: line)
    }

    /// Any article of the list: one far up may have been put away as the list scrolled.
    var menuIsUp: Bool { app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'tile-'")).firstMatch.exists }

    /// Opens Settings by the Menu and returns the part of the screen its list has.
    @discardableResult
    func openSettings(file: StaticString = #filePath, line: UInt = #line) -> CGRect {
        let menu = openMenu(file: file, line: line), row = app.buttons["menu-settings"].firstMatch
        bring(row, "Settings in the Menu", in: menu, file: file, line: line)
        tap(row, "Settings in the Menu", file: file, line: line)
        let title = any("settings-title")
        appears(title, "Settings", file: file, line: line)
        atRest(title)
        return settingsList
    }

    var settingsList: CGRect { listAround(app.scrollViews.containing(.any, identifier: "size-slider")) }

    func closeSettings(file: StaticString = #filePath, line: UInt = #line) {
        tap(inFront(buttons("Close")), "Close in Settings", file: file, line: line)
        goes(any("settings-title"), "Settings, after Close", file: file, line: line)
    }

    /// Chooses a text size in Settings, from wherever the reader is, and goes back there.
    func chooseTextSize(_ percent: Int, file: StaticString = #filePath, line: UInt = #line) {
        let list = openSettings(file: file, line: line), slider = sizeSlider
        bring(slider.element, "the slider of the text size", in: list, file: file, line: line)
        slider.choose(percent)
        until("the text size \(percent) percent is chosen", file: file, line: line) { slider.name == SizeSlider.names[percent] }
        closeSettings(file: file, line: line)
        settledLook(pagePart)
    }

    private func listAround(_ q: XCUIElementQuery) -> CGRect {
        let list = q.firstMatch
        return list.exists ? list.frame.intersection(window) : readable
    }

    // MARK: Search and the Gallery

    /// The picture viewer's line for its 99 pictures, and where the grip's middle belongs for each: 17 points or more inside its ends.
    struct GripLine {
        let frame: CGRect
        func place(_ number: Int) -> CGFloat { frame.minX + 17 + (frame.width - 34) * CGFloat(number - 1) / 98 }
    }

    /// The middle of the viewer's page. On a folded Duo the clock stands beside the page, elsewhere the page has the whole window.
    var viewerMiddle: CGFloat { gripLine().frame.midX }

    func gripLine(file: StaticString = #filePath, line: UInt = #line) -> GripLine {
        let e = any("viewer-line")
        appears(e, "the line under the picture", file: file, line: line)
        return GripLine(frame: atRest(e))
    }

    /// Opens Search and types a word on the keyboard.
    func search(for word: String, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        tap(inFront(buttons("Search")), "the Search button", file: file, line: line)
        let field = app.textFields["search-field"].firstMatch
        appears(field, "the search field", file: file, line: line)
        // The app keeps the last search.
        let clear = inFront(buttons("Clear"))
        if isThere(clear, within: 0.5) { tap(clear, "Clear, over the last search", file: file, line: line) }
        typeWords(word, into: field, "the search field", file: file, line: line)
        return field
    }

    /// The word is searched for with the keyboard's Search key, which puts the keyboard away.
    @discardableResult
    func searchInFull(for word: String, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let field = search(for: word, file: file, line: line)
        pressSearchKey(file: file, line: line)
        goes(app.keyboards.firstMatch, "the keyboard, after its Search key", file: file, line: line)
        return field
    }

    /// The field in front: Search's, or the Menu's, which finds the same.
    var fieldInFront: XCUIElement { inFront(app.textFields.matching(NSPredicate(format: "identifier IN {'search-field', 'menu-field'}"))) }

    /// How many results the search in front counts: "33 results".
    var resultCount: XCUIElement { inFront(app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "^[0-9,]+ results?$"))) }

    /// Clear, then another word on the keyboard: the field holds that word and nothing of the last one.
    func searchAgain(for word: String, file: StaticString = #filePath, line: UInt = #line) {
        let field = fieldInFront
        tap(inFront(buttons("Clear")), "Clear", file: file, line: line)
        typeWords(word, into: field, "the search field", file: file, line: line)
        until("the field holds '\(word)' alone after Clear, it holds '\(field.value as? String ?? "")'", within: 4, file: file, line: line) { field.value as? String == word }
    }

    /// The part of the screen that the list of Search or of the Menu's search has: under its field, over the keyboard.
    var searchList: CGRect {
        let field = fieldInFront.frame
        let list = app.scrollViews.containing(NSPredicate(format: "identifier IN {'search-group', 'search-row', 'search-section'}")).firstMatch
        let f = list.exists ? list.frame.intersection(window) : window, top = max(f.minY, field.maxY)
        return CGRect(x: f.minX, y: top, width: f.width, height: max(1, min(keyboardTop ?? .infinity, f.maxY) - top))
    }

    /// The rows of a search by their kind: "search-group" is an article, "search-section" a part of one, "search-row" a sentence.
    func found(_ kind: String, _ words: String = "") -> XCUIElement {
        let all = app.buttons.matching(identifier: kind)
        return (words.isEmpty ? all : all.matching(NSPredicate(format: "label CONTAINS[c] %@", words))).firstMatch
    }

    static let nothingFound = "Nothing on Artificial Minds has this word."

    func closeSearch(file: StaticString = #filePath, line: UInt = #line) {
        tap(inFront(buttons("Close")), "Close in Search", file: file, line: line)
        goes(app.textFields["search-field"].firstMatch, "Search, after Close", file: file, line: line)
    }

    /// Opens the first picture of the collection that stands in sight, or the first after so many flicks: its tile, and its own frame
    /// in the viewer. The app must be started with `namedPictures`.
    func openAPicture(file: StaticString = #filePath, line: UInt = #line) -> (tile: Seen, picture: XCUIElement, frame: CGRect)? {
        goTo("Gallery", file: file, line: line)
        guard let first = bringFirst("gallery-loaded-", "a picture of the collection", file: file, line: line) else { return nil }
        settledLook(readable, most: 2)
        tap(app.buttons[first.id].firstMatch, "the picture \(first.label)", file: file, line: line)
        appears(any("viewer-title"), "the picture's name", file: file, line: line)
        atRest(any("viewer-close"))
        let picture = any("viewer-picture-" + first.id.dropFirst("gallery-loaded-".count))
        return (first, picture, atRest(picture))
    }

    /// "7 of 99" under the picture, and the 7 in it.
    var pictureCount: XCUIElement { app.descendants(matching: .any).matching(NSPredicate(format: "label MATCHES %@", "^[0-9]+,? +of [0-9]+$")).firstMatch }
    func placeInCollection() -> Int { let c = pictureCount; return c.exists ? Int(c.label.prefix { $0.isNumber }) ?? 0 : 0 }

    /// The name of the picture on show, without its quotation marks.
    var pictureName: String { any("viewer-title").label.trimmingCharacters(in: CharacterSet(charactersIn: "\u{201C}\u{201D}")) }

    func closeThePicture(file: StaticString = #filePath, line: UInt = #line) {
        let close = any("viewer-close")
        tap(close, "Close", file: file, line: line)
        goes(close, "the picture, after Close", file: file, line: line)
    }

    /// The arrow to the picture beside this one.
    func arrow(_ way: String) -> XCUIElement { app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", way + " picture")).firstMatch }

    /// The switch that gives each picture of the collection its own name once it is drawn: "gallery-loaded-" and its id.
    static let namedPictures = "-uiTestingGalleryDecode"
    /// The names of the collection's pictures in sight.
    func picturesInSight() -> Set<String> {
        let part = window.insetBy(dx: 0, dy: 60)
        return Set(everything().filter { $0.id.hasPrefix("gallery-loaded-") && part.contains($0.middle) }.map(\.id))
    }
}
