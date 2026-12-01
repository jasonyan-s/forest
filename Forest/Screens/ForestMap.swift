import SwiftUI

/// The forest as a world you move around in, the way a park-building game lets you move over its islands.
/// It opens zoomed in, with the biggest island filling a good part of the screen and its neighbours running
/// off the edges. Drag to move over it (a flick glides on a little), pinch to zoom about the spot between
/// your fingers, and pinch all the way out to see every island at once. Past the edge the map keeps following
/// the finger, less and less, and springs back when you let go. The world is not clipped: islands drift under the header.
struct ForestMap: View {
    @Environment(ForestStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var zoomSpace: Namespace.ID
    @Binding var scale: CGFloat
    @Binding var offset: CGSize
    /// False until the map has picked its opening zoom. Held by the page, so coming back from an island or a search
    /// keeps the view you left. A caller that sets the zoom itself (the frame-rate test) leaves this out.
    @Binding var framed: Bool
    /// Leave out where there is nothing to add an island to, and the button is not shown.
    var onNewIsland: (() -> Void)?

    init(zoomSpace: Namespace.ID, scale: Binding<CGFloat>, offset: Binding<CGSize>, framed: Binding<Bool> = .constant(true),
         onNewIsland: (() -> Void)? = nil) {
        self.zoomSpace = zoomSpace
        _scale = scale
        _offset = offset
        _framed = framed
        self.onNewIsland = onNewIsland
        // Trees start laid out at the zoom the map opens at, so a map that comes back zoomed in is sharp from its first frame.
        _drawn = State(initialValue: scale.wrappedValue)
        _settlingTo = State(initialValue: scale.wrappedValue)
    }

    /// A pinch in progress: how far it has zoomed and the spot it started at, in the map's own space.
    /// The zoom holds that spot still under the fingers.
    private struct Pinch: Equatable {
        var by: CGFloat
        var at: CGPoint
    }
    // The live pan and pinch are ordinary state, set as the fingers move and folded into `offset` and `scale`
    // in the same update that clears them. Kept as gesture state they reset on their own, a frame before or
    // after the map took the new values, and that frame showed the map somewhere else.
    @State private var zoom: Pinch?
    @State private var pan: CGSize = .zero
    /// True while a drag is feeding `pan`.
    @State private var panning = false
    /// Where the drag in progress began, and the drag a pinch has taken over. A drag that overlaps a pinch is the
    /// pinching fingers moving; it is ignored until every finger is up, so lifting one finger first cannot throw the map.
    @State private var dragStart: CGPoint?
    @State private var spentDrag: CGPoint?
    /// Only used to notice a gesture that was cancelled, which never reports that it ended.
    @GestureState private var fingersPanning = false
    @GestureState private var fingersPinching = false
    /// The island you are holding, if any. Hold one for a moment and it lifts; then a drag moves that island
    /// instead of the map, and it stays where you let go.
    @State private var lifted: UUID?
    /// How far the lifted island has been carried. Back to nil the moment the finger lifts or the touch is cancelled.
    @GestureState private var carry: CGSize?
    @State private var floating = false
    @State private var scaleSetByPinch = false
    // Trees are laid out at `drawn`. While you pinch, or a zoom animates, each island is only scaled as a
    // picture, which costs nothing per frame however many trees there are. Once the zoom settles the islands
    // are laid out again at the new size, one per frame (`moved` counts them), so they turn sharp without a stutter.
    @State private var drawn: CGFloat = 1
    @State private var settlingTo: CGFloat = 1
    @State private var moved = 0

    static let maxScale: CGFloat = 3.2
    /// How much of the screen's width the biggest island takes when the map first opens.
    private static let opening: CGFloat = 0.72
    /// How the map comes to rest: after a pull past the edge, and when a pinch ends out of bounds.
    private static let settle = Animation.spring(response: 0.5, dampingFraction: 0.86)

    private struct Slot {
        var centre: CGPoint
        var width: CGFloat
        /// The zoom the islands were packed for, and the one the map opens at. Labels are full size from here up.
        var home: CGFloat = 1
    }

    /// Layouts already worked out, by screen size and forest. Shared by every map, so the work is not
    /// done again on each frame of a drag, nor each time you come back to the Forest tab.
    @MainActor private static var layouts: [String: [Slot]] = [:]
    /// The layout on screen. While a new one is being worked out the old one stays, so nothing jumps to the middle.
    @State private var shown: [Slot] = []

    /// The gentle bob starts once the islands have settled. Started with the layout, its endless animation
    /// would also catch the islands' first move into place and replay it.
    private func startBobbing() async {
        guard !floating else { return }
        try? await Task.sleep(for: .milliseconds(450))
        floating = true
    }

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let live = min(max(scale * (zoom?.by ?? 1), 1), Self.maxScale)
            // A drag pans the map, unless an island is lifted: then the map holds still and the island moves.
            let move = lifted == nil ? pan : .zero
            let held = anchored(offset, from: scale, to: live, about: zoom?.at, in: size)
            let shift = banded(CGSize(width: held.width + move.width, height: held.height + move.height), at: live, in: size)
            let plan = plan(in: size)
            let slots = Self.layouts[plan.key] ?? shown

            ZStack {
                ForEach(Array(store.islands.enumerated()), id: \.element.id) { index, island in
                    // An island with no place yet is not drawn at all. Drawn early it would be built small in the middle,
                    // then slide and resize to its place, and its trees would fly across the tile as it grew.
                    if index < slots.count {
                    // An island you have moved sits where you left it; the rest sit where the map put them.
                    let placed = slots[index]
                    let slot = Slot(centre: island.spotX.flatMap { x in island.spotY.map { CGPoint(x: x * size.width, y: $0 * size.height) } } ?? placed.centre,
                                    width: placed.width, home: placed.home)
                    // Zoomed out past the opening zoom, the name shrinks with its island so it does not cover the neighbours.
                    let labelScale = min(1, max(0.5, live / max(slot.home, 1)))
                    let held = lifted == island.id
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
                                IslandLabel(name: island.name, count: count).scaleEffect(labelScale, anchor: .top)
                            }
                            // The tile grows upward from its bottom edge; this keeps the whole cell centred on its spot.
                            .offset(y: IslandTile.height(width: laidOut, count: count) * (stretch - 1) / 2)
                            .matchedTransitionSource(id: island.id, in: zoomSpace)
                            .accessibilityElement(children: .combine)
                            .accessibilityLabel("\(island.name), \(count) people")
                        }
                        .buttonStyle(PressStyle())
                        // Letting go of a lifted island drops it; it must not also open it.
                        .disabled(held)
                        // Hold for a moment to lift the island. The drag that follows is the map's own drag (below), which moves the lifted island.
                        // Hold for a moment to lift the island, then drag: this one gesture carries it and drops it.
                        // While an island is lifted the map's own drag and pinch are switched off (below), so they cannot take the touch.
                        .simultaneousGesture(
                            LongPressGesture(minimumDuration: 0.4, maximumDistance: 10)
                                .sequenced(before: DragGesture(minimumDistance: 0, coordinateSpace: .global))
                                .updating($carry) { value, state, _ in
                                    if case .second(true, let move) = value { state = move?.translation ?? .zero }
                                }
                                .onChanged { value in
                                    if case .second = value, lifted == nil {
                                        Haptic.tap()
                                        withAnimation(.snappy(duration: 0.2)) { lifted = island.id }
                                    }
                                }
                                .onEnded { value in
                                    guard case .second(true, let move?) = value else { return }
                                    let far = abs(move.translation.width) + abs(move.translation.height) > 6
                                    if far {
                                        // Drop it where the finger left it, as a share of the map so it survives a relaunch.
                                        let spread = spread(scale)
                                        store.moveIsland(island.id, toX: (slot.centre.x + move.translation.width / spread) / size.width,
                                                         y: (slot.centre.y + move.translation.height / spread) / size.height)
                                        Haptic.done()
                                    }
                                }
                        )
                        // Each island bobs a little, out of step with its neighbours.
                        .offset(y: floating ? -3 : 3)
                        .animation(reduceMotion ? nil : .easeInOut(duration: 2.2 + Double(index % 4) * 0.35).repeatForever(autoreverses: true), value: floating)
                    }
                    // Lifted, it grows a touch and follows the finger.
                    .scaleEffect(held ? 1.07 : 1)
                    .position(place(slot.centre, at: live, shift: shift, in: size))
                    .offset(held ? carry ?? .zero : .zero)
                    .zIndex(held ? 10 : 0)
                    .transition(.opacity)
                    }
                }

                // An empty forest starts with one ghost island in the middle and the button under it.
                if store.islands.isEmpty, let onNewIsland {
                    VStack(spacing: 10) {
                        IslandTile(trees: [], width: 120, thickness: 8).opacity(0.45)
                        NewIslandButton(action: onNewIsland)
                    }
                    .position(x: size.width / 2, y: size.height / 2)
                }
            }
            .frame(width: size.width, height: size.height)
            .contentShape(Rectangle())
            // High priority, so a drag or a pinch that starts on an island or a tree moves the map instead of
            // opening the island when the fingers lift. A tap never moves 8 pt, so it still reaches the button.
            // Drag and pinch are one gesture here: left as two, a pinch with a finger on an island opened that island.
            .highPriorityGesture(
                DragGesture(minimumDistance: 8)
                    .updating($fingersPanning) { _, state, _ in state = true }
                    .onChanged { value in
                        dragStart = value.startLocation
                        if zoom != nil {
                            spentDrag = value.startLocation
                        } else if spentDrag != nil, spentDrag != value.startLocation {
                            spentDrag = nil     // a new drag, begun after the pinch was over
                        }
                        let counts = spentDrag == nil
                        panning = counts
                        pan = counts ? value.translation : .zero
                    }
                    .onEnded { value in
                        let spent = spentDrag == value.startLocation || zoom != nil
                        dragStart = nil
                        if spentDrag == value.startLocation { spentDrag = nil }
                        guard panning, !spent else { return }
                        var move = value.translation
                        // A flick carries the map on a little way; a slow drag stops where the finger does.
                        if !reduceMotion {
                            let glide = CGSize(width: value.predictedEndTranslation.width - move.width, height: value.predictedEndTranslation.height - move.height)
                            if hypot(glide.width, glide.height) > 24 { move.width += glide.width; move.height += glide.height }
                        }
                        endPan(by: move, in: size)
                    }
                .simultaneously(with:
                MagnifyGesture()
                    .updating($fingersPinching) { _, state, _ in state = true }
                    .onChanged { value in
                        if zoom == nil {
                            // A pinch that starts in the middle of a drag keeps what the drag has moved so far, then takes over.
                            var quiet = Transaction()
                            quiet.disablesAnimations = true
                            withTransaction(quiet) {
                                if panning { offset = CGSize(width: offset.width + pan.width, height: offset.height + pan.height) }
                                pan = .zero; panning = false
                                spentDrag = dragStart
                                zoom = Pinch(by: value.magnification, at: value.startLocation)
                            }
                        } else {
                            zoom?.by = value.magnification
                        }
                    }
                    .onEnded { value in endPinch(Pinch(by: value.magnification, at: value.startLocation), in: size) }
                ),
                // Off while an island is lifted, so the lifted island's own drag is the only thing following the finger.
                isEnabled: lifted == nil
            )
            // A gesture the system cancels (a call comes in, the app goes to the background) never says it ended.
            // These finish it from the last values seen, so the map is never left half way.
            .onChange(of: fingersPinching) { _, down in
                if !down, let zoom { endPinch(zoom, in: size) }
            }
            .onChange(of: fingersPanning) { _, down in
                if !down, panning { endPan(by: pan, in: size) }
                if !down { dragStart = nil }
            }
            // The finger has lifted (or the touch was cancelled): whatever was lifted is down again.
            .onChange(of: carry == nil) { _, down in
                if down, lifted != nil { withAnimation(.snappy(duration: 0.2)) { lifted = nil } }
            }
            .onChange(of: scale) { old, next in
                if scaleSetByPinch { scaleSetByPinch = false; return }
                // The − and + buttons changed the scale. Zooming in lands on the island nearest the
                // middle of the view, so you never zoom into empty ground; zooming out keeps the view in bounds.
                if next > old, let nearest = nearestSlot(slots, at: old, in: size) {
                    let cx = size.width / 2, cy = size.height / 2, spread = spread(next)
                    offset = clamped(CGSize(width: -(nearest.centre.x - cx) * spread, height: -(nearest.centre.y - cy) * spread), at: next, in: size)
                } else {
                    // All the way out shows the whole forest again, centred.
                    offset = next <= 1.001 ? .zero : clamped(offset, at: next, in: size)
                }
            }
            // Working out where the islands go takes a moment for a big forest. It happens off the main thread,
            // so the page answers at once and the islands settle into place when the answer arrives.
            .task(id: plan.key) {
                if let known = Self.layouts[plan.key] { frame(known, in: plan.area); shown = known; await startBobbing(); return }
                let opening = Self.opening, most = Self.maxScale
                let packed = await Task.detached(priority: .userInitiated) {
                    IslandCluster.arrange(people: plan.people, labels: plan.labels, in: plan.area, opening: opening, most: most)
                }.value
                guard !Task.isCancelled else { return }
                let fresh = packed.spots.map { Slot(centre: $0.centre, width: $0.width, home: packed.zoom) }
                if Self.layouts.count > 12 { Self.layouts.removeAll() }
                Self.layouts[plan.key] = fresh
                frame(fresh, in: plan.area)
                // The first time, the islands fade in at their places: nothing slides in from anywhere.
                // After that (an island added or removed) the others glide to their new places.
                withAnimation(shown.isEmpty || reduceMotion ? .easeOut(duration: 0.3) : .spring(response: 0.5, dampingFraction: 0.82)) { shown = fresh }
                await startBobbing()
            }
            // "New island" is an option, not a place: it stays at the bottom, in the middle, while the world moves under it.
            .overlay(alignment: .bottom) {
                if !store.islands.isEmpty, let onNewIsland {
                    NewIslandButton(action: onNewIsland).padding(.bottom, 2)
                }
            }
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

    /// What a layout depends on, and a key that changes only when one of those does: the screen, how many
    /// people each island holds, and how wide each name is. The grouping itself is worked out in `IslandCluster`.
    private func plan(in size: CGSize) -> (key: String, people: [Int], labels: [CGFloat], area: CGRect) {
        let people = store.islands.map { store.people(on: $0).count }
        // Roughly how wide each name pill is: the padding, the name and the head count.
        let labels = zip(store.islands, people).map { CGFloat(40 + $0.name.count * 6 + String($1).count * 9) }
        let top: CGFloat = 14, bottom: CGFloat = 48, side: CGFloat = 10   // clear of the header's fade, the New island button and the edges
        let area = CGRect(x: side, y: top, width: size.width - side * 2, height: size.height - top - bottom)
        return ("\(size.width)x\(size.height):\(people):\(labels)", people, labels, area)
    }

    /// How far apart islands move as you zoom: exactly as much as they grow, so zooming is like moving closer
    /// to one fixed world and no island ever grows into its neighbour.
    private func spread(_ scale: CGFloat) -> CGFloat { scale }

    /// A drag is over: the map takes what the drag moved, in the same update that clears the live pan, and eases
    /// into bounds. Inside its bounds the map stays where it lands; pulled past them, it springs back to the edge.
    private func endPan(by move: CGSize, in size: CGSize) {
        withAnimation(Self.settle) {
            offset = clamped(CGSize(width: offset.width + move.width, height: offset.height + move.height), at: scale, in: size)
            pan = .zero
            panning = false
        }
    }

    /// A pinch is over. First the map takes the zoom and the pan exactly as the fingers left them, with no animation,
    /// so nothing moves; then only the pan eases back into bounds.
    private func endPinch(_ pinch: Pinch, in size: CGSize) {
        let next = min(max(scale * pinch.by, 1), Self.maxScale)
        // The spot between the fingers stays where it was, so the pan moves with the zoom.
        let landed = anchored(offset, from: scale, to: next, about: pinch.at, in: size)
        var quiet = Transaction()
        quiet.disablesAnimations = true
        withTransaction(quiet) {
            // Only when the pinch really changes the scale; otherwise nothing clears the flag and the next + tap is ignored.
            scaleSetByPinch = next != scale
            scale = next
            offset = landed
            zoom = nil
        }
        withAnimation(Self.settle) {
            // Pinched all the way out, the whole forest comes to the middle: that view is for seeing everything.
            offset = next <= 1.02 ? .zero : clamped(landed, at: next, in: size)
        }
    }

    /// The zoom the map opens at: the biggest island takes a good part of the screen's width. Done once, before the
    /// islands first show, and without animation, so they fade in already at that size.
    private func frame(_ slots: [Slot], in area: CGRect) {
        guard !framed, let home = slots.first?.home else { return }
        var quiet = Transaction()
        quiet.disablesAnimations = true
        withTransaction(quiet) {
            framed = true
            scaleSetByPinch = home != scale
            scale = home; offset = .zero
            drawn = home; settlingTo = home; moved = 0
        }
    }

    /// The pan that keeps one spot of the map still while the zoom goes from one scale to another.
    /// With no spot given the zoom is about the middle of the map, as before.
    private func anchored(_ offset: CGSize, from old: CGFloat, to new: CGFloat, about spot: CGPoint?, in size: CGSize) -> CGSize {
        guard let spot, old > 0, abs(new - old) > 0.0001 else { return offset }
        let ratio = spread(new) / spread(old)
        return CGSize(width: (spot.x - size.width / 2) * (1 - ratio) + offset.width * ratio,
                      height: (spot.y - size.height / 2) * (1 - ratio) + offset.height * ratio)
    }

    /// A 1× point moved to where it shows at the current zoom and pan (zooming about the centre).
    private func place(_ p: CGPoint, at scale: CGFloat, shift: CGSize, in size: CGSize) -> CGPoint {
        let cx = size.width / 2, cy = size.height / 2, spread = spread(scale)
        return CGPoint(x: cx + (p.x - cx) * spread + shift.width, y: cy + (p.y - cy) * spread + shift.height)
    }

    /// The island whose 1× position is closest to what is in the middle of the view right now.
    private func nearestSlot(_ slots: [Slot], at scale: CGFloat, in size: CGSize) -> Slot? {
        let cx = size.width / 2, cy = size.height / 2, spread = spread(scale)
        let middle = CGPoint(x: cx - offset.width / spread, y: cy - offset.height / spread)
        return slots.min { hypot($0.centre.x - middle.x, $0.centre.y - middle.y) < hypot($1.centre.x - middle.x, $1.centre.y - middle.y) }
    }

    /// How far the map can be panned each way at this zoom: until the outermost islands are fully in view,
    /// with a little room to spare. Zoomed all the way out there is still some room, so a drag always moves the map.
    private func reach(at scale: CGFloat, in size: CGSize) -> CGSize {
        let spread = spread(scale)
        return CGSize(width: max(size.width * (spread - 1) / 2 + 20, size.width * 0.2),
                      height: max(size.height * (spread - 1) / 2 + 20, size.height * 0.2))
    }

    /// Where the map rests: the pan held inside its reach.
    private func clamped(_ offset: CGSize, at scale: CGFloat, in size: CGSize) -> CGSize {
        let reach = reach(at: scale, in: size)
        return CGSize(width: min(max(offset.width, -reach.width), reach.width), height: min(max(offset.height, -reach.height), reach.height))
    }

    /// Where the map shows while a finger is on it. Inside its reach it follows the finger exactly;
    /// past the edge it follows less and less, like a rubber band, and never runs away.
    private func banded(_ offset: CGSize, at scale: CGFloat, in size: CGSize) -> CGSize {
        let reach = reach(at: scale, in: size)
        return CGSize(width: Self.band(offset.width, limit: reach.width, span: size.width),
                      height: Self.band(offset.height, limit: reach.height, span: size.height))
    }

    /// The pull of a scroll view at its edge: each further point of drag moves the map a little less.
    static func band(_ value: CGFloat, limit: CGFloat, span: CGFloat) -> CGFloat {
        let over = abs(value) - limit
        guard over > 0, span > 0 else { return value }
        let give = (1 - 1 / (over * 0.55 / span + 1)) * span
        return (limit + give) * (value < 0 ? -1 : 1)
    }
}

/// The one coloured control on the map, so it does not read as another island's name.
private struct NewIslandButton: View {
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Label("New island", systemImage: "plus").font(TextStyle.footnote.font.weight(.medium)).foregroundStyle(Theme.onAccent)
                .lineLimit(1).fixedSize()
                .padding(.horizontal, 12).frame(minHeight: 32).background(Theme.pine, in: Capsule())
                .lift(.pill)
                .frame(minHeight: 44).padding(.horizontal, 6)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
    }
}
