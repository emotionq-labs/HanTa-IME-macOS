// Draws Resources/MenuIcon.pdf: a key cap with "한" cut out of it. The strokes are drawn here, so no font is embedded.
// Usage: swift Tools/make-menu-icon.swift Resources/MenuIcon.pdf
import AppKit

var box = CGRect(x: 0, y: 0, width: 22, height: 16)
let url = URL(fileURLWithPath: CommandLine.arguments[1])
guard let context = CGContext(url as CFURL, mediaBox: &box, nil) else { fatalError("cannot write \(url.path)") }
context.beginPDFPage(nil)

// Everything is one even-odd path: the glyph strokes become holes in the key cap.
let strokes = CGMutablePath()
func line(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat) {
    strokes.move(to: CGPoint(x: x1, y: y1))
    strokes.addLine(to: CGPoint(x: x2, y: y2))
}
line(7.6, 13.3, 9.8, 13.3)  // ㅎ
line(5.9, 11.5, 11.5, 11.5)
strokes.addEllipse(in: CGRect(x: 7.1, y: 6.7, width: 3.2, height: 3.2))
line(13.6, 13.8, 13.6, 5.6)  // ㅏ
line(13.6, 9.6, 15.8, 9.6)
strokes.move(to: CGPoint(x: 7.0, y: 5.2))  // ㄴ
strokes.addLine(to: CGPoint(x: 7.0, y: 2.7))
strokes.addLine(to: CGPoint(x: 14.4, y: 2.7))

context.addPath(CGPath(roundedRect: box, cornerWidth: 4, cornerHeight: 4, transform: nil))
context.setFillColor(CGColor(gray: 0, alpha: 1))
let outline = strokes.copy(strokingWithWidth: 1.25, lineCap: .butt, lineJoin: .miter, miterLimit: 4)
context.addPath(outline.normalized(using: .winding))
context.fillPath(using: .evenOdd)
context.endPDFPage()
context.closePDF()
