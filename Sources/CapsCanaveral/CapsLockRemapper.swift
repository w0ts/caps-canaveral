import CapsCanaveralCore
import Foundation
import Synchronization

enum RemapError: Error, CustomStringConvertible {
    case hidutil(status: Int32, message: String)
    case otherRemapActive

    var description: String {
        switch self {
        case let .hidutil(status, message): "hidutil exited \(status): \(message)"
        case .otherRemapActive: "another key remap (hidutil UserKeyMapping) is active; Caps Canaveral leaves it alone"
        }
    }
}

/// Turns Caps Lock into F18 on every keyboard with `hidutil` (the mechanism behind the Modifier Keys
/// setting; no permission needed). F18 types nothing, so Caps Lock is dead unless a hot key listens to it.
///
/// - Never touches a remap it did not set: with another UserKeyMapping active it does nothing.
/// - All hidutil calls run one at a time on one queue; once `restore()` has run, later applies are dropped,
///   so a wake or keyboard event at quit cannot put the mapping back.
/// - A watchdog shell gives Caps Lock back if the app dies without quitting (Force Quit, crash).
final class CapsLockRemapper: Sendable {
    private let queue = DispatchQueue(label: "io.github.w0ts.caps-canaveral.remap")
    private let terminating = Mutex(false)

    /// Applies the mapping in the background; `completion` gets nil or the problem, on the main queue.
    func apply(completion: @escaping @Sendable @MainActor (String?) -> Void) {
        queue.async { [self] in
            guard !terminating.withLock({ $0 }) else { return }
            let problem: String?
            do {
                try Self.applyNow()
                problem = nil
            } catch {
                problem = String(describing: error)
            }
            DispatchQueue.main.async { MainActor.assumeIsolated { completion(problem) } }
        }
    }

    /// Removes our mapping (only when it is the only one) and blocks further applies. Synchronous: used at quit.
    func restore() throws {
        terminating.withLock { $0 = true }
        try queue.sync {
            guard !KeyMapping.hasForeignEntries(inHidutilOutput: try Self.run(["property", "--get", "UserKeyMapping"]))
            else { return }
            _ = try Self.run(["property", "--set", KeyMapping.setArgument(for: [])])
        }
    }

    /// Starts a detached shell that waits for `pid` to exit, then clears the mapping unless a new copy of
    /// the app is running or another remap appeared.
    func startWatchdog(pid: Int32) throws {
        let script = """
        while kill -0 "$1" 2>/dev/null; do sleep 1; done
        pgrep -x CapsCanaveral >/dev/null && exit 0
        m=$(/usr/bin/hidutil property --get UserKeyMapping)
        echo "$m" | grep -o 'MappingSrc = [0-9]*' | grep -qv '= \(KeyMapping.capsLock)$' && exit 0
        echo "$m" | grep -o 'MappingDst = [0-9]*' | grep -qv '= \(KeyMapping.f18)$' && exit 0
        /usr/bin/hidutil property --set '\(KeyMapping.setArgument(for: []))' >/dev/null
        """
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = ["-c", script, "caps-canaveral-watchdog", String(pid)]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
    }

    private static func applyNow() throws {
        let current = try run(["property", "--get", "UserKeyMapping"])
        if KeyMapping.hasForeignEntries(inHidutilOutput: current) { throw RemapError.otherRemapActive }
        _ = try run(["property", "--set", KeyMapping.setArgument(for: [KeyMapping.capsLockToF18])])
    }

    /// Runs hidutil and returns its standard output; throws with its standard error on failure.
    private static func run(_ arguments: [String]) throws -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/hidutil")
        process.arguments = arguments
        let output = Pipe()
        let errors = Pipe()
        process.standardOutput = output
        process.standardError = errors
        try process.run()
        let data = output.fileHandleForReading.readDataToEndOfFile()
        let errorData = errors.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            throw RemapError.hidutil(
                status: process.terminationStatus,
                message: String(decoding: errorData, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
            )
        }
        return String(decoding: data, as: UTF8.self)
    }
}
