/// The widget's one fitting rule (outside/NOTES.md, decision 1): the picture fills the widget when
/// at least 75% of it stays; otherwise the whole picture is shown on the widget's white, touching
/// it on its long side. The cut is made about the picture's focus point (centre when absent).
public enum WidgetFit: Sendable, Equatable {
    /// Fill, with the visible part's origin as a fraction of the picture (for cropping).
    case fill(visible: Double, originX: Double, originY: Double)
    case whole

    public static let threshold = 0.75

    public static func fit(pictureWidth pw: Double, pictureHeight ph: Double, boxWidth bw: Double, boxHeight bh: Double,
                           focus: Picture.Focus? = nil) -> WidgetFit {
        guard pw > 0, ph > 0, bw > 0, bh > 0 else { return .whole }
        let pa = pw / ph, ba = bw / bh
        let visible = min(pa, ba) / max(pa, ba)
        guard visible >= threshold else { return .whole }
        let fx = focus?.x ?? 0.5, fy = focus?.y ?? 0.5
        if pa > ba {
            // Wider than the box: cut the sides; keep the focus inside, as central as it allows.
            let w = visible
            return .fill(visible: visible, originX: min(1 - w, max(0, fx - w / 2)), originY: 0)
        } else {
            let h = visible
            return .fill(visible: visible, originX: 0, originY: min(1 - h, max(0, fy - h / 2)))
        }
    }
}
