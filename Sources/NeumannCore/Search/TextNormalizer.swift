/// Accent-, case- and punctuation-insensitive text normalisation for search.
///
/// Uses only the Swift standard library (no Foundation), so it behaves identically on
/// iOS, macOS and Linux:
///   "Gépterem"   → "gepterem"
///   "Büfé"       → "bufe"
///   "19/b"       → "19 b"     (compact: "19b")
///   "I. emelet"  → "i emelet"
///   "Tanári WC"  → "tanari wc"
public enum TextNormalizer {
    /// Folding table for accented Latin letters (Hungarian first, plus common others).
    /// Swift compares `Character`s by canonical equivalence, so decomposed input
    /// ("e" + U+0301) matches the precomposed keys as well.
    private static let folding: [Character: Character] = [
        "á": "a", "à": "a", "â": "a", "ä": "a", "ã": "a", "å": "a", "ā": "a", "ą": "a",
        "é": "e", "è": "e", "ê": "e", "ë": "e", "ē": "e", "ę": "e", "ě": "e",
        "í": "i", "ì": "i", "î": "i", "ï": "i", "ī": "i",
        "ó": "o", "ò": "o", "ô": "o", "ö": "o", "õ": "o", "ő": "o", "ø": "o", "ō": "o",
        "ú": "u", "ù": "u", "û": "u", "ü": "u", "ű": "u", "ū": "u", "ů": "u",
        "ý": "y", "ÿ": "y",
        "ç": "c", "č": "c", "ć": "c",
        "ñ": "n", "ň": "n", "ń": "n",
        "š": "s", "ś": "s", "ş": "s",
        "ž": "z", "ź": "z", "ż": "z",
        "ř": "r", "ď": "d", "ť": "t", "ł": "l", "ß": "s",
    ]

    /// Lower-cases, removes accents and turns every run of non-alphanumeric characters
    /// into a single space. Leading/trailing spaces are trimmed.
    public static func normalize(_ text: String) -> String {
        var result = ""
        result.reserveCapacity(text.count)
        var pendingSpace = false
        for character in text.lowercased() {
            let folded = folding[character] ?? character
            if folded.isLetter || folded.isNumber {
                if pendingSpace && !result.isEmpty {
                    result.append(" ")
                }
                pendingSpace = false
                // Strip any combining marks that survived (e.g. unusual decomposed input).
                let base = folded.unicodeScalars.first.map(Character.init) ?? folded
                result.append(folded.unicodeScalars.count > 1 ? base : folded)
            } else {
                pendingSpace = true
            }
        }
        return result
    }

    /// Normalised text with all spaces removed: "19/b" → "19b", "3-4" → "34".
    public static func compact(_ text: String) -> String {
        normalize(text).filter { $0 != " " }
    }

    /// Normalised words.
    public static func tokens(_ text: String) -> [String] {
        normalize(text).split(separator: " ").map(String.init)
    }

    /// Optimal-string-alignment (Damerau–Levenshtein) distance, early-exiting once it
    /// exceeds `limit`. Used for small typo tolerance ("buffe" → "bufe", "tornatrem").
    public static func editDistance(_ a: String, _ b: String, limit: Int) -> Int {
        let s = Array(a)
        let t = Array(b)
        if abs(s.count - t.count) > limit { return limit + 1 }
        if s.isEmpty { return t.count }
        if t.isEmpty { return s.count }

        var previousPrevious = [Int](repeating: 0, count: t.count + 1)
        var previous = Array(0...t.count)
        var current = [Int](repeating: 0, count: t.count + 1)

        for i in 1...s.count {
            current[0] = i
            var rowMinimum = current[0]
            for j in 1...t.count {
                let cost = s[i - 1] == t[j - 1] ? 0 : 1
                var value = min(previous[j] + 1, current[j - 1] + 1, previous[j - 1] + cost)
                if i > 1, j > 1, s[i - 1] == t[j - 2], s[i - 2] == t[j - 1] {
                    value = min(value, previousPrevious[j - 2] + 1)
                }
                current[j] = value
                rowMinimum = min(rowMinimum, value)
            }
            if rowMinimum > limit { return limit + 1 }
            previousPrevious = previous
            previous = current
        }
        return previous[t.count]
    }
}
