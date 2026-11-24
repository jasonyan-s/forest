import SwiftUI

// 01 · Forest: every island at a glance, plus search.

struct ForestView: View {
    @Environment(ForestStore.self) private var store
    @Environment(AppState.self) private var app
    @State private var query = ""
    @State private var namingIsland = false
    @State private var showingHello = false
    @FocusState private var searchFocused: Bool
    @Namespace private var zoomSpace

    // The map's zoom and pan live here so the − and + beside search can drive them.
    @State private var mapScale: CGFloat = 1
    @State private var mapOffset: CGSize = .zero

    private var typed: String { query.trimmingCharacters(in: .whitespaces) }
    /// Tapping the search field is enough to open search: the leaf categories show before you type.
    private var searching: Bool { searchFocused || !typed.isEmpty }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    HStack(spacing: 10) {
                        searchField
                        if searching {
                            Button("Cancel") { query = ""; searchFocused = false }
                                .font(TextStyle.callout.font).foregroundStyle(Theme.pine)
                                .frame(minHeight: 36).contentShape(Rectangle())
                        } else {
                            ZoomControl(canZoomOut: mapScale > 1.01, canZoomIn: mapScale < ForestMap.maxScale - 0.01,
                                        zoomOut: { withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) { mapScale = mapScale > 1.7 ? 1.6 : 1 } },
                                        zoomIn: { withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) { mapScale = mapScale < 1.5 ? 1.6 : ForestMap.maxScale } })
                        }
                    }
                }
                .padding(.horizontal, Theme.gutter)
                .padding(.bottom, 8)
                // The title and search float over the world. Islands that drift up here fade into the ground.
                .background {
                    LinearGradient(stops: [.init(color: Theme.mapGround, location: 0), .init(color: Theme.mapGround, location: 0.8),
                                           .init(color: Theme.mapGround.opacity(0), location: 1)], startPoint: .top, endPoint: .bottom)
                        .padding(.bottom, -30)
                        .ignoresSafeArea(edges: .top)
                        .allowsHitTesting(false)
                }
                .zIndex(1)

                if searching {
                    ScrollView { results.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, Theme.gutter).padding(.vertical, 8) }
                        .scrollDismissesKeyboard(.immediately)
                } else {
                    ForestMap(zoomSpace: zoomSpace, scale: $mapScale, offset: $mapOffset) { namingIsland = true }
                }
            }
            // The legend stays put above the tab bar instead of scrolling under it.
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if !searching {
                    Legend().padding(.bottom, 4).frame(maxWidth: .infinity)
                        .background {
                            LinearGradient(stops: [.init(color: Theme.mapGround.opacity(0), location: 0), .init(color: Theme.mapGround, location: 0.2),
                                                   .init(color: Theme.mapGround, location: 1)], startPoint: .top, endPoint: .bottom)
                                .padding(.top, -30).padding(.bottom, -TabBar.reserved)
                                .allowsHitTesting(false)
                                // The fade is for islands that slide under the legend when you zoom in.
                                // At 1× everything fits above it, so it stays off and nothing looks washed out.
                                .opacity(mapScale > 1.01 ? 1 : 0)
                                .animation(.easeOut(duration: 0.2), value: mapScale > 1.01)
                        }
                }
            }
            .tabBarSpace()
            // Tapping search brings up the keyboard; the world stays put behind it instead of shrinking
            // to fit the space that is left. Once there are results, the list does make room for the keyboard.
            .ignoresSafeArea(.keyboard, edges: searching ? [] : .bottom)
            .background(Theme.mapGround)
            .toolbar(.hidden, for: .navigationBar)
            .forestRoutes(zoom: zoomSpace)
            .sheet(isPresented: $namingIsland) { NewIslandSheet() }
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
            // Only while the withering test has the date moved forward. Tap to come back to today.
            if store.dayShift != 0 {
                Button { withAnimation(.snappy) { store.dayShift = 0 } } label: {
                    Label("+\(store.dayShift) days", systemImage: "xmark").font(TextStyle.footnote.font.weight(.semibold)).foregroundStyle(Theme.ink)
                        .padding(.horizontal, 12).frame(height: 36).background(Theme.thirsty.opacity(0.35), in: Capsule())
                }
                .buttonStyle(PressStyle())
                .padding(.top, 4)
                .accessibilityLabel("Test date is \(store.dayShift) days ahead. Back to today")
            }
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
                .focused($searchFocused)
                .submitLabel(.search)
            if !query.isEmpty {
                Button { query = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.secondary) }
                    .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 12).frame(minHeight: 36)
        .card(radius: 12)
    }

    private var matches: [(person: Person, line: String)] {
        let q = typed
        return store.people.compactMap { p in
            if p.name.localizedCaseInsensitiveContains(q) || p.role.localizedCaseInsensitiveContains(q) { return (p, p.role) }
            if let leaf = p.leaves.first(where: {
                $0.text.localizedCaseInsensitiveContains(q) || $0.topic.localizedCaseInsensitiveContains(q) || $0.category.title.localizedCaseInsensitiveContains(q)
            }) {
                return (p, leaf.text)
            }
            if p.met.localizedCaseInsensitiveContains(q) { return (p, p.met) }
            return nil
        }
    }

    private var results: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Leaf categories: all of them before you type, then the ones your words match.
            // Each opens every leaf of that kind across the forest.
            let kinds = store.leafCounts.filter { typed.isEmpty || $0.category.title.localizedCaseInsensitiveContains(typed) }
            if !kinds.isEmpty {
                FlowLayout(spacing: 8) {
                    ForEach(kinds, id: \.category) { item in
                        NavigationLink(value: Route.category(item.category)) { CategoryPill(category: item.category, count: item.count) }
                            .buttonStyle(PressStyle())
                    }
                }
            }
            let found = typed.isEmpty ? [] : matches
            if !typed.isEmpty {
                Text(found.isEmpty ? "No trees mention “\(typed)”" : "\(found.count) \(found.count == 1 ? "tree mentions" : "trees mention") “\(typed)”")
                    .style(.headline)
            }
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

/// An island's trees on its tile. Equatable on what it is given, so while the map is being
/// pinched or dragged (which changes neither) SwiftUI leaves every tree alone.
struct IslandTrees: View, Equatable {
    @Environment(ForestStore.self) private var store
    var island: Island
    var width: CGFloat = 150

    static func == (a: IslandTrees, b: IslandTrees) -> Bool { a.island == b.island && a.width == b.width }

    var body: some View {
        IslandTile(trees: store.people(on: island).map { ($0.id, store.health(of: $0), $0.name) }, width: width)
    }
}

/// The name and head count under an island.
struct IslandLabel: View {
    var name: String
    var count: Int

    var body: some View {
        HStack(spacing: 6) {
            Text(name).style(.callout)
            Text("\(count)").style(.callout, Theme.secondary)
        }
        .padding(.horizontal, 12).frame(minHeight: 32).background(Theme.surface, in: Capsule())
        .shadow(color: .black.opacity(0.06), radius: 6, y: 2)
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
                    IslandTile(trees: people.map { ($0.id, store.health(of: $0), $0.name) }, width: 290, selected: selected) { id in
                        withAnimation(.snappy) { selected = selected == id ? nil : id }
                    }
                    .scaleEffect(scale)
                    .frame(height: 260 * scale)
                    .zIndex(-1)
                    // The tapped person shows under the island, so the trees never get covered or pushed down.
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
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }
                    Legend()
                }
                .padding(14)
                .frame(maxWidth: .infinity)
                .background(Theme.mapGround, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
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

/// Name a new island and say what kind of relationships it holds.
struct NewIslandSheet: View {
    @Environment(ForestStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var kind: IslandKind = .school
    @FocusState private var focused: Bool

    private var ready: Bool { !name.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                CircleIconButton(systemName: "xmark", label: "Close") { dismiss() }
                Text("New island").style(.title)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("Name").style(.footnote, Theme.secondary)
                TextField("", text: $name).focused($focused)
                    .font(TextStyle.callout.font).foregroundStyle(Theme.ink)
                    .padding(.horizontal, 12).frame(minHeight: 36)
                    .fieldFill()
                    .accessibilityLabel("Name")
            }
            VStack(alignment: .leading, spacing: 8) {
                Text("Kind").style(.footnote, Theme.secondary)
                HStack(spacing: 8) {
                    ForEach(IslandKind.allCases) { option in
                        Chip(title: option.title, selected: kind == option) { kind = option }
                    }
                }
            }
            BigButton(title: "Add island") {
                store.addIsland(named: name, kind: kind)
                dismiss()
            }
            .disabled(!ready).opacity(ready ? 1 : 0.45)
        }
        .padding(.horizontal, Theme.gutter).padding(.top, 20)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Theme.paper)
        .presentationDetents([.height(330)])
        .onAppear { focused = true }
    }
}
