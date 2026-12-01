import SwiftUI

// 05 · Plant a new tree: add someone in a few taps, with a first leaf if you like.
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
    @State private var tree: TreeKind = .oak
    @State private var met = ""
    @State private var introducedBy = ""
    @State private var islandID: UUID?
    @State private var closeness: Closeness = .justMet
    @State private var firstLeaf = ""
    @State private var phone = ""
    @State private var email = ""
    @State private var planting = false
    @State private var addingIsland = false
    private enum Field { case name, role }
    /// A new tree opens with the keyboard up on the first empty box, so you can start typing at once.
    @FocusState private var focus: Field?

    private var firstName: String { name.split(separator: " ").first.map(String.init) ?? "" }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 12) {
                    CircleIconButton(systemName: "xmark", label: "Close") { dismiss() }
                    Text(editing.map { "Edit \($0.firstName)" } ?? "Plant a new tree").style(.title).lineLimit(1).minimumScaleFactor(0.7)
                }

                field("Name", required: true) {
                    TextField("", text: $name).textContentType(.name).autocorrectionDisabled().focused($focus, equals: .name)
                }
                field("What they do", required: true) {
                    TextField("", text: $role).focused($focus, equals: .role)
                }
                field("Where you met", required: true) {
                    TextField("", text: $met)
                }
                field("Phone") {
                    TextField("", text: $phone).textContentType(.telephoneNumber).keyboardType(.phonePad)
                }
                field("Email") {
                    TextField("", text: $email).textContentType(.emailAddress).keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                }
                // Who introduced you is picked from the people already in your forest, or left as no one.
                VStack(alignment: .leading, spacing: 8) {
                    Text("Introduced by").style(.footnote, Theme.secondary)
                    Menu {
                        Picker("Introduced by", selection: $introducedBy) {
                            Text("No one").tag("")
                            ForEach(introducers, id: \.self) { Text($0).tag($0) }
                        }
                    } label: {
                        HStack {
                            Text(introducedBy.isEmpty ? "No one" : introducedBy)
                                .font(TextStyle.callout.font).foregroundStyle(introducedBy.isEmpty ? Theme.secondary : Theme.ink)
                            Spacer()
                            Image(systemName: "chevron.up.chevron.down").font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.secondary)
                        }
                        .padding(.horizontal, 12).frame(minHeight: 36)
                        .fieldFill()
                        .tapArea(vertical: 4)
                    }
                    .accessibilityLabel("Introduced by")
                    .accessibilityValue(introducedBy.isEmpty ? "No one" : introducedBy)
                }

                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 3) {
                        Text("Island").style(.footnote, Theme.secondary)
                        Text("*").font(TextStyle.footnote.font.weight(.semibold)).foregroundStyle(Theme.record).accessibilityLabel("needed")
                    }
                    FlowLayout(spacing: 8) {
                        ForEach(store.islands) { island in
                            Chip(title: island.name, selected: islandID == island.id) { islandID = island.id }
                        }
                        // Not the island you want? Make it here; it is picked as soon as it is added.
                        Chip(title: "New island", tint: Theme.pine, leading: AnyView(Image(systemName: "plus").font(.system(size: 12, weight: .bold)))) { addingIsland = true }
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("How well do you know them?").style(.footnote, Theme.secondary)
                    ClosenessPicker(selection: $closeness)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Tree").style(.footnote, Theme.secondary)
                    TreePicker(selection: $tree)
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
                        TextField("", text: $firstLeaf, axis: .vertical)
                            // Three lines tall from the start: it is a place to write a sentence or two, not a one-word box.
                            .font(TextStyle.callout.font).foregroundStyle(Theme.ink).lineLimit(3...6)
                            .padding(.horizontal, 12).padding(.vertical, 10)
                            .fieldFill()
                            .accessibilityLabel("First leaf")
                    }
                }
            }
            .padding(.horizontal, Theme.gutter).padding(.bottom, 24)
            // As a sheet (editing) the form starts at the sheet's rounded top edge, so the close button needs room to clear the corner.
            .padding(.top, editing == nil ? 0 : 22)
        }
        .background(Theme.paper)
        .scrollDismissesKeyboard(.immediately)
        .sheet(isPresented: $addingIsland) { NewIslandSheet() }
        .onChange(of: store.islands.count) { before, now in
            if now > before, let newest = store.islands.last { islandID = newest.id }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            // Name, what they do and where you met are needed (the ones with a red star); the rest can wait.
            // A tree has to stand somewhere: an island is needed too.
            let ready = !name.tidied.isEmpty && !role.tidied.isEmpty && !met.tidied.isEmpty && !planting && islandID.flatMap(store.island) != nil
            BigButton(title: editing != nil ? "Save changes" : firstName.isEmpty ? "Plant a tree" : "Plant \(firstName)'s tree") {
                if editing != nil { saveEdits() } else { plant() }
            }
                .disabled(!ready).opacity(ready ? 1 : 0.4)
                .padding(.horizontal, Theme.gutter).padding(.vertical, 8).background(Theme.paper)
        }
        .onAppear {
            if let editing {
                name = editing.name; role = editing.role; met = editing.met; introducedBy = editing.introducedBy
                phone = editing.phone ?? ""; email = editing.email ?? ""
                islandID = editing.islandID; closeness = editing.closeness; cadence = editing.cadenceDays; tree = editing.treeKind
            } else if islandID == nil {
                // Started from an island's own page, the form opens on that island.
                islandID = app.plantOn ?? store.islands.first?.id
                app.plantOn = nil
                if let carried = app.plantName, name.isEmpty { name = carried }
                app.plantName = nil
                // A new tree starts as a kind picked at random, so a forest planted without thinking about it is still mixed.
                tree = TreeKind.allCases.randomElement() ?? .oak
                // Editing someone leaves the keyboard down: you came to change one thing, and it may not be the name.
                focus = name.isEmpty ? .name : .role
            }
        }
    }

    /// Everyone who could have introduced this person: the forest by name, without the person themself.
    /// A name typed before introducers were picked from a list is kept as a choice so editing does not lose it.
    private var introducers: [String] {
        var names = store.people.filter { $0.id != editing?.id }.map(\.name).sorted()
        if !introducedBy.isEmpty, !names.contains(introducedBy) { names.insert(introducedBy, at: 0) }
        return names
    }

    /// A labelled field. A needed one carries a red star after its label.
    private func field(_ label: String, required: Bool = false, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 3) {
                Text(label).style(.footnote, Theme.secondary)
                if required { Text("*").font(TextStyle.footnote.font.weight(.semibold)).foregroundStyle(Theme.record).accessibilityLabel("needed") }
            }
            content()
                .font(TextStyle.callout.font).foregroundStyle(Theme.ink)
                .padding(.horizontal, 12).frame(minHeight: 36)
                .fieldFill()
                .accessibilityLabel(label)
        }
    }

    private func saveEdits() {
        guard var person = editing, let islandID else { return }
        person.name = name.tidied
        person.role = role.tidied
        person.met = met
        person.introducedBy = introducedBy.tidied
        person.phone = phone.tidied.isEmpty ? nil : phone.tidied
        person.email = email.tidied.isEmpty ? nil : email.tidied
        person.islandID = islandID
        person.closeness = closeness
        person.cadenceDays = cadence
        person.tree = tree
        store.update(person)
        Haptic.done()
        dismiss()
    }

    private func plant() {
        guard let islandID else { return }
        planting = true
        // A new tree starts on its island's rhythm: every two weeks for friends, monthly for school and work.
        let person = Person(name: name.tidied, role: role.tidied, islandID: islandID, closeness: closeness,
                            cadenceDays: store.island(islandID)?.kind.rhythmDays ?? 28, met: met,
                            introducedBy: introducedBy.tidied, tree: tree,
                            phone: phone.tidied.isEmpty ? nil : phone.tidied, email: email.tidied.isEmpty ? nil : email.tidied)
        let note = firstLeaf.trimmingCharacters(in: .whitespacesAndNewlines)
        Task {
            var leaf: Leaf?
            if !note.isEmpty {
                let sorted = await ForestAI.sortDebrief(note, about: person)
                // The first leaf is one leaf. If the note covers several subjects it is kept whole, filed under the first one.
                let first = sorted.leaves.first
                leaf = Leaf(category: first?.category ?? .life, topic: first?.topic ?? "Catch-up",
                            text: sorted.leaves.count == 1 ? first?.text ?? note : note,
                            date: store.today, todos: sorted.nextSteps)
            }
            let before = store.moment()
            store.plant(person, firstLeaf: leaf)
            dismiss()
            // Land on the new person's page, where the tree and its first leaf are.
            app.open(person: person.id)
            app.confirm("\(person.firstName)'s tree is planted", health: store.health(of: person), kind: person.treeKind) { [store] in store.restore(before) }
        }
    }
}

/// Every kind of tree, drawn healthy with its name, four to a row. Same look as the closeness picker above it.
struct TreePicker: View {
    @Binding var selection: TreeKind

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 4), spacing: 8) {
            ForEach(TreeKind.allCases) { kind in
                let on = selection == kind
                Button { Haptic.pick(); selection = kind } label: {
                    VStack(spacing: 6) {
                        TreeView(health: .healthy, kind: kind, width: 38).opacity(on ? 1 : 0.4)
                        Text(kind.title).font(TextStyle.caption.font.weight(on ? .semibold : .medium)).foregroundStyle(Theme.ink)
                            .lineLimit(1).minimumScaleFactor(0.7)
                        Capsule().fill(on ? Theme.pine : .clear).frame(width: 22, height: 3)
                    }
                    .frame(maxWidth: .infinity, minHeight: 76, alignment: .bottom)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(kind.title) tree")
                .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
            }
        }
        // Same cap as the closeness picker above it, so the two rows of labels are one size.
        .dynamicTypeSize(...DynamicTypeSize.large)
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
