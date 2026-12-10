import Foundation

/// Finds the installed applications in the usual folders. Plain directory listing: a few milliseconds,
/// no Spotlight index involved.
public enum AppIndex {
    public static let defaultRoots: [URL] = [
        "/Applications",
        "/System/Applications",
        "/System/Volumes/Preboot/Cryptexes/App/System/Applications",
        NSHomeDirectory() + "/Applications",
    ].map { URL(fileURLWithPath: $0, isDirectory: true) }

    /// Apps outside the roots that people still launch by name.
    public static let extraApps: [URL] = [
        "/System/Library/CoreServices/Finder.app",
    ].map { URL(fileURLWithPath: $0, isDirectory: true) }

    private static let maxDepth = 3

    public static func scan(
        roots: [URL] = defaultRoots,
        extras: [URL] = extraApps,
        fileManager: FileManager = .default
    ) -> [AppEntry] {
        var seen = Set<String>()
        var found: [AppEntry] = []
        let bundles = roots.flatMap { appBundles(in: $0, depth: 0, fileManager: fileManager) }
            + extras.filter { fileManager.fileExists(atPath: $0.path) }
        for url in bundles {
            let resolved = url.resolvingSymlinksInPath().standardizedFileURL.path
            guard seen.insert(resolved).inserted else { continue }
            found.append(entry(for: url, fileManager: fileManager))
        }
        return found
    }

    static func entry(for url: URL, fileManager: FileManager) -> AppEntry {
        let fileName = url.deletingPathExtension().lastPathComponent
        let display = fileManager.displayName(atPath: url.path)
        let name = display.hasSuffix(".app") ? String(display.dropLast(4)) : display
        return AppEntry(name: name, path: url.path, aliases: [fileName])
    }

    private static func appBundles(in directory: URL, depth: Int, fileManager: FileManager) -> [URL] {
        guard depth <= maxDepth,
              let children = try? fileManager.contentsOfDirectory(
                  at: directory,
                  includingPropertiesForKeys: [.isDirectoryKey],
                  options: [.skipsHiddenFiles, .skipsPackageDescendants]
              )
        else { return [] }
        return children.flatMap { child -> [URL] in
            if child.pathExtension == "app" { return [child] }
            let isDirectory = (try? child.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
            return isDirectory ? appBundles(in: child, depth: depth + 1, fileManager: fileManager) : []
        }
    }
}
