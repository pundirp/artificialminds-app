import SwiftUI
import AMCore

/// The app's own button with words: Astra's Soft Press, white, with the darker line, as Send has on the website (SoftPress has every number). Try
/// again and the message page's Send have it. The buttons of a page are the page's own, and icons, rows and cards have motions of theirs.
///
/// The frame of the button never moves: the painted face and the words in it do. A place may ask for another height, and all else follows it.
struct SoftPressStyle: ButtonStyle {
    var height: CGFloat = 44
    func makeBody(configuration: Configuration) -> some View { SoftFace(label: configuration.label, down: configuration.isPressed, height: height) }
}

private struct SoftFace<Label: View>: View {
    var label: Label
    var down: Bool
    var height: CGFloat
    @Environment(\.isEnabled) private var enabled
    @Environment(\.scenePhase) private var phase
    @State private var press = Press()
    /// A pointer of an iPad's trackpad or mouse rests on it. A finger never sets this.
    @State private var over = false

    var body: some View {
        let shape = SoftPress.Shape(height: height), at = SoftPress.Amount.rest, active = enabled && (over || press.shows)
        label
            .font(Theme.serif(shape.text))
            .foregroundStyle(Color(hex: SoftPress.Colour.words))
            .multilineTextAlignment(.center)
            // Whole points: the system sets a frame on whole pixels, and with a part of one missing the words ended in three dots.
            .padding(.horizontal, shape.side.rounded()).padding(.vertical, shape.ends.rounded())
            .frame(minWidth: 96, minHeight: height)
            .scaleEffect(x: 1 - SoftPress.labelNarrower * at.label, y: 1 - SoftPress.labelLower * at.label)
            .offset(y: shape.rest + shape.dip * at.label)
            .background {
                let face = RoundedRectangle(cornerRadius: shape.corner, style: .circular)
                face.fill(Color(hex: active ? SoftPress.Colour.faceActive : SoftPress.Colour.face))
                    .overlay {
                        face.strokeBorder(Color(hex: active ? SoftPress.Colour.lineActive : SoftPress.Colour.line), lineWidth: SoftPress.line + (active ? SoftPress.lineGains : 0))
                    }
                    .scaleEffect(x: 1 - SoftPress.faceNarrower * at.face, y: 1 - SoftPress.faceLower * at.face, anchor: UnitPoint(x: 0.5, y: SoftPress.pivot))
            }
            .opacity(enabled ? (press.pale ? SoftPress.still : 1) : SoftPress.disabled)
            .contentShape(Rectangle())
            .transaction { $0.animation = nil }
            .onHover { over = $0 }
            .onChange(of: down) { press.finger(down) }
            .onChange(of: phase) { if phase != .active { press.rest(); over = false } }
            .onDisappear { press.rest() }
    }
}

/// How far down a button is, by one clock of its own. The button has acted by the time it comes back, and nothing waits for it. With Reduce Motion
/// it is paler while it is pressed, and does not move.
@Observable @MainActor
private final class Press {
    private(set) var amount = SoftPress.Amount.rest
    /// It has the look of a pressed button: the dark line and the tinted face.
    private(set) var shows = false
    private(set) var pale = false
    @ObservationIgnored private let clock = InkClock()
    @ObservationIgnored private var from = SoftPress.Amount.rest
    @ObservationIgnored private var came: CFTimeInterval = 0

    func finger(_ down: Bool) {
        if InkPlay.still {
            rest()
            pale = down
            shows = down
            return
        }
        pale = false
        if down {
            from = amount
            came = CACurrentMediaTime()
            shows = true
            amount = SoftPress.down(0, from: from)
            clock.run(SoftPress.downTakes / 1000) { [weak self] t in
                guard let self else { return }
                amount = SoftPress.down(t * SoftPress.downTakes, from: from)
            }
        } else if came > 0 {
            let held = (CACurrentMediaTime() - came) * 1000, first = max(0, SoftPress.downTakes - held), all = first + SoftPress.upTakes
            came = 0
            clock.run(all / 1000) { [weak self] t in
                guard let self else { return }
                let ms = t * all
                if ms < first {
                    amount = SoftPress.down(held + ms, from: from)
                } else if let v = SoftPress.up(ms - first) {
                    amount = v
                    shows = v.looksPressed
                } else {
                    rest()
                }
            }
        }
    }

    func rest() {
        clock.stop()
        came = 0
        if amount != .rest { amount = .rest }
        if shows { shows = false }
        if pale { pale = false }
    }
}
