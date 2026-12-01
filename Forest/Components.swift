import SwiftUI

// MARK: Tree

/// A tree drawn from data. Geometry follows the Tree component in the Figma file (48 × 56 units).
struct TreeView: View {
    var health: Health
    /// Which tree to draw. Bare (withering) trees and saplings look the same for every kind.
    var kind: TreeKind = .oak
    var width: CGFloat = 48
    /// The big tree on a person's page keeps its full canopy when thirsty.
    var hero = false
    /// Leaves to draw on the tree, one per kind of leaf, for the trees on the map. The person page hangs its own, as buttons.
    var leaves: [LeafCategory] = []

    var body: some View {
        Canvas { ctx, size in
            let s = size.width / 48
            ctx.scaleBy(x: s, y: s)
            draw(in: &ctx)
            drawLeaves(in: &ctx)
        }
        .frame(width: width, height: width * 56 / 48)
        .accessibilityLabel("\(health.title) tree")
    }

    private func draw(in ctx: inout GraphicsContext) {
        func ellipse(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Path {
            Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2))
        }
        func fallen(_ points: [(CGFloat, CGFloat, Color)]) {
            for (x, y, color) in points { ctx.fill(ellipse(x, y, 2.6, 1.2), with: .color(color)) }
        }

        if health == .sapling {
            ctx.stroke(ellipse(24, 53, 10, 2.6), with: .color(Theme.secondary), style: StrokeStyle(lineWidth: 1.2, dash: [2.5, 2.5]))
            var stem = Path(); stem.move(to: CGPoint(x: 24, y: 53)); stem.addLine(to: CGPoint(x: 24, y: 40))
            ctx.stroke(stem, with: .color(Theme.healthy), style: StrokeStyle(lineWidth: 2, lineCap: .round))
            var left = Path()
            left.move(to: CGPoint(x: 24, y: 44))
            left.addCurve(to: CGPoint(x: 16.5, y: 37.5), control1: CGPoint(x: 20, y: 44), control2: CGPoint(x: 16.5, y: 41))
            left.addCurve(to: CGPoint(x: 24, y: 44), control1: CGPoint(x: 20.5, y: 37.5), control2: CGPoint(x: 24, y: 40))
            ctx.fill(left, with: .color(Theme.healthyLight))
            var right = Path()
            right.move(to: CGPoint(x: 24, y: 41.5))
            right.addCurve(to: CGPoint(x: 31.5, y: 35), control1: CGPoint(x: 28, y: 41.5), control2: CGPoint(x: 31.5, y: 38.5))
            right.addCurve(to: CGPoint(x: 24, y: 41.5), control1: CGPoint(x: 27.5, y: 35), control2: CGPoint(x: 24, y: 37.5))
            ctx.fill(right, with: .color(Theme.healthy))
            return
        }

        ctx.fill(ellipse(24, 53, 13, 2.6), with: .color(Theme.ink.opacity(0.14)))

        if health == .withering {
            var b = Path()
            let segments: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
                (24, 53, 24, 30), (24, 41, 15.5, 32), (15.5, 32, 12.5, 26.5), (15.5, 32, 10.5, 31.5),
                (24, 36, 32.5, 27), (32.5, 27, 34.5, 21), (32.5, 27, 38, 26), (24, 30.5, 22, 20), (22, 20, 19, 15), (22, 20, 26, 15.5),
            ]
            for (x1, y1, x2, y2) in segments { b.move(to: CGPoint(x: x1, y: y1)); b.addLine(to: CGPoint(x: x2, y: y2)) }
            ctx.stroke(b, with: .color(Theme.trunk), style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))
            fallen([(35, 20, Theme.thirsty), (12.5, 52.4, Theme.withering), (17.5, 54, Theme.thirsty),
                    (30.5, 54.2, Theme.withering), (35.5, 52.2, Theme.thirsty), (39.5, 53.8, Theme.withering)])
            return
        }

        if !ownTrunk {
            var trunk = Path()
            trunk.move(to: CGPoint(x: 22.4, y: 53)); trunk.addLine(to: CGPoint(x: 22.6, y: 34))
            trunk.addQuadCurve(to: CGPoint(x: 25.4, y: 34), control: CGPoint(x: 24, y: 31.5))
            trunk.addLine(to: CGPoint(x: 25.6, y: 53)); trunk.closeSubpath()
            ctx.fill(trunk, with: .color(Theme.trunk))
        }

        if kind != .oak {
            crown(in: &ctx, full: health == .healthy || hero)
            if health == .thirsty { fallen([(9, 44, Theme.thirsty), (39.5, 47.5, Theme.thirsty), (33, 52.6, Theme.thirsty)]) }
            return
        }

        if health == .healthy || hero {
            let c: [CGFloat] = [24, 4, 31, 4, 35, 9, 35, 14, 40, 15, 43, 20, 42, 26, 41, 32, 36, 36, 30, 35, 28, 38, 20, 38, 18, 35,
                                12, 36, 7, 32, 6, 26, 5, 20, 8, 15, 13, 14, 13, 9, 17, 4, 24, 4]
            ctx.fill(blob(c), with: .color(health.color))
            let highlight = health == .healthy ? Theme.healthyLight : Theme.surface.opacity(0.28)
            ctx.fill(ellipse(19, 14, 7, 5), with: .color(highlight))
            ctx.fill(ellipse(33, 24, 4, 3), with: .color(highlight))
        } else {
            let c: [CGFloat] = [24, 15, 29.5, 15, 32.5, 18, 32.5, 21.5, 36.5, 22.5, 38.5, 26.5, 37, 31.5, 36, 35, 33.5, 36.5, 31, 35.5,
                                30, 39, 26.5, 39.5, 25, 37, 23.5, 39.5, 20, 39, 19, 36, 16.5, 37.5, 13, 36.5, 12, 33,
                                9.5, 33.5, 8.5, 30, 10.5, 27, 9.8, 23.5, 12, 21.5, 15.5, 21, 15.5, 17.5, 18.5, 15, 24, 15]
            ctx.fill(blob(c), with: .color(Theme.thirsty))
        }
        if health == .thirsty {
            fallen([(9, 44, Theme.thirsty), (39.5, 47.5, Theme.thirsty), (33, 52.6, Theme.thirsty)])
        }
    }

    /// The leaves, in the same places as on the person page, each with a white edge so it shows against the crown.
    private func drawLeaves(in ctx: inout GraphicsContext) {
        guard !leaves.isEmpty, health != .sapling else { return }
        let spots = LeafSpots.on(kind, withering: health == .withering)
        // A thirsty tree on the map has a smaller crown, so its leaves move in with it.
        let small = health == .thirsty && !hero
        let pivot: CGFloat = ownTrunk ? 53 : 38
        for (spot, category) in zip(spots, leaves) {
            var at = LeafSpots.unit(spot)
            if small { at = CGPoint(x: 24 + (at.x - 24) * 0.82, y: pivot + (at.y - pivot) * 0.82) }
            var c = ctx
            c.translateBy(x: at.x, y: at.y)
            c.rotate(by: .degrees(spot.labelX < 0 ? -22 : 22))
            let half: CGFloat = health == .withering ? 4.4 : 5.2
            let box = CGRect(x: -half, y: -half, width: half * 2, height: half * 2)
            var edge = c.resolve(Image(category.asset).renderingMode(.template))
            edge.shading = .color(Theme.surface)
            for (dx, dy) in [(-0.7, 0), (0.7, 0), (0, -0.7), (0, 0.7), (-0.5, -0.5), (0.5, -0.5), (-0.5, 0.5), (0.5, 0.5)] as [(CGFloat, CGFloat)] {
                c.draw(edge, in: box.offsetBy(dx: dx, dy: dy))
            }
            c.draw(Image(category.asset), in: box)
        }
    }

    /// A palm leans and a baobab is mostly trunk, so they draw their own instead of the straight one the others share.
    private var ownTrunk: Bool { kind == .palm || kind == .baobab }

    /// The crown of every kind but the oak. A thirsty tree off the person page gets a smaller, amber one,
    /// shrunk towards the top of the trunk, the way the oak's does (the whole tree, for the two with their own trunk).
    private func crown(in ctx: inout GraphicsContext, full: Bool) {
        func ellipse(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Path {
            Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2))
        }
        let pivot: CGFloat = ownTrunk ? 53 : 38
        let shrink = full ? CGAffineTransform.identity
            : CGAffineTransform(translationX: 24, y: pivot).scaledBy(x: 0.82, y: 0.82).translatedBy(x: -24, y: -pivot)
        let body = GraphicsContext.Shading.color(health.color)
        let light = GraphicsContext.Shading.color(health == .healthy ? Theme.healthyLight : Theme.surface.opacity(0.28))
        func fill(_ path: Path, _ shading: GraphicsContext.Shading) { ctx.fill(path.applying(shrink), with: shading) }
        func wood(_ path: Path, _ width: CGFloat) {
            ctx.stroke(path.applying(shrink), with: .color(Theme.trunk), style: StrokeStyle(lineWidth: width, lineCap: .round))
        }

        switch kind {
        case .oak:
            break
        case .pine:
            // Three tiers, widest at the bottom, each with a paler sliver on its lit side.
            for (apex, base, half) in [(18.0, 38.0, 17.0), (10.0, 28.0, 13.0), (3.0, 18.0, 9.0)] as [(CGFloat, CGFloat, CGFloat)] {
                var tier = Path()
                tier.move(to: CGPoint(x: 24, y: apex))
                tier.addQuadCurve(to: CGPoint(x: 24 + half, y: base), control: CGPoint(x: 24 + half * 0.45, y: apex + (base - apex) * 0.62))
                tier.addQuadCurve(to: CGPoint(x: 24 - half, y: base), control: CGPoint(x: 24, y: base + 3.5))
                tier.addQuadCurve(to: CGPoint(x: 24, y: apex), control: CGPoint(x: 24 - half * 0.45, y: apex + (base - apex) * 0.62))
                fill(tier, body)
                var sliver = Path()
                sliver.move(to: CGPoint(x: 23, y: apex + 3.5))
                sliver.addQuadCurve(to: CGPoint(x: 24 - half * 0.62, y: base - 2.2), control: CGPoint(x: 24 - half * 0.34, y: apex + (base - apex) * 0.66))
                sliver.addQuadCurve(to: CGPoint(x: 23, y: apex + 3.5), control: CGPoint(x: 24 - half * 0.1, y: base - 4.5))
                fill(sliver, light)
            }
        case .cypress:
            // One tall, narrow crown.
            fill(ellipse(24, 21, 9.5, 18), body)
            fill(ellipse(20.6, 13.5, 3, 6.5), light)
            fill(ellipse(27.2, 27, 2, 3.6), light)
        case .acacia:
            // A flat, wide crown on a longer trunk.
            fill(Path(CGRect(x: 22.6, y: 25, width: 2.8, height: 10)), .color(Theme.trunk))
            fill(ellipse(24, 21.5, 19, 8), body)
            fill(ellipse(24, 15.5, 13, 6.5), body)
            fill(ellipse(15.5, 17.5, 6, 3), light)
            fill(ellipse(32, 22.5, 4, 2.2), light)
        case .palm:
            // A leaning trunk with six fronds arching out from its top. Each frond is a crescent: out along one curve, back along a flatter one.
            var stem = Path()
            stem.move(to: CGPoint(x: 23, y: 53)); stem.addQuadCurve(to: CGPoint(x: 27, y: 20), control: CGPoint(x: 21.5, y: 34))
            wood(stem, 3.2)
            let top = CGPoint(x: 27, y: 20)
            let fronds: [(tip: CGPoint, out: CGPoint, back: CGPoint, lit: Bool)] = [
                (CGPoint(x: 5, y: 29), CGPoint(x: 9, y: 10), CGPoint(x: 19, y: 22), false),
                (CGPoint(x: 8, y: 11), CGPoint(x: 18, y: 4), CGPoint(x: 20, y: 15), true),
                (CGPoint(x: 20, y: 2), CGPoint(x: 28.5, y: 7), CGPoint(x: 21, y: 13), false),
                (CGPoint(x: 37, y: 3), CGPoint(x: 28, y: 7), CGPoint(x: 34.5, y: 13), true),
                (CGPoint(x: 45, y: 12), CGPoint(x: 37, y: 5), CGPoint(x: 35, y: 16), false),
                (CGPoint(x: 46, y: 30), CGPoint(x: 44, y: 11), CGPoint(x: 35, y: 22), false),
            ]
            for frond in fronds {
                var p = Path()
                p.move(to: top); p.addQuadCurve(to: frond.tip, control: frond.out); p.addQuadCurve(to: top, control: frond.back)
                fill(p, body)
                if frond.lit { fill(p, light) }
            }
            fill(ellipse(27, 20, 3, 2.6), body)
        case .willow:
            // A round head with strands hanging from it, longest near the sides.
            let strands: [(x: CGFloat, top: CGFloat, bottom: CGFloat, lit: Bool)] = [
                (8.6, 17, 39, false), (13.4, 20, 45, true), (18.3, 24, 37, false), (29.7, 24, 36, false), (34.6, 20, 46, false), (39.4, 17, 40, true),
            ]
            for s in strands {
                let p = Path(roundedRect: CGRect(x: s.x - 2.3, y: s.top, width: 4.6, height: s.bottom - s.top), cornerRadius: 2.3)
                fill(p, body)
                if s.lit { fill(p, light) }
            }
            fill(ellipse(24, 17, 17.5, 13), body)
            fill(ellipse(17.5, 10.5, 6, 4), light)
        case .baobab:
            // A fat bottle of a trunk, three stubby branches, a small tuft on each.
            var bottle = Path()
            bottle.move(to: CGPoint(x: 16.5, y: 53))
            bottle.addCurve(to: CGPoint(x: 20, y: 21), control1: CGPoint(x: 15, y: 40), control2: CGPoint(x: 20.5, y: 33))
            bottle.addLine(to: CGPoint(x: 28, y: 21))
            bottle.addCurve(to: CGPoint(x: 31.5, y: 53), control1: CGPoint(x: 27.5, y: 33), control2: CGPoint(x: 33, y: 40))
            bottle.closeSubpath()
            fill(bottle, .color(Theme.trunk))
            for (x1, y1, x2, y2) in [(21.5, 22, 13.5, 14.5), (24, 22, 24, 11), (26.5, 22, 34.5, 14.5)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] {
                var branch = Path(); branch.move(to: CGPoint(x: x1, y: y1)); branch.addLine(to: CGPoint(x: x2, y: y2))
                wood(branch, 2.8)
            }
            fill(ellipse(12.5, 13, 8, 5.2), body)
            fill(ellipse(35.5, 13, 8, 5.2), body)
            fill(ellipse(24, 8.5, 8.5, 5.6), body)
            fill(ellipse(10.5, 11.5, 3, 1.8), light)
            fill(ellipse(21.5, 7, 3.4, 2), light)
        case .cedar:
            // Flat pads of foliage stepping up a bare trunk, one side then the other.
            fill(Path(CGRect(x: 22.7, y: 9, width: 2.6, height: 26)), .color(Theme.trunk))
            for (cx, cy, rx) in [(33, 31, 11), (15, 24.5, 12), (32, 17, 10.5), (23, 8.5, 9.5)] as [(CGFloat, CGFloat, CGFloat)] {
                fill(ellipse(cx, cy, rx, 4.6), body)
                fill(ellipse(cx - rx * 0.3, cy - 1.6, rx * 0.42, 1.5), light)
            }
        }
    }

    /// A closed shape from a start point followed by cubic segments (c1, c2, end), as flat x, y pairs.
    private func blob(_ v: [CGFloat]) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: v[0], y: v[1]))
        var i = 2
        while i + 5 < v.count {
            p.addCurve(to: CGPoint(x: v[i + 4], y: v[i + 5]), control1: CGPoint(x: v[i], y: v[i + 1]), control2: CGPoint(x: v[i + 2], y: v[i + 3]))
            i += 6
        }
        p.closeSubpath()
        return p
    }
}

// MARK: Where leaves sit

/// Up to four places a leaf sits on each kind of tree, and where its label goes on a person's page.
/// Measured in points from the middle of the big tree on that page ({heroWidth} wide); the small trees on the map scale the same places down.
/// A full crown carries leaves on the foliage; a withered tree has only branches, so they hang on the tips.
/// Palm: one on each of four fronds. Willow: two on the head, two on the strands. Baobab: the three tufts and the trunk. Cedar: one on each pad.
enum LeafSpots {
    /// leaf: where the leaf sits. labelX: where its label starts (negative = left of the tree). labelY: the label's height.
    typealias Spot = (leaf: CGSize, labelX: CGFloat, labelY: CGFloat)
    static let heroWidth: CGFloat = 190

    static func on(_ kind: TreeKind, withering: Bool) -> [Spot] {
        if withering { return onBranches }
        return switch kind {
        case .oak: onCanopy
        case .pine: onPine
        case .cypress: onCypress
        case .acacia: onAcacia
        case .palm: onPalm
        case .willow: onWillow
        case .baobab: onBaobab
        case .cedar: onCedar
        }
    }

    /// The same place in the tree's own 48 × 56 drawing units.
    static func unit(_ spot: Spot) -> CGPoint {
        CGPoint(x: 24 + spot.leaf.width * 48 / heroWidth, y: 28 + spot.leaf.height * 48 / heroWidth)
    }

    private static let onCanopy: [Spot] = [
        (CGSize(width: -40, height: -52), -74, -52), (CGSize(width: 24, height: -68), 56, -68),
        (CGSize(width: 50, height: -10), 86, -10), (CGSize(width: -46, height: 8), -84, 8),
    ]
    private static let onBranches: [Spot] = [
        (CGSize(width: -22, height: -56), -46, -60), (CGSize(width: 44, height: -32), 68, -32),
        (CGSize(width: -56, height: 12), -80, 12), (CGSize(width: 10, height: -54), 34, -74),
    ]
    private static let onPine: [Spot] = [
        (CGSize(width: -14, height: -58), -50, -62), (CGSize(width: 20, height: -24), 56, -26),
        (CGSize(width: -28, height: 12), -68, 12), (CGSize(width: 30, height: 20), 68, 24),
    ]
    private static let onCypress: [Spot] = [
        (CGSize(width: -10, height: -70), -48, -74), (CGSize(width: 12, height: -40), 52, -42),
        (CGSize(width: -14, height: -8), -54, -8), (CGSize(width: 12, height: 22), 52, 24),
    ]
    private static let onAcacia: [Spot] = [
        (CGSize(width: -46, height: -34), -84, -40), (CGSize(width: 2, height: -60), 40, -74),
        (CGSize(width: 46, height: -30), 86, -30), (CGSize(width: -12, height: -22), -64, -6),
    ]
    private static let onPalm: [Spot] = [
        (CGSize(width: -40, height: -66), -76, -76), (CGSize(width: 34, height: -74), 70, -84),
        (CGSize(width: 58, height: -34), 94, -24), (CGSize(width: -52, height: -30), -90, -20),
    ]
    private static let onWillow: [Spot] = [
        (CGSize(width: -32, height: -68), -70, -76), (CGSize(width: 32, height: -56), 72, -60),
        (CGSize(width: 50, height: 22), 88, 24), (CGSize(width: -50, height: 18), -88, 18),
    ]
    private static let onBaobab: [Spot] = [
        (CGSize(width: -46, height: -58), -84, -62), (CGSize(width: 0, height: -78), 38, -94),
        (CGSize(width: 46, height: -58), 84, -54), (CGSize(width: 0, height: 44), 44, 44),
    ]
    private static let onCedar: [Spot] = [
        (CGSize(width: -4, height: -78), -42, -86), (CGSize(width: 34, height: -44), 74, -44),
        (CGSize(width: -36, height: -14), -76, -14), (CGSize(width: 38, height: 12), 76, 14),
    ]
}

// MARK: Leaf

struct LeafIcon: View {
    var category: LeafCategory
    var size: CGFloat = 18
    /// A white edge this wide all round the leaf, for a leaf that sits on a tree: most leaves are green, and so is the tree.
    var edge: CGFloat = 0

    var body: some View {
        ZStack {
            if edge > 0 {
                ForEach(0..<8, id: \.self) { i in
                    let turn = Double(i) * .pi / 4
                    Image(category.asset).renderingMode(.template).resizable().scaledToFit()
                        .foregroundStyle(Theme.surface)
                        .offset(x: cos(turn) * edge, y: sin(turn) * edge)
                }
            }
            Image(category.asset).resizable().scaledToFit()
        }
        .frame(width: size, height: size)
        .accessibilityLabel("\(category.title) leaf")
    }
}

// MARK: Island

/// An isometric square island with one tree per person. Trees are buttons.
struct IslandTile: View {
    var trees: [(id: UUID, health: Health, name: String, kind: TreeKind, leaves: [LeafCategory])]
    var width: CGFloat = 170
    var selected: UUID?
    var onTap: ((UUID) -> Void)?
    @State private var grown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var n: Int { max(2, Int(Double(trees.count).squareRoot().rounded(.up))) }
    /// Plots along each side of the ground: one more than the trees use. The trees stand on the inner plots,
    /// so there is half a plot of open grass all the way round and no tree hangs over an edge.
    private var m: Int { n + 1 }
    private var a: CGFloat { width / CGFloat(2 * m) }      // half a cell, across
    private var b: CGFloat { a * 0.5 }                      // half a cell, down
    /// How deep the slab of earth under the grass is. Left out, it grows with the island (`depth`).
    var thickness: CGFloat?
    private var slab: CGFloat { thickness ?? Self.depth(width: width) }
    /// The earth under an island: about a fourteenth of its width. A plain share of the width, with no least depth,
    /// so an island stretched while you pinch and the same island laid out again at that size are the same picture.
    static func depth(width: CGFloat) -> CGFloat { width * 0.07 }
    private var treeWidth: CGFloat { min(a * 1.75, 110) }
    private var headroom: CGFloat { treeWidth * 0.95 }
    /// The height a tile of this width takes with this many trees, for callers that need it before building one.
    static func height(width: CGFloat, count: Int, thickness: CGFloat? = nil) -> CGFloat {
        let n = max(2, Int(Double(count).squareRoot().rounded(.up)))
        return min(width / CGFloat(2 * (n + 1)) * 1.75, 110) * 0.95 + width / 2 + (thickness ?? depth(width: width))
    }

    /// The tile's full height, and how far down it the middle of the ground sits.
    var height: CGFloat { headroom + width / 2 + slab }
    var groundMiddle: CGFloat { headroom + width / 4 }

    /// The plot a tree stands on. A full island uses every plot in turn; on any other, the empty plots are spread
    /// through the island, so it reads as a wood with clearings and not as a crowd at the back of an empty field.
    private func plot(_ index: Int) -> (i: Int, j: Int) {
        let cell = trees.count >= n * n ? index : index * n * n / max(trees.count, 1)
        return (cell % n, cell / n)
    }

    /// Where a point of the ground is drawn. `i` and `j` count plots across the two sides of the diamond;
    /// a whole number plus a half is the middle of a plot.
    private func ground(_ i: CGFloat, _ j: CGFloat) -> CGPoint {
        CGPoint(x: width / 2 + (i - j) * a, y: headroom + (i + j) * b)
    }

    /// Three steady numbers between 0 and 1 for one tree, taken from its id, so a tree stands in the same
    /// place and at the same size every time the island is drawn.
    private func chance(_ id: UUID) -> (CGFloat, CGFloat, CGFloat) {
        let u = id.uuid
        return (CGFloat(u.3 ^ u.9) / 255, CGFloat(u.5 ^ u.12) / 255, CGFloat(u.7 ^ u.14) / 255)
    }

    /// A tree's spot and size. Each tree keeps to its own plot, so none overlap, but stands off the plot's
    /// middle and is a little taller or shorter than its neighbours: a wood, not rows.
    private func stand(_ index: Int, _ id: UUID) -> (at: CGPoint, depth: CGFloat, width: CGFloat) {
        let (i, j) = plot(index)
        let (r1, r2, r3) = chance(id)
        let di = (r1 - 0.5) * 0.5, dj = (r2 - 0.5) * 0.5
        // The trees' plots start half a plot in from the ground's edge.
        let x = CGFloat(i) + 1 + di, y = CGFloat(j) + 1 + dj
        return (ground(x, y), x + y, treeWidth * (0.88 + r3 * 0.26))
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Canvas { ctx, _ in
                let top = CGPoint(x: width / 2, y: headroom), right = CGPoint(x: width, y: headroom + width / 4)
                let bottom = CGPoint(x: width / 2, y: headroom + width / 2), left = CGPoint(x: 0, y: headroom + width / 4)
                // The ground is a diamond with its corners rounded off, so it reads as a piece of land and not a floor tile.
                let corner = width * 0.07
                var ground = Path()
                ground.move(to: CGPoint(x: (top.x + right.x) / 2, y: (top.y + right.y) / 2))
                ground.addArc(tangent1End: right, tangent2End: bottom, radius: corner)
                ground.addArc(tangent1End: bottom, tangent2End: left, radius: corner)
                ground.addArc(tangent1End: left, tangent2End: top, radius: corner)
                ground.addArc(tangent1End: top, tangent2End: right, radius: corner)
                ground.closeSubpath()
                let edges = ground.boundingRect
                /// The ground pushed straight down by `depth`: the same outline lower, joined to the one above by a band.
                func slabPath(_ depth: CGFloat) -> Path {
                    var p = ground.offsetBy(dx: 0, dy: depth)
                    p.addRect(CGRect(x: edges.minX, y: left.y, width: edges.width, height: depth))
                    return p
                }
                // Earth under the island, darker on the side away from the light.
                ctx.fill(slabPath(slab), with: .color(Theme.soil))
                ctx.drawLayer { layer in
                    layer.clip(to: Path(CGRect(x: width / 2, y: 0, width: width / 2, height: height)))
                    layer.fill(slabPath(slab), with: .color(Theme.soilShade))
                }
                // Grass hangs a little way over the earth, then the lit top.
                ctx.fill(slabPath(slab * 0.3), with: .color(Theme.meadowEdge))
                ctx.fill(ground, with: .color(Theme.meadow))
                // No plot lines: the ground is one lawn, with a few patches of deeper grass so it is not flat colour.
                // The patches are placed by a fixed sequence, so they do not move when the island is drawn again.
                ctx.drawLayer { layer in
                    layer.clip(to: ground)
                    var seed: UInt64 = UInt64(n) &* 7919 &+ 17
                    func next() -> CGFloat {
                        seed = seed &* 6364136223846793005 &+ 1442695040888963407
                        return CGFloat((seed >> 33) % 1000) / 1000
                    }
                    for _ in 0..<(m * 2 + 1) {
                        let at = self.ground(next() * CGFloat(m), next() * CGFloat(m))
                        let w = a * (0.9 + next() * 1.1)
                        layer.fill(Path(ellipseIn: CGRect(x: at.x - w / 2, y: at.y - w / 4, width: w, height: w / 2)),
                                   with: .color(Theme.meadowEdge.opacity(0.32)))
                    }
                }
            }
            .frame(width: width, height: height)

            ForEach(Array(trees.enumerated()), id: \.element.id) { index, tree in
                let spot = stand(index, tree.id)
                let c = spot.at
                let h = spot.width * 56 / 48
                Button { onTap?(tree.id) } label: {
                    TreeView(health: tree.health, kind: tree.kind, width: spot.width, leaves: tree.leaves)
                        // A tree that needs water has a soft warm glow and a very small "!" just above it,
                        // so you can pick it out on the map without reading a count.
                        .shadow(color: tree.health.needsWater ? Theme.thirsty.opacity(0.85) : .clear, radius: tree.health.needsWater ? spot.width * 0.13 : 0)
                        .overlay(alignment: .top) {
                            if tree.health.needsWater {
                                let mark = min(max(spot.width * 0.22, 8), 15)
                                Text("!").font(.system(size: mark * 0.78, weight: .heavy, design: .rounded)).foregroundStyle(Theme.onAccent)
                                    .frame(width: mark, height: mark).background(Theme.alert, in: Circle())
                                    .offset(y: -mark * 0.3)
                                    .accessibilityHidden(true)
                            }
                        }
                        .background(alignment: .bottom) {
                            if selected == tree.id {
                                Ellipse().stroke(Theme.pine, lineWidth: 2).frame(width: spot.width * 0.8, height: spot.width * 0.3).offset(y: 2)
                            }
                        }
                }
                .buttonStyle(PressStyle())
                .allowsHitTesting(onTap != nil)
                .accessibilityLabel("\(tree.name), \(tree.health.title)")
                // Trees grow out of the ground one after another when the island appears.
                .scaleEffect(grown || reduceMotion ? 1 : 0.15, anchor: .bottom)
                .animation(.spring(response: 0.5, dampingFraction: 0.68).delay(Double(index) * 0.045), value: grown)
                .position(x: c.x, y: c.y - h / 2 + h * 0.06)
                .zIndex(Double(spot.depth))
            }
        }
        .frame(width: width, height: height)
        .onAppear { grown = true }
    }
}

// MARK: Small pieces

struct Chip: View {
    var title: String
    var selected = false
    var tint: Color = Theme.pine
    var leading: AnyView?
    var action: () -> Void

    var body: some View {
        // Picking a chip is a switch, so it gives the small tick you feel when a picker changes.
        Button { if !selected { Haptic.pick() }; action() } label: {
            HStack(spacing: 6) {
                if selected { Image(systemName: "checkmark").font(.system(size: 12, weight: .bold)) }
                if let leading { leading }
                Text(title).font(TextStyle.callout.font)
            }
            .foregroundStyle(selected ? Theme.onAccent : Theme.ink)
            .padding(.horizontal, 16).frame(minHeight: 36)
            .background(selected ? tint : Theme.sunken, in: Capsule())
            .tapArea(vertical: 4)
        }
        .buttonStyle(PressStyle())
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// The wide button pinned to the bottom of a screen.
struct BigButton: View {
    var title: String
    var tint: Color = Theme.pine
    var icon: String?
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon { Image(icon).renderingMode(.template) }
                Text(title).font(TextStyle.headline.font).lineLimit(1).minimumScaleFactor(0.8)
            }
            .foregroundStyle(Theme.onAccent)
            .frame(maxWidth: .infinity, minHeight: 46)
            .background(tint, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(PressStyle())
    }
}

/// Buttons give a little under the finger.
struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { Pressed(label: configuration.label, down: configuration.isPressed) }

    /// Down, the button squashes a little flatter than it narrows; released, it springs back past its size and settles.
    /// With Reduce Motion on it only dims.
    private struct Pressed: View {
        var label: Configuration.Label
        var down: Bool
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            label
                .scaleEffect(x: down && !reduceMotion ? 0.985 : 1, y: down && !reduceMotion ? 0.93 : 1)
                .opacity(down && reduceMotion ? 0.7 : 1)
                .animation(down ? .snappy(duration: 0.1) : .spring(response: 0.28, dampingFraction: 0.5), value: down)
        }
    }
}

/// A row in a list: the row darkens a little under the finger, the way a row in a system list does.
/// It comes on at once and fades off, so a quick tap still shows.
struct RowPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .overlay { Theme.ink.opacity(configuration.isPressed ? 0.07 : 0).allowsHitTesting(false) }
            .animation(configuration.isPressed ? nil : .easeOut(duration: 0.25), value: configuration.isPressed)
    }
}

/// A plain line you can tap that has no box of its own (a to-do, a contact line): its content dims under the finger.
struct DimPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.45 : 1)
            .animation(configuration.isPressed ? nil : .easeOut(duration: 0.25), value: configuration.isPressed)
    }
}

/// Zoom out and zoom in, for people who would rather tap than pinch.
struct ZoomControl: View {
    var canZoomOut: Bool
    var canZoomIn: Bool
    var zoomOut: () -> Void
    var zoomIn: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            button("minus", "Zoom out", canZoomOut, zoomOut)
            button("plus", "Zoom in", canZoomIn, zoomIn)
        }
        .background(Theme.surface, in: Capsule())
        .lift(.pill)
    }

    private func button(_ symbol: String, _ label: String, _ enabled: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.ink)
                .frame(width: 44, height: 36).opacity(enabled ? 1 : 0.3)
                .tapArea(vertical: 4)
        }
        .buttonStyle(PressStyle())
        .disabled(!enabled)
        .accessibilityLabel(label)
    }
}

/// A search box for a list on its own page: a magnifying glass, the words, and a button to clear them.
struct SearchBox: View {
    @Binding var text: String
    var label = "Search"

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").foregroundStyle(Theme.secondary)
            TextField(label, text: $text)
                .font(TextStyle.callout.font).foregroundStyle(Theme.ink)
                .submitLabel(.search)
                .textInputAutocapitalization(.never).autocorrectionDisabled()
            if !text.isEmpty {
                Button { text = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.secondary).tapArea(horizontal: 12, vertical: 12) }
                    .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 12).frame(minHeight: 36)
        .card(radius: 12)
    }
}

/// The + on the Forest page: a glass circle in the corner that opens two choices, a new tree or a new island.
/// The choices are the app's own short list, as wide as their words, with icons drawn like the tab bar's.
struct AddMenu: View {
    @Environment(AppState.self) private var app
    @Binding var open: Bool

    var body: some View {
        VStack(alignment: .trailing, spacing: 8) {
            if open {
                VStack(alignment: .leading, spacing: 0) {
                    choice("New tree") { Image("icon-sprout").renderingMode(.template) } action: { app.planting = true }
                    choice("New island") { IslandGlyph() } action: { app.namingIsland = true }
                }
                .padding(.vertical, 4)
                .fixedSize()
                .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .transition(.scale(scale: 0.9, anchor: .bottomTrailing).combined(with: .opacity))
            }
            Button { Haptic.pick(); withAnimation(.snappy) { open.toggle() } } label: {
                // The same size as the (i) in the other corner and as every other round glass button.
                Image(systemName: "plus").font(.system(size: 16, weight: .semibold)).foregroundStyle(Theme.ink)
                    .rotationEffect(.degrees(open ? 45 : 0))
                    .frame(width: 44, height: 44)
                    .glassEffect(.regular.interactive(), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(open ? "Close" : "Add")
        }
        .onDisappear { open = false }
    }

    private func choice(_ title: String, @ViewBuilder icon: () -> some View, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.snappy) { open = false }
            action()
        } label: {
            HStack(spacing: 10) {
                icon().foregroundStyle(Theme.ink).frame(width: 26, height: 26)
                Text(title).style(.callout)
            }
            .padding(.horizontal, 16).frame(minHeight: 44, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(DimPressStyle())
    }
}

/// A small island in outline, drawn with the same thin rounded line as the tab bar's icons.
struct IslandGlyph: View {
    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height
            var top = Path()
            top.move(to: CGPoint(x: w * 0.5, y: h * 0.2))
            top.addLine(to: CGPoint(x: w * 0.92, y: h * 0.44))
            top.addLine(to: CGPoint(x: w * 0.5, y: h * 0.68))
            top.addLine(to: CGPoint(x: w * 0.08, y: h * 0.44))
            top.closeSubpath()
            var side = Path()
            side.move(to: CGPoint(x: w * 0.08, y: h * 0.44))
            side.addLine(to: CGPoint(x: w * 0.08, y: h * 0.6))
            side.addLine(to: CGPoint(x: w * 0.5, y: h * 0.84))
            side.addLine(to: CGPoint(x: w * 0.92, y: h * 0.6))
            side.addLine(to: CGPoint(x: w * 0.92, y: h * 0.44))
            let line = StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round)
            ctx.stroke(top, with: .foreground, style: line)
            ctx.stroke(side, with: .foreground, style: line)
        }
        .frame(width: 24, height: 24)
        .accessibilityHidden(true)
    }
}

struct CircleIconButton: View {
    var systemName: String
    var label: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            // Round controls that float over a page (back, close, add, more) are the system's Liquid Glass,
            // which also gives them their own response to a press.
            Image(systemName: systemName).font(.system(size: 16, weight: .semibold)).foregroundStyle(Theme.ink)
                .frame(width: 44, height: 44).glassEffect(.regular.interactive(), in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

/// The "more" button at the top of a page. Edit and delete live here, away from the page's main action.
struct MoreMenu<Items: View>: View {
    var label: String
    @ViewBuilder var items: Items

    var body: some View {
        Menu { items } label: {
            Image(systemName: "ellipsis").font(.system(size: 16, weight: .semibold)).foregroundStyle(Theme.ink)
                .frame(width: 44, height: 44).glassEffect(.regular.interactive(), in: Circle())
        }
        .accessibilityLabel(label)
    }
}

extension View {
    /// Widens what can be tapped to at least 44 pt without changing how the control looks or what it pushes aside.
    /// Goes on a button's label, after its background.
    func tapArea(horizontal: CGFloat = 0, vertical: CGFloat = 0) -> some View {
        padding(.horizontal, horizontal).padding(.vertical, vertical).contentShape(Rectangle())
            .padding(.horizontal, -horizontal).padding(.vertical, -vertical)
    }
}

struct HealthBar: View {
    var health: Health

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<5, id: \.self) { i in
                Capsule().fill(i < health.bars ? health.color : Theme.sunken).frame(height: 8)
            }
        }
        .animation(.spring(duration: 0.6), value: health)
        .accessibilityElement()
        .accessibilityLabel("Health")
        .accessibilityValue(health.title)
    }
}

struct SectionTitle: View {
    var text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text).style(.headline).frame(maxWidth: .infinity, alignment: .leading)
            // A heading belongs to what follows it, so it sits further from what came before.
            .padding(.top, 10)
            .accessibilityAddTraits(.isHeader)
    }
}

/// The one person row, used on every list: the tree, the name over one line of detail, and at the
/// far end a value over its state ("7 wks" over "Withering", a date over a time). No chevron: the
/// whole row opens the person, and the far end is for what the row has to say.
struct PersonRow<Accessory: View>: View {
    var person: Person
    var health: Health
    var detail = ""
    var detailLines = 1
    var value = ""
    var state = ""
    /// Off when the row sits inside a card that has its own padding.
    var padded = true
    @ViewBuilder var accessory: Accessory

    var body: some View {
        HStack(spacing: 12) {
            TreeView(health: health, kind: person.treeKind, width: 36)
            // With a detail line the name and the value share a baseline. With none (someone planted without
            // "What they do"), the name sits level with the middle of the value and its state instead of floating at the top.
            HStack(alignment: detail.isEmpty ? .center : .firstTextBaseline, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(person.name).style(.headline).lineLimit(1).minimumScaleFactor(0.8)
                    if !detail.isEmpty {
                        Text(detail).style(.subhead, Theme.secondary).lineLimit(detailLines).multilineTextAlignment(.leading)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if !value.isEmpty || !state.isEmpty {
                    VStack(alignment: .trailing, spacing: 3) {
                        if !value.isEmpty { Text(value).style(.callout).monospacedDigit().lineLimit(1) }
                        if !state.isEmpty { Text(state).style(.footnote, Theme.secondary).lineLimit(1) }
                    }
                    .fixedSize()
                }
            }
            accessory
        }
        .padding(padded ? 14 : 0)
        .contentShape(Rectangle())
    }
}

extension PersonRow where Accessory == EmptyView {
    init(person: Person, health: Health, detail: String = "", detailLines: Int = 1,
         value: String = "", state: String = "", padded: Bool = true) {
        self.init(person: person, health: health, detail: detail, detailLines: detailLines,
                  value: value, state: state, padded: padded) { EmptyView() }
    }
}

extension Date {
    /// "Tue, Nov 17" for this year's dates, "Nov 4" style for older ones is fine too.
    var shortDay: String { formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()) }
    var monthDay: String { formatted(.dateTime.month(.abbreviated).day()) }
    var clock: String { formatted(date: .omitted, time: .shortened) }
}

/// Rows that belong together share one surface with a faint line between them, instead of a card each.
/// A card is for one thing you can pick up (a leaf, a person's summary); a list is a list.
struct RowGroup<Item, Row: View>: View {
    var items: [Item]
    @ViewBuilder var row: (Item) -> Row

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                if index > 0 { Rectangle().fill(Theme.sunken).frame(height: 1).padding(.leading, 14) }
                row(item)
            }
        }
        // Clipped, so a row that tints itself when picked keeps the group's corners.
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .lift(.card)
    }
}
