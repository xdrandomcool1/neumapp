import SwiftUI
import NeumannCore

/// Tab bar + the room detail sheet (attached here so it can appear over any tab).
struct RootView: View {
    @Environment(AppModel.self) private var model
    @State private var detent: PresentationDetent = .medium

    var body: some View {
        @Bindable var model = model

        tabs
            .sheet(item: $model.detailRoom) { room in
                RoomDetailView(room: room)
                    .environment(model)
                    .presentationDetents([.medium, .large], selection: $detent)
                    .presentationDragIndicator(.visible)
                    // Keep the map usable (pan/zoom) while the sheet is at medium height.
                    .presentationBackgroundInteraction(.enabled(upThrough: .medium))
                    .onAppear { detent = .medium }
            }
            .sensoryFeedback(.impact(weight: .medium), trigger: model.detailRoom?.id) { _, newValue in
                newValue != nil
            }
    }

    @ViewBuilder
    private var tabs: some View {
        @Bindable var model = model

        if #available(iOS 18.0, *) {
            // Tab API: on iOS 26 the `.search` role gives the separate Liquid Glass search button.
            TabView(selection: $model.selectedTab) {
                Tab("Térkép", systemImage: "map.fill", value: AppTab.map) {
                    MapScreen()
                }
                Tab("Kedvencek", systemImage: "star.fill", value: AppTab.favorites) {
                    FavoritesScreen()
                }
                Tab("Info", systemImage: "info.circle.fill", value: AppTab.info) {
                    InfoScreen()
                }
                Tab("Keresés", systemImage: "magnifyingglass", value: AppTab.search, role: .search) {
                    SearchScreen()
                }
            }
        } else {
            // iOS 17 fallback with the classic tabItem API.
            TabView(selection: $model.selectedTab) {
                MapScreen()
                    .tabItem { Label("Térkép", systemImage: "map.fill") }
                    .tag(AppTab.map)
                SearchScreen()
                    .tabItem { Label("Keresés", systemImage: "magnifyingglass") }
                    .tag(AppTab.search)
                FavoritesScreen()
                    .tabItem { Label("Kedvencek", systemImage: "star.fill") }
                    .tag(AppTab.favorites)
                InfoScreen()
                    .tabItem { Label("Info", systemImage: "info.circle.fill") }
                    .tag(AppTab.info)
            }
        }
    }
}
