import SwiftUI

// Technical requirements 1 and 2: "Hello world" and "Hello styles", plus the two tests in
// TechTests.swift (the withering formula and the 150-tree frame rate).
// Reached from the JY button on the Forest tab.

struct HelloView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var stressing = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Spacer()
                TreeView(health: .healthy, width: 96)
                Text("Hello world").style(.largeTitle)
                Spacer()
                NavigationLink { HelloStylesView() } label: {
                    Text("Hello styles").font(TextStyle.headline.font).foregroundStyle(Theme.onAccent)
                        .frame(maxWidth: .infinity, minHeight: 46)
                        .background(Theme.pine, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .padding(.horizontal, Theme.gutter)
                HStack(spacing: 10) {
                    NavigationLink { WitheringTestView() } label: { testLabel("Withering formula") }
                    Button { stressing = true } label: { testLabel("150 trees, frame rate") }
                }
                .padding(.horizontal, Theme.gutter).padding(.bottom, 12)
            }
            .frame(maxWidth: .infinity)
            .background(Theme.paper)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
            .fullScreenCover(isPresented: $stressing) { StressTestView() }
        }
    }
}

private func testLabel(_ title: String) -> some View {
    Text(title).font(TextStyle.callout.font.weight(.semibold)).foregroundStyle(Theme.pine)
        .frame(maxWidth: .infinity, minHeight: 44)
        .background(Theme.pineTint, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
}

/// One of everything in the style guide: every colour, text style, icon, tree and leaf.
struct HelloStylesView: View {
    private let colors: [(String, Color)] = [
        ("bg/paper", Theme.paper), ("bg/surface", Theme.surface), ("bg/sunken", Theme.sunken),
        ("text/ink", Theme.ink), ("text/secondary", Theme.secondary), ("text/on-accent", Theme.onAccent), ("line/hairline", Theme.hairline),
        ("accent/pine", Theme.pine), ("accent/pine-tint", Theme.pineTint), ("accent/water", Theme.water),
        ("accent/water-tint", Theme.waterTint), ("accent/record", Theme.record),
        ("map/ground", Theme.mapGround), ("map/shade", Theme.mapShade), ("map/meadow", Theme.meadow), ("map/shore", Theme.shore),
        ("health/healthy", Theme.healthy), ("health/healthy-light", Theme.healthyLight), ("health/thirsty", Theme.thirsty),
        ("health/withering", Theme.withering), ("health/trunk", Theme.trunk),
    ]
    private let customIcons = ["icon-forest", "icon-watering-can", "icon-sprout", "icon-paths"]
    private let symbols = ["magnifyingglass", "chevron.left", "chevron.right", "chevron.down", "xmark", "plus", "checkmark", "mic",
                           "calendar", "bubble.left", "checklist", "leaf", "circle", "checkmark.circle.fill", "arrow.right"]
    private let grid = [GridItem(.adaptive(minimum: 96), spacing: 10)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                SectionTitle("Colour")
                LazyVGrid(columns: grid, alignment: .leading, spacing: 10) {
                    ForEach(colors, id: \.0) { name, color in
                        VStack(alignment: .leading, spacing: 4) {
                            RoundedRectangle(cornerRadius: 12, style: .continuous).fill(color).frame(height: 48)
                                .shadow(color: Theme.ink.opacity(0.08), radius: 3, y: 1)
                            Text(name).style(.caption, Theme.secondary)
                        }
                    }
                }

                SectionTitle("Type")
                ForEach(TextStyle.allCases, id: \.self) { style in
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Water this week").style(style)
                        HStack(spacing: 8) {
                            Text(style.label).style(.caption, Theme.secondary)
                            Spacer()
                            Text("\(Int(style.size)) pt\(style.usesBundledFont ? "" : " (system font)")").style(.caption, Theme.secondary)
                        }
                    }
                }

                SectionTitle("Icons")
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 44), spacing: 10)], alignment: .leading, spacing: 10) {
                    ForEach(customIcons, id: \.self) { Image($0).renderingMode(.template).foregroundStyle(Theme.ink).frame(width: 44, height: 44) }
                    ForEach(symbols, id: \.self) { Image(systemName: $0).font(.system(size: 19, weight: .medium)).foregroundStyle(Theme.ink).frame(width: 44, height: 44) }
                }

                SectionTitle("Trees")
                HStack(alignment: .bottom, spacing: 18) {
                    ForEach(Health.allCases, id: \.self) { health in
                        VStack(spacing: 4) {
                            TreeView(health: health, width: 56)
                            Text(health.title).style(.caption, Theme.secondary)
                        }
                    }
                }
                IslandTile(trees: [Health.healthy, .thirsty, .healthy, .withering, .sapling, .healthy].enumerated().map { (UUID(), $1, "", TreeKind.allCases[$0 % TreeKind.allCases.count], []) }, width: 220)

                SectionTitle("Leaves")
                LazyVGrid(columns: grid, alignment: .leading, spacing: 12) {
                    ForEach(LeafCategory.allCases) { category in
                        HStack(spacing: 6) {
                            LeafIcon(category: category, size: 28)
                            Text(category.title).style(.footnote)
                        }
                    }
                }

                SectionTitle("AI")
                Text(ForestAI.onDeviceAvailable ? "Apple Intelligence is available on this device" : "Apple Intelligence is not available here, using rules")
                    .style(.subhead, Theme.secondary)
                Text("Last answer from: \(ForestAI.lastSource)").style(.subhead, Theme.secondary)
            }
            .padding(Theme.gutter)
        }
        .background(Theme.paper)
        .navigationTitle("Hello styles")
        .navigationBarTitleDisplayMode(.inline)
    }
}
