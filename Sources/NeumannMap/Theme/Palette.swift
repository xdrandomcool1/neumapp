import SwiftUI
import UIKit
import NeumannCore

// Colour system.
//
// The look is taken from the floor plans posted in the school corridor: pale tiles on paper,
// lettered in dark blue ink. The chrome (bars, lists, buttons) stays neutral and uses one
// accent, the "plan blue". All the colour lives on the map itself, and even there it is
// reduced to a few groups that mean something (teaching rooms, labs, offices, sport, food,
// courtyards, facilities), instead of one hue per room type.

enum Palette {
    /// The one accent: the dark blue ink of the posted plans (lighter in dark mode).
    static let accent = Color(light: 0x1C5DA3, dark: 0x7AAFEA)
    /// Text / icons placed on an `accent` fill.
    static let onAccent = Color(light: 0xFFFFFF, dark: 0x0B1B2D)
    /// Outline of the selected room: warm so it stands out on the cool map.
    static let highlight = Color(light: 0xD9482B, dark: 0xFF7D57)

    // MARK: Map surfaces

    /// Page behind the building.
    static func mapBackground(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0x0E1115) : Color(hex: 0xECEFF3)
    }

    /// Corridors / building footprint.
    static func footprint(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0x1A1F26) : Color(hex: 0xFFFFFF)
    }

    static func footprintStroke(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.09) : Color(hex: 0x14202E).opacity(0.16)
    }

    /// Hairline between neighbouring rooms.
    static func roomStroke(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.black.opacity(0.45) : Color(hex: 0x14202E).opacity(0.12)
    }
}

// MARK: - Map categories

/// The colour groups of the map legend. Several room kinds share one group so the map
/// stays readable without studying the legend.
enum MapCategory: String, CaseIterable, Identifiable {
    case classroom
    case computerLab
    case office
    case sport
    case food
    case courtyard
    case facilities
    case other

    var id: String { rawValue }

    init(_ kind: RoomKind) {
        switch kind {
        case .classroom: self = .classroom
        case .computerLab: self = .computerLab
        case .staff, .office, .support, .health, .reception, .studio, .library: self = .office
        case .gym, .changingRoom: self = .sport
        case .canteen: self = .food
        case .courtyard: self = .courtyard
        case .wc, .stairs: self = .facilities
        case .storage, .service, .void, .unlabeled: self = .other
        }
    }

    /// Hungarian legend text.
    var displayName: String {
        switch self {
        case .classroom: "Tanterem"
        case .computerLab: "Gépterem"
        case .office: "Iroda, tanári, könyvtár"
        case .sport: "Sport, öltöző"
        case .food: "Étkezés"
        case .courtyard: "Udvar"
        case .facilities: "Mosdó, lépcső"
        case .other: "Szertár, egyéb"
        }
    }

    /// (light fill, light ink, dark fill, dark ink)
    private var hexes: (UInt32, UInt32, UInt32, UInt32) {
        switch self {
        case .classroom: (0xD3E3F4, 0x153A63, 0x213D5E, 0xD8E8FA)
        case .computerLab: (0xCAE6E2, 0x0E4A45, 0x1B4541, 0xCFEEEA)
        case .office: (0xEEE4D2, 0x4F3B1C, 0x3E3527, 0xF1E5D0)
        case .sport: (0xE1DBF2, 0x3A2C66, 0x312B4C, 0xE3DDF8)
        case .food: (0xF6DCC3, 0x6A3410, 0x4B301F, 0xF8DEC7)
        case .courtyard: (0xD6E9C9, 0x2E5120, 0x26391F, 0xD8ECCA)
        case .facilities: (0xE3E8EE, 0x34404E, 0x2A3039, 0xD6DDE6)
        case .other: (0xE8E5DE, 0x5A544A, 0x272A2E, 0xBEB9B0)
        }
    }

    /// Room fill on the map (explicit scheme, used by the Canvas renderer).
    func fill(for scheme: ColorScheme) -> Color {
        Color(hex: scheme == .dark ? hexes.2 : hexes.0)
    }

    /// Label colour on `fill(for:)`.
    func ink(for scheme: ColorScheme) -> Color {
        Color(hex: scheme == .dark ? hexes.3 : hexes.1)
    }

    /// Adaptive versions for ordinary SwiftUI views.
    var fill: Color { Color(light: hexes.0, dark: hexes.2) }
    var ink: Color { Color(light: hexes.1, dark: hexes.3) }

    /// Categories that occur on a floor, in legend order.
    static func present(on floor: Floor) -> [MapCategory] {
        let present = Set(SchoolCatalog.plan(for: floor).rooms
            .filter { $0.kind != .void }
            .map { MapCategory($0.kind) })
        return allCases.filter { present.contains($0) }
    }
}

extension RoomKind {
    var category: MapCategory { MapCategory(self) }
}

// MARK: - Colour helpers

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }

    /// Colour that follows the light / dark appearance.
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1
            )
        })
    }
}
