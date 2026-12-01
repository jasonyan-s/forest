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

/// A short line that confirms what just happened, with the tree it happened to and a way to take it back.
struct Toast: Identifiable {
    let id = UUID()
    var text: String
    /// The tree to show beside the line, or nil for none (an island, a chat).
    var health: Health?
    var kind: TreeKind = .oak
    /// Puts things back as they were. With one, the line stays up longer and carries an Undo button.
    var undo: (() -> Void)?
}

/// Shown over the bottom of the screen for a couple of seconds after a save.
/// The little tree lands squashed and springs up, which is the one exaggerated moment in the app.
struct ToastView: View {
    var toast: Toast
    var onUndo: () -> Void = {}
    @State private var landed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 10) {
            if let health = toast.health {
                TreeView(health: health, kind: toast.kind, width: 26)
                    .scaleEffect(x: landed || reduceMotion ? 1 : 1.35, y: landed || reduceMotion ? 1 : 0.55, anchor: .bottom)
                    .animation(.spring(response: 0.42, dampingFraction: 0.45).delay(0.18), value: landed)
            }
            Text(toast.text).font(TextStyle.callout.font.weight(.medium)).foregroundStyle(Theme.paper).lineLimit(1)
            if toast.undo != nil {
                Button(action: onUndo) {
                    Text("Undo").font(TextStyle.callout.font.weight(.semibold)).foregroundStyle(Theme.pineTint)
                        .padding(.leading, 8).frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
            }
        }
        .padding(.leading, toast.health == nil ? 18 : 12).padding(.trailing, 16).frame(minHeight: 46)
        .background(Theme.ink, in: Capsule())
        .lift(.floating)
        .onAppear { landed = true }
        .accessibilityElement(children: .contain)
    }
}

/// Carries a view from one point to another along an arc, turning as it goes: a leaf on its way to a tree.
/// `progress` runs 0 to 1 and is what gets animated.
struct ArcFlight: ViewModifier, Animatable {
    var progress: CGFloat
    var from: CGPoint
    var to: CGPoint
    /// How far above the higher of the two ends the arc rises.
    var rise: CGFloat = 90

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        let t = progress, u = 1 - progress
        let top = CGPoint(x: (from.x + to.x) / 2, y: min(from.y, to.y) - rise)
        let x = u * u * from.x + 2 * u * t * top.x + t * t * to.x
        let y = u * u * from.y + 2 * u * t * top.y + t * t * to.y
        content
            .rotationEffect(.degrees(Double(u) * -200))
            .scaleEffect(0.7 + 0.5 * t)
            .position(x: x, y: y)
    }
}

extension String {
    /// What someone meant to type: no spaces at the ends, and single spaces between words.
    var tidied: String { split(whereSeparator: \.isWhitespace).joined(separator: " ") }
}

// MARK: What shows behind the pages

/// Paints the window, and each view controller above this view (the navigation stack among them), one colour.
/// When an island opens or closes, the page underneath shrinks a little and whatever is behind it shows
/// round its edges. Left alone that is the system's white, which reads as a white border round a green map.
struct Backdrop: UIViewRepresentable {
    var color: Color

    func makeUIView(context: Context) -> UIView { Probe(color: UIColor(color)) }
    func updateUIView(_ view: UIView, context: Context) {}

    private final class Probe: UIView {
        private let color: UIColor

        init(color: UIColor) {
            self.color = color
            super.init(frame: .zero)
            isUserInteractionEnabled = false
            isHidden = true
        }

        required init?(coder: NSCoder) { fatalError("not used") }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard let window else { return }
            window.backgroundColor = color
            var next: UIResponder? = self
            while let responder = next {
                if let controller = responder as? UIViewController { controller.view.backgroundColor = color }
                next = responder.next
            }
        }
    }
}


// MARK: Swipe back

/// The pages draw their own back button and hide the system's navigation bar, which also switches off the
/// swipe from the left edge. This switches it back on for every pushed page.
extension UINavigationController: @retroactive UIGestureRecognizerDelegate {
    override open func viewDidLoad() {
        super.viewDidLoad()
        interactivePopGestureRecognizer?.delegate = self
    }

    public func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        viewControllers.count > 1
    }
}
