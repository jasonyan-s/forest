import SwiftUI

// 04 · Debrief: say how it went, the phone sorts it, you fix anything, the tree grows a leaf.
// 04 ready → 04r recording → 04s sorting → 04b sorted.

struct DebriefView: View {
    @Environment(ForestStore.self) private var store
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss
    var target: DebriefTarget

    private enum Phase { case ready, recording, typing, sorting, sorted }
    @State private var phase: Phase = .ready
    @State private var recorder = SpeechRecorder()
    @State private var transcript = ""
    @State private var result = DebriefResult(leaves: [], nextSteps: [], topics: [])
    @State private var closeness: Closeness = .knowABit
    @State private var cadence = 28
    @FocusState private var typing: Bool

    private var person: Person? { store.person(target.personID) }
    private var chat: Chat? { store.chats.first { $0.id == target.chatID } }

    var body: some View {
        Group {
            if let person {
                switch phase {
                // One screen for both, so the red button is the same view in the same place before and after you press it.
                case .ready, .recording: capture(person)
                case .typing: typed(person)
                case .sorting: sorting
                case .sorted: sorted(person)
                }
            } else {
                // The person is gone (deleted, or this was opened from the frame-rate test's made-up forest). Never a blank screen with no way out.
                VStack(spacing: 14) {
                    Text("This person is no longer in your forest").style(.headline)
                    BigButton(title: "Close") { dismiss() }
                }
                .padding(Theme.gutter).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        // Fill the whole cover. The typing screen is shorter than the screen, and without this the page
        // underneath showed through above and below it.
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Theme.paper.ignoresSafeArea())
        .onAppear {
            if let person { closeness = person.closeness; cadence = person.cadenceDays }
        }
        .onDisappear { recorder.stop() }
    }

    private func question(_ person: Person) -> String {
        guard let chat else { return "How was your chat with \(person.firstName)?" }
        return "How was \(chat.kind == "Met" ? "meeting" : chat.kind.lowercased()) with \(person.firstName)?"
    }

    private func topRow(_ leading: String, action: @escaping () -> Void) -> some View {
        HStack {
            Button(leading, action: action).font(TextStyle.callout.font.weight(.semibold)).foregroundStyle(Theme.pine)
                .frame(minHeight: 44)
            Spacer()
            if let chat {
                // The clock alone only makes sense for a chat that ended today.
                let sameDay = Calendar.current.isDate(chat.date, inSameDayAs: store.today)
                Text("Ended \(sameDay ? chat.date.clock : chat.date.shortDay)").style(.footnote, Theme.secondary)
            }
        }
    }

    private func heading(_ person: Person) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(question(person)).style(.largeTitle).fixedSize(horizontal: false, vertical: true)
            if let place = chat?.place, !place.isEmpty { Text(place).style(.subhead, Theme.secondary) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: 04 · Ready and 04r · Recording

    /// Before and during a recording. Every part keeps its size in both, so pressing the red button changes
    /// what is inside it (a microphone, then three moving bars) and nothing on the screen shifts.
    private func capture(_ person: Person) -> some View {
        let live = phase == .recording
        return VStack(spacing: 16) {
            topRow("Later") { dismiss() }
            heading(person)
            Spacer()
            Button {
                Haptic.tap()
                if live { stopRecording(person) } else { startRecording() }
            } label: {
                ZStack {
                    // The rings are always there and only fade in, so the button's place never depends on them.
                    Circle().fill(Theme.record.opacity(0.12)).frame(width: 176, height: 176).opacity(live ? 1 : 0)
                    Circle().fill(Theme.record.opacity(0.2)).frame(width: 144, height: 144).opacity(live ? 1 : 0)
                    Circle().fill(Theme.record).frame(width: 112, height: 112).lift(.floating)
                    if live {
                        // Three bars rising and falling: the usual sign that sound is being recorded. Tapping still stops it.
                        RecordingBars().transition(.opacity)
                    } else {
                        Image(systemName: "mic").font(.system(size: 34, weight: .medium)).foregroundStyle(Theme.onAccent).transition(.opacity)
                    }
                }
                .frame(width: 176, height: 176)
            }
            .buttonStyle(PressStyle())
            .accessibilityLabel(live ? "Stop recording" : "Record")
            // The timer and the words heard so far. The room for them is kept before recording starts.
            VStack(spacing: 16) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("Listening")
                    Text(clock(recorder.elapsed)).monospacedDigit()
                }
                .font(TextStyle.headline.font).foregroundStyle(Theme.record).lineLimit(1)
                ScrollView {
                    Text(recorder.transcript.isEmpty ? " " : "“\(recorder.transcript)”").style(.quote).multilineTextAlignment(.center)
                }
                .frame(height: 110)
            }
            .opacity(live ? 1 : 0)
            .accessibilityHidden(!live)
            Spacer()
            Button(live ? "Start over" : "Type instead") {
                if live { recorder.stop(); phase = .ready } else { phase = .typing; typing = true }
            }
            .font(TextStyle.callout.font.weight(.semibold)).foregroundStyle(Theme.pine).frame(minHeight: 44)
        }
        .padding(.horizontal, Theme.gutter).padding(.bottom, 12)
        .animation(.easeOut(duration: 0.2), value: live)
        .onChange(of: recorder.isRecording) { _, on in
            // The recorder stopped itself (three-minute limit or an error).
            if !on, phase == .recording { stopRecording(person) }
        }
    }

    private func startRecording() {
        if DebugLaunch.fakesRecording { phase = .recording; return }
        Task {
            if await recorder.requestAccess() {
                recorder.start()
                phase = recorder.isRecording ? .recording : .typing
            } else {
                phase = .typing
            }
        }
    }

    private func stopRecording(_ person: Person) {
        recorder.stop()
        transcript = recorder.transcript
        if transcript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            phase = .typing; typing = true
        } else {
            sort(person)
        }
    }

    private func clock(_ t: TimeInterval) -> String {
        String(format: "%d:%02d", Int(t) / 60, Int(t) % 60)
    }

    // MARK: Type instead

    private func typed(_ person: Person) -> some View {
        VStack(spacing: 16) {
            topRow("Later") { dismiss() }
            heading(person)
            TextEditor(text: $transcript)
                .focused($typing)
                .font(TextStyle.callout.font).foregroundStyle(Theme.ink)
                .scrollContentBackground(.hidden)
                .padding(10)
                .frame(maxHeight: 220)
                .fieldFill(radius: 16)
                .accessibilityLabel("What you talked about")
            BigButton(title: "Sort it") { typing = false; sort(person) }
                .disabled(transcript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .opacity(transcript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.4 : 1)
        }
        .padding(.horizontal, Theme.gutter).padding(.bottom, 12)
    }

    // MARK: 04s · Sorting

    private var sorting: some View {
        VStack(spacing: 14) {
            // A way out if the on-device model is slow. What you said is kept.
            topRow("Back to what you said") { phase = .typing }
            Spacer()
            ProgressView().controlSize(.large).tint(Theme.pine)
            Text("Sorting what you said…").style(.headline)
            Spacer()
        }
        .padding(.horizontal, Theme.gutter)
        .frame(maxWidth: .infinity)
    }

    private func sort(_ person: Person) {
        phase = .sorting
        Task {
            let sortedResult = await ForestAI.sortDebrief(transcript, about: person)
            // If you went back while it was working, its answer is no longer wanted.
            guard phase == .sorting else { return }
            result = sortedResult
            // The model sometimes gives the same next step twice.
            var seen = Set<String>()
            result.nextSteps = sortedResult.nextSteps.filter { seen.insert($0.text.lowercased().trimmingCharacters(in: .whitespaces)).inserted }
            withAnimation { phase = .sorted }
        }
    }

    // MARK: 04b · Sorted

    private func sorted(_ person: Person) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                topRow("Start over") { transcript = ""; phase = .ready }
                Text(chat.map { "\($0.kind) with \(person.firstName)" } ?? "Chat with \(person.firstName)").style(.largeTitle)

                // One card per thing they said. Each becomes its own leaf; the x drops one you don't want kept.
                if !result.leaves.isEmpty { SectionTitle(result.leaves.count == 1 ? "New leaf" : "\(result.leaves.count) new leaves") }
                ForEach($result.leaves) { $leaf in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Menu {
                                Picker("Category", selection: $leaf.category) {
                                    ForEach(LeafCategory.allCases) { Text($0.title).tag($0) }
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    LeafIcon(category: leaf.category, size: 18)
                                    Text("\(leaf.category.title) leaf").style(.footnote, Theme.secondary)
                                    Image(systemName: "chevron.down").font(.system(size: 10, weight: .bold)).foregroundStyle(Theme.secondary)
                                }
                                .frame(minHeight: 32).tapArea(vertical: 6)
                            }
                            Spacer()
                            Button { withAnimation(.snappy) { result.leaves.removeAll { $0.id == leaf.id } } } label: {
                                Image(systemName: "xmark").font(.system(size: 12, weight: .bold)).foregroundStyle(Theme.secondary)
                                    .frame(width: 32, height: 32).tapArea(horizontal: 6, vertical: 6)
                            }
                            .accessibilityLabel("Remove this leaf")
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Topic").style(.footnote, Theme.secondary)
                            TextField("", text: $leaf.topic).font(TextStyle.headline.font).foregroundStyle(Theme.ink)
                                .accessibilityLabel("Topic")
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("What they said").style(.footnote, Theme.secondary)
                            TextField("", text: $leaf.text, axis: .vertical).font(TextStyle.quote.font).foregroundStyle(Theme.ink)
                                .accessibilityLabel("What they said")
                        }
                    }
                    .padding(16).card()
                }

                if !result.nextSteps.isEmpty {
                    SectionTitle("Next steps")
                    ForEach($result.nextSteps) { $step in
                        HStack(spacing: 12) {
                            Image(systemName: "circle").font(.system(size: 22)).foregroundStyle(Theme.secondary)
                            TextField("", text: $step.text, axis: .vertical).font(TextStyle.body.font).foregroundStyle(Theme.ink)
                                .accessibilityLabel("Next step")
                            if !step.due.isEmpty { Text(step.due).style(.footnote, Theme.secondary) }
                            Button { result.nextSteps.removeAll { $0.id == step.id } } label: {
                                Image(systemName: "xmark").font(.system(size: 12, weight: .bold)).foregroundStyle(Theme.secondary)
                                    .frame(width: 32, height: 44).tapArea(horizontal: 6)
                            }
                            .accessibilityLabel("Remove next step")
                        }
                    }
                }

                SectionTitle("How close are you now?")
                ClosenessPicker(selection: $closeness)

                HStack {
                    SectionTitle("Water again in")
                    Text("Next nudge \(store.today.addingTimeInterval(Double(cadence) * 86_400).monthDay)").style(.footnote, Theme.secondary).fixedSize()
                }
                Picker("Water again in", selection: $cadence) {
                    ForEach(Cadence.options(including: person.cadenceDays), id: \.self) { Text(Cadence.title($0)).tag($0) }
                }
                .pickerStyle(.segmented)
            }
            .padding(.horizontal, Theme.gutter).padding(.bottom, 24)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            BigButton(title: "Save & grow \(person.firstName)'s tree") {
                let grown = result.leaves.filter { !$0.text.trimmingCharacters(in: .whitespaces).isEmpty }.count
                let before = store.moment()
                store.saveDebrief(for: person.id, chatID: target.chatID, transcript: transcript, result: result, closeness: closeness, cadenceDays: cadence)
                dismiss()
                // Started from Chats or Water, the debrief ends on the person's page, where the new leaves are.
                app.open(person: person.id)
                // Say what the save did, on the screen underneath, with the tree as it is now.
                app.confirm(grown == 0 ? "\(person.firstName)'s tree is watered" : grown == 1 ? "\(person.firstName)'s tree grew a leaf" : "\(person.firstName)'s tree grew \(grown) leaves",
                            health: store.person(person.id).map { store.health(of: $0) } ?? .healthy, kind: person.treeKind) { [store] in store.restore(before) }
            }
            .padding(.horizontal, Theme.gutter).padding(.vertical, 8).background(Theme.paper)
        }
    }
}

/// Five steps from "Just met" to "Mentor", shown as a tree that fills out.
struct ClosenessPicker: View {
    @Binding var selection: Closeness

    var body: some View {
        HStack(alignment: .bottom, spacing: 0) {
            ForEach(Closeness.allCases) { level in
                let on = selection == level
                Button { if selection != level { Haptic.pick() }; selection = level } label: {
                    VStack(spacing: 6) {
                        TreeView(health: .healthy, width: 26 + CGFloat(level.rawValue) * 4).opacity(on ? 1 : 0.4)
                        // One line always: "Know a bit" is the longest, and wrapped it sits lower than its neighbours.
                        Text(level.title).font(TextStyle.caption.font.weight(on ? .semibold : .medium)).foregroundStyle(Theme.ink)
                            .lineLimit(1).minimumScaleFactor(0.7).padding(.horizontal, 1)
                        Capsule().fill(on ? Theme.pine : .clear).frame(width: 22, height: 3)
                    }
                    .frame(maxWidth: .infinity, minHeight: 76, alignment: .bottom)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
                // Just the level. The little tree is decoration and would otherwise be read out as "Healthy tree".
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(level.title)
                .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
            }
        }
        // Five labels share one row, so they stop growing at the standard size and stay the same size as each other.
        .dynamicTypeSize(...DynamicTypeSize.large)
    }
}

/// Lays chips out in rows, wrapping when a row is full.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(subviews, width: proposal.width ?? .infinity)
        return CGSize(width: proposal.width ?? rows.width, height: rows.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = arrange(subviews, width: bounds.width)
        for (index, origin) in rows.origins.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + origin.x, y: bounds.minY + origin.y), proposal: .unspecified)
        }
    }

    private func arrange(_ subviews: Subviews, width: CGFloat) -> (origins: [CGPoint], width: CGFloat, height: CGFloat) {
        var origins: [CGPoint] = []
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, widest: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width { x = 0; y += rowHeight + spacing; rowHeight = 0 }
            origins.append(CGPoint(x: x, y: y))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            widest = max(widest, x - spacing)
        }
        return (origins, widest, y + rowHeight)
    }
}

/// Three vertical bars that rise and fall out of step with each other while recording.
/// With Reduce Motion on they hold still at three heights.
struct RecordingBars: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var color: Color = Theme.onAccent

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            HStack(alignment: .center, spacing: 6) {
                ForEach(0..<3, id: \.self) { i in
                    // Each bar follows its own slow wave, so the three never move together.
                    let wave = reduceMotion ? [0.55, 1.0, 0.7][i] : 0.5 + 0.5 * sin(t * (5.2 + Double(i) * 1.3) + Double(i) * 1.9)
                    Capsule().fill(color).frame(width: 8, height: 14 + 26 * wave)
                }
            }
            .frame(width: 44, height: 44)
        }
        .accessibilityHidden(true)
    }
}
