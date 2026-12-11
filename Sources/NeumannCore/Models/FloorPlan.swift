/// A point of interest drawn on the map that is not a room (e.g. the main entrance).
public struct PlanMarker: Hashable, Sendable, Identifiable {
    public enum Kind: String, Hashable, Sendable {
        case entrance
    }

    public let id: String
    public let kind: Kind
    public let label: String
    /// Where the marker points to (the arrow tip), in plan units.
    public let position: PlanPoint

    public init(id: String, kind: Kind, label: String, position: PlanPoint) {
        self.id = id
        self.kind = kind
        self.label = label
        self.position = position
    }
}

/// Everything needed to draw one floor.
public struct FloorPlan: Identifiable, Hashable, Sendable {
    public let floor: Floor
    /// Size of the drawing in plan units (room frames lie inside this).
    public let size: PlanSize
    /// Walkable area (corridors, halls) drawn below the rooms as the building footprint.
    public let corridors: [PlanRect]
    public let rooms: [Room]
    public let markers: [PlanMarker]

    public var id: Floor { floor }

    public init(floor: Floor, size: PlanSize, corridors: [PlanRect], rooms: [Room], markers: [PlanMarker] = []) {
        self.floor = floor
        self.size = size
        self.corridors = corridors
        self.rooms = rooms
        self.markers = markers
    }

    /// Rooms that can be tapped/searched (unlabelled boxes and voids excluded).
    public var selectableRooms: [Room] { rooms.filter(\.isSelectable) }

    /// The selectable room under a point (smallest one wins if several overlap).
    public func room(at point: PlanPoint, tolerance: Double = 0) -> Room? {
        selectableRooms
            .filter { room in
                let f = room.frame
                let expanded = PlanRect(
                    x: f.x - tolerance, y: f.y - tolerance,
                    width: f.width + 2 * tolerance, height: f.height + 2 * tolerance
                )
                return expanded.contains(point)
            }
            .min { $0.frame.area < $1.frame.area }
    }
}
