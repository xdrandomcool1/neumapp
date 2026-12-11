// Walking routes on the floor plans.
//
// No hand-drawn path network: every floor is cut into a fine grid, and a cell is walkable
// when it lies in a corridor and outside every room. So editing SchoolData also updates the
// routes. The plans do not show doors, therefore a route ends at whichever side of a room is
// closest.
//
// Staircases connect floors by their id suffix ("0-lepcso-eny" ↔ "1-lepcso-eny"). This is
// read from the position of the stairs on the posted plans and has not been checked on site.

/// Where a route starts or ends.
public enum RoutePoint: Hashable, Sendable {
    /// The main entrance on the ground floor.
    case entrance
    case room(String)

    public var title: String {
        switch self {
        case .entrance: "Bejárat"
        case .room(let id): SchoolCatalog.room(id: id)?.title ?? id
        }
    }

    public var floor: Floor {
        switch self {
        case .entrance: .ground
        case .room(let id): SchoolCatalog.room(id: id)?.floor ?? .ground
        }
    }
}

/// The part of a route that is walked on one floor.
public struct RouteLeg: Hashable, Sendable {
    public let floor: Floor
    public let points: [PlanPoint]
    /// What to do on this floor, in Hungarian.
    public let instruction: String
}

public struct Route: Hashable, Sendable {
    public let start: RoutePoint
    public let destination: RoutePoint
    public let legs: [RouteLeg]
}

public enum RoutePlanner {
    public static func route(from start: RoutePoint, to destination: RoutePoint) -> Route? {
        guard start != destination else { return nil }
        return RouteGraph.shared.route(from: start, to: destination)
    }
}

// MARK: - Grid

struct FloorGrid: Sendable {
    static let cell = 0.4
    /// Distance kept from room walls.
    static let clearance = 0.25

    let floor: Floor
    let columns: Int
    let rows: Int
    let walkable: [Bool]
    /// Walkable, but next to a wall: slightly more expensive, so routes keep to the middle.
    let nearWall: [Bool]

    init(plan: FloorPlan) {
        let columns = Int((plan.size.width / Self.cell).rounded(.up))
        let rows = Int((plan.size.height / Self.cell).rounded(.up))
        var walkable = [Bool](repeating: false, count: columns * rows)

        for row in 0..<rows {
            for column in 0..<columns {
                let point = Self.center(column: column, row: row)
                guard plan.corridors.contains(where: { $0.contains(point) }) else { continue }
                let blocked = plan.rooms.contains {
                    Self.distance(from: point, to: $0.frame) <= Self.clearance
                }
                walkable[row * columns + column] = !blocked
            }
        }

        var nearWall = [Bool](repeating: false, count: columns * rows)
        for row in 0..<rows {
            for column in 0..<columns where walkable[row * columns + column] {
                for dy in -1...1 {
                    for dx in -1...1 {
                        let x = column + dx, y = row + dy
                        if x < 0 || y < 0 || x >= columns || y >= rows || !walkable[y * columns + x] {
                            nearWall[row * columns + column] = true
                        }
                    }
                }
            }
        }

        self.floor = plan.floor
        self.columns = columns
        self.rows = rows
        self.walkable = walkable
        self.nearWall = nearWall
    }

    var count: Int { columns * rows }

    static func center(column: Int, row: Int) -> PlanPoint {
        PlanPoint(x: (Double(column) + 0.5) * cell, y: (Double(row) + 0.5) * cell)
    }

    func center(_ index: Int) -> PlanPoint {
        Self.center(column: index % columns, row: index / columns)
    }

    func index(of point: PlanPoint) -> Int? {
        let column = Int(point.x / Self.cell), row = Int(point.y / Self.cell)
        guard point.x >= 0, point.y >= 0, column < columns, row < rows else { return nil }
        return row * columns + column
    }

    static func closest(to point: PlanPoint, in rect: PlanRect) -> PlanPoint {
        PlanPoint(x: min(max(point.x, rect.minX), rect.maxX), y: min(max(point.y, rect.minY), rect.maxY))
    }

    static func distance(from point: PlanPoint, to rect: PlanRect) -> Double {
        point.distance(to: closest(to: point, in: rect))
    }

    /// Walkable cells from which `rect` is reached: the nearest ones, on any side.
    func access(to rect: PlanRect) -> [Int] {
        var distances: [(index: Int, distance: Double)] = []
        var best = Double.infinity
        for index in 0..<count where walkable[index] {
            let distance = Self.distance(from: center(index), to: rect)
            best = min(best, distance)
            distances.append((index, distance))
        }
        return distances.filter { $0.distance <= best + 0.6 }.map(\.index)
    }

    /// `true` when a straight line between the points stays clear of walls.
    func isClear(_ a: PlanPoint, _ b: PlanPoint) -> Bool {
        let steps = max(1, Int((a.distance(to: b) / (Self.cell / 2)).rounded(.up)))
        for step in 0...steps {
            let t = Double(step) / Double(steps)
            let point = PlanPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
            guard let index = index(of: point), walkable[index], !nearWall[index] else { return false }
        }
        return true
    }
}

// MARK: - Graph

/// All floor grids in one graph: grid cells first, then one node per staircase and floor.
struct RouteGraph: Sendable {
    static let shared = RouteGraph(plans: SchoolCatalog.floorPlans)

    /// Cost of one flight of stairs, in plan units.
    static let stairCost = 18.0

    private struct Stair: Sendable {
        let room: Room
        let gridIndex: Int
        let access: [Int]
    }

    private struct Edge: Sendable {
        let to: Int
        let cost: Double
    }

    let grids: [FloorGrid]
    private let offsets: [Int]
    private let cellCount: Int
    private let stairs: [Stair]
    /// Edges that are not between neighbouring grid cells.
    private let extraEdges: [Int: [Edge]]

    init(plans: [FloorPlan]) {
        let grids = plans.map(FloorGrid.init)
        var offsets: [Int] = []
        var total = 0
        for grid in grids {
            offsets.append(total)
            total += grid.count
        }

        var stairs: [Stair] = []
        for (gridIndex, plan) in plans.enumerated() {
            for room in plan.rooms where room.kind == .stairs {
                stairs.append(Stair(room: room, gridIndex: gridIndex,
                                    access: grids[gridIndex].access(to: room.frame)))
            }
        }

        var extra: [Int: [Edge]] = [:]
        func connect(_ a: Int, _ b: Int, cost: Double) {
            extra[a, default: []].append(Edge(to: b, cost: cost))
            extra[b, default: []].append(Edge(to: a, cost: cost))
        }
        for (number, stair) in stairs.enumerated() {
            let node = total + number
            for cell in stair.access {
                let distance = grids[stair.gridIndex].center(cell).distance(to: stair.room.frame.center)
                connect(node, offsets[stair.gridIndex] + cell, cost: distance)
            }
            for (other, upper) in stairs.enumerated()
            where upper.room.floor.rawValue == stair.room.floor.rawValue + 1
                && Self.suffix(of: upper.room) == Self.suffix(of: stair.room) {
                connect(node, total + other, cost: Self.stairCost)
            }
        }

        self.grids = grids
        self.offsets = offsets
        self.cellCount = total
        self.stairs = stairs
        self.extraEdges = extra
    }

    private static func suffix(of room: Room) -> Substring {
        room.id.drop { $0 != "-" }
    }

    /// "bal hátsó" etc., as seen from the main entrance.
    private static func stairName(_ room: Room) -> String {
        switch suffix(of: room) {
        case "-lepcso-eny": "bal hátsó lépcső"
        case "-lepcso-eke": "jobb hátsó lépcső"
        case "-lepcso-dny": "bal első lépcső"
        case "-lepcso-dke": "jobb első lépcső"
        default: "lépcső"
        }
    }

    private func gridIndex(of floor: Floor) -> Int? {
        grids.firstIndex { $0.floor == floor }
    }

    private func anchor(of point: RoutePoint) -> (nodes: [Int], gridIndex: Int, frame: PlanRect)? {
        guard let gridIndex = gridIndex(of: point.floor) else { return nil }
        let frame: PlanRect
        switch point {
        case .entrance:
            guard let marker = SchoolCatalog.plan(for: .ground).markers.first(where: { $0.kind == .entrance })
            else { return nil }
            frame = PlanRect(x: marker.position.x, y: marker.position.y, width: 0, height: 0)
        case .room(let id):
            guard let room = SchoolCatalog.room(id: id) else { return nil }
            frame = room.frame
        }
        let nodes = grids[gridIndex].access(to: frame).map { offsets[gridIndex] + $0 }
        return nodes.isEmpty ? nil : (nodes, gridIndex, frame)
    }

    private func neighbours(of node: Int, _ visit: (Int, Double) -> Void) {
        for edge in extraEdges[node] ?? [] {
            visit(edge.to, edge.cost)
        }
        guard node < cellCount, let gridIndex = offsets.lastIndex(where: { $0 <= node }) else { return }
        let grid = grids[gridIndex]
        let offset = offsets[gridIndex]
        let column = (node - offset) % grid.columns, row = (node - offset) / grid.columns
        for dy in -1...1 {
            for dx in -1...1 where dx != 0 || dy != 0 {
                let x = column + dx, y = row + dy
                guard x >= 0, y >= 0, x < grid.columns, y < grid.rows,
                      grid.walkable[y * grid.columns + x] else { continue }
                // No cutting through wall corners.
                if dx != 0, dy != 0,
                   !grid.walkable[row * grid.columns + x] || !grid.walkable[y * grid.columns + column] {
                    continue
                }
                let length = (dx != 0 && dy != 0 ? 1.41421356 : 1) * FloorGrid.cell
                let penalty = grid.nearWall[y * grid.columns + x] ? 1.5 : 1
                visit(offset + y * grid.columns + x, length * penalty)
            }
        }
    }

    /// Dijkstra from every start cell to the first destination cell reached.
    private func shortestPath(from starts: [Int], to goals: Set<Int>) -> [Int]? {
        let total = cellCount + stairs.count
        var cost = [Double](repeating: .infinity, count: total)
        var previous = [Int](repeating: -1, count: total)
        var queue = MinHeap()
        for start in starts {
            cost[start] = 0
            queue.push(start, 0)
        }
        while let (node, priority) = queue.pop() {
            if priority > cost[node] { continue }
            if goals.contains(node) {
                var path = [node]
                while previous[path[path.count - 1]] >= 0 {
                    path.append(previous[path[path.count - 1]])
                }
                return path.reversed()
            }
            neighbours(of: node) { next, step in
                let candidate = priority + step
                if candidate < cost[next] {
                    cost[next] = candidate
                    previous[next] = node
                    queue.push(next, candidate)
                }
            }
        }
        return nil
    }

    func route(from start: RoutePoint, to destination: RoutePoint) -> Route? {
        guard let from = anchor(of: start), let to = anchor(of: destination),
              let path = shortestPath(from: from.nodes, to: Set(to.nodes)) else { return nil }

        // Split the path where it uses a staircase.
        struct Segment {
            var gridIndex: Int
            var cells: [Int] = []
            var entry: Room?
            var exit: Room?
        }
        var segments: [Segment] = []
        var current = Segment(gridIndex: from.gridIndex)
        var lastStair: Room?
        for node in path {
            if node >= cellCount {
                lastStair = stairs[node - cellCount].room
                continue
            }
            let gridIndex = offsets.lastIndex { $0 <= node } ?? 0
            if gridIndex != current.gridIndex {
                // The flight left from the staircase in the same position on the old floor.
                current.exit = stairOnFloor(grids[current.gridIndex].floor, like: lastStair)
                segments.append(current)
                current = Segment(gridIndex: gridIndex, entry: lastStair)
            }
            current.cells.append(node - offsets[gridIndex])
        }
        // A destination on another floor always ends with cells there, so this is the last one.
        segments.append(current)

        let legs = segments.enumerated().map { number, segment in
            let grid = grids[segment.gridIndex]
            var points = segment.cells.map(grid.center)

            let startFrame = segment.entry?.frame ?? from.frame
            let endFrame = segment.exit?.frame ?? to.frame
            if let first = points.first {
                points.insert(FloorGrid.closest(to: first, in: startFrame), at: 0)
            }
            if let last = points.last {
                points.append(FloorGrid.closest(to: last, in: endFrame))
            }

            let instruction: String
            if let exit = segment.exit, number + 1 < segments.count {
                let next = grids[segments[number + 1].gridIndex].floor
                let direction = next > grid.floor ? "fel" : "le"
                instruction = "Menj a \(Self.stairName(exit))höz, és menj \(direction) \(Self.destinationPhrase(next))."
            } else {
                instruction = "Menj ide: \(destination.title)."
            }
            return RouteLeg(floor: grid.floor, points: simplify(points, on: grid), instruction: instruction)
        }
        return Route(start: start, destination: destination, legs: legs)
    }

    private func stairOnFloor(_ floor: Floor, like other: Room?) -> Room? {
        guard let other else { return nil }
        return stairs.first { $0.room.floor == floor && Self.suffix(of: $0.room) == Self.suffix(of: other) }?.room
    }

    private static func destinationPhrase(_ floor: Floor) -> String {
        switch floor {
        case .ground: "a földszintre"
        case .first: "az I. emeletre"
        case .second: "a II. emeletre"
        }
    }

    /// Replaces the staircase-like cell path with long straight pieces.
    private func simplify(_ points: [PlanPoint], on grid: FloorGrid) -> [PlanPoint] {
        guard points.count > 2 else { return points }
        // The first and last pieces touch the room walls, so they are kept as they are.
        var result = [points[0], points[1]]
        var index = 1
        let last = points.count - 2
        while index < last {
            var next = last
            while next > index + 1, !grid.isClear(points[index], points[next]) {
                next -= 1
            }
            result.append(points[next])
            index = next
        }
        result.append(points[points.count - 1])
        return result
    }
}

// MARK: - Priority queue

private struct MinHeap {
    private var items: [(node: Int, priority: Double)] = []

    mutating func push(_ node: Int, _ priority: Double) {
        items.append((node, priority))
        var child = items.count - 1
        while child > 0 {
            let parent = (child - 1) / 2
            guard items[child].priority < items[parent].priority else { break }
            items.swapAt(child, parent)
            child = parent
        }
    }

    mutating func pop() -> (Int, Double)? {
        guard !items.isEmpty else { return nil }
        items.swapAt(0, items.count - 1)
        let top = items.removeLast()
        var parent = 0
        while true {
            var smallest = parent
            for child in [2 * parent + 1, 2 * parent + 2]
            where child < items.count && items[child].priority < items[smallest].priority {
                smallest = child
            }
            guard smallest != parent else { break }
            items.swapAt(parent, smallest)
            parent = smallest
        }
        return (top.node, top.priority)
    }
}
