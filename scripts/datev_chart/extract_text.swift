import PDFKit
let a = CommandLine.arguments
let d = PDFDocument(url: URL(fileURLWithPath: a[1]))!
for i in 0..<d.pageCount { print("=====PAGE \(i+1)"); print(d.page(at:i)!.string ?? "") }
