import AppKit
func height(_ w: String, _ pt: CGFloat, italic: Bool, _ width: Double) -> Double {
    let fam = NSFontDescriptor(fontAttributes: [.family: "Iowan Old Style"])
    let f = NSFont(descriptor: italic ? fam.withSymbolicTraits(.italic) : fam, size: pt)!
    let l = NSMutableParagraphStyle(); l.lineSpacing = italic ? 0 : 4
    return Double(NSAttributedString(string: w, attributes: [.font: f, .paragraphStyle: l]).boundingRect(with: NSSize(width: width, height: 1e6), options: [.usesLineFragmentOrigin, .usesFontLeading]).height.rounded(.up))
}
@main struct Count { static func main() throws {
    let o = try JSONSerialization.jsonObject(with: Data(contentsOf: URL(fileURLWithPath: "Starter/app.json"))) as! [String: Any]
    let ps = (o["pictures"] as! [[String: Any]]).filter { $0["retired"] == nil || $0["retired"] is NSNull }
    let f = NSFont(descriptor: NSFontDescriptor(fontAttributes: [.family: "Iowan Old Style"]), size: 16)!
    print("COUNT font \(f.familyName ?? "none") pictures \(ps.count) two lines \(height("A\nA", 16, italic: false, 300))")
    for (name, w, h) in [("17Pro", 378.0, 658.0), ("SE", 351.0, 527.0), ("iPad", 1000.0, 1202.0), ("iPadTurned", 1342.0, 860.0)] {
        let s = PictureStand(width: w, height: h), col = min(w, 640)
        for (i, p) in ps.enumerated() {
            let a = (p["width"] as! NSNumber).doubleValue / (p["height"] as! NSNumber).doubleValue
            let n = ((p["note"] as? String) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let title = height("\u{201C}\(p["title"] as! String)\u{201D}", 20, italic: true, col - 104), note = n.isEmpty ? 0 : height(n, 16, italic: false, col) + 4
            print("ROW \(name) \(i + 1) \(a) \(title) \(note) \(s.tall(aspect: a, title: title, note: note, lines: height("A\nA", 16, italic: false, 300)))")
        }
    }
} }
