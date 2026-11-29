import SwiftUI
import QuartzCore

// Two screens that exist to show technical requirements working, reached from Hello world:
//   · the withering formula, with a slider that moves the date so you can watch trees go thirsty and wither
//   · 150 trees on the Forest map with a frame-rate meter, for pinch, zoom and pan at 60 fps or better

// MARK: Frame rate

/// Counts the frames the screen actually shows. A display link fires once per frame on the main thread;
/// when drawing or layout takes too long a frame is skipped, the gap between two firings grows,
/// and the rate here drops.
@Observable
final class FrameMeter: NSObject {
    /// Frames per second over the last half second.
    private(set) var now = 0
    /// The slowest half second since the last reset.
    private(set) var lowest = 0
    /// The longest wait between two frames since the last reset, in milliseconds.
    private(set) var longestFrame = 0.0

    @ObservationIgnored private var link: CADisplayLink?
    @ObservationIgnored private var last: CFTimeInterval = 0
    @ObservationIgnored private var windowStart: CFTimeInterval = 0
    @ObservationIgnored private var frames = 0
    @ObservationIgnored private var worst = 0.0
    /// Half seconds to skip before recording a low, so opening the screen does not count against it.
    @ObservationIgnored private var settling = 4

    func start() {
        guard link == nil else { return }
        let link = CADisplayLink(target: self, selector: #selector(tick))
        // .common keeps it firing while a finger is down.
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    func stop() { link?.invalidate(); link = nil; last = 0 }

    func reset() { lowest = 0; longestFrame = 0; worst = 0; settling = 1 }

    @objc private func tick(_ link: CADisplayLink) {
        let t = link.timestamp
        defer { last = t }
        guard last > 0 else { windowStart = t; frames = 0; return }
        frames += 1
        if settling == 0 { worst = max(worst, (t - last) * 1000) }
        let elapsed = t - windowStart
        guard elapsed >= 0.5 else { return }
        let rate = Int((Double(frames) / elapsed).rounded())
        now = rate
        if settling > 0 {
            settling -= 1
        } else {
            lowest = lowest == 0 ? rate : min(lowest, rate)
            longestFrame = worst
        }
        windowStart = t; frames = 0
    }
}

/// The Forest map with 150 trees on it and a frame-rate meter underneath.
struct StressTestView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var trees = 150
    @State private var store = StressTestView.forest(trees: 150)
    @State private var meter = FrameMeter()
    @State private var scale: CGFloat = 1
    @State private var offset: CGSize = .zero
    @Namespace private var zoomSpace

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    CircleIconButton(systemName: "xmark", label: "Close") { dismiss() }
                    Text("Trees").style(.title)
                    // The sample forest's size, three times that, and the stress case.
                    Picker("Trees", selection: $trees) {
                        ForEach([18, 60, 150], id: \.self) { Text("\($0)").tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .frame(maxWidth: 150)
                    Spacer(minLength: 0)
                    ZoomControl(canZoomOut: scale > 1.01, canZoomIn: scale < ForestMap.maxScale - 0.01,
                                zoomOut: { withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) { scale = scale > 1.7 ? 1.6 : 1 } },
                                zoomIn: { withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) { scale = scale < 1.5 ? 1.6 : ForestMap.maxScale } })
                }
                .padding(.horizontal, Theme.gutter).padding(.vertical, 8)
                .background(Theme.mapGround)
                .zIndex(1)

                ForestMap(zoomSpace: zoomSpace, scale: $scale, offset: $offset)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) { readout }
            .background(Theme.mapGround)
            .toolbar(.hidden, for: .navigationBar)
            .forestRoutes(zoom: zoomSpace)
        }
        // Everything inside, including an island you open, reads the test forest instead of the real one.
        .environment(store)
        .onAppear { meter.start() }
        .onDisappear { meter.stop() }
        .onChange(of: trees) { _, count in
            scale = 1; offset = .zero
            store = StressTestView.forest(trees: count)
            meter.reset()
        }
    }

    private var readout: some View {
        HStack(spacing: 0) {
            figure("\(meter.now)", "fps now")
            figure(meter.lowest == 0 ? "–" : "\(meter.lowest)", "lowest")
            figure(meter.lowest == 0 ? "–" : "\(Int(meter.longestFrame.rounded())) ms", "longest frame")
            figure("\(screenRate) Hz", "screen")
            Button("Reset") { meter.reset() }
                .font(TextStyle.callout.font.weight(.semibold)).foregroundStyle(Theme.pine)
                .frame(minWidth: 60, minHeight: 44)
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .card(radius: 16)
        .padding(.horizontal, Theme.gutter).padding(.bottom, 8)
        .accessibilityElement(children: .combine)
    }

    /// How fast this phone's screen can refresh, the ceiling for the numbers beside it.
    private var screenRate: Int {
        UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.screen.maximumFramesPerSecond }.first ?? 60
    }

    private func figure(_ value: String, _ label: String) -> some View {
        VStack(spacing: 0) {
            Text(value).font(TextStyle.headline.font).foregroundStyle(Theme.ink).monospacedDigit()
            Text(label).style(.caption, Theme.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    /// A made-up forest: six islands sharing the trees, in every state of health. Never saved.
    static func forest(trees: Int) -> ForestStore {
        let kinds: [IslandKind] = [.work, .school, .friends]
        let islands = (0..<6).map { Island(name: "Island \($0 + 1)", kind: kinds[$0 % 3]) }
        var people: [Person] = [], chats: [Chat] = []
        for i in 0..<trees {
            let person = Person(name: "Tree \(i + 1)", role: "", islandID: islands[i % islands.count].id,
                                closeness: Closeness.allCases[i % Closeness.allCases.count], cadenceDays: [14, 28, 90][i % 3])
            people.append(person)
            // One in nine has never been spoken to; the rest went quiet anywhere from today to twelve weeks ago.
            if i % 9 != 8 {
                chats.append(Chat(personID: person.id, date: Date().addingTimeInterval(-Double((i * 37) % 84) * 86_400), kind: "Chat", debriefed: true))
            }
        }
        return ForestStore(islands: islands, people: people, chats: chats)
    }
}

// MARK: Withering

/// The withering formula written out, a slider that moves the date, and every tree's numbers.
struct WitheringTestView: View {
    @Environment(ForestStore.self) private var store

    var body: some View {
        let shift = Binding(get: { Double(store.dayShift) }, set: { store.dayShift = Int($0) })
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 8) {
                    SectionTitle("Formula")
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Healthy while days since the last chat ≤ frequency").style(.callout)
                        Text("Thirsty until frequency × (1 + closeness × kind)").style(.callout)
                        Text("Withering after that").style(.callout)
                    }
                    Text("Closeness  " + Closeness.allCases.map { "\($0.title) \(number($0.patience))" }.joined(separator: ", ")).style(.footnote, Theme.secondary)
                    Text("Kind  " + IslandKind.allCases.map { "\($0.title) \(number($0.patience))" }.joined(separator: ", ")).style(.footnote, Theme.secondary)
                }

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        SectionTitle("Date")
                        Text(store.dayShift == 0 ? "Today" : "Today + \(store.dayShift) days").style(.callout, Theme.secondary).fixedSize().monospacedDigit()
                    }
                    Slider(value: shift, in: 0...120, step: 1).tint(Theme.pine)
                        .accessibilityLabel("Days ahead of today")
                }

                VStack(alignment: .leading, spacing: 10) {
                    SectionTitle("Every tree")
                    ForEach(store.islands) { island in
                        ForEach(store.people(on: island)) { person in row(person, on: island) }
                    }
                }
            }
            .padding(Theme.gutter)
        }
        .background(Theme.paper)
        .navigationTitle("Withering formula")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ person: Person, on island: Island) -> some View {
        let w = store.withering(for: person)
        let health = store.health(of: person)
        return HStack(spacing: 12) {
            TreeView(health: health, kind: person.treeKind, width: 36)
            VStack(alignment: .leading, spacing: 1) {
                Text(person.name).style(.callout)
                Text("\(person.closeness.title) on a \(island.kind.title.lowercased()) island, every \(w.frequencyDays) days").style(.footnote, Theme.secondary)
                Text("Thirsty after day \(Int(w.thirstyAfter)) and withering after day \(Int(w.witheringAfter.rounded()))").style(.footnote, Theme.secondary)
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 1) {
                Text(store.daysQuiet(person).map { "day \(Int($0))" } ?? "no chat").style(.callout).monospacedDigit()
                Text(health.title).style(.footnote, Theme.secondary)
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .card(radius: 14)
        .accessibilityElement(children: .combine)
    }

    private func number(_ value: Double) -> String { String(format: "%.1f", value) }
}
