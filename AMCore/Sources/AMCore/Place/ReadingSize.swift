/// The size of the reading text. The app keeps a step, which multiplies the system's own text size, so a reader who
/// has chosen nothing follows the system. Settings offers four sizes of the page itself. Choosing one keeps the step
/// that gives that size at the system size of the moment, so all four do what they say at every system size.
public enum ReadingSize {
    /// The page's text, as shares of its own size.
    public static let offered = [1.0, 1.1, 1.2, 1.35]
    public static let largest = 1.35

    /// What the page is drawn at: never under its own size, never over its ceiling.
    public static func factor(step: Double, scale: Double, ceiling: Double = largest) -> Double {
        max(1, min(max(1, ceiling), step * scale))
    }

    public static func step(for size: Double, scale: Double) -> Double {
        kept(min(largest, max(1, size)) / max(scale, 0.01))
    }

    /// The offered size nearest to what the page is drawn at.
    public static func selected(step: Double, scale: Double) -> Double {
        let now = factor(step: step, scale: scale)
        return offered.min { abs($0 - now) < abs($1 - now) } ?? 1
    }

    /// A step read back from the device: 0 is none kept. The system's text runs from 0.82 to 3.1 times its usual size.
    public static func kept(_ step: Double) -> Double {
        guard step.isFinite, step > 0 else { return 1 }
        return min(1.7, max(0.3, step))
    }
}
