/// Whether something without a name lies over a thing at its list's end. The list is moved and goes back, and four pictures of
/// the same part of the screen are laid over each other: two at rest, one while it is moved, and one when it is back. A picture is
/// a list of lines, a line a list of shades.
///
/// This file asks for nothing of Apple's, so the unit tests run it on Linux with every push: CoverCheckTests in
/// AMCore/Tests/AMCoreTests, where a link leads here.
struct CoverCheck {
    /// Lines on which something stood still while the list moved.
    private(set) var still = 0
    /// Lines that could be compared.
    private(set) var seen = 0
    /// Those of them whose part of the list moves by itself, such as a playing picture.
    private(set) var alive = 0

    /// `top` and `foot`: the lines between which the thing stands at rest. `by`: how many lines the list was moved, down or up.
    init(rest: [[ArraySlice<UInt8>]], moved: [ArraySlice<UInt8>], top: Int, foot: Int, by: Int) {
        guard let first = rest.first else { return }
        /// Whether a line is the same line in another picture, or the one beside it: a list can come to rest half a point off.
        func same(_ line: ArraySlice<UInt8>, _ other: [ArraySlice<UInt8>], at y: Int) -> Bool {
            (y - 1...y + 1).contains { other.indices.contains($0) && Self.differ(line, other[$0]) <= 0.04 }
        }
        func isAtRest(_ y: Int) -> Bool { rest.dropFirst().allSatisfy { same(first[y], $0, at: y) } }
        let start = max(0, top)
        for y in start..<max(start, min(foot, moved.count)) {
            let was = y - by                                    // the same part of the list, before it moved
            guard first.indices.contains(was - 1), first.indices.contains(was + 1), first.indices.contains(y) else { continue }
            seen += 1
            if isAtRest(was) {
                if !same(moved[y], first, at: was) { still += 1 }
            } else {
                // It moves by itself, so it looks other each time. What lies over it does not: the line is the one that was here before.
                alive += 1
                if isAtRest(y), same(moved[y], first, at: y) { still += 1 }
            }
        }
    }

    /// The share of points that are another shade in the other line.
    static func differ(_ a: ArraySlice<UInt8>, _ b: ArraySlice<UInt8>) -> Double {
        guard a.count == b.count, !a.isEmpty else { return 1 }
        return Double(zip(a, b).filter { abs(Int($0) - Int($1)) > 20 }.count) / Double(a.count)
    }
}
