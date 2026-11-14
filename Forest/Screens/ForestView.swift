import SwiftUI

// 01 · Forest: every island at a glance, plus search.

struct ForestView: View {
    @Environment(ForestStore.self) private var store
    @Environment(AppState.self) private var app
    @State private var query = ""
    @State private var namingIsland = false
    @State private var islandName = ""
    @State private var showingHello = false
    @Namespace private var zoomSpace

    // Zoom: three resting levels (three, two or one island across), or anything between by pinching.
    private let levels: [CGFloat] = [0.6, 1, 2]
    @State private var zoom: CGFloat = 1
    @GestureState private var pinch: CGFloat = 1

    /// Columns, island width and row gap for the current zoom. At 1× the islands are sized and spread
    /// so the whole forest fills the screen from the search field down to the legend, with no scrolling.
    private func layout(in size: CGSize) -> (columns: Int, tile: CGFloat, spacing: CGFloat) {
        let z = zoom * pinch
        let columns = z < 0.8 ? 3 : (z > 1.5 ? 1 : 2)
        let inner = size.width - Theme.gutter * 2
        let columnWidth = (inner - CGFloat(columns - 1) * 12) / CGFloat(columns)
        let rows = CGFloat((store.islands.count + 2) / 2)      // islands plus the "New island" cell, two across
        let available = size.height - 170                       // title, search row and the gaps around them
        // A row is about 0.86 × the island width (trees and slab) plus 36 pt (slab edge and name label).
        let fit = ((available - (rows - 1) * 12) / rows - 36) / 0.86
        let base = min(max(fit, 90), (inner - 12) / 2 - 10)
        let tile = min(max(base * z, 70), columnWidth - 10)
        let spare = available - rows * (0.86 * tile + 36)
        let spacing = columns == 2 ? min(max(spare / max(rows - 1, 1), 12), 48) : 16
        return (columns, tile, spacing)
    }

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                let fit = layout(in: geo.size)
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        header
                        HStack(spacing: 10) {
                            searchField
                            if query.isEmpty {
                                ZoomControl(canZoomOut: zoom > levels[0] + 0.01, canZoomIn: zoom < levels[2] - 0.01,
                                            zoomOut: { zoom = levels.last { $0 < zoom - 0.01 } ?? levels[0] },
                                            zoomIn: { zoom = levels.first { $0 > zoom + 0.01 } ?? levels[2] })
                            }
                        }
                        if query.trimmingCharacters(in: .whitespaces).isEmpty {
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: fit.columns), spacing: fit.spacing) {
                                ForEach(store.islands) { island in
                                    NavigationLink(value: Route.island(island.id)) {
                                        IslandCell(island: island, width: fit.tile).matchedTransitionSource(id: island.id, in: zoomSpace)
                                    }
                                    .buttonStyle(PressStyle())
                                }
                                Button { islandName = ""; namingIsland = true } label: {
                                    Label("New island", systemImage: "plus").font(TextStyle.callout.font).foregroundStyle(Theme.pine)
                                        .lineLimit(1).fixedSize()
                                        .padding(.horizontal, 14).frame(minHeight: 40).background(Theme.surface, in: Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                            .animation(.spring(response: 0.45, dampingFraction: 0.82), value: zoom)
                            .simultaneousGesture(
                                MagnifyGesture()
                                    .updating($pinch) { value, state, _ in state = value.magnification }
                                    .onEnded { value in zoom = min(max(zoom * value.magnification, levels[0]), levels[2]) }
                            )
                        } else {
                            results
                        }
                    }
                    .padding(.horizontal, Theme.gutter)
                    .padding(.bottom, 12)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            // The legend stays put above the tab bar instead of scrolling under it.
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if query.trimmingCharacters(in: .whitespaces).isEmpty { Legend().padding(.bottom, 4) }
            }
            .tabBarSpace()
            .background(Theme.mapWater)
            .toolbar(.hidden, for: .navigationBar)
            .forestRoutes(zoom: zoomSpace)
            .alert("New island", isPresented: $namingIsland) {
                TextField("Name", text: $islandName)
                Button("Cancel", role: .cancel) {}
                Button("Add") { store.addIsland(named: islandName) }
            }
            .sheet(isPresented: $showingHello) { HelloView() }
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Forest").style(.largeTitle)
                HStack(spacing: 4) {
                    Text("\(store.people.count) people on \(store.islands.count) islands ·").style(.subhead, Theme.secondary)
                    let thirsty = store.needWater.count
                    if thirsty > 0 {
                        Button { app.tab = .water } label: {
                            HStack(spacing: 2) {
                                Text("\(thirsty) need water")
                                Image(systemName: "chevron.right").font(.system(size: 10, weight: .bold))
                            }
                            .font(TextStyle.subhead.font.weight(.semibold)).foregroundStyle(Theme.water)
                        }
                        .buttonStyle(.plain)
                    } else {
                        Text("all watered").style(.subhead, Theme.secondary)
                    }
                }
            }
            Spacer()
            Menu {
                Button("Hello world", systemImage: "hand.wave") { showingHello = true }
                Button("Reset sample data", systemImage: "arrow.counterclockwise") { store.reset() }
            } label: {
                Text("JY").style(.footnote).frame(width: 44, height: 44).background(Theme.pineTint, in: Circle())
            }
            .accessibilityLabel("Account")
        }
        .padding(.top, 8)
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").foregroundStyle(Theme.secondary)
            TextField("Search people, topics, places", text: $query)
                .font(TextStyle.callout.font).foregroundStyle(Theme.ink)
                .autocorrectionDisabled()
            if !query.isEmpty {
                Button { query = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.secondary) }
                    .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 14).frame(minHeight: 44)
        .card(radius: 14)
    }

    private var matches: [(person: Person, line: String)] {
        let q = query.trimmingCharacters(in: .whitespaces)
        return store.people.compactMap { p in
            if p.name.localizedCaseInsensitiveContains(q) || p.role.localizedCaseInsensitiveContains(q) { return (p, p.role) }
            if let leaf = p.leaves.first(where: { $0.text.localizedCaseInsensitiveContains(q) || $0.topic.localizedCaseInsensitiveContains(q) }) {
                return (p, leaf.text)
            }
            if p.met.localizedCaseInsensitiveContains(q) { return (p, p.met) }
            return nil
        }
    }

    private var results: some View {
        VStack(alignment: .leading, spacing: 12) {
            let found = matches
            Text(found.isEmpty ? "No trees mention “\(query)”" : "\(found.count) \(found.count == 1 ? "tree mentions" : "trees mention") “\(query)”")
                .style(.headline)
            ForEach(found, id: \.person.id) { match in
                NavigationLink(value: Route.person(match.person.id)) {
                    HStack {
                        PersonRowLabel(person: match.person, health: store.health(of: match.person)) {
                            Text(match.line).style(.subhead, Theme.secondary).lineLimit(2).multilineTextAlignment(.leading)
                        }
                        Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.secondary)
                    }
                    .padding(14).card()
                }
                .buttonStyle(.plain)
            }
        }
    }
}

private struct IslandCell: View {
    @Environment(ForestStore.self) private var store
    var island: Island
    var width: CGFloat = 150

    var body: some View {
        let people = store.people(on: island)
        VStack(spacing: -6) {
            IslandTile(trees: people.map { ($0.id, store.health(of: $0), $0.name) }, width: width)
            HStack(spacing: 6) {
                Text(island.name).style(.callout)
                Text("\(people.count)").style(.callout, Theme.secondary)
            }
            .padding(.horizontal, 12).frame(minHeight: 32).background(Theme.surface, in: Capsule())
            .shadow(color: .black.opacity(0.06), radius: 6, y: 2)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(island.name), \(people.count) people")
    }
}

struct Legend: View {
    var body: some View {
        HStack(spacing: 12) {
            ForEach([Health.healthy, .thirsty, .withering, .sapling], id: \.self) { h in
                HStack(spacing: 3) {
                    TreeView(health: h, width: 16)
                    Text(h.title).style(.caption, Theme.ink)
                }
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 6)
        .background(Theme.surface, in: Capsule())
    }
}

// 02 · Island: one island up close, its people, a couple of numbers.

struct IslandView: View {
    @Environment(ForestStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    var islandID: UUID
    @State private var selected: UUID?
    @State private var zoom: CGFloat = 1
    @GestureState private var pinch: CGFloat = 1
    private var scale: CGFloat { min(max(zoom * pinch, 1), 2.2) }

    var body: some View {
        let island = store.island(islandID) ?? Island(name: "")
        let people = store.people(on: island)
        let thirsty = people.filter { store.health(of: $0).needsWater }.count

        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    CircleIconButton(systemName: "chevron.left", label: "Back") { dismiss() }
                    VStack(alignment: .leading, spacing: 0) {
                        Text(island.name).style(.title)
                        Text("\(people.count) people · \(thirsty == 0 ? "all watered" : "\(thirsty) need water")").style(.subhead, Theme.secondary)
                    }
                    Spacer()
                    ZoomControl(canZoomOut: zoom > 1.01, canZoomIn: zoom < 2.19,
                                zoomOut: { withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { zoom = max(1, zoom - 0.6) } },
                                zoomIn: { withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { zoom = min(2.2, zoom + 0.6) } })
                }

                VStack(spacing: 8) {
                    if let id = selected, let person = store.person(id) {
                        NavigationLink(value: Route.person(id)) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(person.name).style(.headline)
                                    Text(caption(for: person)).style(.subhead, Theme.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.secondary)
                            }
                            .padding(.horizontal, 14).padding(.vertical, 10).card(radius: 14)
                        }
                        .buttonStyle(.plain)
                    }
                    IslandTile(trees: people.map { ($0.id, store.health(of: $0), $0.name) }, width: 290, selected: selected) { id in
                        withAnimation(.snappy) { selected = selected == id ? nil : id }
                    }
                    .scaleEffect(scale)
                    .frame(height: 260 * scale)
                    .zIndex(-1)
                    Legend()
                }
                .padding(14)
                .frame(maxWidth: .infinity)
                .background(Theme.mapWater, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .simultaneousGesture(
                    MagnifyGesture()
                        .updating($pinch) { value, state, _ in state = value.magnification }
                        .onEnded { value in withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { zoom = min(max(zoom * value.magnification, 1), 2.2) } }
                )

                HStack(spacing: 12) {
                    stat("\(chatsThisTerm(people))", "chats this term")
                    stat(mostWatered(people), "most watered")
                }

                SectionTitle("People")
                ForEach(people) { person in
                    NavigationLink(value: Route.person(person.id)) {
                        HStack {
                            PersonRowLabel(person: person, health: store.health(of: person)) {
                                Text(person.role).style(.subhead, Theme.secondary).lineLimit(1)
                            }
                            Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.secondary)
                        }
                        .padding(14).card()
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, Theme.gutter)
            .padding(.bottom, 24)
        }
        .tabBarSpace()
        .background(Theme.paper)
        .toolbar(.hidden, for: .navigationBar)
    }

    private func caption(for person: Person) -> String {
        let health = store.health(of: person)
        guard store.lastChat(with: person) != nil else { return "Sapling · no chats yet" }
        let weeks = store.weeksQuiet(person)
        return "\(health.title) · last chat \(weeks == 0 ? "this week" : "\(weeks) wks ago")"
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).style(.number).lineLimit(1).minimumScaleFactor(0.7)
            Text(label).style(.subhead, Theme.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16).card()
    }

    private func chatsThisTerm(_ people: [Person]) -> Int {
        let ids = Set(people.map(\.id))
        let start = Date().addingTimeInterval(-120 * 86_400)
        return store.chats.filter { ids.contains($0.personID) && $0.debriefed && $0.date > start }.count
    }

    private func mostWatered(_ people: [Person]) -> String {
        let top = people.max { store.chats(with: $0).filter(\.debriefed).count < store.chats(with: $1).filter(\.debriefed).count }
        guard let top else { return "No one yet" }
        let parts = top.name.split(separator: " ")
        return parts.count > 1 ? "\(parts[0]) \(parts[1].prefix(1))." : top.name
    }
}
