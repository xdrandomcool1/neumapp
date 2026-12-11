import SwiftUI
import NeumannCore

/// Rounded-square icon in the room type's colour with its SF Symbol.
struct RoomKindIcon: View {
    let kind: RoomKind
    var size: CGFloat = 36

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
            .fill(kind.tint.gradient)
            .frame(width: size, height: size)
            .overlay {
                Image(systemName: kind.symbolName)
                    .font(.system(size: size * 0.46, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .accessibilityHidden(true)
    }
}

/// Small capsule with the floor name, e.g. "I. emelet".
struct FloorBadge: View {
    let floor: Floor

    var body: some View {
        Text(floor.name)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .foregroundStyle(Palette.accent)
            .background {
                Capsule().fill(Palette.accent.opacity(0.13))
            }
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
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            if isFavorite {
                Image(systemName: "star.fill")
                    .font(.footnote)
                    .foregroundStyle(.yellow)
                    .accessibilityLabel("Kedvenc")
            }
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var subtitle: String {
        showsFloor ? "\(room.floor.name) · \(room.kind.displayName)" : room.kind.displayName
    }
}

/// Tappable capsule used for quick filters.
struct FilterChip: View {
    let title: String
    let systemImage: String
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .foregroundStyle(tint)
                .background {
                    Capsule().fill(tint.opacity(0.14))
                }
                .overlay {
                    Capsule().strokeBorder(tint.opacity(0.25), lineWidth: 0.5)
                }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
