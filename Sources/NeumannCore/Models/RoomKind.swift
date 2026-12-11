/// Category of a room. Drives colour, icon, search keywords and the generic description.
/// (Colours live in the UI target – see Theme/Palette.swift – so this file stays UI-free.)
public enum RoomKind: String, CaseIterable, Identifiable, Hashable, Sendable, Codable {
    case classroom
    case computerLab
    case staff
    case office
    case support
    case health
    case wc
    case stairs
    case courtyard
    case gym
    case changingRoom
    case canteen
    case library
    case reception
    case studio
    case storage
    case service
    /// Unlabelled area drawn as a void / light well on the upper floors.
    case void
    /// Box drawn on the plan without any label.
    case unlabeled

    public var id: String { rawValue }

    /// Hungarian display name of the category.
    public var displayName: String {
        switch self {
        case .classroom: "Tanterem"
        case .computerLab: "Gépterem"
        case .staff: "Tanári"
        case .office: "Iroda"
        case .support: "Támogató szolgálat"
        case .health: "Egészségügy"
        case .wc: "Mosdó / WC"
        case .stairs: "Lépcső"
        case .courtyard: "Udvar"
        case .gym: "Sport"
        case .changingRoom: "Öltöző"
        case .canteen: "Étkezés"
        case .library: "Könyvtár"
        case .reception: "Porta"
        case .studio: "Stúdió"
        case .storage: "Szertár"
        case .service: "Üzemeltetés"
        case .void: "Légtér"
        case .unlabeled: "Jelöletlen helyiség"
        }
    }

    /// SF Symbol name (all symbols exist on iOS 17).
    public var symbolName: String {
        switch self {
        case .classroom: "studentdesk"
        case .computerLab: "desktopcomputer"
        case .staff: "person.2.fill"
        case .office: "briefcase.fill"
        case .support: "heart.text.square.fill"
        case .health: "cross.case.fill"
        case .wc: "toilet.fill"
        case .stairs: "stairs"
        case .courtyard: "leaf.fill"
        case .gym: "figure.run"
        case .changingRoom: "tshirt.fill"
        case .canteen: "fork.knife"
        case .library: "books.vertical.fill"
        case .reception: "key.fill"
        case .studio: "mic.fill"
        case .storage: "shippingbox.fill"
        case .service: "wrench.and.screwdriver.fill"
        case .void: "square.dashed"
        case .unlabeled: "square.dashed"
        }
    }

    /// Whether rooms of this kind can be tapped, searched and favourited.
    public var isSelectable: Bool {
        switch self {
        case .void, .unlabeled: false
        default: true
        }
    }

    /// Keywords / synonyms that find every room of this kind (normalised at index time,
    /// so accents and case do not matter here).
    public var searchKeywords: [String] {
        switch self {
        case .classroom:
            ["terem", "tanterem", "termek", "osztályterem", "osztály", "óra", "classroom"]
        case .computerLab:
            ["gépterem", "géptermek", "gép", "számítógép", "számítógépterem", "informatika", "info",
             "labor", "pc", "computer", "lab"]
        case .staff:
            ["tanári", "tanári szoba", "tanáriszoba", "tanár", "tanárok", "staff", "teacher"]
        case .office:
            ["iroda", "irodák", "ügyintézés", "office", "vezetőség"]
        case .support:
            ["tanácsadás", "segítség", "fejlesztés"]
        case .health:
            ["egészségügy", "orvos", "orvosi", "elsősegély", "rendelő", "doctor"]
        case .wc:
            ["wc", "mosdó", "mosdók", "toalett", "vécé", "budi", "illemhely", "klotyó",
             "toilet", "restroom", "bathroom", "férfi wc", "női wc"]
        case .stairs:
            ["lépcső", "lépcsők", "lépcsőház", "feljáró", "stairs"]
        case .courtyard:
            ["udvar", "belső udvar", "kert", "szabadtér", "courtyard"]
        case .gym:
            ["sport", "tesi", "testnevelés", "torna", "edzés", "gym"]
        case .changingRoom:
            ["öltöző", "öltözők", "szekrény", "szekrények", "locker"]
        case .canteen:
            ["étkezés", "étel", "kaja", "enni", "food"]
        case .library:
            ["könyvtár", "könyv", "olvasó", "library"]
        case .reception:
            ["porta", "portás", "recepció", "információ", "reception"]
        case .studio:
            ["stúdió", "studio", "média"]
        case .storage:
            ["szertár", "raktár", "storage"]
        case .service:
            ["karbantartó", "karbantartás", "gondnok", "üzemeltetés"]
        case .void, .unlabeled:
            []
        }
    }

    /// Short generic Hungarian description, completed with the floor in `Room.summary`.
    public var blurb: String {
        switch self {
        case .classroom: "Általános tanterem."
        case .computerLab: "Számítógépekkel felszerelt gépterem informatikai és szakmai órákhoz."
        case .staff: "Tanári helyiség, elsősorban a tanárok számára."
        case .office: "Iroda, ügyintézési helyiség."
        case .support: "Tanulókat segítő szolgáltatás helyisége."
        case .health: "Egészségügyi helyiség."
        case .wc: "Mosdó / illemhely."
        case .stairs: "Lépcső az emeletek közötti közlekedéshez."
        case .courtyard: "Szabadtéri udvarrész."
        case .gym: "Testnevelés és sport helyszíne."
        case .changingRoom: "Öltöző, illetve öltözőszekrények."
        case .canteen: "Étkezéssel kapcsolatos helyiség."
        case .library: "Az iskolai könyvtár."
        case .reception: "Az épület portája a bejárat mellett."
        case .studio: "Stúdió helyiség."
        case .storage: "Szertár, eszközök tárolására."
        case .service: "Üzemeltetési helyiség."
        case .void: "Felirat nélküli terület a tervrajzon."
        case .unlabeled: "Felirat nélküli helyiség a tervrajzon."
        }
    }
}
