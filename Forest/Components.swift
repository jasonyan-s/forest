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

    var body: some View {
        Canvas { ctx, size in
            let s = size.width / 48
            ctx.scaleBy(x: s, y: s)
            draw(in: &ctx)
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

        var trunk = Path()
        trunk.move(to: CGPoint(x: 22.4, y: 53)); trunk.addLine(to: CGPoint(x: 22.6, y: 34))
        trunk.addQuadCurve(to: CGPoint(x: 25.4, y: 34), control: CGPoint(x: 24, y: 31.5))
        trunk.addLine(to: CGPoint(x: 25.6, y: 53)); trunk.closeSubpath()
        ctx.fill(trunk, with: .color(Theme.trunk))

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

    /// The crown of a pine, a cypress or an acacia. A thirsty tree off the person page gets a smaller, amber one,
    /// shrunk towards the top of the trunk, the way the oak's does.
    private func crown(in ctx: inout GraphicsContext, full: Bool) {
        func ellipse(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Path {
            Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2))
        }
        let shrink = full ? CGAffineTransform.identity
            : CGAffineTransform(translationX: 24, y: 38).scaledBy(x: 0.82, y: 0.82).translatedBy(x: -24, y: -38)
        let body = GraphicsContext.Shading.color(health.color)
        let light = GraphicsContext.Shading.color(health == .healthy ? Theme.healthyLight : Theme.surface.opacity(0.28))
        func fill(_ path: Path, _ shading: GraphicsContext.Shading) { ctx.fill(path.applying(shrink), with: shading) }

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

// MARK: Leaf

struct LeafIcon: View {
    var category: LeafCategory
    var size: CGFloat = 18

    var body: some View {
        Image(category.asset).resizable().scaledToFit().frame(width: size, height: size)
            .accessibilityLabel("\(category.title) leaf")
    }
}

// MARK: Island

/// An isometric square island with one tree per person. Trees are buttons.
struct IslandTile: View {
    var trees: [(id: UUID, health: Health, name: String, kind: TreeKind)]
    var width: CGFloat = 170
    var selected: UUID?
    var onTap: ((UUID) -> Void)?
    @State private var grown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var n: Int { max(2, Int(Double(trees.count).squareRoot().rounded(.up))) }
    private var a: CGFloat { width / CGFloat(2 * n) }      // half a cell, across
    private var b: CGFloat { a * 0.5 }                      // half a cell, down
    /// How deep the slab's edge is. Small islands, like the ones on Paths, pass a thinner one.
    var thickness: CGFloat = 10
    private var treeWidth: CGFloat { min(a * 1.5, 110) }
    private var headroom: CGFloat { treeWidth * 0.95 }
    /// The height a tile of this width takes with this many trees, for callers that need it before building one.
    static func height(width: CGFloat, count: Int, thickness: CGFloat = 10) -> CGFloat {
        let n = max(2, Int(Double(count).squareRoot().rounded(.up)))
        return min(width / CGFloat(2 * n) * 1.5, 110) * 0.95 + width / 2 + thickness
    }

    /// The tile's full height, and how far down it the middle of the ground sits.
    var height: CGFloat { headroom + width / 2 + thickness }
    var groundMiddle: CGFloat { headroom + width / 4 }

    private func centre(_ i: Int, _ j: Int) -> CGPoint {
        CGPoint(x: width / 2 + CGFloat(i - j) * a, y: headroom + CGFloat(i + j + 1) * b)
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Canvas { ctx, _ in
                let top = CGPoint(x: width / 2, y: headroom), right = CGPoint(x: width, y: headroom + width / 4)
                let bottom = CGPoint(x: width / 2, y: headroom + width / 2), left = CGPoint(x: 0, y: headroom + width / 4)
                func quad(_ pts: [CGPoint]) -> Path { var p = Path(); p.addLines(pts); p.closeSubpath(); return p }
                func down(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x, y: p.y + thickness) }
                ctx.fill(quad([left, bottom, down(bottom), down(left)]), with: .color(Theme.shore))
                ctx.fill(quad([bottom, right, down(right), down(bottom)]), with: .color(Theme.shore.opacity(0.75)))
                ctx.fill(quad([top, right, bottom, left]), with: .color(Theme.meadow))
                var grid = Path()
                for k in 1..<n {
                    let t = CGFloat(k) / CGFloat(n)
                    grid.move(to: CGPoint(x: top.x + (right.x - top.x) * t, y: top.y + (right.y - top.y) * t))
                    grid.addLine(to: CGPoint(x: left.x + (bottom.x - left.x) * t, y: left.y + (bottom.y - left.y) * t))
                    grid.move(to: CGPoint(x: top.x + (left.x - top.x) * t, y: top.y + (left.y - top.y) * t))
                    grid.addLine(to: CGPoint(x: right.x + (bottom.x - right.x) * t, y: right.y + (bottom.y - right.y) * t))
                }
                ctx.stroke(grid, with: .color(Theme.shore.opacity(0.5)), lineWidth: width < 100 ? 0.5 : 1)
            }
            .frame(width: width, height: height)

            ForEach(Array(trees.enumerated()), id: \.element.id) { index, tree in
                let i = index % n, j = index / n
                let c = centre(i, j)
                let h = treeWidth * 56 / 48
                Button { onTap?(tree.id) } label: {
                    TreeView(health: tree.health, kind: tree.kind, width: treeWidth)
                        .background(alignment: .bottom) {
                            if selected == tree.id {
                                Ellipse().stroke(Theme.pine, lineWidth: 2).frame(width: treeWidth * 0.8, height: treeWidth * 0.3).offset(y: 2)
                            }
                        }
                }
                .buttonStyle(.plain)
                .allowsHitTesting(onTap != nil)
                .accessibilityLabel("\(tree.name), \(tree.health.title)")
                // Trees grow out of the ground one after another when the island appears.
                .scaleEffect(grown || reduceMotion ? 1 : 0.15, anchor: .bottom)
                .animation(.spring(response: 0.5, dampingFraction: 0.68).delay(Double(index) * 0.045), value: grown)
                .position(x: c.x, y: c.y - h / 2 + h * 0.06)
                .zIndex(Double(i + j))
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
        Button(action: action) {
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
                Text(title).font(TextStyle.headline.font)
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

struct CircleIconButton: View {
    var systemName: String
    var label: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName).font(.system(size: 16, weight: .semibold)).foregroundStyle(Theme.ink)
                .frame(width: 44, height: 44).background(Theme.sunken, in: Circle())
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
                .frame(width: 44, height: 44).background(Theme.sunken, in: Circle())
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
                    Text(person.name).style(.headline).lineLimit(1)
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
