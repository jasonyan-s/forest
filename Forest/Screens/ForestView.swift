import SwiftUI

// 01 · Forest: every island at a glance, plus search.

struct ForestView: View {
    @Environment(ForestStore.self) private var store
    @Environment(AppState.self) private var app
    @State private var query = ""
    @State private var namingIsland = false
    @State private var islandName = ""
    @State private var showingHello = false

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    searchField
                    if query.trimmingCharacters(in: .whitespaces).isEmpty {
                        LazyVGrid(columns: columns, spacing: 20) {
                            ForEach(store.islands) { island in
                                NavigationLink(value: Route.island(island.id)) { IslandCell(island: island) }
                                    .buttonStyle(.plain)
                            }
                            Button { islandName = ""; namingIsland = true } label: {
                                Label("New island", systemImage: "plus").font(TextStyle.callout.font).foregroundStyle(Theme.pine)
                                    .padding(.horizontal, 14).frame(minHeight: 40).background(Theme.surface, in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                        Legend().frame(maxWidth: .infinity).padding(.top, 4)
                    } else {
                        results
                    }
                }
                .padding(.horizontal, Theme.gutter)
                .padding(.bottom, 44)
            }
            .background(Theme.mapWater)
            .toolbar(.hidden, for: .navigationBar)
            .forestRoutes()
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

    var body: some View {
        let people = store.people(on: island)
        VStack(spacing: -6) {
            IslandTile(trees: people.map { ($0.id, store.health(of: $0), $0.name) }, width: 150)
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
                        Text("\(people.count) people · \(thirsty) need water").style(.subhead, Theme.secondary)
                    }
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
                    Legend()
                }
                .padding(14)
                .frame(maxWidth: .infinity)
                .background(Theme.mapWater, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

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
