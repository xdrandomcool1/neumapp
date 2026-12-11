// =====================================================================================
//  ROOM CATALOGUE – the single source of truth for the floor plans.
//
//  Transcribed by hand from the photos of the posted plans in docs/reference/
//  (foldszint.jpg, emelet-1-2.jpg). The photos were perspective-corrected and the room
//  corners measured, then rounded to tidy values.
//
//  Coordinates are "plan units": (x, y, width, height), origin top-left (north-west),
//  y grows downwards (towards the entrance "Bejárat" on the ground floor).
//    - Ground floor drawing: 100 × 60 units (building is 100 × 56, label space below).
//    - Upper floors:          71 × 86 units (the two upper plans share the same grid).
//
//  HOW TO EDIT / ADD A ROOM
//    Add a line to the relevant floor list below, e.g.
//        room("1-117", "117", "terem", .classroom, 23, 33.5, 13, 14.5)
//    - the id must be unique (tests check this); prefix it with the floor number,
//    - number may be nil, name is what is printed on the plan,
//    - optional: aliases (extra search words), note (shown in the detail sheet),
//      uncertain: true (label guessed), mapName (shorter text for the map).
//
//  Labels that could not be read with certainty are marked `uncertain: true` and
//  explained in `note` – see also the "Ismert korlátok" section of README.md.
// =====================================================================================

/// Intermediate description of a room before the floor is attached.
struct RoomSpec: Sendable {
    let id: String
    let number: String?
    let name: String
    let kind: RoomKind
    let frame: PlanRect
    let aliases: [String]
    let note: String?
    let uncertain: Bool
    let mapName: String?

    func room(on floor: Floor) -> Room {
        Room(
            id: id, number: number, name: name, kind: kind, floor: floor, frame: frame,
            aliases: aliases, note: note, isLabelUncertain: uncertain, mapName: mapName
        )
    }
}

/// Compact builder used by the tables below.
func room(
    _ id: String,
    _ number: String?,
    _ name: String,
    _ kind: RoomKind,
    _ x: Double, _ y: Double, _ width: Double, _ height: Double,
    aliases: [String] = [],
    note: String? = nil,
    uncertain: Bool = false,
    mapName: String? = nil
) -> RoomSpec {
    RoomSpec(
        id: id, number: number, name: name, kind: kind,
        frame: PlanRect(x: x, y: y, width: width, height: height),
        aliases: aliases, note: note, uncertain: uncertain, mapName: mapName
    )
}

enum SchoolData {
    // MARK: - Shared alias lists

    static let wcAliases = ["mosdó", "toalett", "vécé"]
    static let teacherWCAliases = ["tanári mosdó", "tanári toalett", "tanárok"]
    static let lockerAliases = ["szekrények", "öltözőszekrény", "szekrény", "kabátok", "ruhatár", "locker"]
    static let stairAliases = ["lépcsőház", "feljáró", "emelet"]
    static let deputyAliases = ["igazgatóhelyettes", "igazgató-helyettes", "helyettes", "igh", "vezetőség"]

    // MARK: - Földszint (ground floor)

    static let groundFloor = FloorPlan(
        floor: .ground,
        size: PlanSize(width: 100, height: 60),
        corridors: [
            PlanRect(x: 0, y: 0, width: 95.8, height: 56),
            PlanRect(x: 95.8, y: 14.6, width: 4.2, height: 41.4),
        ],
        rooms: groundFloorRooms.map { $0.room(on: .ground) },
        markers: [
            // Main entrance: the gap between the WC and the Porta on the south side.
            PlanMarker(id: "0-bejarat", kind: .entrance, label: "Bejárat",
                       position: PlanPoint(x: 36.6, y: 56)),
        ]
    )

    static let groundFloorRooms: [RoomSpec] = [
        // --- North wing (top row, west → east) ---
        room("0-11-12", "11-12", "gépterem", .computerLab, 0, 0, 12.5, 7.5),
        room("0-19", "19", "Rendszergazda", .office, 12.5, 0.5, 3.7, 7,
             aliases: ["rendszergazdai iroda", "sysadmin", "admin", "informatikus", "it"],
             mapName: "Rendszer-gazda"),
        room("0-19b", "19/b", "Szoftverüzemeltető", .office, 16.2, 0.5, 3.9, 7,
             aliases: ["szoftver", "üzemeltetés", "szoftverüzemeltetés"],
             mapName: "Szoftver-üzemeltető"),
        room("0-20", "20", "Orvosi szoba", .health, 20.1, 0, 3.6, 7.5,
             aliases: ["orvos", "iskolaorvos", "védőnő", "nővér", "elsősegély", "rendelő", "doktor", "beteg"],
             note: "A tervrajzon piros kereszttel jelölve."),
        room("0-21", "21", "Műszaki vezető", .office, 23.7, 0, 3.8, 7.5,
             aliases: ["műszaki", "technikai vezető"]),
        room("0-x1", nil, "", .unlabeled, 27.5, 0.5, 4.8, 7),
        room("0-konyha", nil, "Konyha", .canteen, 32.3, 0, 13.9, 7.5,
             aliases: ["főzőkonyha", "kitchen", "ebéd"],
             note: "A felirat egy része a fotón tükröződik („…nyha”), de egyértelműen Konyha."),
        room("0-x2", nil, "", .unlabeled, 46.2, 0.5, 5.4, 7.5),
        room("0-27", "27", "Konditerem", .gym, 51.6, 0, 7, 8,
             aliases: ["kondi", "edzőterem", "konditerem", "súlyzó", "fitnesz"]),
        room("0-28", "28", "terem", .classroom, 58.6, 0.5, 9.3, 7.5),
        room("0-x3", nil, "", .unlabeled, 67.9, 0.5, 2.8, 7.5),
        room("0-30", "30", "Női testnevelő tanári", .staff, 70.7, 0.5, 2.9, 7.7,
             aliases: ["női tanári", "testnevelő tanár", "tesitanár", "tesi tanári", "testnevelés"],
             mapName: "Női tesi tanári"),
        room("0-32", "32", "Férfi testnevelő tanári", .staff, 73.6, 0.5, 3.3, 7.7,
             aliases: ["férfi tanári", "testnevelő tanár", "tesitanár", "tesi tanári", "testnevelés"],
             mapName: "Férfi tesi tanári"),
        room("0-33", "33", "terem", .classroom, 76.9, 0.5, 8.9, 7.7),
        room("0-35", "35", "terem", .classroom, 85.8, 0.5, 10, 7.7),
        room("0-udvar", nil, "Udvar", .courtyard, 95.8, 0, 4.2, 14.6,
             aliases: ["külső udvar", "iskolaudvar", "szünet"],
             note: "Az épület északkeleti sarkánál, a tornaterem mellett."),

        // --- West wing (left column, north → south) ---
        room("0-16", "16", "Fizika/kémia szertár", .storage, 0, 7.5, 6.8, 5,
             aliases: ["fizika", "kémia", "fizikaszertár", "kémiaszertár"],
             mapName: "Fiz./kém. szertár"),
        room("0-szertar", nil, "Fizika/kémia szertár", .storage, 0, 12.5, 6.8, 3.3,
             aliases: ["fizika", "kémia", "fizikaszertár", "kémiaszertár"],
             note: "A tervrajzon szám nélkül, a 16-os szertár alatt szerepel.",
             mapName: "Fiz./kém. szertár"),
        room("0-14", "14", "terem", .classroom, 0, 15.8, 6.8, 14.5),
        room("0-8", "8", "Stúdió", .studio, 0, 30.3, 6.8, 5.5,
             aliases: ["studio", "média", "rádió", "felvétel"]),
        room("0-2", "2", "gépterem", .computerLab, 0, 35.8, 6.8, 6.1),
        room("0-1", "1", "gépterem", .computerLab, 0, 41.9, 6.8, 5.6),

        // --- South wing (bottom row, west → east) ---
        room("0-5", "5", "terem", .classroom, 0, 47.5, 11.3, 8.5),
        room("0-3", "3", "Karbantartók", .service, 11.3, 47.8, 9.8, 8.2,
             aliases: ["karbantartó", "karbantartás", "gondnok", "javítás"]),
        room("0-x4", nil, "", .unlabeled, 21.1, 47.3, 7.4, 8.7),
        room("0-wc-ny", nil, "WC", .wc, 28.7, 51.4, 5.1, 4.4, aliases: wcAliases),
        room("0-porta", nil, "Porta", .reception, 39.4, 51.4, 3.5, 4.6,
             aliases: ["portás", "portaszolgálat", "recepció", "információ", "bejárat", "főbejárat"]),
        room("0-bufe", nil, "Büfé", .canteen, 42.9, 51.4, 5.7, 4.6,
             aliases: ["buffet", "büffé", "buffe", "szendvics", "üdítő", "kávé", "snack", "nasi", "kaja"]),
        room("0-wc-k", nil, "WC", .wc, 48.6, 51.2, 5.2, 4.6, aliases: wcAliases),
        room("0-47", "47", "gépterem", .computerLab, 53.8, 47.5, 7.9, 8.3),
        room("0-46", "46", "terem", .classroom, 61.7, 47.3, 9.4, 8.5),
        room("0-45", "45", "terem", .classroom, 71.1, 47.3, 9.9, 8.4),
        room("0-44", "44", "terem", .classroom, 81, 47.3, 9.2, 8.3),
        room("0-43", "43", "terem", .classroom, 90.2, 47.3, 9.8, 8.3),

        // --- Inner west block ---
        room("0-x5", nil, "", .unlabeled, 9, 10.3, 4.8, 3.7),
        room("0-x6", nil, "", .unlabeled, 9, 14, 4.8, 3.6),
        room("0-13", "13", "terem", .classroom, 9, 17.6, 4.8, 5.7),
        room("0-x7", nil, "", .unlabeled, 9, 23.3, 4.8, 3.2),
        room("0-akadalymentes-wc", nil, "Akadálymentes WC", .wc, 9, 26.5, 4.8, 2.1,
             aliases: ["mozgáskorlátozott", "akadálymentes", "kerekesszék", "rokkant", "accessible"] + wcAliases,
             note: "A tervrajzon csak kerekesszék-piktogram jelöli; a név a piktogram alapján adott.",
             uncertain: true, mapName: "WC"),
        room("0-tanari-wc", nil, "Tanári WC", .wc, 9, 28.6, 4.8, 2.3, aliases: teacherWCAliases),
        room("0-5-gazdasagi", "5", "Gazdasági iroda", .office, 9, 32.5, 4.8, 5.9,
             aliases: ["gazdasági", "gazdaságis", "pénzügy", "könyvelés", "befizetés"],
             mapName: "Gazdasági iroda"),
        room("0-4-fejleszto", "4", "Fejlesztő szoba", .support, 9, 38.4, 4.8, 6.1,
             aliases: ["fejlesztő", "fejlesztőpedagógus", "gyógypedagógus", "fejlesztés"]),
        room("0-udvar-eny", nil, "Belső udvar", .courtyard, 13.8, 10.1, 12.1, 9.7),
        room("0-3-4", "3-4", "gépterem", .computerLab, 13.8, 19.8, 6.9, 14.4),
        room("0-23", "23", "terem", .classroom, 20.7, 19.8, 7.2, 7.2),
        room("0-24", "24", "terem", .classroom, 20.7, 27, 7.2, 7.2),
        room("0-udvar-dny", nil, "Belső udvar", .courtyard, 13.8, 34.2, 12.6, 9.8),

        // --- Centre: dining hall and the four staircases ---
        room("0-lepcso-eny", nil, "Lépcső", .stairs, 30.5, 10.8, 2.2, 9.4, aliases: stairAliases),
        room("0-lepcso-dny", nil, "Lépcső", .stairs, 30.8, 34, 2.2, 10, aliases: stairAliases),
        room("0-ebedlo", nil, "Ebédlő", .canteen, 33, 7.5, 13.6, 17.6,
             aliases: ["menza", "étkező", "ebéd", "ebédelni", "kantin", "étterem", "cafeteria", "canteen"]),
        room("0-lepcso-eke", nil, "Lépcső", .stairs, 46.9, 10.6, 2.2, 9.4, aliases: stairAliases),
        room("0-lepcso-dke", nil, "Lépcső", .stairs, 48.2, 34, 2.2, 9.8, aliases: stairAliases),

        // --- Inner east block ---
        room("0-udvar-eke", nil, "Belső udvar", .courtyard, 53.7, 10.4, 10.1, 9.3),
        room("0-konyvtar", nil, "Könyvtár", .library, 51.8, 19.7, 7.8, 14.4,
             aliases: ["könyv", "olvasóterem", "kölcsönzés", "library"]),
        room("0-38", "38", "Sport szertár", .storage, 59.6, 19.7, 5.1, 9,
             aliases: ["sportszertár", "labda", "sporteszköz"]),
        room("0-39", "39", "Pszichológus", .support, 59.6, 28.7, 5.1, 5.4,
             aliases: ["iskolapszichológus", "pszichológia", "pszicho", "lelki", "tanácsadás"]),
        room("0-udvar-dke", nil, "Belső udvar", .courtyard, 54.8, 34.1, 11, 10),

        // --- East wing: gym block ---
        room("0-31", "31", "Lány öltöző", .changingRoom, 65.9, 10, 13.7, 5.1,
             aliases: ["lány", "lányok", "női öltöző", "lányöltöző"]),
        room("0-34", "34", "Fiú öltöző", .changingRoom, 79.6, 10, 13, 5.3,
             aliases: ["fiú", "fiúk", "férfi öltöző", "fiúöltöző"]),
        room("0-tornaterem", nil, "Tornaterem", .gym, 65.9, 15.3, 34.1, 22.8,
             aliases: ["tesi", "testnevelés", "torna", "sportcsarnok", "tornacsarnok", "gym"]),
        room("0-40", "40", "Fiú öltöző", .changingRoom, 67.9, 38.1, 11.8, 6.4,
             aliases: ["fiú", "fiúk", "férfi öltöző", "fiúöltöző"]),
        room("0-41", "41", "Fiú öltöző", .changingRoom, 79.7, 38.1, 10, 6.6,
             aliases: ["fiú", "fiúk", "férfi öltöző", "fiúöltöző"]),
        room("0-42", "42", "Konditerem", .gym, 89.7, 38.1, 9.5, 9.2,
             aliases: ["kondi", "edzőterem", "konditerem", "súlyzó", "fitnesz"]),
    ]

    // MARK: - I. emelet (first floor)

    static let firstFloor = FloorPlan(
        floor: .first,
        size: PlanSize(width: 71, height: 86),
        corridors: upperFloorCorridors,
        rooms: firstFloorRooms.map { $0.room(on: .first) }
    )

    /// Walkable corridors of the upper floors (both upper plans share the same outline).
    static let upperFloorCorridors: [PlanRect] = [
        PlanRect(x: 9.5, y: 10, width: 13.5, height: 63),
        PlanRect(x: 48.5, y: 10, width: 13.5, height: 63),
    ]

    static let firstFloorRooms: [RoomSpec] = [
        // --- North row ---
        room("1-109", "109", "terem", .classroom, 0, 0, 14.5, 15),
        room("1-wc-ny", nil, "WC", .wc, 14.5, 2, 8.5, 8, aliases: wcAliases),
        room("1-113", "113", "terem", .classroom, 23, 0, 13, 15),
        room("1-121", "121", "terem", .classroom, 36, 0, 13, 15),
        room("1-wc-k", nil, "WC", .wc, 49, 2, 8, 8, aliases: wcAliases),
        room("1-125", "125", "terem", .classroom, 57, 0, 14, 15),

        // --- West column ---
        room("1-oltozok-ny-e", nil, "Öltözők", .changingRoom, 9.5, 15, 5, 17.5, aliases: lockerAliases),
        room("1-105b", "105/b", "Igazgatóhelyettesi szoba", .office, 0.5, 32.5, 14, 7,
             aliases: deputyAliases, mapName: "Igazgatóhelyettesi"),
        room("1-105a", "105/a", "Igazgatóhelyettesi szoba", .office, 0.5, 39.5, 14, 9.5,
             aliases: deputyAliases, mapName: "Igazgatóhelyettesi"),
        room("1-oltozok-ny-d", nil, "Öltözők", .changingRoom, 9.5, 49, 5, 17.5, aliases: lockerAliases),
        room("1-10", "10", "gépterem", .computerLab, 0, 66.5, 14.5, 17.5,
             note: "A tervrajzon „10. gépterem” felirattal."),

        // --- South row ---
        room("1-tanari-wc-ny", nil, "Tanári WC", .wc, 14.5, 72, 8.5, 9, aliases: teacherWCAliases),
        room("1-tanari", nil, "Tanári", .staff, 23, 68.5, 26, 17,
             aliases: ["tanári szoba", "tanáriszoba", "tanárok", "tanár", "nagy tanári", "staff room"]),
        room("1-tanari-wc-k", nil, "Tanári WC", .wc, 49, 72, 8, 9, aliases: teacherWCAliases),

        // --- East column ---
        room("1-133", "133", "terem", .classroom, 57, 66, 14, 17.5),
        room("1-oltozok-k-d", nil, "Öltözők", .changingRoom, 57, 48.2, 5, 17.8, aliases: lockerAliases),
        room("1-129", "129", "terem", .classroom, 57, 32.5, 14, 15.7),
        room("1-oltozok-k-e", nil, "Öltözők", .changingRoom, 57, 15, 5, 17.5, aliases: lockerAliases),

        // --- Central block ---
        room("1-legter-e", nil, "", .void, 23, 15, 26, 18.5),
        room("1-114", "114", "terem", .classroom, 23, 33.5, 13, 14.5),
        room("1-120", "120", "terem", .classroom, 36, 33.5, 13, 14.5),
        room("1-legter-d", nil, "", .void, 23, 48, 26, 20.5),

        // --- Staircases beside the central block ---
        room("1-lepcso-eny", nil, "Lépcső", .stairs, 19.5, 18, 3, 12, aliases: stairAliases),
        room("1-lepcso-eke", nil, "Lépcső", .stairs, 49.5, 17.5, 3, 12, aliases: stairAliases),
        room("1-lepcso-dny", nil, "Lépcső", .stairs, 19.5, 51, 3, 12.5, aliases: stairAliases),
        room("1-lepcso-dke", nil, "Lépcső", .stairs, 49.5, 51, 3, 12.5, aliases: stairAliases),
    ]

    // MARK: - II. emelet (second floor)

    static let secondFloor = FloorPlan(
        floor: .second,
        size: PlanSize(width: 71, height: 86),
        corridors: upperFloorCorridors,
        rooms: secondFloorRooms.map { $0.room(on: .second) }
    )

    static let secondFloorRooms: [RoomSpec] = [
        // --- North row ---
        room("2-9", "9", "gépterem", .computerLab, 0, 0, 14, 16),
        room("2-wc-ny", nil, "WC", .wc, 14, 2.3, 9, 8, aliases: wcAliases),
        room("2-7", "7", "gépterem", .computerLab, 23, 0, 13, 15.4),
        room("2-8", "8", "gépterem", .computerLab, 36, 0, 13, 15.4,
             note: "A felirat egy része a fotón tükröződik, de olvasható."),
        room("2-wc-k", nil, "WC", .wc, 49, 2, 8, 8, aliases: wcAliases,
             note: "A felirat a fotón halványan, tükröződés mögött látszik."),
        // The number is hidden by glare on the photo ("22…"); by analogy with 125 directly
        // below it on the first floor it is almost certainly 225.
        room("2-225", "225", "terem", .classroom, 57, 0, 14, 15,
             note: "A szám a fotón tükröződés miatt csak részben olvasható („22…”). Az I. emeleti 125-ös terem alapján valószínűleg 225.",
             uncertain: true),

        // --- West column ---
        room("2-oltozok-ny-e", nil, "Öltözők", .changingRoom, 9.5, 16, 4.5, 18.5, aliases: lockerAliases),
        room("2-205", "205", "terem", .classroom, 0, 34.5, 14, 16),
        room("2-oltozok-ny-d", nil, "Öltözők", .changingRoom, 9.8, 50.5, 4.2, 11.5, aliases: lockerAliases),
        // Tiny vertical text at the end of the locker strip reads "Konyha".
        room("2-konyha", nil, "Konyha", .canteen, 9.8, 62, 4.2, 7,
             aliases: ["teakonyha", "kávé", "mikró", "kitchen"],
             note: "A tervrajzon apró, függőleges felirat az öltözősáv végén; valószínűleg kis teakonyha.",
             uncertain: true),
        room("2-201", "201", "Iskolatitkár", .office, 0, 69, 14, 8,
             aliases: ["titkárság", "titkár", "iskolatitkárság", "ügyintézés", "diákigazolvány", "igazolás"]),
        room("2-igazgato", nil, "Igazgatói iroda", .office, 0, 77, 14, 7.5,
             aliases: ["igazgató", "igazgatói", "igazgatóság", "vezetőség", "principal"]),

        // --- South row ---
        room("2-tanari-wc-ny", nil, "Tanári WC", .wc, 14, 72, 9, 10, aliases: teacherWCAliases),
        room("2-tanari", nil, "Tanári", .staff, 23, 69, 13.5, 16.5,
             aliases: ["tanári szoba", "tanáriszoba", "tanárok", "tanár", "staff room"]),
        room("2-targyalo", nil, "Tárgyaló", .staff, 36.5, 69, 12.5, 16,
             aliases: ["tárgyalóterem", "megbeszélés", "értekezlet", "meeting"]),
        room("2-tanari-wc-k", nil, "Tanári WC", .wc, 49, 71.5, 8, 9.5, aliases: teacherWCAliases),

        // --- East column ---
        room("2-233", "233", "terem", .classroom, 57, 66, 14, 17),
        room("2-oltozok-k-d", nil, "Öltözők", .changingRoom, 57.5, 48.5, 4.5, 17.5, aliases: lockerAliases),
        room("2-229", "229", "terem", .classroom, 57, 33, 14, 15.5),
        room("2-oltozok-k-e", nil, "Öltözők", .changingRoom, 57.5, 15, 4.5, 18, aliases: lockerAliases),

        // --- Central block ---
        room("2-legter-e", nil, "", .void, 23, 15.4, 26, 18.6),
        room("2-5", "5", "gépterem", .computerLab, 23, 34, 13, 16),
        room("2-6", "6", "gépterem", .computerLab, 36, 34, 13, 16),
        room("2-legter-d", nil, "", .void, 23, 50, 26, 19),

        // --- Staircases ---
        room("2-lepcso-eny", nil, "Lépcső", .stairs, 19.5, 18.5, 3, 12, aliases: stairAliases),
        room("2-lepcso-eke", nil, "Lépcső", .stairs, 49.5, 18, 3, 12, aliases: stairAliases),
        room("2-lepcso-dny", nil, "Lépcső", .stairs, 19.5, 52.5, 3, 12.5, aliases: stairAliases),
        room("2-lepcso-dke", nil, "Lépcső", .stairs, 49.5, 51.5, 3, 12.5, aliases: stairAliases),
    ]
}
