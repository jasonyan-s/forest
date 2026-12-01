import SwiftUI

// 09 · Leaves by category: one kind of leaf across every tree, newest first.
// Reached from a leaf's sheet ("See all Travel leaves") and from search on the Forest tab.

struct CategoryView: View {
    @Environment(ForestStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(AppState.self) private var app
    @State private var category: LeafCategory

    init(category: LeafCategory) { _category = State(initialValue: category) }

    /// Goes to a person's page. If you came here from that same page, it goes back to it instead of stacking a second copy on top.
    private func open(_ id: UUID) {
        let path = app.currentPath
        if path.count >= 2, path[path.count - 2] == .person(id) { dismiss() } else { app.push(.person(id)) }
    }

    var body: some View {
        let found = store.leaves(in: category)
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    CircleIconButton(systemName: "chevron.left", label: "Back") { dismiss() }
                    Text("\(category.title) leaves").style(.title).lineLimit(1).minimumScaleFactor(0.7)
                    Spacer()
                    LeafIcon(category: category, size: 36)
                }

                // Hop to another kind of leaf without going back.
                ScrollViewReader { chips in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(store.leafCounts, id: \.category) { item in
                            let on = item.category == category
                            Chip(title: "\(item.category.title) \(item.count)", selected: on,
                                 leading: on ? nil : AnyView(LeafIcon(category: item.category, size: 16))) {
                                withAnimation(.snappy) { category = item.category }
                            }
                            .id(item.category)
                        }
                    }
                    .padding(.horizontal, Theme.gutter)
                }
                .padding(.horizontal, -Theme.gutter)
                // The chosen kind is always in view, even when it sits far along the row.
                .onAppear { chips.scrollTo(category, anchor: .center) }
                .onChange(of: category) { _, next in withAnimation(.snappy) { chips.scrollTo(next, anchor: .center) } }
                }

                ForEach(found, id: \.leaf.id) { item in
                    // The card is for reading. Only the arrow at its right goes anywhere: to that person's page.
                    HStack(alignment: .center, spacing: 8) {
                        VStack(alignment: .leading, spacing: 8) {
                            PersonRow(person: item.person, health: store.health(of: item.person),
                                      detail: store.island(item.person.islandID)?.name ?? "", value: item.leaf.date.monthDay, padded: false)
                            Text("“\(item.leaf.text)”").style(.body).multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityElement(children: .combine)
                        let arrow = Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.ink)
                            .frame(width: 32, height: 32).background(Theme.sunken, in: Circle())
                            .tapArea(horizontal: 6, vertical: 6)
                        Group {
                            if store.isScratch {
                                NavigationLink(value: Route.person(item.person.id)) { arrow }
                            } else {
                                Button { open(item.person.id) } label: { arrow }
                            }
                        }
                        .buttonStyle(PressStyle())
                        .accessibilityLabel("Open \(item.person.firstName)’s page")
                    }
                    .padding(14).card()
                }
            }
            .padding(.horizontal, Theme.gutter)
            .padding(.bottom, 24)
        }
        .tabBarSpace()
        .background(Theme.paper)
        .toolbar(.hidden, for: .navigationBar)
    }
}

/// A category as a small white pill: its leaf, its name, how many leaves it has.
struct CategoryPill: View {
    var category: LeafCategory
    var count: Int

    var body: some View {
        HStack(spacing: 6) {
            LeafIcon(category: category, size: 16)
            Text(category.title).style(.callout)
            Text("\(count)").style(.callout, Theme.secondary)
        }
        .padding(.horizontal, 12).frame(minHeight: 36)
        .background(Theme.surface, in: Capsule())
        .lift(.pill)
        .tapArea(vertical: 4)
    }
}
