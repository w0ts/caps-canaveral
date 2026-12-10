import Foundation

/// Scores how well a typed query matches an app name. Higher is better; nil means no match.
///
/// Tiers, best first: exact name, name prefix, word prefix, initials, substring, letters in order.
/// Inside a tier the penalty (shorter names first, earlier positions first) never crosses into the next tier.
public enum Matcher {
    private static let tierSize = 1_000
    private static let maxPenalty = tierSize - 1

    private enum Tier: Int {
        case subsequence = 1, substring, initials, wordPrefix, prefix, exact
    }

    /// Scores from here up (initials, word prefix, name prefix, exact) are deliberate matches, strong enough
    /// to carry a pick made for shorter text over to what is typed now.
    public static let strongMatchScore = Tier.initials.rawValue * tierSize

    /// Lowercased, accent-free, trimmed form used for both queries and names.
    public static func normalize(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .lowercased()
    }

    public static func score(query: String, name: String) -> Int? {
        let q = normalize(query)
        guard !q.isEmpty else { return nil }
        let n = normalize(name)
        let extra = max(0, n.count - q.count)

        if n == q { return scored(.exact, penalty: 0) }
        if n.hasPrefix(q) { return scored(.prefix, penalty: extra) }

        let words = splitWords(name).map(normalize)
        if let index = words.firstIndex(where: { $0.hasPrefix(q) }) {
            return scored(.wordPrefix, penalty: index * 50 + extra)
        }
        if q.count >= 2, String(words.compactMap(\.first)).hasPrefix(q) {
            return scored(.initials, penalty: extra)
        }
        if let range = n.range(of: q) {
            let position = n.distance(from: n.startIndex, to: range.lowerBound)
            return scored(.substring, penalty: position * 20 + extra)
        }
        if let gaps = subsequenceGaps(query: q, in: n) {
            return scored(.subsequence, penalty: gaps * 20 + extra)
        }
        return nil
    }

    private static func scored(_ tier: Tier, penalty: Int) -> Int {
        tier.rawValue * tierSize + (maxPenalty - min(penalty, maxPenalty))
    }

    /// Splits on anything that is not a letter or digit, and on camelCase / letter-digit boundaries.
    static func splitWords(_ name: String) -> [String] {
        var words: [String] = []
        var current = ""
        var previous: Character?
        for character in name {
            guard character.isLetter || character.isNumber else {
                if !current.isEmpty { words.append(current) }
                current = ""
                previous = nil
                continue
            }
            if let previous, isBoundary(previous, character), !current.isEmpty {
                words.append(current)
                current = ""
            }
            current.append(character)
            previous = character
        }
        if !current.isEmpty { words.append(current) }
        return words
    }

    private static func isBoundary(_ previous: Character, _ next: Character) -> Bool {
        (previous.isLowercase && next.isUppercase) || (previous.isLetter != next.isLetter)
    }

    /// Number of skipped characters when the query's letters appear in order in the name, or nil.
    private static func subsequenceGaps(query: String, in name: String) -> Int? {
        var gaps = 0
        var remaining = query[...]
        var started = false
        for character in name {
            guard let wanted = remaining.first else { break }
            if character == wanted {
                remaining = remaining.dropFirst()
                started = true
            } else if started {
                gaps += 1
            }
        }
        return remaining.isEmpty ? gaps : nil
    }
}
