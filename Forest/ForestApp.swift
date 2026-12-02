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
                // Light mode is set for the whole app in Info.plist (UIUserInterfaceStyle), not with preferredColorScheme here.
                // That modifier lets go for a moment each time a sheet closes, and on a phone in dark mode the whole app
                // flashed dark and back.
                // Text grows with the phone's text size up to the largest standard size. Beyond that (the accessibility
                // sizes) labels overlap on the map and names shrink to a letter, so the app holds at this size instead.
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
    }
}

enum Tab: Hashable { case forest, chats, water }

/// Pushes inside any tab.
enum Route: Hashable {
    case island(UUID)
    case person(UUID)
    case planAhead(UUID)
    case category(LeafCategory)
}

/// Who a new chat is being booked with.
struct BookTarget: Identifiable {
    let id: UUID
}

struct DebriefTarget: Identifiable {
    let id = UUID()
    var personID: UUID
    var chatID: UUID?
}

@Observable
final class AppState {
    var tab: Tab = .forest { didSet { visited.insert(tab) } }
    /// The tabs opened so far. A tab is built the first time you go to it and then kept, so coming back finds it
    /// as you left it: the same scroll position, the same page pushed, the same zoom on the map.
    var visited: Set<Tab> = [.forest]
    /// The pages pushed in each tab. Held here so each tab keeps its own history, a second tap on a tab can
    /// go back to its first page, and the tab bar can tell what is on top.
    var forestPath: [Route] = []
    var chatsPath: [Route] = []
    var waterPath: [Route] = []

    /// A person's page and Plan ahead have their own buttons along the bottom, so the tab bar steps aside for them.
    var barHidden: Bool {
        let top: Route? = switch tab {
        case .forest: forestPath.last
        case .chats: chatsPath.last
        case .water: waterPath.last
        }
        switch top {
        case .person, .planAhead: return true
        default: return false
        }
    }

    /// The pages pushed in the tab you are on.
    var currentPath: [Route] {
        get {
            switch tab {
            case .forest: forestPath
            case .chats: chatsPath
            case .water: waterPath
            }
        }
        set {
            switch tab {
            case .forest: forestPath = newValue
            case .chats: chatsPath = newValue
            case .water: waterPath = newValue
            }
        }
    }

    /// Pushes a page in the tab you are on.
    func push(_ route: Route) { currentPath.append(route) }

    /// Tapping the tab you are already on goes back to its first page, as the system's tab bar does.
    func select(_ next: Tab) {
        if next == tab {
            switch next {
            case .forest: forestPath = []
            case .chats: chatsPath = []
            case .water: waterPath = []
            }
        } else {
            tab = next
        }
    }
    var debrief: DebriefTarget?
    var planting = false
    /// The person a time is being picked for, when nothing is booked with them yet.
    var booking: BookTarget?
    /// The booked chat being moved to another time, if any. Set from anywhere a booked chat shows.
    var rescheduling: Chat?

    /// Opens the reschedule sheet from a press-and-hold menu. The menu needs a moment to close first:
    /// a sheet that starts while the menu is still on screen fights with it.
    func reschedule(afterMenu chat: Chat) {
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(380))
            rescheduling = chat
        }
    }
    /// The sheet that names a new island. Opened from the + on the Forest page.
    var namingIsland = false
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
        // Pages left open in the other tabs are closed, so nothing is waiting there when you go back.
        chatsPath = []; waterPath = []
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
        // Every tab you have opened stays alive under the one you are on, so switching is instant (no fade,
        // no rebuilding) and each tab is exactly as you left it.
        return ZStack {
            ForestView().tabLayer(shown: app.tab == .forest)
            if app.visited.contains(.chats) { ChatsView().tabLayer(shown: app.tab == .chats) }
            if app.visited.contains(.water) { WaterView().tabLayer(shown: app.tab == .water) }
        }
        // The bar floats over the screens; each screen reserves room for it with tabBarSpace().
        // (A safe-area inset set out here does not reach the views inside a NavigationStack.)
        .overlay(alignment: .bottom) {
            ZStack {
                // Three labels share the width of the phone, so the bar stops growing a little earlier than the rest.
                if !app.barHidden {
                    TabBar().dynamicTypeSize(...DynamicTypeSize.xLarge)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            // It slides away as a page with its own bottom buttons is pushed, and back as that page is left.
            .animation(.snappy(duration: 0.3), value: app.barHidden)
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
                .padding(.bottom, app.barHidden ? 88 : TabBar.reserved + 6)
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
        .sheet(isPresented: $app.namingIsland) { NewIslandSheet() }
        .sheet(item: $app.rescheduling) { RescheduleSheet(chat: $0) }
        .sheet(item: $app.booking) { BookSheet(personID: $0.id) }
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
    /// `-fakeRecording` shows the recording screen without a microphone. The simulator cannot recognise speech, so this is the only way to see that screen there.
    static var fakesRecording: Bool { ProcessInfo.processInfo.arguments.contains("-fakeRecording") }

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

    /// One tab's screen in the stack of tabs: seen, touched and read out only while it is the tab you are on.
    func tabLayer(shown: Bool) -> some View {
        opacity(shown ? 1 : 0).allowsHitTesting(shown).accessibilityHidden(!shown)
    }

    /// Keeps a screen's content, and anything pinned to its bottom, clear of the floating tab bar.
    func tabBarSpace() -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) { Color.clear.frame(height: TabBar.reserved) }
    }
}

// MARK: Tab bar

struct TabBar: View {
    /// Height the bar takes above the home indicator, with the gap over it.
    static let reserved: CGFloat = 78

    @Environment(ForestStore.self) private var store
    @Environment(AppState.self) private var app
    @Namespace private var highlight

    var body: some View {
        // One capsule of the system's Liquid Glass with three equal tabs, Water in the middle, the way the system's own
        // tab bar is built. No tab is bigger or a different colour: the one you are on is marked by a tint that slides to it.
        // Adding a tree or an island is not a place to go, so it is not in this row: it is the + on the Forest page.
        HStack(spacing: 0) {
            item(.forest, "Forest", asset: "icon-forest")
            item(.water, "Water", asset: "icon-watering-can", badge: store.needWater.count)
            item(.chats, "Chats", system: "bubble.left")
        }
        .padding(5)
        // Only the highlight slides between tabs. The screens themselves change at once.
        .animation(.snappy(duration: 0.25), value: app.tab)
        .glassEffect(.regular, in: Capsule())
        .padding(.horizontal, 24)
        .frame(height: TabBar.reserved, alignment: .bottom)
    }

    private func item(_ tab: Tab, _ title: String, asset: String? = nil, system: String? = nil, badge: Int = 0) -> some View {
        let active = app.tab == tab
        return Button {
            Haptic.pick()
            app.select(tab)
        } label: {
            VStack(spacing: 2) {
                Group {
                    if let asset { Image(asset).renderingMode(.template) } else if let system { Image(systemName: system).font(.system(size: 19, weight: .medium)) }
                }
                .frame(width: 32, height: 26)
                // How many trees are waiting, on the Water tab only.
                .overlay(alignment: .topTrailing) {
                    if badge > 0 {
                        Text("\(badge)").font(.system(size: 11, weight: .semibold)).foregroundStyle(Theme.onThirsty)
                            .padding(.horizontal, 4).frame(minWidth: 17, minHeight: 17).background(Theme.thirsty, in: Capsule())
                            .offset(x: 9, y: -5)
                    }
                }
                Text(title).font(TextStyle.caption.font.weight(active ? .semibold : .medium))
            }
            .foregroundStyle(active ? Theme.pine : Theme.ink)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background {
                if active { Capsule().fill(Theme.pine.opacity(0.14)).matchedGeometryEffect(id: "tab", in: highlight) }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(badge > 0 ? "\(title), \(badge) \(badge == 1 ? "needs" : "need") water" : title)
        .accessibilityAddTraits(active ? .isSelected : [])
    }
}
