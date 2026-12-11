import SwiftUI
import NeumannCore

/// Rounded-square tile in the room's map colour with the room type's symbol, so lists and
/// the detail sheet use the same colours as the map.
struct RoomKindIcon: View {
    let kind: RoomKind
    var size: CGFloat = 36

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
            .fill(kind.category.fill)
            .overlay {
                RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
                    .strokeBorder(kind.category.ink.opacity(0.12), lineWidth: 0.5)
            }
            .frame(width: size, height: size)
            .overlay {
                Image(systemName: kind.symbolName)
                    .font(.system(size: size * 0.44, weight: .medium))
                    .foregroundStyle(kind.category.ink)
            }
            .accessibilityHidden(true)
    }
}

/// Lift-button style floor key: "F", "1", "2". The app's recurring floor marker.
struct FloorKey: View {
    let floor: Floor
    var size: CGFloat = 20

    var body: some View {
        Text(floor.badge)
            .font(.system(size: size * 0.55, weight: .semibold))
            .monospacedDigit()
            .foregroundStyle(Palette.accent)
            .frame(width: size, height: size)
            .background {
                RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                    .fill(Palette.accent.opacity(0.12))
            }
            .overlay {
                RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                    .strokeBorder(Palette.accent.opacity(0.28), lineWidth: 0.75)
            }
            .accessibilityLabel(floor.name)
    }
}

/// Floor key + floor name, e.g. [1] I. emelet.
struct FloorLabel: View {
    let floor: Floor

    var body: some View {
        HStack(spacing: 8) {
            FloorKey(floor: floor)
            Text(floor.name)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(floor.name)
    }
}

/// List row used in search results, favourites and room lists.
struct RoomRow: View {
    let room: Room
    var showsFloor = true
    var isFavorite = false

    var body: some View {
        HStack(spacing: 12) {
            RoomKindIcon(kind: room.kind)
            VStack(alignment: .leading, spacing: 2) {
                Text(room.title)
                    .font(.body.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                Text(room.kind.displayName)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            if isFavorite {
                Image(systemName: "star.fill")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .accessibilityLabel("Kedvenc")
            }
            if showsFloor {
                FloorKey(floor: room.floor, size: 24)
            }
        }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

/// Tappable capsule used for quick filters (neutral; the icon carries the room colour).
struct FilterChip: View {
    let title: String
    let kind: RoomKind
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: kind.symbolName)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(kind.category.ink)
                    .frame(width: 24, height: 24)
                    .background(Circle().fill(kind.category.fill))
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
            }
            .padding(.leading, 4)
            .padding(.trailing, 12)
            .frame(height: 36)
            .background {
                Capsule().fill(Color(uiColor: .secondarySystemGroupedBackground))
            }
            .overlay {
                Capsule().strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5)
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
