import SwiftUI
import UIKit

/// What VoiceOver says by itself when something changed that a reader who cannot see would miss.
@MainActor @Observable
final class Spoken {
    static let shared = Spoken()
    /// UI tests only: a simulator does not speak, so a test reads here what was handed to VoiceOver, each with its number.
    private(set) var lines: [String] = []
    @ObservationIgnored private var waiting: Task<Void, Never>?

    /// Said after what VoiceOver is saying now, such as the last letter typed. Nothing is said for an empty text.
    func say(_ text: String) {
        guard !text.isEmpty else { return }
        UIAccessibility.post(notification: .announcement,
                             argument: NSAttributedString(string: text, attributes: [.accessibilitySpeechQueueAnnouncement: true]))
        if AppModel.uiTesting { lines.append("\(lines.count + 1) \(text)") }
    }

    /// The viewer went: a title that still waits is not said over the Gallery.
    func pictureClosed() { waiting?.cancel() }

    /// The new picture's title, half a second after the last change: a tap's own sound and the slide are over then, and
    /// a reader who goes on quickly hears the last title alone.
    func pictureChanged(to title: String) {
        waiting?.cancel()
        waiting = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled else { return }
            // VoiceOver stands on a control that says its own new value, such as the line's grip: not twice.
            if let on = UIAccessibility.focusedElement(using: .notificationVoiceOver) as? NSObject,
               on.accessibilityTraits.contains(.adjustable) { return }
            say(title)
        }
    }
}

/// UI tests only: the last lines handed to VoiceOver, as a hidden label over the screen that says them.
struct SpokenTrace: ViewModifier {
    func body(content: Content) -> some View {
        content.overlay(alignment: .topLeading) {
            if AppModel.uiTesting {
                Text(Spoken.shared.lines.suffix(8).joined(separator: "\n"))
                    .font(.system(size: 1)).opacity(0.01).allowsHitTesting(false)
                    .accessibilityIdentifier("spoken-trace")
            }
        }
    }
}
