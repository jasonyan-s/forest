import SwiftUI

// 11 · Chats: every catch-up, the ones waiting for a debrief first.

struct ChatsView: View {
    @Environment(ForestStore.self) private var store
    @Environment(AppState.self) private var app
    @State private var pickingPerson = false

    var body: some View {
        NavigationStack {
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
                    if !store.chatsEarlier.isEmpty {
                        SectionTitle("Earlier")
                        RowGroup(items: store.chatsEarlier) { chat in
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

    private func detail(_ chat: Chat) -> String {
        chat.place.isEmpty ? chat.kind : "\(chat.kind) at \(chat.place)"
    }

    private func pending(_ chat: Chat, _ person: Person) -> some View {
        HStack(spacing: 10) {
            PersonRowLabel(person: person, health: store.health(of: person)) {
                // When, then what: two pieces in two colours instead of one line glued with punctuation.
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(chat.date.clock).style(.subhead, Theme.ink)
                    Text(detail(chat)).style(.subhead, Theme.secondary).lineLimit(1)
                }
            }
            Button { app.debrief = DebriefTarget(personID: person.id, chatID: chat.id) } label: {
                HStack(spacing: 6) {
                    Image("icon-watering-can").renderingMode(.template)
                    Text("Debrief").font(TextStyle.callout.font.weight(.semibold))
                }
                .foregroundStyle(Theme.onAccent).padding(.horizontal, 14).frame(minHeight: 44)
                .background(Theme.water, in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(14).contentShape(Rectangle())
    }

    private func upcoming(_ chat: Chat, _ person: Person) -> some View {
        NavigationLink(value: Route.planAhead(person.id)) {
            PersonRowLabel(person: person, health: store.health(of: person), trailing: chat.date.shortDay) {
                Text(detail(chat)).style(.subhead, Theme.secondary)
                if let opener = store.opener(for: person) {
                    HStack(alignment: .top, spacing: 6) {
                        LeafIcon(category: opener.category, size: 16)
                        Text(opener.text).style(.footnote).multilineTextAlignment(.leading)
                    }
                }
            }
            .padding(14).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func earlier(_ chat: Chat, _ person: Person) -> some View {
        NavigationLink(value: Route.person(person.id)) {
            PersonRowLabel(person: person, health: store.health(of: person), trailing: chat.date.monthDay) {
                Text(detail(chat)).style(.subhead, Theme.secondary)
                if chat.leafCount > 0 {
                    Label("\(chat.leafCount) \(chat.leafCount == 1 ? "leaf" : "leaves")", systemImage: "leaf")
                        .font(TextStyle.footnote.font).foregroundStyle(Theme.ink)
                }
            }
            .padding(14).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// "+" logs a chat that just happened: pick who it was with, then debrief.
    private var personPicker: some View {
        NavigationStack {
            List(store.people.sorted { $0.name < $1.name }) { person in
                Button {
                    pickingPerson = false
                    app.debrief = DebriefTarget(personID: person.id, chatID: nil)
                } label: {
                    PersonRowLabel(person: person, health: store.health(of: person)) {
                        Text(person.role).style(.subhead, Theme.secondary).lineLimit(1)
                    }
                }
                .listRowBackground(Theme.surface)
            }
            .scrollContentBackground(.hidden)
            .background(Theme.paper)
            .navigationTitle("Who did you talk to?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { pickingPerson = false } } }
        }
    }
}
