import Foundation

/// Orders the apps for a typed query: the remembered pick first, then by match score, then by last launch.
public enum Ranker {
    public static func rank(query: String, apps: [AppEntry], memory: PickMemory, limit: Int) -> [AppEntry] {
        let scored = apps.compactMap { app -> (app: AppEntry, score: Int)? in
            let best = app.searchNames.compactMap { Matcher.score(query: query, name: $0) }.max()
            return best.map { (app, $0) }
        }
        guard !scored.isEmpty, limit > 0 else { return [] }

        let pinned = memory.pinnedPath(
            for: query,
            matching: Set(scored.map(\.app.path)),
            stronglyMatching: Set(scored.filter { $0.score >= Matcher.strongMatchScore }.map(\.app.path))
        )
        let ordered = scored.sorted { lhs, rhs in
            if (lhs.app.path == pinned) != (rhs.app.path == pinned) { return lhs.app.path == pinned }
            if lhs.score != rhs.score { return lhs.score > rhs.score }
            let lhsLaunch = memory.lastLaunched[lhs.app.path] ?? .distantPast
            let rhsLaunch = memory.lastLaunched[rhs.app.path] ?? .distantPast
            if lhsLaunch != rhsLaunch { return lhsLaunch > rhsLaunch }
            return lhs.app.name.localizedStandardCompare(rhs.app.name) == .orderedAscending
        }
        return Array(ordered.prefix(limit).map(\.app))
    }
}
