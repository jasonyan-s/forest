import SwiftUI

/// The forest as a world rather than a grid: islands float where they like, and you pinch
/// to zoom and drag to pan. At 1× the whole world fits the space it is given. The world is
/// not clipped to that space: zoomed in, islands drift under the header and legend, which fade them out.
struct ForestMap: View {
    @Environment(ForestStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var zoomSpace: Namespace.ID
    @Binding var scale: CGFloat
    @Binding var offset: CGSize
    var onNewIsland: () -> Void

    @GestureState private var pinch: CGFloat = 1
    @GestureState private var drag: CGSize = .zero
    @State private var floating = false
    @State private var scaleSetByPinch = false
    // Trees are laid out at `drawn`. While you pinch, or a zoom animates, each island is only scaled as a
    // picture, which costs nothing per frame however many trees there are. Once the zoom settles the islands
    // are laid out again at the new size, one per frame (`moved` counts them), so they turn sharp without a stutter.
    @State private var drawn: CGFloat = 1
    @State private var settlingTo: CGFloat = 1
    @State private var moved = 0

    static let maxScale: CGFloat = 2.4

    private struct Slot {
        var centre: CGPoint
        var width: CGFloat
    }

    /// The last layout worked out, kept so dragging and pinching do not work it out again on every frame.
    private final class SlotCache {
        var key = ""
        var slots: [Slot] = []
    }
    @State private var cache = SlotCache()

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let live = min(max(scale * pinch, 1), Self.maxScale)
            let shift = clamped(CGSize(width: offset.width + drag.width, height: offset.height + drag.height), at: live, in: size)
            let slots = slots(in: size)

            ZStack {
                ForEach(Array(store.islands.enumerated()), id: \.element.id) { index, island in
                    let slot = slots[index]
                    let width = slot.width * live
                    let count = store.people(on: island).count
                    let laidOut = slot.width * (index < moved ? settlingTo : drawn)
                    let stretch = width / laidOut
                    ZStack {
                        Ellipse().fill(Theme.mapShade.opacity(0.55))
                            .frame(width: width * 0.78, height: width * 0.15)
                            .offset(y: width * 0.25)
                        NavigationLink(value: Route.island(island.id)) {
                            VStack(spacing: -6) {
                                IslandTrees(island: island, width: laidOut).equatable()
                                    .scaleEffect(stretch, anchor: .bottom)
                                IslandLabel(name: island.name, count: count)
                            }
                            // The tile grows upward from its bottom edge; this keeps the whole cell centred on its spot.
                            .offset(y: IslandTile.height(width: laidOut, count: count) * (stretch - 1) / 2)
                            .matchedTransitionSource(id: island.id, in: zoomSpace)
                            .accessibilityElement(children: .combine)
                            .accessibilityLabel("\(island.name), \(count) people")
                        }
                        .buttonStyle(PressStyle())
                        // Each island bobs a little, out of step with its neighbours.
                        .offset(y: floating ? -3 : 3)
                        .animation(reduceMotion ? nil : .easeInOut(duration: 2.2 + Double(index % 4) * 0.35).repeatForever(autoreverses: true), value: floating)
                    }
                    .position(place(slot.centre, at: live, shift: shift, in: size))
                }

                if let slot = slots.last {
                    Button(action: onNewIsland) {
                        // Smaller than a real island: it is an option, not a place.
                        VStack(spacing: -4) {
                            IslandTile(trees: [], width: slot.width * live, thickness: 6).opacity(0.45)
                            Label("New island", systemImage: "plus").font(TextStyle.footnote.font.weight(.medium)).foregroundStyle(Theme.pine)
                                .lineLimit(1).fixedSize()
                                .padding(.horizontal, 10).frame(minHeight: 28).background(Theme.surface, in: Capsule())
                                .shadow(color: .black.opacity(0.06), radius: 5, y: 2)
                        }
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressStyle())
                    .position(place(slot.centre, at: live, shift: shift, in: size))
                }
            }
            .frame(width: size.width, height: size.height)
            .contentShape(Rectangle())
            // High priority, so a drag that starts on an island or a tree pans the map instead of
            // opening it when the finger lifts. A tap never moves 8 pt, so it still reaches the button.
            .highPriorityGesture(
                DragGesture(minimumDistance: 8)
                    .updating($drag) { value, state, _ in state = value.translation }
                    .onEnded { value in
                        offset = clamped(CGSize(width: offset.width + value.translation.width, height: offset.height + value.translation.height), at: scale, in: size)
                    }
            )
            .simultaneousGesture(
                MagnifyGesture()
                    .updating($pinch) { value, state, _ in state = value.magnification }
                    .onEnded { value in
                        let next = min(max(scale * value.magnification, 1), Self.maxScale)
                        scaleSetByPinch = true
                        // The zoom is already where the fingers left it, so only the pan eases back into bounds.
                        scale = next
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.82)) {
                            offset = clamped(offset, at: next, in: size)
                        }
                    }
            )
            .onChange(of: scale) { old, next in
                if scaleSetByPinch { scaleSetByPinch = false; return }
                // The − and + buttons changed the scale. Zooming in lands on the island nearest the
                // middle of the view, so you never zoom into empty ground; zooming out keeps the view in bounds.
                if next > old, let nearest = nearestSlot(slots, at: old, in: size) {
                    let cx = size.width / 2, cy = size.height / 2, spread = spread(next)
                    offset = clamped(CGSize(width: -(nearest.centre.x - cx) * spread, height: -(nearest.centre.y - cy) * spread), at: next, in: size)
                } else {
                    offset = clamped(offset, at: next, in: size)
                }
            }
            .onAppear { floating = true }
            .task(id: scale) {
                guard abs(scale - drawn) > 0.001 else { return }
                // Wait for the zoom animation to finish before touching the layout.
                try? await Task.sleep(for: .milliseconds(480))
                guard !Task.isCancelled else { return }
                var quiet = Transaction()
                quiet.disablesAnimations = true
                withTransaction(quiet) { settlingTo = scale; moved = 0 }
                for done in 1...max(store.islands.count, 1) {
                    withTransaction(quiet) { moved = done }
                    try? await Task.sleep(for: .milliseconds(20))
                }
                withTransaction(quiet) { drawn = settlingTo; moved = 0 }
            }
        }
    }

    // MARK: Layout

    /// Where each island sits at 1×, plus one more, smaller, slot for "New island".
    ///
    /// No rows and no columns. Islands start on a sunflower spiral out from the middle of the screen
    /// (each one a golden angle round from the last), then push each other apart until none overlap,
    /// staying inside the screen. If they cannot all fit, every island shrinks a little and it tries again.
    /// Nothing here is random, so islands keep their places between launches.
    private func slots(in size: CGSize) -> [Slot] {
        let people = store.islands.map { store.people(on: $0).count }
        let key = "\(size.width)x\(size.height):\(people)"
        if cache.key == key { return cache.slots }

        let count = people.count + 1
        let top: CGFloat = 14, bottom: CGFloat = 12, side: CGFloat = 10    // clear of the header's fade, the legend and the edges
        let area = CGRect(x: side, y: top, width: size.width - side * 2, height: size.height - top - bottom)
        // Fuller islands are a little bigger; "New island" is an option, not a place, so it is the smallest.
        let relative: [CGFloat] = (0..<count).map { $0 < people.count ? 0.78 + 0.22 * min(CGFloat(people[$0]), 8) / 8 : 0.5 }

        // Small enough that an island can sit in the middle of the screen with others either side of it,
        // above and below. Any bigger and a phone only has room for two columns.
        var base = min(size.width * 0.37, area.height * 0.3)
        var best: [Slot] = []
        for _ in 0..<16 {
            let widths = relative.map { $0 * base }
            // Each island claims an oval: its width across, and its trees, slab and label down.
            let rx = widths.map { $0 * 0.54 }, ry = widths.map { ($0 * 0.86 + 36) * 0.5 }
            var at: [CGPoint] = (0..<count).map { i in
                let r = (Double(i) + 0.6) / Double(count), angle = Double(i) * 2.399_963 + 2.2
                return CGPoint(x: area.midX + cos(angle) * r.squareRoot() * (area.width / 2 - rx[i]),
                               y: area.midY + sin(angle) * r.squareRoot() * (area.height / 2 - ry[i]))
            }
            // A spiral bunches in the middle of a tall screen. Keep each island's side of the screen, but
            // spread them down the whole height in the order the spiral put them, so the top and bottom are used.
            let order = (0..<count).sorted { at[$0].y < at[$1].y }
            for (rank, i) in order.enumerated() {
                let spread = area.minY + ry[i] + (area.height - ry[i] * 2) * CGFloat(rank) / CGFloat(max(count - 1, 1))
                at[i].y = at[i].y * 0.5 + spread * 0.5
            }
            var worst: CGFloat = 0
            for _ in 0..<160 {
                worst = 0
                for i in 0..<count {
                    for j in (i + 1)..<max(count, i + 1) {
                        // Two islands on exactly the same spot still need a direction to part in.
                        let dx = at[j].x - at[i].x, dy = at[j] == at[i] ? 0.5 : at[j].y - at[i].y
                        let d = hypot(dx / (rx[i] + rx[j]), dy / (ry[i] + ry[j]))
                        guard d < 1 else { continue }
                        worst = max(worst, 1 - d)
                        let move = (1 - d) / (2 * max(d, 0.05)) * 0.7
                        at[i].x -= dx * move; at[i].y -= dy * move
                        at[j].x += dx * move; at[j].y += dy * move
                    }
                }
                for i in 0..<count {
                    at[i].x = min(max(at[i].x, area.minX + rx[i]), area.maxX - rx[i])
                    at[i].y = min(max(at[i].y, area.minY + ry[i]), area.maxY - ry[i])
                }
                if worst < 0.02 { break }
            }
            best = (0..<count).map { Slot(centre: at[$0], width: widths[$0]) }
            if worst < 0.03 { break }
            base *= 0.94
        }
        cache.key = key
        cache.slots = best
        return best
    }

    /// How far apart islands move as you zoom. Less than the zoom itself, so islands grow
    /// faster than the space between them and a zoomed view stays full.
    private func spread(_ scale: CGFloat) -> CGFloat { 1 + (scale - 1) * 0.6 }

    /// A 1× point moved to where it shows at the current zoom and pan (zooming about the centre).
    private func place(_ p: CGPoint, at scale: CGFloat, shift: CGSize, in size: CGSize) -> CGPoint {
        let cx = size.width / 2, cy = size.height / 2, spread = spread(scale)
        return CGPoint(x: cx + (p.x - cx) * spread + shift.width, y: cy + (p.y - cy) * spread + shift.height)
    }

    /// The island whose 1× position is closest to what is in the middle of the view right now.
    private func nearestSlot(_ slots: [Slot], at scale: CGFloat, in size: CGSize) -> Slot? {
        let cx = size.width / 2, cy = size.height / 2, spread = spread(scale)
        let middle = CGPoint(x: cx - offset.width / spread, y: cy - offset.height / spread)
        return slots.dropLast().min { hypot($0.centre.x - middle.x, $0.centre.y - middle.y) < hypot($1.centre.x - middle.x, $1.centre.y - middle.y) }
    }

    /// Stops the pan once the outermost islands are fully in view, with a little room to spare.
    private func clamped(_ offset: CGSize, at scale: CGFloat, in size: CGSize) -> CGSize {
        guard scale > 1.001 else { return .zero }
        let spread = spread(scale)
        // Islands grow faster than they spread, so the edge ones need extra room to come fully on screen.
        let extra = size.width * 0.22 * (scale - spread) + 20
        let maxX = size.width * (spread - 1) / 2 + extra, maxY = size.height * (spread - 1) / 2 + extra
        return CGSize(width: min(max(offset.width, -maxX), maxX), height: min(max(offset.height, -maxY), maxY))
    }
}
