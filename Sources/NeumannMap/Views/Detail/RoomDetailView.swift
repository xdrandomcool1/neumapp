import SwiftUI
import NeumannCore

/// Detail sheet for a room (presented with `.medium` / `.large` detents).
struct RoomDetailView: View {
    let room: Room
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    private var isFavorite: Bool { model.isFavorite(room) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    header
                    showOnMapButton
                    descriptionCard
                    nearbySection
                }
                .padding(.horizontal, 20)
                .padding(.top, 4)
                .padding(.bottom, 24)
            }
            .navigationTitle(room.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                            model.toggleFavorite(room)
                        }
                    } label: {
                        Label(isFavorite ? "Eltávolítás a kedvencek közül" : "Hozzáadás a kedvencekhez",
                              systemImage: isFavorite ? "star.fill" : "star")
                            .labelStyle(.iconOnly)
                            .foregroundStyle(isFavorite ? Color.yellow : Palette.accent)
                            .symbolEffect(.bounce, value: isFavorite)
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    ShareLink(item: room.shareText) {
                        Label("Megosztás", systemImage: "square.and.arrow.up")
                            .labelStyle(.iconOnly)
                    }
                    Button {
                        dismiss()
                    } label: {
                        Label("Bezárás", systemImage: "xmark")
                            .labelStyle(.iconOnly)
                    }
                }
            }
        }
        .sensoryFeedback(.success, trigger: isFavorite) { _, newValue in newValue }
    }

    // MARK: - Sections

    private var header: some View {
        HStack(alignment: .center, spacing: 16) {
            RoomKindIcon(kind: room.kind, size: 64)
            VStack(alignment: .leading, spacing: 6) {
                if let number = room.number {
                    Text(number)
                        .font(.system(.largeTitle, design: .rounded).weight(.bold))
                        .foregroundStyle(room.kind.tint)
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                }
                Text(room.displayName)
                    .font(room.number == nil ? .title2.weight(.bold) : .title3.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 6) {
                    FloorBadge(floor: room.floor)
                    Text(room.kind.displayName)
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .foregroundStyle(room.kind.tint)
                        .background {
                            Capsule().fill(room.kind.tint.opacity(0.14))
                        }
                }
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    private var showOnMapButton: some View {
        Button {
            model.showOnMap(room)
        } label: {
            Label("Megmutatom a térképen", systemImage: "map.fill")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
        }
        .prominentActionStyle()
        .controlSize(.large)
        .tint(Palette.accent)
    }

    private var descriptionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(room.summary)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)

            if let note = room.note {
                Label {
                    Text(note).font(.subheadline)
                } icon: {
                    Image(systemName: "info.circle.fill").foregroundStyle(Palette.accent)
                }
            }

            if room.isLabelUncertain {
                Label {
                    Text("A felirat a fotón nehezen olvasható volt, ezért ez a név vagy szám becslés.")
                        .font(.subheadline)
                } icon: {
                    Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
        }
    }

    @ViewBuilder
    private var nearbySection: some View {
        let nearestWC = room.kind == .wc ? nil : SchoolCatalog.nearest(.wc, to: room)
        let nearestStairs = room.kind == .stairs ? nil : SchoolCatalog.nearest(.stairs, to: room)
        let neighbours = SchoolCatalog.neighbours(of: room, limit: 4)

        if nearestWC != nil || nearestStairs != nil || !neighbours.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("A közelben")
                    .font(.headline)

                VStack(spacing: 0) {
                    if let nearestWC {
                        nearbyRow(nearestWC, caption: "Legközelebbi mosdó")
                    }
                    if let nearestStairs {
                        nearbyRow(nearestStairs, caption: "Legközelebbi lépcső")
                    }
                    ForEach(neighbours) { neighbour in
                        nearbyRow(neighbour, caption: "Szomszédos")
                    }
                }
                .background {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Color(uiColor: .secondarySystemGroupedBackground))
                }
            }
        }
    }

    private func nearbyRow(_ other: Room, caption: String) -> some View {
        Button {
            model.show(other)
        } label: {
            HStack(spacing: 12) {
                RoomKindIcon(kind: other.kind, size: 30)
                VStack(alignment: .leading, spacing: 1) {
                    Text(other.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(caption)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
