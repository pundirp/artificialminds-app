/// Every word the app itself shows, in one place, as the mock has them (README, "Labels the app
/// owns" and the "New words" tables of rounds 7 to 9). Words awaiting the owner's approval are
/// marked. Nothing here is a count of essays: counts go stale (store listing rule).
public enum Words {
    public static let appName = "Artificial Minds"

    public enum Tab {
        public static let home = "Home"
        public static let latest = "Latest"
        public static let gallery = "Gallery"
        public static let experiments = "Experiments"
    }

    public static let read = "Read"
    /// The open card's reading time, after its date: "September 2026 · 21 min". NEW STRING.
    public static func minutes(_ n: Int) -> String { "\(n)\u{00A0}min" }
    /// The Menu, in the website's own words (owner, 22 and 23 December 2026).
    public static let articles = "Articles"
    public static let topOfPage = "Top of page"
    public static let loadMore = "Load more"
    public static let openGallery = "Open the gallery"
    public static let alsoInProject = "Companion article"
    public static let continueReading = "Continue reading"
    public static let new = "New"
    public static let updated = "Updated"
    public static let share = "Share"
    public static let copyLink = "Copy link"
    public static let linkCopied = "Link copied"
    /// The titles of the website's share panel: over an article, and over any other page. NEW STRING: the second.
    public static let shareArticle = "Share this article"
    public static let sharePage = "Share this page"
    public static let email = "Email"
    public static let whatsApp = "WhatsApp"
    public static let linkedIn = "LinkedIn"
    public static let x = "X"
    public static let bluesky = "Bluesky"
    public static let moreOptions = "More options"
    public static let back = "Back"
    public static let close = "Close"
    /// The website's name for the cross of its search; VoiceOver says it.
    public static let closeSearch = "Close search"
    public static let contents = "Contents"
    public static let textSize = "Text size"
    public static let search = "Search"
    /// The picture viewer's two arrows, as VoiceOver says them. The screen shows the number alone.
    public static func previousPicture(_ n: Int, of count: Int) -> String { "Previous picture, \(n) of \(count)" }
    public static func nextPicture(_ n: Int, of count: Int) -> String { "Next picture, \(n) of \(count)" }
    public static let settings = "Settings"
    public static let galleryName = "Still Point Gallery"
    public static let todaysPicture = "Today's picture"
    /// What VoiceOver calls the picture viewer's line, in the website's own words. NEW STRING.
    public static let whereInCollection = "Where you are in the collection."
    public static let todaysPictureDescription = "See one picture from the Still Point Gallery each day."
    public static let fromTheEssay = "From the essay"
    /// The website's heading over the experiments' cards (c01 to c09 pages, 11 December 2026).
    public static let fiveExperiments = "The five experiments"
    public static let experiment = "Experiment"

    // Connection and failure (round 7).
    public static let offlineLine = "No connection. What is kept still opens."
    public static let needsConnection = "This needs a connection."
    public static let didNotLoad = "This did not load."
    public static let tryAgain = "Try again"
    public static let firstVisitNeedsConnection = "The first visit needs a connection."

    // Withdrawn (round 9; drafted, for the owner's approval).
    public static let essayWithdrawn = "This essay is no longer on Artificial Minds."
    public static let pageWithdrawn = "This page is no longer on Artificial Minds."

    // Settings, Keep for offline (round 7).
    public static let keepForOffline = "Keep for offline"
    public static let keepGallery = "The gallery's pictures"
    public static let keep = "Keep"
    public static let stop = "Stop"
    public static let remove = "Remove"
    public static func keeping(_ done: String, of total: String) -> String { "Keeping, \(done) of \(total)" }
    public static func kept(_ size: String) -> String { "Kept on this device, \(size)" }
    public static func keptByItself(_ size: String) -> String {
        "The app also keeps the essays you open and the three newest, with small pictures for Home and the gallery: \(size)."
    }
    /// Technical design, section 18 (draft, for the owner's approval).
    public static let deviceFull = "Not enough space on this device."

    // The picture viewer's Save to Photos (fix-shell, 11 December 2026). NEW STRINGS, for the owner's approval.
    public static let savedToPhotos = "Saved to Photos"
    public static let alreadySaved = "Already saved to Photos."
    public static let saveAgain = "Save again"
    public static let photosNotAllowed = "Not saved: Photos access is off."
    public static let notSaved = "Not saved."
    public static let cancel = "Cancel"
    public static let ok = "OK"

    public static let openInSafari = "Open in Safari"
    public static let sendMessage = "Send a message"
    public static let privacyPolicy = "Privacy policy"
    public static let about = "About"

    /// "8.1 MB", "24 MB": megabytes of 1,000,000 bytes, as the phone shows them.
    public static func megabytes(_ bytes: Int) -> String {
        let mb = Double(bytes) / 1_000_000
        // A no-break space keeps the unit with its number at the end of a line (blind A22: "1.0 / MB.").
        // Round to tenths before choosing the format, so 9.95 MB and up shows "10 MB", never "10.0 MB".
        let tenths = (mb * 10).rounded()
        if tenths < 100 { return String(format: "%.1f\u{00A0}MB", tenths / 10) }
        return "\(Int(mb.rounded()))\u{00A0}MB"
    }
}
