import SwiftUI

// 06 · Water this week: who has gone quiet, with something to open with.

struct WaterView: View {
    @Environment(ForestStore.self) private var store
    @Environment(AppState.self) private var app
    @State private var picked: Set<UUID> = []
    @State private var islandFilter: UUID?
    @State private var justAdded: [Chat] = []
    @State private var adding = false
    @State private var toAdd: Set<UUID> = []
    @State private var calendarNote: String?
    /// What is typed in the search box over this week's list.
    @State private var query = ""
    /// What is typed in the add sheet's search box.
    @State private var addQuery = ""

    var body: some View {
        @Bindable var app = app
        return NavigationStack(path: $app.waterPath) {
            Group {
                if !justAdded.isEmpty { onCalendar } else if store.needWater.isEmpty { allWatered } else { list }
            }
            .tabBarSpace()
            .background(Theme.paper)
            .toolbar(.hidden, for: .navigationBar)
            .forestRoutes()
            .sheet(isPresented: $adding) { addSheet }
        }
    }

    private func header(_ title: String, canAdd: Bool = true) -> some View {
        HStack {
            Text(title).style(.largeTitle).lineLimit(1).minimumScaleFactor(0.7)
            Spacer()
            // Anyone can go on this week's list, thirsty or not: someone you want to see before a deadline, say.
            if canAdd, !store.canAddToWater.isEmpty {
                CircleIconButton(systemName: "plus", label: "Add someone to this week") { toAdd = []; adding = true }
            }
        }
        .padding(.top, 8)
    }

    /// Pick people who are not on the list yet; they join it whatever state their tree is in.
    /// Everyone who can be added, narrowed by what is typed: a name, what they do, or their island.
    private var addable: [Person] {
        let q = addQuery.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return store.canAddToWater }
        return store.canAddToWater.filter { p in
            p.name.localizedCaseInsensitiveContains(q) || p.role.localizedCaseInsensitiveContains(q)
                || (store.island(p.islandID)?.name.localizedCaseInsensitiveContains(q) ?? false)
        }
    }

    private var addSheet: some View {
        NavigationStack {
            ScrollView {
                if addable.isEmpty {
                    Text("No one called “\(addQuery.trimmingCharacters(in: .whitespaces))” to add").style(.subhead, Theme.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, Theme.gutter).padding(.vertical, 12)
                }
                RowGroup(items: addable) { person in
                    let on = toAdd.contains(person.id)
                    Button { Haptic.pick(); if on { toAdd.remove(person.id) } else { toAdd.insert(person.id) } } label: {
                        PersonRow(person: person, health: store.health(of: person), detail: person.role,
                                  value: store.quietValue(person), state: store.health(of: person).title) {
                            Image(systemName: on ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 26)).foregroundStyle(on ? Theme.water : Theme.secondary)
                        }
                        .background(on ? Theme.waterTint : Theme.surface)
                    }
                    .buttonStyle(RowPressStyle())
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
                .padding(.horizontal, Theme.gutter).padding(.vertical, 12)
            }
            .background(Theme.paper)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                BigButton(title: toAdd.isEmpty ? "Add to this week" : "Add \(toAdd.count) to this week", tint: Theme.water) {
                    Haptic.done()
                    withAnimation(.snappy) { store.addToWater(toAdd) }
                    adding = false
                }
                .disabled(toAdd.isEmpty).opacity(toAdd.isEmpty ? 0.4 : 1)
                .padding(.horizontal, Theme.gutter).padding(.vertical, 8).background(Theme.paper)
            }
            .navigationTitle("Water this week")
            .navigationBarTitleDisplayMode(.inline)
            // With 150 people, finding one by scrolling is slow: the search box stays at the top of the sheet.
            .searchable(text: $addQuery, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search")
            .scrollDismissesKeyboard(.immediately)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { adding = false } } }
            .onDisappear { addQuery = "" }
        }
    }

    // MARK: The list

    private var shown: [Person] {
        store.needWater.filter { islandFilter == nil || $0.islandID == islandFilter }
    }

    /// The rows under the search box: the island's list, narrowed by what is typed (a name, what they do, or what to ask).
    /// The big number does not follow the search; it counts the island's list.
    private var listed: [Person] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return shown }
        return shown.filter { p in
            p.name.localizedCaseInsensitiveContains(q) || p.role.localizedCaseInsensitiveContains(q)
                || (store.opener(for: p)?.text.localizedCaseInsensitiveContains(q) ?? false)
        }
    }

    /// Cancels a booked chat from here, with a line at the bottom that can bring it back.
    private func cancel(_ chat: Chat) {
        let before = store.moment()
        Haptic.warn()
        withAnimation(.snappy) { store.deleteChat(chat.id) }
        app.confirm("Cancelled the \(chat.kind.lowercased())", feel: false) { [store] in store.restore(before) }
    }

    /// What the big number counts: "trees need water", or "trees on Classes need water" with an island picked.
    /// Trees you added by hand may not be thirsty, so with any of those on the list it says "to water".
    private var countWords: String {
        let one = shown.count == 1
        let place = islandFilter.flatMap { store.island($0)?.name }.map { " on \($0)" } ?? ""
        if store.extraWater.isEmpty { return "\(one ? "tree" : "trees")\(place) \(one ? "needs" : "need") water" }
        return "\(one ? "tree" : "trees")\(place) to water"
    }

    private var list: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                header("Water this week")
                // The one big number on this screen: how many, then plain words for what.
                // Centred and the same size as the "2 weeks" on a person's page, so the leading figure looks the same everywhere.
                // It counts what the list below shows, so picking an island changes it and the words name that island.
                // It sits in its own tinted panel with room above and below, so it is the first thing you see.
                VStack(spacing: 2) {
                    Text("\(shown.count)").style(.number, Theme.water)
                        .contentTransition(.numericText())
                    Text(countWords).style(.subhead, Theme.ink)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 22).padding(.horizontal, 16)
                .background(Theme.waterTint, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .animation(.snappy(duration: 0.25), value: shown.count)
                .accessibilityElement(children: .combine)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        Chip(title: "All islands", selected: islandFilter == nil, tint: Theme.water) { islandFilter = nil }
                        ForEach(store.islands.filter { island in store.needWater.contains { $0.islandID == island.id } }) { island in
                            Chip(title: island.name, selected: islandFilter == island.id, tint: Theme.water) { islandFilter = island.id }
                        }
                    }
                }
                SearchBox(text: $query, label: "Search this week")
                if !listed.isEmpty { RowGroup(items: listed) { person in row(person) } }
                else if !shown.isEmpty {
                    Text("No one this week matches “\(query.trimmingCharacters(in: .whitespaces))”").style(.subhead, Theme.secondary)
                }
            }
            .padding(.horizontal, Theme.gutter)
            .padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.immediately)
        // Someone who has just been booked is no longer waiting to be picked.
        .onChange(of: store.chatsComingUp.count) {
            picked = picked.filter { id in !store.chatsComingUp.contains { $0.personID == id } }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !picked.isEmpty {
                BigButton(title: "Add \(picked.count) of \(store.needWater.count) to your calendar", tint: Theme.water) {
                    let order = store.needWater.map(\.id).filter(picked.contains)
                    // One person: choose the day and time before it is booked. Several: each gets the next free
                    // lunchtime, and the list that follows lets you move any of them.
                    if order.count == 1 {
                        Haptic.pick()
                        app.booking = BookTarget(id: order[0])
                        return
                    }
                    let made = store.schedule(order)
                    Haptic.done()
                    withAnimation { justAdded = made; picked = [] }
                    // The same chats go into the phone's own calendar (Apple Calendar, and Google's if that account is on the phone).
                    Task { calendarNote = await PhoneCalendar.add(made, in: store) }
                }
                .padding(.horizontal, Theme.gutter).padding(.vertical, 8)
                .background(Theme.paper)
            }
        }
    }

    private func row(_ person: Person) -> some View {
        let upcoming = store.chatsComingUp.first { $0.personID == person.id }
        let on = picked.contains(person.id)
        // The row is two things to tap. The tree and name open that person's page, as a row does in every other list.
        // The control at the far end is the row's own action: the circle picks them for the calendar, or, once a chat
        // is booked, the calendar opens the plan for it.
        // What to open with is the detail. A booked chat shows its day and time where the others show how long it has been.
        return HStack(spacing: 0) {
            NavigationLink(value: Route.person(person.id)) {
                PersonRow(person: person, health: store.health(of: person), detail: store.opener(for: person)?.text ?? person.role, detailLines: 2,
                          value: upcoming?.date.shortDay ?? store.quietValue(person), state: upcoming?.date.clock ?? store.health(of: person).title, padded: false)
                    .padding(.leading, 14).padding(.vertical, 14)
                    .contentShape(Rectangle())
            }
            .buttonStyle(RowPressStyle())
            .simultaneousGesture(TapGesture().onEnded { Haptic.tap() })
            if upcoming != nil {
                NavigationLink(value: Route.planAhead(person.id)) {
                    Image(systemName: "calendar").font(.system(size: 15, weight: .medium)).foregroundStyle(Theme.water)
                        .frame(width: 30, height: 30).background(Theme.waterTint, in: Circle())
                        .frame(width: 58).frame(maxHeight: .infinity).contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
                .accessibilityLabel("Plan ahead with \(person.firstName)")
            } else {
                Button { Haptic.pick(); if on { picked.remove(person.id) } else { picked.insert(person.id) } } label: {
                    Image(systemName: on ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 26)).foregroundStyle(on ? Theme.water : Theme.secondary)
                        // The whole end of the row picks, not only the circle's own 26 pt.
                        .frame(width: 58).frame(maxHeight: .infinity).contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
                .accessibilityLabel("Add \(person.firstName) to your calendar")
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .background(on ? Theme.waterTint : Theme.surface)
        // Someone you added yourself can come off again; a thirsty tree is on the list until it is watered.
        .contextMenu {
            // Their own page, from anyone on the list.
            Button("Open \(person.firstName)’s page", systemImage: "person.crop.circle") { app.push(.person(person.id)) }
            if let upcoming {
                Button("Reschedule", systemImage: "calendar.badge.clock") { app.reschedule(afterMenu: upcoming) }
                Button("Cancel this \(upcoming.kind.lowercased())", systemImage: "trash", role: .destructive) { cancel(upcoming) }
            }
            if store.extraWater.contains(person.id) {
                Button("Remove from this week", systemImage: "minus.circle", role: .destructive) {
                    Haptic.pick()
                    picked.remove(person.id)
                    withAnimation(.snappy) { store.removeFromWater(person.id) }
                }
            }
        }
    }

    // MARK: 06c · On your calendar

    private var onCalendar: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                header("On your calendar", canAdd: false)
                // Each was given the next free lunchtime. Tap one to move it to a day and time that suits.
                RowGroup(items: justAdded.compactMap { made in store.chats.first { $0.id == made.id } }) { chat in
                    if let person = store.person(chat.personID) {
                        Button { app.rescheduling = chat } label: {
                            PersonRow(person: person, health: store.health(of: person), detail: store.opener(for: person)?.text ?? chat.kind, detailLines: 2,
                                      value: chat.date.shortDay, state: chat.date.clock) {
                                Image(systemName: "calendar.badge.clock").font(.system(size: 15, weight: .medium)).foregroundStyle(Theme.water)
                                    .frame(width: 30, height: 30).background(Theme.waterTint, in: Circle())
                            }
                        }
                        .buttonStyle(RowPressStyle())
                        .accessibilityHint("Reschedule")
                    }
                }
                // Whether they also reached the phone's calendar, and what to do if they did not.
                if let calendarNote { Text(calendarNote).style(.subhead, Theme.secondary) }
            }
            .padding(.horizontal, Theme.gutter)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            BigButton(title: "Back to this week", tint: Theme.water) { withAnimation { justAdded = [] } }
                .padding(.horizontal, Theme.gutter).padding(.vertical, 8)
        }
    }

    // MARK: 06b · Everyone's watered

    private var allWatered: some View {
        VStack(spacing: 0) {
            header("Water this week").padding(.horizontal, Theme.gutter)
            Spacer()
            VStack(spacing: 10) {
                TreeView(health: .healthy, width: 96)
                Text("Everyone's watered").style(.title)
                Text("Next check \(nextMonday.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()))").style(.subhead, Theme.secondary)
                BigButton(title: "Plant a new tree") { app.planting = true }
                    .padding(.horizontal, 48).padding(.top, 8)
            }
            Spacer()
            Spacer()
        }
    }

    private var nextMonday: Date {
        Calendar.current.nextDate(after: .now, matching: DateComponents(weekday: 2), matchingPolicy: .nextTime) ?? .now
    }
}

/// Moves a booked chat to another day and time. The phone's calendar event moves with it when Forest made that event.
struct RescheduleSheet: View {
    @Environment(ForestStore.self) private var store
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss
    var chat: Chat
    @State private var date: Date

    init(chat: Chat) {
        self.chat = chat
        _date = State(initialValue: chat.date)
    }

    var body: some View {
        let person = store.person(chat.personID)
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                CircleIconButton(systemName: "xmark", label: "Close") { dismiss() }
                Text("\(chat.kind) with \(person?.firstName ?? "them")").style(.title).lineLimit(1).minimumScaleFactor(0.7)
            }
            DatePicker("New day and time", selection: $date, in: store.today..., displayedComponents: [.date, .hourAndMinute])
                .datePickerStyle(.graphical)
                .tint(Theme.water)
                .labelsHidden()
            Spacer(minLength: 0)
            let changed = abs(date.timeIntervalSince(chat.date)) > 59
            BigButton(title: "Move to \(date.shortDay), \(date.clock)", tint: Theme.water) {
                let old = chat.date
                store.reschedule(chat.id, to: date)
                dismiss()
                Task {
                    let current = store.chats.first { $0.id == chat.id } ?? chat
                    let result = await PhoneCalendar.move(current, to: date)
                    // Say plainly whether the phone's calendar followed. Short enough to fit beside Undo.
                    let line = switch result {
                    case .moved: "Moved to \(date.shortDay). Calendar updated"
                    case .notInCalendar: "Moved to \(date.shortDay)"
                    case .byHand: "Moved here. Update your calendar"
                    }
                    app.confirm(line) { [store] in
                        store.reschedule(chat.id, to: old)
                        Task { _ = await PhoneCalendar.move(chat, to: old) }
                    }
                }
            }
            .disabled(!changed).opacity(changed ? 1 : 0.4)
        }
        .padding(.horizontal, Theme.gutter).padding(.top, 20).padding(.bottom, 8)
        .background(Theme.paper)
        .presentationDetents([.large])
    }
}

/// Picks a day and time for a chat with someone who has nothing booked, and puts it on the calendar.
struct BookSheet: View {
    @Environment(ForestStore.self) private var store
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss
    var personID: UUID
    @State private var date = Date()
    @State private var ready = false

    var body: some View {
        let person = store.person(personID)
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                CircleIconButton(systemName: "xmark", label: "Close") { dismiss() }
                Text("Coffee with \(person?.firstName ?? "them")").style(.title).lineLimit(1).minimumScaleFactor(0.7)
            }
            DatePicker("Day and time", selection: $date, in: store.today..., displayedComponents: [.date, .hourAndMinute])
                .datePickerStyle(.graphical)
                .tint(Theme.water)
                .labelsHidden()
            Spacer(minLength: 0)
            BigButton(title: "Book \(date.shortDay), \(date.clock)", tint: Theme.water) {
                let chat = store.book(personID, at: date)
                Haptic.done()
                dismiss()
                Task {
                    // The same chat goes into the phone's calendar; the line says so only when it did.
                    let note = await PhoneCalendar.add([chat], in: store)
                    let before = chat.id
                    app.confirm(note.hasPrefix("Also") ? "Booked \(date.shortDay). In your calendar too" : "Booked \(date.shortDay)", feel: false) { [store] in
                        store.deleteChat(before)
                    }
                }
            }
        }
        .padding(.horizontal, Theme.gutter).padding(.top, 20).padding(.bottom, 8)
        .background(Theme.paper)
        .presentationDetents([.large])
        .onAppear {
            // Starts on tomorrow at noon, the time a chat booked from Water gets.
            guard !ready else { return }
            ready = true
            let day = Calendar.current.date(byAdding: .day, value: 1, to: store.today) ?? store.today
            date = Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: day) ?? day
        }
    }
}
