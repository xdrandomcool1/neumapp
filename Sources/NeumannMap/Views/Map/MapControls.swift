import SwiftUI
import NeumannCore

/// Glass pill to switch floors (Földszint / I. emelet / II. emelet).
struct FloorPicker: View {
    @Binding var selection: Floor
    @Namespace private var namespace

    var body: some View {
        HStack(spacing: 2) {
            ForEach(Floor.allCases) { floor in
                let isSelected = floor == selection
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
                        selection = floor
                    }
                } label: {
                    Text(floor.name)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .foregroundStyle(isSelected ? Color.white : Color.primary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background {
                            if isSelected {
                                Capsule()
                                    .fill(Palette.accentGradient)
                                    .matchedGeometryEffect(id: "selectedFloor", in: namespace)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(4)
        .glassSurface(in: Capsule(), interactive: true)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Emelet választó")
    }
}

/// Zoom in / zoom out / reset, stacked in one glass capsule.
struct MapZoomControls: View {
    let canReset: Bool
    let zoomIn: () -> Void
    let zoomOut: () -> Void
    let reset: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            controlButton("plus", label: "Nagyítás", action: zoomIn)
            Divider().frame(width: 28)
            controlButton("minus", label: "Kicsinyítés", action: zoomOut)
            Divider().frame(width: 28)
            controlButton("arrow.down.right.and.arrow.up.left", label: "Teljes alaprajz", action: reset)
                .disabled(!canReset)
        }
        .padding(.vertical, 4)
        .glassSurface(in: Capsule())
    }

    private func controlButton(_ systemImage: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .semibold))
                .frame(width: 46, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(Palette.accent)
        .accessibilityLabel(label)
    }
}

/// Circular glass button used for the legend / search shortcuts on the map.
struct RoundGlassButton: View {
    let systemImage: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 18, weight: .semibold))
                .contentTransition(.symbolEffect(.replace))
                .foregroundStyle(Palette.accent)
                .frame(width: 50, height: 50)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .glassSurface(in: Circle(), interactive: true)
        .accessibilityLabel(label)
    }
}

/// Colour legend for the room types present on the current floor.
struct LegendCard: View {
    let floor: Floor
    @Environment(\.colorScheme) private var scheme

    private var kinds: [RoomKind] {
        let present = Set(SchoolCatalog.plan(for: floor).selectableRooms.map(\.kind))
        return RoomKind.allCases.filter { present.contains($0) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Jelmagyarázat")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
            LazyVGrid(columns: [GridItem(.flexible(), alignment: .leading), GridItem(.flexible(), alignment: .leading)],
                      alignment: .leading, spacing: 6) {
                ForEach(kinds) { kind in
                    HStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(kind.fill(for: scheme))
                            .frame(width: 14, height: 14)
                        Text(kind.displayName)
                            .font(.caption)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                }
            }
        }
        .padding(14)
        .frame(maxWidth: 280, alignment: .leading)
        .glassSurface(in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
