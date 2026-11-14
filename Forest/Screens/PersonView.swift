import SwiftUI

// 03 · Person: one tree, how you know them, their leaves, and the three actions.

struct PersonView: View {
    @Environment(ForestStore.self) private var store
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    var personID: UUID
    @State private var openLeaf: LeafRef?
    @State private var shown = false

    struct LeafRef: Identifiable { let id: UUID }

    var body: some View {
        if let person = store.person(personID) {
            let health = store.health(of: person)
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    CircleIconButton(systemName: "chevron.left", label: "Back") { dismiss() }

                    VStack(alignment: .leading, spacing: 6) {
                        Text(person.name).style(.largeTitle)
                        Text(person.role).style(.subhead, Theme.secondary)
                        if let island = store.island(person.islandID) {
                            Text(island.name).style(.footnote).padding(.horizontal, 12).frame(minHeight: 28)
                                .background(Theme.pineTint, in: Capsule())
                        }
                    }

                    hero(person, health)

                    VStack(alignment: .leading, spacing: 8) {
                        Text(health.title).style(.headline)
                        HealthBar(health: health)
                    }

                    knowCard(person, health)

                    HStack {
                        SectionTitle("Leaves")
                        Button { startDebrief(person) } label: {
                            Label("Add leaf", systemImage: "plus").font(TextStyle.callout.font).foregroundStyle(Theme.pine)
                                .padding(.horizontal, 14).frame(minHeight: 40).background(Theme.pineTint, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                    ForEach(person.leaves.sorted { $0.date > $1.date }) { leaf in
                        Button { openLeaf = LeafRef(id: leaf.id) } label: { LeafCard(leaf: leaf) }
                            .buttonStyle(.plain)
                    }

                    if !person.introducedBy.isEmpty {
                        SectionTitle("How you met")
                        HStack(spacing: 12) {
                            Text(initials(person.introducedBy)).style(.footnote)
                                .frame(width: 40, height: 40).background(Theme.pineTint, in: Circle())
                            VStack(alignment: .leading, spacing: 2) {
                                Text(person.introducedBy).style(.headline)
                                Text("introduced you").style(.subhead, Theme.secondary)
                            }
                            Spacer()
                        }
                        .padding(14).card()
                    }
                }
                .padding(.horizontal, Theme.gutter)
                .padding(.bottom, 24)
            }
            .background(Theme.paper)
            .toolbar(.hidden, for: .navigationBar)
            .safeAreaInset(edge: .bottom, spacing: 0) { actions(person) }
            .hidesTabBar()
            .sheet(item: $openLeaf) { ref in
                LeafSheet(personID: personID, leafID: ref.id).presentationDetents([.medium, .large])
            }
        }
    }

    // MARK: Hero tree with a labelled leaf per category

    private func hero(_ person: Person, _ health: Health) -> some View {
        let categories = person.leaves.sorted { $0.date > $1.date }.reduce(into: [LeafCategory]()) { if !$0.contains($1.category) { $0.append($1.category) } }
        let spots: [CGSize] = [CGSize(width: -104, height: -34), CGSize(width: 104, height: -62), CGSize(width: 112, height: -6), CGSize(width: -96, height: 14)]
        return ZStack {
            Ellipse().fill(Theme.meadow).frame(width: 280, height: 40).offset(y: 96)
            TreeView(health: health, width: 190, hero: true)
                .id(health)
                .transition(.scale(scale: 0.8, anchor: .bottom).combined(with: .opacity))
                .scaleEffect(shown ? 1 : 0.8, anchor: .bottom)
            ForEach(Array(categories.prefix(4).enumerated()), id: \.element) { index, category in
                Button {
                    if let leaf = person.leaves.filter({ $0.category == category }).max(by: { $0.date < $1.date }) { openLeaf = LeafRef(id: leaf.id) }
                } label: {
                    HStack(spacing: 4) {
                        LeafIcon(category: category, size: 16)
                        Text(category.title).style(.footnote)
                    }
                    .padding(.horizontal, 10).frame(minHeight: 30)
                    .background(Theme.surface, in: Capsule())
                    .shadow(color: .black.opacity(0.08), radius: 5, y: 2)
                }
                .buttonStyle(PressStyle())
                .scaleEffect(shown ? 1 : 0.4).opacity(shown ? 1 : 0)
                .animation(.spring(response: 0.45, dampingFraction: 0.7).delay(0.15 + Double(index) * 0.08), value: shown)
                .offset(spots[index])
            }
        }
        .frame(maxWidth: .infinity).frame(height: 240)
        .animation(.spring(response: 0.6, dampingFraction: 0.75), value: shown)
        .animation(.spring(response: 0.7, dampingFraction: 0.7), value: health)
        .onAppear { shown = true }
    }

    // MARK: How you know them

    private func knowCard(_ person: Person, _ health: Health) -> some View {
        let talked = store.chats(with: person).filter(\.debriefed)
        return VStack(alignment: .leading, spacing: 14) {
            if !person.met.isEmpty { Text(person.met).style(.body) }
            if !talked.isEmpty {
                ChatTimeline(chats: Array(talked.suffix(3)), health: health, weeksQuiet: store.weeksQuiet(person))
            }
            HStack(spacing: 18) {
                Label("\(talked.count) \(talked.count == 1 ? "chat" : "chats")", systemImage: "bubble.left")
                Label("\(person.leaves.count) \(person.leaves.count == 1 ? "leaf" : "leaves")", systemImage: "leaf")
                Label("\(person.openTodos.count) to do", systemImage: "checkmark")
            }
            .font(TextStyle.callout.font).foregroundStyle(Theme.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16).card()
    }

    // MARK: Bottom actions

    private func actions(_ person: Person) -> some View {
        HStack(spacing: 10) {
            Button { if let url = URL(string: "sms:") { openURL(url) } } label: {
                Image(systemName: "bubble.left").font(.system(size: 19, weight: .medium)).foregroundStyle(Theme.ink)
                    .frame(width: 54, height: 54).background(Theme.sunken, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Message \(person.firstName)")

            NavigationLink(value: Route.planAhead(person.id)) {
                Label("Plan ahead", systemImage: "sparkles").font(TextStyle.headline.font).foregroundStyle(Theme.onAccent)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(Theme.pine, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .buttonStyle(.plain)

            BigButton(title: "Debrief", tint: Theme.water, icon: "icon-watering-can") { startDebrief(person) }
        }
        .padding(.horizontal, Theme.gutter).padding(.top, 10).padding(.bottom, 6)
        .background(Theme.paper)
    }

    private func startDebrief(_ person: Person) {
        let pending = store.chatsToDebrief.first { $0.personID == person.id }
        app.debrief = DebriefTarget(personID: person.id, chatID: pending?.id)
    }

    private func initials(_ name: String) -> String {
        name.split(separator: " ").prefix(2).compactMap(\.first).map(String.init).joined()
    }
}

struct LeafCard: View {
    var leaf: Leaf

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                LeafIcon(category: leaf.category, size: 20)
                Text("\(leaf.category.title) · \(leaf.topic)").style(.footnote)
                Spacer()
                Text(leaf.date.monthDay).style(.footnote, Theme.secondary)
            }
            Text(leaf.text).style(.quote).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16).card()
    }
}

/// Dots for the last few chats, then the stretch of quiet up to today.
private struct ChatTimeline: View {
    var chats: [Chat]
    var health: Health
    var weeksQuiet: Int

    var body: some View {
        let count = chats.count + 1
        let quiet = health.needsWater
        VStack(spacing: 6) {
            if quiet {
                HStack(spacing: 0) {
                    Spacer().frame(maxWidth: .infinity).layoutPriority(Double(count - 1))
                    Text("\(weeksQuiet) weeks quiet").style(.footnote, Theme.thirsty).fixedSize()
                        .frame(maxWidth: .infinity).layoutPriority(1)
                }
            }
            GeometryReader { geo in
                let col = geo.size.width / CGFloat(count)
                let y: CGFloat = 6
                Path { p in
                    p.move(to: CGPoint(x: col / 2, y: y))
                    p.addLine(to: CGPoint(x: col * (CGFloat(count) - 1.5), y: y))
                }
                .stroke(Theme.pine, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                Path { p in
                    p.move(to: CGPoint(x: col * (CGFloat(count) - 1.5), y: y))
                    p.addLine(to: CGPoint(x: col * (CGFloat(count) - 0.5), y: y))
                }
                .stroke(quiet ? Theme.thirsty : Theme.pine, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: quiet ? [5, 5] : []))
                ForEach(0..<count, id: \.self) { i in
                    let last = i == count - 1
                    Circle().fill(last ? Theme.surface : Theme.pine)
                        .overlay { if last { Circle().stroke(quiet ? Theme.thirsty : Theme.pine, lineWidth: 2.5) } }
                        .frame(width: 12, height: 12)
                        .position(x: col * (CGFloat(i) + 0.5), y: y)
                }
            }
            .frame(height: 12)
            HStack(alignment: .top, spacing: 0) {
                ForEach(chats) { chat in
                    VStack(spacing: 0) {
                        Text(chat.kind).style(.caption, Theme.secondary)
                        Text(chat.date.monthDay).style(.caption, Theme.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
                Text("Today").style(.caption, Theme.secondary).frame(maxWidth: .infinity)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

// 03c · Leaf sheet: one leaf in full, and what you did with it.

struct LeafSheet: View {
    @Environment(ForestStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    var personID: UUID
    var leafID: UUID

    var body: some View {
        if let leaf = store.person(personID)?.leaves.first(where: { $0.id == leafID }) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .top, spacing: 12) {
                        LeafIcon(category: leaf.category, size: 44)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(leaf.category.title) leaf").style(.footnote, Theme.secondary)
                            Text(leaf.topic).style(.title)
                        }
                        Spacer()
                        CircleIconButton(systemName: "xmark", label: "Close") { dismiss() }
                    }
                    Text("“\(leaf.text)”").style(.quote).fixedSize(horizontal: false, vertical: true)
                    Text(leaf.date.shortDay).style(.footnote, Theme.secondary)

                    if !leaf.todos.isEmpty {
                        SectionTitle("What you did with it")
                        ForEach(leaf.todos) { todo in
                            Button { store.toggleTodo(todo.id, leaf: leaf.id, person: personID) } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: todo.done ? "checkmark.circle.fill" : "circle")
                                        .font(.system(size: 22)).foregroundStyle(todo.done ? Theme.pine : Theme.secondary)
                                    Text(todo.text).style(.body).multilineTextAlignment(.leading)
                                    Spacer()
                                    if !todo.due.isEmpty { Text(todo.due).style(.footnote, Theme.secondary) }
                                }
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    BigButton(title: leaf.bringUp ? "On your list for next chat" : "Bring up next chat",
                              tint: leaf.bringUp ? Theme.secondary : Theme.pine) {
                        store.setBringUp(!leaf.bringUp, leaf: leaf.id, person: personID)
                    }
                    .padding(.top, 4)
                }
                .padding(20)
            }
            .background(Theme.surface)
        }
    }
}
