import SwiftUI

// 11 · Chats: every catch-up, the ones waiting for a debrief first.

struct ChatsView: View {
    @Environment(ForestStore.self) private var store
    @Environment(AppState.self) private var app
    @State private var pickingPerson = false
    @State private var pickerQuery = ""

    var body: some View {
        @Bindable var app = app
        return NavigationStack(path: $app.chatsPath) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Chats").style(.largeTitle)
                        Spacer()
                        CircleIconButton(systemName: "plus", label: "Log a chat") { pickingPerson = true }
                    }
                    .padding(.top, 8)

                    if !store.chatsToDebrief.isEmpty {
                        SectionTitle("Needs a debrief")
                        RowGroup(items: store.chatsToDebrief) { chat in
                            if let person = store.person(chat.personID) { pending(chat, person) }
                        }
                    }
                    if !store.chatsComingUp.isEmpty {
                        SectionTitle("Coming up")
                        RowGroup(items: store.chatsComingUp) { chat in
                            if let person = store.person(chat.personID) { upcoming(chat, person) }
                        }
                    }
                    // The record, newest first, in three stretches of time so a long history is not one endless list.
                    ForEach(past, id: \.title) { stretch in
                        SectionTitle(stretch.title)
                        RowGroup(items: stretch.chats) { chat in
                            if let person = store.person(chat.personID) { earlier(chat, person) }
                        }
                    }
                }
                .padding(.horizontal, Theme.gutter)
                .padding(.bottom, 24)
            }
            .tabBarSpace()
            .background(Theme.paper)
            .toolbar(.hidden, for: .navigationBar)
            .forestRoutes()
            .sheet(isPresented: $pickingPerson) { personPicker }
        }
    }

    /// Chats already debriefed, split by how long ago they were. Empty stretches are left out.
    private var past: [(title: String, chats: [Chat])] {
        func daysAgo(_ chat: Chat) -> Double { store.today.timeIntervalSince(chat.date) / 86_400 }
        let all = store.chatsEarlier
        return [("Last 7 days", all.filter { daysAgo($0) < 7 }),
                ("Last 30 days", all.filter { daysAgo($0) >= 7 && daysAgo($0) < 30 }),
                ("Older", all.filter { daysAgo($0) >= 30 })].filter { !$0.1.isEmpty }.map { (title: $0.0, chats: $0.1) }
    }

    /// Deletes or cancels a chat, with a line at the bottom that can bring it back.
    private func remove(_ chat: Chat) {
        let before = store.moment()
        let upcoming = !chat.debriefed && chat.date > store.today
        Haptic.warn()
        withAnimation(.snappy) { store.deleteChat(chat.id) }
        app.confirm(upcoming ? "Cancelled the \(chat.kind.lowercased())" : "Deleted the chat", feel: false) { [store] in store.restore(before) }
    }

    private func detail(_ chat: Chat) -> String {
        chat.place.isEmpty ? chat.kind : "\(chat.kind) at \(chat.place)"
    }

    private func pending(_ chat: Chat, _ person: Person) -> some View {
        // The far end holds the button, so this row says only what the chat was. The debrief itself shows when it ended.
        PersonRow(person: person, health: store.health(of: person), detail: detail(chat)) {
            Button { app.debrief = DebriefTarget(personID: person.id, chatID: chat.id) } label: {
                HStack(spacing: 6) {
                    Image("icon-watering-can").renderingMode(.template)
                    Text("Debrief").font(TextStyle.callout.font.weight(.semibold))
                }
                .foregroundStyle(Theme.onAccent).padding(.horizontal, 14).frame(minHeight: 44)
                .background(Theme.water, in: Capsule())
            }
            .buttonStyle(PressStyle())
        }
        .contextMenu { Button("Delete chat", systemImage: "trash", role: .destructive) { remove(chat) } }
    }

    private func upcoming(_ chat: Chat, _ person: Person) -> some View {
        NavigationLink(value: Route.planAhead(person.id)) {
            PersonRow(person: person, health: store.health(of: person), detail: detail(chat),
                      value: chat.date.shortDay, state: chat.date.clock)
        }
        .buttonStyle(RowPressStyle())
        .contextMenu {
            Button("Reschedule", systemImage: "calendar.badge.clock") { app.reschedule(afterMenu: chat) }
            Button("Cancel this \(chat.kind.lowercased())", systemImage: "trash", role: .destructive) { remove(chat) }
        }
    }

    private func earlier(_ chat: Chat, _ person: Person) -> some View {
        NavigationLink(value: Route.person(person.id)) {
            PersonRow(person: person, health: store.health(of: person), detail: detail(chat), value: chat.date.monthDay,
                      state: chat.leafCount == 0 ? "" : "\(chat.leafCount) \(chat.leafCount == 1 ? "leaf" : "leaves")")
        }
        .buttonStyle(RowPressStyle())
        .contextMenu { Button("Delete chat", systemImage: "trash", role: .destructive) { remove(chat) } }
    }

    /// "+" logs a chat that just happened: find who it was with, then debrief. Someone not in the forest yet can be planted from here.
    private var personPicker: some View {
        let typed = pickerQuery.trimmingCharacters(in: .whitespaces)
        let found = store.people.sorted { $0.name < $1.name }
            .filter { typed.isEmpty || $0.name.localizedCaseInsensitiveContains(typed) || $0.role.localizedCaseInsensitiveContains(typed) }
        return NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if !found.isEmpty {
                        RowGroup(items: found) { person in
                            Button {
                                // If a chat with them is already waiting for its debrief, this is that chat, not a second one.
                                let waiting = store.chatsToDebrief.first { $0.personID == person.id }
                                pickingPerson = false
                                Task { try? await Task.sleep(for: .milliseconds(350)); app.debrief = DebriefTarget(personID: person.id, chatID: waiting?.id) }
                            } label: {
                                PersonRow(person: person, health: store.health(of: person), detail: person.role,
                                          value: store.quietValue(person), state: store.health(of: person).title)
                            }
                            .buttonStyle(RowPressStyle())
                        }
                    } else {
                        Text("No one called “\(typed)” in your forest").style(.subhead, Theme.secondary)
                    }
                    // Talked to someone new: plant their tree, with the name you searched for already filled in.
                    BigButton(title: typed.isEmpty ? "Plant a new tree" : "Plant “\(typed)” as a new tree") {
                        app.plantName = typed.isEmpty ? nil : typed
                        pickingPerson = false
                        Task { try? await Task.sleep(for: .milliseconds(350)); app.planting = true }
                    }
                }
                .padding(.horizontal, Theme.gutter).padding(.vertical, 12)
            }
            .background(Theme.paper)
            .searchable(text: $pickerQuery, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search")
            .autocorrectionDisabled()
            .navigationTitle("Who did you talk to?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { pickingPerson = false } } }
            .onAppear { pickerQuery = "" }
        }
    }
}
