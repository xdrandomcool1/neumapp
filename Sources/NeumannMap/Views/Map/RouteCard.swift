import SwiftUI
import NeumannCore

/// What the map draws on top of one floor: the route, "you are here" and the destination.
struct RouteOverlay {
    var lines: [[PlanPoint]] = []
    var here: PlanPoint?
    var goal: PlanPoint?
}

extension RouteOverlay {
    @MainActor
    init(model: AppModel) {
        let floor = model.selectedFloor
        if let route = model.route {
            lines = route.legs.filter { $0.floor == floor }.map(\.points)
            if route.destination.floor == floor {
                goal = route.legs.last?.points.last
            }
        }
        // With a route the dot sits where the line begins, so it does not cover the room number.
        if let leg = model.route?.legs.first {
            if leg.floor == floor {
                here = leg.points.first
            }
            return
        }
        guard let location = model.myLocation, location.floor == floor else { return }
        switch location {
        case .entrance:
            here = SchoolCatalog.plan(for: floor).markers.first { $0.kind == .entrance }?.position
        case .room(let id):
            here = SchoolCatalog.room(id: id)?.frame.center
        }
    }
}

/// Start, destination and the current step of a route, below the top bar of the map. Also
/// shown while the user is picking where they are.
struct RouteCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if model.isPickingLocation {
                picking
            } else if let route = model.route {
                summary(route)
                Divider()
                step(route)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassSurface(in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var picking: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Koppints arra a helyiségre, ahol most vagy. A Keresés lapon is kiválaszthatod.")
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Button("A bejáratnál vagyok") { model.setMyLocation(.entrance) }
                Spacer()
                Button("Mégse") { model.isPickingLocation = false }
            }
            .font(.subheadline.weight(.semibold))
            .tint(Palette.accent)
        }
    }

    private func summary(_ route: Route) -> some View {
        HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .leading, spacing: 6) {
                Menu {
                    Button("Bejárat", systemImage: "door.left.hand.open") { model.setMyLocation(.entrance) }
                    Button("Másik helyiség…", systemImage: "hand.tap") { model.isPickingLocation = true }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "location.fill").foregroundStyle(Palette.accent)
                        Text(route.start.title).lineLimit(1)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .tint(Color.primary)
                .accessibilityLabel("Kiindulás: \(route.start.title). Módosítás")

                HStack(spacing: 6) {
                    Image(systemName: "flag.fill").foregroundStyle(Palette.highlight)
                    Text(route.destination.title).lineLimit(1)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Cél: \(route.destination.title)")
            }
            .font(.subheadline.weight(.semibold))

            Spacer(minLength: 0)

            Button {
                model.endRoute()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .semibold))
                    .frame(width: 32, height: 32)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Útvonal bezárása")
        }
    }

    private func step(_ route: Route) -> some View {
        let index = min(model.routeLegIndex, route.legs.count - 1)
        return HStack(spacing: 8) {
            Text(route.legs[index].instruction)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            if route.legs.count > 1 {
                stepButton("chevron.left", label: "Előző lépés", enabled: index > 0) {
                    model.selectLeg(index - 1)
                }
                Text("\(index + 1)/\(route.legs.count)")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                stepButton("chevron.right", label: "Következő lépés", enabled: index + 1 < route.legs.count) {
                    model.selectLeg(index + 1)
                }
            }
        }
    }

    private func stepButton(_ systemImage: String, label: String, enabled: Bool,
                            action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 16, weight: .semibold))
                .frame(width: 36, height: 36)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(enabled ? Palette.accent : Color.secondary)
        .disabled(!enabled)
        .accessibilityLabel(label)
    }
}
