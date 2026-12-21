import AppKit
// macOS metric proxy only. Usage: swift measure-cards.swift PATCHED_HTML
let page = try String(contentsOfFile: CommandLine.arguments[1], encoding:.utf8)
let cards = page.components(separatedBy:"<div class=\"mini-top\">").dropFirst()
precondition(cards.count == 50)
func values(_ name:String) -> [String] {
    cards.map { $0.components(separatedBy:"<span class=\""+name+"\">")[1].components(separatedBy:"</span>")[0] }
}
let ranks=values("rank-num"), kinds=values("kind-chip"), years=values("year")
var count=0, oldOverflow=0, wraps=0, fewer=0
for family in ["Iowan Old Style","Palatino","Georgia"] {
    for root in [17.0,17.5,19] {
        for factor in [0.8,1,1.1,1.2,1.35,1.6,1.8,2] {
            let rem=root*factor
            func widest(_ a:[String],_ scale:Double,_ kern:Double=0)->Double {
                let font=NSFont(name:family,size:rem*scale)!
                return a.map { ($0 as NSString).size(withAttributes:[.font:font,.kern:kern]).width }.max()!
            }
            let rank=widest(ranks,1), year=widest(years,0.82)
            // Full capitals are a conservative proxy for the kind label's small caps.
            let kind=widest(kinds.map{$0.uppercased()},0.78,0.06*0.78*rem)
            for viewport in 320...1400 {
                let w=min(Double(viewport)-32,62*rem), gap=1.1*rem
                let limit=viewport<=460 ? 1 : viewport<=680 ? 2 : viewport<=1100 ? 3 : 5
                let fraction=viewport<=460 ? 1.0 : viewport<=680 ? 0.45 : viewport<=1100 ? 0.30 : 0.0
                let floorWidth=min(w,max(10*rem,w*fraction))
                let columns=max(1,Int((w+gap)/(floorWidth+gap)))
                precondition(columns<=limit)
                func inside(_ n:Int)->Double { (w-Double(n-1)*gap)/Double(n)-1.7*rem-2 }
                let card=inside(columns)
                precondition(max(rank,year,kind) <= card)
                if rank+year+kind+rem > inside(limit) { oldOverflow+=1 }
                if columns < limit { fewer+=1 }
                var used=0.0
                for item in [rank,kind,year] {
                    if used>0 && used+0.5*rem+item>card { wraps+=1; used=0 }
                    used += (used==0 ? 0 : 0.5*rem)+item
                    precondition(used<=card)
                }
                count+=1
            }
        }
    }
}
print(count,"width/scale/font combinations,",oldOverflow,"old single-line overruns,",wraps,"line breaks,",fewer,"reduced grid counts")
