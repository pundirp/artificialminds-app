/// Layouts follow the window's width only (technical design, section 12; mock README rounds 7 and 8).
public enum Layout {
    public enum Navigation: Sendable, Equatable { case tabBar, rail, sidebar }
    public enum Home: Sendable, Equatable {
        /// Under 600: the website's bands in a rounded card.
        case bands
        /// 600 to 999: the list at the left, the open card beside it.
        case split
        /// 1000 and up: the same list and card, drawn larger (the website's columns until 22 December 2026).
        case columns
    }

    public static func navigation(width: Double) -> Navigation {
        width < 1000 ? .tabBar : width < 1500 ? .rail : .sidebar
    }

    public static func home(width: Double) -> Home {
        width < 600 ? .bands : width < 1000 ? .split : .columns
    }

    /// Gallery columns: an even number up to 1100 so the Duo's fold falls between two.
    public static func galleryColumns(width: Double) -> Int {
        width < 600 ? 2 : width < 1100 ? 4 : 5
    }

    /// The band height on phones: the website's `clamp(62px, 17.4vw, 92px)`.
    public static func bandHeight(width: Double) -> Double {
        min(92, max(62, width * 0.174))
    }

    /// Bands in the list beside the open card are a little taller (mock, round 7).
    public static let splitBandHeight = 86.0
    /// From 1000 points (the largest iPad), so the list with its titles fills the height beside the open card.
    public static let wideBandHeight = 96.0
    /// The share of the band the picture takes: `--pr` and, for the gallery's six, `--pr1`.
    public static let picturePerBand = 1.95
    public static let galleryPicturesPerBand = 3.68
    public static let splitPicturePerBand = 1.3
    public static let splitGalleryPicturePerBand = 2.2
    /// Side margin of tab screens (`--side`).
    public static let side = 22.0
    /// Body text of app screens: at least 15 points (mock README 33).
    public static let minimumText = 15.0
}

/// Colours of the design kit (mock app.css). Light only, one red.
public enum Palette {
    public static let paper: UInt32 = 0xFFFFFF
    public static let ink: UInt32 = 0x111111
    public static let inkSoft: UInt32 = 0x3A3A3A
    /// Greys are #666 or darker (README 33).
    public static let grey: UInt32 = 0x666666
    public static let hair: UInt32 = 0xD9D9D9
    public static let tint: UInt32 = 0xF2F2F2
    public static let red: UInt32 = 0xC3261C
}

/// The one motion of Home, from the website's script: every opening and closing.
public enum Motion {
    public static let openClose = 0.7
    public static let bandHeight = 0.6
    public static let sliceFadeOut = 0.3
    public static let wordsFadeInDelay = 0.25
    public static let closeDelay = 0.12
    public static let unroll = 0.85
    public static let unrollStagger = 0.045
    public static let pictureFadeIn = 0.35
    /// cubic-bezier(.4, 0, .2, 1)
    public static let curve = (0.4, 0.0, 0.2, 1.0)
}
