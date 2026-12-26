import Foundation

/// The parts of the app's keep pass (App/Shell/AppModel.swift `planKeeping`) that decide rather than fetch, here so
/// they are tested on every build.
public enum KeepPass {
    /// A gallery Keep promises every visible original. The download queue can be empty offline or in
    /// Low Data Mode, and a picture also kept for a widget or thumbnail may have reason .always.
    public static func galleryComplete(index: ContentIndex, ledger: Ledger, stored: (String) -> Bool,
                                       carries: (URL) -> Bool) -> Bool {
        let count = galleryAvailability(index: index, ledger: ledger, stored: stored, carries: carries)
        return count.available == count.total
    }

    /// A finished pass may have attempted all files and still be missing originals. Count
    /// visible pictures, including bundled originals, without counting their smaller sizes.
    public static func galleryAvailability(index: ContentIndex, ledger: Ledger, stored: (String) -> Bool,
                                           carries: (URL) -> Bool) -> (available: Int, total: Int) {
        var available = 0, total = 0
        for picture in index.pictures where TodaysPicture.isShown(picture, in: index) {
            total += 1
            if let hash = ledger.files[SiteURL.key(picture.file)], stored(hash) {
                available += 1
            } else if carries(picture.file) {
                available += 1
            }
        }
        return (available, total)
    }

    /// The end of a keep pass: deletes what `planned` dropped and forgets what it forgot, but only what a plan made
    /// now, from the ledger and the store as they are at this moment, drops and forgets too. It runs inside the
    /// Fetcher's actor (as one ledger change), so no page can be stored or marked opened between the check and the
    /// delete: an essay the reader opened or stored after the pass planned stays on the device (hunt SAN-1).
    /// A visible original with no smaller size of its own stays as its thumbnail (sitting 3).
    public static func finish(_ planned: KeepPlan, index: ContentIndex, alwaysExtra: [URL], fetcher: Fetcher,
                              store: FileStore) async {
        guard !planned.drop.isEmpty || !planned.forget.isEmpty else { return }
        await fetcher.updateLedger { l in
            let now = OfflinePolicy.plan(index: index, ledger: l, stored: store.allHashes(), alwaysExtra: alwaysExtra)
            let standIns = Set(index.pictures.filter {
                $0.sizes.isEmpty && TodaysPicture.isShown($0, in: index)
            }.compactMap { l.files[SiteURL.key($0.file)] })
            for h in planned.drop.intersection(now.drop).subtracting(standIns) { store.remove(h) }
            for id in planned.forget.intersection(now.forget) { l.opened.removeValue(forKey: id) }
        }
    }

    /// Whether a file the pass could not fetch leaves its Keep set incomplete (Settings then offers Keep again). A
    /// file the index does not list (no hash) that was only learnt from a page, and that the site answers 404 or 410
    /// for, will never arrive: counting it would offer Keep for ever (hunt live-site-2: `a.png` read from an
    /// `@supports` test, `attr, suffix` from a script).
    public static func leavesIncomplete(_ error: Error, want: Want, learnt: Set<String>) -> Bool {
        guard want.hash == nil, learnt.contains(SiteURL.key(want.url)) else { return true }
        if let n = error as? NetError, case .status(let s) = n, s == 404 || s == 410 { return false }
        return true
    }

    /// So many failures one after the other say that the site is in trouble, and the pass stops asking.
    public static let failuresThatEndAPass = 5

    /// How many seconds to wait before a pass that left something out is run again: a quarter of a minute at first, twice as
    /// long each time, and never more than a quarter of an hour.
    public static func pause(afterMisses n: Int) -> Double { min(900, 15 * pow(2, Double(min(max(0, n), 10)))) }

    /// Every address the ledger learnt from a stored page or style sheet, by address key.
    public static func learnt(_ ledger: Ledger) -> Set<String> {
        Set(ledger.assets.values.flatMap { $0 }.map(SiteURL.key))
    }

    /// The files kept for the widget's next pictures: the small copy, and the original as well only where the small
    /// copy is known to be missing on the site (hunt live-site-4: every small copy is live, and keeping seven
    /// originals besides cost some 3 MB at all times). A picture with no small size is its own small copy.
    public static func widgetFiles(_ pictures: [Picture], missing: Set<URL>) -> [URL] {
        pictures.flatMap { p -> [URL] in
            p.smallFile != p.file && missing.contains(p.smallFile) ? [p.smallFile, p.file] : [p.smallFile]
        }
    }
}
