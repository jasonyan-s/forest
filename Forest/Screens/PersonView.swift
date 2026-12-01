import SwiftUI

// 03 · Person: one tree, how you know them, their leaves, and the three actions.

struct PersonView: View {
    @Environment(ForestStore.self) private var store
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    var personID: UUID
    @State private var openLeaf: LeafRef?
    @State private var detail: Detail?
    @State private var category: LeafCategory?
    @State private var leafPulse = false
    @State private var shown = false
    @State private var editing = false
    /// The kind of the leaf on its way to the tree, and how far along its arc it is (0 to 1).
    @State private var flyingLeaf: LeafCategory?
    @State private var flight: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var confirmingDelete = false

    struct LeafRef: Identifiable { let id: UUID }
    enum Detail: String, Identifiable { case chats, todos; var id: String { rawValue } }

    var body: some View {
        if let person = store.person(personID) {
            let health = store.health(of: person)
            ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack {
                        CircleIconButton(systemName: "chevron.left", label: "Back") { dismiss() }
                        Spacer()
                        if !store.isScratch {
                            MoreMenu(label: "More for \(person.firstName)") {
                                Button("Edit \(person.firstName)", systemImage: "pencil") { editing = true }
                                Button("Delete \(person.firstName)", systemImage: "trash", role: .destructive) { confirmingDelete = true }
                            }
                        }
                    }
                    .confirmationDialog("Delete \(person.firstName)'s tree?", isPresented: $confirmingDelete, titleVisibility: .visible) {
                        Button("Delete \(person.firstName)", role: .destructive) {
                            let before = store.moment(), name = person.firstName
                            Haptic.warn(); dismiss(); store.deletePerson(personID)
                            app.confirm("Deleted \(name)", feel: false) { [store] in store.restore(before) }
                        }
                        Button("Keep \(person.firstName)", role: .cancel) {}
                    } message: {
                        Text("Their leaves and every chat with them are deleted too.")
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text(person.name).style(.largeTitle)
                        if !person.role.isEmpty { Text(person.role).style(.subhead, Theme.secondary) }
                        // The island's name is the way back up to the island.
                        if let island = store.island(person.islandID) {
                            NavigationLink(value: Route.island(island.id)) {
                                Text(island.name).style(.footnote, Theme.pine).padding(.horizontal, 12).frame(minHeight: 28)
                                    .background(Theme.pineTint, in: Capsule())
                                    .tapArea(vertical: 8)
                            }
                            .buttonStyle(PressStyle())
                            .accessibilityLabel("\(island.name) island")
                        }
                    }

                    hero(person, health)

                    VStack(alignment: .leading, spacing: 8) {
                        Text(health.title).style(.headline)
                        HealthBar(health: health)
                    }

                    knowCard(person, health) {
                        // With no leaves yet there is nowhere to jump to, so it starts the first one.
                        guard !person.leaves.isEmpty else { startDebrief(person); return }
                        // "n leaves" jumps down to the leaves and gives them a nudge so you see where you landed.
                        withAnimation(.snappy) { proxy.scrollTo("leaves", anchor: .top) }
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { leafPulse = true }
                        Task { try? await Task.sleep(for: .milliseconds(320)); withAnimation(.snappy) { leafPulse = false } }
                    }

                    nextChat(person)

                    HStack {
                        SectionTitle("Leaves")
                        if !store.isScratch {
                        Button { startDebrief(person) } label: {
                            Label("Add leaf", systemImage: "plus").font(TextStyle.callout.font).foregroundStyle(Theme.pine)
                                .padding(.horizontal, 14).frame(minHeight: 40).background(Theme.pineTint, in: Capsule())
                                .tapArea(vertical: 2)
                        }
                        .buttonStyle(PressStyle())
                        }
                    }
                    .id("leaves")
                    ForEach(person.leaves.sorted { $0.date > $1.date }) { leaf in
                        Button { openLeaf = LeafRef(id: leaf.id) } label: { LeafCard(leaf: leaf) }
                            .buttonStyle(PressStyle())
                            .scaleEffect(leafPulse ? 1.03 : 1)
                    }

                    if !person.introducedBy.isEmpty {
                        SectionTitle("How you met")
                        // Someone with a tree of their own opens their page; a name with no tree is just a name.
                        if let introducer = store.people.first(where: { $0.id != person.id && $0.name.caseInsensitiveCompare(person.introducedBy) == .orderedSame }) {
                            NavigationLink(value: Route.person(introducer.id)) {
                                PersonRow(person: introducer, health: store.health(of: introducer), detail: "introduced you", padded: false) {
                                    Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.secondary)
                                }
                                .padding(14).card()
                            }
                            .buttonStyle(PressStyle())
                        } else {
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

                    contact(person)
                }
                .padding(.horizontal, Theme.gutter)
                .padding(.bottom, 24)
            }
            }
            .background(Theme.paper)
            .toolbar(.hidden, for: .navigationBar)
            .onAppear { app.viewingPerson = personID }
            .onDisappear { if app.viewingPerson == personID { app.viewingPerson = nil } }
            // A new leaf does not just appear: it flies up from the bottom of the page to the tree on an arc.
            .onChange(of: person.leaves.count) { old, new in
                guard new > old, !reduceMotion, let newest = store.person(personID)?.leaves.max(by: { $0.date < $1.date }) else { return }
                flight = 0
                flyingLeaf = newest.category
                Task {
                    // Let the debrief screen slide away first.
                    try? await Task.sleep(for: .milliseconds(450))
                    withAnimation(.easeInOut(duration: 0.9)) { flight = 1 }
                    try? await Task.sleep(for: .milliseconds(1000))
                    withAnimation(.easeOut(duration: 0.2)) { flyingLeaf = nil }
                }
            }
            // Message, Plan ahead and Debrief act on the real forest, so the frame-rate test's made-up people do not get them.
            .safeAreaInset(edge: .bottom, spacing: 0) { if !store.isScratch { actions(person) } }
            .sheet(item: $openLeaf) { ref in
                LeafSheet(personID: personID, leafID: ref.id) { kind in
                    // Close the sheet first, then push the category page.
                    openLeaf = nil
                    // Pushed like every other page, so going on from it to a person keeps the pages in order.
                    // (The frame-rate test's made-up forest has no tab of its own, so there it opens the old way.)
                    Task { try? await Task.sleep(for: .milliseconds(350)); if store.isScratch { category = kind } else { app.push(.category(kind)) } }
                }
                .presentationDetents([.medium, .large])
            }
            .sheet(item: $detail) { which in
                Group {
                    switch which {
                    case .chats: ChatHistorySheet(personID: personID)
                    case .todos: TodoSheet(personID: personID)
                    }
                }
                .presentationDetents([.medium, .large])
            }
            .sheet(isPresented: $editing) { PlantView(editing: person) }
            .navigationDestination(item: $category) { CategoryView(category: $0) }
        }
    }

    // MARK: Hero tree: one leaf per category hangs on the canopy, with its name beside the tree

    private func hero(_ person: Person, _ health: Health) -> some View {
        let categories = person.leafKinds
        // Where each leaf hangs on this kind of tree, and where its label goes. The same places the Forest map uses.
        let kind = person.treeKind
        let spots = LeafSpots.on(kind, withering: health == .withering)
        return ZStack {
            Ellipse().fill(Theme.meadow).frame(width: 280, height: 40).offset(y: 96)
            TreeView(health: health, kind: kind, width: LeafSpots.heroWidth, hero: true)
                .id(health)
                .transition(.scale(scale: 0.8, anchor: .bottom).combined(with: .opacity))
                .scaleEffect(shown ? 1 : 0.8, anchor: .bottom)
            ForEach(Array(categories.prefix(4).enumerated()), id: \.element) { index, category in
                let spot = spots[index], left = spot.labelX < 0
                Button {
                    if let leaf = person.leaves.filter({ $0.category == category }).max(by: { $0.date < $1.date }) { openLeaf = LeafRef(id: leaf.id) }
                } label: {
                    ZStack {
                        // A white edge all the way round, like a sticker, so a green leaf still reads against a green crown.
                        LeafIcon(category: category, size: health == .withering ? 30 : 36, edge: 2)
                            .rotationEffect(.degrees(left ? -22 : 22))
                            .shadow(color: Theme.ink.opacity(0.2), radius: 3, y: 2)
                            .offset(spot.leaf)
                        Text(category.title).style(.footnote)
                            .padding(.horizontal, 9).frame(height: 24)
                            .background(Theme.surface, in: Capsule())
                            .lift(.pill)
                            // The pill is 24 pt tall; what can be tapped is 44.
                            .tapArea(vertical: 10)
                            .frame(width: 110, alignment: left ? .trailing : .leading)
                            .offset(x: spot.labelX + (left ? -55 : 55), y: spot.labelY)
                    }
                }
                .buttonStyle(PressStyle())
                .accessibilityLabel("\(category.title) leaf")
                .scaleEffect(shown ? 1 : 0.4).opacity(shown ? 1 : 0)
                .animation(.spring(response: 0.45, dampingFraction: 0.7).delay(0.15 + Double(index) * 0.08), value: shown)
            }
        }
        .frame(maxWidth: .infinity).frame(height: 240)
        .overlay {
            if let kind = flyingLeaf {
                GeometryReader { geo in
                    LeafIcon(category: kind, size: 30)
                        .shadow(color: Theme.ink.opacity(0.2), radius: 3, y: 2)
                        .modifier(ArcFlight(progress: flight,
                                            from: CGPoint(x: geo.size.width - 60, y: geo.size.height + 330),
                                            to: CGPoint(x: geo.size.width / 2 + 6, y: 78), rise: 60))
                }
                .allowsHitTesting(false)
                .transition(.opacity)
            }
        }
        .animation(.spring(response: 0.6, dampingFraction: 0.75), value: shown)
        .animation(.spring(response: 0.7, dampingFraction: 0.7), value: health)
        .onAppear { shown = true }
    }

    // MARK: How you know them

    private func knowCard(_ person: Person, _ health: Health, showLeaves: @escaping () -> Void) -> some View {
        let talked = store.chats(with: person).filter(\.debriefed)
        return VStack(alignment: .leading, spacing: 14) {
            // The one big number on this page: how long it has been, with plain words under it.
            // Centred, like the timeline and the three buttons under it.
            if let hero = store.quietHero(person) {
                VStack(spacing: 0) {
                    Text(hero.number).style(.number, health.needsWater ? Theme.onThirsty : Theme.ink)
                    Text(hero.label).style(.subhead, Theme.secondary)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .combine)
            }
            if !person.met.isEmpty { Text(metLine(person.met)).style(.body) }
            if !talked.isEmpty {
                ChatTimeline(chats: Array(talked.suffix(3)), health: health)
            }
            // Equal buttons across the card: the chats, the leaves, what you still owe them.
            // Only the ones with something behind them: "0 chats, 0 leaves, 0 to do" on a new tree says nothing and opens nothing.
            let todos = person.openTodos.count
            if !talked.isEmpty || !person.leaves.isEmpty || todos > 0 {
                HStack(spacing: 8) {
                    if !talked.isEmpty { stat("\(talked.count) \(talked.count == 1 ? "chat" : "chats")") { detail = .chats } }
                    if !person.leaves.isEmpty { stat("\(person.leaves.count) \(person.leaves.count == 1 ? "leaf" : "leaves")", action: showLeaves) }
                    if todos > 0 { stat("\(todos) to do") { detail = .todos } }
                }
            } else if person.met.isEmpty {
                // A brand-new tree with nothing recorded yet.
                Text("No chats yet").style(.body, Theme.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16).card()
    }

    /// Where you met, as a sentence. The form asks "Where you met", so the answer is often just a place
    /// ("Design club mixer"), which on its own on this card says nothing.
    private func metLine(_ met: String) -> String {
        let text = met.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = text.lowercased()
        // Already a sentence, or not a meeting at all ("Family", "Family friend"): said as written.
        if lower.hasPrefix("met ") || lower.hasPrefix("we met") || lower.hasPrefix("introduced") || lower.hasPrefix("family") { return text }
        let joiners = ["at ", "in ", "on ", "through ", "via ", "from ", "during ", "over ", "by "]
        let rest = text.prefix(1).lowercased() + text.dropFirst()
        if joiners.contains(where: lower.hasPrefix) { return "Met \(rest)" }
        // A place or event: keep its own capitals ("Met at Design club mixer").
        return "Met at \(text)"
    }

    private func stat(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            // Words only. Three icon pills in a row say less than the three words do.
            Text(title).font(TextStyle.callout.font).foregroundStyle(Theme.ink).lineLimit(1)
                .frame(maxWidth: .infinity, minHeight: 36)
                .background(Theme.sunken, in: Capsule())
                .tapArea(vertical: 4)
        }
        .buttonStyle(PressStyle())
    }

    // MARK: Bottom actions

    private func actions(_ person: Person) -> some View {
        HStack(spacing: 10) {
            let phone = (person.phone ?? "").filter { !$0.isWhitespace }
            let email = (person.email ?? "").trimmingCharacters(in: .whitespaces)
            let bubble = Image(systemName: "bubble.left").font(.system(size: 19, weight: .medium)).foregroundStyle(Theme.ink)
                .frame(width: 46, height: 46).card(radius: 16)
            if phone.isEmpty && email.isEmpty {
                // Nothing to reach them on yet, so the button opens the form where you add it.
                Button { editing = true } label: { bubble }
                    .buttonStyle(PressStyle())
                    .accessibilityLabel("Add contact details for \(person.firstName)")
            } else {
                Menu {
                    if !phone.isEmpty {
                        Button("Message", systemImage: "message") { open("sms:\(phone)") }
                        Button("Call", systemImage: "phone") { open("tel:\(phone)") }
                    }
                    if !email.isEmpty { Button("Email", systemImage: "envelope") { open("mailto:\(email)") } }
                } label: { bubble }
                .accessibilityLabel("Contact \(person.firstName)")
            }

            NavigationLink(value: Route.planAhead(person.id)) {
                // Plan ahead is the one screen written by the on-device model, so it carries that mark.
                HStack(spacing: 6) {
                    Image(systemName: UIImage(systemName: "apple.intelligence") != nil ? "apple.intelligence" : "sparkles")
                        .font(.system(size: 15, weight: .semibold))
                    Text("Plan ahead").font(TextStyle.headline.font).lineLimit(1).minimumScaleFactor(0.8)
                }
                .foregroundStyle(Theme.onAccent)
                    .frame(maxWidth: .infinity, minHeight: 46)
                    .background(Theme.pine, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .buttonStyle(PressStyle())

            BigButton(title: "Debrief", tint: Theme.water, icon: "icon-watering-can") { startDebrief(person) }
        }
        .padding(.horizontal, Theme.gutter).padding(.top, 10).padding(.bottom, 6)
        .background(Theme.paper)
    }

    private func open(_ address: String) {
        if let url = URL(string: address) { openURL(url) }
    }

    // MARK: Next chat: when it is, and what you decided to raise

    @ViewBuilder
    private func nextChat(_ person: Person) -> some View {
        let booked = store.chatsComingUp.first { $0.personID == person.id }
        let points = person.talking
        if booked != nil || !points.isEmpty {
            // One clear box for the next chat. Tapping it opens Plan ahead, where the list is changed.
            NavigationLink(value: Route.planAhead(person.id)) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Next chat").style(.headline)
                            Text(booked.map { "\($0.kind) on \($0.date.shortDay) at \($0.date.clock)" } ?? "Not booked yet")
                                .style(.subhead, Theme.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.secondary)
                    }
                    ForEach(points) { point in
                        HStack(alignment: .top, spacing: 10) {
                            LeafIcon(category: point.category, size: 20)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(point.title).style(.callout).multilineTextAlignment(.leading)
                                if !point.detail.isEmpty {
                                    Text(point.detail).style(.footnote, Theme.secondary).multilineTextAlignment(.leading).lineLimit(2)
                                }
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16).card(fill: Theme.pineTint)
            }
            .buttonStyle(PressStyle())
            .accessibilityLabel("Next chat. \(points.count) talking \(points.count == 1 ? "point" : "points"). Opens Plan ahead")
        }
    }

    // MARK: Contact details

    @ViewBuilder
    private func contact(_ person: Person) -> some View {
        let phone = (person.phone ?? "").trimmingCharacters(in: .whitespaces)
        let email = (person.email ?? "").trimmingCharacters(in: .whitespaces)
        if !phone.isEmpty || !email.isEmpty {
            SectionTitle("Contact")
            RowGroup(items: [("phone", phone, "tel:\(phone.filter { !$0.isWhitespace })"), ("envelope", email, "mailto:\(email)")].filter { !$0.1.isEmpty }.map { ContactLine(symbol: $0.0, text: $0.1, address: $0.2) }) { line in
                Button { open(line.address) } label: {
                    HStack(spacing: 12) {
                        Image(systemName: line.symbol).font(.system(size: 15, weight: .medium)).foregroundStyle(Theme.pine).frame(width: 28)
                        Text(line.text).style(.body)
                        Spacer()
                    }
                    .padding(.horizontal, 14).frame(minHeight: 48).contentShape(Rectangle())
                }
                .buttonStyle(DimPressStyle())
            }
        }
    }

    private struct ContactLine: Identifiable {
        var symbol: String, text: String, address: String
        var id: String { symbol }
    }

    private func startDebrief(_ person: Person) {
        guard !store.isScratch else { return }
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
                // Topic first, in ink; the category sits beside it in grey. No dot between them.
                Text(leaf.topic).font(TextStyle.footnote.font.weight(.semibold)).foregroundStyle(Theme.ink)
                Text(leaf.category.title).style(.footnote, Theme.secondary)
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

    var body: some View {
        let count = chats.count + 1
        let quiet = health.needsWater
        VStack(spacing: 6) {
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
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss
    var personID: UUID
    var leafID: UUID
    /// Opens every leaf of this kind across the forest.
    var onSeeAll: ((LeafCategory) -> Void)?
    /// A copy being edited. Nothing changes in the forest until "Save changes".
    @State private var draft: Leaf?
    @State private var confirmingDelete = false

    var body: some View {
        if let leaf = store.person(personID)?.leaves.first(where: { $0.id == leafID }) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .top, spacing: 12) {
                        LeafIcon(category: draft?.category ?? leaf.category, size: 44)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\((draft?.category ?? leaf.category).title) leaf").style(.footnote, Theme.secondary)
                            Text(draft == nil ? leaf.topic : "Edit leaf").style(.title)
                        }
                        Spacer()
                        if draft == nil {
                            MoreMenu(label: "More for this leaf") {
                                Button("Edit leaf", systemImage: "pencil") { draft = leaf }
                                Button("Delete leaf", systemImage: "trash", role: .destructive) { confirmingDelete = true }
                            }
                        }
                        CircleIconButton(systemName: "xmark", label: draft == nil ? "Close" : "Discard changes") {
                            if draft == nil { dismiss() } else { draft = nil }
                        }
                    }
                    .confirmationDialog("Delete this leaf?", isPresented: $confirmingDelete, titleVisibility: .visible) {
                        Button("Delete leaf", role: .destructive) {
                            let before = store.moment()
                            Haptic.warn(); dismiss(); store.deleteLeaf(leafID, person: personID)
                            app.confirm("Deleted the leaf", feel: false) { [store] in store.restore(before) }
                        }
                        Button("Keep leaf", role: .cancel) {}
                    } message: {
                        if !leaf.todos.isEmpty { Text("Its to-dos are deleted too.") }
                    }

                    if draft != nil { editor } else {
                    Text("“\(leaf.text)”").style(.quote).fixedSize(horizontal: false, vertical: true)
                    Text(leaf.date.shortDay).style(.footnote, Theme.secondary)

                    if !leaf.todos.isEmpty {
                        SectionTitle("What you did with it")
                        ForEach(leaf.todos) { todo in
                            Button { Haptic.pick(); store.toggleTodo(todo.id, leaf: leaf.id, person: personID) } label: {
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
                            .buttonStyle(DimPressStyle())
                            .accessibilityValue(todo.done ? "Done" : "Not done")
                        }
                    }

                    if let onSeeAll {
                        Button { onSeeAll(leaf.category) } label: {
                            HStack(spacing: 10) {
                                LeafIcon(category: leaf.category, size: 18)
                                Text("See all \(leaf.category.title) leaves").style(.callout)
                                Spacer()
                                Text("\(store.leaves(in: leaf.category).count)").style(.callout, Theme.secondary)
                                Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.secondary)
                            }
                            .padding(.horizontal, 14).frame(minHeight: 44)
                            .background(Theme.sunken, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(PressStyle())
                    }

                    let bringing = store.isBringingUp(leaf.id, person: personID)
                    BigButton(title: bringing ? "Remove from next chat" : "Bring up next chat",
                              tint: bringing ? Theme.secondary : Theme.pine) {
                        Haptic.pick()
                        store.setBringUp(!bringing, leaf: leaf.id, person: personID)
                    }
                    .padding(.top, 4)
                    }
                }
                .padding(.horizontal, Theme.gutter).padding(.vertical, 20)
            }
            .background(Theme.surface)
        }
    }

    /// A field of the draft. Reads fall back to a spare value once the draft is cleared, so a field that is
    /// still on screen for the last frame of the closing animation has something to read instead of crashing.
    private func draftField<Value>(_ path: WritableKeyPath<Leaf, Value>, or spare: Value) -> Binding<Value> {
        Binding(get: { draft?[keyPath: path] ?? spare }, set: { draft?[keyPath: path] = $0 })
    }

    /// The leaf's kind, topic and words as fields, with the save at the bottom, far from Delete in the menu above.
    @ViewBuilder private var editor: some View {
        if let current = draft {
            VStack(alignment: .leading, spacing: 8) {
                Text("Kind").style(.footnote, Theme.secondary)
                Picker("Kind", selection: draftField(\.category, or: current.category)) {
                    ForEach(LeafCategory.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.menu).tint(Theme.pine)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .padding(.horizontal, 4).background(Theme.paper, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            VStack(alignment: .leading, spacing: 8) {
                Text("Topic").style(.footnote, Theme.secondary)
                TextField("", text: draftField(\.topic, or: current.topic)).font(TextStyle.callout.font).foregroundStyle(Theme.ink)
                    .padding(.horizontal, 12).frame(minHeight: 44)
                    .background(Theme.paper, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .accessibilityLabel("Topic")
            }
            VStack(alignment: .leading, spacing: 8) {
                Text("What they said").style(.footnote, Theme.secondary)
                TextField("", text: draftField(\.text, or: current.text), axis: .vertical).font(TextStyle.callout.font).foregroundStyle(Theme.ink).lineLimit(2...8)
                    .padding(12).background(Theme.paper, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .accessibilityLabel("What they said")
            }
            let ready = !current.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            BigButton(title: "Save changes") {
                Haptic.done()
                store.update(current, person: personID)
                draft = nil
            }
            .disabled(!ready).opacity(ready ? 1 : 0.4)
            .padding(.top, 4)
        }
    }
}

/// Every chat with one person, newest first. Opened from "n chats" on their page.
struct ChatHistorySheet: View {
    @Environment(ForestStore.self) private var store
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss
    var personID: UUID

    var body: some View {
        if let person = store.person(personID) {
            let chats = Array(store.chats(with: person).reversed())
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Chats with \(person.firstName)").style(.title).lineLimit(1).minimumScaleFactor(0.7)
                        Spacer()
                        CircleIconButton(systemName: "xmark", label: "Close") { dismiss() }
                    }
                    if chats.isEmpty {
                        Text("No chats yet").style(.subhead, Theme.secondary)
                        if !store.isScratch { BigButton(title: "Debrief a chat with \(person.firstName)", tint: Theme.water) {
                            openDebrief(DebriefTarget(personID: person.id, chatID: store.chatsToDebrief.first { $0.personID == person.id }?.id), in: app, after: dismiss)
                        } }
                    }
                    ForEach(chats) { chat in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(alignment: .firstTextBaseline) {
                                Text(chat.place.isEmpty ? chat.kind : "\(chat.kind) at \(chat.place)").style(.headline)
                                Spacer()
                                Text(chat.date.monthDay).style(.footnote, Theme.secondary)
                                let upcoming = !chat.debriefed && chat.date > store.today
                                Menu {
                                    Button(upcoming ? "Cancel this \(chat.kind.lowercased())" : "Delete chat", systemImage: "trash", role: .destructive) {
                                        Haptic.warn()
                                        withAnimation(.snappy) { store.deleteChat(chat.id) }
                                    }
                                } label: {
                                    Image(systemName: "ellipsis").font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.secondary)
                                        .frame(width: 32, height: 28).tapArea(horizontal: 6, vertical: 8)
                                }
                                .accessibilityLabel("More for this chat")
                            }
                            if !chat.debriefed && chat.date > store.today {
                                Text("Coming up").style(.footnote, Theme.water)
                            } else if !chat.debriefed {
                                Text("Needs a debrief").style(.footnote, Theme.water)
                            } else if chat.leafCount > 0 {
                                Label("\(chat.leafCount) \(chat.leafCount == 1 ? "leaf" : "leaves")", systemImage: "leaf")
                                    .font(TextStyle.footnote.font).foregroundStyle(Theme.ink)
                            }
                            let said = chat.transcript.trimmingCharacters(in: .whitespacesAndNewlines)
                            if !said.isEmpty {
                                Text("“\(said)”").style(.callout, Theme.secondary).fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                        .background(Theme.paper, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                }
                .padding(.horizontal, Theme.gutter).padding(.vertical, 20)
            }
            .background(Theme.surface)
        }
    }
}

extension View {
    /// Closes the sheet this is called from, then opens the debrief once the sheet is out of the way.
    /// Opening a full-screen cover in the same instant a sheet closes can leave neither on screen.
    @MainActor func openDebrief(_ target: DebriefTarget, in app: AppState, after dismiss: DismissAction) {
        dismiss()
        Task { try? await Task.sleep(for: .milliseconds(350)); app.debrief = target }
    }
}

/// Everything you said you would do for one person, open ones first. Opened from "n to do" on their page.
struct TodoSheet: View {
    @Environment(ForestStore.self) private var store
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss
    var personID: UUID

    var body: some View {
        if let person = store.person(personID) {
            let all = person.leaves.sorted { $0.date > $1.date }.flatMap { leaf in leaf.todos.map { (leaf: leaf, todo: $0) } }
            let rows = all.filter { !$0.todo.done } + all.filter { $0.todo.done }
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("To do").style(.title)
                        Spacer()
                        CircleIconButton(systemName: "xmark", label: "Close") { dismiss() }
                    }
                    if rows.isEmpty {
                        Text("Nothing to do yet").style(.subhead, Theme.secondary)
                        if !store.isScratch { BigButton(title: "Debrief a chat with \(person.firstName)", tint: Theme.water) {
                            openDebrief(DebriefTarget(personID: person.id, chatID: store.chatsToDebrief.first { $0.personID == person.id }?.id), in: app, after: dismiss)
                        } }
                    }
                    ForEach(rows, id: \.todo.id) { row in
                        Button { Haptic.pick(); store.toggleTodo(row.todo.id, leaf: row.leaf.id, person: personID) } label: {
                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: row.todo.done ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 22)).foregroundStyle(row.todo.done ? Theme.pine : Theme.secondary)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(row.todo.text).style(.body, row.todo.done ? Theme.secondary : Theme.ink).multilineTextAlignment(.leading)
                                    HStack(spacing: 4) {
                                        LeafIcon(category: row.leaf.category, size: 14)
                                        Text(row.leaf.topic).style(.footnote, Theme.secondary)
                                    }
                                }
                                Spacer()
                                Text(row.leaf.date.monthDay).style(.footnote, Theme.secondary)
                            }
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(DimPressStyle())
                        .accessibilityValue(row.todo.done ? "Done" : "Not done")
                    }
                }
                .padding(.horizontal, Theme.gutter).padding(.vertical, 20)
            }
            .background(Theme.surface)
        }
    }
}
