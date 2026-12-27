// Draws the app icon as a 1024 px PNG: a drop of blood holding a merge mark.
import AppKit

let side = 1024
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side, bitsPerSample: 8, samplesPerPixel: 4,
                           hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
func rgb(_ c: Int) -> NSColor {
    NSColor(red: CGFloat(c >> 16 & 255) / 255, green: CGFloat(c >> 8 & 255) / 255, blue: CGFloat(c & 255) / 255, alpha: 1)
}
let tile = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 185, yRadius: 185)
NSGradient(starting: rgb(0x2A232E), ending: rgb(0x100E11))!.draw(in: tile, angle: -90)

let drop = NSBezierPath()
drop.move(to: NSPoint(x: 512, y: 838))
drop.curve(to: NSPoint(x: 734, y: 410), controlPoint1: NSPoint(x: 560, y: 720), controlPoint2: NSPoint(x: 734, y: 560))
drop.curve(to: NSPoint(x: 512, y: 188), controlPoint1: NSPoint(x: 734, y: 287), controlPoint2: NSPoint(x: 635, y: 188))
drop.curve(to: NSPoint(x: 290, y: 410), controlPoint1: NSPoint(x: 389, y: 188), controlPoint2: NSPoint(x: 290, y: 287))
drop.curve(to: NSPoint(x: 512, y: 838), controlPoint1: NSPoint(x: 290, y: 560), controlPoint2: NSPoint(x: 464, y: 720))
NSGradient(starting: rgb(0xEF3B55), ending: rgb(0x9E1229))!.draw(in: drop, angle: -90)

NSColor.white.set()
let lines = NSBezierPath()
lines.lineWidth = 34
lines.lineCapStyle = .round
lines.move(to: NSPoint(x: 432, y: 500))
lines.line(to: NSPoint(x: 432, y: 320))
lines.move(to: NSPoint(x: 432, y: 480))
lines.curve(to: NSPoint(x: 592, y: 380), controlPoint1: NSPoint(x: 440, y: 400), controlPoint2: NSPoint(x: 500, y: 380))
lines.stroke()
for p in [(432, 512), (432, 308), (604, 380)] { NSBezierPath(ovalIn: NSRect(x: p.0 - 44, y: p.1 - 44, width: 88, height: 88)).fill() }
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
