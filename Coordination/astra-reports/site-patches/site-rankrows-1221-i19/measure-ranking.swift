import AppKit
// AppKit proxy for label and data widths, including the complete wide range.
let html = try String(contentsOfFile: CommandLine.arguments[1], encoding:.utf8)
let rows = html.components(separatedBy:"<tbody role=\"rowgroup\">")[1].components(separatedBy:"</tbody>")[0].components(separatedBy:"<tr role=\"row\">").dropFirst()
let records = rows.map { row in
    row.components(separatedBy:"<td role=\"cell\" headers=\"rank-col-").dropFirst().map {
        String($0.dropFirst(3).components(separatedBy:"<span")[0])
    }
}
precondition(records.count==70 && records.allSatisfy{$0.count==8})
let keys = ["Shelf","#","Title","Author","Year","Kind","Predictive","Preparation"]
let fixed=[0,1,4,5,6,7]
let values=fixed.map { i in Set(records.flatMap{$0[i].split(separator:" ").map(String.init)}) }
var single=0,pair=0,inline=0,wide=0
for family in ["Iowan Old Style","Palatino","Georgia"] {
  for root in [17.0,17.5,19] {
    for factor in [0.8,1,1.1,1.2,1.35,1.6,1.8,2] {
      let rem=root*factor
      let label=NSFont.systemFont(ofSize:0.75*rem,weight:.semibold)
      let number=NSFont(name:family,size:0.82*rem)!
      let keyWidth=keys.map{($0 as NSString).size(withAttributes:[.font:label]).width}.max()!
      let dataWidth=values.map{ a in a.map{($0 as NSString).size(withAttributes:[.font:number]).width}.max()! }
      var widths=(240...1500).map(Double.init)
      for boundary in [14.0,32,52,54,62] {
          widths += [-0.1,0,0.1].map{boundary*rem+$0}
      }
      for width in widths {
        let w=min(width,62*rem)
        let gap=0.75*rem
        let slot:Double
        if w < 14*rem {single+=1;slot=w}
        else if w < 32*rem {pair+=1;slot=(w-gap)/2}
        else if w < 54*rem {inline+=1;slot=(w-gap)/2}
        else {wide+=1;slot=(w-3*gap)/4}
        let indent=w>=32*rem ? 6.5*rem : 0
        precondition(keyWidth <= (w>=32*rem ? 6*rem : slot))
        for (i,item) in dataWidth.enumerated() {
            let room=w>=54*rem && fixed[i]<4 ? 2*slot+gap : slot
            precondition(item<=room-indent)
        }
      }
    }
  }
}
print("One column",single,"two columns",pair,"inline",inline,"wide",wide)
