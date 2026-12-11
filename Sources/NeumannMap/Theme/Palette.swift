import SwiftUI
import NeumannCore

/// App-wide colours: a blue / teal palette echoing the blue theme of the posted floor plans.
enum Palette {
    /// Primary accent (deep teal-blue).
    static let accent = Color(red: 0.05, green: 0.47, blue: 0.70)
    /// Secondary accent (teal) used in gradients.
    static let accentSecondary = Color(red: 0.07, green: 0.66, blue: 0.68)
    /// Pulsing outline around the selected room – warm so it stands out on the blue map.
    static let highlight = Color(red: 1.0, green: 0.40, blue: 0.22)

    static var accentGradient: LinearGradient {
        LinearGradient(colors: [accent, accentSecondary], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    // MARK: Map surfaces

    static func mapBackgroundTop(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.03, green: 0.08, blue: 0.13) : Color(red: 0.90, green: 0.95, blue: 0.98)
    }

    static func mapBackgroundBottom(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.05, green: 0.13, blue: 0.20) : Color(red: 0.82, green: 0.90, blue: 0.96)
    }

    static func gridDot(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.06) : Color(red: 0.10, green: 0.35, blue: 0.55).opacity(0.10)
    }

    /// Corridor / building footprint fill.
    static func corridor(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.11, green: 0.17, blue: 0.24) : Color(red: 0.985, green: 0.99, blue: 1.0)
    }

    static func corridorStroke(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.10) : Color(red: 0.10, green: 0.35, blue: 0.55).opacity(0.18)
    }

    static func roomStroke(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.black.opacity(0.35) : Color(red: 0.05, green: 0.20, blue: 0.35).opacity(0.22)
    }
}

/// An RGB triple that can produce a light-mode and a dimmed dark-mode colour.
struct RGB {
    let r: Double
    let g: Double
    let b: Double

    init(_ r: Double, _ g: Double, _ b: Double) {
        self.r = r / 255
        self.g = g / 255
        self.b = b / 255
    }

    func color(for scheme: ColorScheme) -> Color {
        if scheme == .dark {
            // Slightly darker and a touch less luminous so the map does not glare at night.
            return Color(red: r * 0.78, green: g * 0.80, blue: b * 0.84)
        }
        return Color(red: r, green: g, blue: b)
    }

    /// Perceived brightness (0…1), used to choose black or white label text.
    var luminance: Double { 0.299 * r + 0.587 * g + 0.114 * b }
}

extension RoomKind {
    var rgb: RGB {
        switch self {
        case .classroom: RGB(79, 140, 201)
        case .computerLab: RGB(24, 150, 166)
        case .staff: RGB(126, 166, 186)
        case .office: RGB(150, 182, 200)
        case .support: RGB(172, 156, 214)
        case .health: RGB(226, 110, 116)
        case .wc: RGB(176, 220, 236)
        case .stairs: RGB(244, 178, 72)
        case .courtyard: RGB(104, 178, 100)
        case .gym: RGB(66, 96, 186)
        case .changingRoom: RGB(150, 184, 226)
        case .canteen: RGB(234, 142, 84)
        case .library: RGB(150, 118, 204)
        case .reception: RGB(96, 140, 168)
        case .studio: RGB(198, 100, 164)
        case .storage: RGB(196, 182, 140)
        case .service: RGB(178, 168, 140)
        case .void: RGB(196, 184, 192)
        case .unlabeled: RGB(214, 207, 186)
        }
    }

    /// Fill colour of rooms of this kind on the map.
    func fill(for scheme: ColorScheme) -> Color {
        rgb.color(for: scheme)
    }

    /// Text colour that reads well on `fill(for:)`.
    func labelColor(for scheme: ColorScheme) -> Color {
        if scheme == .dark { return .white }
        return rgb.luminance > 0.66 ? Color(red: 0.05, green: 0.17, blue: 0.28) : .white
    }

    /// Colour for icons and chips in lists (light-mode tone works on both backgrounds).
    var tint: Color { rgb.color(for: .light) }
}
