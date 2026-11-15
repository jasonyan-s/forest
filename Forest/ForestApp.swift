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
        }
    }
}

enum Tab: Hashable { case forest, chats, water, plant, paths }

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
}

struct RootView: View {
    @Environment(ForestStore.self) private var store
    @Environment(AppState.self) private var app

    var body: some View {
        @Bindable var app = app
        Group {
            switch app.tab {
            case .forest: ForestView()
            case .chats: ChatsView()
            case .water: WaterView()
            case .paths: PathsView()
            case .plant: ForestView()
            }
        }
        // The bar floats over the screens; each screen reserves room for it with tabBarSpace().
        // (A safe-area inset set out here does not reach the views inside a NavigationStack.)
        .overlay(alignment: .bottom) {
            if app.barHiders == 0 { TabBar() }
        }
        .ignoresSafeArea(.keyboard)
        .fullScreenCover(item: $app.debrief) { DebriefView(target: $0) }
        .fullScreenCover(isPresented: $app.planting) { PlantView() }
    }
}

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
        HStack(alignment: .bottom, spacing: 0) {
            item(.forest, "Forest", "icon-forest")
            item(.chats, "Chats", nil, system: "bubble.left")
            water
            item(.plant, "Plant", "icon-sprout")
            item(.paths, "Paths", "icon-paths")
        }
        .padding(.top, 8)
        .padding(.horizontal, 8)
        .animation(.snappy(duration: 0.2), value: app.tab)
        .background {
            Rectangle().fill(Theme.surface).shadow(color: .black.opacity(0.06), radius: 8, y: -2).ignoresSafeArea(edges: .bottom)
        }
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
                        .shadow(color: Theme.water.opacity(0.3), radius: 8, y: 4)
                    Image("icon-watering-can").renderingMode(.template).foregroundStyle(Theme.onAccent)
                }
                .frame(width: 68, height: 44, alignment: .bottom)
                .overlay(alignment: .topTrailing) {
                    if count > 0 {
                        Text("\(count)").font(TextStyle.caption.font.weight(.semibold)).foregroundStyle(Theme.ink)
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
        .accessibilityLabel("Water, \(count) need water")
        .accessibilityAddTraits(active ? .isSelected : [])
    }
}
