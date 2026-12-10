import Foundation

/// Reads and writes the learned picks as JSON in Application Support.
public struct PickStore: Sendable {
    public let fileURL: URL

    public init(fileURL: URL = PickStore.defaultURL) {
        self.fileURL = fileURL
    }

    public static var defaultURL: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Caps Canaveral", isDirectory: true)
            .appendingPathComponent("picks.json")
    }

    /// The stored memory; an empty one when the file does not exist yet. A file that exists but cannot be
    /// read or decoded throws, so the caller can report it instead of silently starting over.
    public func load() throws -> PickMemory {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return PickMemory() }
        let data = try Data(contentsOf: fileURL)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(PickMemory.self, from: data)
    }

    public func save(_ memory: PickMemory) throws {
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(memory).write(to: fileURL, options: .atomic)
    }
}
