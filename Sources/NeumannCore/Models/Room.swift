/// A room (or any labelled area) on one floor of the school.
public struct Room: Identifiable, Hashable, Sendable {
    /// Stable unique identifier, e.g. "0-19b" (floor prefix + slug). Used for favourites.
    public let id: String
    /// Room number exactly as printed on the plan ("113", "19/b", "3-4"), if any.
    public let number: String?
    /// Name as printed on the plan ("terem", "gépterem", "Orvosi szoba", "WC" …).
    public let name: String
    public let kind: RoomKind
    public let floor: Floor
    /// Position on the floor plan, in plan units (see `PlanRect`).
    public let frame: PlanRect
    /// Extra search terms (synonyms, nicknames, English words…).
    public let aliases: [String]
    /// Optional Hungarian remark shown in the detail sheet.
    public let note: String?
    /// `true` when the label on the reference photo was (partly) unreadable and is a best guess.
    public let isLabelUncertain: Bool
    /// Optional shorter name used on the map when the full name does not fit.
    public let mapName: String?

    public init(
        id: String,
        number: String?,
        name: String,
        kind: RoomKind,
        floor: Floor,
        frame: PlanRect,
        aliases: [String] = [],
        note: String? = nil,
        isLabelUncertain: Bool = false,
        mapName: String? = nil
    ) {
        self.id = id
        self.number = number
        self.name = name
        self.kind = kind
        self.floor = floor
        self.frame = frame
        self.aliases = aliases
        self.note = note
        self.isLabelUncertain = isLabelUncertain
        self.mapName = mapName
    }

    public var isSelectable: Bool { kind.isSelectable }

    /// Name with a capital first letter ("terem" → "Terem").
    public var displayName: String {
        guard let first = name.first else { return kind.displayName }
        return first.uppercased() + String(name.dropFirst())
    }

    /// One-line title, e.g. "113 terem", "19/b Szoftverüzemeltető", "Büfé".
    public var title: String {
        if let number { return "\(number) \(name)" }
        return name.isEmpty ? kind.displayName : name
    }

    /// Big text on the map: the number if there is one, otherwise the name.
    public var mapPrimaryLabel: String {
        number ?? (mapName ?? name)
    }

    /// Small text under the number on the map (nil when the primary label already is the name).
    public var mapSecondaryLabel: String? {
        number == nil ? nil : (mapName ?? name)
    }

    /// Short Hungarian description sentence for the detail sheet.
    public var summary: String {
        "\(kind.displayName) \(floor.locativeName). \(kind.blurb)"
    }

    /// Text used by the share sheet.
    public var shareText: String {
        "\(title) – \(floor.name) (BMSZC Neumann János Számítástechnikai Szakgimnáziuma)"
    }
}
