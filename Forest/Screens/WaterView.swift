import SwiftUI

// 06 · Water this week: who has gone quiet, with something to open with.

struct WaterView: View {
    @Environment(ForestStore.self) private var store
    @Environment(AppState.self) private var app
    @State private var picked: Set<UUID> = []
    @State private var islandFilter: UUID?
    @State private var justAdded: [Chat] = []

    var body: some View {
        NavigationStack {
            Group {
                if !justAdded.isEmpty { onCalendar } else if store.needWater.isEmpty { allWatered } else { list }
            }
            .tabBarSpace()
            .background(Theme.paper)
            .toolbar(.hidden, for: .navigationBar)
            .forestRoutes()
        }
    }

    private func header(_ title: String) -> some View {
        HStack {
            Text(title).style(.largeTitle)
            Spacer()
            Image("icon-watering-can").renderingMode(.template).foregroundStyle(Theme.water)
                .frame(width: 44, height: 44).background(Theme.waterTint, in: Circle())
                .accessibilityHidden(true)
        }
        .padding(.top, 8)
    }

    // MARK: The list

    private var shown: [Person] {
        store.needWater.filter { islandFilter == nil || $0.islandID == islandFilter }
    }

    private var list: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                header("Water this week")
                // The one big number on this screen: how many, then plain words for what.
                // Centred and the same size as the "2 weeks" on a person's page, so the leading figure looks the same everywhere.
                VStack(spacing: 0) {
                    Text("\(store.needWater.count)").style(.number)
                    Text(store.needWater.count == 1 ? "tree needs water" : "trees need water").style(.subhead, Theme.secondary)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .combine)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        Chip(title: "All islands", selected: islandFilter == nil, tint: Theme.water) { islandFilter = nil }
                        ForEach(store.islands.filter { island in store.needWater.contains { $0.islandID == island.id } }) { island in
                            Chip(title: island.name, selected: islandFilter == island.id, tint: Theme.water) { islandFilter = island.id }
                        }
                    }
                }
                if !shown.isEmpty { RowGroup(items: shown) { person in row(person) } }
            }
            .padding(.horizontal, Theme.gutter)
            .padding(.bottom, 24)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !picked.isEmpty {
                BigButton(title: "Add \(picked.count) of \(store.needWater.count) to your calendar", tint: Theme.water) {
                    let order = store.needWater.map(\.id).filter(picked.contains)
                    withAnimation { justAdded = store.schedule(order); picked = [] }
                }
                .padding(.horizontal, Theme.gutter).padding(.vertical, 8)
                .background(Theme.paper)
            }
        }
    }

    private func row(_ person: Person) -> some View {
        let upcoming = store.chatsComingUp.first { $0.personID == person.id }
        let on = picked.contains(person.id)
        // What to open with is the detail. A booked chat shows its day and time where the others show how long it has been.
        let label = PersonRow(person: person, health: store.health(of: person), detail: store.opener(for: person)?.text ?? person.role, detailLines: 2,
                              value: upcoming?.date.shortDay ?? store.quietValue(person), state: upcoming?.date.clock ?? store.health(of: person).title) {
            if upcoming == nil {
                Image(systemName: on ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 26)).foregroundStyle(on ? Theme.water : Theme.secondary)
            } else {
                Image(systemName: "calendar").font(.system(size: 15, weight: .medium)).foregroundStyle(Theme.water)
                    .frame(width: 30, height: 30).background(Theme.waterTint, in: Circle())
            }
        }
        .background(on ? Theme.waterTint : Theme.surface)
        return Group {
            if upcoming != nil {
                // Already booked: nothing to pick, so the row opens the plan for that chat.
                NavigationLink(value: Route.planAhead(person.id)) { label }
            } else {
                Button { Haptic.pick(); if on { picked.remove(person.id) } else { picked.insert(person.id) } } label: { label }
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    // MARK: 06c · On your calendar

    private var onCalendar: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                header("On your calendar")
                RowGroup(items: justAdded) { chat in
                    if let person = store.person(chat.personID) {
                        PersonRow(person: person, health: store.health(of: person), detail: store.opener(for: person)?.text ?? chat.kind, detailLines: 2,
                                  value: chat.date.shortDay, state: chat.date.clock)
                    }
                }
            }
            .padding(.horizontal, Theme.gutter)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            BigButton(title: "Back to this week", tint: Theme.water) { withAnimation { justAdded = [] } }
                .padding(.horizontal, Theme.gutter).padding(.vertical, 8)
        }
    }

    // MARK: 06b · Everyone's watered

    private var allWatered: some View {
        VStack(spacing: 0) {
            header("Water this week").padding(.horizontal, Theme.gutter)
            Spacer()
            VStack(spacing: 10) {
                TreeView(health: .healthy, width: 96)
                Text("Everyone's watered").style(.title)
                Text("Next check \(nextMonday.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()))").style(.subhead, Theme.secondary)
                BigButton(title: "Plant a new tree") { app.planting = true }
                    .padding(.horizontal, 48).padding(.top, 8)
            }
            Spacer()
            Spacer()
        }
    }

    private var nextMonday: Date {
        Calendar.current.nextDate(after: .now, matching: DateComponents(weekday: 2), matchingPolicy: .nextTime) ?? .now
    }
}
