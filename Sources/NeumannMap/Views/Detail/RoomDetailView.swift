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
                    actionButtons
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
                            .foregroundStyle(isFavorite ? Color.yellow : Color.primary)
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
            RoomKindIcon(kind: room.kind, size: 60)
            VStack(alignment: .leading, spacing: 4) {
                if let number = room.number {
                    Text(number)
                        .font(.largeTitle.weight(.semibold))
                        .monospacedDigit()
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                }
                Text(room.displayName)
                    .font(room.number == nil ? .title2.weight(.semibold) : .headline)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    FloorLabel(floor: room.floor)
                    Text("·")
                    Text(room.kind.displayName)
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.top, 2)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    private var actionButtons: some View {
        VStack(spacing: 10) {
            Button {
                model.navigate(to: room)
            } label: {
                actionLabel("Útvonal ide", "arrow.triangle.turn.up.right.diamond.fill")
            }
            .prominentActionStyle()

            HStack(spacing: 10) {
                Button {
                    model.setMyLocation(.room(room.id))
                } label: {
                    actionLabel("Itt vagyok", "location.fill")
                }
                .secondaryActionStyle()

                Button {
                    model.showOnMap(room)
                } label: {
                    actionLabel("Térképen", "map")
                }
                .secondaryActionStyle()
            }
        }
        .controlSize(.large)
        .tint(Palette.accent)
    }

    private func actionLabel(_ title: String, _ systemImage: String) -> some View {
        Label(title, systemImage: systemImage)
            .font(.body.weight(.semibold))
            .lineLimit(1)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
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
                    Image(systemName: "info.circle").foregroundStyle(.secondary)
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
            RoundedRectangle(cornerRadius: 16, style: .continuous)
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

                let rows: [(Room, String)] = [nearestWC.map { ($0, "Legközelebbi mosdó") },
                                              nearestStairs.map { ($0, "Legközelebbi lépcső") }].compactMap { $0 }
                    + neighbours.map { ($0, "Szomszédos") }
                VStack(spacing: 0) {
                    ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                        if index > 0 {
                            Divider().padding(.leading, 54)
                        }
                        nearbyRow(row.0, caption: row.1)
                    }
                }
                .background {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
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
                    .frame(width: 30)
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
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
