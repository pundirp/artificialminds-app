import XCTest
import UIKit

/// The walk after a cold install, and the walks that are filmed. Both read the site from a server on this Mac's 127.0.0.1.
@MainActor
final class V2WalkTests: V2Base {
    private func args(_ port: String, _ extra: [String] = []) throws -> [String] {
        guard let p = env[port] else { throw XCTSkip("no server") }
        return ["-uiTesting", "-uiTestingSiteAt", p] + extra
    }
    private func mark(_ n: String) { print(String(format: "V2-MARK %@ %.2f", n, Date().timeIntervalSince1970)) }

    /// The job removes the app first, so this is the first launch of a new install: the introduction shows.
    func testColdWalk() throws {
        let t0 = Date()
        app.launchArguments = try args("AM_V2_PORT")
        app.launch()
        shot("walk-00-launch")
        check(tab("Home").waitForExistence(timeout: 30), "Home comes"); sleep(3)
        shot("walk-01-home"); buttons("first Home")
        for k in 2...5 { scroll(0.55, x: isPad ? 0.2 : 0.5); shot("walk-0\(k)-home") }
        homeLogo.tap(); sleep(2); shot("walk-06-home-top")
        if app.buttons["intro-close"].firstMatch.exists { app.buttons["intro-close"].firstMatch.tap(); sleep(1); shot("walk-07-intro-closed") }
        openCard(1); shot("walk-08-card1")
        tab("Latest").tap(); sleep(2); shot("walk-10-latest")
        for k in 1...2 { scroll(0.6); shot("walk-1\(k)-latest") }
        tab("Gallery").tap(); sleep(2); shot("walk-20-gallery")
        for k in 1...3 { scroll(0.6); shot("walk-2\(k)-gallery") }
        app.swipeUp(velocity: .fast); app.swipeUp(velocity: .fast); usleep(300_000); shot("walk-24-gallery-fast")
        let tiles = app.buttons.allElementsBoundByIndex.filter { $0.isHittable && $0.frame.minY > 120 && $0.frame.maxY < W.height - 90 && $0.frame.width > 60 }
        if let t = tiles.first { t.tap(); sleep(2); shot("walk-25-viewer"); if any("viewer-about").exists { any("viewer-about").tap(); sleep(1); shot("walk-26-viewer-note") }
            if any("viewer-close").exists { any("viewer-close").tap(); sleep(1); shot("walk-27-gallery-again") } }
        tab("Experiments").tap(); sleep(2); shot("walk-30-experiments"); scroll(0.6); shot("walk-31-experiments")
        app.buttons["Menu"].firstMatch.tap(); sleep(2); shot("walk-40-menu"); scroll(0.5); shot("walk-41-menu")
        app.buttons["Settings"].firstMatch.tap(); sleep(2); shot("walk-42-settings"); scroll(0.5); shot("walk-43-settings")
        app.terminate(); sleep(1)
        // Three articles, from Home, read in steps.
        app.launchArguments = try args("AM_V2_PORT", ["-introDismissed", "YES"])
        app.launch(); _ = tab("Home").waitForExistence(timeout: 30); sleep(2)
        for n in [2, 7, 11] {
            openCard(n); shot("walk-a\(n)-card")
            any("open-card-line").tap()
            guard pageUp("walk, card \(n)") else { continue }
            shot("walk-a\(n)-0")
            for k in 1...6 { scroll(0.6); scroll(0.6); shot("walk-a\(n)-\(k)") }
            if app.buttons["Contents"].firstMatch.exists && !isPad {
                app.buttons["Contents"].firstMatch.tap(); sleep(1); shot("walk-a\(n)-contents")
                drag(W.midX, 60, W.midX, W.height * 0.9, hold: 0); sleep(1)
                if any("contents-heading").exists { app.buttons["Close"].firstMatch.tap(); sleep(1) }
            }
            check(logo.isHittable, "walk: the logo is there after article \(n)")
            logo.tap(); homeNow("walk-a\(n)-home")
        }
        say("the walk took \(Int(Date().timeIntervalSince(t0))) s")
    }

    private func film(_ extra: [String]) throws {
        app.launchArguments = try args("AM_V2_SLOW", ["-uiTestingForgetPlace", "-latestLastVisit", "", "-introDismissed", "YES"] + extra)
        mark("launch"); app.launch()
        check(tab("Home").waitForExistence(timeout: 40), "Home comes")
        mark("home"); sleep(6); shot("film-home")
        scroll(0.5, x: isPad ? 0.2 : 0.5); mark("home-scrolled"); sleep(4)
        tab("Latest").tap(); mark("latest"); usleep(700_000); shot("film-latest-early"); sleep(4); shot("film-latest-late")
        tab("Experiments").tap(); mark("experiments"); usleep(700_000); shot("film-experiments-early"); sleep(4)
        tab("Gallery").tap(); mark("gallery"); usleep(700_000); shot("film-gallery-early"); sleep(4); shot("film-gallery-late")
        app.buttons["gallery-today"].firstMatch.tap(); mark("viewer"); usleep(700_000); shot("film-viewer-early"); sleep(5); shot("film-viewer-late")
        let back = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Picture '")).element(boundBy: 0)
        back.tap(); mark("viewer-arrow"); usleep(700_000); shot("film-arrow-early"); sleep(5)
        app.buttons["Close"].firstMatch.tap(); sleep(2)
        app.buttons["Menu"].firstMatch.tap(); mark("menu"); usleep(700_000); shot("film-menu-early"); sleep(4); shot("film-menu-late")
        app.buttons["tile-3"].firstMatch.tap(); mark("article"); usleep(900_000); shot("film-article-early"); sleep(9); shot("film-article-late")
        mark("end")
    }
    /// Nothing in the app's bundle or on the device, every picture 2.5 s late.
    func testFilmEmpty() throws { try film(["-uiTestingFirstLaunch"]) }
    /// The app as shipped, first launch.
    func testFilmShipped() throws { try film(["-uiTestingFreshFolder"]) }

    /// The opening of cards, of tiles in the grid, and of articles (three times), as shipped.
    func testFilmOpenings() throws {
        app.launchArguments = try args("AM_V2_SLOW", ["-uiTestingForgetPlace", "-latestLastVisit", "", "-introDismissed", "YES", "-uiTestingFreshFolder"])
        mark("launch"); app.launch(); _ = tab("Home").waitForExistence(timeout: 40); sleep(3)
        for n in [2, 3, 6] { any("band-\(n)").tap(); mark("card\(n)"); sleep(3) }
        any("open-card-line").tap(); mark("article"); sleep(5); logo.tap(); mark("logo"); sleep(3)
        app.buttons["Menu"].firstMatch.tap(); sleep(2); app.buttons["tile-4"].firstMatch.tap(); mark("article2"); sleep(6); logo.tap(); sleep(3)
        tab("Gallery").tap(); sleep(2); scroll(0.6); sleep(1)
        let tile = app.buttons.allElementsBoundByIndex.first { $0.isHittable && $0.frame.minY > 150 && $0.frame.maxY < W.height - 90 && $0.frame.width > 60 }
        tile?.tap(); mark("tile"); sleep(4); mark("end")
    }

    /// Each experiment opened from its tab, twice.
    func testFilmExperiments() throws {
        app.launchArguments = try args("AM_V2_SLOW", ["-uiTestingForgetPlace", "-latestLastVisit", "", "-introDismissed", "YES", "-uiTestingFreshFolder"])
        mark("launch"); app.launch(); _ = tab("Home").waitForExistence(timeout: 40); sleep(3)
        tab("Experiments").tap(); sleep(2)
        for name in ["The Mirror Search", "Human or Machine?", "The Grammar Trap", "The Stitched Movie", "Where the Light Begins"] {
            let row = button(name); _ = reach(row); row.tap(); mark("exp-" + name.replacingOccurrences(of: " ", with: "-")); sleep(4)
            shot("exp-" + name); app.buttons["Close"].firstMatch.tap(); sleep(1)
        }
        mark("end")
    }
}
