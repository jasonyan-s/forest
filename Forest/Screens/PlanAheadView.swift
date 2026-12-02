import SwiftUI

// 10 · Plan ahead: questions to open with, then one list of talking points (what you owe them and topics from your leaves).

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
                                Button("Reschedule", systemImage: "calendar.badge.clock") { app.reschedule(afterMenu: booked) }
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
                        // Nothing booked yet: pick a day and time here, and it goes on the calendar.
                        if next == nil, !store.isScratch {
                            Button { app.booking = BookTarget(id: person.id) } label: {
                                Label("Book a time", systemImage: "calendar.badge.plus").font(TextStyle.callout.font.weight(.semibold)).foregroundStyle(Theme.water)
                                    .padding(.horizontal, 14).frame(minHeight: 40).background(Theme.waterTint, in: Capsule())
                                    .tapArea(vertical: 2)
                            }
                            .buttonStyle(PressStyle())
                            .padding(.top, 8)
                        }
                    }

                    if !icebreakers.isEmpty {
                        SectionTitle("Icebreakers")
                        // Tap a question to copy it, ready to paste into a message.
                        RowGroup(items: icebreakers) { question in
                            let done = copied == question
                            Button {
                                Haptic.pick()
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
                            .buttonStyle(DimPressStyle())
                            .accessibilityLabel(question)
                            .accessibilityHint(done ? "Copied" : "Copies the question")
                        }
                    }

                    // One list of things to raise: what you said you would do first, then topics from your leaves.
                    // Tick the ones you want; they go on the Next chat card on the person's page.
                    let items = points(for: person)
                    if loading || !items.isEmpty { SectionTitle("Talking points") }
                    ForEach(items) { item in
                        let on = chosen.contains(item.id)
                        Button { Haptic.pick(); if on { chosen.remove(item.id) } else { chosen.insert(item.id) } } label: {
                            HStack(alignment: .top, spacing: 12) {
                                LeafIcon(category: item.category, size: 24)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.title).style(.headline).multilineTextAlignment(.leading)
                                    if !item.detail.isEmpty {
                                        Text(item.detail).style(.subhead, Theme.secondary).multilineTextAlignment(.leading)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                Image(systemName: on ? "checkmark" : "plus").font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(on ? Theme.onAccent : Theme.ink)
                                    .frame(width: 28, height: 28).background(on ? Theme.pine : Theme.sunken, in: Circle())
                            }
                            .padding(16).card(fill: on ? Theme.pineTint : Theme.surface)
                        }
                        .buttonStyle(PressStyle())
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                    if loading {
                        HStack(spacing: 10) {
                            ProgressView().tint(Theme.pine)
                            Text("Reading your leaves…").style(.subhead, Theme.secondary)
                        }
                        .frame(maxWidth: .infinity, minHeight: 60)
                    }
                }
                .padding(.horizontal, Theme.gutter).padding(.bottom, 24)
            }
            .background(Theme.paper)
            .toolbar(.hidden, for: .navigationBar)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if !loading {
                    let count = chosen.count
                    BigButton(title: count == 0 ? "Back to \(person.firstName)" : "Take \(count) to \(next?.kind.lowercased() ?? "your chat")") {
                        take(person)
                    }
                    .padding(.horizontal, Theme.gutter).padding(.vertical, 8).background(Theme.paper)
                }
            }
            .task {
                guard topics.isEmpty, icebreakers.isEmpty else { return }
                // What you owe them is known at once; start with those ticked (or with whatever was picked last time).
                let saved = person.talking
                chosen = Set(points(for: person).filter { item in saved.isEmpty || saved.contains { $0.todoID == item.todoID } }.map(\.id))
                // Something to open with straight away, from simple rules; the model's own questions replace them when they arrive.
                icebreakers = Rules.icebreakers(for: person)
                // One after the other: the on-device model answers one request at a time.
                let questions = await ForestAI.icebreakers(for: person)
                if !questions.isEmpty { withAnimation(.snappy) { icebreakers = questions } }
                let found = await ForestAI.planAhead(for: person)
                topics = found
                // Topics already on the list stay ticked; with nothing picked yet, suggest the first two.
                let kept = found.filter { topic in saved.contains { $0.leafID != nil && $0.leafID == leaf(for: topic, of: person)?.id } }
                chosen.formUnion((saved.isEmpty ? Array(found.prefix(2)) : kept).map(\.id))
                loading = false
            }
        }
    }

    /// The leaf a suggested topic came from: the one with the same title, else the newest of its kind.
    private func leaf(for topic: PrepTopic, of person: Person) -> Leaf? {
        person.leaves.first { $0.topic.localizedCaseInsensitiveCompare(topic.title) == .orderedSame }
            ?? person.leaves.filter { $0.category == topic.category }.max { $0.date < $1.date }
    }

    /// Everything that could be raised: open to-dos (newest leaf first), then the topics suggested from the leaves.
    private func points(for person: Person) -> [TalkingPoint] {
        let owed = person.leaves.sorted { $0.date > $1.date }.flatMap { leaf in
            leaf.todos.filter { !$0.done }.map { TalkingPoint(id: $0.id, title: $0.text, category: leaf.category, leafID: leaf.id, todoID: $0.id) }
        }
        let suggested = topics.map { TalkingPoint(id: $0.id, title: $0.title, detail: $0.reason, category: $0.category, leafID: leaf(for: $0, of: person)?.id) }
        return owed + suggested
    }

    /// Saves the ticked items as the list for the next chat. They show on the Next chat card on the person's page.
    private func take(_ person: Person) {
        Haptic.done()
        store.setTalkingPoints(points(for: person).filter { chosen.contains($0.id) }, for: person.id)
        dismiss()
    }
}
