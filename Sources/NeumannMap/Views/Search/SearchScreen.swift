import SwiftUI
import NeumannCore

/// "Keresés" tab: native `.searchable` list with ranked results grouped by floor,
/// quick-filter chips, recent searches and per-floor browsing when the field is empty.
struct SearchScreen: View {
    @Environment(AppModel.self) private var model
    @State private var query = ""

    struct QuickFilter: Identifiable {
        let title: String
        let query: String
        let kind: RoomKind
        var id: String { query }
    }

    struct FloorGroup: Identifiable {
        let floor: Floor
        let results: [RoomSearchResult]
        var id: Floor { floor }
    }

    /// Quick filters shown when the search field is empty.
    private static let quickFilters: [QuickFilter] = [
        QuickFilter(title: "WC", query: "wc", kind: .wc),
        QuickFilter(title: "Gépterem", query: "gépterem", kind: .computerLab),
        QuickFilter(title: "Tanári", query: "tanári", kind: .staff),
        QuickFilter(title: "Büfé", query: "büfé", kind: .canteen),
        QuickFilter(title: "Lépcső", query: "lépcső", kind: .stairs),
        QuickFilter(title: "Tornaterem", query: "tornaterem", kind: .gym),
        QuickFilter(title: "Könyvtár", query: "könyvtár", kind: .library),
        QuickFilter(title: "Orvosi szoba", query: "orvosi", kind: .health),
        QuickFilter(title: "Ebédlő", query: "ebédlő", kind: .canteen),
        QuickFilter(title: "Porta", query: "porta", kind: .reception),
    ]

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var results: [RoomSearchResult] {
        SchoolCatalog.searchEngine.search(trimmedQuery)
    }

    var body: some View {
        NavigationStack {
            Group {
                if trimmedQuery.isEmpty {
                    suggestionsList
                } else {
                    resultsList(results)
                }
            }
            .navigationTitle("Keresés")
            .navigationDestination(for: Floor.self) { floor in
                FloorRoomsList(floor: floor)
            }
            .searchable(text: $query, prompt: Text("Terem, szám vagy típus (pl. 113, wc)"))
            .onSubmit(of: .search) {
                // Return key: jump straight to the best hit.
                if let first = results.first {
                    model.recordSearch(trimmedQuery)
                    model.show(first.room)
                }
            }
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
        }
    }

    // MARK: - Empty field: suggestions

    private var suggestionsList: some View {
        List {
            Section {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Self.quickFilters) { filter in
                            FilterChip(title: filter.title, systemImage: filter.kind.symbolName, tint: filter.kind.tint) {
                                query = filter.query
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 6)
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            } header: {
                Text("Gyors szűrők")
            }

            if !model.recentQueries.isEmpty {
                Section {
                    ForEach(model.recentQueries, id: \.self) { recent in
                        Button {
                            query = recent
                        } label: {
                            Label {
                                Text(recent).foregroundStyle(.primary)
                            } icon: {
                                Image(systemName: "clock.arrow.circlepath").foregroundStyle(.secondary)
                            }
                        }
                    }
                } header: {
                    HStack {
                        Text("Legutóbbi keresések")
                        Spacer()
                        Button("Törlés") {
                            withAnimation { model.clearRecents() }
                        }
                        .font(.footnote)
                        .textCase(nil)
                    }
                }
            }

            Section {
                ForEach(Floor.allCases) { floor in
                    NavigationLink(value: floor) {
                        Label {
                            HStack {
                                Text(floor.name)
                                Spacer()
                                Text("\(SchoolCatalog.roomCount(on: floor)) helyiség")
                                    .foregroundStyle(.secondary)
                            }
                        } icon: {
                            Image(systemName: "square.stack.3d.up.fill")
                                .foregroundStyle(Palette.accent)
                        }
                    }
                }
            } header: {
                Text("Böngészés emeletenként")
            }

            Section {
                tip("number", "Teremszám", "113, 19/b, 3-4, 105a")
                tip("textformat", "Név vagy típus", "büfé, gépterem, tanári, mosdó")
                tip("square.stack.3d.up", "Emelet szerint", "wc 1. emelet, földszint")
            } header: {
                Text("Tippek")
            } footer: {
                Text("A kis- és nagybetű, valamint az ékezetek nem számítanak: „gepterem” ugyanazt találja, mint a „Gépterem”.")
            }
        }
    }

    private func tip(_ systemImage: String, _ title: String, _ example: String) -> some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(example).font(.subheadline).foregroundStyle(.secondary)
            }
        } icon: {
            Image(systemName: systemImage).foregroundStyle(Palette.accent)
        }
    }

    // MARK: - Results

    private func resultsList(_ results: [RoomSearchResult]) -> some View {
        let groups = Self.groupByFloor(results)
        return List {
            ForEach(groups) { group in
                Section {
                    ForEach(group.results) { result in
                        Button {
                            model.recordSearch(trimmedQuery)
                            model.show(result.room)
                        } label: {
                            RoomRow(room: result.room, showsFloor: false, isFavorite: model.isFavorite(result.room))
                        }
                    }
                } header: {
                    Label(group.floor.name, systemImage: "square.stack.3d.up.fill")
                }
            }
        }
        .overlay {
            if results.isEmpty {
                ContentUnavailableView {
                    Label("Nincs találat", systemImage: "magnifyingglass")
                } description: {
                    Text("Nem találtunk helyiséget erre: „\(trimmedQuery)”. Próbáld a terem számát vagy típusát, például „113”, „wc” vagy „gépterem”.")
                } actions: {
                    Button("Keresés törlése") { query = "" }
                        .secondaryActionStyle()
                }
            }
        }
        .animation(.default, value: results.map(\.id))
    }

    /// Groups results by floor; floors are ordered by their best hit, rows keep the ranking.
    static func groupByFloor(_ results: [RoomSearchResult]) -> [FloorGroup] {
        var order: [Floor] = []
        var buckets: [Floor: [RoomSearchResult]] = [:]
        for result in results {
            if buckets[result.room.floor] == nil {
                order.append(result.room.floor)
            }
            buckets[result.room.floor, default: []].append(result)
        }
        return order.map { FloorGroup(floor: $0, results: buckets[$0] ?? []) }
    }
}

/// All rooms of one floor, grouped by type.
struct FloorRoomsList: View {
    let floor: Floor
    @Environment(AppModel.self) private var model

    struct KindGroup: Identifiable {
        let kind: RoomKind
        let rooms: [Room]
        var id: RoomKind { kind }
    }

    private var groups: [KindGroup] {
        let rooms = SchoolCatalog.plan(for: floor).selectableRooms
        return RoomKind.allCases.compactMap { kind -> KindGroup? in
            let matching = rooms.filter { $0.kind == kind }
                .sorted { RoomSearchEngine.naturalOrder($0, $1) }
            return matching.isEmpty ? nil : KindGroup(kind: kind, rooms: matching)
        }
    }

    var body: some View {
        List {
            ForEach(groups) { group in
                Section {
                    ForEach(group.rooms) { room in
                        Button {
                            model.show(room)
                        } label: {
                            RoomRow(room: room, showsFloor: false, isFavorite: model.isFavorite(room))
                        }
                    }
                } header: {
                    Label(group.kind.displayName, systemImage: group.kind.symbolName)
                }
            }
        }
        .navigationTitle(floor.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}
