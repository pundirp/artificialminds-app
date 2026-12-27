import Foundation

/// Where a picture stands in the viewer, from the room of the page and the length of its words alone.
///
/// The owner, 26 December 2026: "the image being centered looks much better", and "the image should not move to see the i.
/// You should have enough room in the bottom to see the i. Don't render the image that big." So:
/// - Every picture has its middle on one line, whatever its shape: the middle of the room between the close button and the title.
/// - The title stands at the foot of the page. The note opens over the title, in the room under the picture.
/// - A picture gives way to its own note, so that the note can open and close and nothing else moves. It gives up no more than
///   a part of the size it would have without one (`keep`). A note that needs more room than that scrolls in what it has,
///   and has two lines in sight in any case.
public struct PictureStand: Equatable, Sendable {
    /// Clear under the title: the band of the line below, where a finger lands, reaches 32 points up at its ends.
    public static let foot = 32.0
    /// The title's row with its two buttons.
    public static let row = 44.0
    /// Clear between the picture and the words under it.
    public static let clear = 4.0
    /// What stays clear at either end of a note that takes those points too.
    public static let least = 1.0
    /// What a picture keeps of its size when its note is long. At 0.79 five lines go whole under most upright pictures on an
    /// iPhone 17 Pro. At 0.80 the fifth is cut.
    public static let keep = 0.79
    /// The model's name on a picture in the viewer, in fixed points. It was 10.5 until 26 December 2026.
    public static let markSize = 5.25

    /// The page: what lies between the close button and the advance row.
    public var width: Double
    public var height: Double
    /// At the accessibility sizes the words have the lower half of the page to themselves, and scroll there.
    public var halves: Bool

    public init(width: Double, height: Double, halves: Bool = false) {
        self.width = width
        self.height = height
        self.halves = halves
    }

    /// The height of the picture's room, from the top of the page. The picture's middle is the middle of this room.
    public var room: Double { max(1, (halves ? height / 2 : height - Self.foot - Self.row).rounded(.down)) }
    public var middle: Double { room / 2 }

    /// How tall a picture is drawn. `title` and `note`: the heights of its words, 0 for a picture without a note. `lines`: the
    /// height of two lines of a note.
    public func tall(aspect: Double, title: Double, note: Double, lines: Double) -> Double {
        let whole = min(width / max(aspect, 0.01), room)
        guard !halves else { return whole }
        let alone = min(whole, over(title, 0))
        guard note > 0 else { return alone }
        return max(1, min(alone, max(over(title, note), min(alone * Self.keep, over(title, min(note, lines))))))
    }

    /// What a title takes: its row, or its lines when they need more, with 8 points clear over them.
    public static func rows(_ title: Double) -> Double { max(row, title + 8) }

    /// The tallest picture that leaves these words their room under it.
    private func over(_ title: Double, _ note: Double) -> Double {
        2 * (height - Self.foot - Self.rows(title) - note - Self.clear - middle)
    }

    /// The room a note has over its title, under a picture drawn this tall.
    public func roomForNote(tall: Double, title: Double) -> Double {
        max(0, height - Self.foot - Self.rows(title) - Self.clear - middle - tall / 2)
    }

    /// The window that shows a note, and how far its foot stands over the title's row (under 0: it reaches into the row's empty top).
    ///
    /// A note that is a little taller than its room takes the clear points round it too, those over the title's words first and those
    /// under the picture last. Whole, it has no fade: until 27 December 2026 the last word of "Eight Hundred Years on One Stone" was
    /// cut for want of 9 points, with 12 empty ones round it. A longer one shows as many whole lines as fit, and never half a line.
    /// `line`: the height of one line of the note, `gap`: the space between two.
    public func window(tall: Double, title: Double, note: Double, line: Double, gap: Double) -> (height: Double, foot: Double) {
        let box = max(Self.row, title), over = Self.rows(title) - box
        let room = roomForNote(tall: tall, title: title), empty = over + (box - title) / 2
        let most = room + Self.clear + empty - 2 * Self.least
        let lines = max(1, ((most + gap) / (line + gap) + 0.01).rounded(.down))
        let height = note <= most ? note : lines * (line + gap) - gap
        return (height, over - min(max(0, height - room), empty - Self.least))
    }
}
