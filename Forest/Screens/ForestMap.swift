import SwiftUI

/// The forest as a world rather than a grid: islands float where they like, and you pinch
/// to zoom and drag to pan. At 1× the whole world fits the space it is given.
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

    static let maxScale: CGFloat = 2.6

    private struct Slot {
        var centre: CGPoint
        var width: CGFloat
    }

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
                    ZStack {
                        Ellipse().fill(Theme.mapWaterDeep.opacity(0.55))
                            .frame(width: width * 0.78, height: width * 0.15)
                            .offset(y: width * 0.25)
                        NavigationLink(value: Route.island(island.id)) {
                            IslandCell(island: island, width: width).matchedTransitionSource(id: island.id, in: zoomSpace)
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
                        VStack(spacing: -6) {
                            IslandTile(trees: [], width: slot.width * live).opacity(0.45)
                            Label("New island", systemImage: "plus").font(TextStyle.callout.font).foregroundStyle(Theme.pine)
                                .lineLimit(1).fixedSize()
                                .padding(.horizontal, 12).frame(minHeight: 32).background(Theme.surface, in: Capsule())
                                .shadow(color: .black.opacity(0.06), radius: 6, y: 2)
                        }
                    }
                    .buttonStyle(PressStyle())
                    .position(place(slot.centre, at: live, shift: shift, in: size))
                }
            }
            .frame(width: size.width, height: size.height)
            .contentShape(Rectangle())
            .clipped()
            .simultaneousGesture(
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
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.82)) {
                            scale = next
                            offset = clamped(offset, at: next, in: size)
                        }
                    }
            )
            .onChange(of: scale) { _, next in
                // The − and + buttons change the scale from outside; keep the world inside its edges.
                offset = clamped(offset, at: next, in: size)
            }
            .onAppear { floating = true }
        }
    }

    // MARK: Layout

    /// Where each island sits at 1×, plus one more slot for "New island". Two loose columns
    /// that zigzag down the screen, nudged off the lines so it never reads as a grid.
    private func slots(in size: CGSize) -> [Slot] {
        let count = store.islands.count + 1
        let rows = CGFloat((count + 1) / 2)
        let rowHeight = size.height / rows
        // An island cell is about 0.86 × its width tall, plus 36 pt of slab edge and label.
        let base = min(size.width * 0.44, (rowHeight * 0.94 - 36) / 0.86)
        return (0..<count).map { i in
            let col = i % 2, row = CGFloat(i / 2)
            let people = i < store.islands.count ? store.people(on: store.islands[i]).count : 0
            let width = base * (0.78 + 0.22 * min(CGFloat(people), 8) / 8)
            let x = size.width * (col == 0 ? 0.27 : 0.73) + nudge(i, 1) * size.width * 0.035
            let y = rowHeight * (row + 0.5) + (col == 0 ? -0.07 : 0.09) * rowHeight + nudge(i, 2) * rowHeight * 0.04
            return Slot(centre: CGPoint(x: x, y: y), width: width)
        }
    }

    /// A steady pseudo-random value in −1…1, so islands keep their places between launches.
    private func nudge(_ index: Int, _ salt: Double) -> CGFloat {
        let v = sin(Double(index + 1) * 12.9898 * salt) * 43_758.5453
        return CGFloat((v - v.rounded(.down)) * 2 - 1)
    }

    /// A 1× point moved to where it shows at the current zoom and pan (zooming about the centre).
    private func place(_ p: CGPoint, at scale: CGFloat, shift: CGSize, in size: CGSize) -> CGPoint {
        let cx = size.width / 2, cy = size.height / 2
        return CGPoint(x: cx + (p.x - cx) * scale + shift.width, y: cy + (p.y - cy) * scale + shift.height)
    }

    /// Stops the pan at the world's edges.
    private func clamped(_ offset: CGSize, at scale: CGFloat, in size: CGSize) -> CGSize {
        let maxX = size.width * (scale - 1) / 2, maxY = size.height * (scale - 1) / 2
        return CGSize(width: min(max(offset.width, -maxX), maxX), height: min(max(offset.height, -maxY), maxY))
    }
}
