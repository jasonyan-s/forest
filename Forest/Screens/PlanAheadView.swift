import SwiftUI

// 10 · Plan ahead: what you owe them, and what to bring up, from your own leaves.

struct PlanAheadView: View {
    @Environment(ForestStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    var personID: UUID
    @State private var topics: [PrepTopic] = []
    @State private var chosen: Set<UUID> = []
    @State private var loading = true

    var body: some View {
        if let person = store.person(personID) {
            let next = store.chatsComingUp.first { $0.personID == personID } ?? store.chatsToDebrief.first { $0.personID == personID }
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    CircleIconButton(systemName: "chevron.left", label: "Back") { dismiss() }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Plan ahead").style(.largeTitle)
                        Text(next.map { "\($0.kind) with \(person.firstName) · \($0.date.shortDay) · \($0.date.clock)" } ?? "With \(person.firstName)")
                            .style(.subhead, Theme.secondary)
                    }

                    let owed = person.leaves.flatMap { leaf in leaf.todos.filter { !$0.done }.map { (leaf, $0) } }
                    if !owed.isEmpty {
                        SectionTitle("Follow up")
                        ForEach(owed, id: \.1.id) { leaf, todo in
                            Button { store.toggleTodo(todo.id, leaf: leaf.id, person: personID) } label: {
                                HStack(alignment: .top, spacing: 12) {
                                    Image(systemName: "circle").font(.system(size: 22)).foregroundStyle(Theme.secondary)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(todo.text).style(.body).multilineTextAlignment(.leading)
                                        HStack(spacing: 4) {
                                            LeafIcon(category: leaf.category, size: 14)
                                            Text("\(leaf.category.title) · \(leaf.date.monthDay)").style(.footnote, Theme.secondary)
                                        }
                                    }
                                    Spacer()
                                }
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    SectionTitle("Bring up")
                    if loading {
                        HStack(spacing: 10) {
                            ProgressView().tint(Theme.pine)
                            Text("Reading your leaves…").style(.subhead, Theme.secondary)
                        }
                        .frame(maxWidth: .infinity, minHeight: 60)
                    }
                    ForEach(topics) { topic in
                        let on = chosen.contains(topic.id)
                        Button { if on { chosen.remove(topic.id) } else { chosen.insert(topic.id) } } label: {
                            HStack(alignment: .top, spacing: 12) {
                                LeafIcon(category: topic.category, size: 24)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(topic.title).style(.headline)
                                    Text(topic.reason).style(.subhead, Theme.secondary).multilineTextAlignment(.leading)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                Image(systemName: on ? "checkmark" : "plus").font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(on ? Theme.onAccent : Theme.ink)
                                    .frame(width: 28, height: 28).background(on ? Theme.pine : Theme.sunken, in: Circle())
                            }
                            .padding(16).card(fill: on ? Theme.pineTint : Theme.surface)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                .padding(.horizontal, Theme.gutter).padding(.bottom, 24)
            }
            .background(Theme.paper)
            .toolbar(.hidden, for: .navigationBar)
            .hidesTabBar()
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if !loading, !topics.isEmpty {
                    let count = chosen.count
                    BigButton(title: count == 0 ? "Done" : "Take \(count) \(count == 1 ? "topic" : "topics") to \(next?.kind.lowercased() ?? "your chat")") {
                        take(person)
                    }
                    .padding(.horizontal, Theme.gutter).padding(.vertical, 8).background(Theme.paper)
                }
            }
            .task {
                guard topics.isEmpty else { return }
                let found = await ForestAI.planAhead(for: person)
                topics = found
                chosen = Set(found.prefix(2).map(\.id))
                loading = false
            }
        }
    }

    /// Chosen topics are pinned to the leaf they came from, so they show up at the next chat.
    private func take(_ person: Person) {
        for topic in topics where chosen.contains(topic.id) {
            let match = person.leaves.first { $0.topic.localizedCaseInsensitiveCompare(topic.title) == .orderedSame }
                ?? person.leaves.filter { $0.category == topic.category }.max { $0.date < $1.date }
            if let match { store.setBringUp(true, leaf: match.id, person: person.id) }
        }
        dismiss()
    }
}
