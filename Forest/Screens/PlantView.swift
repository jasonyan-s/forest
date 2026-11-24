import SwiftUI

// 05 · Plant a new tree: add someone in a few taps, with a spoken first leaf if you like.

struct PlantView: View {
    @Environment(ForestStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var met = ""
    @State private var introducedBy = ""
    @State private var islandID: UUID?
    @State private var closeness: Closeness = .justMet
    @State private var firstLeaf = ""
    @State private var recorder = SpeechRecorder()
    @State private var planting = false

    private var firstName: String { name.split(separator: " ").first.map(String.init) ?? "" }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 12) {
                    CircleIconButton(systemName: "xmark", label: "Close") { dismiss() }
                    Text("Plant a new tree").style(.title)
                }

                field("Name") {
                    TextField("", text: $name).textContentType(.name).autocorrectionDisabled()
                }
                field("Where you met") {
                    TextField("", text: $met)
                }
                VStack(alignment: .leading, spacing: 8) {
                    field("Introduced by") {
                        TextField("", text: $introducedBy).textContentType(.name).autocorrectionDisabled()
                    }
                    // People already in the forest whose names match. Picking one fills in the full name,
                    // which is what links the new tree to theirs on Paths.
                    let typed = introducedBy.trimmingCharacters(in: .whitespaces)
                    let matches = typed.isEmpty ? [] : store.people
                        .filter { $0.name.localizedCaseInsensitiveContains(typed) && $0.name.caseInsensitiveCompare(typed) != .orderedSame }
                        .sorted { $0.name < $1.name }.prefix(4)
                    if !matches.isEmpty {
                        FlowLayout(spacing: 8) {
                            ForEach(Array(matches)) { person in
                                Chip(title: person.name, leading: AnyView(TreeView(health: store.health(of: person), width: 16))) {
                                    introducedBy = person.name
                                }
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Island").style(.footnote, Theme.secondary)
                    FlowLayout(spacing: 8) {
                        ForEach(store.islands) { island in
                            Chip(title: island.name, selected: islandID == island.id) { islandID = island.id }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("How well do you know them?").style(.footnote, Theme.secondary)
                    ClosenessPicker(selection: $closeness)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("First leaf").style(.footnote, Theme.secondary)
                    HStack(alignment: .center, spacing: 8) {
                        TextField("What did you talk about?", text: recorder.isRecording ? .constant(recorder.transcript) : $firstLeaf, axis: .vertical)
                            .font(TextStyle.callout.font).foregroundStyle(Theme.ink).lineLimit(1...5)
                        Button { toggleMic() } label: {
                            Image(systemName: recorder.isRecording ? "stop.fill" : "mic").font(.system(size: 13, weight: .medium)).foregroundStyle(.white)
                                .frame(width: 28, height: 28).background(Theme.record, in: Circle())
                                .frame(width: 40, height: 36)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(recorder.isRecording ? "Stop recording" : "Record first leaf")
                    }
                    .padding(.leading, 12).padding(.trailing, 2)
                    .fieldFill()
                }
            }
            .padding(.horizontal, Theme.gutter).padding(.bottom, 24)
        }
        .background(Theme.paper)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            let ready = !firstName.isEmpty && !planting
            BigButton(title: firstName.isEmpty ? "Plant a tree" : "Plant \(firstName)'s tree") { plant() }
                .disabled(!ready).opacity(ready ? 1 : 0.4)
                .padding(.horizontal, Theme.gutter).padding(.vertical, 8).background(Theme.paper)
        }
        .onAppear { if islandID == nil { islandID = store.islands.first?.id } }
        .onDisappear { recorder.stop() }
    }

    private func field(_ label: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label).style(.footnote, Theme.secondary)
            content()
                .font(TextStyle.callout.font).foregroundStyle(Theme.ink)
                .padding(.horizontal, 12).frame(minHeight: 36)
                .fieldFill()
                .accessibilityLabel(label)
        }
    }

    private func toggleMic() {
        if recorder.isRecording {
            recorder.stop()
            if !recorder.transcript.isEmpty { firstLeaf = recorder.transcript }
        } else {
            Task { if await recorder.requestAccess() { recorder.start() } }
        }
    }

    private func plant() {
        guard let islandID else { return }
        if recorder.isRecording { toggleMic() }
        planting = true
        // A new tree starts on its island's rhythm: every two weeks for friends, monthly for school and work.
        let person = Person(name: name.trimmingCharacters(in: .whitespaces), role: "", islandID: islandID, closeness: closeness,
                            cadenceDays: store.island(islandID)?.kind.rhythmDays ?? 28, met: met,
                            introducedBy: introducedBy.trimmingCharacters(in: .whitespaces))
        let note = firstLeaf.trimmingCharacters(in: .whitespacesAndNewlines)
        Task {
            var leaf: Leaf?
            if !note.isEmpty {
                let sorted = await ForestAI.sortDebrief(note, about: person)
                leaf = Leaf(category: sorted.category, topic: sorted.topic, text: sorted.advice.isEmpty ? note : sorted.advice,
                            date: .now, todos: sorted.nextSteps)
            }
            store.plant(person, firstLeaf: leaf)
            dismiss()
        }
    }
}
