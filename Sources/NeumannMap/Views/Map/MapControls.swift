import SwiftUI
import NeumannCore

/// Floor switcher at the bottom of the map, within thumb reach: the three floors side by
/// side, ground floor first, the current one filled with the accent.
struct FloorSwitcher: View {
    @Binding var selection: Floor
    @Namespace private var namespace

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Floor.allCases) { floor in
                let isSelected = floor == selection
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.9)) {
                        selection = floor
                    }
                } label: {
                    Text(floor.name)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .foregroundStyle(isSelected ? Palette.onAccent : Color.primary)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .padding(.horizontal, 4)
                        .background {
                            if isSelected {
                                Capsule()
                                    .fill(Palette.accent)
                                    .matchedGeometryEffect(id: "selectedFloor", in: namespace)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(floor.name)
                .accessibilityAddTraits(isSelected ? [.isSelected, .isButton] : .isButton)
            }
        }
        .padding(4)
        .glassSurface(in: Capsule(), interactive: true)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Emelet")
    }
}

/// Floor name and room count in the top left corner of the map.
struct FloorTitle: View {
    let floor: Floor

    var body: some View {
        HStack(spacing: 8) {
            FloorKey(floor: floor, size: 28)
            VStack(alignment: .leading, spacing: 0) {
                Text(floor.name)
                    .font(.subheadline.weight(.semibold))
                    .contentTransition(.opacity)
                Text("\(SchoolCatalog.roomCount(on: floor)) helyiség")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .contentTransition(.numericText())
            }
        }
        .padding(.leading, 8)
        .padding(.trailing, 16)
        .frame(height: 48)
        .glassSurface(in: Capsule())
        .accessibilityElement(children: .combine)
    }
}

/// Zoom out / zoom in / whole plan, side by side in one glass capsule.
struct MapZoomControls: View {
    let canReset: Bool
    let zoomIn: () -> Void
    let zoomOut: () -> Void
    let reset: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            controlButton("minus", label: "Kicsinyítés", action: zoomOut)
            separator
            controlButton("plus", label: "Nagyítás", action: zoomIn)
            separator
            controlButton("arrow.down.right.and.arrow.up.left", label: "Teljes alaprajz", action: reset)
                .disabled(!canReset)
        }
        .padding(.horizontal, 4)
        .frame(height: 48)
        .glassSurface(in: Capsule())
    }

    private var separator: some View {
        Rectangle()
            .fill(Color.primary.opacity(0.1))
            .frame(width: 0.5, height: 20)
    }

    private func controlButton(_ systemImage: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 16, weight: .medium))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(Color.primary)
        .accessibilityLabel(label)
    }
}

/// Circular glass button (legend toggle).
struct RoundGlassButton: View {
    let systemImage: String
    let label: String
    var isActive = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .medium))
                .contentTransition(.symbolEffect(.replace))
                .foregroundStyle(isActive ? Palette.accent : Color.primary)
                .frame(width: 52, height: 52)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .glassSurface(in: Circle(), interactive: true)
        .accessibilityLabel(label)
    }
}

/// Colour legend for the groups present on the current floor.
struct LegendCard: View {
    let floor: Floor

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Jelmagyarázat")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 8) {
                ForEach(MapCategory.present(on: floor)) { category in
                    LegendRow(category: category)
                }
            }
        }
        .padding(16)
        .frame(width: 232, alignment: .leading)
        .glassSurface(in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// Swatch + name, shared by the map legend and the info screen.
struct LegendRow: View {
    let category: MapCategory

    var body: some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(category.fill)
                .overlay {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .strokeBorder(category.ink.opacity(0.25), lineWidth: 0.5)
                }
                .frame(width: 16, height: 16)
            Text(category.displayName)
                .font(.subheadline)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
    }
}
