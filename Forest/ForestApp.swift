import SwiftUI
import Observation

@main
struct ForestApp: App {
    @State private var store = ForestStore()
    @State private var app = AppState()

    init() { Fonts.register() }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .environment(app)
                .tint(Theme.pine)
                // Dark values exist for every token, but the dark screens are not designed yet.
                .preferredColorScheme(.light)
                // Text grows with the phone's text size up to the largest standard size. Beyond that (the accessibility
                // sizes) labels overlap on the map and names shrink to a letter, so the app holds at this size instead.
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
    }
}

enum Tab: Hashable { case forest, chats, water, plant }

/// Pushes inside any tab.
enum Route: Hashable {
    case island(UUID)
    case person(UUID)
    case planAhead(UUID)
    case category(LeafCategory)
}

struct DebriefTarget: Identifiable {
    let id = UUID()
    var personID: UUID
    var chatID: UUID?
}

@Observable
final class AppState {
    var tab: Tab = .forest
    /// Screens with their own bottom bar raise this while they are showing.
    var barHiders = 0
    var debrief: DebriefTarget?
    var planting = false
    /// Set before `planting` to start the form on a given island.
    var plantOn: UUID?
    /// Set before `planting` to start the form with a name already in it (a search that found no one).
    var plantName: String?
    /// The confirmation showing at the bottom of the screen, if any.
    var toast: Toast?
    /// Whose page is on screen right now, if anyone's.
    var viewingPerson: UUID?
    /// Set to send the app to someone's page: the Forest tab picks it up and opens it.
    var showPerson: UUID?

    /// Lands on a person's page, wherever you are. Used after planting a tree or finishing a debrief somewhere else.
    func open(person id: UUID) {
        guard viewingPerson != id else { return }
        showPerson = id
        tab = .forest
    }

    /// Says what just happened: a line of text, the tree if there is one, and Undo if it can be taken back.
    /// A save also gives a tap you can feel; a delete has already given its own.
    func confirm(_ text: String, health: Health? = nil, kind: TreeKind = .oak, feel: Bool = true, undo: (() -> Void)? = nil) {
        if feel { Haptic.done() }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { toast = Toast(text: text, health: health, kind: kind, undo: undo) }
    }
}

struct RootView: View {
    @Environment(ForestStore.self) private var store
    @Environment(AppState.self) private var app

    var body: some View {
        #if DEBUG
        // `-show person:Arjun` and friends open one screen directly, for screenshots without tapping.
        if let route = DebugLaunch.route(in: store) {
            NavigationStack(path: .constant([route])) { Theme.paper.ignoresSafeArea().forestRoutes() }
        } else {
            tabs.onAppear { if let tab = DebugLaunch.tab { app.tab = tab } }
        }
        #else
        tabs
        #endif
    }

    private var tabs: some View {
        @Bindable var app = app
        return Group {
            switch app.tab {
            case .forest: ForestView()
            case .chats: ChatsView()
            case .water: WaterView()
            case .plant: ForestView()
            }
        }
        // The bar floats over the screens; each screen reserves room for it with tabBarSpace().
        // (A safe-area inset set out here does not reach the views inside a NavigationStack.)
        .overlay(alignment: .bottom) {
            // Five labels share the width of the phone, so the bar stops growing a little earlier than the rest.
            if app.barHiders == 0 { TabBar().dynamicTypeSize(...DynamicTypeSize.xLarge) }
        }
        // A save says so: a line at the bottom for a couple of seconds, clear of the tab bar and of a page's own buttons.
        .overlay(alignment: .bottom) {
            if let toast = app.toast {
                ToastView(toast: toast) {
                    toast.undo?()
                    Haptic.pick()
                    withAnimation(.easeIn(duration: 0.2)) { app.toast = nil }
                }
                .id(toast.id)
                // Above the tab bar and its raised Water button; on a page with its own bottom buttons, just above those.
                .padding(.bottom, app.barHiders == 0 ? TabBar.reserved + 6 : 88)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .allowsHitTesting(toast.undo != nil)
            }
        }
        .task(id: app.toast?.id) {
            guard let toast = app.toast else { return }
            // Five seconds when there is something to undo, under three when it only confirms.
            var stay = toast.undo == nil ? 2800 : 5000
            #if DEBUG
            if DebugLaunch.holdsToasts { stay = 60_000 }   // `-holdToasts`, for testing Undo by hand or by script
            #endif
            try? await Task.sleep(for: .milliseconds(stay))
            guard !Task.isCancelled else { return }
            withAnimation(.easeIn(duration: 0.25)) { app.toast = nil }
        }
        .ignoresSafeArea(.keyboard)
        .fullScreenCover(item: $app.debrief) { DebriefView(target: $0) }
        .fullScreenCover(isPresented: $app.planting) { PlantView() }
    }
}

#if DEBUG
/// Launch options for looking at a screen without tapping to it, for example
/// `xcrun simctl launch booted com.jasonyan.forest -startTab water` or `-show island:Clubs`.
/// Debug builds only.
enum DebugLaunch {
    private static func value(_ flag: String) -> String? {
        let args = ProcessInfo.processInfo.arguments
        guard let at = args.firstIndex(of: flag), at + 1 < args.count else { return nil }
        return args[at + 1]
    }

    /// `-holdToasts` keeps a confirmation up for a minute instead of a few seconds.
    static var holdsToasts: Bool { ProcessInfo.processInfo.arguments.contains("-holdToasts") }

    static var tab: Tab? {
        switch value("-startTab") {
        case "chats": .chats
        case "water": .water
        default: nil
        }
    }

    /// `island:<name>`, `person:<start of name>`, `plan:<start of name>` or `category:<title>`.
    static func route(in store: ForestStore) -> Route? {
        guard let parts = value("-show")?.split(separator: ":", maxSplits: 1).map(String.init), parts.count == 2 else { return nil }
        switch parts[0] {
        case "island": return store.islands.first { $0.name == parts[1] }.map { .island($0.id) }
        case "person": return store.people.first { $0.name.hasPrefix(parts[1]) }.map { .person($0.id) }
        case "plan": return store.people.first { $0.name.hasPrefix(parts[1]) }.map { .planAhead($0.id) }
        case "category": return LeafCategory.allCases.first { $0.title == parts[1] }.map { .category($0) }
        default: return nil
        }
    }
}
#endif

extension View {
    /// Destinations shared by every tab's navigation stack.
    /// Pass a namespace to make an island open by zooming out of its tile, and close by zooming back in.
    func forestRoutes(zoom: Namespace.ID? = nil) -> some View {
        navigationDestination(for: Route.self) { route in
            switch route {
            case .island(let id):
                if let zoom {
                    IslandView(islandID: id).navigationTransition(.zoom(sourceID: id, in: zoom))
                } else {
                    IslandView(islandID: id)
                }
            case .person(let id): PersonView(personID: id)
            case .planAhead(let id): PlanAheadView(personID: id)
            case .category(let kind): CategoryView(category: kind)
            }
        }
    }

    func hidesTabBar() -> some View { modifier(HidesTabBar()) }

    /// Keeps a screen's content, and anything pinned to its bottom, clear of the floating tab bar.
    func tabBarSpace() -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) { Color.clear.frame(height: TabBar.reserved) }
    }
}

private struct HidesTabBar: ViewModifier {
    @Environment(AppState.self) private var app
    func body(content: Content) -> some View {
        content.onAppear { app.barHiders += 1 }.onDisappear { app.barHiders = max(0, app.barHiders - 1) }
    }
}

// MARK: Tab bar

struct TabBar: View {
    /// Height the bar takes above the home indicator, including the clear strip for the raised Water button.
    static let reserved: CGFloat = 100

    @Environment(ForestStore.self) private var store
    @Environment(AppState.self) private var app

    var body: some View {
        // Water stays in the exact middle: two tabs share the space to its left, one has the space to its right.
        HStack(alignment: .bottom, spacing: 0) {
            HStack(alignment: .bottom, spacing: 0) {
                item(.forest, "Forest", "icon-forest")
                item(.chats, "Chats", nil, system: "bubble.left")
            }
            .frame(maxWidth: .infinity)
            water.frame(width: 96)
            item(.plant, "Plant", "icon-sprout")
        }
        .padding(.top, 8).padding(.bottom, 8)
        .padding(.horizontal, 10)
        .animation(.snappy(duration: 0.2), value: app.tab)
        // The bar floats: a capsule of the system's Liquid Glass, inset from the screen's edges, with the page showing through.
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 32, style: .continuous))
        .padding(.horizontal, 16)
        .frame(height: TabBar.reserved, alignment: .bottom)
    }

    private func item(_ tab: Tab, _ title: String, _ asset: String?, system: String? = nil) -> some View {
        let active = app.tab == tab
        return Button {
            if tab == .plant { app.planting = true } else { app.tab = tab }
        } label: {
            VStack(spacing: 4) {
                Group {
                    if let asset { Image(asset).renderingMode(.template) } else if let system { Image(systemName: system).font(.system(size: 19, weight: .medium)) }
                }
                .foregroundStyle(active ? Theme.pine : Theme.ink)
                .frame(width: 56, height: 30)
                .background(active ? Theme.pineTint : .clear, in: Capsule())
                Text(title).font(TextStyle.caption.font.weight(active ? .semibold : .medium))
                    .foregroundStyle(active ? Theme.pine : Theme.secondary)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(active ? .isSelected : [])
    }

    private var water: some View {
        let active = app.tab == .water
        let count = store.needWater.count
        return Button { app.tab = .water } label: {
            VStack(spacing: 4) {
                ZStack {
                    if active { Circle().fill(Theme.waterTint).frame(width: 68, height: 68) }
                    Circle().fill(Theme.water).frame(width: 56, height: 56)
                        .lift(.floating)
                    Image("icon-watering-can").renderingMode(.template).foregroundStyle(Theme.onAccent)
                }
                .frame(width: 68, height: 44, alignment: .bottom)
                .overlay(alignment: .topTrailing) {
                    if count > 0 {
                        Text("\(count)").font(TextStyle.caption.font.weight(.semibold)).foregroundStyle(Theme.onThirsty)
                            .frame(minWidth: 20, minHeight: 20).background(Theme.thirsty, in: Circle())
                            .offset(x: -2, y: -22)
                    }
                }
                Text("Water").font(TextStyle.caption.font.weight(active ? .semibold : .medium))
                    .foregroundStyle(active ? Theme.water : Theme.secondary)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Water, \(count) \(count == 1 ? "needs" : "need") water")
        .accessibilityAddTraits(active ? .isSelected : [])
    }
}
