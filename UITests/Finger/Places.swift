import XCTest

/// The ways through the app, each as a reader takes it.
extension FingerCase {
    static let tabs = ["Home", "Latest", "Gallery", "Experiments"]
    static let site = "https://artificial-minds.org/"

    struct Essay {
        let id: String, title: String, file: String
        static let law = Essay(id: "2b", title: "Artificial Minds and the Law", file: "artificial-minds-and-the-law.html")
        static let toddler = Essay(id: "3", title: "Who Learns Faster, a Toddler or a Chatbot?", file: "who-learns-faster-a-toddler-or-a-chatbot.html")
        static let likelyStory = Essay(id: "4", title: "A Likely Story", file: "a-likely-story.html")
        static let talkingMachine = Essay(id: "5", title: "A Talking Machine of Your Own", file: "a-talking-machine-of-your-own.html")
        static let finch = Essay(id: "6a", title: "Who Killed Aldous Finch?", file: "who-killed-aldous-finch.html")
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
        appears(shown, "the page of the experiment \(id)", within: 40, file: file, line: line)
        return stood
    }

    // MARK: Pages

    /// The trace's newest "this page has loaded" line, which names the page.
    var lastLoaded: String {
        let tails = app.staticTexts.matching(identifier: "reader-trace-tail").allElementsBoundByIndex
        return tails.last?.label.split(separator: "\n").last { $0.contains("finished: ") }.map(String.init) ?? ""
    }

    /// The page of this essay is drawn, by a line newer than `old` when another page was up before.
    func pageShown(_ essay: Essay, after old: String = "", file: StaticString = #filePath, line: UInt = #line) {
        let shown = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'state: shown'")).firstMatch
        appears(shown, "\(essay.title), its page", within: 40, file: file, line: line)
        until("the page that opens is \(essay.title)", within: 25, file: file, line: line) {
            let now = lastLoaded
            return now != old && now.contains("/" + essay.file)
        }
        usleep(600_000)                      // the cover fades over the page
    }

    /// One page back: a swipe in from the screen's left edge.
    func goBack() { app.readerSwipeBack() }

    /// Out of the reader, from its first page, to the tabs.
    func leaveTheReader(file: StaticString = #filePath, line: UInt = #line) {
        goBack()
        goes(app.readerLogo, "the reader, after a swipe back", file: file, line: line)
    }

    /// The reader's bar, brought back by a small pull when reading on has sent it away.
    func showTheBar(file: StaticString = #filePath, line: UInt = #line) {
        if !isInReach(app.readerLogo) { drag(40, rest: 0.05, speed: 300) }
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

    /// Any article of the list: one far up may have been put away as the list scrolled.
    var menuIsUp: Bool { app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'tile-'")).firstMatch.exists }

    /// Opens Settings by the Menu and returns the part of the screen its list has.
    @discardableResult
    func openSettings(file: StaticString = #filePath, line: UInt = #line) -> CGRect {
        openMenu(file: file, line: line)
        tap(app.buttons["Settings"].firstMatch, "Settings in the Menu", file: file, line: line)
        let title = any("settings-title")
        appears(title, "Settings", file: file, line: line)
        atRest(title)
        return settingsList
    }

    var settingsList: CGRect { listAround(app.scrollViews.containing(.staticText, identifier: "size-sample")) }

    func closeSettings(file: StaticString = #filePath, line: UInt = #line) {
        tap(inFront(buttons("Done")), "Done in Settings", file: file, line: line)
        goes(any("settings-title"), "Settings, after Done", file: file, line: line)
    }

    private func listAround(_ q: XCUIElementQuery) -> CGRect {
        let list = q.firstMatch
        return list.exists ? list.frame.intersection(window) : readable
    }

    // MARK: Search and the Gallery

    /// Opens Search and types a word on the keyboard.
    func search(for word: String, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        tap(inFront(buttons("Search")), "the Search button", file: file, line: line)
        let field = app.textFields["search-field"].firstMatch
        appears(field, "the search field", file: file, line: line)
        typeWords(word, into: field, "the search field", file: file, line: line)
        return field
    }

    /// The switch that gives each picture of the collection its own name once it is drawn: "gallery-loaded-" and its id.
    static let namedPictures = "-uiTestingGalleryDecode"
    var pictures: XCUIElementQuery { app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'gallery-loaded-'")) }

    /// The names of the collection's pictures in sight.
    func picturesInSight() -> Set<String> {
        let part = window.insetBy(dx: 0, dy: 60)
        return Set(everything().filter { $0.id.hasPrefix("gallery-loaded-") && part.contains($0.middle) }.map(\.id))
    }
}
