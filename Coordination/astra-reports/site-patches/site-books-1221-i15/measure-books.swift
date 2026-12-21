import AppKit
// swift measure-books.swift PATCHED_HTML on macOS. Font estimates only.
let page = try String(contentsOfFile:CommandLine.arguments[1], encoding:.utf8)
let table = page.components(separatedBy:"tbl book-table")[1].components(separatedBy:"</table>")[0]
let paragraph = table.components(separatedBy:"</span>")[2].components(separatedBy:"</td>")[0].replacingOccurrences(of:"&nbsp;",with:" ")
var count = 0
for root in [17.0, 17.5, 19.0] {
    for scale in [1.0, 1.1, 1.2, 1.35] {
        let rem = root*scale
        let size = 0.72*rem
        let font = NSFont(name:"Iowan Old Style",size:size) ?? NSFont(name:"Palatino",size:size)!
        func lines(_ width: Double) -> Int {
            let rect = (paragraph as NSString).boundingRect(with:NSSize(width:width,height:10000),options:[.usesLineFragmentOrigin,.usesFontLeading],attributes:[.font:font])
            return Int(ceil(rect.height))
        }
        if root==17 && scale==1.35 {print(font.fontName,"75pt, 343pt approximate glyph heights:",lines(75),lines(343))}
        for width in [256.0,288,320,343,361,394,430,507,560,600,680,768] where width <= 28*rem {
            let numericSlot=(width-rem)/2
            for value in ["1,900","100","770","40","2,349","123","Trained on","Held back"] {
                let w=(value as NSString).size(withAttributes:[.font:font,.kern:0.06*size]).width
                precondition(w < numericSlot)
            }
            precondition(lines(width) < lines(75))
            count+=1
        }
    }
}
print(count,"narrow width/type checks passed")
