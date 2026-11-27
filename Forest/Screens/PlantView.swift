import SwiftUI

// 05 · Plant a new tree: add someone in a few taps, with a spoken first leaf if you like.
// Given someone who is already in the forest, the same form edits them.

struct PlantView: View {
    @Environment(ForestStore.self) private var store
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss
    /// The person being edited, or nil to plant someone new.
    var editing: Person?
    @State private var name = ""
    @State private var role = ""
    @State private var cadence = 28
    @State private var met = ""
    @State private var introducedBy = ""
    @State private var islandID: UUID?
    @State private var closeness: Closeness = .justMet
    @State private var firstLeaf = ""
    @State private var recorder = SpeechRecorder()
    @State private var planting = false
    @State private var micProblem: String?

    private var firstName: String { name.split(separator: " ").first.map(String.init) ?? "" }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 12) {
                    CircleIconButton(systemName: "xmark", label: "Close") { dismiss() }
                    Text(editing.map { "Edit \($0.firstName)" } ?? "Plant a new tree").style(.title)
                }

                field("Name") {
                    TextField("", text: $name).textContentType(.name).autocorrectionDisabled()
                }
                field("What they do") {
                    TextField("", text: $role)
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

                if editing != nil {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Water every").style(.footnote, Theme.secondary)
                        Picker("Water every", selection: $cadence) {
                            ForEach(Cadence.options(including: cadence), id: \.self) { Text(Cadence.title($0)).tag($0) }
                        }
                        .pickerStyle(.segmented)
                    }
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("First leaf").style(.footnote, Theme.secondary)
                        HStack(alignment: .center, spacing: 8) {
                            TextField("", text: recorder.isRecording ? .constant(recorder.transcript) : $firstLeaf, axis: .vertical)
                                .font(TextStyle.callout.font).foregroundStyle(Theme.ink).lineLimit(1...5)
                                .accessibilityLabel("First leaf")
                            Button { toggleMic() } label: {
                                Image(systemName: recorder.isRecording ? "stop.fill" : "mic").font(.system(size: 13, weight: .medium)).foregroundStyle(Theme.onAccent)
                                    .frame(width: 28, height: 28).background(Theme.record, in: Circle())
                                    .frame(width: 40, height: 36)
                                    .tapArea(horizontal: 2, vertical: 4)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(recorder.isRecording ? "Stop recording" : "Record first leaf")
                        }
                        .padding(.leading, 12).padding(.trailing, 2)
                        .fieldFill()
                        // Why the microphone did nothing, when it did nothing.
                        if let problem = micProblem ?? recorder.errorMessage {
                            Text(problem).style(.footnote, Theme.record)
                        }
                    }
                }
            }
            .padding(.horizontal, Theme.gutter).padding(.bottom, 24)
        }
        .background(Theme.paper)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            let ready = !firstName.isEmpty && !planting
            BigButton(title: editing != nil ? "Save changes" : firstName.isEmpty ? "Plant a tree" : "Plant \(firstName)'s tree") {
                if editing != nil { saveEdits() } else { plant() }
            }
                .disabled(!ready).opacity(ready ? 1 : 0.4)
                .padding(.horizontal, Theme.gutter).padding(.vertical, 8).background(Theme.paper)
        }
        .onAppear {
            if let editing {
                name = editing.name; role = editing.role; met = editing.met; introducedBy = editing.introducedBy
                islandID = editing.islandID; closeness = editing.closeness; cadence = editing.cadenceDays
            } else if islandID == nil {
                // Started from an island's own page, the form opens on that island.
                islandID = app.plantOn ?? store.islands.first?.id
                app.plantOn = nil
                if let carried = app.plantName, name.isEmpty { name = carried }
                app.plantName = nil
            }
        }
        .onDisappear { recorder.stop() }
        // If recording stops on its own (an error, or the three-minute limit), keep what was heard.
        .onChange(of: recorder.isRecording) { _, recording in
            if !recording, !recorder.transcript.isEmpty { firstLeaf = recorder.transcript }
        }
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
            micProblem = nil
            Task {
                if await recorder.requestAccess() { recorder.start() }
                else { micProblem = "Forest can't use the microphone. Allow it in Settings, or type instead." }
            }
        }
    }

    private func saveEdits() {
        guard var person = editing, let islandID else { return }
        person.name = name.trimmingCharacters(in: .whitespaces)
        person.role = role.trimmingCharacters(in: .whitespaces)
        person.met = met
        person.introducedBy = introducedBy.trimmingCharacters(in: .whitespaces)
        person.islandID = islandID
        person.closeness = closeness
        person.cadenceDays = cadence
        store.update(person)
        dismiss()
    }

    private func plant() {
        guard let islandID else { return }
        if recorder.isRecording { toggleMic() }
        planting = true
        // A new tree starts on its island's rhythm: every two weeks for friends, monthly for school and work.
        let person = Person(name: name.trimmingCharacters(in: .whitespaces), role: role.trimmingCharacters(in: .whitespaces), islandID: islandID, closeness: closeness,
                            cadenceDays: store.island(islandID)?.kind.rhythmDays ?? 28, met: met,
                            introducedBy: introducedBy.trimmingCharacters(in: .whitespaces))
        let note = firstLeaf.trimmingCharacters(in: .whitespacesAndNewlines)
        Task {
            var leaf: Leaf?
            if !note.isEmpty {
                let sorted = await ForestAI.sortDebrief(note, about: person)
                leaf = Leaf(category: sorted.category, topic: sorted.topic, text: sorted.advice.isEmpty ? note : sorted.advice,
                            date: store.today, todos: sorted.nextSteps)
            }
            store.plant(person, firstLeaf: leaf)
            dismiss()
        }
    }
}

/// How often to water: the choices offered, and what to call them.
enum Cadence {
    /// The usual three, plus whatever this person is on now so their own rhythm is never missing from the picker.
    static func options(including current: Int) -> [Int] { Array(Set([14, 28, 90, current])).sorted() }

    static func title(_ days: Int) -> String {
        switch days {
        case 14: "2 weeks"
        case 21: "3 weeks"
        case 28: "1 month"
        case 90: "3 months"
        default: "\(days) days"
        }
    }
}
