// swift legend-layout.swift path/to/artificial-minds-and-the-law.html
// AppKit text metrics + CSS track arithmetic. This does not run WebKit.
import AppKit

let page = try String(contentsOfFile: CommandLine.arguments[1], encoding: .utf8)
let patched = page.contains("@container (max-width:877px) or (max-width:45rem)")
if patched {
    for rule in ["max-width:calc(330px + 13rem)", "max-width:calc(156px + 5.5rem)",
                 "grid-template-columns:156px minmax(0,1fr)", "min-width:0;overflow-wrap:anywhere",
                 "--fw:min(var(--sheet),calc(100% + var(--margin-col) + var(--gutter)))",
                 "column-gap:1rem;row-gap:.8rem;padding:0 0 1.3rem"] {
        precondition(page.contains(rule), rule)
    }
}
let lines = page.components(separatedBy: "\n")
let names = lines.filter { $0.contains("<p class=\"fm-gl r-fig-text\">") }.map { line in
    line.components(separatedBy: "</span>").prefix(2).map { String($0.split(separator: ">").last!) }
}
let tiles = lines.filter { $0.contains("<div class=\"fm-tiles\">") }.map { line in
    max(1, line.components(separatedBy: "data-st=").count - 1)
}
precondition(names.count == 6 && tiles == [4,1,4,3,1,1])
let fractions = [1.6,1.25,1.6,1.3,1.05,0.85]
var overflow = 0, tileRisk = 0, cases = 0
let widths: [Double] = [256,288,320,343,361,394,430,507,559,560,591,600,650,663,664,700,759,760,768,800,832,876,877,878,878.75,919,969,1024,1155,1186,1320]
for base in [17.0,17.5,19.0] {
    for factor in [1.0,1.1,1.2,1.35] {
        let r = base * factor
        let metrics: [Double] = names.map { group in
            var longest = 0.0
            for (i, line) in group.enumerated() {
                let font = NSFont.systemFont(ofSize: 0.7 * r, weight: i == 0 ? .semibold : .regular)
                for word in line.split(separator:" ") {
                    longest = max(longest, Double((String(word) as NSString).size(withAttributes: [.font:font]).width))
                }
            }
            return longest
        }
        for w in widths {
            cases += 1
            let six = patched ? w > max(877, 45*r) : w > 759.98
            let two = !six && (patched ? w > max(559.98,330+13*r) : w > 559.98)
            let stack = patched && w <= 156 + 5.5*r
            for i in names.indices {
                let n = Double(tiles[i])
                let row = (six || two) ? n*37+(n-1)*5 : n*36+(n-1)*4
                let available: Double
                let slot: Double
                if six {
                    slot = (w - 5 * (patched ? 1 : 1.15) * r) * fractions[i] / 7.65
                    available = slot
                } else if two {
                    slot = row
                    available = (w - 1.6*r)/2 - slot - 0.8*r
                } else if stack {
                    slot = w
                    available = w
                } else {
                    slot = patched ? 156 : 10.2*r
                    available = w - slot - 0.8*r
                }
                if slot + 0.01 < row { tileRisk += 1 }
                if available < metrics[i] { overflow += 1 }
                if i == 5 && base == 19 && factor == 1.35 && [343,560,760,832,919,1186].contains(w) {
                    print("container", w, "columns", six ? 6 : two ? 2 : 1, "last slot", Int(available), "minimum", Int(ceil(metrics[i])))
                }
            }
        }
    }
}
print(cases, "width and font combinations,", overflow, "word risks,", tileRisk, "tile track risks")
if overflow > 0 || tileRisk > 0 { exit(1) }
