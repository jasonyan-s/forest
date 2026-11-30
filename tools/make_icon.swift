// Draws Forest's app icon: one healthy oak on an island, in the app's own shapes and colours.
// The tree is the same geometry as TreeView in Components.swift (48 × 56 units); the island is the same
// isometric slab as IslandTile. Run:  swift tools/make_icon.swift Forest/Assets.xcassets/AppIcon.appiconset/AppIcon.png
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let size = 1024
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.png"
let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                    space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
// Top-left origin, like the SwiftUI drawing code.
ctx.translateBy(x: 0, y: CGFloat(size)); ctx.scaleBy(x: 1, y: -1)

func rgb(_ hex: Int, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}
func fill(_ path: CGPath, _ color: CGColor) { ctx.addPath(path); ctx.setFillColor(color); ctx.fillPath() }
func poly(_ pts: [(CGFloat, CGFloat)]) -> CGPath {
    let p = CGMutablePath(); p.move(to: CGPoint(x: pts[0].0, y: pts[0].1))
    for pt in pts.dropFirst() { p.addLine(to: CGPoint(x: pt.0, y: pt.1)) }
    p.closeSubpath(); return p
}
func ellipse(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> CGPath {
    CGPath(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2), transform: nil)
}

// Theme.swift, light values.
let mapGround = 0xD4E6D0, mapShade = 0xBDD4B8, meadow = 0xE6E8CF, shore = 0xD9CBA6
let healthy = 0x4E8A4A, healthyLight = 0x78AE6A, trunk = 0x6B4E3A, ink = 0x1E2B24

fill(CGPath(rect: CGRect(x: 0, y: 0, width: size, height: size), transform: nil), rgb(mapGround))

// The island: a diamond top with two visible sides, over a soft shadow on the ground.
let cx: CGFloat = 512, cy: CGFloat = 664, half: CGFloat = 372, depth: CGFloat = 64
let top = (cx, cy - half / 2), right = (cx + half, cy), bottom = (cx, cy + half / 2), left = (cx - half, cy)
fill(ellipse(cx, cy + depth + 96, half * 0.86, half * 0.36), rgb(mapShade))
fill(poly([left, bottom, (bottom.0, bottom.1 + depth), (left.0, left.1 + depth)]), rgb(shore))
fill(poly([bottom, right, (right.0, right.1 + depth), (bottom.0, bottom.1 + depth)]), rgb(0xCDBE97))
fill(poly([top, right, bottom, left]), rgb(meadow))

// The oak, scaled so its foot stands on the middle of the island.
let s: CGFloat = 11.6
var t = CGAffineTransform(translationX: cx - 24 * s, y: cy - 53 * s + 6).scaledBy(x: s, y: s)
fill(ellipse(24, 53, 13, 2.6).copy(using: &t)!, rgb(ink, 0.14))

let trunkPath = CGMutablePath()
trunkPath.move(to: CGPoint(x: 22.4, y: 53)); trunkPath.addLine(to: CGPoint(x: 22.6, y: 34))
trunkPath.addQuadCurve(to: CGPoint(x: 25.4, y: 34), control: CGPoint(x: 24, y: 31.5))
trunkPath.addLine(to: CGPoint(x: 25.6, y: 53)); trunkPath.closeSubpath()
fill(trunkPath.copy(using: &t)!, rgb(trunk))

let c: [CGFloat] = [24, 4, 31, 4, 35, 9, 35, 14, 40, 15, 43, 20, 42, 26, 41, 32, 36, 36, 30, 35, 28, 38, 20, 38, 18, 35,
                    12, 36, 7, 32, 6, 26, 5, 20, 8, 15, 13, 14, 13, 9, 17, 4, 24, 4]
let crown = CGMutablePath()
crown.move(to: CGPoint(x: c[0], y: c[1]))
var i = 2
while i + 5 < c.count {
    crown.addCurve(to: CGPoint(x: c[i + 4], y: c[i + 5]), control1: CGPoint(x: c[i], y: c[i + 1]), control2: CGPoint(x: c[i + 2], y: c[i + 3]))
    i += 6
}
crown.closeSubpath()
fill(crown.copy(using: &t)!, rgb(healthy))
fill(ellipse(19, 14, 7, 5).copy(using: &t)!, rgb(healthyLight))
fill(ellipse(33, 24, 4, 3).copy(using: &t)!, rgb(healthyLight))

let image = ctx.makeImage()!
let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: out) as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, image, nil)
guard CGImageDestinationFinalize(dest) else { fatalError("could not write \(out)") }
print("wrote \(out)")
