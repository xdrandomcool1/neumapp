import SwiftUI
import NeumannCore

/// "Kedvencek" tab: starred rooms, persisted in UserDefaults by `AppModel`.
struct FavoritesScreen: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        NavigationStack {
            List {
                ForEach(model.favoriteRooms) { room in
                    Button {
                        model.show(room)
                    } label: {
                        RoomRow(room: room)
                    }
                }
                .onDelete { offsets in
                    model.removeFavorites(at: offsets)
                }
                .onMove { source, destination in
                    model.moveFavorites(from: source, to: destination)
                }
            }
            .overlay {
                if model.favoriteRooms.isEmpty {
                    ContentUnavailableView {
                        Label("Még nincs kedvenced", systemImage: "star")
                    } description: {
                        Text("Egy helyiség adatlapján a csillagra koppintva veheted fel ide a gyakran keresett termeket.")
                    } actions: {
                        Button("Keresés megnyitása") {
                            model.selectedTab = .search
                        }
                        .secondaryActionStyle()
                    }
                }
            }
            .navigationTitle("Kedvencek")
            .toolbar {
                if !model.favoriteRooms.isEmpty {
                    EditButton()
                }
            }
        }
    }
}
