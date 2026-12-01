import SwiftUI
import UIKit
import CoreText

// Design tokens, copied from the "Forest tokens" and "Forest scale" variable collections
// in the hi-fi Figma file. Never inline a hex value in a view: add it here first.

enum Theme {
    // MARK: Colour (light | dark, as in Figma)
    // Neutrals carry a little of the pine hue (150°) instead of being cream or plain grey.
    static let paper        = Color(light: 0xF2F6F4, dark: 0x121915)
    static let surface      = Color(light: 0xFFFFFF, dark: 0x1B2420)
    static let sunken       = Color(light: 0xE6ECE9, dark: 0x222D27)
    static let ink          = Color(light: 0x1E2B24, dark: 0xE9EEEB)
    static let secondary    = Color(light: 0x55625A, dark: 0xA7B2AA)
    /// Text on a pine or water fill: white with a little of the fill's colour in it, not pure white.
    static let onAccent     = Color(light: 0xF2FAF5, dark: 0x0E1712)
    /// Text on the amber "needs water" badge: a dark amber, not the green-black ink.
    static let onThirsty    = Color(light: 0x3B2A08, dark: 0x2A1E05)
    static let hairline     = Color(light: 0xD5DDD9, dark: 0x2E3933)

    static let pine         = Color(light: 0x2C5A43, dark: 0x8DC4A1)
    static let pineTint     = Color(light: 0xDFEBE5, dark: 0x1F3329)
    static let water        = Color(light: 0x2B6A99, dark: 0x86B8E0)
    static let waterTint    = Color(light: 0xDDE9F3, dark: 0x1C2D3B)
    static let record       = Color(light: 0xC7402D, dark: 0xE2604B)
    /// The same red, for the two places that say something needs doing: "N need water", and a needed field's star.
    static let alert        = record

    static let mapGround   = Color(light: 0xD4E6D0, dark: 0x18241B)   // soft green on the leaf hue (110°); was a light blue "water" in Figma
    static let mapShade    = Color(light: 0xBDD4B8, dark: 0x121C15)
    // An island is a slab of earth with grass on top: light grass, a darker fringe where it hangs over the edge, soil below.
    static let meadow       = Color(light: 0xBFDD96, dark: 0x3F5A2E)
    static let meadowEdge   = Color(light: 0x93C06C, dark: 0x304823)
    static let soil         = Color(light: 0xB08A62, dark: 0x5A4632)
    static let soilShade    = Color(light: 0x93704E, dark: 0x473726)
    static let shore        = Color(light: 0xD9CBA6, dark: 0x3A3826)

    static let healthy      = Color(light: 0x4E8A4A, dark: 0x6FB06A)
    static let healthyLight = Color(light: 0x78AE6A, dark: 0x8FCB86)
    static let thirsty      = Color(light: 0xD69B36, dark: 0xE3B25C)
    static let withering    = Color(light: 0x8F5E43, dark: 0xB9876A)
    static let trunk        = Color(light: 0x6B4E3A, dark: 0x9A7A62)

    // MARK: Scale
    static let gutter: CGFloat = 28   // the space between the screen's edge and its content, on every screen
    enum Space { static let s4: CGFloat = 4, s8: CGFloat = 8, s12: CGFloat = 12, s16: CGFloat = 16, s20: CGFloat = 20, s24: CGFloat = 24, s32: CGFloat = 32 }
    enum Radius { static let r8: CGFloat = 8, r12: CGFloat = 12, r16: CGFloat = 16, r24: CGFloat = 24 }
}

// MARK: Type

/// The eleven text styles from the Figma file, one step smaller than the Figma sizes (Jason's call
/// after seeing them on a phone). Headline styles are Fraunces, everything else is Instrument Sans; both
/// are bundled in Fonts/ and fall back to the system serif and sans if a file goes missing.
enum TextStyle: CaseIterable {
    case largeTitle, title, name, number, quote
    case headline, body, callout, subhead, footnote, caption

    var label: String {
        switch self {
        case .largeTitle: "Display / Large title"
        case .title: "Display / Title"
        case .name: "Display / Name"
        case .number: "Display / Number"
        case .quote: "UI / Quote"
        case .headline: "UI / Headline"
        case .body: "UI / Body"
        case .callout: "UI / Callout"
        case .subhead: "UI / Subhead"
        case .footnote: "UI / Footnote"
        case .caption: "UI / Caption"
        }
    }

    var size: CGFloat {
        switch self {
        case .largeTitle: 30
        case .title: 22
        case .name: 18
        case .number: 24     // the one figure a screen leads with; bigger than the text around it, smaller than the page title (30)
        case .quote: 15
        case .headline: 16
        case .body: 15
        case .callout: 14
        case .subhead: 13
        case .footnote: 12
        case .caption: 11
        }
    }

    private var isHeadline: Bool {
        switch self {
        case .largeTitle, .title, .name, .number: true
        default: false
        }
    }

    private var weight: Font.Weight {
        switch self {
        case .largeTitle, .title, .name, .number, .headline: .semibold
        // Running text stays regular. A view that needs emphasis asks for a weight itself.
        case .quote, .body, .callout, .subhead, .footnote, .caption: .regular
        }
    }

    private var relativeTo: Font.TextStyle {
        switch self {
        case .largeTitle: .largeTitle
        case .title: .title2
        case .name: .title3
        case .number: .title
        case .quote, .headline: .headline
        case .body: .body
        case .callout: .callout
        case .subhead: .subheadline
        case .footnote: .footnote
        case .caption: .caption2
        }
    }

    /// PostScript names to try, in order. Both families ship as variable fonts; the second
    /// Instrument Sans names are the ones CoreText gives instances that have no name of their own.
    private var fontNames: [String] {
        switch self {
        case .largeTitle, .title, .name: ["Fraunces-SemiBold"]
        // The big number is in the UI face: Fraunces draws some figures (the 4 especially) as old-style ones that read oddly on their own.
        case .number, .headline: ["InstrumentSans-SemiBold", "InstrumentSans-Regular_SemiBold"]
        // What someone said is body text in the UI face: upright, regular, no italic serif.
        case .quote, .body, .callout, .subhead, .footnote, .caption: ["InstrumentSans-Regular"]
        }
    }

    var font: Font {
        let base: Font
        if let name = fontNames.first(where: { UIFont(name: $0, size: size) != nil }) {
            base = .custom(name, size: size, relativeTo: relativeTo)
        } else {
            base = .system(size: size, weight: weight, design: isHeadline ? .serif : .default)
        }
        // Headlines set tight, so a title that wraps reads as one thing.
        return isHeadline ? base.leading(.tight) : base
    }

    var usesBundledFont: Bool { fontNames.contains { UIFont(name: $0, size: size) != nil } }
}

extension View {
    func style(_ style: TextStyle, _ color: Color = Theme.ink) -> some View {
        font(style.font).foregroundStyle(color)
    }

    /// A text box: the light surface colour with the faintest shadow, so it reads as somewhere to type
    /// without being a dark slab on the page.
    func fieldFill(radius: CGFloat = 12) -> some View {
        background(Theme.surface, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .lift(.field)
    }

    /// A card: surface fill and a soft shadow. No borders anywhere in this app.
    func card(radius: CGFloat = 20, fill: Color = Theme.surface) -> some View {
        background(fill, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .lift(.card)
    }

    /// Shadows come in two layers, the way a real one does: a tight dark one where the thing touches the
    /// page and a wide faint one around it. Both are tinted with the ink colour, not pure black.
    func lift(_ height: Lift) -> some View {
        shadow(color: Theme.ink.opacity(height.contact), radius: height.contactRadius, y: height.contactRadius)
            .shadow(color: Theme.ink.opacity(height.ambient), radius: height.ambientRadius, y: height.ambientRadius / 2)
    }
}

/// How far something sits above the page.
enum Lift {
    case field, pill, card, floating

    var contact: Double { self == .field ? 0.04 : 0.06 }
    var contactRadius: CGFloat { self == .floating ? 1.5 : 1 }
    var ambient: Double {
        switch self {
        case .field: 0.03
        case .pill: 0.06
        case .card: 0.06
        case .floating: 0.1
        }
    }
    var ambientRadius: CGFloat {
        switch self {
        case .field: 5
        case .pill: 8
        case .card: 14
        case .floating: 16
        }
    }
}

enum Fonts {
    /// Registers every bundled .ttf, so there is no font list to keep in Info.plist.
    static func register() {
        for url in Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: nil) ?? [] {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }

    init(light: UInt32, dark: UInt32) {
        self.init(UIColor { $0.userInterfaceStyle == .dark ? UIColor(Color(hex: dark)) : UIColor(Color(hex: light)) })
    }
}
