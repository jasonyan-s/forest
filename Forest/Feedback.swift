import SwiftUI
import UIKit

/// Touch feedback for the moments that deserve it: a tick, a pick, a save, a delete.
/// Does nothing in the simulator and on devices without a Taptic Engine.
enum Haptic {
    /// A light knock: zooming, starting or stopping a recording.
    static func tap() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    /// Something switched: a to-do ticked, a person picked.
    static func pick() { UISelectionFeedbackGenerator().selectionChanged() }
    /// Something was saved: a debrief, a new tree.
    static func done() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    /// Something was removed.
    static func warn() { UINotificationFeedbackGenerator().notificationOccurred(.warning) }
}

/// A short line that confirms what just happened, with the tree it happened to.
struct Toast: Identifiable, Equatable {
    let id = UUID()
    var text: String
    var health: Health
}

/// Shown over the bottom of the screen for a couple of seconds after a save.
/// The little tree lands squashed and springs up, which is the one exaggerated moment in the app.
struct ToastView: View {
    var toast: Toast
    @State private var landed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 10) {
            TreeView(health: toast.health, width: 26)
                .scaleEffect(x: landed || reduceMotion ? 1 : 1.35, y: landed || reduceMotion ? 1 : 0.55, anchor: .bottom)
                .animation(.spring(response: 0.42, dampingFraction: 0.45).delay(0.18), value: landed)
            Text(toast.text).font(TextStyle.callout.font.weight(.medium)).foregroundStyle(Theme.paper).lineLimit(1)
        }
        .padding(.leading, 12).padding(.trailing, 16).frame(minHeight: 46)
        .background(Theme.ink, in: Capsule())
        .lift(.floating)
        .onAppear { landed = true }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(toast.text)
    }
}

extension String {
    /// What someone meant to type: no spaces at the ends, and single spaces between words.
    var tidied: String { split(whereSeparator: \.isWhitespace).joined(separator: " ") }
}
