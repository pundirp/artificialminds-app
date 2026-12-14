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
/// Page Up and Down, Command-[ in the reader): Command-1 to 4 (the tabs) and Command-F (Search) in Go, Command-R (Refresh),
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

        // Go: the four tabs, in the bar's order, Command-1 to Command-4, then the app's Search with Command-F, as on the
        // iPad (B-19). Search stood in Edit in place of the system's Find, but CI's accessibility dump (run 49235745828)
        // showed that `CommandGroup(replacing: .textEditing)` neither added it nor removed Find on Mac Catalyst. The
        // system's Find goes in MacAppDelegate (App/Mac/MacAppDelegate.swift), so Command-F has one item.
        CommandMenu("Go") {                                                     // Draft words.
            ForEach(Array(AppTab.allCases.enumerated()), id: \.element) { i, tab in
                Button(tab.title) { choose(tab) }
                    .keyboardShortcut(KeyEquivalent(Character(String(i + 1))), modifiers: .command)
                    .disabled(!model.isReady)
            }
            Divider()
            Button(Words.search + "…") { model.openSearch() }
                .keyboardShortcut("f", modifiers: .command)
                .disabled(!model.isReady)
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

#if targetEnvironment(macCatalyst)
extension MacCommands {
    /// A Go item for the tab already shown, with nothing over it, takes that tab back to its top, as a second tap on
    /// the iPad's tab does (blind A09). The sidebar sends no second press for the row already chosen, so the Go menu
    /// and its Command-1 to Command-4 are the Mac's way back to the top.
    func choose(_ tab: AppTab) {
        let covered = !model.readerPath.isEmpty || model.presentedExperiment != nil || model.presentedPicture != nil
        if model.tab == tab && !covered && !model.showSearch && !model.showSettings {
            model.backToTop = BackToTop(tab: tab, count: model.backToTop.count + 1)
        } else {
            model.go(tab.route)
        }
    }
}
#endif
