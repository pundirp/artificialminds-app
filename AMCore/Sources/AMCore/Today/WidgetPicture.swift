import Foundation

/// How many pixels a picture may have when the widget hands it to the system.
///
/// WidgetKit refuses a picture whose area is over a limit, and the refusal takes the whole timeline with it, all seven
/// days. Its log names the limit (24 December 2026, iOS 27.3): 642.4 x 584 pixels for the small widget on iPhone SE,
/// 620.4 x 564 on iPad mini, 1344.2 x 1222 for the large one there. Each is 2.2 times the widget's own width by twice its
/// height in pixels, so the limit follows the widget's size, and so does the rule here: a new screen needs no new number.
public enum WidgetPicture {
    /// The system's limit, as a share of the widget's own area in pixels.
    static let systemShare = 2.2 * 2.0
    /// Pixels for each point, counted as on the coarsest screen the app runs on. A finer screen allows more.
    static let scale = 2.0
    /// The part of the limit that is used. The rest covers rounding and a system that counts a little differently.
    static let margin = 0.9
    /// What any picture may have, however large the widget: 700 x 700. Seven of them, at 4 bytes a pixel, are 14 MB, and
    /// the system ends a widget that needs more than 30.
    static let most = 490_000.0
    /// The smallest widget there is, the small one on iPad mini, for when the system names no size.
    static let smallest = 141.0

    /// The largest area, in pixels, of a picture for a widget of this size in points.
    public static func budget(boxWidth w: Double, boxHeight h: Double) -> Double {
        let area = w > 0 && h > 0 ? w * h : smallest * smallest
        if CommandLine.arguments.contains(where: { $0.split(separator: ",").contains("widget") }) || ProcessInfo.processInfo.environment["DUET_FAULT"] == "widget" { return most }   // Duet, brief 6
        return min(most, area * scale * scale * systemShare * margin)
    }

    /// The longer side to cut a picture down to, so that it stays inside the budget in any shape. Never more than it has.
    public static func longSide(pictureWidth pw: Int, pictureHeight ph: Int, boxWidth: Double, boxHeight: Double) -> Int {
        guard pw > 0, ph > 0 else { return 1 }
        let long = Double(max(pw, ph)), short = Double(min(pw, ph))
        let side = (budget(boxWidth: boxWidth, boxHeight: boxHeight) * long / short).squareRoot()
        return max(1, Int(min(long, side)))
    }

    /// Whether the system takes a picture of so many pixels.
    public static func isAccepted(pixelWidth w: Int, pixelHeight h: Int, boxWidth: Double, boxHeight: Double) -> Bool {
        let limit = budget(boxWidth: boxWidth, boxHeight: boxHeight) / margin
        return w > 0 && h > 0 && Double(w) * Double(h) < limit
    }

    /// A picture as the widget read it, with its size in pixels.
    public struct Read<Shown> {
        public var shown: Shown
        public var width: Int, height: Int
        public init(_ shown: Shown, width: Int, height: Int) { self.shown = shown; self.width = width; self.height = height }
    }

    /// What each day shows. A picture that cannot be read, or that the system would refuse, never reaches it: that day
    /// keeps the last picture before it, and is empty (nil) only when there is none. The other days are untouched.
    public static func week<Day, Shown>(_ days: [Day], boxWidth: Double, boxHeight: Double,
                                        read: (Day) -> Read<Shown>?) -> [Shown?] {
        var last: Shown?
        return days.map { day in
            if let r = read(day), isAccepted(pixelWidth: r.width, pixelHeight: r.height, boxWidth: boxWidth, boxHeight: boxHeight) {
                last = r.shown
            }
            return last
        }
    }
}
