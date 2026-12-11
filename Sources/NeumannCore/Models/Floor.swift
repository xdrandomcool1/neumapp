/// The three levels of the school building.
public enum Floor: Int, CaseIterable, Identifiable, Comparable, Hashable, Sendable, Codable {
    case ground = 0
    case first = 1
    case second = 2

    public var id: Int { rawValue }

    /// Full Hungarian name, as written on the posted floor plans.
    public var name: String {
        switch self {
        case .ground: "Földszint"
        case .first: "I. emelet"
        case .second: "II. emelet"
        }
    }

    /// Compact form for chips and badges.
    public var shortName: String {
        switch self {
        case .ground: "Fsz."
        case .first: "1. em."
        case .second: "2. em."
        }
    }

    /// One-character badge ("F", "1", "2").
    public var badge: String {
        switch self {
        case .ground: "F"
        case .first: "1"
        case .second: "2"
        }
    }

    /// Hungarian locative ("on the …") used in sentences: "Tanterem az I. emeleten."
    public var locativeName: String {
        switch self {
        case .ground: "a földszinten"
        case .first: "az I. emeleten"
        case .second: "a II. emeleten"
        }
    }

    /// Phrases (already normalised by `TextNormalizer`) that select this floor in a search query.
    /// Longer phrases come first so that "1 emeleten" wins over "1 em".
    public var searchPhrases: [String] {
        switch self {
        case .ground:
            ["foldszinten", "foldszinti", "foldszint", "fszt", "fsz", "alagsor"]
        case .first:
            ["elso emeleten", "elso emelet", "emelet 1", "1 emeleten", "1 emeleti", "1 emelet",
             "i emeleten", "i emeleti", "i emelet", "1 em", "1em"]
        case .second:
            ["masodik emeleten", "masodik emelet", "emelet 2", "2 emeleten", "2 emeleti", "2 emelet",
             "ii emeleten", "ii emeleti", "ii emelet", "2 em", "2em"]
        }
    }

    /// Loose single words that hint at this floor ("emelet" matches both upper floors).
    public var searchWords: [String] {
        switch self {
        case .ground: ["foldszint", "fsz", "fszt"]
        case .first, .second: ["emelet", "emeleten", "emeleti"]
        }
    }

    public static func < (lhs: Floor, rhs: Floor) -> Bool { lhs.rawValue < rhs.rawValue }
}
