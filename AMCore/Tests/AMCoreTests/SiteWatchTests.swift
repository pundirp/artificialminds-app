import XCTest
@testable import AMCore

/// The app and a site that comes and goes, each answer written down beforehand. The pauses take no time and are noted.
@MainActor
final class SiteWatchTests: XCTestCase {
    @MainActor private final class App {
        let watch = SiteWatch()
        /// What the site says to each asking, in order: the small file, and the list. The last one stays.
        var icons: [Bool], lists: [Bool]
        var gone = true, owes: Bool
        var asked: [String] = []
        init(icons: [Bool], lists: [Bool], owes: Bool) { self.icons = icons; self.lists = lists; self.owes = owes }

        private func next(_ all: inout [Bool]) -> Bool { all.count > 1 ? all.removeFirst() : all[0] }

        /// As AppModel does it: a request that fails puts the line up, and begins the watch unless it runs.
        func fails() { gone = true; begin() }
        func begin() {
            watch.begin(.init(answers: { self.asked.append("icon"); return self.next(&self.icons) }, isThere: { self.gone = false },
                              askForTheList: { inAnyCase in
                                  guard inAnyCase else { return self.asked.append("no list") }
                                  self.asked.append("list")
                                  self.owes = !self.next(&self.lists)
                                  if self.owes { self.fails() }
                              }, owes: { self.owes }, isGone: { self.gone },
                              pause: { self.asked.append("\(Int($0))"); await Task.yield() }))
        }
        /// Until the watch has ended, or has asked so often.
        func play(_ most: Int = 40) async { while watch.runs, asked.count < most { await Task.yield() } }
    }

    func testAListThatHangsOnceIsAskedForAgainAndTheWatchEnds() async {
        let app = App(icons: [false, true], lists: [false, true], owes: true)
        app.fails()
        await app.play()
        XCTAssertFalse(app.watch.runs, "it ends")
        XCTAssertFalse(app.gone, "and the app is online")
        XCTAssertFalse(app.owes, "with its list")
        XCTAssertEqual(app.asked, ["icon", "5", "icon", "list", "icon", "7", "icon", "list"])
    }

    /// The site is there and its list never comes: the app is online, the list is asked for once after each pause, and the pauses grow.
    func testAListThatNeverComesIsAskedForOnceAPause() async {
        let app = App(icons: [true], lists: [false], owes: true)
        app.fails()
        await app.play(60)
        XCTAssertTrue(app.watch.runs, "somebody still asks")
        let pauses = app.asked.compactMap(Int.init)
        XCTAssertEqual(Array(pauses.prefix(8)), [5, 7, 11, 16, 25, 37, 56, 60])
        for (a, b) in zip(app.asked, app.asked.dropFirst()) where a == "list" { XCTAssertEqual(b, "icon", "whether the site is there is asked at once") }
        let lists = app.asked.filter { $0 == "list" }.count
        XCTAssertLessThanOrEqual(abs(lists - pauses.count), 1, "\(lists) askings for the list and \(pauses.count) pauses")
    }

    /// A picture did not come, and the list is here: the list is not asked for out of its time.
    func testWithTheListHereItIsNotAskedForInAnyCase() async {
        let app = App(icons: [true], lists: [true], owes: false)
        app.fails()
        await app.play()
        XCTAssertEqual(app.asked, ["icon", "no list"])
        XCTAssertFalse(app.watch.runs || app.gone)
        app.fails()                          // the connection goes again: another watch
        XCTAssertTrue(app.watch.runs)
        await app.play()
        XCTAssertFalse(app.watch.runs || app.gone)
    }

    /// The connection goes between a new list and its words for Search, and the app is quit there. The words are still to come after that, though the
    /// site then says that the list is not new, and they are asked for until the site has answered.
    func testTheWordsForSearchAreStillToComeAfterTheirListHasCome() async throws {
        let folder = tempDir(), net = DSSNet(), body = Fixture.data("search-index.json")
        defer { try? FileManager.default.removeItem(at: folder) }
        func start() -> WordsForSearch { WordsForSearch(client: net, folder: folder) { $0 as? NetError == .offline } }
        func kept() -> Data? { try? Data(contentsOf: folder.appendingPathComponent("search-index.json")) }
        /// The words that one asking brings.
        func ask(_ words: WordsForSearch, newest: Bool = true) async -> Data? {
            if case .came(_, let d) = await words.ask(isStillTheList: { newest }) { return d }
            return nil
        }

        var words = start()
        XCTAssertFalse(words.owed, "nothing is owed before a list has come")
        words.aListCame()
        await net.on(WordsForSearch.address, .failure(.offline))
        guard case .noConnection = await words.ask(isStillTheList: { true }) else { return XCTFail("no connection") }
        XCTAssertTrue(words.owed, "the connection went before the words had come")

        words = start()
        XCTAssertTrue(words.owed, "and a quit does not lose that")
        await net.on(WordsForSearch.address, dssOK(body))
        let old = await ask(words, newest: false)
        XCTAssertNil(old, "words of a list that is no longer the newest")
        XCTAssertTrue(words.owed)
        let new = await ask(words)
        XCTAssertEqual(new, body)
        XCTAssertTrue(words.owed, "a quit before they are kept does not lose them either")
        words.keep(body)
        XCTAssertFalse(words.owed)
        XCTAssertEqual(kept(), body)

        // The sign-in page of a hotel's Wi-Fi, in the place of the words, does not.
        words.aListCame()
        await net.on(WordsForSearch.address, .success(HTTPResponse(status: 200, headers: ["Content-Type": "text/html"], body: Data("Sign in".utf8))))
        let page = await ask(words)
        XCTAssertNil(page)
        XCTAssertTrue(words.owed, "the site itself has not answered")
        XCTAssertEqual(kept(), body)

        // An answer that holds no words ends it, or the app would ask on for as long as it is open. The kept words stay.
        for answer in [dssStatus(404), dssStatus(500), dssOK(Data("broken".utf8))] {
            words.aListCame()
            await net.on(WordsForSearch.address, answer)
            let none = await ask(words)
            XCTAssertNil(none)
            XCTAssertFalse(words.owed)
            XCTAssertEqual(kept(), body)
        }
    }
}
