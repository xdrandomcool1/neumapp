import XCTest
@testable import NeumannCore

final class RouteTests: XCTestCase {
    func testEveryRoomIsReachableFromTheEntrance() {
        let unreachable = SchoolCatalog.selectableRooms
            .filter { RoutePlanner.route(from: .entrance, to: .room($0.id)) == nil }
            .map(\.id)
        XCTAssertEqual(unreachable, [])
    }

    func testRouteOnOneFloorUsesNoStairs() throws {
        let route = try XCTUnwrap(RoutePlanner.route(from: .entrance, to: .room("0-28")))
        XCTAssertEqual(route.legs.map(\.floor), [.ground])
    }

    func testRouteUpstairsStartsOnTheGroundFloorAndEndsUpstairs() throws {
        let route = try XCTUnwrap(RoutePlanner.route(from: .entrance, to: .room("2-205")))
        XCTAssertEqual(route.legs.first?.floor, .ground)
        XCTAssertEqual(route.legs.last?.floor, .second)
        XCTAssertTrue(route.legs[0].instruction.contains("fel"), route.legs[0].instruction)
    }

    func testUpperFloorSidesAreConnectedThroughTheGroundFloor() throws {
        // The plans show no corridor between the west and east side upstairs.
        let route = try XCTUnwrap(RoutePlanner.route(from: .room("1-105a"), to: .room("1-129")))
        XCTAssertEqual(route.legs.map(\.floor), [.first, .ground, .first])
    }

    func testRoutesDoNotCrossRooms() {
        for room in SchoolCatalog.selectableRooms {
            guard let route = RoutePlanner.route(from: .entrance, to: .room(room.id)) else { continue }
            for leg in route.legs {
                let rooms = SchoolCatalog.plan(for: leg.floor).rooms
                    .filter { $0.kind != .stairs && $0.id != room.id }
                // The first and last pieces connect to a door, so only the middle is checked.
                for (a, b) in zip(leg.points, leg.points.dropFirst()).dropFirst().dropLast() {
                    for step in 0...20 {
                        let t = Double(step) / 20
                        let point = PlanPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
                        let hit = rooms.first {
                            point.x > $0.frame.minX && point.x < $0.frame.maxX
                                && point.y > $0.frame.minY && point.y < $0.frame.maxY
                        }
                        if let hit {
                            return XCTFail("Route to \(room.id) crosses \(hit.id)")
                        }
                    }
                }
            }
        }
    }

    func testNoRouteToTheStartItself() {
        XCTAssertNil(RoutePlanner.route(from: .entrance, to: .entrance))
    }
}
