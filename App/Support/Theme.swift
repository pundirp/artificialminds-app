import SwiftUI
import UIKit
import AMCore

/// The design kit's tokens (mock app.css), drawn natively. Light only, one red.
enum Theme {
    static let paper = Color(hex: Palette.paper)
    static let ink = Color(hex: Palette.ink)
    static let inkSoft = Color(hex: Palette.inkSoft)
    static let grey = Color(hex: Palette.grey)
    static let hair = Color(hex: Palette.hair)
    static let tint = Color(hex: Palette.tint)
    static let red = Color(hex: Palette.red)

    /// The house serif: Iowan Old Style ships with iOS. Sizes follow Dynamic Type from the given style.
    /// With Bold Text on, the house serif takes its Bold face (Iowan Old Style has Roman, Italic, Bold and Bold Italic)
    /// and the sans its next weight up, as system text does (blind A27).
    static func serif(_ size: CGFloat, relativeTo style: Font.TextStyle = .body) -> Font {
        let f = Font.custom("Iowan Old Style", size: size, relativeTo: style)
        return UIAccessibility.isBoldTextEnabled ? f.bold() : f
    }
    /// The system sans at the text style nearest `size`, so it follows the reader's text size (App Review audit,
    /// item 9: fixed sizes did not grow). The default sizes of the styles are the mock's sizes.
    static func sans(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        let style: Font.TextStyle = size <= 13 ? .footnote : size <= 15 ? .subheadline : size <= 16 ? .callout
            : size <= 17 ? .body : size <= 20 ? .title3 : .title2
        guard UIAccessibility.isBoldTextEnabled else { return .system(style, weight: weight) }
        let heavier: Font.Weight = weight == .regular ? .semibold : weight == .semibold ? .bold : .heavy
        return .system(style, weight: heavier)
    }

    /// The animation of every opening and closing on Home: 700 ms, cubic-bezier(.4, 0, .2, 1).
    static func change(_ duration: Double = Motion.openClose) -> Animation {
        .timingCurve(Motion.curve.0, Motion.curve.1, Motion.curve.2, Motion.curve.3, duration: duration)
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xff) / 255, green: Double((hex >> 8) & 0xff) / 255,
                  blue: Double(hex & 0xff) / 255, opacity: 1)
    }

    /// "#adafa7" from the index; nil when unreadable.
    init?(css: String?) {
        guard var s = css?.trimmingCharacters(in: .whitespaces), s.hasPrefix("#") else { return nil }
        s.removeFirst()
        if s.count == 3 { s = s.map { "\($0)\($0)" }.joined() }
        guard s.count == 6, let v = UInt32(s, radix: 16) else { return nil }
        self.init(hex: v)
    }
}

/// The small-capitals label used over lists ("december 2026", "from the essay").
struct SmallCapsLabel: View {
    var text: String
    var color: Color = Theme.grey
    var body: some View {
        Text(text.lowercased())
            .font(Theme.serif(15, relativeTo: .footnote).lowercaseSmallCaps())
            .tracking(0.9)
            .foregroundStyle(color)
    }
}

/// The black pill: Read, Open the gallery, Try again.
struct PillButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.sans(16, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 22)
            .frame(minWidth: 96, minHeight: 44)
            .background(Capsule().fill(Theme.ink.opacity(configuration.isPressed ? 0.8 : 1)))
    }
}

/// "No connection. What is kept still opens." at the top of every tab while offline.
struct OfflineLine: View {
    @Environment(\.settingsDestination) private var destination
    @Environment(AppModel.self) private var model
    var body: some View {
        // The mock: the line, centred, with "Keep for offline" under it, which opens Settings (sitting 7).
        VStack(spacing: 2) {
            Text(Words.offlineLine)
                .font(Theme.sans(15))
                .foregroundStyle(Theme.inkSoft)
                .accessibilityIdentifier("offline-line")
            // With everything kept there is nothing to offer: the line stands alone.
            if !model.everythingKept {
                Button {
                    destination.wrappedValue = .offline
                    model.showSettings = true
                } label: {
                    Text(Words.keepForOffline).font(Theme.sans(15)).underline()
                        .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                }.foregroundStyle(Theme.ink).buttonStyle(.plain)
                    .accessibilityIdentifier("offline-keep")
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Layout.side)
        .padding(.top, 8)
        .padding(.bottom, model.everythingKept ? 8 : 2)
        // Its grey runs on under the Duo's rail of tabs. The opening's white does not lie there, so the grey waits for its end.
        .background(Theme.tint, ignoresSafeAreaEdges: Opening.shared.plays ? [] : .all)
    }
}
