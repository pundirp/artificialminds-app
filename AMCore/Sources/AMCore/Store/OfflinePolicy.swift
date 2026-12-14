import Foundation

/// One file the app wants on the device.
public struct Want: Sendable, Equatable, Hashable {
    public enum Reason: String, Sendable { case always, newest, opened, kept }
    public var url: URL
    /// The hash the index gives, when it gives one.
    public var hash: String?
    public var bytes: Int?
    public var reason: Reason
}

/// What to fetch ahead and what to delete, from the index and the ledger.
public struct KeepPlan: Sendable, Equatable {
    /// Files to fetch now if missing (empty in Low Data Mode or with no connection).
    public var prefetch: [Want]
    /// Every file that may stay; anything else in the store is dropped.
    public var retain: [Want]
    /// Hashes in the store to delete.
    public var drop: Set<String>
    /// Opened pieces forgotten because they went over the cap or were withdrawn.
    public var forget: Set<String>
}

/// The offline store's rules (technical design, section 8; mock README, "Reading with no connection").
///
/// | Set | Kept |
/// | Index, Home pictures, gallery small pictures, search text | Always |
/// | Three newest essays (none over 1.5 MB), every essay opened | Always; oldest opened dropped above 50 MB |
/// | All essays and experiments | After Keep in Settings |
/// | Gallery at full size | After Keep in Settings |
/// | Withdrawn pieces | Never, and removed |
public enum OfflinePolicy {
    public static func plan(index: ContentIndex, ledger: Ledger, stored: Set<String>, alwaysExtra: [URL] = [],
                            lowData: Bool = false, online: Bool = true) -> KeepPlan {
        var wants: [Want] = []
        func add(_ url: URL?, _ hash: String?, _ bytes: Int?, _ reason: Want.Reason) {
            guard let url else { return }
            wants.append(Want(url: url, hash: hash, bytes: bytes, reason: reason))
        }
        func addPage(_ p: Piece, _ reason: Want.Reason) {
            add(p.url, p.hash, p.bytes, reason)
            for f in p.files { add(f.url, f.hash, f.bytes, reason) }
            // What the page was found to load when it was stored (pictures, style sheets, fonts).
            for u in ledger.assets(of: p.url) { add(u, nil, nil, reason) }
            add(p.card?.url, nil, nil, reason)
            add(p.image?.url, nil, nil, reason)
            if let c = p.companion { add(c.url, c.hash, c.bytes, reason) }
        }

        let shown = index.pieces.filter { $0.status.isShown }
        let withdrawn = Set(index.pieces.filter { $0.status == .withdrawn }.map(\.id))

        // Always.
        for u in alwaysExtra { add(u, nil, nil, .always) }
        for p in shown {
            add(p.card?.url, nil, nil, .always)
            if let t = p.text { add(t.url, t.hash, t.bytes, .always) }
        }
        if let g = index.gallery, let d = g.data { add(d, nil, nil, .always) }
        for pic in index.pictures where TodaysPicture.isShown(pic, in: index) { add(pic.smallFile, nil, nil, .always) }

        // The three newest essays.
        for p in newest(index) { addPage(p, .newest) }

        // Opened essays, newest first, up to the cap.
        var forget = Set<String>()
        var total = 0
        for (id, o) in ledger.opened.sorted(by: { $0.value.at > $1.value.at }) {
            guard !withdrawn.contains(id), let p = shown.first(where: { $0.id == id }) else { forget.insert(id); continue }
            // A damaged index can give a negative or huge size: a negative one must not make room under the cap,
            // and a huge one must not overflow.
            total = sum(total, o.bytes)
            if total > FetchPolicy.openedCap { forget.insert(id); continue }
            addPage(p, .opened)
        }

        // What the reader asked to keep.
        if ledger.keep.contains(.essaysAndExperiments) {
            for p in shown where p.kind == .essay || p.kind == .experiment { addPage(p, .kept) }
        }
        if ledger.keep.contains(.galleryPictures) {
            for pic in index.pictures where TodaysPicture.isShown(pic, in: index) { add(pic.file, nil, nil, .kept) }
        }

        // Retain by hash: the index's hash where given, else the hash the ledger kept it under.
        var keepHashes = Set<String>()
        var retain: [Want] = []
        var at: [String: Int] = [:]
        for w in wants {
            let key = SiteURL.key(w.url)
            if let i = at[key] {
                // A page opened earlier that is also in a Keep set is fetched ahead like any kept page (say the site
                // has since published a newer copy): opened pages alone are left to the reader, kept ones are not.
                if retain[i].reason == .opened && w.reason != .opened { retain[i].reason = w.reason }
                continue
            }
            at[key] = retain.count
            retain.append(w)
            if let h = w.hash { keepHashes.insert(h) }
            if let h = ledger.files[key] { keepHashes.insert(h) }
        }
        let missing = retain.filter { w in
            if let h = w.hash { return !stored.contains(h) }
            if let h = ledger.files[SiteURL.key(w.url)] { return !stored.contains(h) }
            return true
        }
        let prefetch = (lowData || !online) ? [] : missing.filter { $0.reason != .opened }
        return KeepPlan(prefetch: prefetch, retain: retain, drop: stored.subtracting(keepHashes), forget: forget)
    }

    /// The three newest live essays by date, skipping undated pieces and pages over 1.5 MB.
    public static func newest(_ index: ContentIndex) -> [Piece] {
        let essays = index.pieces.filter { $0.status.isShown && $0.kind == .essay && $0.date != nil && ($0.bytes ?? 0) <= FetchPolicy.largePage }
        return Array(essays.sorted { $0.date! > $1.date! }.prefix(FetchPolicy.newestCount))
    }

    /// The size the Settings row shows: from the index when it lists every page's files, else the size measured
    /// on the live site and bundled (`Starter/keep-sizes.json`), else what the index can tell (pages alone).
    /// Sitting 7: schema 1 lists pages without their pictures, so the index alone says 4.8 MB where keeping
    /// everything takes some 29 MB; a size shown before keeping must not be a fifth of the truth (Guideline 4.2.3).
    public static func size(of set: KeepSet, index: ContentIndex, measured: [KeepSet: Int]) -> Int? {
        let pages = index.pieces.filter { $0.status.isShown && ($0.kind == .essay || $0.kind == .experiment) }
        let indexKnows = set == .essaysAndExperiments && !pages.isEmpty && pages.allSatisfy { !$0.files.isEmpty }
        if indexKnows { return size(of: set, index: index) }
        return measured[set] ?? size(of: set, index: index)
    }

    /// Reads `Starter/keep-sizes.json`.
    public static func measuredSizes(_ data: Data) -> [KeepSet: Int] {
        guard let o = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return [:] }
        var out: [KeepSet: Int] = [:]
        if let n = o["essaysAndExperiments"] as? Int, n > 0 { out[.essaysAndExperiments] = n }
        if let n = o["galleryPictures"] as? Int, n > 0 { out[.galleryPictures] = n }
        return out
    }

    /// The size the Settings row shows before anything is fetched. Nil when the index cannot tell
    /// (picture files carry no sizes in schema 1 yet).
    public static func size(of set: KeepSet, index: ContentIndex) -> Int? {
        switch set {
        case .essaysAndExperiments:
            let pages = index.pieces.filter { $0.status.isShown && ($0.kind == .essay || $0.kind == .experiment) }
            var total = 0
            for p in pages {
                guard let b = p.bytes else { return nil }
                total = sum(total, b)
                for f in p.files { total = sum(total, f.bytes ?? 0) }
            }
            return total
        case .galleryPictures:
            return nil
        }
    }

    /// A running total of sizes from the index: a negative size counts as 0, and the total stops at Int.max
    /// instead of overflowing (a damaged index can give "bytes": -5 or "9223372036854775807").
    static func sum(_ total: Int, _ bytes: Int) -> Int {
        let (s, overflow) = max(0, total).addingReportingOverflow(max(0, bytes))
        return overflow ? Int.max : s
    }
}
