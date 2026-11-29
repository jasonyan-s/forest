import SwiftUI

// 10 · Plan ahead: questions to open with, what you owe them, and what to bring up, from your own leaves.

struct PlanAheadView: View {
    @Environment(ForestStore.self) private var store
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss
    var personID: UUID
    @State private var topics: [PrepTopic] = []
    @State private var icebreakers: [String] = []
    @State private var copied: String?
    @State private var chosen: Set<UUID> = []
    @State private var loading = true
    @State private var confirmingCancel = false

    var body: some View {
        if let person = store.person(personID) {
            let next = store.chatsComingUp.first { $0.personID == personID } ?? store.chatsToDebrief.first { $0.personID == personID }
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        CircleIconButton(systemName: "chevron.left", label: "Back") { dismiss() }
                        Spacer()
                        // Changing your mind about a chat that is booked.
                        if let booked = store.chatsComingUp.first(where: { $0.personID == personID }) {
                            MoreMenu(label: "More for this \(booked.kind.lowercased())") {
                                Button("Cancel this \(booked.kind.lowercased())", systemImage: "trash", role: .destructive) { confirmingCancel = true }
                            }
                            .confirmationDialog("Cancel \(booked.kind.lowercased()) with \(person.firstName) on \(booked.date.shortDay)?",
                                                isPresented: $confirmingCancel, titleVisibility: .visible) {
                                Button("Cancel this \(booked.kind.lowercased())", role: .destructive) {
                                    let before = store.moment()
                                    Haptic.warn(); store.deleteChat(booked.id)
                                    app.confirm("Cancelled the \(booked.kind.lowercased())", feel: false) { [store] in store.restore(before) }
                                }
                                Button("Keep it", role: .cancel) {}
                            }
                        }
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Plan ahead").style(.largeTitle)
                        Text(next.map { "\($0.kind) with \(person.firstName) on \($0.date.shortDay) at \($0.date.clock)" } ?? "With \(person.firstName)")
                            .style(.subhead, Theme.secondary)
                    }

                    if !icebreakers.isEmpty {
                        SectionTitle("Icebreakers")
                        // Tap a question to copy it, ready to paste into a message.
                        RowGroup(items: icebreakers) { question in
                            let done = copied == question
                            Button {
                                UIPasteboard.general.string = question
                                withAnimation(.snappy) { copied = question }
                            } label: {
                                HStack(alignment: .top, spacing: 12) {
                                    Text(question).style(.quote).multilineTextAlignment(.leading)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                    Image(systemName: done ? "checkmark" : "doc.on.doc").font(.system(size: 12, weight: .bold))
                                        .foregroundStyle(done ? Theme.onAccent : Theme.ink)
                                        .frame(width: 28, height: 28).background(done ? Theme.pine : Theme.sunken, in: Circle())
                                }
                                .padding(14).contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(question)
                            .accessibilityHint(done ? "Copied" : "Copies the question")
                        }
                    }

                    let owed = person.leaves.flatMap { leaf in leaf.todos.filter { !$0.done }.map { (leaf, $0) } }
                    if !owed.isEmpty {
                        SectionTitle("Follow up")
                        ForEach(owed, id: \.1.id) { leaf, todo in
                            Button { Haptic.pick(); store.toggleTodo(todo.id, leaf: leaf.id, person: personID) } label: {
                                HStack(alignment: .top, spacing: 12) {
                                    Image(systemName: "circle").font(.system(size: 22)).foregroundStyle(Theme.secondary)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(todo.text).style(.body).multilineTextAlignment(.leading)
                                        HStack(spacing: 4) {
                                            LeafIcon(category: leaf.category, size: 14)
                                            Text(leaf.category.title).style(.footnote, Theme.secondary)
                                        }
                                    }
                                    Spacer()
                                    Text(leaf.date.monthDay).style(.footnote, Theme.secondary)
                                }
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityValue("Not done")
                        }
                    }

                    if loading || !topics.isEmpty { SectionTitle("Bring up") }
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
                if !loading {
                    let count = chosen.count
                    BigButton(title: count == 0 ? "Back to \(person.firstName)" : "Take \(count) \(count == 1 ? "topic" : "topics") to \(next?.kind.lowercased() ?? "your chat")") {
                        take(person)
                    }
                    .padding(.horizontal, Theme.gutter).padding(.vertical, 8).background(Theme.paper)
                }
            }
            .task {
                guard topics.isEmpty, icebreakers.isEmpty else { return }
                // Something to open with straight away, from simple rules; the model's own questions replace them when they arrive.
                icebreakers = Rules.icebreakers(for: person)
                // One after the other: the on-device model answers one request at a time.
                let questions = await ForestAI.icebreakers(for: person)
                if !questions.isEmpty { withAnimation(.snappy) { icebreakers = questions } }
                let found = await ForestAI.planAhead(for: person)
                topics = found
                // Start from what is already on the list for next time; with nothing picked yet, suggest the first two.
                let kept = found.filter { leaf(for: $0, of: person)?.bringUp == true }
                chosen = Set((kept.isEmpty ? Array(found.prefix(2)) : kept).map(\.id))
                loading = false
            }
        }
    }

    /// The leaf a suggested topic came from: the one with the same title, else the newest of its kind.
    private func leaf(for topic: PrepTopic, of person: Person) -> Leaf? {
        person.leaves.first { $0.topic.localizedCaseInsensitiveCompare(topic.title) == .orderedSame }
            ?? person.leaves.filter { $0.category == topic.category }.max { $0.date < $1.date }
    }

    /// Marks the chosen topics' leaves "for next chat" and unmarks the ones left out.
    /// The mark shows on the leaf's card and sheet on the person's page.
    private func take(_ person: Person) {
        // Two topics can come from the same leaf, so work out the leaves first: picked wins over left out.
        let picked = Set(topics.filter { chosen.contains($0.id) }.compactMap { leaf(for: $0, of: person)?.id })
        let offered = Set(topics.compactMap { leaf(for: $0, of: person)?.id })
        for id in offered { store.setBringUp(picked.contains(id), leaf: id, person: person.id) }
        dismiss()
    }
}
