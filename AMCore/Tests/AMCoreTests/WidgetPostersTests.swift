import XCTest
@testable import AMCore

/// The Still Point widget: where the words and the picture stand on a widget of any size, and the posters in this repository.
final class WidgetPostersTests: XCTestCase {
    static let folder = StarterTests.starter.deletingLastPathComponent().appendingPathComponent("WidgetPosters")

    private func posters() throws -> WidgetPosters {
        try JSONDecoder().decode(WidgetPosters.self, from: Data(contentsOf: Self.folder.appendingPathComponent("posters.json")))
    }

    /// Widgets of iPhone SE, iPad mini, iPhone Duo, two iPhones and the largest iPad, in points. `limit`: the largest picture in
    /// pixels that the system takes there, as its own log named it (simulators with iOS 27.3, 24 December 2026). One picture over
    /// it, and the whole widget stays empty, on all its days.
    static let widgets: [(kind: WidgetPosters.Kind, w: Double, h: Double, limit: Double?)] = [
        (.small, 141, 141, 349_905.6), (.small, 146, 146, 375_161.6), (.small, 158, 158, nil), (.small, 170, 170, nil),
        (.medium, 305.5, 141, 758_128.8), (.medium, 319, 146, 819_702.4), (.medium, 334, 158, nil), (.medium, 350, 163, nil), (.medium, 364, 170, nil),
        (.large, 305.5, 305.5, 1_642_612.4), (.large, 319, 318, nil), (.large, 334, 354, nil), (.large, 349, 370, nil), (.large, 364, 382, nil),
        (.wide, 634.5, 305.5, nil), (.wide, 715, 338, nil), (.wide, 795, 378, nil), (.wide, 860, 411, nil),
    ]

    private struct Vectors: Decodable {
        struct Row: Decodable { let kind: String; let size: [Double]; let poster: WidgetPosters.Poster; let line: Double; let want: [Double] }
        let design: WidgetPosters.Designs
        let want_order: [String]
        let rows: [Row]
    }

    /// The rule gives what the designer's own tool gives: tools/phone.py, on posters of every corner and every held edge, at the
    /// smallest and the largest widgets and at two of another shape, and on titles that have too little room.
    func testTheLayoutIsTheDesignersOwn() throws {
        let v = Fixture.json("poster-vectors.json", as: Vectors.self)
        XCTAssertGreaterThanOrEqual(v.rows.count, 100)
        var shrunk = 0
        for r in v.rows {
            let kind = try XCTUnwrap(WidgetPosters.Kind(rawValue: r.kind))
            let l = PosterLayout(r.poster, design: v.design[kind], widgetWidth: r.size[0], widgetHeight: r.size[1], lineWidth: r.line)
            let got = [l.scale, l.border, l.width, l.height, l.picture.x, l.picture.y, l.picture.width, l.picture.height,
                       l.label.x, l.label.y, l.label.width, l.label.height, l.titleSize, l.titleLine, l.stillPointSize, l.stillPointLine]
            XCTAssertEqual(r.want.count, got.count)
            for (i, name) in v.want_order.enumerated() where abs(got[i] - r.want[i]) > 0.001 {
                XCTFail("\(r.poster.file) at \(r.size): \(name) is \(got[i]), the design has \(r.want[i])")
            }
            if l.titleSize < max(11, r.poster.titleSize * l.scale) - 0.001 { shrunk += 1 }
        }
        XCTAssertGreaterThanOrEqual(shrunk, 4, "titles that have to shrink are among them")
    }

    /// The posters of this repository: on every widget the picture covers the poster and is not drawn out of shape, and no label
    /// reaches the poster's edge. `width` is the width of the widest line, as the designer measured it.
    func testEveryLabelStandsOnItsPosterInEveryWidget() throws {
        let p = try posters()
        XCTAssertGreaterThanOrEqual(p.pictures.count, 99)
        for (id, entry) in p.pictures {
            for box in Self.widgets {
                let poster = entry[box.kind], d = p.design[box.kind], name = "\(id), \(box.kind) at \(box.w) x \(box.h)"
                let l = PosterLayout(poster, design: d, widgetWidth: box.w, widgetHeight: box.h, lineWidth: poster.width / poster.titleSize)
                XCTAssertTrue(l.picture.x <= 0.001 && l.picture.y <= 0.001 && l.picture.x + l.picture.width >= l.width - 0.001
                              && l.picture.y + l.picture.height >= l.height - 0.001, "\(name): the picture covers the poster")
                XCTAssertEqual(l.picture.width / l.picture.height, d.poster[0] / d.poster[1], accuracy: 0.0001, name)
                let longest = poster.width / poster.titleSize * l.titleSize
                let left = poster.align == "center" ? l.label.x + (l.label.width - longest) / 2 : l.label.x
                XCTAssertTrue(left >= 3 && left + longest <= l.width - 3 && l.label.y >= 3 && l.label.y + l.label.height <= l.height - 3,
                              "\(name): the label \(l.label) is on the poster \(l.width) x \(l.height)")
                XCTAssertEqual(poster.lines.joined(separator: " "), entry.title, "\(name): the lines are the title")
            }
        }
    }

    /// No poster is larger than the system takes in any widget, and all the days that are handed over at once fit in memory: the
    /// system ends a widget that needs more than 30 MB.
    func testThePostersAreNoLargerThanTheSystemTakes() throws {
        for (id, entry) in try posters().pictures {
            for box in Self.widgets {
                let file = entry[box.kind].file
                let size = try XCTUnwrap(BundledDataTests.jpegSize(Data(contentsOf: Self.folder.appendingPathComponent(file))), file)
                let pixels = Double(size.0 * size.1)
                // The limit is 2.2 times the widget's own area on a screen of two pixels to the point, times two.
                XCTAssertLessThan(pixels, box.limit ?? box.w * box.h * 4 * 4.4, "\(id) in the \(box.kind) widget of \(box.w) x \(box.h)")
                XCTAssertLessThan(pixels * 4 * Double(box.kind.days), 15_000_000, "\(file), for \(box.kind.days) days")
            }
        }
    }
}
