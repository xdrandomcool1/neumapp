import SwiftUI
import Observation
import NeumannCore

enum AppTab: Hashable {
    case map
    case search
    case favorites
    case info
}

/// Ask the map to zoom to a room. A fresh `token` makes repeated requests for the same room work.
struct MapFocusRequest: Equatable {
    let roomID: String
    let floor: Floor
    /// When true the room is placed in the upper part of the screen, because a sheet covers the bottom.
    let leavesRoomForSheet: Bool
    let token = UUID()
}

/// Shared UI state: selected tab/floor, highlighted room, detail sheet, favourites, recents.
@MainActor
@Observable
final class AppModel {
    var selectedTab: AppTab = .map
    var selectedFloor: Floor = .ground
    /// Room with the pulsing outline on the map.
    var highlightedRoomID: String?
    /// Room shown in the detail sheet (nil = sheet closed).
    var detailRoom: Room?
    /// Pending zoom request for the map.
    var focusRequest: MapFocusRequest?

    /// Where the user said they are. Set by hand; indoors there is no usable positioning.
    private(set) var myLocation: RoutePoint?
    /// The route being shown, if any.
    private(set) var route: Route?
    private(set) var routeLegIndex = 0
    /// While `true`, the next room picked becomes `myLocation`.
    var isPickingLocation = false

    private(set) var favoriteIDs: [String] = []
    private(set) var recentQueries: [String] = []

    private let defaults: UserDefaults
    private let favoritesKey = "favoriteRoomIDs"
    private let recentsKey = "recentSearchQueries"
    private let maxRecents = 8

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        // Drop ids that no longer exist (e.g. after editing SchoolData).
        favoriteIDs = (defaults.stringArray(forKey: favoritesKey) ?? []).filter { SchoolCatalog.room(id: $0) != nil }
        recentQueries = defaults.stringArray(forKey: recentsKey) ?? []

        // For testing on a device without touch automation: launch with
        // `-routeTo 2-205` and optionally `-routeFrom 0-28`.
        if let id = defaults.string(forKey: "routeTo"), let room = SchoolCatalog.room(id: id) {
            myLocation = defaults.string(forKey: "routeFrom").map(RoutePoint.room)
            navigate(to: room)
        }
    }

    // MARK: - Route

    /// Plans a route from `myLocation` (the entrance if unknown) to `room`.
    func navigate(to room: Room) {
        detailRoom = nil
        selectedTab = .map
        isPickingLocation = false
        focusRequest = nil
        route = RoutePlanner.route(from: myLocation ?? .entrance, to: .room(room.id))
        if route == nil {
            // Already there.
            showOnMap(room)
        } else {
            highlightedRoomID = nil
            selectLeg(0)
        }
    }

    func setMyLocation(_ point: RoutePoint) {
        myLocation = point
        detailRoom = nil
        selectedTab = .map
        isPickingLocation = false
        highlightedRoomID = nil
        if let destination = route?.destination {
            route = RoutePlanner.route(from: point, to: destination)
            routeLegIndex = 0
        }
        selectedFloor = point.floor
    }

    func selectLeg(_ index: Int) {
        guard let route, route.legs.indices.contains(index) else { return }
        routeLegIndex = index
        selectedFloor = route.legs[index].floor
    }

    func endRoute() {
        route = nil
        routeLegIndex = 0
        isPickingLocation = false
    }

    // MARK: - Navigation

    /// Search result / favourite / neighbour tapped: switch to the map, zoom to the room,
    /// highlight it and open its detail sheet.
    func show(_ room: Room) {
        if isPickingLocation {
            setMyLocation(.room(room.id))
            return
        }
        selectedTab = .map
        selectedFloor = room.floor
        highlightedRoomID = room.id
        focusRequest = MapFocusRequest(roomID: room.id, floor: room.floor, leavesRoomForSheet: true)
        detailRoom = room
    }

    /// "Megmutatom a térképen" in the detail sheet: close the sheet and zoom to the room.
    func showOnMap(_ room: Room) {
        detailRoom = nil
        selectedTab = .map
        selectedFloor = room.floor
        highlightedRoomID = room.id
        focusRequest = MapFocusRequest(roomID: room.id, floor: room.floor, leavesRoomForSheet: false)
    }

    /// Room tapped directly on the map: highlight + detail sheet, no zoom jump.
    func selectOnMap(_ room: Room) {
        if isPickingLocation {
            setMyLocation(.room(room.id))
            return
        }
        highlightedRoomID = room.id
        detailRoom = room
    }

    func clearSelection() {
        highlightedRoomID = nil
    }

    func selectFloor(_ floor: Floor) {
        guard floor != selectedFloor else { return }
        selectedFloor = floor
        if let index = route?.legs.firstIndex(where: { $0.floor == floor }),
           route?.legs[routeLegIndex].floor != floor {
            routeLegIndex = index
        }
        if let id = highlightedRoomID, SchoolCatalog.room(id: id)?.floor != floor {
            highlightedRoomID = nil
        }
    }

    func consumeFocusRequest(_ request: MapFocusRequest) {
        if focusRequest == request {
            focusRequest = nil
        }
    }

    // MARK: - Favourites

    var favoriteRooms: [Room] {
        favoriteIDs.compactMap(SchoolCatalog.room(id:))
    }

    func isFavorite(_ room: Room) -> Bool {
        favoriteIDs.contains(room.id)
    }

    func toggleFavorite(_ room: Room) {
        if let index = favoriteIDs.firstIndex(of: room.id) {
            favoriteIDs.remove(at: index)
        } else {
            favoriteIDs.append(room.id)
        }
        defaults.set(favoriteIDs, forKey: favoritesKey)
    }

    func removeFavorites(at offsets: IndexSet) {
        favoriteIDs.remove(atOffsets: offsets)
        defaults.set(favoriteIDs, forKey: favoritesKey)
    }

    func moveFavorites(from source: IndexSet, to destination: Int) {
        favoriteIDs.move(fromOffsets: source, toOffset: destination)
        defaults.set(favoriteIDs, forKey: favoritesKey)
    }

    // MARK: - Recent searches

    func recordSearch(_ query: String) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        recentQueries.removeAll { $0.compare(trimmed, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame }
        recentQueries.insert(trimmed, at: 0)
        if recentQueries.count > maxRecents {
            recentQueries.removeLast(recentQueries.count - maxRecents)
        }
        defaults.set(recentQueries, forKey: recentsKey)
    }

    func clearRecents() {
        recentQueries = []
        defaults.removeObject(forKey: recentsKey)
    }
}
