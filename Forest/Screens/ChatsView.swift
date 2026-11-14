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
                        ForEach(store.chatsToDebrief) { chat in
                            if let person = store.person(chat.personID) { pending(chat, person) }
                        }
                    }
                    if !store.chatsComingUp.isEmpty {
                        SectionTitle("Coming up").padding(.top, 8)
                        ForEach(store.chatsComingUp) { chat in
                            if let person = store.person(chat.personID) { upcoming(chat, person) }
                        }
                    }
                    if !store.chatsEarlier.isEmpty {
                        SectionTitle("Earlier").padding(.top, 8)
                        ForEach(store.chatsEarlier) { chat in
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
        chat.place.isEmpty ? chat.kind : "\(chat.kind) · \(chat.place)"
    }

    private func pending(_ chat: Chat, _ person: Person) -> some View {
        HStack(spacing: 10) {
            PersonRowLabel(person: person, health: store.health(of: person)) {
                Text("\(detail(chat)) · \(chat.date.clock)").style(.subhead, Theme.secondary)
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
        .padding(14).card()
    }

    private func upcoming(_ chat: Chat, _ person: Person) -> some View {
        NavigationLink(value: Route.planAhead(person.id)) {
            HStack(alignment: .top) {
                PersonRowLabel(person: person, health: store.health(of: person)) {
                    Text(detail(chat)).style(.subhead, Theme.secondary)
                    if let opener = store.opener(for: person) {
                        HStack(alignment: .top, spacing: 6) {
                            LeafIcon(category: opener.category, size: 16)
                            Text(opener.text).style(.footnote).multilineTextAlignment(.leading)
                        }
                    }
                }
                Text(chat.date.shortDay).style(.footnote, Theme.secondary)
            }
            .padding(14).card()
        }
        .buttonStyle(.plain)
    }

    private func earlier(_ chat: Chat, _ person: Person) -> some View {
        NavigationLink(value: Route.person(person.id)) {
            HStack(alignment: .top) {
                PersonRowLabel(person: person, health: store.health(of: person)) {
                    Text(detail(chat)).style(.subhead, Theme.secondary)
                    if chat.leafCount > 0 {
                        Label("\(chat.leafCount) \(chat.leafCount == 1 ? "leaf" : "leaves")", systemImage: "leaf")
                            .font(TextStyle.footnote.font).foregroundStyle(Theme.ink)
                    }
                }
                Text(chat.date.monthDay).style(.footnote, Theme.secondary)
            }
            .padding(14).card()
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

// Paths: who introduced you to whom. Not designed yet; this lists what the data already knows.

struct PathsView: View {
    @Environment(ForestStore.self) private var store

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Paths").style(.largeTitle).padding(.top, 8)
                    ForEach(store.people.filter { !$0.introducedBy.isEmpty }) { person in
                        NavigationLink(value: Route.person(person.id)) {
                            HStack(spacing: 10) {
                                Text(person.introducedBy).style(.headline)
                                Image(systemName: "arrow.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.secondary)
                                TreeView(health: store.health(of: person), width: 28)
                                Text(person.name).style(.headline)
                                Spacer()
                            }
                            .padding(14).card()
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, Theme.gutter)
            }
            .tabBarSpace()
            .background(Theme.paper)
            .toolbar(.hidden, for: .navigationBar)
            .forestRoutes()
        }
    }
}
