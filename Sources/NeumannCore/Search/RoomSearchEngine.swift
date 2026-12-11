/// One ranked search hit.
public struct RoomSearchResult: Identifiable, Hashable, Sendable {
    public let room: Room
    /// Higher is better. Exact number matches score 1000.
    public let score: Int

    public var id: String { room.id }
}

/// Fast, accent-insensitive, typo-tolerant room search.
///
/// Ranking tiers (higher wins):
///  1. exact room number / full title ("113", "19/b", "3-4", "113 terem")       1000
///  2. same number written differently ("19b", "105a")                           950
///  3. exact name ("büfé", "porta", "tornaterem")                                900
///  4. exact alias ("menza", "buffet")                                           850
///  5. number prefix ("11" → 11-12, 113 …)                                       ~800
///  6. name prefix ("ebéd" → Ebédlő), alias prefix, type keyword ("wc", "mosdó") 600–750
///  7. word-by-word matching of multi-word queries (all words must match),
///     including substring and 1–2 letter typo matches                           ≤ 500
///
/// A floor phrase anywhere in the query ("1. emelet", "földszint", "második emeleten")
/// restricts the results to that floor; a floor phrase alone lists the whole floor.
public struct RoomSearchEngine: Sendable {
    struct Entry: Sendable {
        let room: Room
        let numberNormalized: String?
        let numberCompact: String?
        let titleNormalized: String
        let nameNormalized: String
        let nameTokens: [String]
        let aliasNormalized: [String]
        let aliasTokens: [String]
        let kindNormalized: [String]
        let kindTokens: [String]
        let floorWords: [String]
    }

    private let entries: [Entry]

    public init(rooms: [Room]) {
        entries = rooms.filter(\.isSelectable).map { room in
            let aliases = room.aliases.map(TextNormalizer.normalize)
            let kindTerms = (room.kind.searchKeywords + [room.kind.displayName]).map(TextNormalizer.normalize)
            return Entry(
                room: room,
                numberNormalized: room.number.map(TextNormalizer.normalize),
                numberCompact: room.number.map(TextNormalizer.compact),
                titleNormalized: TextNormalizer.normalize(room.title),
                nameNormalized: TextNormalizer.normalize(room.name),
                nameTokens: TextNormalizer.tokens(room.name),
                aliasNormalized: aliases,
                aliasTokens: Array(Set(aliases.flatMap { $0.split(separator: " ").map(String.init) })),
                kindNormalized: kindTerms,
                kindTokens: Array(Set(kindTerms.flatMap { $0.split(separator: " ").map(String.init) })),
                floorWords: room.floor.searchWords
            )
        }
    }

    /// Searches all rooms. Returns hits sorted best-first. Empty query → no results.
    public func search(_ query: String, limit: Int? = nil) -> [RoomSearchResult] {
        let normalized = TextNormalizer.normalize(query)
        guard !normalized.isEmpty else { return [] }

        let (floorFilter, remainder) = Self.extractFloor(from: normalized)
        var results: [RoomSearchResult] = []

        for entry in entries {
            if let floorFilter, entry.room.floor != floorFilter { continue }
            let score: Int
            if remainder.isEmpty {
                // Only a floor was asked for: list the whole floor.
                score = 1
            } else {
                score = Self.score(entry, query: remainder)
            }
            if score > 0 {
                results.append(RoomSearchResult(room: entry.room, score: score))
            }
        }

        results.sort(by: Self.isOrderedBefore)
        if let limit, results.count > limit {
            return Array(results.prefix(limit))
        }
        return results
    }

    // MARK: - Floor phrases

    /// Finds a floor phrase in an already-normalised query and returns the floor plus the
    /// remaining text (also normalised).
    static func extractFloor(from normalized: String) -> (Floor?, String) {
        let words = normalized.split(separator: " ").map(String.init)
        // Every floor's phrases as word lists, longest phrase first across all floors.
        let candidates: [(floor: Floor, phrase: [String])] = Floor.allCases
            .flatMap { floor in
                floor.searchPhrases.map { (floor: floor, phrase: $0.split(separator: " ").map(String.init)) }
            }
            .sorted { $0.phrase.count > $1.phrase.count }

        for candidate in candidates where candidate.phrase.count <= words.count {
            let length = candidate.phrase.count
            for start in 0...(words.count - length) where Array(words[start..<(start + length)]) == candidate.phrase {
                var rest = words
                rest.removeSubrange(start..<(start + length))
                return (candidate.floor, rest.joined(separator: " "))
            }
        }
        return (nil, normalized)
    }

    // MARK: - Scoring

    static func score(_ entry: Entry, query: String) -> Int {
        let tokens = query.split(separator: " ").map(String.init)
        var phrase = phraseScore(entry, query: query)
        // "hol van a wc" → also try the phrase without filler words ("wc").
        let stripped = tokens.filter { !stopWords.contains($0) }
        if !stripped.isEmpty, stripped.count < tokens.count {
            phrase = max(phrase, phraseScore(entry, query: stripped.joined(separator: " ")))
        }
        let words = tokens.count > 1 ? tokenScore(entry, tokens: tokens) : singleTokenScore(entry, token: query)
        return max(phrase, words)
    }

    /// Scores the query as one phrase against the whole number / name / aliases.
    static func phraseScore(_ entry: Entry, query: String) -> Int {
        let compactQuery = query.filter { $0 != " " }

        if let number = entry.numberNormalized, let compact = entry.numberCompact {
            if number == query || entry.titleNormalized == query { return 1000 }
            if compact == compactQuery { return 950 }
            if let first = compactQuery.first, first.isNumber, compact.hasPrefix(compactQuery) {
                // shorter numbers first: "11" → "11-12" (800-2) before "113" … all close to 800
                return 800 - min(50, compact.count - compactQuery.count)
            }
        }
        if entry.nameNormalized == query || entry.titleNormalized == query { return 900 }
        if entry.aliasNormalized.contains(query) { return 850 }
        if query.count >= 2, entry.nameNormalized.hasPrefix(query) { return 750 }
        if entry.kindNormalized.contains(query) { return 700 }
        if query.count >= 2, entry.aliasNormalized.contains(where: { $0.hasPrefix(query) }) { return 650 }
        if query.count >= 2, entry.kindNormalized.contains(where: { $0.hasPrefix(query) }) { return 600 }
        return 0
    }

    /// Single-word query that did not match as a phrase: substring / typo matching.
    static func singleTokenScore(_ entry: Entry, token: String) -> Int {
        tokenMatch(entry, token: token)
    }

    /// Filler words that may appear in natural queries ("hol van a wc") and need not match.
    static let stopWords: Set<String> = [
        "a", "az", "hol", "van", "vannak", "merre", "hogyan", "hova", "hogy", "jutok", "el",
        "keresem", "kell", "egy", "es", "meg", "the", "where", "is",
    ]

    /// Multi-word query: every word has to match something; the result is the average.
    /// Stop words are ignored (unless the query consists of stop words only).
    static func tokenScore(_ entry: Entry, tokens allTokens: [String]) -> Int {
        let meaningful = allTokens.filter { !stopWords.contains($0) }
        let tokens = meaningful.isEmpty ? allTokens : meaningful
        var total = 0
        for token in tokens {
            let value = tokenMatch(entry, token: token)
            if value == 0 { return 0 }
            total += value
        }
        return total / tokens.count
    }

    /// Best score for one query word against all fields of the entry.
    static func tokenMatch(_ entry: Entry, token: String) -> Int {
        var best = 0
        let tokenIsNumeric = token.first?.isNumber ?? false

        if let compact = entry.numberCompact {
            if compact == token { best = max(best, 500) }
            else if tokenIsNumeric, compact.hasPrefix(token) { best = max(best, 350) }
        }

        best = max(best, wordMatch(entry.nameTokens, token: token, exact: 320, prefix: 240, contains: 130))
        best = max(best, wordMatch(entry.aliasTokens, token: token, exact: 280, prefix: 200, contains: 110))
        best = max(best, wordMatch(entry.kindTokens, token: token, exact: 260, prefix: 180, contains: 100))

        if entry.floorWords.contains(token) { best = max(best, 60) }

        // Typo tolerance for longer words: 1 edit (4–6 letters) or 2 edits (7+ letters).
        if best == 0, !tokenIsNumeric, token.count >= 4 {
            let limit = token.count >= 7 ? 2 : 1
            let words = entry.nameTokens + entry.aliasTokens + entry.kindTokens
            if words.contains(where: { TextNormalizer.editDistance($0, token, limit: limit) <= limit }) {
                best = 80
            }
        }
        return best
    }

    private static func wordMatch(_ words: [String], token: String, exact: Int, prefix: Int, contains: Int) -> Int {
        var best = 0
        for word in words {
            if word == token { return exact }
            if word.hasPrefix(token) { best = max(best, prefix) }
            else if token.count >= 3, word.contains(token) { best = max(best, contains) }
        }
        return best
    }

    // MARK: - Ordering

    static func isOrderedBefore(_ a: RoomSearchResult, _ b: RoomSearchResult) -> Bool {
        if a.score != b.score { return a.score > b.score }
        if a.room.floor != b.room.floor { return a.room.floor < b.room.floor }
        return naturalLess(a.room, b.room)
    }

    /// Public sort helper for room lists: numbered rooms by numeric value, then by name.
    public static func naturalOrder(_ a: Room, _ b: Room) -> Bool {
        naturalLess(a, b)
    }

    /// Natural ordering: numbered rooms by numeric value ("2" < "10" < "113"), then by name.
    static func naturalLess(_ a: Room, _ b: Room) -> Bool {
        switch (a.number, b.number) {
        case let (x?, y?):
            let nx = leadingNumber(x)
            let ny = leadingNumber(y)
            if nx != ny { return nx < ny }
            if x != y { return x < y }
            if a.name != b.name { return a.name < b.name }
            return a.id < b.id
        case (.some, .none):
            return true
        case (.none, .some):
            return false
        case (.none, .none):
            if a.name != b.name { return a.name < b.name }
            return a.id < b.id
        }
    }

    private static func leadingNumber(_ text: String) -> Int {
        Int(String(text.prefix { $0.isNumber })) ?? Int.max
    }
}
