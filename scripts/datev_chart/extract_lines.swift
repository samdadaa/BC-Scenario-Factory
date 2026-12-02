import PDFKit
let d = PDFDocument(url: URL(fileURLWithPath: CommandLine.arguments[1]))!
for i in 0..<d.pageCount {
  let p = d.page(at:i)!; let b = p.bounds(for: .mediaBox)
  let hdr = b.height*0.075, ftr = b.height*0.04
  for (ci,(x0,x1)) in [(0.25,0.525),(0.63,0.93)].enumerated() {
    let r = CGRect(x: b.minX+b.width*x0, y: b.minY+ftr, width: b.width*(x1-x0), height: b.height*(i==0 ? 0.86 : 0.865)-ftr)
    print("=====P\(i+1)C\(ci+1)")
    guard let sel = p.selection(for: r) else { continue }
    for l in sel.selectionsByLine() {
      let s = (l.string ?? "").trimmingCharacters(in: .whitespaces)
      if s.isEmpty { continue }
      let bb = l.bounds(for: p)
      print(String(format: "%.1f|%.1f|", bb.minX, bb.maxY) + s)
    }
  }
}
