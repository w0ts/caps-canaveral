import Foundation
import Testing
@testable import CapsCanaveralCore

@Suite struct AppIndexTests {
    private func makeTree() throws -> URL {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("caps-canaveral-tests-\(UUID().uuidString)", isDirectory: true)
        let fm = FileManager.default
        for dir in ["Alpha.app/Contents", "Tools/Beta.app/Contents", "Tools/Deep/Er/Too/Deep.app", ".Hidden.app"] {
            try fm.createDirectory(at: root.appendingPathComponent(dir), withIntermediateDirectories: true)
        }
        try Data().write(to: root.appendingPathComponent("readme.txt"))
        try fm.createSymbolicLink(
            at: root.appendingPathComponent("AlphaLink.app"),
            withDestinationURL: root.appendingPathComponent("Alpha.app")
        )
        return root
    }

    @Test func findsAppsInSubfoldersOnceEach() throws {
        let root = try makeTree()
        defer { try? FileManager.default.removeItem(at: root) }
        let names = AppIndex.scan(roots: [root], extras: []).map(\.name).sorted()
        // Alpha once (its symlink is a duplicate), Beta from a subfolder; no hidden app, nothing past max depth.
        #expect(names == ["Alpha", "Beta"])
    }

    @Test func missingRootsAndExtrasAreSkipped() {
        let missing = URL(fileURLWithPath: "/nonexistent-\(UUID().uuidString)")
        #expect(AppIndex.scan(roots: [missing], extras: [missing.appendingPathComponent("X.app")]).isEmpty)
    }

    @Test func realSystemHasFinderAndSafari() {
        let names = Set(AppIndex.scan().flatMap(\.searchNames))
        #expect(names.contains("Finder"))
        #expect(names.contains("Safari"))
    }
}
