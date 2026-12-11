import XCTest
@testable import NeumannCore

final class TextNormalizerTests: XCTestCase {
    func testAccentsAndCaseAreFolded() {
        XCTAssertEqual(TextNormalizer.normalize("Gépterem"), "gepterem")
        XCTAssertEqual(TextNormalizer.normalize("BÜFÉ"), "bufe")
        XCTAssertEqual(TextNormalizer.normalize("Lépcső"), "lepcso")
        XCTAssertEqual(TextNormalizer.normalize("Fiú öltöző"), "fiu oltozo")
        XCTAssertEqual(TextNormalizer.normalize("Tárgyaló"), "targyalo")
        XCTAssertEqual(TextNormalizer.normalize("űŰőŐ"), "uuoo")
    }

    func testDecomposedInputIsFolded() {
        // "é" written as "e" + COMBINING ACUTE ACCENT
        XCTAssertEqual(TextNormalizer.normalize("Bu\u{0308}fe\u{0301}"), "bufe")
    }

    func testPunctuationBecomesSingleSpaces() {
        XCTAssertEqual(TextNormalizer.normalize("  19/b "), "19 b")
        XCTAssertEqual(TextNormalizer.normalize("I. emelet"), "i emelet")
        XCTAssertEqual(TextNormalizer.normalize("3-4 gépterem"), "3 4 gepterem")
        XCTAssertEqual(TextNormalizer.compact("19/b"), "19b")
        XCTAssertEqual(TextNormalizer.compact("105/a"), "105a")
        XCTAssertEqual(TextNormalizer.normalize("—…!"), "")
    }

    func testEditDistance() {
        XCTAssertEqual(TextNormalizer.editDistance("bufe", "buffe", limit: 2), 1)
        XCTAssertEqual(TextNormalizer.editDistance("tornaterem", "tornatrem", limit: 2), 1)
        XCTAssertEqual(TextNormalizer.editDistance("konyvtar", "konvytar", limit: 2), 1) // transposition
        XCTAssertGreaterThan(TextNormalizer.editDistance("porta", "wc", limit: 1), 1)
    }
}

final class CatalogTests: XCTestCase {
    func testRoomIDsAreUnique() {
        let ids = SchoolCatalog.allRooms.map(\.id)
        XCTAssertEqual(ids.count, Set(ids).count, "Duplicate room ids in SchoolData")
    }

    func testRoomsLieInsideTheirFloorPlan() {
        for plan in SchoolCatalog.floorPlans {
            for room in plan.rooms {
                let f = room.frame
                XCTAssertGreaterThan(f.width, 0, room.id)
                XCTAssertGreaterThan(f.height, 0, room.id)
                XCTAssertGreaterThanOrEqual(f.minX, 0, room.id)
                XCTAssertGreaterThanOrEqual(f.minY, 0, room.id)
                XCTAssertLessThanOrEqual(f.maxX, plan.size.width + 0.001, room.id)
                XCTAssertLessThanOrEqual(f.maxY, plan.size.height + 0.001, room.id)
                XCTAssertEqual(room.floor, plan.floor, room.id)
            }
        }
    }

    func testSelectableRoomsHaveNames() {
        for room in SchoolCatalog.selectableRooms {
            XCTAssertFalse(room.name.isEmpty, room.id)
        }
    }

    func testEveryFloorHasStairsAndWC() {
        for floor in Floor.allCases {
            let rooms = SchoolCatalog.plan(for: floor).rooms
            XCTAssertTrue(rooms.contains { $0.kind == .stairs }, "\(floor) has no stairs")
            XCTAssertTrue(rooms.contains { $0.kind == .wc }, "\(floor) has no WC")
        }
    }

    func testSelectableRoomsDoNotOverlap() {
        for plan in SchoolCatalog.floorPlans {
            let rooms = plan.selectableRooms
            for i in rooms.indices {
                for j in rooms.indices where j > i {
                    let a = rooms[i].frame
                    let b = rooms[j].frame
                    let overlapWidth = min(a.maxX, b.maxX) - max(a.minX, b.minX)
                    let overlapHeight = min(a.maxY, b.maxY) - max(a.minY, b.minY)
                    // Allow hairline overlaps caused by rounding.
                    XCTAssertFalse(overlapWidth > 0.3 && overlapHeight > 0.3,
                                   "\(rooms[i].id) overlaps \(rooms[j].id)")
                }
            }
        }
    }

    func testHitTesting() {
        let plan = SchoolCatalog.plan(for: .first)
        let room113 = SchoolCatalog.room(id: "1-113")!
        XCTAssertEqual(plan.room(at: room113.frame.center)?.id, "1-113")
        // Centre of the void above 114/120 is not selectable.
        XCTAssertNil(plan.room(at: PlanPoint(x: 36, y: 24)))
    }

    func testNearestWC() {
        let room = SchoolCatalog.room(id: "1-113")!
        let wc = SchoolCatalog.nearest(.wc, to: room)
        XCTAssertNotNil(wc)
        XCTAssertEqual(wc?.floor, .first)
    }

    func testNeighbours() {
        let room = SchoolCatalog.room(id: "1-114")!
        let ids = SchoolCatalog.neighbours(of: room, limit: 10).map(\.id)
        XCTAssertTrue(ids.contains("1-120"))
    }
}

final class RoomSearchEngineTests: XCTestCase {
    let engine = SchoolCatalog.searchEngine

    private func topID(_ query: String) -> String? {
        engine.search(query).first?.room.id
    }

    private func ids(_ query: String) -> [String] {
        engine.search(query).map(\.room.id)
    }

    func testEmptyQueryReturnsNothing() {
        XCTAssertTrue(engine.search("").isEmpty)
        XCTAssertTrue(engine.search("   ").isEmpty)
        XCTAssertTrue(engine.search("./-").isEmpty)
    }

    func testExactNumberRanksFirst() {
        XCTAssertEqual(topID("113"), "1-113")
        XCTAssertEqual(topID("225"), "2-225")
        XCTAssertEqual(topID("201"), "2-201")
        XCTAssertEqual(topID("105/a"), "1-105a")
    }

    func testNumberWithLetterAndDash() {
        XCTAssertEqual(topID("19/b"), "0-19b")
        XCTAssertEqual(topID("19b"), "0-19b")
        XCTAssertEqual(topID("19 b"), "0-19b")
        XCTAssertEqual(topID("3-4"), "0-3-4")
        XCTAssertEqual(topID("11-12"), "0-11-12")
    }

    func testExactNumberBeatsCompactForm() {
        // "34" is the boys' changing room; the 3-4 computer lab comes right after it.
        let results = ids("34")
        XCTAssertEqual(results.first, "0-34")
        XCTAssertEqual(results.dropFirst().first, "0-3-4")
    }

    func testDuplicateNumbersAreAllFound() {
        // "5": a classroom and an office on the ground floor, a lab on the 2nd floor.
        let top3 = Set(ids("5").prefix(3))
        XCTAssertEqual(top3, ["0-5", "0-5-gazdasagi", "2-5"])
    }

    func testNumberPrefix() {
        let results = ids("12")
        XCTAssertTrue(results.contains("1-121"))
        XCTAssertTrue(results.contains("1-120"))
        XCTAssertTrue(results.contains("1-125"))
    }

    func testAccentInsensitiveNames() {
        XCTAssertEqual(topID("büfé"), "0-bufe")
        XCTAssertEqual(topID("bufe"), "0-bufe")
        XCTAssertEqual(topID("BUFE"), "0-bufe")
        XCTAssertEqual(topID("buffe"), "0-bufe")
        XCTAssertEqual(topID("konyvtar"), "0-konyvtar")
        XCTAssertEqual(topID("Könyvtár"), "0-konyvtar")
        XCTAssertEqual(topID("tornaterem"), "0-tornaterem")
        XCTAssertEqual(topID("porta"), "0-porta")
        XCTAssertEqual(topID("ebedlo"), "0-ebedlo")
        XCTAssertEqual(topID("orvos"), "0-20")
        XCTAssertEqual(topID("pszichologus"), "0-39")
        XCTAssertEqual(topID("igazgato"), "2-igazgato")
        XCTAssertEqual(topID("titkarsag"), "2-201")
    }

    func testPrefixSearch() {
        XCTAssertEqual(topID("ebéd"), "0-ebedlo")
        XCTAssertEqual(topID("könyv"), "0-konyvtar")
        XCTAssertEqual(topID("tárgy"), "2-targyalo")
    }

    func testTypoTolerance() {
        XCTAssertEqual(topID("tornatrem"), "0-tornaterem")
        XCTAssertEqual(topID("konyvtra"), "0-konyvtar")
    }

    func testKindKeywords() {
        let wcs = engine.search("wc")
        XCTAssertGreaterThanOrEqual(wcs.count, 10)
        XCTAssertTrue(wcs.allSatisfy { $0.room.kind == .wc })

        let mosdo = engine.search("mosdó")
        XCTAssertEqual(Set(mosdo.map(\.room.id)), Set(wcs.map(\.room.id)))

        let labs = engine.search("gepterem")
        XCTAssertTrue(labs.prefix(10).allSatisfy { $0.room.kind == .computerLab })
        XCTAssertEqual(Set(engine.search("gépterem").map(\.room.id)), Set(labs.map(\.room.id)))
        // 1, 2, 3-4, 5, 6, 7, 8, 9, 10, 11-12, 47
        XCTAssertEqual(labs.filter { $0.room.kind == .computerLab }.count, 11)

        let stairs = engine.search("lépcső")
        XCTAssertTrue(stairs.allSatisfy { $0.room.kind == .stairs })
        XCTAssertEqual(stairs.count, 12)

        let staff = ids("tanari")
        XCTAssertTrue(staff.contains("1-tanari"))
        XCTAssertTrue(staff.contains("2-tanari"))
        XCTAssertTrue(staff.contains("0-30"))
    }

    func testFloorFilter() {
        let first = engine.search("1. emelet")
        XCTAssertFalse(first.isEmpty)
        XCTAssertTrue(first.allSatisfy { $0.room.floor == .first })
        XCTAssertEqual(first.count, SchoolCatalog.roomCount(on: .first))

        let groundWC = engine.search("wc földszint")
        XCTAssertFalse(groundWC.isEmpty)
        XCTAssertTrue(groundWC.allSatisfy { $0.room.floor == .ground && $0.room.kind == .wc })

        let secondLabs = engine.search("gépterem a második emeleten")
        XCTAssertFalse(secondLabs.isEmpty)
        XCTAssertTrue(secondLabs.allSatisfy { $0.room.floor == .second })

        let romanNumeral = engine.search("II. emelet wc")
        XCTAssertTrue(romanNumeral.allSatisfy { $0.room.floor == .second && $0.room.kind == .wc })
    }

    func testMultiWordQueries() {
        XCTAssertEqual(topID("113 terem"), "1-113")
        XCTAssertEqual(topID("tanári wc"), engine.search("tanari wc").first?.room.id)
        XCTAssertTrue(ids("tanári wc").prefix(5).allSatisfy { $0.contains("tanari-wc") })
        XCTAssertEqual(topID("lány öltöző"), "0-31")
        XCTAssertEqual(topID("hol van a büfé?"), "0-bufe")
        XCTAssertEqual(topID("105 a"), "1-105a")
        XCTAssertEqual(engine.search("hol van a wc").first?.room.name, "WC")
    }

    func testNoResults() {
        XCTAssertTrue(engine.search("xyzzy").isEmpty)
        XCTAssertTrue(engine.search("999").isEmpty)
    }

    func testUnlabeledRoomsAreNotSearchable() {
        XCTAssertFalse(ids("jelöletlen").contains { $0.hasPrefix("0-x") })
        XCTAssertFalse(ids("légtér").contains { $0.contains("legter") })
    }

    func testLimit() {
        XCTAssertEqual(engine.search("terem", limit: 3).count, 3)
    }
}
