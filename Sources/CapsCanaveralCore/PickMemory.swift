import Foundation

/// What the User picked for each typed text, and when each app was last launched. Immutable: every change
/// returns a new value.
public struct PickMemory: Codable, Equatable, Sendable {
    /// Normalized typed text -> path of the app picked last for exactly that text.
    public let picks: [String: String]
    /// App path -> last launch through Caps Canaveral (tie-break between equally good matches).
    public let lastLaunched: [String: Date]

    public init(picks: [String: String] = [:], lastLaunched: [String: Date] = [:]) {
        self.picks = picks
        self.lastLaunched = lastLaunched
    }

    /// The memory after the User opened `path` having typed `query`. The last pick replaces any earlier one.
    public func recording(query: String, path: String, at date: Date) -> PickMemory {
        let key = Matcher.normalize(query)
        let newPicks = key.isEmpty ? picks : picks.merging([key: path]) { _, new in new }
        return PickMemory(picks: newPicks, lastLaunched: lastLaunched.merging([path: date]) { _, new in new })
    }

    /// The remembered app for `query`: the pick for the exact text if it is in `matching` (installed and
    /// matching at all), else the pick for the longest shorter prefix that is in `stronglyMatching`.
    public func pinnedPath(for query: String, matching: Set<String>, stronglyMatching: Set<String>) -> String? {
        let key = Matcher.normalize(query)
        if let path = picks[key], matching.contains(path) { return path }
        for length in stride(from: key.count - 1, to: 0, by: -1) {
            if let path = picks[String(key.prefix(length))], stronglyMatching.contains(path) {
                return path
            }
        }
        return nil
    }

    /// Every app path the memory refers to.
    public var knownPaths: Set<String> {
        Set(picks.values).union(lastLaunched.keys)
    }

    /// The memory without apps that are no longer installed.
    public func pruning(keeping existingPaths: Set<String>) -> PickMemory {
        PickMemory(
            picks: picks.filter { existingPaths.contains($0.value) },
            lastLaunched: lastLaunched.filter { existingPaths.contains($0.key) }
        )
    }

    public func forgettingAll() -> PickMemory { PickMemory() }
}
