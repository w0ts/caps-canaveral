import Carbon.HIToolbox
import Foundation

/// A global key combination, in Carbon terms.
struct HotKey: Hashable, Sendable {
    let keyCode: UInt32
    let modifiers: UInt32

    /// Caps Lock arrives as F18 once `CapsLockRemapper` is applied.
    static let capsLock = HotKey(keyCode: UInt32(kVK_F18), modifiers: 0)
    static let commandSpace = HotKey(keyCode: UInt32(kVK_Space), modifiers: UInt32(cmdKey))

    var title: String { self == .capsLock ? "Caps Lock" : "⌘ Space" }
}

/// Which keys open the launcher. Caps Lock stops typing capitals in every mode.
enum Trigger: String, CaseIterable, Sendable {
    case capsLock
    case commandSpace
    case both

    var title: String {
        switch self {
        case .capsLock: "Caps Lock"
        case .commandSpace: "⌘ Space (Caps Lock does nothing)"
        case .both: "Caps Lock and ⌘ Space"
        }
    }

    var hotKeys: [HotKey] {
        switch self {
        case .capsLock: [.capsLock]
        case .commandSpace: [.commandSpace]
        case .both: [.capsLock, .commandSpace]
        }
    }

    var usesCommandSpace: Bool { hotKeys.contains(.commandSpace) }
}

@MainActor
enum Preferences {
    /// Where the settings live. A host app (Brol) points this at Caps Canaveral's own domain, so both share them.
    static var defaults: UserDefaults = .standard

    private static let triggerKey = "trigger"

    private static let fastModeKey = "fastMode"

    /// Hold Caps Lock, type, let go: the selection opens without Return. On unless the User switched it off.
    static var fastMode: Bool {
        get { defaults.object(forKey: fastModeKey) as? Bool ?? true }
        set { defaults.set(newValue, forKey: fastModeKey) }
    }

    static var trigger: Trigger {
        get { defaults.string(forKey: triggerKey).flatMap(Trigger.init(rawValue:)) ?? .capsLock }
        set { defaults.set(newValue.rawValue, forKey: triggerKey) }
    }
}

/// Spotlight's own ⌘ Space shortcut (symbolic hot key 64). While it is on, Spotlight gets the key first.
enum SpotlightShortcut {
    static var ownsCommandSpace: Bool {
        guard let hotKeys = UserDefaults(suiteName: "com.apple.symbolichotkeys")?
            .dictionary(forKey: "AppleSymbolicHotKeys"),
            let entry = hotKeys["64"] as? [String: Any]
        else { return true }
        return (entry["enabled"] as? Bool) ?? true
    }

    static let settingsURL = URL(string: "x-apple.systempreferences:com.apple.Keyboard-Settings.extension")!
}
