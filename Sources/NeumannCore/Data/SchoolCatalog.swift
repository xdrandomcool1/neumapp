/// Public entry point to the school data: floors, rooms, lookups and the search engine.
public enum SchoolCatalog {
    public static let schoolName = "BMSZC Neumann János Számítástechnikai Szakgimnáziuma"
    public static let shortSchoolName = "Neumann János Szakgimnázium"
    public static let city = "Budapest"

    /// All floor plans, ground floor first.
    public static let floorPlans: [FloorPlan] = [
        SchoolData.groundFloor,
        SchoolData.firstFloor,
        SchoolData.secondFloor,
    ]

    /// Every room on every floor (including unlabelled boxes; filter with `isSelectable`).
    public static let allRooms: [Room] = floorPlans.flatMap(\.rooms)

    /// Rooms that can be searched, tapped and favourited.
    public static let selectableRooms: [Room] = allRooms.filter(\.isSelectable)

    /// Shared, pre-indexed search engine.
    public static let searchEngine = RoomSearchEngine(rooms: allRooms)

    private static let roomsByID: [String: Room] = Dictionary(
        allRooms.map { ($0.id, $0) },
        uniquingKeysWith: { first, _ in first }
    )

    public static func plan(for floor: Floor) -> FloorPlan {
        floorPlans.first { $0.floor == floor } ?? SchoolData.groundFloor
    }

    public static func room(id: String) -> Room? {
        roomsByID[id]
    }

    /// Closest room of the given kind on the same floor (by edge-to-edge distance).
    public static func nearest(_ kind: RoomKind, to room: Room) -> Room? {
        plan(for: room.floor).selectableRooms
            .filter { $0.kind == kind && $0.id != room.id }
            .min { $0.frame.gap(to: room.frame) < $1.frame.gap(to: room.frame) }
    }

    /// Rooms physically next to the given one (sharing a wall or very close), nearest first.
    public static func neighbours(of room: Room, limit: Int = 4) -> [Room] {
        let candidates = plan(for: room.floor).selectableRooms
            .filter { $0.id != room.id && $0.kind != .stairs && $0.kind != .courtyard }
            .map { (room: $0, gap: $0.frame.gap(to: room.frame), distance: $0.frame.center.distance(to: room.frame.center)) }
            .filter { $0.gap < 1.5 }
            .sorted { ($0.gap, $0.distance) < ($1.gap, $1.distance) }
        return Array(candidates.prefix(limit).map(\.room))
    }

    /// Number of selectable rooms per floor (for the info screen).
    public static func roomCount(on floor: Floor) -> Int {
        plan(for: floor).selectableRooms.count
    }

    /// Rooms whose label had to be guessed from the photos.
    public static var uncertainRooms: [Room] {
        selectableRooms.filter(\.isLabelUncertain)
    }
}
