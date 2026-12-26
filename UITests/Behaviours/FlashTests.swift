import UIKit
import XCTest

/// What stands on the screen for a moment while something opens, read from a film.
final class FlashTests: FingerCase {
    /// The share of a picture's cells that are almost black.
    private func black(_ shot: UIImage) -> Double {
        let px = look(window, in: shot).px
        return Double(px.filter { $0 < 24 }.count) / Double(max(1, px.count))
    }

    /// Between Search and the essay of a result nothing shows the tab under them.
    func testNoTabShowsBetweenSearchAndAResult() {
        launch(.fresh, [Self.namedPictures])
        goTo("Gallery")
        guard bringFirst("gallery-loaded-", "a picture of the collection") != nil else { return XCTFail("no picture") }
        settledLook(window)
        // The Gallery's pictures are easy to tell from paper and words.
        let under = look(window), dark = under.px.indices.filter { under.px[$0] < 150 }
        XCTAssertGreaterThan(dark.count, 1000, "the Gallery has pictures in sight")
        searchInFull(for: "toddler")
        let row = found("search-row")
        appears(row, "a result")
        let film = watching(after: 2) { tap(row, "a result") }
        articleShown("the article of the result")
        let alike = film.map { shot -> Double in
            let px = look(window, in: shot).px
            return px.count == under.px.count ? Double(dark.filter { abs(Int(px[$0]) - Int(under.px[$0])) < 30 }.count) / Double(dark.count) : 0
        }
        say("like the Gallery, in \(film.count) pictures: \(alike.map { Int($0 * 100) })")
        XCTAssertLessThan(alike.max() ?? 1, 0.6, "the Gallery shows between Search and the article")
    }

    /// While a picture's large file is on its way its small copy stands in its place, as dark as the picture will be and with no white film over it.
    func testAPictureIsThereBeforeItsLargeFile() {
        launch(.fresh, [Self.namedPictures, "-uiTestingPicturesSlow"])
        goTo("Gallery")
        guard let tile = bringFirst("gallery-loaded-", "a picture of the collection") else { return }
        settledLook(readable, most: 2)
        func darkness(_ f: CGRect) -> Double { let px = look(f.insetBy(dx: f.width / 10, dy: f.height / 10)).px; return px.reduce(0) { $0 + Double(255 - Int($1)) } / Double(max(1, px.count)) }
        let small = darkness(tile.frame)
        tap(app.buttons[tile.id].firstMatch, "the picture \(tile.label)")
        let picture = any("viewer-picture-" + tile.id.dropFirst("gallery-loaded-".count))
        appears(picture, "the picture's place")
        sleep(2)
        let large = darkness(atRest(picture))
        say("mean darkness of the thumbnail \(small), of the picture two seconds after the tap \(large)")
        XCTAssertGreaterThan(look(picture.frame).ink, 0.3, "the picture is drawn two seconds after the tap")
        XCTAssertEqual(large, small, accuracy: max(8, small * 0.15), "it has the thumbnail's own shades, with no film over it")
    }

    /// Home's cards open one after the other with their motions running, and the screen is black in no picture of the film.
    func testCardsOpenWithoutABlackScreen() {
        launch()
        for essay in [Essay.searchMe, .finch, .camera, .searchMe, .finch] {
            let card = card(essay)
            bring(card, "the card of \(essay.title)")
            let film = watching(after: 2.5) { tap(card, "the card of \(essay.title)") }
            let worst = film.map(black).max() ?? 1
            say("\(essay.title): \(film.count) pictures, the blackest \(worst)")
            XCTAssertLessThan(worst, 0.4, "the screen goes black as the card of \(essay.title) opens")
            appears(readOfCard(essay), "the open card's Read")
        }
        flick()
        flick()
        XCTAssertLessThan(black(XCUIScreen.main.screenshot().image), 0.4, "and is not black after two flicks")
    }
}
