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

    // The map's zoom and pan live here, so they are kept while you search or open an island and come back.
    @State private var mapScale: CGFloat = 1
    @State private var confirmingReset = false
    @State private var mapOffset: CGSize = .zero
    @State private var legendOpen = false
    @State private var mapFramed = false
    /// The pages pushed on top of the map. Held here so the app can open someone's page from anywhere.
    @State private var path: [Route] = []

    private var typed: String { query.trimmingCharacters(in: .whitespaces) }
    /// Tapping the search field is enough to open search: the leaf categories show before you type.
    private var searching: Bool { searchFocused || !typed.isEmpty }

    /// Opens the page the app asked for (after planting a tree, or a debrief finished on another tab).
    private func showAskedPerson() {
        guard let id = app.showPerson else { return }
        app.showPerson = nil
        path = [.person(id)]
    }

    var body: some View {
        NavigationStack(path: $path) {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    HStack(spacing: 10) {
                        searchField
                        if searching {
                            Button("Cancel") { query = ""; searchFocused = false }
                                .font(TextStyle.callout.font).foregroundStyle(Theme.pine)
                                .frame(minHeight: 36).tapArea(horizontal: 4, vertical: 4)
                        }
                    }
                }
                .padding(.horizontal, Theme.gutter)
                .padding(.bottom, 8)
                // The title and search float over the world. Islands that drift up here fade into the ground.
                .background {
                    LinearGradient(stops: [.init(color: Theme.mapGround, location: 0), .init(color: Theme.mapGround, location: 0.8),
                                           .init(color: Theme.mapGround.opacity(0), location: 1)], startPoint: .top, endPoint: .bottom)
                        // Only over the map. Search results start right under the header, and a fade there would wash over the first row of pills.
                        .padding(.bottom, searching ? 0 : -30)
                        .opacity(searching ? 0 : 1)
                        .ignoresSafeArea(edges: .top)
                        .allowsHitTesting(false)
                }
                .zIndex(1)

                if searching {
                    ScrollView { results.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, Theme.gutter).padding(.vertical, 8) }
                        .scrollDismissesKeyboard(.immediately)
                } else {
                    ForestMap(zoomSpace: zoomSpace, scale: $mapScale, offset: $mapOffset, framed: $mapFramed) { namingIsland = true }
                        // What the four trees mean sits behind an info button in the corner, out of the way of the map.
                        .overlay(alignment: .bottomLeading) { LegendInfo(open: $legendOpen).padding(.leading, Theme.gutter).padding(.bottom, 2) }
                }
            }
            .closesLegend($legendOpen)
            .tabBarSpace()
            // Tapping search brings up the keyboard; the world stays put behind it instead of shrinking
            // to fit the space that is left. Once there are results, the list does make room for the keyboard.
            .ignoresSafeArea(.keyboard, edges: searching ? [] : .bottom)
            .background(Theme.mapGround)
            // Behind the page too, so no white shows round it while an island zooms open or shut.
            .background(Backdrop(color: Theme.mapGround))
            .toolbar(.hidden, for: .navigationBar)
            .forestRoutes(zoom: zoomSpace)
            .onAppear { showAskedPerson() }
            .onChange(of: app.showPerson) { showAskedPerson() }
            .sheet(isPresented: $namingIsland) { NewIslandSheet() }
            .sheet(isPresented: $showingHello) { HelloView() }
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Forest").style(.largeTitle)
                // Two separate things side by side: a count, and a link. No punctuation holding them together.
                HStack(spacing: 10) {
                    Text("\(store.people.count) \(store.people.count == 1 ? "person" : "people") on \(store.islands.count) \(store.islands.count == 1 ? "island" : "islands")")
                        .style(.subhead, Theme.secondary)
                    let thirsty = store.needWater.count
                    if thirsty > 0 {
                        Button { app.tab = .water } label: {
                            Text("\(thirsty) \(thirsty == 1 ? "needs" : "need") water").font(TextStyle.subhead.font.weight(.semibold)).foregroundStyle(Theme.alert)
                                .tapArea(horizontal: 8, vertical: 14)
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
                        .tapArea(vertical: 4)
                }
                .buttonStyle(PressStyle())
                .padding(.top, 4)
                .accessibilityLabel("Test date is \(store.dayShift) days ahead. Back to today")
            }
            Menu {
                Button("Hello world", systemImage: "hand.wave") { showingHello = true }
                Button("Reset sample data", systemImage: "arrow.counterclockwise", role: .destructive) { confirmingReset = true }
            } label: {
                Text("JY").style(.footnote).frame(width: 44, height: 44).background(Theme.pineTint, in: Circle())
            }
            .accessibilityLabel("Account")
            // Reset sits one row under the test screens, so it asks first.
            .confirmationDialog("Replace your forest with the sample one?", isPresented: $confirmingReset, titleVisibility: .visible) {
                Button("Reset sample data", role: .destructive) { store.reset() }
                Button("Keep my forest", role: .cancel) {}
            } message: {
                Text("Everyone, every leaf and every chat you added is removed.")
            }
        }
        .padding(.top, 8)
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").foregroundStyle(Theme.secondary)
            TextField("Search", text: $query)
                .font(TextStyle.callout.font).foregroundStyle(Theme.ink)
                .autocorrectionDisabled()
                .focused($searchFocused)
                .submitLabel(.search)
                .textInputAutocapitalization(.never).autocorrectionDisabled()
            if !query.isEmpty {
                Button { query = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.secondary).tapArea(horizontal: 12, vertical: 12) }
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
                if found.isEmpty {
                    BigButton(title: "Plant a new tree") {
                        // What you searched for is most likely the name of who you want to plant.
                        app.plantName = typed
                        query = ""; searchFocused = false; app.planting = true
                    }
                }
            }
            if !found.isEmpty {
              RowGroup(items: found) { match in
                NavigationLink(value: Route.person(match.person.id)) {
                    PersonRow(person: match.person, health: store.health(of: match.person), detail: match.line, detailLines: 2,
                              value: store.quietValue(match.person), state: store.health(of: match.person).title)
                }
                .buttonStyle(.plain)
              }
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
        IslandTile(trees: store.people(on: island).map { ($0.id, store.health(of: $0), $0.name, $0.treeKind, $0.leafKinds) }, width: width)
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
        .lift(.pill)
    }
}

/// What the four tree states mean, behind an info button. Closed it is a small round "i"; open it is a plain
/// box listing the states, which does not look like something to press.
struct LegendInfo: View {
    /// Held by the page, so a tap anywhere on the page can close it (`closesLegend`).
    @Binding var open: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if open {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach([Health.healthy, .thirsty, .withering, .sapling], id: \.self) { h in
                        HStack(spacing: 8) {
                            TreeView(health: h, width: 22)
                            Text(h.title).style(.footnote)
                        }
                    }
                }
                .padding(.horizontal, 16).padding(.vertical, 12)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .lift(.pill)
                .transition(.scale(scale: 0.9, anchor: .bottomLeading).combined(with: .opacity))
                .accessibilityElement(children: .combine)
            }
            Button { Haptic.pick(); withAnimation(.snappy) { open.toggle() } } label: {
                Image(systemName: open ? "xmark" : "info").font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.ink)
                    .frame(width: 44, height: 44)
                    .glassEffect(.regular.interactive(), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(open ? "Hide what the trees mean" : "What the trees mean")
        }
        .onDisappear { open = false }
    }
}

extension View {
    /// While the legend is open, a tap or a swipe anywhere on the page closes it, and does nothing else.
    func closesLegend(_ open: Binding<Bool>) -> some View {
        overlay {
            if open.wrappedValue {
                Color.clear.contentShape(Rectangle()).ignoresSafeArea()
                    .onTapGesture { withAnimation(.snappy) { open.wrappedValue = false } }
                    .simultaneousGesture(DragGesture(minimumDistance: 10).onChanged { _ in
                        if open.wrappedValue { withAnimation(.snappy) { open.wrappedValue = false } }
                    })
                    .accessibilityHidden(true)
            }
        }
    }
}

// 02 · Island: one island up close, its people, a couple of numbers.

struct IslandView: View {
    @Environment(ForestStore.self) private var store
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss
    var islandID: UUID
    @State private var selected: UUID?
    @State private var renaming = false
    @State private var newName = ""
    @State private var confirmingDelete = false
    @State private var zoom: CGFloat = 1
    @State private var legendOpen = false
    /// What is typed in the island's own search box. It narrows the People list to this island's matches.
    @State private var query = ""
    @GestureState private var pinch: CGFloat = 1
    private var scale: CGFloat { min(max(zoom * pinch, 1), 2.2) }

    var body: some View {
        let island = store.island(islandID) ?? Island(name: "")
        let people = store.people(on: island)

        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    CircleIconButton(systemName: "chevron.left", label: "Back") { dismiss() }
                    VStack(alignment: .leading, spacing: 0) {
                        // One line each, shrinking to fit: beside three buttons a long name at a large text size would break mid-word.
                        Text(island.name).style(.title).lineLimit(1).minimumScaleFactor(0.7)
                        Text(store.waterLine(for: people))
                            .style(.subhead, people.contains { store.health(of: $0).needsWater } ? Theme.alert : Theme.secondary)
                            .lineLimit(1).minimumScaleFactor(0.7)
                    }
                    Spacer()
                    MoreMenu(label: "More for \(island.name)") {
                        Button("Rename island", systemImage: "pencil") { newName = island.name; renaming = true }
                        Button("Delete island", systemImage: "trash", role: .destructive) { confirmingDelete = true }
                    }
                }
                .alert("Rename island", isPresented: $renaming) {
                    TextField("Name", text: $newName)
                    Button("Save name") { store.renameIsland(islandID, to: newName) }
                    Button("Cancel", role: .cancel) {}
                }
                .confirmationDialog(people.isEmpty ? "Delete \(island.name)?" : "Delete \(island.name) and its \(people.count) \(people.count == 1 ? "tree" : "trees")?",
                                    isPresented: $confirmingDelete, titleVisibility: .visible) {
                    Button("Delete island", role: .destructive) {
                        let before = store.moment(), name = island.name
                        Haptic.warn(); dismiss(); store.deleteIsland(islandID)
                        app.confirm("Deleted \(name)", feel: false) { [store] in store.restore(before) }
                    }
                    Button("Keep island", role: .cancel) {}
                } message: {
                    if !people.isEmpty { Text("Their leaves and chats are deleted too.") }
                }

                VStack(spacing: 8) {
                    // Zoomed in, the island is wider than its panel, so the panel scrolls both ways and no tree is out of reach.
                    ScrollView([.horizontal, .vertical], showsIndicators: false) {
                        IslandTile(trees: people.map { ($0.id, store.health(of: $0), $0.name, $0.treeKind, $0.leafKinds) }, width: 290, selected: selected) { id in
                            withAnimation(.snappy) { selected = selected == id ? nil : id }
                        }
                        .scaleEffect(scale)
                        .frame(height: 260 * scale)
                        .containerRelativeFrame(.horizontal) { width, _ in max(width, 290 * scale) }
                    }
                    .defaultScrollAnchor(.center)
                    .scrollDisabled(scale <= 1.01)
                    .frame(height: 260 * min(scale, 1.3))
                    // The island's ground runs to the screen's edges, like the map it came from.
                    .padding(.horizontal, -Theme.gutter)
                    .zIndex(-1)
                    .overlay(alignment: .bottomLeading) { LegendInfo(open: $legendOpen) }
                    // The tapped person shows under the island, so the trees never get covered or pushed down.
                    if let id = selected, let person = store.person(id) {
                        NavigationLink(value: Route.person(id)) {
                            PersonRow(person: person, health: store.health(of: person), detail: person.role,
                                      value: store.quietValue(person), state: store.health(of: person).title, padded: false)
                                .padding(.horizontal, 14).padding(.vertical, 10).card(radius: 14)
                        }
                        .buttonStyle(.plain)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }
                }
                // No box round the island: the whole page is the map's ground, one colour edge to edge,
                // so there is no band of another colour between the island and the sides of the screen.
                .frame(maxWidth: .infinity)
                .simultaneousGesture(
                    MagnifyGesture()
                        .updating($pinch) { value, state, _ in state = value.magnification }
                        .onEnded { value in withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { zoom = min(max(zoom * value.magnification, 1), 2.2) } }
                )

                // Two facts about the island, said plainly. They were two stat tiles; they did not need boxes.
                if !people.isEmpty {
                    Text(facts(people)).style(.subhead, Theme.secondary)
                }

                SectionTitle("People")
                if people.isEmpty {
                    // The header already says no one is here; this is the way to change that.
                    BigButton(title: "Plant a tree on \(island.name)") { app.plantOn = islandID; app.planting = true }
                } else {
                    SearchBox(text: $query, label: "Search \(island.name)")
                }
                let found = matching(people)
                if !people.isEmpty, found.isEmpty {
                    Text("No one on \(island.name) matches “\(query.trimmingCharacters(in: .whitespaces))”").style(.subhead, Theme.secondary)
                }
                RowGroup(items: found) { person in
                    NavigationLink(value: Route.person(person.id)) {
                        PersonRow(person: person, health: store.health(of: person), detail: person.role,
                                  value: store.quietValue(person), state: store.health(of: person).title)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, Theme.gutter)
            .padding(.bottom, 24)
        }
        .closesLegend($legendOpen)
        .scrollDismissesKeyboard(.immediately)
        .tabBarSpace()
        .background(Theme.mapGround)
        .toolbar(.hidden, for: .navigationBar)
    }

    /// The island's people that match what is typed: by name, what they do, where you met, or anything on their leaves.
    private func matching(_ people: [Person]) -> [Person] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return people }
        return people.filter { p in
            p.name.localizedCaseInsensitiveContains(q) || p.role.localizedCaseInsensitiveContains(q) || p.met.localizedCaseInsensitiveContains(q)
                || p.leaves.contains { $0.topic.localizedCaseInsensitiveContains(q) || $0.text.localizedCaseInsensitiveContains(q) || $0.category.title.localizedCaseInsensitiveContains(q) }
        }
    }

    /// Chats held with these people in the last 120 days, by person.
    private func chatsThisTerm(_ people: [Person]) -> [(person: Person, count: Int)] {
        let start = store.today.addingTimeInterval(-120 * 86_400)
        return people.map { person in
            (person, store.chats.filter { $0.personID == person.id && $0.debriefed && $0.date > start && $0.date <= store.today }.count)
        }
    }

    /// How many chats, and who most of them were with when one person is clearly ahead.
    /// It counts chats, so it says "most were with", not who is healthiest.
    private func facts(_ people: [Person]) -> String {
        let counts = chatsThisTerm(people).sorted { $0.count > $1.count }
        let total = counts.reduce(0) { $0 + $1.count }
        guard total > 0 else { return "No chats this term yet." }
        var line = "\(total) \(total == 1 ? "chat" : "chats") this term."
        if let top = counts.first, top.count > (counts.dropFirst().first?.count ?? 0) {
            let parts = top.person.name.split(separator: " ")
            // "Daniel O." already ends in a full stop.
            line += parts.count > 1 ? " Most were with \(parts[0]) \(parts[1].prefix(1))." : " Most were with \(top.person.name)."
        }
        return line
    }
}

/// Name a new island. It used to ask for a kind too; nothing on screen explained what a kind was, so it only asks for a name.
struct NewIslandSheet: View {
    @Environment(ForestStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @FocusState private var focused: Bool

    private var ready: Bool { !name.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                CircleIconButton(systemName: "xmark", label: "Close") { dismiss() }
                Text("New island").style(.title).lineLimit(1).minimumScaleFactor(0.7)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("Name").style(.footnote, Theme.secondary)
                TextField("", text: $name).focused($focused)
                    .font(TextStyle.callout.font).foregroundStyle(Theme.ink)
                    .padding(.horizontal, 12).frame(minHeight: 36)
                    .fieldFill()
                    .accessibilityLabel("Name")
            }
            BigButton(title: "Add island") {
                store.addIsland(named: name)
                dismiss()
            }
            .disabled(!ready).opacity(ready ? 1 : 0.45)
        }
        .padding(.horizontal, Theme.gutter).padding(.top, 20)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Theme.paper)
        .presentationDetents([.height(250)])
        .onAppear { focused = true }
    }
}
