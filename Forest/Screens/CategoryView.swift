import SwiftUI

// 09 · Leaves by category: one kind of leaf across every tree, newest first.
// Reached from a leaf's sheet ("See all Travel leaves") and from search on the Forest tab.

struct CategoryView: View {
    @Environment(ForestStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var category: LeafCategory

    init(category: LeafCategory) { _category = State(initialValue: category) }

    var body: some View {
        let found = store.leaves(in: category)
        let people = Set(found.map(\.person.id)).count
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    CircleIconButton(systemName: "chevron.left", label: "Back") { dismiss() }
                    VStack(alignment: .leading, spacing: 0) {
                        Text("\(category.title) leaves").style(.title)
                        Text("\(found.count) from \(people) \(people == 1 ? "person" : "people")").style(.subhead, Theme.secondary)
                    }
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
                    NavigationLink(value: Route.person(item.person.id)) {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 10) {
                                TreeView(health: store.health(of: item.person), width: 28)
                                VStack(alignment: .leading, spacing: 0) {
                                    Text(item.person.name).style(.headline)
                                    if let island = store.island(item.person.islandID) {
                                        Text(island.name).style(.footnote, Theme.secondary)
                                    }
                                }
                                Spacer()
                                Text(item.leaf.date.monthDay).style(.footnote, Theme.secondary)
                            }
                            Text("“\(item.leaf.text)”").style(.body).multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14).card()
                    }
                    .buttonStyle(.plain)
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
        .shadow(color: .black.opacity(0.06), radius: 6, y: 2)
    }
}
