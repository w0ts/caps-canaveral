import Foundation

/// The `hidutil` UserKeyMapping that turns Caps Lock into F18, and the parsing needed to leave other
/// remaps alone.
public enum KeyMapping {
    public struct Entry: Equatable, Sendable {
        public let source: UInt64
        public let destination: UInt64

        public init(source: UInt64, destination: UInt64) {
            self.source = source
            self.destination = destination
        }
    }

    /// HID usage page 7 (keyboard): Caps Lock 0x39, F18 0x6D.
    public static let capsLock: UInt64 = 0x7_0000_0039
    public static let f18: UInt64 = 0x7_0000_006D
    public static let capsLockToF18 = Entry(source: capsLock, destination: f18)

    /// Argument for `hidutil property --set`.
    public static func setArgument(for entries: [Entry]) -> String {
        let items = entries.map {
            "{\"HIDKeyboardModifierMappingSrc\":\($0.source),\"HIDKeyboardModifierMappingDst\":\($0.destination)}"
        }
        return "{\"UserKeyMapping\":[\(items.joined(separator: ","))]}"
    }

    /// Entries listed by `hidutil property --get UserKeyMapping` (every keyboard service prints its own copy).
    public static func entries(fromHidutilOutput output: String) -> [Entry] {
        var entries: [Entry] = []
        var source: UInt64?
        var destination: UInt64?
        for line in output.split(whereSeparator: \.isNewline) {
            if let value = value(in: line, key: "HIDKeyboardModifierMappingSrc") { source = value }
            if let value = value(in: line, key: "HIDKeyboardModifierMappingDst") { destination = value }
            if let src = source, let dst = destination {
                entries.append(Entry(source: src, destination: dst))
                source = nil
                destination = nil
            }
        }
        return entries
    }

    /// True when some remap other than Caps Lock -> F18 is active, set by the User or another tool.
    public static func hasForeignEntries(inHidutilOutput output: String) -> Bool {
        entries(fromHidutilOutput: output).contains { $0 != capsLockToF18 }
    }

    private static func value(in line: Substring, key: String) -> UInt64? {
        guard let range = line.range(of: key + " = ") else { return nil }
        let digits = line[range.upperBound...].prefix { $0.isNumber }
        return UInt64(digits)
    }
}
