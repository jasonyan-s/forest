import SwiftUI

// Paths: how everyone reached you, drawn as a trail map that branches like a mind map. You stand in the
// middle. A trail runs to each island, splits to the people on it you met on your own, and carries on
// from them to the people they introduced you to.
// Pinch or use − and + to zoom, drag to pan, tap an island or a tree to light up its trail back to you.

/// You, your islands, and the introductions as a tree, laid out in rings around the centre.
struct PathGraph {
    struct Node: Identifiable {
        var id: String
        /// Set for a tree. Nil for you, an island, and an introducer who has no tree in the forest.
        var person: Person?
        /// Set for an island, the branch point between you and its people.
        var island: Island?
        var name: String
        var parent: String?
        var depth = 0
        /// Where the node sits around you, each axis in −1…1 of the room there is.
        var unit: CGPoint = .zero
    }

    static let you = "you"
    private(set) var nodes: [Node] = []
    private(set) var children: [String: [String]] = [:]
    private(set) var introductions = 0
    private var index: [String: Int] = [:]

    init(people: [Person], islands: [Island]) {
        var byName: [String: Person] = [:]
        for p in people { byName[p.name.lowercased()] = p }
        var made: [String: Node] = [Self.you: Node(id: Self.you, name: "You")]
        introductions = people.filter { !$0.introducedBy.trimmingCharacters(in: .whitespaces).isEmpty }.count

        /// The branch point for an island, made the first time someone needs it.
        func branch(for islandID: UUID) -> String {
            guard let island = islands.first(where: { $0.id == islandID }) else { return Self.you }
            let id = "island:" + island.id.uuidString
            if made[id] == nil { made[id] = Node(id: id, island: island, name: island.name, parent: Self.you) }
            return id
        }

        for p in people {
            let by = p.introducedBy.trimmingCharacters(in: .whitespaces)
            var up = ""
            if by.isEmpty {
                up = branch(for: p.islandID)
            } else if let other = byName[by.lowercased()], other.id != p.id {
                // Someone introduced by a person in the forest sits on that person's branch, whichever island they are on.
                up = other.id.uuidString
            } else {
                up = "out:" + by.lowercased()
                if made[up] == nil { made[up] = Node(id: up, name: by, parent: branch(for: p.islandID)) }
            }
            made[p.id.uuidString] = Node(id: p.id.uuidString, person: p, name: p.name, parent: up)
        }

        // Two people who each say the other introduced them would loop forever; one of them hangs off their island instead.
        for id in made.keys.sorted() {
            var seen: Set<String> = [id], at = id
            while let up = made[at]?.parent, up != Self.you {
                if !seen.insert(up).inserted {
                    let person = made[id]?.person
                    let home = person.map { branch(for: $0.islandID) } ?? Self.you
                    made[id]?.parent = home
                    break
                }
                at = up
            }
        }

        var kids: [String: [String]] = [:]
        for node in made.values { if let up = node.parent { kids[up, default: []].append(node.id) } }
        for key in kids.keys { kids[key]?.sort { made[$0]!.name < made[$1]!.name } }

        /// How much of the circle a branch needs: one share per person at the end of a trail.
        func weight(_ id: String) -> Double {
            let k = kids[id] ?? []
            return k.isEmpty ? 1 : k.map(weight).reduce(0, +)
        }

        // A phone is taller than it is wide, so the big branches go up and down, where there is room for
        // a long trail, and the small ones sit to the left and right, close to you.
        let ring = kids[Self.you] ?? []
        let heavy = ring.filter { weight($0) > 1 }.sorted { weight($0) > weight($1) }
        let light = ring.filter { weight($0) <= 1 }
        let top = Array(heavy.prefix((heavy.count + 1) / 2)), bottom = Array(heavy.dropFirst(top.count))
        let right = Array(light.prefix(light.count / 2)), left = Array(light.dropFirst(right.count))
        kids[Self.you] = top + right + bottom + left
        let whole = max(weight(Self.you), 1)
        let topSpan = 2 * Double.pi * top.map(weight).reduce(0, +) / whole

        var angle: [String: Double] = [:], slot: [String: Int] = [:]
        func place(_ id: String, from start: Double, span: Double, depth: Int) {
            made[id]?.depth = depth
            angle[id] = start + span / 2
            var at = start
            let total = weight(id)
            for (i, kid) in (kids[id] ?? []).enumerated() {
                let share = span * weight(kid) / total
                slot[kid] = i
                place(kid, from: at, span: share, depth: depth + 1)
                at += share
            }
        }
        place(Self.you, from: -.pi / 2 - topSpan / 2, span: 2 * .pi, depth: 0)

        let deepest = made.values.map(\.depth).max() ?? 0
        /// How far out each ring sits. Islands stay close to you; the first ring of people starts well
        /// beyond them, so a tree never lands on its island's name.
        func reach(_ depth: Int) -> Double {
            if depth <= 1 { return deepest <= 1 ? 0.6 : 0.28 }
            return deepest <= 2 ? 0.8 : 0.58 + 0.42 * Double(depth - 2) / Double(deepest - 2)
        }
        for id in made.keys where id != Self.you {
            let depth = made[id]!.depth, i = slot[id] ?? 0
            var r = reach(depth)
            var a = angle[id] ?? 0
            if made[id]!.island != nil {
                // Islands sit on a clean ring around you.
            } else if (kids[made[id]!.parent ?? ""] ?? []).count > 1, made[made[id]!.parent ?? ""]?.island != nil {
                // People who share an island step in and out, so their name labels never share a line.
                r *= i % 2 == 0 ? 1.1 : 0.9
            } else {
                // Further out, trails lean a little so they wind instead of running dead straight.
                a += (i % 2 == 0 ? 0.1 : -0.1) * (depth % 2 == 0 ? 1 : -1)
                if depth < deepest { r *= 0.96 }
            }
            made[id]?.unit = CGPoint(x: cos(a) * r, y: sin(a) * r)
        }

        // Stretch the layout so the outermost trees reach the edges of the map, whatever shape the forest is.
        let widest = made.values.map { abs($0.unit.x) }.max() ?? 1, tallest = made.values.map { abs($0.unit.y) }.max() ?? 1
        let fx = min(1 / max(widest, 0.01), 1.6), fy = min(1 / max(tallest, 0.01), 1.6)
        for id in made.keys { made[id]!.unit = CGPoint(x: made[id]!.unit.x * fx, y: made[id]!.unit.y * fy) }

        nodes = made.values.sorted { ($0.depth, $0.name) < ($1.depth, $1.name) }
        children = kids
        for (i, node) in nodes.enumerated() { index[node.id] = i }
    }

    func node(_ id: String) -> Node? { index[id].map { nodes[$0] } }

    /// A node, everything on its trail back to you, and what branches straight off it.
    func lit(by id: String) -> Set<String> {
        var out: Set<String> = [id]
        var at = id
        while let up = node(at)?.parent { out.insert(up); at = up }
        out.formUnion(children[id] ?? [])
        return out
    }
}

/// A small island, the same slab the Forest tab draws, used as a branch point on the map.
private struct IslandMark: View {
    var width: CGFloat

    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = w / 2, thick = size.height - h
            let top = CGPoint(x: w / 2, y: 0), right = CGPoint(x: w, y: h / 2), bottom = CGPoint(x: w / 2, y: h), left = CGPoint(x: 0, y: h / 2)
            func quad(_ pts: [CGPoint]) -> Path { var p = Path(); p.addLines(pts); p.closeSubpath(); return p }
            func down(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x, y: p.y + thick) }
            ctx.fill(quad([left, bottom, down(bottom), down(left)]), with: .color(Theme.shore))
            ctx.fill(quad([bottom, right, down(right), down(bottom)]), with: .color(Theme.shore.opacity(0.75)))
            ctx.fill(quad([top, right, bottom, left]), with: .color(Theme.meadow))
        }
        .frame(width: width, height: width / 2 + width * 0.14)
    }
}

struct PathsView: View {
    @Environment(ForestStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selected: String?
    @State private var scale: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var shown = false
    @GestureState private var pinch: CGFloat = 1
    @GestureState private var drag: CGSize = .zero

    private static let maxScale: CGFloat = 2.4

    var body: some View {
        NavigationStack {
            let graph = PathGraph(people: store.people, islands: store.islands)
            VStack(alignment: .leading, spacing: 0) {
                header(graph)
                GeometryReader { geo in map(graph, in: geo.size) }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) { callout(graph) }
            .tabBarSpace()
            .background(Theme.mapGround)
            .toolbar(.hidden, for: .navigationBar)
            .forestRoutes()
            .onAppear { shown = true }
        }
    }

    private func header(_ graph: PathGraph) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Paths").style(.largeTitle)
                Text("\(store.islands.count) islands · \(store.people.count) people · \(graph.introductions) \(graph.introductions == 1 ? "introduction" : "introductions")")
                    .style(.subhead, Theme.secondary)
            }
            Spacer()
            ZoomControl(canZoomOut: scale > 1.01, canZoomIn: scale < Self.maxScale - 0.01,
                        zoomOut: { withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) { scale = scale > 1.7 ? 1.6 : 1; if scale == 1 { offset = .zero } } },
                        zoomIn: { withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) { scale = scale < 1.5 ? 1.6 : Self.maxScale } })
                .padding(.top, 4)
        }
        .padding(.top, 8).padding(.horizontal, Theme.gutter).padding(.bottom, 8)
        // Trees that drift up under the title fade into the ground.
        .background {
            LinearGradient(stops: [.init(color: Theme.mapGround, location: 0), .init(color: Theme.mapGround, location: 0.8),
                                   .init(color: Theme.mapGround.opacity(0), location: 1)], startPoint: .top, endPoint: .bottom)
                .padding(.bottom, -24)
                .ignoresSafeArea(edges: .top)
                .allowsHitTesting(false)
        }
        .zIndex(1)
    }

    // MARK: The map

    private func map(_ graph: PathGraph, in size: CGSize) -> some View {
        let live = min(max(scale * pinch, 1), Self.maxScale)
        let shift = clamped(CGSize(width: offset.width + drag.width, height: offset.height + drag.height), at: live, in: size)
        // Trees grow more slowly than the map spreads, so zooming in opens up room between them.
        let grow = 1 + (live - 1) * 0.45
        let centre = CGPoint(x: size.width / 2, y: size.height / 2 + 10)
        let reach = CGSize(width: size.width / 2 - 40, height: size.height / 2 - 42)
        var points: [String: CGPoint] = [:]
        for node in graph.nodes {
            points[node.id] = CGPoint(x: centre.x + node.unit.x * reach.width * live + shift.width,
                                      y: centre.y + node.unit.y * reach.height * live + shift.height)
        }
        let lit = selected.map(graph.lit(by:))

        return ZStack {
            Canvas { ctx, _ in
                for node in graph.nodes {
                    guard let up = node.parent, let from = points[up], let to = points[node.id] else { continue }
                    let on = lit?.contains(node.id) ?? false
                    let dx = to.x - from.x, dy = to.y - from.y
                    // Each trail bows a little to one side.
                    let bend: CGFloat = node.name.unicodeScalars.reduce(0) { $0 + Int($1.value) } % 2 == 0 ? 0.14 : -0.14
                    var trail = Path()
                    trail.move(to: from)
                    trail.addQuadCurve(to: to, control: CGPoint(x: (from.x + to.x) / 2 - dy * bend, y: (from.y + to.y) / 2 + dx * bend))
                    ctx.stroke(trail, with: .color(on ? Theme.pine : Theme.shore.opacity(lit == nil ? 1 : 0.5)),
                               style: StrokeStyle(lineWidth: (on ? 4 : 5) * grow, lineCap: .round))
                    if !on {
                        ctx.stroke(trail, with: .color(Theme.surface.opacity(lit == nil ? 0.7 : 0.3)),
                                   style: StrokeStyle(lineWidth: 1.2 * grow, lineCap: .round, dash: [3 * grow, 6 * grow]))
                    }
                }
            }
            .opacity(shown ? 1 : 0)
            .animation(.easeOut(duration: 0.5), value: shown)
            .allowsHitTesting(false)

            ForEach(graph.nodes) { node in
                if let p = points[node.id] {
                    let dim = lit != nil && !(lit?.contains(node.id) ?? false)
                    marker(node, grow: grow, p: p)
                        .opacity(dim ? 0.45 : 1)
                        .scaleEffect(shown || reduceMotion ? 1 : 0.2)
                        .animation(.spring(response: 0.5, dampingFraction: 0.7).delay(Double(node.depth) * 0.12), value: shown)
                        .zIndex(node.id == selected ? 2 : (dim ? 0 : 1))
                }
            }
        }
        .frame(width: size.width, height: size.height)
        .contentShape(Rectangle())
        .onTapGesture { withAnimation(.snappy) { selected = nil } }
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
        .onChange(of: scale) { _, next in offset = clamped(offset, at: next, in: size) }
    }

    /// One spot on the map: you, a tree, or an introducer who has no tree yet.
    @ViewBuilder
    private func marker(_ node: PathGraph.Node, grow: CGFloat, p: CGPoint) -> some View {
        let on = node.id == selected
        let labelHeight: CGFloat = 18
        if node.id == PathGraph.you {
            Text("You").font(TextStyle.caption.font.weight(.semibold)).foregroundStyle(Theme.onAccent)
                .frame(width: 40 * min(grow, 1.3), height: 40 * min(grow, 1.3))
                .background(Theme.pine, in: Circle())
                .shadow(color: .black.opacity(0.12), radius: 5, y: 2)
                .position(p)
        } else if node.island != nil {
            let width = 40 * grow, height = width / 2 + width * 0.14
            Button { withAnimation(.snappy) { selected = on ? nil : node.id } } label: {
                VStack(spacing: -2) {
                    IslandMark(width: width)
                    Text(node.name).font(TextStyle.caption.font.weight(.semibold))
                        .foregroundStyle(on ? Theme.onAccent : Theme.pine).lineLimit(1).fixedSize()
                        .padding(.horizontal, 8).frame(height: labelHeight + 2)
                        .background(on ? Theme.pine : Theme.surface, in: Capsule())
                        .shadow(color: .black.opacity(0.08), radius: 4, y: 1)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(PressStyle())
            .accessibilityLabel("\(node.name) island")
            // The trails meet in the middle of the island.
            .position(x: p.x, y: p.y + (labelHeight) / 2 - height * 0.1)
        } else {
            let treeWidth = 30 * grow, treeHeight = treeWidth * 56 / 48
            Button { withAnimation(.snappy) { selected = on ? nil : node.id } } label: {
                VStack(spacing: 0) {
                    if let person = node.person {
                        TreeView(health: store.health(of: person), width: treeWidth)
                    } else {
                        Text(initials(node.name)).font(TextStyle.caption.font.weight(.semibold)).foregroundStyle(Theme.secondary)
                            .frame(width: treeWidth * 0.9, height: treeWidth * 0.9).background(Theme.surface, in: Circle())
                            .frame(height: treeHeight, alignment: .bottom)
                    }
                    Text(node.person?.firstName ?? node.name).font(TextStyle.caption.font.weight(.medium))
                        .foregroundStyle(on ? Theme.onAccent : Theme.ink).lineLimit(1).fixedSize()
                        .padding(.horizontal, 7).frame(height: labelHeight)
                        .background(on ? Theme.pine : Theme.surface, in: Capsule())
                        .shadow(color: .black.opacity(0.06), radius: 4, y: 1)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(PressStyle())
            .accessibilityLabel(node.name)
            // The trail ends at the foot of the tree, so the stack is centred a little above that point.
            .position(x: p.x, y: p.y + (labelHeight - treeHeight) / 2)
        }
    }

    private func clamped(_ offset: CGSize, at scale: CGFloat, in size: CGSize) -> CGSize {
        guard scale > 1.001 else { return .zero }
        let maxX = (size.width / 2 - 40) * (scale - 1) + 24, maxY = (size.height / 2 - 42) * (scale - 1) + 24
        return CGSize(width: min(max(offset.width, -maxX), maxX), height: min(max(offset.height, -maxY), maxY))
    }

    // MARK: The tapped person, under the map

    @ViewBuilder
    private func callout(_ graph: PathGraph) -> some View {
        if let id = selected, let node = graph.node(id) {
            let line = story(node, graph)
            Group {
                if let person = node.person {
                    NavigationLink(value: Route.person(person.id)) {
                        HStack(spacing: 12) {
                            TreeView(health: store.health(of: person), width: 34)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(person.name).style(.headline)
                                if !line.isEmpty { Text(line).style(.subhead, Theme.secondary).multilineTextAlignment(.leading).lineLimit(2) }
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.secondary)
                        }
                        .padding(.horizontal, 14).padding(.vertical, 10).card(radius: 14)
                    }
                    .buttonStyle(.plain)
                } else if let island = node.island {
                    NavigationLink(value: Route.island(island.id)) {
                        HStack(spacing: 12) {
                            IslandMark(width: 36)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(island.name).style(.headline)
                                Text(line).style(.subhead, Theme.secondary)
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.secondary)
                        }
                        .padding(.horizontal, 14).padding(.vertical, 10).card(radius: 14)
                    }
                    .buttonStyle(.plain)
                } else {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(node.name).style(.headline)
                        if !line.isEmpty { Text(line).style(.subhead, Theme.secondary) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 14).padding(.vertical, 10).card(radius: 14)
                }
            }
            .padding(.horizontal, Theme.gutter).padding(.bottom, 8)
            .transition(.opacity.combined(with: .move(edge: .bottom)))
        }
    }

    /// "Through Priya Raman · introduced you to Grace"
    private func story(_ node: PathGraph.Node, _ graph: PathGraph) -> String {
        if let island = node.island {
            let people = store.people(on: island)
            let thirsty = people.filter { store.health(of: $0).needsWater }.count
            return "\(people.count) \(people.count == 1 ? "person" : "people") · \(thirsty == 0 ? "all watered" : "\(thirsty) need water")"
        }
        var parts: [String] = []
        if let person = node.person {
            if !person.introducedBy.isEmpty { parts.append("Through \(person.introducedBy)") }
            else if !person.met.isEmpty { parts.append(person.met) }
        }
        let names = (graph.children[node.id] ?? []).compactMap { graph.node($0) }.map { $0.person?.firstName ?? $0.name }
        if !names.isEmpty {
            let list = names.count > 1 ? names.dropLast().joined(separator: ", ") + " and " + names.last! : names[0]
            parts.append("\(parts.isEmpty ? "Introduced" : "introduced") you to \(list)")
        }
        return parts.joined(separator: " · ")
    }

    private func initials(_ name: String) -> String {
        name.split(separator: " ").prefix(2).compactMap(\.first).map(String.init).joined()
    }
}
