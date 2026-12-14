#if targetEnvironment(macCatalyst)
import SwiftUI
import AMCore

/// The Mac's menu bar (Mac Catalyst only: the iPhone and the iPad get no commands from the app, so their keyboard
/// shortcuts and iPadOS's menu bar stay as they were).
///
/// Every item goes through the model's own routes (`AppModel.go`, `openSearch`, `openSettings`), so a menu does what
/// the same tap does: a sheet goes first, the reader or a picture closes, then the screen comes.
///
/// Shortcuts, checked against the app's own keys (App/Support/KeyCatcher.swift: Escape, the arrows, Space, Shift-Space,
/// Page Up and Down, Command-[ in the reader): Command-1 to 4 (the tabs), Command-F (Search), Command-R (Refresh),
/// Command-plus, Command-minus and Command-0 (text size), Command-comma (Settings). None of them is the reader's.
///
/// Words: "Go", "Refresh" and "Actual Size" are Draft words, for the owner's approval (the Mac's usual menu words).
/// "Larger" and "Smaller" are the reader's draft words. The rest are the app's own (`Words`).
struct MacCommands: Commands {
    /// Observable: the items' enabled states follow it. UNCHECKED (Mac): that a Commands body is re-evaluated when an
    /// @Observable it reads changes, as a View's is.
    let model: AppModel

    var body: some Commands {
        // One window (UIApplicationSupportsMultipleScenes is false): File has no New Window.
        CommandGroup(replacing: .newItem) { }

        // The app menu's Settings…, where a Mac keeps it, with the Mac's Command-comma. (On the iPad Command-comma is the
        // system's and opened the Settings app, FIX-SHELL B-19; on the Mac it is the app's.)
        CommandGroup(replacing: .appSettings) {
            Button(Words.settings + "…") { model.openSettings() }
                .keyboardShortcut(",", modifiers: .command)
                .disabled(!model.isReady)
        }

        // Edit: the app's Search in the place of the system's Find, with Command-F, as on the iPad (B-19). The system's
        // Find would only search inside a page, and its Command-F would clash with Search.
        // UNCHECKED (Mac): that `.textEditing` is the group holding Find on Mac Catalyst (it is on macOS). If Find stays,
        // Edit shows two Command-F items; then remove the system's Find group with UIMenuBuilder instead.
        CommandGroup(replacing: .textEditing) {
            Button(Words.search + "…") { model.openSearch() }
                .keyboardShortcut("f", modifiers: .command)
                .disabled(!model.isReady)
        }

        // Nothing in the app is formatted by the reader: no Font or Text items in a Format menu.
        CommandGroup(replacing: .textFormatting) { }

        // View: the window has no toolbar (MacWindow), so Show Toolbar and Customize Toolbar go; in their place Refresh
        // (Home's pull to refresh has no mouse gesture) and the text size (the Aa step of Settings and the reader).
        CommandGroup(replacing: .toolbar) {
            Button("Refresh") { Task { await model.refresh(force: true) } }   // Draft words.
                .keyboardShortcut("r", modifiers: .command)
                .disabled(!model.isReady || !model.online)
            Divider()
            Button("Larger") { model.stepText(1) }                              // Draft words (the reader's).
                // UNCHECKED (Mac): that Command-= (the unshifted key) also answers, as in other Mac apps.
                .keyboardShortcut("+", modifiers: .command)
                .disabled(!model.canMakeTextLarger)
            Button("Smaller") { model.stepText(-1) }                            // Draft words (the reader's).
                .keyboardShortcut("-", modifiers: .command)
                .disabled(!model.canMakeTextSmaller)
            Button("Actual Size") { model.resetTextStep() }                     // Draft words.
                .keyboardShortcut("0", modifiers: .command)
                .disabled(!model.canMakeTextSmaller)
            Divider()
        }

        // Go: the four tabs, in the bar's order, Command-1 to Command-4.
        CommandMenu("Go") {                                                     // Draft words.
            ForEach(Array(AppTab.allCases.enumerated()), id: \.element) { i, tab in
                Button(tab.title) { model.go(tab.route) }
                    .keyboardShortcut(KeyEquivalent(Character(String(i + 1))), modifiers: .command)
                    .disabled(!model.isReady)
            }
        }

        // Help: the website's pages the app already links to from Settings (Send a message, the privacy policy), not
        // the system's empty "Help isn't available" item.
        CommandGroup(replacing: .help) {
            Button(Words.sendMessage) { model.sendMessage() }
            Button(Words.privacyPolicy) { model.open(AppModel.privacyURL) }
                .disabled(!model.isReady)
        }
    }
}
#endif
